import Foundation

final class LicenseAPIClient {
    static let shared = LicenseAPIClient()

    private let session: URLSession
    private let decoder = JSONDecoder()

    private init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        session = URLSession(configuration: config)
    }

    func activate(code: String) async throws -> SignedLicenseBundle {
        let body: [String: Any] = [
            "code": code,
            "deviceId": DeviceInfoService.shared.deviceFingerprint,
            "deviceName": DeviceInfoService.shared.deviceName,
            "appVersion": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
        ]

        let response: LicenseActivateAPIResponse = try await post(
            path: "/api/v1/license/activate",
            body: body
        )

        return SignedLicenseBundle(
            license: response.license,
            signature: response.signature,
            activationCode: normalize(code: code),
            canonical: response.canonical
        )
    }

    func deactivate(code: String) async throws {
        let body: [String: Any] = [
            "code": code,
            "deviceId": DeviceInfoService.shared.deviceFingerprint,
        ]
        let _: LicenseDeactivateAPIResponse = try await post(
            path: "/api/v1/license/deactivate",
            body: body
        )
    }

    func heartbeat(code: String) async throws {
        let body: [String: Any] = [
            "code": code,
            "deviceId": DeviceInfoService.shared.deviceFingerprint,
        ]
        let _: LicenseHeartbeatAPIResponse = try await post(
            path: "/api/v1/license/heartbeat",
            body: body
        )
    }

    private func post<T: Decodable>(path: String, body: [String: Any]) async throws -> T {
        let baseURL = LicenseAPIConfig.baseURL
        guard let url = URL(string: path, relativeTo: baseURL) else {
            throw LicenseError.networkError("无效的服务地址")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw LicenseError.networkError(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw LicenseError.networkError("无效响应")
        }

        if (200..<300).contains(http.statusCode) {
            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                throw LicenseError.serverError("解析服务器响应失败")
            }
        }

        if let apiError = try? decoder.decode(LicenseAPIErrorResponse.self, from: data) {
            throw mapAPIError(apiError)
        }

        throw LicenseError.serverError("服务器错误（HTTP \(http.statusCode)）")
    }

    private func mapAPIError(_ error: LicenseAPIErrorResponse) -> LicenseError {
        switch error.error {
        case "INVALID_FORMAT":
            return .invalidFormat
        case "INVALID_CODE":
            return .invalidCode
        case "DEVICE_MISMATCH":
            return .deviceMismatch
        case "REVOKED":
            return .revoked
        default:
            return .serverError(error.message ?? error.error)
        }
    }

    private func normalize(code: String) -> String {
        let normalized = code.uppercased().replacingOccurrences(of: "-", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        return stride(from: 0, to: normalized.count, by: 4).map { index in
            let start = normalized.index(normalized.startIndex, offsetBy: index)
            let end = normalized.index(start, offsetBy: min(4, normalized.count - index))
            return String(normalized[start..<end])
        }.joined(separator: "-")
    }
}
