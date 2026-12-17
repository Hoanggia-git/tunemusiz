import AVFoundation
import MediaToolbox
import OpenTuneCore
import os.lock

/**
 * Thread-safe bridge between the UI's Audio Lab settings and the real-time
 * CoreAudio MTAudioProcessingTap callback.
 */
final class AudioLabBridge: @unchecked Sendable {
    static let shared = AudioLabBridge()

    private let lock: UnsafeMutablePointer<os_unfair_lock>
    private var storedConfig: AudioLabConfig = .default

    private init() {
        lock = UnsafeMutablePointer<os_unfair_lock>.allocate(capacity: 1)
        lock.initialize(to: os_unfair_lock())
    }

    deinit {
        lock.deinitialize(count: 1)
        lock.deallocate()
    }

    func update(_ config: AudioLabConfig) {
        os_unfair_lock_lock(lock)
        storedConfig = config
        os_unfair_lock_unlock(lock)
    }

    func snapshot() -> AudioLabConfig {
        os_unfair_lock_lock(lock)
        let copy = storedConfig
        os_unfair_lock_unlock(lock)
        return copy
    }
}

/**
 * Real-time audio effects controller for Audio Lab: 10-band EQ, Bass Boost,
 * Clarity, Stereo Soundstage, 8D Auto-Pan, Balance, Loudness & Remix presets.
 */
@MainActor
final class AudioLab: ObservableObject {
    static let shared = AudioLab()
    private static let storageKey = "audiolab.config.v1"

    @Published var config: AudioLabConfig {
        didSet {
            let clean = config.sanitized()
            if clean != config {
                config = clean
                return
            }
            save()
            AudioLabBridge.shared.update(clean)
        }
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(AudioLabConfig.self, from: data) {
            config = decoded.sanitized()
        } else {
            config = .default
        }
        AudioLabBridge.shared.update(config)
    }

    func applyPreset(_ preset: EqPreset) {
        config.enabled = true
        config.bandGains = preset.gains
    }

    func applyRemix(_ remix: RemixPreset, to player: Player) {
        config = remix.applied(to: config)
        player.setSpeed(remix.speed, keepPitch: remix.keepPitch)
        player.refreshAudioMix()
    }

    func resetDSP() {
        let loudness = config.loudnessNormalization
        let fade = config.smoothFade
        config = AudioLabConfig(loudnessNormalization: loudness, smoothFade: fade)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    /**
     * Builds an AVAudioMix with MTAudioProcessingTap for non-HLS tracks when
     * Audio Lab DSP is active. Returns nil safely when bypassed or unsupported.
     */
    nonisolated static func makeAudioMix(for asset: AVAsset, isHLS: Bool) async -> AVAudioMix? {
        guard !isHLS, AudioLabBridge.shared.snapshot().hasActiveDSP else { return nil }
        guard let tracks = try? await asset.loadTracks(withMediaType: .audio),
              let track = tracks.first else {
            return nil
        }

        let processor = AudioTapProcessor()
        let clientPtr = Unmanaged.passRetained(processor).toOpaque()
        var callbacks = MTAudioProcessingTapCallbacks(
            version: kMTAudioProcessingTapCallbacksVersion_0,
            clientInfo: clientPtr,
            init: { _, clientInfo, tapStorageOut in
                tapStorageOut.pointee = clientInfo
            },
            finalize: { tap in
                let storage = MTAudioProcessingTapGetStorage(tap)
                Unmanaged<AudioTapProcessor>.fromOpaque(storage).release()
            },
            prepare: { tap, _, processingFormat in
                let storage = MTAudioProcessingTapGetStorage(tap)
                let proc = Unmanaged<AudioTapProcessor>.fromOpaque(storage).takeUnretainedValue()
                proc.prepare(format: processingFormat.pointee)
            },
            unprepare: { tap in
                let storage = MTAudioProcessingTapGetStorage(tap)
                let proc = Unmanaged<AudioTapProcessor>.fromOpaque(storage).takeUnretainedValue()
                proc.unprepare()
            },
            process: { tap, numberFrames, _, bufferListInOut, numberFramesOut, flagsOut in
                var framesRead: CMItemCount = 0
                let status = MTAudioProcessingTapGetSourceAudio(tap, numberFrames, bufferListInOut, flagsOut, nil, &framesRead)
                numberFramesOut.pointee = framesRead
                guard status == noErr, framesRead > 0 else { return }
                let storage = MTAudioProcessingTapGetStorage(tap)
                let proc = Unmanaged<AudioTapProcessor>.fromOpaque(storage).takeUnretainedValue()
                proc.process(bufferList: bufferListInOut, frameCount: Int(framesRead))
            }
        )

        var tap: MTAudioProcessingTap?
        let status = MTAudioProcessingTapCreate(
            kCFAllocatorDefault,
            &callbacks,
            kMTAudioProcessingTapCreationFlag_PostEffects,
            &tap
        )
        guard status == noErr, let tap else {
            Unmanaged<AudioTapProcessor>.fromOpaque(clientPtr).release()
            return nil
        }

        let params = AVMutableAudioMixInputParameters(track: track)
        params.audioTapProcessor = tap
        let mix = AVMutableAudioMix()
        mix.inputParameters = [params]
        return mix
    }
}

/** Per-item CoreAudio tap processor executing OpenTuneCore's AudioDSPChain. */
private final class AudioTapProcessor {
    private let chain = AudioDSPChain()
    private var sampleRate: Double = 44100
    private var channels: Int = 2
    private var isFloat32 = false
    private var isNonInterleaved = true
    private var scratchL: [Float] = []
    private var scratchR: [Float] = []

    func prepare(format: AudioStreamBasicDescription) {
        sampleRate = format.mSampleRate > 0 ? format.mSampleRate : 44100
        channels = Int(format.mChannelsPerFrame)
        let flags = format.mFormatFlags
        isFloat32 = (flags & kAudioFormatFlagIsFloat) != 0 && format.mBitsPerChannel == 32
        isNonInterleaved = (flags & kAudioFormatFlagIsNonInterleaved) != 0
        chain.reset()
    }

    func unprepare() {
        chain.reset()
    }

    func process(bufferList: UnsafeMutablePointer<AudioBufferList>, frameCount: Int) {
        guard isFloat32, frameCount > 0 else { return }
        let config = AudioLabBridge.shared.snapshot()
        guard config.hasActiveDSP else { return }
        chain.configure(sampleRate: sampleRate, config: config)

        let abl = UnsafeMutableAudioBufferListPointer(bufferList)
        if isNonInterleaved {
            if abl.count >= 2,
               let l = abl[0].mData?.assumingMemoryBound(to: Float.self),
               let r = abl[1].mData?.assumingMemoryBound(to: Float.self) {
                chain.processStereo(left: l, right: r, frames: frameCount)
            } else if abl.count == 1,
                      let m = abl[0].mData?.assumingMemoryBound(to: Float.self) {
                chain.processMono(m, frames: frameCount)
            }
        } else if channels == 2, abl.count >= 1,
                  let interleaved = abl[0].mData?.assumingMemoryBound(to: Float.self) {
            if scratchL.count < frameCount { scratchL = [Float](repeating: 0, count: frameCount) }
            if scratchR.count < frameCount { scratchR = [Float](repeating: 0, count: frameCount) }
            for i in 0..<frameCount {
                scratchL[i] = interleaved[i * 2]
                scratchR[i] = interleaved[i * 2 + 1]
            }
            scratchL.withUnsafeMutableBufferPointer { lBuf in
                scratchR.withUnsafeMutableBufferPointer { rBuf in
                    if let lPtr = lBuf.baseAddress, let rPtr = rBuf.baseAddress {
                        chain.processStereo(left: lPtr, right: rPtr, frames: frameCount)
                    }
                }
            }
            for i in 0..<frameCount {
                interleaved[i * 2] = scratchL[i]
                interleaved[i * 2 + 1] = scratchR[i]
            }
        } else if channels == 1, abl.count >= 1,
                  let mono = abl[0].mData?.assumingMemoryBound(to: Float.self) {
            chain.processMono(mono, frames: frameCount)
        }
    }
}
