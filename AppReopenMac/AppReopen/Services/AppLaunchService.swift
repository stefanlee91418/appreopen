import AppKit
import Foundation

final class AppLaunchService {
    static let shared = AppLaunchService()

    private init() {}

    @discardableResult
    func launch(appURL: URL) -> Bool {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: appURL, configuration: configuration) { _, error in
            if let error {
                NSLog("Launch failed for \(appURL.path): \(error.localizedDescription)")
            }
        }
        return true
    }

    func isRunning(bundleIdentifier: String) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).isEmpty
    }

    func terminate(bundleIdentifier: String) {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)
            .forEach { $0.terminate() }
    }
}
