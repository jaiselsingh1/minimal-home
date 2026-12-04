import SwiftUI

struct AppsScreen: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette

    var body: some View {
        List {
            Section {
                if model.apps.isEmpty {
                    Text("No apps yet. Add the few you want on your home screen.")
                        .font(Theme.small)
                        .foregroundStyle(palette.muted)
                        .plainRow(palette)
                }
                ForEach(Array(model.apps.enumerated()), id: \.element.id) { index, app in
                    HStack(alignment: .firstTextBaseline) {
                        Text(app.name)
                            .font(Theme.body)
                            .foregroundStyle(index < AppListStore.widgetLimit ? palette.text : palette.faint)
                        Spacer()
                        Text(app.url)
                            .font(Theme.small)
                            .foregroundStyle(palette.faint)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .frame(maxWidth: 150, alignment: .trailing)
                    }
                    .plainRow(palette)
                }
                .onMove { from, to in
                    model.apps.move(fromOffsets: from, toOffset: to)
                    model.saveApps()
                }
                .onDelete { offsets in
                    model.apps.remove(atOffsets: offsets)
                    model.saveApps()
                }
                if model.apps.count > AppListStore.widgetLimit {
                    Text("Only the first \(AppListStore.widgetLimit) show on the widget.")
                        .font(Theme.small)
                        .foregroundStyle(palette.muted)
                        .plainRow(palette)
                }
                NavigationLink(value: Route.addApp) {
                    Text("Add app")
                        .font(Theme.body)
                        .underline(true, color: palette.faint)
                        .foregroundStyle(palette.text)
                }
                .plainRow(palette)
            }
            Section {
                VStack(alignment: .leading, spacing: 0) {
                    SectionLabel("When you tap an app name")
                    ForEach(LaunchMode.allCases, id: \.self) { mode in
                        ChoiceRow(title: mode.label, selected: model.launchMode == mode) {
                            model.launchMode = mode
                        }
                    }
                    Explanation("“Through Minimal Home” always works but shows this app for a moment. Try the direct options on your phone; if tapping a name does nothing, switch back.")
                        .padding(.top, 8)
                }
                .padding(.top, 24)
                .plainRow(palette)
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(palette.background.ignoresSafeArea())
        .environment(\.defaultMinListRowHeight, 40)
        .navigationTitle("Apps")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(palette.background, for: .navigationBar)
        .toolbar {
            if !model.apps.isEmpty { EditButton() }
        }
    }
}

extension View {
    func plainRow(_ palette: Palette) -> some View {
        listRowBackground(palette.background)
            .listRowSeparatorTint(palette.hairline)
            .listRowInsets(EdgeInsets(top: 4, leading: 24, bottom: 4, trailing: 24))
    }
}
