import AppIntents
import SwiftUI
import WidgetKit

/// A tappable area that opens another app's link in the chosen way.
struct OpenLink<Label: View>: View {
    let link: String
    let mode: LaunchMode
    @ViewBuilder var label: Label

    var body: some View {
        if mode == .intent, #available(iOS 18.0, *) {
            Button(intent: OpenAppIntent(link: link)) { label }
                .buttonStyle(.plain)
        } else if mode == .direct, let url = URL(string: link) {
            Link(destination: url) { label }
        } else {
            Link(destination: LaunchURL.relay(for: link)) { label }
        }
    }
}

extension View {
    /// Fills the widget with the theme's background colour.
    func themedWidgetBackground(_ palette: Palette) -> some View {
        containerBackground(for: .widget) { palette.background }
    }
}
