import OpenTuneCore
import SwiftUI

/**
 * Mochy-inspired Audio Lab Hub (Screenshot 3): sleek Bento cards with faint vector
 * graphics leading into Equalizer, Audio FX (Reverb + Spatial + Bass/Clarity),
 * Audio Quality, and Remix & Speed.
 */
struct AudioLabView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var audioLab: AudioLab
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    masterBanner

                    NavigationLink {
                        EqualizerDetailView()
                    } label: {
                        AudioLabHubCard(
                            title: "Equalizer",
                            status: eqStatus,
                            active: audioLab.config.enabled && audioLab.config.bandGains.contains { abs($0) > 0.05 },
                            glyph: .equalizer
                        )
                    }
                    .buttonStyle(.pressable(0.98))

                    NavigationLink {
                        AudioFXDetailView()
                    } label: {
                        AudioLabHubCard(
                            title: "Audio Effect",
                            status: fxStatus,
                            active: audioLab.config.enabled && (
                                audioLab.config.reverbPreset != .off
                                || audioLab.config.eightDEnabled
                                || audioLab.config.bassBoostDb > 0.05
                                || audioLab.config.clarityDb > 0.05
                                || audioLab.config.stereoWidth > 0.01
                            ),
                            glyph: .fx
                        )
                    }
                    .buttonStyle(.pressable(0.98))

                    NavigationLink {
                        AudioQualityDetailView()
                    } label: {
                        AudioLabHubCard(
                            title: "Audio Quality",
                            status: qualityStatus,
                            active: player.isAudioLabAttached || audioLab.config.loudnessNormalization,
                            glyph: .waveform
                        )
                    }
                    .buttonStyle(.pressable(0.98))

                    NavigationLink {
                        RemixSpeedDetailView()
                    } label: {
                        AudioLabHubCard(
                            title: "Remix & Speed",
                            status: speedStatus,
                            active: abs(player.speed - 1.0) > 0.02 || !player.keepPitch,
                            glyph: .crossfade
                        )
                    }
                    .buttonStyle(.pressable(0.98))
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Audio Lab")
            .navigationBarTitleDisplayMode(.large)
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

    private var masterBanner: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(audioLab.config.enabled ? Color.green : Color.gray.opacity(0.5))
                        .frame(width: 8, height: 8)
                    Text(audioLab.config.enabled ? "DSP ENGINE ACTIVE" : "PASSTHROUGH")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Theme.subtle)
                }
                Text(masterSubtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.subtle)
                    .lineLimit(2)
            }
            Spacer()
            Toggle("", isOn: Binding(
                get: { audioLab.config.enabled },
                set: {
                    audioLab.config.enabled = $0
                    player.refreshAudioMix()
                }
            ))
            .labelsHidden()
            .tint(Theme.accent)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 0.7)
        )
    }

    private var masterSubtitle: String {
        if !audioLab.config.enabled { return "Enable Audio Lab to shape EQ, Reverb, Bass & 8D." }
        if player.currentStreamIsHLS { return "HLS stream playing — speed & pitch active; EQ/Reverb apply on MP4/offline." }
        if player.isAudioLabAttached { return "Processing \(player.streamFormatBadge ?? "Audio") live." }
        return "Adjust any band or effect below."
    }

    private var eqStatus: String {
        if let match = EqPreset.all.first(where: { $0.id == audioLab.config.matchingPresetId }) {
            return "\(match.name.uppercased()) · 10 BANDS"
        }
        return "CUSTOM · 10 BANDS"
    }

    private var fxStatus: String {
        var parts: [String] = []
        if audioLab.config.reverbPreset != .off { parts.append("REVERB") }
        if audioLab.config.bassBoostDb > 0.05 { parts.append("BASS") }
        if audioLab.config.clarityDb > 0.05 { parts.append("CLARITY") }
        if audioLab.config.eightDEnabled { parts.append("8D") }
        if audioLab.config.stereoWidth > 0.01 { parts.append("WIDE") }
        return parts.isEmpty ? "REVERB, 8D, BASS, WIDE" : parts.joined(separator: " · ")
    }

    private var qualityStatus: String {
        let fmt = player.streamFormatBadge ?? "YOUTUBE · AUTO"
        return "\(fmt) · \(audioLab.config.loudnessNormalization ? "LEVELLED" : "RAW")"
    }

    private var speedStatus: String {
        let s = String(format: "%.2f×", player.speed)
        return "\(s) · \(player.keepPitch ? "KEY LOCK" : "VARISPEED")"
    }
}

private enum HubGlyph { case equalizer, fx, waveform, crossfade }

/** Dark Mochy Bento Card with status dot, bold title, and faint wireframe illustration on the right. */
private struct AudioLabHubCard: View {
    let title: String
    let status: String
    let active: Bool
    let glyph: HubGlyph

    var body: some View {
        ZStack(alignment: .trailing) {
            glyphArt
                .frame(width: 118, height: 92)
                .clipped()
                .opacity(0.18)
                .padding(.trailing, 8)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(active ? Color.green : Color.gray.opacity(0.45))
                        .frame(width: 7, height: 7)
                    Text(status)
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(0.4)
                        .foregroundStyle(Theme.subtle)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                HStack {
                    Text(title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Color.primary)
                    Spacer()
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .leading)
        }
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 0.8)
        )
    }

    @ViewBuilder private var glyphArt: some View {
        switch glyph {
        case .equalizer:
            HStack(spacing: 14) {
                sliderStick(offset: -12)
                sliderStick(offset: 14)
                sliderStick(offset: -4)
            }
            .rotationEffect(.degrees(-8))
        case .fx:
            Text("FX")
                .font(.system(size: 56, weight: .black, design: .rounded))
                .italic()
                .foregroundStyle(Color.primary)
        case .waveform:
            HStack(alignment: .center, spacing: 4) {
                ForEach([16, 36, 22, 54, 68, 42, 60, 28, 46, 20], id: \.self) { h in
                    Capsule().fill(Color.primary).frame(width: 3, height: CGFloat(h))
                }
            }
        case .crossfade:
            Image(systemName: "shuffle")
                .font(.system(size: 58, weight: .light))
                .foregroundStyle(Color.primary)
        }
    }

    private func sliderStick(offset: CGFloat) -> some View {
        ZStack {
            Capsule().fill(Color.primary).frame(width: 3, height: 76)
            Circle().fill(Color(uiColor: .secondarySystemGroupedBackground)).frame(width: 14, height: 14)
                .overlay(Circle().stroke(Color.primary, lineWidth: 2.5))
                .offset(y: offset)
        }
    }
}

/** 10-Band EQ + Live Biquad Curve + Presets. */
struct EqualizerDetailView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var audioLab: AudioLab

    var body: some View {
        List {
            Section {
                EqResponseCurveView(config: audioLab.config)
                    .frame(height: 126)
                    .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 8, trailing: 16))
            }

            Section("Presets") {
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
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(selected ? Theme.accent : Theme.card))
                                    .foregroundStyle(selected ? .white : Color.primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            }

            Section("10 Bands") {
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
        .navigationTitle("Equalizer")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/** Mochy Audio FX (Screenshot 3 right): Wavefront diagram + Reverb (Room/Studio/Bathroom/Plate) + Bass/Clarity/Stereo/8D. */
struct AudioFXDetailView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var audioLab: AudioLab

    var body: some View {
        List {
            Section {
                WavefrontStageCard(
                    reverbOn: audioLab.config.reverbPreset != .off && audioLab.config.enabled,
                    eightDOn: audioLab.config.eightDEnabled && audioLab.config.enabled,
                    width: audioLab.config.stereoWidth,
                    mix: audioLab.config.reverbMix
                )
                .frame(height: 110)
                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
            }

            Section {
                Toggle("Reverb", isOn: Binding(
                    get: { audioLab.config.reverbPreset != .off },
                    set: { on in
                        let wasActive = audioLab.config.hasActiveDSP
                        if on && !audioLab.config.enabled { audioLab.config.enabled = true }
                        audioLab.config.reverbPreset = on ? .room : .off
                        if on {
                            audioLab.config.reverbMix = ReverbPreset.room.defaultMix
                            audioLab.config.reverbRoomSize = ReverbPreset.room.defaultRoomSize
                        }
                        if !wasActive { player.refreshAudioMix() }
                    }
                ))
                .tint(Theme.accent)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach([ReverbPreset.room, .studio, .bathroom, .plate], id: \.self) { preset in
                            let selected = audioLab.config.reverbPreset == preset
                            Button {
                                let wasActive = audioLab.config.hasActiveDSP
                                if !audioLab.config.enabled { audioLab.config.enabled = true }
                                audioLab.config.reverbPreset = preset
                                audioLab.config.reverbMix = preset.defaultMix
                                audioLab.config.reverbRoomSize = preset.defaultRoomSize
                                if !wasActive { player.refreshAudioMix() }
                            } label: {
                                Text(preset.title)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(selected ? Color.primary : Theme.card))
                                    .foregroundStyle(selected ? Color(uiColor: .systemBackground) : Color.primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                if audioLab.config.reverbPreset != .off {
                    sliderRow("Mix", value: Binding(
                        get: { audioLab.config.reverbMix * 100 },
                        set: { audioLab.config.reverbMix = $0 / 100 }
                    ), range: 5...95, step: 5, format: "%.0f%%")
                    sliderRow("Room size", value: Binding(
                        get: { audioLab.config.reverbRoomSize * 100 },
                        set: { audioLab.config.reverbRoomSize = $0 / 100 }
                    ), range: 15...100, step: 5, format: "%.0f%%")
                }
            } header: {
                Text("Reverb")
            }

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
        .navigationTitle("Audio FX")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sliderRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double, format: String) -> some View {
        HStack(spacing: 10) {
            Text(title).font(.subheadline).frame(width: 104, alignment: .leading)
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
                .frame(width: 58, alignment: .trailing)
        }
    }
}

/** Spatial wavefront visual diagram inspired by Mochy's Audio FX top card. */
private struct WavefrontStageCard: View {
    let reverbOn: Bool
    let eightDOn: Bool
    let width: Double
    let mix: Double

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
            HStack(spacing: 20) {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.subtle)
                Spacer()
                HStack(spacing: 14) {
                    ForEach(0..<4, id: \.self) { idx in
                        let scale = 0.45 + Double(idx) * 0.18 + width * 0.15
                        Capsule()
                            .stroke(
                                (reverbOn || eightDOn) ? Theme.accent.opacity(0.85 - Double(idx) * 0.16) : Color.primary.opacity(0.25),
                                lineWidth: 2
                            )
                            .frame(width: 6, height: CGFloat(24 + idx * 14) * CGFloat(scale))
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(reverbOn ? "WET \(Int(mix * 100))%" : "DRY")
                        .font(.caption2.weight(.bold).monospacedDigit())
                    if eightDOn {
                        Text("8D ON").font(.caption2.weight(.bold)).foregroundStyle(Theme.accent)
                    }
                }
            }
            .padding(.horizontal, 22)
        }
    }
}

/** Stream format & normalization settings. */
struct AudioQualityDetailView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var audioLab: AudioLab

    var body: some View {
        List {
            Section("Current Stream") {
                LabeledContent("Format", value: player.streamFormatBadge ?? "Idle")
                LabeledContent("Source", value: player.currentStreamSource ?? "YouTube Music")
                LabeledContent("DSP Pipeline", value: player.isAudioLabAttached ? "Active (32-bit Float)" : (player.currentStreamIsHLS ? "HLS Passthrough" : "Bypass"))
            }
            Section("Output & Volume") {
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
        .navigationTitle("Audio Quality")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/** One-tap Remix moods + continuous Speed & Key Lock. */
struct RemixSpeedDetailView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var audioLab: AudioLab

    var body: some View {
        List {
            Section("1-Tap Remix Moods") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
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
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(active ? Theme.accent : Theme.card)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("Speed & Pitch") {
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
            }
        }
        .navigationTitle("Remix & Speed")
        .navigationBarTitleDisplayMode(.inline)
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
