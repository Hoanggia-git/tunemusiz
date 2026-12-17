import OpenTuneCore
import SwiftUI

/** The parts of the library, each a page of its own. */
enum LibrarySection: String, CaseIterable, Hashable {
    case playlists = "Playlists", liked = "Liked", albums = "Albums", downloads = "Downloaded", history = "History"

    var title: String { self == .liked ? "Liked Songs" : rawValue }

    var icon: String {
        switch self {
        case .playlists: return "music.note.list"
        case .liked: return "heart"
        case .albums: return "square.stack"
        case .downloads: return "arrow.down.circle"
        case .history: return "clock"
        }
    }
}

/** Library: Mochy-style Listening Time + Recap banner, 2x2 Bento stats grid, and Recently Added. */
struct LibraryView: View {
    @EnvironmentObject private var library: Library
    @State private var showRecap = false

    private var bentoSections: [LibrarySection] { [.liked, .playlists, .albums, .downloads] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                listeningStatsCard
                    .padding(.horizontal)
                    .padding(.top, 6)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(bentoSections, id: \.self) { section in
                        NavigationLink(value: Route.library(section)) {
                            bentoCard(section)
                        }
                        .buttonStyle(.pressable(0.97))
                        .accessibilityIdentifier(section.rawValue)
                    }
                }
                .padding(.horizontal)

                NavigationLink(value: Route.library(.history)) { row(.history) }
                    .buttonStyle(RowButtonStyle())
                    .accessibilityIdentifier(LibrarySection.history.rawValue)
                    .padding(.horizontal)

                recentlyAdded
            }
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle("Library")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(value: Route.settings) { Image(systemName: "gearshape") }
                    .accessibilityLabel("Settings")
            }
        }
        .sheet(isPresented: $showRecap) { ListeningRecapSheet() }
    }

    private var totalListeningLabel: (hours: Int, mins: Int) {
        let totalMs = library.listens.reduce(Int64(0)) { acc, r in
            let ms = r.listenedMs ?? r.song.durationMs
            return acc + (ms > 0 ? ms : r.song.durationMs)
        }
        let totalMin = Int(totalMs / 60_000)
        return (totalMin / 60, totalMin % 60)
    }

    private var listeningStatsCard: some View {
        let t = totalListeningLabel
        return Button { showRecap = true } label: {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(t.hours)").font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                        Text("h").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.subtle)
                        Text("\(t.mins)").font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit()).padding(.leading, 4)
                        Text("m").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.subtle)
                    }
                    .foregroundStyle(Color.primary)
                    Text("Total listening time · View Recap >")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.subtle)
                }
                Spacer()
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Theme.accent.opacity(0.14)))
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 0.7)
            )
        }
        .buttonStyle(.pressable(0.98))
    }

    private func bentoCard(_ section: LibrarySection) -> some View {
        let count = sectionCount(section)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: section.icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.accent.opacity(0.14)))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(uiColor: .tertiaryLabel))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(count)")
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(Color.primary)
                Text(section.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.subtle)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 0.7)
        )
    }

    private func sectionCount(_ section: LibrarySection) -> Int {
        switch section {
        case .liked: return library.liked.count
        case .playlists: return library.playlists.count
        case .albums: return library.saved.count
        case .downloads: return library.downloads.count
        case .history: return library.historyCount
        }
    }

    private func row(_ section: LibrarySection) -> some View {
        HStack(spacing: 14) {
            Image(systemName: section.icon).font(.title3).foregroundStyle(Theme.accent).frame(width: 28)
            Text(section.title).font(.title3).foregroundStyle(Color.primary)
            Spacer()
            Image(systemName: "chevron.right").font(.subheadline.weight(.semibold)).foregroundStyle(Color(uiColor: .tertiaryLabel))
        }
        .padding(.vertical, 11)
        .overlay(alignment: .bottom) { Theme.separator.frame(height: 0.5).padding(.leading, 42) }
        .contentShape(Rectangle())
    }

    /** Albums and playlists saved or made here, newest first. */
    private var added: [Added] {
        let saved = library.saved.map {
            Added(id: "s:" + $0.browseId, title: $0.title, subtitle: $0.subtitle, date: $0.savedAt,
                  route: .collection(browseId: $0.browseId, title: $0.title), cover: .art($0.thumbnailUrl))
        }
        let made = library.playlists.map {
            Added(id: "p:" + $0.id, title: $0.name, subtitle: "Playlist", date: $0.createdAt, route: .playlist(id: $0.id), cover: .playlist($0))
        }
        return Array((saved + made).sorted { $0.date > $1.date }.prefix(12))
    }

    @ViewBuilder private var recentlyAdded: some View {
        let items = added
        if !items.isEmpty {
            Text("Recently Added").font(.title2.bold()).foregroundStyle(Color.primary)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal)
                .padding(.top, 30)
                .padding(.bottom, 12)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)],
                      alignment: .leading, spacing: 22) {
                ForEach(items) { item in
                    NavigationLink(value: item.route) { AddedTile(item: item) }
                        .buttonStyle(.pressable)
                }
            }
            .padding(.horizontal)
        }
    }
}

/** Something in Recently Added. */
private struct Added: Identifiable {
    enum Cover { case art(String?), playlist(LocalPlaylist) }
    let id: String
    let title: String
    let subtitle: String
    let date: Date
    let route: Route
    let cover: Cover
}

private struct AddedTile: View {
    let item: Added

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Group {
                switch item.cover {
                case let .art(url): Artwork(url: url, size: Art.card, corner: Metrics.shelfCorner).aspectRatio(1, contentMode: .fit)
                case let .playlist(p): PlaylistCover(playlist: p)
                }
            }
            .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title).font(.footnote).foregroundStyle(Color.primary).lineLimit(1)
                Text(item.subtitle).font(.footnote).foregroundStyle(Theme.subtle).lineLimit(1)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/** One part of the library: playlists, liked songs, saved albums, downloads or history. */
struct LibrarySectionView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var library: Library
    @Environment(\.openRoute) private var openRoute
    let section: LibrarySection
    @State private var confirmClear = false
    @State private var naming = false
    @State private var newName = ""
    @State private var importing = false

    var body: some View {
        List {
            switch section {
            case .playlists: playlists
            case .liked: liked
            case .albums: albums
            case .downloads: downloads
            case .history: history
            }
        }
        .listStyle(.plain)
        .navigationTitle(section.title)
        .confirmationDialog("Clear listening history?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Clear", role: .destructive) { library.clearHistory() }
        }
        .alert("New playlist", isPresented: $naming) {
            TextField("Name", text: $newName)
            Button("Create") {
                let id = library.createPlaylist(newName)
                newName = ""
                openRoute?(.playlist(id: id))
            }
            Button("Cancel", role: .cancel) { newName = "" }
        }
        // A finished import is cleared once the sheet is gone, however it was closed.
        .sheet(isPresented: $importing, onDismiss: { PlaylistImporter.shared.dismiss() }) {
            ImportView(library: library) { openRoute?(.playlist(id: $0)) }
        }
    }

    @ViewBuilder private var playlists: some View {
        Button { naming = true } label: { actionRow("New Playlist…", "plus") }
            .buttonStyle(RowButtonStyle())
        Button { importing = true } label: { actionRow("Import from Spotify", "square.and.arrow.down") }
            .buttonStyle(RowButtonStyle())
        ForEach(library.playlists) { p in
            Button { openRoute?(.playlist(id: p.id)) } label: {
                coverRow(title: p.name, subtitle: songCount(p.songs.count)) { PlaylistCover(playlist: p, corner: 6) }
            }
            .buttonStyle(RowButtonStyle())
            .swipeActions { Button(role: .destructive) { library.deletePlaylist(p.id) } label: { Label("Delete", systemImage: "trash") } }
        }
        if library.playlists.isEmpty {
            empty("No Playlists Yet", "Make one here, or add a song to one from its menu.")
        }
    }

    @ViewBuilder private var liked: some View {
        if library.liked.isEmpty {
            empty("No Liked Songs Yet", "Tap the heart in the player to keep a song here.")
        } else {
            playShuffle(library.liked, source: "liked")
            Button { library.downloadAll(library.liked) } label: { actionRow("Download All", "arrow.down.circle") }
                .buttonStyle(RowButtonStyle())
            ForEach(Array(library.liked.enumerated()), id: \.element.videoId) { i, song in
                SongRow(song: song) { player.play(library.liked, from: i, source: "liked") }
            }
            footer(songsFooter(library.liked))
        }
    }

    @ViewBuilder private var albums: some View {
        if library.saved.isEmpty {
            empty("No Saved Albums or Playlists", "Tap + at the top of an album or playlist to keep it here.")
        } else {
            ForEach(library.saved) { item in
                Button { openRoute?(.collection(browseId: item.browseId, title: item.title)) } label: {
                    coverRow(title: item.title, subtitle: item.subtitle) { Artwork(url: item.thumbnailUrl, corner: 6) }
                }
                .buttonStyle(RowButtonStyle())
                .swipeActions { Button(role: .destructive) { library.toggleSaved(item) } label: { Label("Remove", systemImage: "minus.circle") } }
            }
        }
    }

    @ViewBuilder private var downloads: some View {
        let songs = library.downloads.map(\.song)
        if songs.isEmpty && library.downloading.isEmpty {
            empty("Nothing Downloaded", "Choose Download in a song's menu, or Download all on an album, to listen without the internet.")
        } else {
            if !songs.isEmpty { playShuffle(songs) }
            if !library.downloading.isEmpty {
                Text("Downloading \(library.downloading.count)…").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
            }
            ForEach(Array(songs.enumerated()), id: \.element.videoId) { i, song in
                SongRow(song: song) { player.play(songs, from: i) }
                    .swipeActions { Button(role: .destructive) { library.removeDownload(song.videoId) } label: { Label("Remove", systemImage: "trash") } }
            }
            if !songs.isEmpty {
                footer("\(songsFooter(songs)) · \(ByteCountFormatter.string(fromByteCount: library.downloadedBytes, countStyle: .file)) on this phone")
            }
        }
    }

    @ViewBuilder private var history: some View {
        let history = library.history
        if history.isEmpty {
            empty("Nothing Played Yet", "Songs you listen to show up here. They stay on this phone.")
        } else {
            ForEach(Array(history.enumerated()), id: \.offset) { _, record in
                SongRow(song: record.song) { player.play([record.song]) }
            }
            Button("Clear History", role: .destructive) { confirmClear = true }
                .frame(maxWidth: .infinity)
                .listRowSeparator(.hidden)
                .padding(.vertical, 8)
        }
    }

    private func playShuffle(_ songs: [Song], source: String? = nil) -> some View {
        PlayShuffleButtons(play: { player.play(songs, source: source) }, shuffle: { player.playShuffled(songs, source: source) })
            .padding(.vertical, 6)
            .listRowSeparator(.hidden)
    }

    /** "New Playlist…" and the like: the app's colour on a grey square, as the first rows of the list. */
    private func actionRow(_ title: String, _ icon: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Theme.card)
                Image(systemName: icon).font(.title2).foregroundStyle(Theme.accent)
            }
            .frame(width: 56, height: 56)
            Text(title).font(.body).foregroundStyle(Theme.accent)
            Spacer()
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }

    private func coverRow<Cover: View>(title: String, subtitle: String, @ViewBuilder cover: () -> Cover) -> some View {
        HStack(spacing: 12) {
            cover().frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body).foregroundStyle(Color.primary).lineLimit(1)
                Text(subtitle).font(.subheadline).foregroundStyle(Theme.subtle).lineLimit(1)
            }
            Spacer()
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }

    private func footer(_ text: String) -> some View {
        Text(text).font(.footnote).foregroundStyle(Theme.subtle).listRowSeparator(.hidden)
    }

    private func empty(_ title: String, _ message: String) -> some View {
        EmptyNote(icon: section.icon, title: title, message: message).listRowSeparator(.hidden)
    }
}

/** A playlist made on the phone: play it, reorder it, rename it, download it. */
struct LocalPlaylistView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var renaming = false
    @State private var name = ""
    @State private var confirmDelete = false
    @State private var titleShown = false
    @State private var barBottom: CGFloat = 100

    var body: some View {
        Group {
            if let p = library.playlist(id) {
                List {
                    header(p).listRowSeparator(.hidden)
                    ForEach(Array(p.songs.enumerated()), id: \.element.videoId) { i, song in
                        SongRow(song: song, inPlaylist: id) { player.play(p.songs, from: i, source: id) }
                    }
                    .onDelete { offsets in offsets.map { p.songs[$0].videoId }.forEach { library.remove($0, from: id) } }
                    .onMove { from, to in
                        var songs = p.songs
                        songs.move(fromOffsets: from, toOffset: to)
                        library.reorder(id, songs)
                    }
                    if p.songs.isEmpty {
                        Text("Add songs from any song's menu: Add to playlist.")
                            .font(.subheadline).foregroundStyle(Theme.subtle).frame(maxWidth: .infinity).padding(.vertical, 30)
                            .listRowSeparator(.hidden)
                    } else {
                        Text(songsFooter(p.songs)).font(.footnote).foregroundStyle(Theme.subtle).listRowSeparator(.hidden)
                    }
                }
                .listStyle(.plain)
                .onGlobalFrame { f in if f.minY > 0, f.minY != barBottom { barBottom = f.minY } }
                .navigationTitle(titleShown ? p.name : "")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        EditButton()
                        Menu {
                            Button { name = p.name; renaming = true } label: { Label("Rename", systemImage: "pencil") }
                            Button { library.downloadAll(p.songs) } label: { Label("Download all", systemImage: "arrow.down.circle") }
                            Button(role: .destructive) { confirmDelete = true } label: { Label("Delete playlist", systemImage: "trash") }
                        } label: { Image(systemName: "ellipsis.circle") }
                        .accessibilityLabel("More")
                    }
                }
            } else {
                Text("This playlist was deleted.").foregroundStyle(Theme.subtle)
            }
        }
        .background(Theme.background)
        .alert("Rename playlist", isPresented: $renaming) {
            TextField("Name", text: $name)
            Button("Save") { library.renamePlaylist(id, to: name) }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete this playlist?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                library.deletePlaylist(id)
                dismiss()
            }
        }
    }

    private func header(_ p: LocalPlaylist) -> some View {
        VStack(spacing: 0) {
            PageHeader(title: p.name, meta: "Playlist", titleMoved: { y in
                let shown = y < barBottom
                if shown != titleShown { titleShown = shown }
            }) {
                PlaylistCover(playlist: p, corner: Metrics.pageCorner)
            }
            PlayShuffleButtons(play: { player.play(p.songs, source: p.id) }, shuffle: { player.playShuffled(p.songs, source: p.id) })
                .padding(.top, 20)
                .padding(.bottom, 6)
                .disabled(p.songs.isEmpty)
                .opacity(p.songs.isEmpty ? 0.5 : 1)
        }
    }
}

/** Mochy-style Listening Recap card (Screenshot 6 left): top artists & songs on a vibrant gradient. */
struct ListeningRecapSheet: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var player: Player
    @Environment(\.dismiss) private var dismiss

    private struct ArtistStat {
        let name: String
        let count: Int
        let artwork: String?
    }

    private struct SongStat {
        let song: Song
        let count: Int
    }

    private var topArtists: [ArtistStat] {
        var counts: [String: (count: Int, artwork: String?)] = [:]
        for r in library.listens where !r.song.artist.isEmpty {
            let cur = counts[r.song.artist]
            counts[r.song.artist] = ((cur?.count ?? 0) + 1, cur?.artwork ?? r.song.thumbnailUrl)
        }
        let list = counts.map { ArtistStat(name: $0.key, count: $0.value.count, artwork: $0.value.artwork) }
        return Array(list.sorted { $0.count > $1.count }.prefix(3))
    }

    private var topSongs: [SongStat] {
        var counts: [String: SongStat] = [:]
        for r in library.listens {
            let cur = counts[r.song.videoId]
            counts[r.song.videoId] = SongStat(song: r.song, count: (cur?.count ?? 0) + 1)
        }
        return Array(counts.values.sorted { $0.count > $1.count }.prefix(5))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.45, green: 0.16, blue: 0.58),
                        Color(red: 0.24, green: 0.14, blue: 0.46),
                        Color(red: 0.08, green: 0.12, blue: 0.28),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        HStack(alignment: .top, spacing: 14) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Again\nand\nagain")
                                    .font(.system(size: 36, weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("Your top artists & tracks on this iPhone")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.75))
                            }
                            Spacer()
                            VStack(spacing: 12) {
                                ForEach(Array(topArtists.enumerated()), id: \.offset) { _, a in
                                    VStack(spacing: 4) {
                                        Artwork(url: a.artwork, size: Art.card, corner: 0, circle: true)
                                            .frame(width: 72, height: 72)
                                            .overlay(Circle().stroke(.white.opacity(0.45), lineWidth: 1.5))
                                        Text(a.name)
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                            .frame(width: 84)
                                    }
                                }
                            }
                        }
                        .padding(.top, 12)

                        if !topSongs.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("On Repeat")
                                    .font(.title3.weight(.bold))
                                    .foregroundStyle(.white)
                                ForEach(Array(topSongs.enumerated()), id: \.element.song.videoId) { idx, entry in
                                    Button {
                                        player.play(topSongs.map(\.song), from: idx)
                                        dismiss()
                                    } label: {
                                        HStack(spacing: 12) {
                                            Text("\(idx + 1)")
                                                .font(.headline.monospacedDigit())
                                                .foregroundStyle(.white.opacity(0.7))
                                                .frame(width: 22)
                                            Artwork(url: entry.song.thumbnailUrl, size: Art.row, corner: 8)
                                                .frame(width: 46, height: 46)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(entry.song.title).font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                                                Text("\(entry.song.artist) · \(entry.count) plays").font(.caption).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                                            }
                                            Spacer()
                                        }
                                        .padding(10)
                                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white.opacity(0.12)))
                                    }
                                    .buttonStyle(.pressable(0.98))
                                }
                            }
                        } else {
                            Text("Play a few songs and your Listening Recap will appear here.")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.75))
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white.opacity(0.1)))
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Recap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(.white)
                }
            }
        }
    }
}
