import OpenTuneCore
import SwiftUI

/** Mochy-inspired player layouts (Screenshots 2 & 5). */
enum PlayerLayoutStyle: String, CaseIterable, Identifiable {
    case classic
    case poster
    case turntable
    case ipod
    case bedside
    case lyrics

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: return "Mochy Main"
        case .poster: return "Poster"
        case .turntable: return "Turntable"
        case .ipod: return "Cover Flow"
        case .bedside: return "Bedside"
        case .lyrics: return "Lyrics"
        }
    }

    var subtitle: String {
        switch self {
        case .classic: return "Faded art & pill dock"
        case .poster: return "Big lyrics & side pills"
        case .turntable: return "Spinning vinyl disc"
        case .ipod: return "3D iPod Cover Flow"
        case .bedside: return "Minimal clock view"
        case .lyrics: return "Full lyric flow"
        }
    }

    var icon: String {
        switch self {
        case .classic: return "rectangle.portrait.topthird.inset.filled"
        case .poster: return "sparkles.rectangle.stack"
        case .turntable: return "record.circle"
        case .ipod: return "ipod"
        case .bedside: return "clock.fill"
        case .lyrics: return "quote.bubble.fill"
        }
    }
}

/** Organic multi-bar audio visualizer that animates smoothly while music plays. */
struct AudioVisualizerView: View {
    let playing: Bool
    var barCount: Int = 28
    var maxHeight: CGFloat = 20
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

/**
 * Mochy Main artwork stage (Screenshots 2 & 5 left):
 * full-bleed faded artwork when coverRounding == 0, or sleek rounded cover with subtle glow.
 */
struct MochyMainArtworkStage: View {
    let artworkUrl: String?
    let songTitle: String?
    let playing: Bool
    let coverRounding: Double
    let coverDrag: CGFloat
    let onLike: () -> Void
    let onNext: () -> Void
    let onPrevious: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let radius = CGFloat(coverRounding)
            Group {
                if radius <= 2 {
                    Artwork(url: artworkUrl, size: Art.player, corner: 0)
                        .frame(width: w, height: h)
                        .clipped()
                        .mask(
                            LinearGradient(
                                stops: [
                                    .init(color: .black, location: 0),
                                    .init(color: .black, location: 0.66),
                                    .init(color: .clear, location: 1.0),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                } else {
                    let side = min(w, h)
                    Artwork(url: artworkUrl, size: Art.player, corner: radius)
                        .frame(width: side, height: side)
                        .scaleEffect(playing ? 1.0 : 0.90)
                        .shadow(color: .black.opacity(playing ? 0.48 : 0.25), radius: playing ? 26 : 12, y: 14)
                }
            }
            .offset(x: coverDrag)
            .rotation3DEffect(.degrees(Double(coverDrag / 20)), axis: (0, 1, 0), perspective: 0.65)
            .animation(.spring(response: 0.45, dampingFraction: 0.74), value: playing)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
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
            .accessibilityLabel(songTitle.map { "Cover of \($0)" } ?? "Cover")
        }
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

/**
 * Mochy Poster style (Screenshot 5 middle):
 * framed cover at top, oversized bold synced lyrics below, track info bottom-left,
 * and vertical glass control stack on the bottom-right.
 */
struct PosterPlayerStage: View {
    @EnvironmentObject private var clock: PlaybackClock
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var library: Library
    let showVisualizer: Bool
    let coverRounding: Double
    let onOpenLyrics: () -> Void
    let onOpenAudioLab: () -> Void
    let onOpenCustomize: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let song = player.current {
                Text(song.title.uppercased())
                    .font(.caption2.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.65))
                    .frame(maxWidth: .infinity, alignment: .center)
            }

            GeometryReader { geo in
                let side = min(geo.size.width * 0.88, geo.size.height)
                Artwork(url: player.current?.thumbnailUrl, size: Art.player, corner: max(12, CGFloat(coverRounding)))
                    .frame(width: side, height: side)
                    .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
                    .scaleEffect(player.isPlaying ? 1 : 0.94)
                    .animation(.spring(response: 0.45, dampingFraction: 0.72), value: player.isPlaying)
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
                AudioVisualizerView(playing: player.isPlaying, barCount: 34, maxHeight: 16, tint: .white)
            }

            HStack(alignment: .bottom, spacing: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    lyricHighlight
                        .onTapGesture(perform: onOpenLyrics)
                    Spacer(minLength: 0)
                    if let song = player.current {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(song.artist)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.white.opacity(0.65))
                                .lineLimit(1)
                            Text(song.title)
                                .font(.headline.weight(.bold))
                                .lineLimit(1)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                verticalPillControls
            }
            .frame(height: 156)
        }
        .padding(.top, 4)
    }

    @ViewBuilder private var lyricHighlight: some View {
        if case let .synced(lines, _)? = player.lyrics {
            let at = lines.activeIndex(Int64(clock.position * 1000))
            let current = lines.indices.contains(at) ? lines[at].text : ""
            let next = lines.indices.contains(at + 1) ? lines[at + 1].text : ""
            VStack(alignment: .leading, spacing: 4) {
                Text(current.isEmpty ? "♪ ♪ ♪" : current)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(3)
                if !next.isEmpty {
                    Text(next)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.45))
                        .lineLimit(2)
                }
            }
        } else {
            Text(player.current?.title ?? "")
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(3)
        }
    }

    private var verticalPillControls: some View {
        VStack(spacing: 12) {
            if let song = player.current {
                Button { library.toggleLike(song) } label: {
                    Image(systemName: library.isLiked(song) ? "heart.fill" : "heart")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 40, height: 34)
                }
                .buttonStyle(.pressable(0.9))
            }
            Button { player.previous() } label: {
                Image(systemName: "backward.fill").font(.system(size: 15)).frame(width: 40, height: 30)
            }
            Button { player.toggle() } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 18, weight: .bold))
                    .frame(width: 40, height: 34)
            }
            Button { player.next() } label: {
                Image(systemName: "forward.fill").font(.system(size: 15)).frame(width: 40, height: 30)
            }
        }
        .foregroundStyle(.white)
        .padding(.vertical, 8)
        .background(Capsule().fill(.white.opacity(0.14)))
        .overlay(Capsule().stroke(.white.opacity(0.22), lineWidth: 0.7))
        .contextMenu {
            Button(action: onOpenAudioLab) { Label("Audio Lab", systemImage: "slider.vertical.3") }
            Button(action: onOpenCustomize) { Label("Customize Style", systemImage: "paintbrush") }
        }
    }
}

/**
 * Mochy iPod Classic Cover Flow (Screenshot 2 right):
 * silver/white chassis with top Cover Flow LCD screen (tilted prev/current/next covers + reflection)
 * and white tactile Click Wheel.
 */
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
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.94), Color(white: 0.84)], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(.white.opacity(0.65), lineWidth: 1.2)
        )
        .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
        .padding(.vertical, 4)
    }

    private var prevSong: Song? {
        player.index > 0 && player.queue.indices.contains(player.index - 1) ? player.queue[player.index - 1] : nil
    }

    private var nextSong: Song? {
        player.queue.indices.contains(player.index + 1) ? player.queue[player.index + 1] : nil
    }

    private var lcdScreen: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Cover Flow")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color(white: 0.18))
                Spacer()
                if audioLab.config.hasActiveDSP {
                    Text("EQ")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(Theme.accent))
                }
                Image(systemName: player.isPlaying ? "play.fill" : "pause.fill")
                    .font(.caption2)
                    .foregroundStyle(Color(red: 0.15, green: 0.45, blue: 0.88))
                Image(systemName: "battery.100")
                    .font(.caption2)
                    .foregroundStyle(Color(red: 0.2, green: 0.65, blue: 0.25))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                LinearGradient(colors: [Color(white: 0.93), Color(white: 0.82)], startPoint: .top, endPoint: .bottom)
            )

            ZStack {
                if let prev = prevSong {
                    Artwork(url: prev.thumbnailUrl, size: Art.card, corner: 4)
                        .frame(width: 96, height: 96)
                        .rotation3DEffect(.degrees(46), axis: (0, 1, 0), perspective: 0.5)
                        .offset(x: -92)
                        .opacity(0.72)
                }
                if let next = nextSong {
                    Artwork(url: next.thumbnailUrl, size: Art.card, corner: 4)
                        .frame(width: 96, height: 96)
                        .rotation3DEffect(.degrees(-46), axis: (0, 1, 0), perspective: 0.5)
                        .offset(x: 92)
                        .opacity(0.72)
                }
                VStack(spacing: 0) {
                    Artwork(url: player.current?.thumbnailUrl, size: Art.player, corner: 4)
                        .frame(width: 112, height: 112)
                        .shadow(color: .black.opacity(0.28), radius: 8, y: 4)
                    Artwork(url: player.current?.thumbnailUrl, size: Art.row, corner: 4)
                        .frame(width: 112, height: 22)
                        .scaleEffect(y: -1)
                        .opacity(0.22)
                        .mask(LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom))
                }
            }
            .frame(height: 138)
            .clipped()

            VStack(spacing: 2) {
                Text(player.current?.title ?? "Not Playing")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color(white: 0.12))
                    .lineLimit(1)
                Text(player.current?.artist ?? "")
                    .font(.caption)
                    .foregroundStyle(Color(white: 0.42))
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)

            let frac = player.duration > 0 ? min(1, max(0, clock.position / player.duration)) : 0
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(white: 0.86))
                    Capsule().fill(Color(red: 0.2, green: 0.5, blue: 0.95)).frame(width: geo.size.width * CGFloat(frac))
                }
            }
            .frame(height: 5)
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color(white: 0.22), lineWidth: 2.5))
    }

    private var clickWheel: some View {
        ZStack {
            Circle()
                .fill(Color.white)
                .frame(width: 204, height: 204)
                .shadow(color: .black.opacity(0.14), radius: 8, y: 3)

            VStack {
                Button("MENU", action: onOpenLyrics)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color(white: 0.48))
                    .padding(.top, 18)
                Spacer()
                Button { player.toggle() } label: {
                    Image(systemName: "playpause.fill")
                        .font(.caption2)
                        .foregroundStyle(Color(white: 0.48))
                }
                .padding(.bottom, 18)
            }
            .frame(height: 204)

            HStack {
                Button { player.previous() } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(white: 0.48))
                        .frame(width: 48, height: 48)
                }
                .accessibilityLabel("Previous")
                Spacer()
                Button { player.next() } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(white: 0.48))
                        .frame(width: 48, height: 48)
                }
                .accessibilityLabel("Next")
            }
            .padding(.horizontal, 10)
            .frame(width: 204)

            Button { player.toggle() } label: {
                Circle()
                    .fill(LinearGradient(colors: [Color(white: 0.90), Color(white: 0.80)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 74, height: 74)
                    .overlay(Circle().stroke(Color(white: 0.72), lineWidth: 1))
            }
            .buttonStyle(.pressable(0.94))
            .accessibilityLabel(player.isPlaying ? "Pause" : "Play")

            HStack(spacing: 18) {
                Button("Audio Lab", action: onOpenAudioLab)
                Button("Queue", action: onOpenQueue)
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(Color(white: 0.35))
            .offset(y: 118)
        }
        .padding(.bottom, 16)
    }
}

/** Mochy Bedside Clock stage (Screenshot 2 top-right): live analog dial + blurred cover card. */
struct BedsideClockStage: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var library: Library
    let onOpenAudioLab: () -> Void
    let onOpenCustomize: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                analogClock(date: context.date)
                    .frame(width: 196, height: 196)
            }

            if let song = player.current {
                HStack(spacing: 14) {
                    Artwork(url: song.thumbnailUrl, size: Art.card, corner: 12)
                        .frame(width: 68, height: 68)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(song.title).font(.headline).lineLimit(1)
                        Text(song.artist).font(.subheadline).foregroundStyle(.white.opacity(0.68)).lineLimit(1)
                    }
                    Spacer()
                    Button { library.toggleLike(song) } label: {
                        Image(systemName: library.isLiked(song) ? "heart.fill" : "heart")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(library.isLiked(song) ? Theme.accent : .white)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(.white.opacity(0.14)))
                    }
                    .buttonStyle(.pressable(0.9))
                    SongMenu(song: song, inPlayer: true, onOpenAudioLab: onOpenAudioLab, onOpenCustomize: onOpenCustomize)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.white.opacity(0.12), lineWidth: 0.7))
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func analogClock(date: Date) -> some View {
        let cal = Calendar.current
        let sec = Double(cal.component(.second, from: date))
        let minute = Double(cal.component(.minute, from: date)) + sec / 60.0
        let hr = Double(cal.component(.hour, from: date) % 12) + minute / 60.0

        return ZStack {
            Circle().fill(Color.black.opacity(0.45))
            ForEach(0..<48, id: \.self) { tick in
                let major = tick % 4 == 0
                Rectangle()
                    .fill(.white.opacity(major ? 0.85 : 0.35))
                    .frame(width: major ? 2 : 1, height: major ? 11 : 6)
                    .offset(y: -86)
                    .rotationEffect(.degrees(Double(tick) * 7.5))
            }
            Rectangle()
                .fill(.white)
                .frame(width: 3.5, height: 48)
                .offset(y: -24)
                .rotationEffect(.degrees(hr * 30.0))
            Rectangle()
                .fill(.white.opacity(0.85))
                .frame(width: 2.5, height: 68)
                .offset(y: -34)
                .rotationEffect(.degrees(minute * 6.0))
            Circle().fill(.white).frame(width: 8, height: 8)
        }
        .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))
    }
}

/**
 * Mochy Styles & Customize Sheet (Screenshots 1 & 5):
 * Horizontal live miniature style cards, interactive Cover Rounding preview,
 * Backdrop, Visualizer, and App Accent Color.
 */
struct PlayerCustomizeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("player.style") private var style = PlayerLayoutStyle.classic.rawValue
    @AppStorage("player.background") private var background = "artwork"
    @AppStorage("player.visualizer") private var visualizer = true
    @AppStorage("player.lyricsPreview") private var lyricsPreview = true
    @AppStorage("player.coverRounding") private var coverRounding = 0.0
    @AppStorage("appearance.accent") private var accent = AccentPalette.rose.rawValue

    var body: some View {
        NavigationStack {
            List {
                Section("Styles") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(PlayerLayoutStyle.allCases) { item in
                                let selected = style == item.rawValue
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                        style = item.rawValue
                                    }
                                } label: {
                                    VStack(spacing: 8) {
                                        stylePreviewCard(item, selected: selected)
                                        Text(item.title)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(selected ? Theme.accent : Color.primary)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section("Cover Rounding") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Cover rounding").font(.caption).foregroundStyle(Theme.subtle)
                                Text(coverRounding <= 2 ? "Full Bleed (0px)" : "\(Int(coverRounding))px")
                                    .font(.title3.weight(.bold).monospacedDigit())
                            }
                            Spacer()
                            RoundedRectangle(cornerRadius: CGFloat(coverRounding), style: .continuous)
                                .fill(Theme.accent.opacity(0.25))
                                .frame(width: 58, height: 58)
                                .overlay(
                                    RoundedRectangle(cornerRadius: CGFloat(coverRounding), style: .continuous)
                                        .stroke(Theme.accent, lineWidth: 2)
                                )
                        }
                        Slider(value: $coverRounding, in: 0...28, step: 2)
                            .tint(Theme.accent)
                    }
                    .padding(.vertical, 4)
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
        .presentationDetents([.large])
    }

    private func stylePreviewCard(_ item: PlayerLayoutStyle, selected: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.06)], startPoint: .top, endPoint: .bottom))
            VStack(spacing: 8) {
                switch item {
                case .classic:
                    RoundedRectangle(cornerRadius: 8).fill(Theme.accent.opacity(0.45)).frame(height: 62)
                    RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.7)).frame(width: 72, height: 6)
                    RoundedRectangle(cornerRadius: 2).fill(.white.opacity(0.35)).frame(height: 3)
                    HStack(spacing: 12) {
                        Image(systemName: "backward.fill")
                        Image(systemName: "pause.fill")
                        Image(systemName: "forward.fill")
                    }
                    .font(.caption)
                case .poster:
                    RoundedRectangle(cornerRadius: 10).fill(Color.teal.opacity(0.45)).frame(width: 68, height: 68)
                    Text("Lyrics\nflow")
                        .font(.caption.weight(.heavy))
                        .frame(maxWidth: .infinity, alignment: .leading)
                case .turntable:
                    Circle().fill(Color.black).frame(width: 74, height: 74)
                        .overlay(Circle().fill(Theme.accent.opacity(0.6)).frame(width: 34, height: 34))
                        .overlay(Circle().stroke(.white.opacity(0.2), lineWidth: 1))
                    RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.65)).frame(width: 60, height: 5)
                case .ipod:
                    RoundedRectangle(cornerRadius: 6).fill(.white).frame(width: 72, height: 48)
                        .overlay(RoundedRectangle(cornerRadius: 3).fill(Theme.accent.opacity(0.5)).frame(width: 28, height: 28))
                    Circle().fill(.white.opacity(0.9)).frame(width: 54, height: 54)
                        .overlay(Circle().fill(Color(white: 0.78)).frame(width: 20, height: 20))
                case .bedside:
                    Circle().stroke(.white.opacity(0.6), lineWidth: 2).frame(width: 64, height: 64)
                        .overlay(Image(systemName: "clock").font(.title3))
                    RoundedRectangle(cornerRadius: 6).fill(.white.opacity(0.14)).frame(height: 22)
                case .lyrics:
                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.3)).frame(width: 64, height: 6)
                        RoundedRectangle(cornerRadius: 3).fill(.white).frame(width: 82, height: 8)
                        RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.3)).frame(width: 54, height: 6)
                    }
                }
            }
            .foregroundStyle(.white)
            .padding(12)
        }
        .frame(width: 112, height: 158)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(selected ? Theme.accent : Color.primary.opacity(0.12), lineWidth: selected ? 2.5 : 0.8)
        )
    }
}
