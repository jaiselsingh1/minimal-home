import SwiftUI

struct AddAppScreen: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var customName = ""
    @State private var customLink = ""

    private var matches: [(name: String, url: String)] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return query.isEmpty ? AppCatalogue.all : AppCatalogue.all.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private var customIsValid: Bool {
        !customName.trimmingCharacters(in: .whitespaces).isEmpty && AppEntry.isValid(url: customLink.trimmingCharacters(in: .whitespaces))
    }

    private func isAdded(_ url: String) -> Bool {
        model.apps.contains { $0.url == url }
    }

    var body: some View {
        List {
            Section {
                ForEach(matches, id: \.name) { app in
                    Button {
                        model.add(name: app.name, url: app.url)
                        dismiss()
                    } label: {
                        HStack {
                            Text(app.name).font(Theme.body).foregroundStyle(isAdded(app.url) ? palette.faint : palette.text)
                            Spacer()
                            if isAdded(app.url) {
                                Text("Added").font(Theme.small).foregroundStyle(palette.faint)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(isAdded(app.url))
                    .plainRow(palette)
                }
                if matches.isEmpty {
                    Text("Not in the list. Add it below with its link.")
                        .font(Theme.small).foregroundStyle(palette.muted).plainRow(palette)
                }
            }
            Section {
                VStack(alignment: .leading, spacing: 0) {
                    SectionLabel("Another app")
                    TextField("Name", text: $customName)
                        .font(Theme.body).foregroundStyle(palette.text).padding(.vertical, 8)
                    Hairline()
                    TextField("Link, like spotify://", text: $customLink)
                        .font(Theme.body).foregroundStyle(palette.text).padding(.vertical, 8)
                        .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                    Hairline()
                    if !customLink.isEmpty, !AppEntry.isValid(url: customLink.trimmingCharacters(in: .whitespaces)) {
                        Explanation("A link needs a scheme, like spotify:// or shortcuts://run-shortcut?name=Bank").padding(.top, 8)
                    }
                    TextAction(title: "Add", muted: !customIsValid) {
                        model.add(name: customName.trimmingCharacters(in: .whitespaces), url: customLink.trimmingCharacters(in: .whitespaces))
                        dismiss()
                    }
                    .disabled(!customIsValid)
                    .padding(.top, 8)
                    Explanation("For an app with no link of its own, make a Shortcut that opens it, then use shortcuts://run-shortcut?name= followed by the Shortcut's name.")
                        .padding(.top, 12)
                }
                .padding(.top, 20)
                .plainRow(palette)
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(palette.background.ignoresSafeArea())
        .environment(\.defaultMinListRowHeight, 40)
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search apps")
        .navigationTitle("Add app")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(palette.background, for: .navigationBar)
    }
}
