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
