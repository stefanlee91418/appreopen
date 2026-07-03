import Foundation

struct AppProfile: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var sourcePath: String
    var bundleIdentifier: String
    var instances: [AppInstance]

    init(
        id: UUID = UUID(),
        name: String,
        sourcePath: String,
        bundleIdentifier: String,
        instances: [AppInstance] = []
    ) {
        self.id = id
        self.name = name
        self.sourcePath = sourcePath
        self.bundleIdentifier = bundleIdentifier
        self.instances = instances
    }

    var sourceURL: URL {
        URL(fileURLWithPath: sourcePath)
    }

    var isSourceInstalled: Bool {
        FileManager.default.fileExists(atPath: sourcePath)
    }
}

struct AppInstance: Identifiable, Codable, Hashable {
    let id: UUID
    var displayName: String
    var clonePath: String
    var bundleIdentifier: String
    var slotIndex: Int

    init(
        id: UUID = UUID(),
        displayName: String,
        clonePath: String,
        bundleIdentifier: String,
        slotIndex: Int
    ) {
        self.id = id
        self.displayName = displayName
        self.clonePath = clonePath
        self.bundleIdentifier = bundleIdentifier
        self.slotIndex = slotIndex
    }

    var cloneURL: URL {
        URL(fileURLWithPath: clonePath)
    }

    var isClonePresent: Bool {
        FileManager.default.fileExists(atPath: clonePath)
    }
}

struct AppPreset: Identifiable {
    let id = UUID()
    let name: String
    let bundleIdentifier: String
    let candidatePaths: [String]

    static let builtIn: [AppPreset] = [
        AppPreset(
            name: "微信",
            bundleIdentifier: "com.tencent.xinWeChat",
            candidatePaths: ["/Applications/WeChat.app"]
        ),
        AppPreset(
            name: "钉钉",
            bundleIdentifier: "5ZSL2CJU2T.com.dingtalk.mac",
            candidatePaths: [
                "/Applications/DingTalk.localized/DingTalk.app",
                "/Applications/DingTalk.app"
            ]
        )
    ]

    func resolvedSourcePath() -> String? {
        candidatePaths.first { FileManager.default.fileExists(atPath: $0) }
    }
}
