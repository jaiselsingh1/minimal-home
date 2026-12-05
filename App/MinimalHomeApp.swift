import SwiftUI

@main
struct MinimalHomeApp: App {
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .onOpenURL { model.handle($0) }
        }
        .onChange(of: phase) { _, newPhase in
            switch newPhase {
            case .active: model.refreshTodos()
            case .background: model.scheduleBackgroundRefresh()
            default: break
            }
        }
        .backgroundTask(.appRefresh(AppModel.refreshTaskID)) {
            await model.refresh()
            await model.scheduleBackgroundRefresh()
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var scheme

    private var palette: Palette { Theme.palette(model.theme, scheme: scheme) }

    private var forcedScheme: ColorScheme? {
        switch model.theme {
        case .system: nil
        case .dark: .dark
        case .light: .light
        }
    }

    var body: some View {
        NavigationStack(path: $model.path) {
            Screen {
                Text("Minimal Home")
                    .font(Theme.heading)
                    .tracking(-0.3)
                    .foregroundStyle(palette.text)
                Text("A quiet home screen, in plain text.")
                    .font(Theme.small)
                    .foregroundStyle(palette.muted)
                    .padding(.top, 4)
                if !SharedContainer.isShared {
                    Explanation("The widgets can't see what you set up here. In Xcode, give both targets the same team, check that the App Group is listed under Signing & Capabilities, then run again.")
                        .padding(.top, 14)
                }
                Hairline().padding(.vertical, 28)
                SectionLabel("Settings")
                row("Apps", detail: appsDetail, route: .apps)
                row("To-do", detail: model.vaultName ?? "Not connected", route: .todo)
                row("Appearance", detail: model.theme.label, route: .appearance)
                Hairline().padding(.vertical, 28)
                SectionLabel("Help")
                row("Setting up your home screen", detail: "", route: .setup)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .apps: AppsScreen()
                case .addApp: AddAppScreen()
                case .todo: TodoSettingsScreen()
                case .appearance: AppearanceScreen()
                case .setup: SetupScreen()
                }
            }
        }
        .tint(palette.text)
        .environment(\.palette, palette)
        .preferredColorScheme(forcedScheme)
        .sheet(isPresented: $model.showQuickAdd) {
            QuickAddScreen()
                .environmentObject(model)
                .environment(\.palette, palette)
                .preferredColorScheme(forcedScheme)
        }
        .overlay {
            if model.relaying { palette.background.ignoresSafeArea() }
        }
        .alert(model.message ?? "", isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }

    private var appsDetail: String {
        switch model.apps.count {
        case 0: "None yet"
        case 1: "1 app"
        default: "\(model.apps.count) apps"
        }
    }

    private func row(_ title: String, detail: String, route: Route) -> some View {
        NavigationLink(value: route) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(Theme.body).foregroundStyle(palette.text)
                Spacer()
                Text(detail).font(Theme.small).foregroundStyle(palette.muted).lineLimit(1)
            }
            .padding(.vertical, 7)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
