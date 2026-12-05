import SwiftUI

enum ThemeChoice: String, Codable, CaseIterable {
    case system, dark, light

    var label: String {
        switch self {
        case .system: "Match system"
        case .dark: "Dark"
        case .light: "Light"
        }
    }
}

struct Palette: Equatable {
    let background, text, muted, faint, hairline: Color
}

/// Colours and type, based on the open-source Flexoki palette.
enum Theme {
    static let dark = Palette(
        background: Color(hex: 0x100F0F), text: Color(hex: 0xCECDC3), muted: Color(hex: 0x878580),
        faint: Color(hex: 0x575653), hairline: Color(hex: 0x282726))
    static let light = Palette(
        background: Color(hex: 0xFFFCF0), text: Color(hex: 0x100F0F), muted: Color(hex: 0x6F6E69),
        faint: Color(hex: 0xB7B5AC), hairline: Color(hex: 0xE6E4D9))

    /// The colour dark widgets show as on the home screen, and so the colour of
    /// the dark wallpaper. It is lighter than the app's own background because
    /// iOS 26 and later brighten every widget (see `WidgetSheen`), and nothing
    /// darker than this can be shown evenly from top to bottom.
    static let darkWidgetColour: UInt32 = 0x282726
    static let darkWidget = Palette(
        background: Color(hex: darkWidgetColour), text: dark.text, muted: dark.muted,
        faint: Color(hex: 0x6F6E69), hairline: Color(hex: 0x403E3C))

    /// For home screen styles where iOS recolours widgets (tinted, clear):
    /// colour is ignored there, so hierarchy is carried by opacity instead.
    static let monochrome = Palette(
        background: .clear, text: .white, muted: .white.opacity(0.6),
        faint: .white.opacity(0.4), hairline: .white.opacity(0.2))

    static func palette(_ choice: ThemeChoice, scheme: ColorScheme) -> Palette {
        switch choice {
        case .system: scheme == .dark ? dark : light
        case .dark: dark
        case .light: light
        }
    }

    static let body = Font.system(size: 17, weight: .regular)
    static let small = Font.system(size: 15, weight: .regular)
    static let heading = Font.system(size: 19, weight: .medium)
    static let time = Font.system(size: 44, weight: .medium)
    static let rowSpacing: CGFloat = 9
}

/// iOS 26 and later lay a white sheen over the background of every home screen
/// widget, strongest at the top. On a dark widget it shows as a grey card.
/// Drawing a background that is darker by exactly that amount leaves one flat
/// colour on screen, the same as the wallpaper.
enum WidgetSheen {
    /// Opacity of the white overlay at the top and bottom edge, measured on iOS 27.2.
    static let top = 0.1275, bottom = 0.0428

    /// Opacity at `t`, from 0 at the top of the widget to 1 at the bottom.
    static func opacity(at t: Double) -> Double {
        top + (bottom - top) * t
    }

    /// The channel value (0...1) to draw at `t` so that it shows as `target`.
    static func compensated(_ target: Double, at t: Double) -> Double {
        let sheen = opacity(at: t)
        return max(0, (target - sheen) / (1 - sheen))
    }

    /// Gradient stops, top to bottom, that show as the flat colour `hex`.
    static func stops(showing hex: UInt32, count: Int = 9) -> [Gradient.Stop] {
        (0..<count).map { index in
            let t = Double(index) / Double(count - 1)
            func channel(_ shift: UInt32) -> Double {
                compensated(Double((hex >> shift) & 0xFF) / 255, at: t)
            }
            return Gradient.Stop(
                color: Color(.sRGB, red: channel(16), green: channel(8), blue: channel(0)),
                location: t)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Theme.dark
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}
