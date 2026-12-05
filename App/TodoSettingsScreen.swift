import SwiftUI
import UniformTypeIdentifiers

struct TodoSettingsScreen: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.openURL) private var openURL
    @State private var choosingFolder = false
    @State private var pathDraft = ""

    var body: some View {
        Screen {
            SectionLabel("Obsidian vault")
            if let name = model.vaultName {
                Text(name).font(Theme.body).foregroundStyle(palette.text).padding(.vertical, 7)
                HStack(spacing: 24) {
                    TextAction(title: "Change folder") { choosingFolder = true }
                    TextAction(title: "Disconnect", muted: true) { model.disconnect() }
                }
            } else {
                TextAction(title: "Choose vault folder") { choosingFolder = true }
                Explanation("Pick the top folder of your vault, the one that holds your notes. In the Files picker it is usually under On My iPhone › Obsidian, or iCloud Drive › Obsidian.")
                    .padding(.top, 6)
            }

            Hairline().padding(.vertical, 28)
            SectionLabel("Note")
            TextField(VaultAccess.defaultNotePath, text: $pathDraft)
                .font(Theme.body).foregroundStyle(palette.text)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .submitLabel(.done)
                .onSubmit(savePath)
                .padding(.vertical, 7)
            Hairline()
            Explanation("Path inside the vault. The note is created if it doesn't exist. Every line like “- [ ] buy milk” is a to-do; everything else in the note is left alone.")
                .padding(.top, 10)

            if model.vaultName != nil {
                Hairline().padding(.vertical, 28)
                SectionLabel("In your note now")
                if let problem = model.snapshot.problem {
                    Explanation(problem == TodoSnapshot.reconnectMessage
                        ? "Can't read the note. Choose the vault folder again."
                        : problem)
                } else if model.snapshot.items.isEmpty {
                    Explanation("Nothing to do.")
                }
                ForEach(model.snapshot.items) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: "circle").font(.system(size: 13)).foregroundStyle(palette.muted)
                        Text(item.text).font(Theme.body).foregroundStyle(palette.text)
                    }
                    .padding(.vertical, 5)
                }
                HStack(spacing: 24) {
                    TextAction(title: "Add a to-do") { model.showQuickAdd = true }
                    if let url = model.noteURL {
                        TextAction(title: "Open in Obsidian", muted: true) { openURL(url) }
                    }
                }
                .padding(.top, 10)
            }
        }
        .navigationTitle("To-do")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { pathDraft = model.notePath }
        .onDisappear(perform: savePath)
        .fileImporter(isPresented: $choosingFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let folder) = result { model.connect(folder: folder) }
        }
    }

    private func savePath() {
        let draft = pathDraft.trimmingCharacters(in: .whitespaces)
        if (draft.isEmpty ? VaultAccess.defaultNotePath : draft) != model.notePath { model.setNotePath(draft) }
    }
}

/// The single field the widget's "+" opens.
struct QuickAddScreen: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var problem: String?
    @State private var saving = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel("New to-do")
            TextField("What needs doing?", text: $text)
                .font(Theme.body)
                .foregroundStyle(palette.text)
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(save)
                .padding(.vertical, 8)
            Hairline()
            HStack(spacing: 24) {
                TextAction(title: "Add", muted: text.trimmingCharacters(in: .whitespaces).isEmpty, action: save)
                TextAction(title: "Cancel", muted: true) { dismiss() }
            }
            .padding(.top, 10)
            if let problem {
                Explanation(problem).padding(.top, 12)
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(palette.background.ignoresSafeArea())
        .presentationDetents([.height(problem == nil ? 190 : 270)])
        .onAppear { focused = true }
    }

    private func save() {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty, !saving else { return }
        saving = true
        Task {
            // Keep what was typed when it cannot be saved.
            problem = await model.addTodo(text)
            saving = false
            if problem == nil { dismiss() } else { focused = true }
        }
    }
}
