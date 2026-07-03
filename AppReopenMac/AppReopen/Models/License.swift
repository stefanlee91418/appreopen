import Foundation

enum LicenseTier: String, Codable {
    case free
    case pro
}

struct SignedLicensePayload: Codable, Equatable {
    let tier: LicenseTier
    let deviceId: String
    let deviceName: String
    let issuedAt: String
    let activationCodeMask: String
    let maxDevices: Int
}

struct SignedLicenseBundle: Codable, Equatable {
    let license: SignedLicensePayload
    let signature: String
    let activationCode: String?
    let canonical: String?

    enum CodingKeys: String, CodingKey {
        case license
        case signature
        case activationCode
        case canonical
    }
}

struct ActivatedDevice: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var activatedAt: Date
    var isCurrent: Bool
}

struct LicenseState: Codable, Equatable {
    var tier: LicenseTier
    var activationCode: String?
    var activationCodeMask: String?
    var activatedDevices: [ActivatedDevice]
    var activatedAt: Date?
    var deviceFingerprint: String?

    static let free = LicenseState(
        tier: .free,
        activationCode: nil,
        activationCodeMask: nil,
        activatedDevices: [],
        activatedAt: nil,
        deviceFingerprint: nil
    )

    var maxInstances: Int {
        tier == .pro ? .max : 0
    }

    var maxDevices: Int {
        tier == .pro ? 5 : 1
    }

    var tierDisplayName: String {
        tier == .pro ? "专业版" : "未激活"
    }
}

enum LicenseError: LocalizedError {
    case invalidFormat
    case invalidCode
    case deviceLimitReached
    case deviceMismatch
    case tampered
    case revoked
    case networkError(String)
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .invalidFormat:
            return "激活码格式不正确，请使用 XXXX-XXXX-XXXX-XXXX 格式"
        case .invalidCode:
            return "激活码无效，请检查后重试"
        case .deviceLimitReached:
            return "已达到设备绑定上限"
        case .deviceMismatch:
            return "该激活码已绑定其他设备，无法二次激活"
        case .tampered:
            return "许可证校验失败，请重新激活"
        case .revoked:
            return "激活码已被吊销"
        case .networkError(let message):
            return "网络错误：\(message)"
        case .serverError(let message):
            return message
        }
    }
}

struct LicenseAPIErrorResponse: Codable {
    let error: String
    let message: String?
}

struct LicenseActivateAPIResponse: Codable {
    let license: SignedLicensePayload
    let signature: String
    let canonical: String
}

struct LicenseDeactivateAPIResponse: Codable {
    let ok: Bool
}

struct LicenseHeartbeatAPIResponse: Codable {
    let ok: Bool
}

enum LicenseAPIConfig {
    static let defaultBaseURL = URL(string: "http://47.119.21.98:8787")!

    static var baseURL: URL {
        if let saved = UserDefaults.standard.string(forKey: "licenseAPIBaseURL"),
           let url = URL(string: saved) {
            return url
        }
        return defaultBaseURL
    }
}
