import Foundation

final class LicenseService {
    static let shared = LicenseService()

    private(set) var state: LicenseState
    private var storedBundle: SignedLicenseBundle?

    private init() {
        state = .free
        migrateLegacyLicenseIfNeeded()
        reloadFromKeychain()
    }

    var isPro: Bool { state.tier == .pro }

    func canCreateInstance(currentCount: Int) -> Bool {
        currentCount < state.maxInstances
    }

    func remainingInstanceSlots(currentCount: Int) -> Int {
        max(0, state.maxInstances == .max ? Int.max : state.maxInstances - currentCount)
    }

    func activate(code rawCode: String) async throws {
        let normalized = normalize(code: rawCode)
        guard isValidFormat(normalized) else {
            throw LicenseError.invalidFormat
        }

        let bundle = try await LicenseAPIClient.shared.activate(code: format(code: normalized))
        _ = try LicenseVerifier.verify(bundle: bundle)
        try KeychainStore.save(bundle)

        storedBundle = bundle
        state = makeState(from: bundle)
    }

    func deactivate() async throws {
        guard let code = storedBundle?.activationCode ?? state.activationCode else {
            KeychainStore.delete()
            storedBundle = nil
            state = .free
            return
        }

        try await LicenseAPIClient.shared.deactivate(code: code)
        KeychainStore.delete()
        storedBundle = nil
        state = .free
    }

    func validateOnLaunch() async {
        guard let bundle = KeychainStore.load() else {
            state = .free
            storedBundle = nil
            return
        }

        do {
            _ = try LicenseVerifier.verify(bundle: bundle)
            storedBundle = bundle
            state = makeState(from: bundle)

            if let code = bundle.activationCode {
                try? await LicenseAPIClient.shared.heartbeat(code: code)
            }
        } catch {
            KeychainStore.delete()
            storedBundle = nil
            state = .free
        }
    }

    func refreshDevices() {
        guard isPro else { return }
        let device = currentDevice(isCurrent: true)
        var devices = state.activatedDevices
        if let index = devices.firstIndex(where: { $0.id == device.id }) {
            devices[index] = device
        } else {
            devices.append(device)
        }
        devices = devices.map { item in
            var copy = item
            copy.isCurrent = copy.id == device.id
            return copy
        }
        state.activatedDevices = devices
    }

    private func reloadFromKeychain() {
        guard let bundle = KeychainStore.load() else {
            state = .free
            return
        }

        do {
            _ = try LicenseVerifier.verify(bundle: bundle)
            storedBundle = bundle
            state = makeState(from: bundle)
        } catch {
            KeychainStore.delete()
            state = .free
        }
    }

    private func makeState(from bundle: SignedLicenseBundle) -> LicenseState {
        let payload = bundle.license
        let device = currentDevice(isCurrent: true)
        let activatedAt = ISO8601DateFormatter().date(from: payload.issuedAt) ?? Date()

        return LicenseState(
            tier: payload.tier,
            activationCode: bundle.activationCode,
            activationCodeMask: payload.activationCodeMask,
            activatedDevices: [device],
            activatedAt: activatedAt,
            deviceFingerprint: payload.deviceId
        )
    }

    private func currentDevice(isCurrent: Bool) -> ActivatedDevice {
        ActivatedDevice(
            id: DeviceInfoService.shared.deviceFingerprint,
            name: DeviceInfoService.shared.deviceName,
            activatedAt: Date(),
            isCurrent: isCurrent
        )
    }

    private func migrateLegacyLicenseIfNeeded() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let legacyURL = support.appendingPathComponent("AppReopen/license.json", isDirectory: false)
        guard FileManager.default.fileExists(atPath: legacyURL.path) else { return }
        try? FileManager.default.removeItem(at: legacyURL)
    }

    private func normalize(code: String) -> String {
        code.uppercased().replacingOccurrences(of: "-", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func isValidFormat(_ code: String) -> Bool {
        code.count == 16 && code.allSatisfy { $0.isLetter || $0.isNumber }
    }

    private func format(code: String) -> String {
        stride(from: 0, to: 16, by: 4).map { index in
            let start = code.index(code.startIndex, offsetBy: index)
            let end = code.index(start, offsetBy: 4)
            return String(code[start..<end])
        }.joined(separator: "-")
    }
}
