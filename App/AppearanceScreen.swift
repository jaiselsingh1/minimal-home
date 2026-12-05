import SwiftUI

struct AppearanceScreen: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @State private var saver = WallpaperSaver()
    @State private var status: String?

    var body: some View {
        Screen {
            SectionLabel("Theme")
            ForEach(ThemeChoice.allCases, id: \.self) { choice in
                ChoiceRow(title: choice.label, selected: model.theme == choice) { model.theme = choice }
            }

            Hairline().padding(.vertical, 28)
            SectionLabel("Wallpaper")
            Explanation("Widgets can't be see-through. A plain wallpaper in exactly the same colour makes them disappear into the page.")
            HStack(spacing: 24) {
                TextAction(title: "Save dark") { save(Theme.darkWidget, name: "Dark") }
                TextAction(title: "Save light") { save(Theme.light, name: "Light") }
            }
            .padding(.top, 6)
            if let status {
                Explanation(status).padding(.top, 6)
            }
        }
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func save(_ palette: Palette, name: String) {
        saver.save(colour: UIColor(palette.background)) { saved in
            status = saved
                ? "\(name) wallpaper saved to Photos. Set it under Settings › Wallpaper."
                : "Couldn't save. Allow Minimal Home to add photos under Settings › Privacy & Security › Photos."
        }
    }
}

/// Writes a solid-colour image the size of the screen to the photo library.
final class WallpaperSaver: NSObject {
    private var completion: ((Bool) -> Void)?

    func save(colour: UIColor, completion: @escaping (Bool) -> Void) {
        self.completion = completion
        let size = UIScreen.main.nativeBounds.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            colour.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
        UIImageWriteToSavedPhotosAlbum(image, self, #selector(finished(_:error:context:)), nil)
    }

    @objc private func finished(_ image: UIImage, error: Error?, context: UnsafeRawPointer?) {
        DispatchQueue.main.async { [completion] in completion?(error == nil) }
    }
}

struct SetupScreen: View {
    @Environment(\.palette) private var palette

    private let steps: [(String, String)] = [
        ("Choose your apps", "Under Apps, add the few you want. The first six show on the widget."),
        ("Connect your vault", "Under To-do, choose your Obsidian vault folder."),
        ("Save the wallpaper", "Under Appearance, save the wallpaper that matches your theme, then set it in Settings › Wallpaper for the Home Screen."),
        ("Clear a page", "Touch and hold the home screen, then drag every icon off one page. Removed apps stay in the App Library."),
        ("Add the widgets", "While the icons jiggle, tap Edit › Add Widget, search for Minimal Home, and add Home (large) and To-do (medium)."),
        ("Tidy the look", "Touch and hold the home screen, tap Edit › Customize. Choose Large to hide the label under each widget. If the widgets look greyer than the wallpaper, try Clear: iOS then draws them as glass over your plain wallpaper."),
        ("Hide the other pages", "Touch and hold the home screen, tap the dots above the dock, and untick the pages you don't want."),
    ]

    var body: some View {
        Screen {
            SectionLabel("Setting up your home screen")
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text("\(index + 1)").font(Theme.small).foregroundStyle(palette.muted).monospacedDigit()
                        .frame(width: 14, alignment: .leading)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(step.0).font(Theme.body).foregroundStyle(palette.text)
                        Explanation(step.1)
                    }
                }
                .padding(.vertical, 9)
            }
            Hairline().padding(.vertical, 28)
            SectionLabel("Good to know")
            Explanation("The to-do widget updates when you tick or add something and whenever you open this app, and otherwise checks your note now and then. A to-do added on another device can take a while to show up.")
        }
        .navigationTitle("Setup")
        .navigationBarTitleDisplayMode(.inline)
    }
}
