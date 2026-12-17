import SwiftUI

/** Local appearance preferences; shared by the app and its player. */
struct AppearanceView: View {
    @AppStorage("appearance.scheme") private var scheme = "system"
    @AppStorage("appearance.accent") private var accent = AccentPalette.rose.rawValue
    @AppStorage("appearance.font") private var font = "system"
    @AppStorage("appearance.weight") private var weight = "regular"
    @AppStorage("player.style") private var playerStyle = PlayerLayoutStyle.classic.rawValue
    @AppStorage("player.background") private var background = "artwork"
    @AppStorage("player.coverRounding") private var coverRounding = 0.0
    @AppStorage("player.visualizer") private var visualizer = true
    @AppStorage("player.lyricsPreview") private var lyricsPreview = true
    @State private var showAudioLab = false

    var body: some View {
        Form {
            Section {
                Picker("Appearance", selection: $scheme) {
                    Text("Automatic").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                Picker("Accent color", selection: $accent) {
                    ForEach(AccentPalette.allCases) { p in
                        Text(p.title).tag(p.rawValue)
                    }
                }
            } footer: {
                Text("The player always shows on the colours of what's playing.")
            }
            Section("Fonts & readability") {
                Picker("Font", selection: $font) {
                    Text("System sans").tag("system")
                    Text("Rounded").tag("rounded")
                    Text("Serif").tag("serif")
                    Text("Monospace").tag("monospaced")
                }
                Picker("Text weight", selection: $weight) {
                    Text("Regular").tag("regular")
                    Text("Medium").tag("medium")
                    Text("Bold").tag("bold")
                }
                Text("NepTune").font(.system(size: 28, weight: chosenWeight, design: chosenDesign))
            }
            Section("Player") {
                Picker("Layout style", selection: $playerStyle) {
                    ForEach(PlayerLayoutStyle.allCases) { s in
                        Text(s.title).tag(s.rawValue)
                    }
                }
                Picker("Background", selection: $background) {
                    Text("Animated Mesh").tag("artwork")
                    Text("Blurred Cover").tag("blur")
                    Text("Gradient").tag("gradient")
                    Text("AMOLED black").tag("amoled")
                }
                HStack {
                    Text("Cover rounding")
                    Slider(value: $coverRounding, in: 0...28, step: 2)
                    Text(coverRounding <= 2 ? "Full" : "\(Int(coverRounding))px")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Theme.subtle)
                        .frame(width: 40, alignment: .trailing)
                }
                Toggle("Live audio visualizer", isOn: $visualizer)
                Toggle("Lyrics preview", isOn: $lyricsPreview)
            }
            Section("Sound & Equalizer") {
                Button { showAudioLab = true } label: {
                    Label("Audio Lab (10-Band EQ, Remix & 8D)", systemImage: "slider.vertical.3")
                }
            }
        }
        .navigationTitle("Settings")
        .sheet(isPresented: $showAudioLab) { AudioLabView() }
    }

    private var chosenDesign: Font.Design { appFontDesign(font) }
    private var chosenWeight: Font.Weight { textWeight(weight) }
}

func appFontDesign(_ name: String) -> Font.Design {
    switch name { case "rounded": return .rounded; case "serif": return .serif; case "monospaced": return .monospaced; default: return .default }
}
func textWeight(_ name: String) -> Font.Weight {
    switch name { case "bold": return .bold; case "medium": return .medium; default: return .regular }
}
/** Light or dark as chosen; nil follows the phone. */
func appColorScheme(_ name: String) -> ColorScheme? {
    switch name { case "light": return .light; case "dark": return .dark; default: return nil }
}

/** The chosen look applied to the whole app: light or dark, the font's design and weight. */
struct AppReadability: ViewModifier {
    @AppStorage("appearance.scheme") private var scheme = "system"
    @AppStorage("appearance.accent") private var accent = AccentPalette.rose.rawValue
    @AppStorage("appearance.font") private var font = "system"
    @AppStorage("appearance.weight") private var weight = "regular"
    func body(content: Content) -> some View {
        // Regular leaves each text's own weight alone.
        let chosen: Font.Weight? = weight == "regular" ? nil : textWeight(weight)
        let tint = (AccentPalette(rawValue: accent) ?? .rose).color
        if #available(iOS 16.1, *) {
            content.fontDesign(appFontDesign(font)).fontWeight(chosen).preferredColorScheme(appColorScheme(scheme)).tint(tint)
        } else {
            content.font(.system(.body, design: appFontDesign(font))).fontWeight(chosen).preferredColorScheme(appColorScheme(scheme)).tint(tint)
        }
    }
}
