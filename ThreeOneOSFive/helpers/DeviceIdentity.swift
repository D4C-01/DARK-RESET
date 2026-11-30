import Foundation
import UIKit
import CryptoKit

enum DeviceIdentity {
    /// Identificador estable: IDFV + modelo de hardware → SHA-256 → 16 hex.
    static var stableID: String {
        let idfv  = UIDevice.current.identifierForVendor?.uuidString ?? "no-idfv"
        let model = hardwareModel()
        let raw   = "\(idfv)|\(model)"
        let digest = SHA256.hash(data: Data(raw.utf8))
        return digest.prefix(16).map { String(format: "%02x", $0) }.joined()
    }

    /// Nombre legible del dispositivo (iPhone14,2, iPad13,4, ...)
    static func hardwareModel() -> String {
        var sysinfo = utsname()
        uname(&sysinfo)
        return withUnsafePointer(to: &sysinfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
                String(cString: $0)
            }
        }
    }

    /// Versión de sistema para enviar en headers (opcional).
    static var systemVersion: String { UIDevice.current.systemVersion }
}