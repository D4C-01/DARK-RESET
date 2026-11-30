import Foundation
import Combine

@MainActor
final class LicenseStore: ObservableObject {
    @Published var session: LicenseSession?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let storageKey = "darkreset.license.v2"

    var isUnlocked: Bool {
        guard let s = session else { return false }
        return !s.isExpired
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode(LicenseSession.self, from: data) {
            session = saved
        }
    }

    func activate(code: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let normalized = code
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()

        do {
            let s = try await LicenseService.shared.activate(
                code: normalized,
                deviceID: DeviceIdentity.stableID
            )
            session = s
            persist()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? error.localizedDescription
        }
    }

    func refresh() async {
        guard let s = session else { return }
        do {
            let fresh = try await LicenseService.shared.validate(s)
            session = fresh
            persist()
        } catch {
            if let le = error as? LicenseError {
                switch le {
                case .expired, .invalidKey, .revoked, .deviceNotRegistered:
                    // invalidar sesión
                    session = nil
                    UserDefaults.standard.removeObject(forKey: storageKey)
                default:
                    break   // red caída → mantener sesión
                }
            }
        }
    }

    func logout() {
        session = nil
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(session) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}