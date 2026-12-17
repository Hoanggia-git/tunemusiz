import OpenTuneCore
import SwiftUI

/**
 * Mochy-inspired Audio Lab: 10-band EQ with live response curve, 1-tap Remix moods,
 * Bass/Clarity/Stereo/8D spatial FX, continuous speed/pitch, loudness & transport fade.
 */
struct AudioLabView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var audioLab: AudioLab
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                statusSection
                remixSection
                equalizerSection
                spatialSection
                playbackSection
            }
            .navigationTitle("Audio Lab")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Reset") {
                        audioLab.resetDSP()
                        player.setSpeed(1.0, keepPitch: true)
                        player.refreshAudioMix()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }

    private var statusSection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { audioLab.config.enabled },
                set: {
                    audioLab.config.enabled = $0
                    player.refreshAudioMix()
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Enable Audio Lab DSP").font(.headline)
                    Text(statusText).font(.caption).foregroundStyle(Theme.subtle)
                }
            }
            .tint(Theme.accent)
        }
    }

    private var statusText: String {
        if !audioLab.config.enabled {
            return "Off — bit-clean passthrough"
        }
        if player.currentStreamIsHLS {
            return "Playing HLS stream (EQ tap applies to progressive/offline tracks; speed & pitch still active)"
        }
        if player.isAudioLabAttached {
            return "DSP Active (\(player.currentStreamSource ?? "Audio"))"
        }
        if !audioLab.config.hasActiveDSP {
            return "Enabled — adjust a band or effect to process audio"
        }
        return "Ready for next progressive/offline track"
    }

    private var remixSection: some View {
        Section("Remix Moods") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(RemixPreset.allCases) { remix in
                        let active = isActiveRemix(remix)
                        Button {
                            audioLab.applyRemix(remix, to: player)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(remix.title)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(active ? .white : Color.primary)
                                Text(remix.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(active ? .white.opacity(0.85) : Theme.subtle)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(active ? Theme.accent : Theme.card)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
        }
    }

    private var equalizerSection: some View {
        Section("10-Band Equalizer") {
            EqResponseCurveView(config: audioLab.config)
                .frame(height: 112)
                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 6, trailing: 16))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(EqPreset.all) { preset in
                        let selected = audioLab.config.matchingPresetId == preset.id
                        Button {
                            let wasActive = audioLab.config.hasActiveDSP
                            audioLab.applyPreset(preset)
                            if !wasActive { player.refreshAudioMix() }
                        } label: {
                            Text(preset.name)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(selected ? Theme.accent : Theme.card))
                                .foregroundStyle(selected ? .white : Color.primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))

            ForEach(EqBandDefinition.standard) { band in
                let gain = audioLab.config.bandGains[band.index]
                HStack(spacing: 10) {
                    Text(band.label + " Hz")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.subtle)
                        .frame(width: 56, alignment: .leading)
                    Slider(
                        value: Binding(
                            get: { audioLab.config.bandGains[band.index] },
                            set: { val in
                                let wasActive = audioLab.config.hasActiveDSP
                                if !audioLab.config.enabled { audioLab.config.enabled = true }
                                audioLab.config.bandGains[band.index] = val
                                if !wasActive { player.refreshAudioMix() }
                            }
                        ),
                        in: -12...12,
                        step: 0.5
                    )
                    .tint(Theme.accent)
                    Text(String(format: "%+.1f dB", gain))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(abs(gain) > 0.05 ? Theme.accent : Theme.subtle)
                        .frame(width: 58, alignment: .trailing)
                }
            }
        }
    }

    private var spatialSection: some View {
        Section("Tone, Soundstage & 8D") {
            sliderRow("Bass Boost", value: $audioLab.config.bassBoostDb, range: 0...12, step: 0.5, format: "+%.1f dB")
            sliderRow("Clarity", value: $audioLab.config.clarityDb, range: 0...12, step: 0.5, format: "+%.1f dB")
            sliderRow("Stereo Width", value: Binding(
                get: { audioLab.config.stereoWidth * 100 },
                set: {
                    let wasActive = audioLab.config.hasActiveDSP
                    if !audioLab.config.enabled { audioLab.config.enabled = true }
                    audioLab.config.stereoWidth = $0 / 100
                    if !wasActive { player.refreshAudioMix() }
                }
            ), range: 0...100, step: 5, format: "%.0f%%")

            Toggle("8D Surround Panning", isOn: Binding(
                get: { audioLab.config.eightDEnabled },
                set: {
                    let wasActive = audioLab.config.hasActiveDSP
                    if $0 && !audioLab.config.enabled { audioLab.config.enabled = true }
                    audioLab.config.eightDEnabled = $0
                    if !wasActive { player.refreshAudioMix() }
                }
            ))
            .tint(Theme.accent)

            if audioLab.config.eightDEnabled {
                Picker("8D Rotation Speed", selection: $audioLab.config.eightDRateHz) {
                    Text("Slow").tag(0.10)
                    Text("Medium").tag(0.18)
                    Text("Fast").tag(0.34)
                }
            }

            sliderRow("L / R Balance", value: $audioLab.config.balance, range: -1...1, step: 0.05, format: "%+.2f")
            sliderRow("Preamp", value: $audioLab.config.preampDb, range: -12...12, step: 0.5, format: "%+.1f dB")
            Toggle("Auto Headroom Limiter", isOn: $audioLab.config.autoPreamp).tint(Theme.accent)
        }
    }

    private var playbackSection: some View {
        Section("Playback & Transport") {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Playback Speed")
                    Spacer()
                    Text(String(format: "%.2f×", player.speed))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.accent)
                }
                Slider(
                    value: Binding(
                        get: { Double(player.speed) },
                        set: { player.speed = Float(($0 * 20).rounded() / 20) }
                    ),
                    in: 0.5...2.0,
                    step: 0.05
                )
                .tint(Theme.accent)
            }
            Toggle("Keep Pitch (Key Lock)", isOn: Binding(
                get: { player.keepPitch },
                set: { player.keepPitch = $0 }
            ))
            .tint(Theme.accent)
            Toggle("Loudness Normalization", isOn: Binding(
                get: { audioLab.config.loudnessNormalization },
                set: {
                    audioLab.config.loudnessNormalization = $0
                    player.refreshAudioMix()
                }
            ))
            .tint(Theme.accent)
            Toggle("Smooth Play / Pause Fade", isOn: $audioLab.config.smoothFade)
                .tint(Theme.accent)
        }
    }

    private func sliderRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double, format: String) -> some View {
        HStack(spacing: 10) {
            Text(title).font(.subheadline).frame(width: 112, alignment: .leading)
            Slider(
                value: Binding(
                    get: { value.wrappedValue },
                    set: { next in
                        let wasActive = audioLab.config.hasActiveDSP
                        if !audioLab.config.enabled { audioLab.config.enabled = true }
                        value.wrappedValue = next
                        if !wasActive { player.refreshAudioMix() }
                    }
                ),
                in: range,
                step: step
            )
            .tint(Theme.accent)
            Text(String(format: format, value.wrappedValue))
                .font(.caption.monospacedDigit())
                .foregroundStyle(Theme.subtle)
                .frame(width: 60, alignment: .trailing)
        }
    }

    private func isActiveRemix(_ remix: RemixPreset) -> Bool {
        abs(player.speed - remix.speed) < 0.02
            && player.keepPitch == remix.keepPitch
            && audioLab.config.eightDEnabled == (remix == .eightD)
            && (remix == .normal ? !audioLab.config.enabled : audioLab.config.enabled)
    }
}

/** Smooth glowing frequency response curve drawn from real BiquadCoefficients. */
struct EqResponseCurveView: View {
    let config: AudioLabConfig

    var body: some View {
        let points = AudioResponseCurve.curvePoints(for: config, sampleRate: 44100, count: 64)
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
            Canvas { context, size in
                let midY = size.height / 2
                var zeroLine = Path()
                zeroLine.move(to: CGPoint(x: 0, y: midY))
                zeroLine.addLine(to: CGPoint(x: size.width, y: midY))
                context.stroke(zeroLine, with: .color(.secondary.opacity(0.25)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                guard points.count > 1 else { return }
                var line = Path()
                var fill = Path()
                for (idx, pt) in points.enumerated() {
                    let x = size.width * CGFloat(idx) / CGFloat(points.count - 1)
                    let clampedDb = max(-14.0, min(14.0, pt.db))
                    let y = midY - CGFloat(clampedDb / 14.0) * (size.height * 0.42)
                    let p = CGPoint(x: x, y: y)
                    if idx == 0 {
                        line.move(to: p)
                        fill.move(to: CGPoint(x: 0, y: midY))
                        fill.addLine(to: p)
                    } else {
                        line.addLine(to: p)
                        fill.addLine(to: p)
                    }
                }
                fill.addLine(to: CGPoint(x: size.width, y: midY))
                fill.closeSubpath()

                let accent = config.enabled ? Theme.accent : Theme.subtle
                context.fill(fill, with: .linearGradient(
                    Gradient(colors: [accent.opacity(0.32), accent.opacity(0.03)]),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: 0, y: size.height)
                ))
                context.stroke(line, with: .color(accent), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}
