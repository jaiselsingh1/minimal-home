import SwiftUI

/// A single narrow column on the theme background.
struct Screen<Content: View>: View {
    @Environment(\.palette) private var palette
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 28)
            .padding(.bottom, 60)
        }
        .background(palette.background.ignoresSafeArea())
        .toolbarBackground(palette.background, for: .navigationBar)
    }
}

struct Hairline: View {
    @Environment(\.palette) private var palette

    var body: some View {
        Rectangle().fill(palette.hairline).frame(height: 1)
    }
}

struct SectionLabel: View {
    @Environment(\.palette) private var palette
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(Theme.small)
            .foregroundStyle(palette.muted)
            .padding(.bottom, 10)
    }
}

/// Body text in the muted colour, for explanations.
struct Explanation: View {
    @Environment(\.palette) private var palette
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(Theme.small)
            .foregroundStyle(palette.muted)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A plain text button: no background, no icon.
struct TextAction: View {
    @Environment(\.palette) private var palette
    let title: String
    var muted = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.body)
                .underline(true, color: palette.faint)
                .foregroundStyle(muted ? palette.muted : palette.text)
                .padding(.vertical, 7)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// One option in a short list of choices; the chosen one is in full contrast.
struct ChoiceRow: View {
    @Environment(\.palette) private var palette
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title).font(Theme.body).foregroundStyle(selected ? palette.text : palette.muted)
                Spacer()
                if selected {
                    Text("Selected").font(Theme.small).foregroundStyle(palette.muted)
                }
            }
            .padding(.vertical, 7)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
