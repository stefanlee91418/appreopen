import CryptoKit
import Foundation
import IOKit

final class DeviceInfoService {
    static let shared = DeviceInfoService()

    private static let fingerprintSalt = "com.appreopen.license.v1"

    private init() {}

    var deviceName: String {
        Host.current().localizedName ?? "Mac"
    }

    var deviceID: String {
        deviceFingerprint
    }

    var deviceFingerprint: String {
        let material = [
            hardwareUUID() ?? "no-uuid",
            serialNumber() ?? "no-serial",
            Self.fingerprintSalt,
        ].joined(separator: "|")
        return sha256Hex(material)
    }

    var shortDeviceID: String {
        let id = deviceFingerprint
        if id.count <= 16 { return id }
        return String(id.prefix(12)) + "..."
    }

    private func hardwareUUID() -> String? {
        let service = IOServiceGetMatchingService(
            kIOMainPortDefault,
            IOServiceMatching("IOPlatformExpertDevice")
        )
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        guard let uuid = IORegistryEntryCreateCFProperty(
            service,
            kIOPlatformUUIDKey as CFString,
            kCFAllocatorDefault,
            0
        )?.takeRetainedValue() as? String else {
            return nil
        }
        return uuid
    }

    private func serialNumber() -> String? {
        let service = IOServiceGetMatchingService(
            kIOMainPortDefault,
            IOServiceMatching("IOPlatformExpertDevice")
        )
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        guard let serial = IORegistryEntryCreateCFProperty(
            service,
            kIOPlatformSerialNumberKey as CFString,
            kCFAllocatorDefault,
            0
        )?.takeRetainedValue() as? String else {
            return nil
        }
        return serial
    }

    private func sha256Hex(_ value: String) -> String {
        let digest = SHA256.hash(data: Data(value.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
