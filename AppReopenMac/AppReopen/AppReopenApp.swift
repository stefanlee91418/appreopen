import SwiftUI

@main
struct AppReopenApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 860, minHeight: 560)
                .task {
                    await store.validateLicenseOnLaunch()
                }
        }
        .commands {
            CommandGroup(replacing: .newItem) {}
        }

        Settings {
            SettingsView()
                .environmentObject(store)
        }
    }
}

@MainActor
final class AppLaunchCoordinator: ObservableObject {
    func bootstrap(store: AppStore) async {
        await store.validateLicenseOnLaunch()
    }
}
