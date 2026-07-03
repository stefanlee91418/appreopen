import Foundation

enum AppReopenError: LocalizedError {
    case sourceAppMissing(String)
    case cloneFailed(String)
    case plistUpdateFailed(String)
    case signingFailed(String)
    case instanceNotFound

    var errorDescription: String? {
        switch self {
        case .sourceAppMissing(let path):
            return "找不到源应用：\(path)"
        case .cloneFailed(let reason):
            return "克隆失败：\(reason)"
        case .plistUpdateFailed(let reason):
            return "修改 Info.plist 失败：\(reason)"
        case .signingFailed(let reason):
            return "代码签名失败：\(reason)"
        case .instanceNotFound:
            return "找不到该实例"
        }
    }
}

struct AppVersion: Equatable {
    let shortVersion: String
    let buildVersion: String

    var displayString: String {
        if buildVersion.isEmpty {
            return shortVersion
        }
        return "\(shortVersion) (\(buildVersion))"
    }
}

final class AppCloneService {
    static let shared = AppCloneService()

    private let fileManager = FileManager.default
    private let clonesRoot: URL
    private let legacyClonesRoot: URL

    var clonesRootDisplayPath: String {
        clonesRoot.path.replacingOccurrences(
            of: fileManager.homeDirectoryForCurrentUser.path,
            with: "~"
        )
    }

    private init() {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        clonesRoot = support
            .appendingPathComponent("AppReopen/Clones", isDirectory: true)
        legacyClonesRoot = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications/AppReopen", isDirectory: true)
    }

    func clonesDirectory(for profile: AppProfile) -> URL {
        clonesRoot.appendingPathComponent(sanitizeFileName(profile.name), isDirectory: true)
    }

    /// Moves clones from ~/Applications/AppReopen to Application Support so they stay out of Launchpad.
    @discardableResult
    func migrateLegacyClones(profiles: inout [AppProfile]) -> Int {
        var migrated = 0

        for profileIndex in profiles.indices {
            for instanceIndex in profiles[profileIndex].instances.indices {
                let instance = profiles[profileIndex].instances[instanceIndex]
                guard let newPath = migratedClonePath(for: instance.clonePath) else { continue }

                if newPath != instance.clonePath {
                    profiles[profileIndex].instances[instanceIndex].clonePath = newPath
                    migrated += 1
                }
            }
        }

        migrateRemainingLegacyContents()
        return migrated
    }

    func cloneApp(
        profile: AppProfile,
        slotIndex: Int,
        displayName: String
    ) throws -> AppInstance {
        guard fileManager.fileExists(atPath: profile.sourcePath) else {
            throw AppReopenError.sourceAppMissing(profile.sourcePath)
        }

        let profileDirectory = clonesDirectory(for: profile)
        try fileManager.createDirectory(at: profileDirectory, withIntermediateDirectories: true)

        let cloneName = "\(sanitizeFileName(displayName)).app"
        let destination = profileDirectory.appendingPathComponent(cloneName, isDirectory: true)
        let bundleIdentifier = makeCloneBundleIdentifier(profileID: profile.id, slotIndex: slotIndex)

        if fileManager.fileExists(atPath: destination.path) {
            try fileManager.removeItem(at: destination)
        }

        try copyApp(from: URL(fileURLWithPath: profile.sourcePath), to: destination)
        try updateInfoPlist(at: destination, bundleIdentifier: bundleIdentifier, displayName: displayName)
        try removeQuarantineAttributes(at: destination)
        try signApp(at: destination)

        return AppInstance(
            displayName: displayName,
            clonePath: destination.path,
            bundleIdentifier: bundleIdentifier,
            slotIndex: slotIndex
        )
    }

    func refreshClone(
        profile: AppProfile,
        instance: AppInstance
    ) throws -> AppInstance {
        guard fileManager.fileExists(atPath: profile.sourcePath) else {
            throw AppReopenError.sourceAppMissing(profile.sourcePath)
        }

        let destination = instance.cloneURL
        if fileManager.fileExists(atPath: destination.path) {
            try fileManager.removeItem(at: destination)
        }

        try copyApp(from: URL(fileURLWithPath: profile.sourcePath), to: destination)
        try updateInfoPlist(
            at: destination,
            bundleIdentifier: instance.bundleIdentifier,
            displayName: instance.displayName
        )
        try removeQuarantineAttributes(at: destination)
        try signApp(at: destination)

        return instance
    }

    func deleteClone(at path: String) throws {
        guard fileManager.fileExists(atPath: path) else { return }
        try fileManager.removeItem(atPath: path)
    }

    func readVersion(at appURL: URL) -> AppVersion? {
        let plistURL = appURL.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: plistURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else {
            return nil
        }

        let shortVersion = plist["CFBundleShortVersionString"] as? String ?? "0"
        let buildVersion = plist["CFBundleVersion"] as? String ?? ""
        return AppVersion(shortVersion: shortVersion, buildVersion: buildVersion)
    }

    func isCloneOutdated(profile: AppProfile, instance: AppInstance) -> Bool {
        guard let sourceVersion = readVersion(at: profile.sourceURL),
              let cloneVersion = readVersion(at: instance.cloneURL)
        else {
            return false
        }
        return sourceVersion != cloneVersion
    }

    private func copyApp(from source: URL, to destination: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/cp")
        process.arguments = ["-Rc", source.path, destination.path]

        let pipe = Pipe()
        process.standardError = pipe

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            throw AppReopenError.cloneFailed(error.localizedDescription)
        }

        guard process.terminationStatus == 0 else {
            let message = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            throw AppReopenError.cloneFailed(message?.isEmpty == false ? message! : "cp 退出码 \(process.terminationStatus)")
        }
    }

    private func updateInfoPlist(at appURL: URL, bundleIdentifier: String, displayName: String) throws {
        let plistURL = appURL.appendingPathComponent("Contents/Info.plist")

        guard let plist = NSMutableDictionary(contentsOf: plistURL) else {
            throw AppReopenError.plistUpdateFailed("无法读取 Info.plist")
        }

        plist["CFBundleIdentifier"] = bundleIdentifier
        plist["CFBundleName"] = displayName
        plist["CFBundleDisplayName"] = displayName

        guard plist.write(to: plistURL, atomically: true) else {
            throw AppReopenError.plistUpdateFailed("无法写入 Info.plist")
        }
    }

    private func removeQuarantineAttributes(at appURL: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
        process.arguments = ["-rc", appURL.path]

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            throw AppReopenError.cloneFailed("清除隔离属性失败")
        }
    }

    private func signApp(at appURL: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
        process.arguments = ["--force", "--deep", "--sign", "-", "--timestamp=none", appURL.path]

        let pipe = Pipe()
        process.standardError = pipe

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let message = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            throw AppReopenError.signingFailed(message?.isEmpty == false ? message! : "codesign 退出码 \(process.terminationStatus)")
        }
    }

    private func migratedClonePath(for currentPath: String) -> String? {
        let legacyPrefix = legacyClonesRoot.path
        guard currentPath.hasPrefix(legacyPrefix) else { return nil }

        let relative = currentPath.dropFirst(legacyPrefix.count)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !relative.isEmpty else { return nil }

        let newPath = clonesRoot.appendingPathComponent(String(relative)).path
        let oldURL = URL(fileURLWithPath: currentPath)
        let newURL = URL(fileURLWithPath: newPath)

        if fileManager.fileExists(atPath: currentPath) {
            unregisterFromLaunchServices(at: currentPath)
            try? fileManager.createDirectory(
                at: newURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            if fileManager.fileExists(atPath: newPath) {
                try? fileManager.removeItem(atPath: newPath)
            }
            do {
                try fileManager.moveItem(at: oldURL, to: newURL)
            } catch {
                NSLog("Clone migration failed for \(currentPath): \(error.localizedDescription)")
                return currentPath
            }
        } else if !fileManager.fileExists(atPath: newPath) {
            return currentPath
        }

        return newPath
    }

    private func migrateRemainingLegacyContents() {
        guard fileManager.fileExists(atPath: legacyClonesRoot.path),
              let contents = try? fileManager.contentsOfDirectory(
                at: legacyClonesRoot,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
              )
        else { return }

        for item in contents {
            let destination = clonesRoot.appendingPathComponent(item.lastPathComponent)
            if fileManager.fileExists(atPath: destination.path) {
                continue
            }
            try? fileManager.createDirectory(at: clonesRoot, withIntermediateDirectories: true)
            try? fileManager.moveItem(at: item, to: destination)
        }

        if let remaining = try? fileManager.contentsOfDirectory(atPath: legacyClonesRoot.path),
           remaining.isEmpty {
            try? fileManager.removeItem(at: legacyClonesRoot)
        }
    }

    private func unregisterFromLaunchServices(at path: String) {
        let lsregister = URL(
            fileURLWithPath: "/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister"
        )
        guard fileManager.fileExists(atPath: lsregister.path) else { return }

        let process = Process()
        process.executableURL = lsregister
        process.arguments = ["-u", "-R", path]
        try? process.run()
        process.waitUntilExit()
    }

    private func makeCloneBundleIdentifier(profileID: UUID, slotIndex: Int) -> String {
        let shortID = profileID.uuidString
            .replacingOccurrences(of: "-", with: "")
            .lowercased()
            .prefix(12)
        return "com.appreopen.\(shortID).slot\(slotIndex)"
    }

    private func sanitizeFileName(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/:\\")
        return name
            .components(separatedBy: invalid)
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
