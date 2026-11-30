import Foundation

struct LicenseSession: Codable, Equatable {
    var code:        String
    var deviceID:    String
    var expiresAt:   Date
    var maxDevices:  Int
    var label:       String

    var isExpired: Bool { Date() >= expiresAt }

    var remaining: TimeInterval { max(0, expiresAt.timeIntervalSinceNow) }

    var remainingText: String {
        let s = Int(remaining)
        let d = s / 86_400
        let h = (s % 86_400) / 3_600
        let m = (s % 3_600) / 60
        if d > 0 { return "\(d)d \(h)h \(m)m" }
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }
}

enum LicenseError: LocalizedError, Equatable {
    case network(String)
    case invalidKey
    case expired
    case deviceLimit(Int, Int)       // (max, used)
    case revoked
    case deviceNotRegistered
    case decoding

    var errorDescription: String? {
        switch self {
        case .network(let m):            return "Error de red: \(m)"
        case .invalidKey:                return "Key inválida."
        case .expired:                   return "La key ha vencido."
        case .deviceLimit(let mx, let u):return "Límite de \(mx) dispositivos (\(u) en uso)."
        case .revoked:                   return "La key fue revocada por el administrador."
        case .deviceNotRegistered:       return "Este dispositivo no está registrado en la key."
        case .decoding:                  return "Respuesta inválida del servidor."
        }
    }
}