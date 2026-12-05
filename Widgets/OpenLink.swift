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
        } else {
            Link(destination: LaunchURL.relay(for: link)) { label }
        }
    }
}

extension View {
    /// Fills the widget with the theme's background colour. Dark widgets on
    /// iOS 26 and later draw a darker gradient that cancels the system's sheen.
    func themedWidgetBackground(_ palette: Palette) -> some View {
        containerBackground(for: .widget) {
            if palette == Theme.darkWidget, #available(iOS 26.0, *) {
                LinearGradient(
                    stops: WidgetSheen.stops(showing: Theme.darkWidgetColour),
                    startPoint: .top, endPoint: .bottom)
            } else {
                palette.background
            }
        }
    }
}

extension Theme {
    /// The palette a widget should draw with in the current home screen style.
    static func widgetPalette(_ choice: ThemeChoice, scheme: ColorScheme, mode: WidgetRenderingMode) -> Palette {
        guard mode == .fullColor else { return monochrome }
        let chosen = palette(choice, scheme: scheme)
        return chosen == dark ? darkWidget : chosen
    }
}
