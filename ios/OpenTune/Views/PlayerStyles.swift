import OpenTuneCore
import SwiftUI

/** Mochy-inspired player layouts, selectable live from Player or Settings. */
enum PlayerLayoutStyle: String, CaseIterable, Identifiable {
    case classic
    case turntable
    case poster
    case lyrics
    case ipod

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: return "Classic"
        case .turntable: return "Turntable"
        case .poster: return "Poster"
        case .lyrics: return "Lyrics"
        case .ipod: return "Retro iPod"
        }
    }

    var subtitle: String {
        switch self {
        case .classic: return "Full artwork & glass"
        case .turntable: return "Spinning vinyl disc"
        case .poster: return "Editorial & visualizer"
        case .lyrics: return "Immersive lyric flow"
        case .ipod: return "Classic click-wheel"
        }
    }

    var icon: String {
        switch self {
        case .classic: return "square.inset.filled"
        case .turntable: return "record.circle"
        case .poster: return "sparkles.rectangle.stack"
        case .lyrics: return "quote.bubble.fill"
        case .ipod: return "ipod"
        }
    }
}

/** Organic multi-bar audio visualizer that animates smoothly while music plays. */
struct AudioVisualizerView: View {
    let playing: Bool
    var barCount: Int = 28
    var maxHeight: CGFloat = 24
    var tint: Color = .white
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !playing || reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 3) {
                ForEach(0..<barCount, id: \.self) { i in
                    let h = barHeight(index: i, time: t)
                    Capsule(style: .continuous)
                        .fill(tint.opacity(playing ? 0.82 : 0.25))
                        .frame(maxWidth: .infinity)
                        .frame(height: h)
                }
            }
            .frame(height: maxHeight)
        }
        .accessibilityHidden(true)
    }

    private func barHeight(index: Int, time: Double) -> CGFloat {
        guard playing, !reduceMotion else { return 3 }
        let x = Double(index)
        let wave1 = sin(time * 4.2 + x * 0.65)
        let wave2 = cos(time * 2.7 - x * 0.42)
        let envelope = sin((x / Double(max(1, barCount - 1))) * .pi)
        let norm = max(0.12, min(1.0, (0.5 + 0.32 * wave1 + 0.22 * wave2) * (0.45 + 0.55 * envelope)))
        return max(3, maxHeight * CGFloat(norm))
    }
}

/** Mochy-style spinning vinyl disc with animated tonearm and cover center label. */
struct TurntableCoverView: View {
    let artworkUrl: String?
    let songTitle: String?
    let playing: Bool
    let coverDrag: CGFloat
    let onLike: () -> Void
    let onNext: () -> Void
    let onPrevious: () -> Void
    let onDismiss: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var angle: Double = 0

    var body: some View {
        GeometryReader { geo in
            let discSize = min(geo.size.width, geo.size.height) * 0.92
            ZStack(alignment: .topTrailing) {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !playing || reduceMotion)) { context in
                    let spin = playing && !reduceMotion
                        ? context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 9.0) * 40.0
                        : angle
                    vinylDisc(size: discSize)
                        .rotationEffect(.degrees(spin))
                        .onChange(of: playing) { active in
                            if !active {
                                angle = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 9.0) * 40.0
                            }
                        }
                }
                .frame(width: discSize, height: discSize)
                .scaleEffect(playing ? 1.0 : 0.94)
                .shadow(color: .black.opacity(playing ? 0.55 : 0.3), radius: playing ? 28 : 14, y: 14)
                .offset(x: coverDrag)
                .animation(.spring(response: 0.45, dampingFraction: 0.72), value: playing)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                tonearm(length: discSize * 0.44)
                    .padding(.top, 8)
                    .padding(.trailing, max(4, (geo.size.width - discSize) * 0.25))
            }
            .contentShape(Rectangle())
            .onTapGesture(count: 2, perform: onLike)
            .gesture(
                DragGesture(minimumDistance: 12)
                    .onEnded { v in
                        if v.translation.height > 80, v.translation.height > abs(v.translation.width) { onDismiss() }
                        else if v.translation.width < -90 { onNext() }
                        else if v.translation.width > 90 { onPrevious() }
                    }
            )
            .accessibilityLabel(songTitle.map { "Vinyl cover of \($0)" } ?? "Vinyl cover")
        }
        .padding(.vertical, 6)
    }

    private func vinylDisc(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(white: 0.16), Color(white: 0.05), Color(white: 0.12), Color(white: 0.04)],
                        center: .center,
                        startRadius: size * 0.2,
                        endRadius: size * 0.5
                    )
                )
            Circle()
                .fill(
                    AngularGradient(
                        colors: [.white.opacity(0.08), .clear, .white.opacity(0.06), .clear, .white.opacity(0.08)],
                        center: .center
                    )
                )
            ForEach([0.46, 0.41, 0.36, 0.31] as [CGFloat], id: \.self) { ratio in
                Circle()
                    .stroke(.white.opacity(0.07), lineWidth: 0.8)
                    .frame(width: size * ratio * 2, height: size * ratio * 2)
            }
            Artwork(url: artworkUrl, size: Art.player, corner: 0, circle: true)
                .frame(width: size * 0.52, height: size * 0.52)
                .overlay(Circle().stroke(.white.opacity(0.22), lineWidth: 2))
            Circle()
                .fill(Color.black.opacity(0.85))
                .frame(width: size * 0.07, height: size * 0.07)
                .overlay(Circle().stroke(.white.opacity(0.35), lineWidth: 1))
        }
    }

    private func tonearm(length: CGFloat) -> some View {
        ZStack(alignment: .top) {
            Circle()
                .fill(LinearGradient(colors: [Color(white: 0.78), Color(white: 0.32)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 26, height: 26)
                .shadow(color: .black.opacity(0.45), radius: 5, y: 2)
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 2.5)
                    .fill(LinearGradient(colors: [Color(white: 0.85), Color(white: 0.45)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 5, height: length)
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(white: 0.22))
                    .frame(width: 12, height: 18)
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(.white.opacity(0.35), lineWidth: 0.6))
            }
            .offset(y: 12)
            .rotationEffect(.degrees(playing ? 23 : 4), anchor: .top)
            .animation(.spring(response: 0.55, dampingFraction: 0.75), value: playing)
        }
        .accessibilityHidden(true)
    }
}

/** Mochy-style editorial Poster layout: large framed artwork, high-contrast type, live visualizer. */
struct PosterPlayerStage: View {
    @EnvironmentObject private var clock: PlaybackClock
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var library: Library
    let showVisualizer: Bool
    let showLyricsPreview: Bool
    let onOpenLyrics: () -> Void
    let onOpenAudioLab: () -> Void
    let onOpenCustomize: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let side = min(w, h)
                ZStack(alignment: .bottomLeading) {
                    Artwork(url: player.current?.thumbnailUrl, size: Art.player, corner: 22)
                        .frame(width: side, height: side)
                        .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
                        .scaleEffect(player.isPlaying ? 1 : 0.94)
                        .animation(.spring(response: 0.45, dampingFraction: 0.72), value: player.isPlaying)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture(count: 2) { if let s = player.current { library.toggleLike(s) } }
                .gesture(
                    DragGesture(minimumDistance: 12)
                        .onEnded { v in
                            if v.translation.height > 80, v.translation.height > abs(v.translation.width) { onDismiss() }
                            else if v.translation.width < -90 { player.next() }
                            else if v.translation.width > 90 { player.previous() }
                        }
                )
            }

            if showVisualizer {
                AudioVisualizerView(playing: player.isPlaying, barCount: 34, maxHeight: 20, tint: .white)
            }

            if let song = player.current {
                HStack(alignment: .bottom, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(song.title)
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .lineLimit(2)
                        HStack(spacing: 6) {
                            if song.isExplicit == true { ExplicitBadge() }
                            Text(song.artist)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.72))
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 8)
                    Button { library.toggleLike(song) } label: {
                        Image(systemName: library.isLiked(song) ? "heart.fill" : "heart")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(.white.opacity(0.16)))
                    }
                    .buttonStyle(.pressable(0.9))
                    SongMenu(song: song, inPlayer: true, onOpenAudioLab: onOpenAudioLab, onOpenCustomize: onOpenCustomize)
                }
            }

            if showLyricsPreview, case let .synced(lines, _)? = player.lyrics {
                let at = lines.activeIndex(Int64(clock.position * 1000))
                if lines.indices.contains(at), !lines[at].text.isEmpty {
                    Button(action: onOpenLyrics) {
                        Text(lines[at].text)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.78))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.white.opacity(0.1)))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, 6)
    }
}

/** Mochy-style Retro iPod Classic stage with LCD screen and tactile click wheel. */
struct IpodPlayerStage: View {
    @EnvironmentObject private var clock: PlaybackClock
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var audioLab: AudioLab
    let onOpenLyrics: () -> Void
    let onOpenQueue: () -> Void
    let onOpenAudioLab: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            lcdScreen
            clickWheel
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(white: 0.24), Color(white: 0.12)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.45), radius: 22, y: 12)
        .padding(.vertical, 8)
    }

    private var lcdScreen: some View {
        VStack(spacing: 10) {
            HStack {
                Text("NepTune")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                if audioLab.config.hasActiveDSP {
                    Text("EQ ON")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Theme.accent.opacity(0.85)))
                }
                Image(systemName: player.isPlaying ? "play.fill" : "pause.fill")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.8))
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)

            HStack(spacing: 12) {
                Artwork(url: player.current?.thumbnailUrl, size: Art.card, corner: 8)
                    .frame(width: 86, height: 86)
                    .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
                VStack(alignment: .leading, spacing: 4) {
                    Text(player.current?.title ?? "Not Playing")
                        .font(.headline)
                        .lineLimit(2)
                    Text(player.current?.artist ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                    if let album = player.current?.albumName, !album.isEmpty {
                        Text(album)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    HStack(spacing: 8) {
                        Text("\(player.index + 1) of \(max(1, player.queue.count))")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.55))
                        if let s = player.current {
                            Button { library.toggleLike(s) } label: {
                                Image(systemName: library.isLiked(s) ? "heart.fill" : "heart")
                                    .font(.caption)
                                    .foregroundStyle(library.isLiked(s) ? Theme.accent : .white.opacity(0.75))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)

            let frac = player.duration > 0 ? min(1, max(0, clock.position / player.duration)) : 0
            VStack(spacing: 4) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.18))
                        Capsule().fill(Theme.accent).frame(width: geo.size.width * CGFloat(frac))
                    }
                }
                .frame(height: 6)
                HStack {
                    Text(formatTime(clock.position))
                    Spacer()
                    Text("-" + formatTime(max(0, player.duration - clock.position)))
                }
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.white.opacity(0.55))
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.08, green: 0.11, blue: 0.16), Color(red: 0.04, green: 0.05, blue: 0.09)], startPoint: .top, endPoint: .bottom))
        )
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(.white.opacity(0.14), lineWidth: 1))
    }

    private var clickWheel: some View {
        ZStack {
            Circle()
                .fill(Color(white: 0.92))
                .frame(width: 210, height: 210)
                .shadow(color: .black.opacity(0.35), radius: 10, y: 5)

            VStack {
                Button("LYRICS", action: onOpenLyrics)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color(white: 0.25))
                    .padding(.top, 18)
                Spacer()
                Button("AUDIO LAB", action: onOpenAudioLab)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color(white: 0.25))
                    .padding(.bottom, 18)
            }
            .frame(height: 210)

            HStack {
                Button { player.previous() } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color(white: 0.22))
                        .frame(width: 48, height: 48)
                }
                .accessibilityLabel("Previous")
                Spacer()
                Button { player.next() } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color(white: 0.22))
                        .frame(width: 48, height: 48)
                }
                .accessibilityLabel("Next")
            }
            .padding(.horizontal, 10)
            .frame(width: 210)

            Button { player.toggle() } label: {
                Circle()
                    .fill(LinearGradient(colors: [Color(white: 0.82), Color(white: 0.68)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 78, height: 78)
                    .overlay(
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(Color(white: 0.18))
                    )
                    .overlay(Circle().stroke(.black.opacity(0.1), lineWidth: 1))
            }
            .buttonStyle(.pressable(0.93))
            .accessibilityLabel(player.isPlaying ? "Pause" : "Play")

            Button(action: onOpenQueue) {
                Text("Queue")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.65))
            }
            .offset(y: 120)
        }
        .padding(.bottom, 16)
    }
}

/** Mochy-inspired live sheet to switch player layout, backdrop, visualizer and accent theme. */
struct PlayerCustomizeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("player.style") private var style = PlayerLayoutStyle.classic.rawValue
    @AppStorage("player.background") private var background = "artwork"
    @AppStorage("player.visualizer") private var visualizer = true
    @AppStorage("player.lyricsPreview") private var lyricsPreview = true
    @AppStorage("appearance.accent") private var accent = AccentPalette.rose.rawValue

    var body: some View {
        NavigationStack {
            List {
                Section("Player Layout") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(PlayerLayoutStyle.allCases) { item in
                                let selected = style == item.rawValue
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                        style = item.rawValue
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Image(systemName: item.icon)
                                            .font(.title2)
                                            .foregroundStyle(selected ? Theme.accent : Color.primary)
                                        Spacer(minLength: 0)
                                        Text(item.title).font(.subheadline.weight(.semibold))
                                        Text(item.subtitle).font(.caption2).foregroundStyle(Theme.subtle).lineLimit(1)
                                    }
                                    .padding(12)
                                    .frame(width: 128, height: 104, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(selected ? Theme.accent.opacity(0.16) : Theme.card)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(selected ? Theme.accent : Color.clear, lineWidth: 1.5)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section("Backdrop & Visuals") {
                    Picker("Background", selection: $background) {
                        Text("Animated Mesh").tag("artwork")
                        Text("Blurred Cover").tag("blur")
                        Text("Gradient").tag("gradient")
                        Text("AMOLED Black").tag("amoled")
                    }
                    Toggle("Live Audio Visualizer", isOn: $visualizer)
                    Toggle("Lyrics Preview Line", isOn: $lyricsPreview)
                }

                Section("App Accent Color") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(AccentPalette.allCases) { p in
                                let selected = accent == p.rawValue
                                Button { accent = p.rawValue } label: {
                                    VStack(spacing: 6) {
                                        Circle()
                                            .fill(p.color)
                                            .frame(width: 34, height: 34)
                                            .overlay {
                                                if selected {
                                                    Image(systemName: "checkmark")
                                                        .font(.caption.weight(.bold))
                                                        .foregroundStyle(.white)
                                                }
                                            }
                                        Text(p.title.components(separatedBy: " ").last ?? p.title)
                                            .font(.caption2)
                                            .foregroundStyle(selected ? Color.primary : Theme.subtle)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Customize Player")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
