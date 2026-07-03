import Foundation

struct AppBundleInfo: Equatable {
    let bundleIdentifier: String
    let shortVersion: String?
    let buildVersion: String?
    let bundlePath: String

    var versionDisplay: String? {
        guard let shortVersion, !shortVersion.isEmpty else { return nil }
        if let buildVersion, !buildVersion.isEmpty {
            return "\(shortVersion) (\(buildVersion))"
        }
        return shortVersion
    }
}

final class AppMetadataService {
    static let shared = AppMetadataService()

    private init() {}

    func readBundleInfo(from appPath: String, fallbackBundleID: String? = nil) -> AppBundleInfo {
        let appURL = URL(fileURLWithPath: appPath)
        let plistURL = appURL.appendingPathComponent("Contents/Info.plist")

        guard let data = try? Data(contentsOf: plistURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else {
            return AppBundleInfo(
                bundleIdentifier: fallbackBundleID ?? "—",
                shortVersion: nil,
                buildVersion: nil,
                bundlePath: appPath
            )
        }

        let bundleID = plist["CFBundleIdentifier"] as? String ?? fallbackBundleID ?? "—"
        let shortVersion = plist["CFBundleShortVersionString"] as? String
        let buildVersion = plist["CFBundleVersion"] as? String

        return AppBundleInfo(
            bundleIdentifier: bundleID,
            shortVersion: shortVersion,
            buildVersion: buildVersion,
            bundlePath: appPath
        )
    }

    func readBundleIdentifier(from appURL: URL) -> String? {
        let plistURL = appURL.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: plistURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let bundleID = plist["CFBundleIdentifier"] as? String
        else {
            return nil
        }
        return bundleID
    }

    func readDisplayName(from appURL: URL) -> String {
        let plistURL = appURL.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: plistURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else {
            return appURL.deletingPathExtension().lastPathComponent
        }

        if let displayName = plist["CFBundleDisplayName"] as? String, !displayName.isEmpty {
            return displayName
        }
        if let name = plist["CFBundleName"] as? String, !name.isEmpty {
            return name
        }
        return appURL.deletingPathExtension().lastPathComponent
    }
}
