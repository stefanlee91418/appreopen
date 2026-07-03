import Combine
import Foundation

@MainActor
final class AppStore: ObservableObject {
    @Published var profiles: [AppProfile] = []
    @Published var selectedProfileID: UUID?
    @Published var isBusy = false
    @Published var statusMessage: String?
    @Published var lastError: String?
    @Published private(set) var licenseState: LicenseState

    private let persistenceURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init() {
        licenseState = LicenseService.shared.state
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let directory = support.appendingPathComponent("AppReopen", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        persistenceURL = directory.appendingPathComponent("profiles.json")
        load()
    }

    var isPro: Bool { licenseState.tier == .pro }
    var licenseTierName: String { licenseState.tierDisplayName }
    var maxDevices: Int { licenseState.maxDevices }
    var activatedDevices: [ActivatedDevice] { licenseState.activatedDevices }
    var activatedDeviceCount: Int { licenseState.activatedDevices.count }

    var totalInstanceCount: Int {
        profiles.reduce(0) { $0 + $1.instances.count }
    }

    var remainingInstanceSlots: Int {
        LicenseService.shared.remainingInstanceSlots(currentCount: totalInstanceCount)
    }

    var maxInstancesDisplay: String {
        licenseState.tier == .pro ? "不限" : "需激活"
    }

    func activatePro(code: String) async throws {
        try await LicenseService.shared.activate(code: code)
        licenseState = LicenseService.shared.state
    }

    func deactivatePro() async throws {
        try await LicenseService.shared.deactivate()
        licenseState = LicenseService.shared.state
    }

    func validateLicenseOnLaunch() async {
        await LicenseService.shared.validateOnLaunch()
        licenseState = LicenseService.shared.state
    }

    func refreshLicenseDevices() {
        LicenseService.shared.refreshDevices()
        licenseState = LicenseService.shared.state
    }

    var selectedProfile: AppProfile? {
        guard let selectedProfileID else { return nil }
        return profiles.first { $0.id == selectedProfileID }
    }

    func addProfile(from appURL: URL) throws {
        guard let bundleID = AppMetadataService.shared.readBundleIdentifier(from: appURL) else {
            throw AppReopenError.plistUpdateFailed("无法读取 Bundle Identifier")
        }

        let name = AppMetadataService.shared.readDisplayName(from: appURL)
        if profiles.contains(where: { $0.sourcePath == appURL.path }) {
            throw AppReopenError.cloneFailed("该应用已在列表中")
        }

        let profile = AppProfile(
            name: name,
            sourcePath: appURL.path,
            bundleIdentifier: bundleID
        )
        profiles.append(profile)
        selectedProfileID = profile.id
        save()
    }

    func addPreset(_ preset: AppPreset) throws {
        guard let sourcePath = preset.resolvedSourcePath() else {
            throw AppReopenError.sourceAppMissing(preset.candidatePaths.joined(separator: " 或 "))
        }
        try addProfile(from: URL(fileURLWithPath: sourcePath))
    }

    func removeProfile(_ profile: AppProfile) {
        for instance in profile.instances {
            try? AppCloneService.shared.deleteClone(at: instance.clonePath)
        }
        profiles.removeAll { $0.id == profile.id }
        if selectedProfileID == profile.id {
            selectedProfileID = profiles.first?.id
        }
        save()
    }

    func createInstance(for profileID: UUID, displayName: String?) async {
        guard LicenseService.shared.canCreateInstance(currentCount: totalInstanceCount) else {
            lastError = isPro
                ? "已达到分身数量上限"
                : "请先激活专业版后再创建分身"
            return
        }

        guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return }
        let profile = profiles[index]
        let slotIndex = (profile.instances.map(\.slotIndex).max() ?? 0) + 1
        let instanceName = displayName?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? displayName!.trimmingCharacters(in: .whitespacesAndNewlines)
            : "\(profile.name) \(slotIndex)"

        isBusy = true
        lastError = nil
        statusMessage = "正在创建 \(instanceName)..."

        do {
            let instance = try AppCloneService.shared.cloneApp(
                profile: profile,
                slotIndex: slotIndex,
                displayName: instanceName
            )
            profiles[index].instances.append(instance)
            save()
            statusMessage = "已创建 \(instanceName)"
        } catch {
            lastError = error.localizedDescription
            statusMessage = nil
        }

        isBusy = false
    }

    func refreshInstance(profileID: UUID, instanceID: UUID) async {
        guard let profileIndex = profiles.firstIndex(where: { $0.id == profileID }),
              let instanceIndex = profiles[profileIndex].instances.firstIndex(where: { $0.id == instanceID })
        else { return }

        let profile = profiles[profileIndex]
        let instance = profiles[profileIndex].instances[instanceIndex]

        isBusy = true
        lastError = nil
        statusMessage = "正在更新 \(instance.displayName)..."

        do {
            AppLaunchService.shared.terminate(bundleIdentifier: instance.bundleIdentifier)
            let updated = try AppCloneService.shared.refreshClone(profile: profile, instance: instance)
            profiles[profileIndex].instances[instanceIndex] = updated
            save()
            statusMessage = "已更新 \(instance.displayName)"
        } catch {
            lastError = error.localizedDescription
            statusMessage = nil
        }

        isBusy = false
    }

    func deleteInstance(profileID: UUID, instanceID: UUID) {
        guard let profileIndex = profiles.firstIndex(where: { $0.id == profileID }),
              let instanceIndex = profiles[profileIndex].instances.firstIndex(where: { $0.id == instanceID })
        else { return }

        let instance = profiles[profileIndex].instances[instanceIndex]
        AppLaunchService.shared.terminate(bundleIdentifier: instance.bundleIdentifier)
        try? AppCloneService.shared.deleteClone(at: instance.clonePath)
        profiles[profileIndex].instances.remove(at: instanceIndex)
        save()
    }

    func launchInstance(_ instance: AppInstance) {
        guard instance.isClonePresent else {
            lastError = "副本不存在，请重新创建或更新"
            return
        }
        _ = AppLaunchService.shared.launch(appURL: instance.cloneURL)
    }

    func launchSource(_ profile: AppProfile) {
        guard profile.isSourceInstalled else {
            lastError = "源应用未安装"
            return
        }
        _ = AppLaunchService.shared.launch(appURL: profile.sourceURL)
    }

    func isOutdated(profile: AppProfile, instance: AppInstance) -> Bool {
        AppCloneService.shared.isCloneOutdated(profile: profile, instance: instance)
    }

    func sourceVersion(for profile: AppProfile) -> AppVersion? {
        guard profile.isSourceInstalled else { return nil }
        return AppCloneService.shared.readVersion(at: profile.sourceURL)
    }

    func cloneVersion(for instance: AppInstance) -> AppVersion? {
        guard instance.isClonePresent else { return nil }
        return AppCloneService.shared.readVersion(at: instance.cloneURL)
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: persistenceURL.path),
              let data = try? Data(contentsOf: persistenceURL),
              let decoded = try? decoder.decode([AppProfile].self, from: data)
        else {
            profiles = []
            return
        }
        profiles = decoded
        selectedProfileID = decoded.first?.id

        let migrated = AppCloneService.shared.migrateLegacyClones(profiles: &profiles)
        if migrated > 0 {
            save()
            statusMessage = "已将 \(migrated) 个副本迁移至新目录（不再出现在启动台）"
        }
    }

    private func save() {
        guard let data = try? encoder.encode(profiles) else { return }
        try? data.write(to: persistenceURL, options: .atomic)
    }
}
