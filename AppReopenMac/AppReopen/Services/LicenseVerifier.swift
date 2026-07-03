import CryptoKit
import Foundation

enum LicenseVerifier {
    // Ed25519 public key — pair with AppReopenServer/keys/private.pem
    private static let publicKeyHex = "63fcff74fd3db5e91ae785cc672dbf003bd609d512f26da4e85616c84b17f458"

    static func canonicalJSON(for license: SignedLicensePayload) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(license)
        guard let json = String(data: data, encoding: .utf8) else {
            throw LicenseError.tampered
        }
        return json
    }

    static func verify(bundle: SignedLicenseBundle) throws -> SignedLicensePayload {
        let payload = bundle.license
        let canonical: String
        if let serverCanonical = bundle.canonical {
            canonical = serverCanonical
        } else {
            canonical = try canonicalJSON(for: payload)
        }

        guard payload.deviceId == DeviceInfoService.shared.deviceFingerprint else {
            throw LicenseError.deviceMismatch
        }

        guard let publicKeyData = Data(hexString: publicKeyHex),
              let signatureData = Data(base64Encoded: bundle.signature),
              let messageData = canonical.data(using: .utf8) else {
            throw LicenseError.tampered
        }

        let publicKey = try Curve25519.Signing.PublicKey(rawRepresentation: publicKeyData)
        guard publicKey.isValidSignature(signatureData, for: messageData) else {
            throw LicenseError.tampered
        }

        return payload
    }
}

private extension Data {
    init?(hexString: String) {
        let length = hexString.count
        guard length % 2 == 0 else { return nil }
        var data = Data(capacity: length / 2)
        var index = hexString.startIndex
        while index < hexString.endIndex {
            let next = hexString.index(index, offsetBy: 2)
            guard next <= hexString.endIndex else { return nil }
            let byte = hexString[index..<next]
            guard let value = UInt8(byte, radix: 16) else { return nil }
            data.append(value)
            index = next
        }
        self = data
    }
}
