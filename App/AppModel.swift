import BackgroundTasks
import SwiftUI
import WidgetKit

enum Route: String, Hashable {
    case apps, addApp, todo, appearance, setup
}

@MainActor
final class AppModel: ObservableObject {
    static let refreshTaskID = "dev.minimalhome.j4cda.refresh"

    @Published var apps: [AppEntry]
    @Published var theme: ThemeChoice { didSet { Settings.theme = theme; reloadWidgets() } }
    @Published var launchMode: LaunchMode { didSet { Settings.launchMode = launchMode; reloadWidgets() } }
    @Published var snapshot: TodoSnapshot
    @Published var vaultName: String?
    @Published var notePath: String
    @Published var message: String?
    @Published var showQuickAdd = false
    @Published var relaying = false
    @Published var path: [Route] = []

    private let store = AppListStore()

    init() {
        apps = store.load()
        theme = Settings.theme
        launchMode = Settings.launchMode
        snapshot = TodoSnapshot.load()
        vaultName = VaultAccess.vaultName
        notePath = VaultAccess.notePath
        #if DEBUG
        applyLaunchArguments()
        #endif
    }

    // MARK: Apps

    func saveApps() {
        do {
            try store.save(apps)
        } catch {
            message = "Couldn't save your app list."
        }
        reloadWidgets()
    }

    func add(name: String, url: String) {
        apps.append(AppEntry(name: name, url: url))
        saveApps()
    }

    // MARK: To-do

    func refreshTodos() {
        TodoActions.applyPending()
        snapshot = TodoSnapshot.refresh()
        vaultName = VaultAccess.vaultName
        reloadWidgets()
    }

    func connect(folder: URL) {
        do {
            try VaultAccess.connect(folder: folder)
            refreshTodos()
        } catch {
            message = "Couldn't open that folder."
        }
    }

    func disconnect() {
        VaultAccess.disconnect()
        refreshTodos()
    }

    func setNotePath(_ path: String) {
        VaultAccess.notePath = path
        notePath = VaultAccess.notePath
        refreshTodos()
    }

    /// Returns false, with a message set, when the item could not be written.
    func addTodo(_ text: String) -> Bool {
        do {
            try TodoActions.add(text)
            snapshot = TodoSnapshot.load()
            return true
        } catch VaultError.notConnected {
            message = "Choose your vault first, under To-do."
        } catch {
            message = "Couldn't write to your note. Reconnect the vault under To-do."
        }
        return false
    }

    var noteURL: URL? {
        vaultName.map { LaunchURL.obsidianNote(vault: $0, path: notePath) }
    }

    // MARK: Links from the widgets

    func handle(_ url: URL) {
        if url == LaunchURL.quickAdd {
            showQuickAdd = true
        } else if let tick = LaunchURL.tick(from: url) {
            TodoActions.tick(line: tick.line, text: tick.text)
            snapshot = TodoSnapshot.load()
        } else if let target = LaunchURL.target(fromRelay: url) {
            relaying = true
            UIApplication.shared.open(target, options: [:]) { [weak self] opened in
                Task { @MainActor in
                    guard let self else { return }
                    self.relaying = false
                    if !opened {
                        let name = self.apps.first { $0.url == target.absoluteString }?.name ?? target.scheme ?? "that app"
                        self.message = "Can't open \(name). It may not be installed, or its link may be wrong."
                    }
                }
            }
        }
    }

    // MARK: Background

    func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.refreshTaskID)
        request.earliestBeginDate = Date().addingTimeInterval(20 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }

    #if DEBUG
    /// Launch arguments used when checking screens in the simulator.
    private func applyLaunchArguments() {
        let defaults = UserDefaults.standard
        if let vault = defaults.string(forKey: "vaultPath") {
            try? VaultAccess.connect(folder: URL(fileURLWithPath: vault, isDirectory: true))
            vaultName = VaultAccess.vaultName
        }
        if defaults.bool(forKey: "demo") {
            apps = ["Messages", "Phone", "Music", "Maps", "Obsidian", "Camera"].compactMap { name in
                AppCatalogue.all.first { $0.name == name }.map { AppEntry(name: $0.name, url: $0.url) }
            }
            try? store.save(apps)
        }
        if let mode = defaults.string(forKey: "launchMode").flatMap(LaunchMode.init) { launchMode = mode }
        if let choice = defaults.string(forKey: "theme").flatMap(ThemeChoice.init) { theme = choice }
        if let screen = defaults.string(forKey: "screen") {
            if screen == "quickAdd" { showQuickAdd = true }
            path = screen.split(separator: ",").compactMap { Route(rawValue: String($0)) }
        }
    }
    #endif
}
