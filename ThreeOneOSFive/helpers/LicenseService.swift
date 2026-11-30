import Foundation

enum LicenseConfig {
    /// ⚠️ Cambia por tu dominio HTTPS público.
   static let baseURL = URL(string: "https://private-private-dark-reset-v1.netlify.app")!
}

struct LicenseService {
    static let shared = LicenseService()

    private struct ServerResponse: Decodable {
        let ok: Bool
        let error: String?
        let expiresAt: Double?
        let maxDevices: Int?
        let label: String?
        let remainingDays: Int?
        let usedDevices: Int?
    }

    func activate(code: String, deviceID: String) async throws -> LicenseSession {
        try await post("/api/activate", body: [
            "code": code, "deviceId": deviceID
        ])
    }

    func validate(_ session: LicenseSession) async throws -> LicenseSession {
        try await post("/api/validate", body: [
            "code": session.code, "deviceId": session.deviceID
        ])
    }

    // MARK: - privado

    private func post(_ path: String, body: [String: String]) async throws -> LicenseSession {
        guard let url = URL(string: path, relativeTo: LicenseConfig.baseURL) else {
            throw LicenseError.decoding
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        req.timeoutInterval = 15

        let (data, resp): (Data, URLResponse)
        do {
            (data, resp) = try await URLSession.shared.data(for: req)
        } catch {
            throw LicenseError.network(error.localizedDescription)
        }
        guard let http = resp as? HTTPURLResponse else { throw LicenseError.decoding }
        guard (200...299).contains(http.statusCode) else {
            throw LicenseError.network("HTTP \(http.statusCode)")
        }
        guard let r = try? JSONDecoder().decode(ServerResponse.self, from: data) else {
            throw LicenseError.decoding
        }
        guard r.ok else {
            switch r.error ?? "" {
            case "expired":                throw LicenseError.expired
            case "device_limit":           throw LicenseError.deviceLimit(r.maxDevices ?? 1, r.usedDevices ?? 0)
            case "device_not_registered":  throw LicenseError.deviceNotRegistered
            case "revoked":                throw LicenseError.revoked
            case "invalid":                throw LicenseError.invalidKey
            default:                       throw LicenseError.invalidKey
            }
        }
        guard let exp = r.expiresAt else { throw LicenseError.decoding }
        return LicenseSession(
            code: body["code"] ?? "",
            deviceID: body["deviceId"] ?? "",
            expiresAt: Date(timeIntervalSince1970: exp / 1000),
            maxDevices: r.maxDevices ?? 1,
            label: r.label ?? ""
        )
    }
}