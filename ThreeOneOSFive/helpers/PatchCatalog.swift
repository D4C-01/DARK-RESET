import Foundation

struct PatchFile: Codable, Hashable {
    let name: String
    let relativePath: String
}

struct PatchEntry: Codable, Identifiable, Hashable {
    let key: String
    let name: String
    let folder: String
    let originalFolder: String
    let bundleID: String
    let files: [PatchFile]

    var id: String { key }

    /// Posibles bundles alternativos donde el mismo parche es válido
    /// (Free Fire global vs Free Fire MAX).
    var alternateBundleIDs: [String] {
        switch bundleID {
        case "com.dts.freefireth": return ["com.dts.freefireth", "com.dts.freefiremax"]
        case "com.dts.freefiremax": return ["com.dts.freefiremax", "com.dts.freefireth"]
        default:                   return [bundleID]
        }
    }
}

struct PatchCatalog: Codable {
    let version: Int
    let patches: [PatchEntry]

    static let shared: PatchCatalog = loadFromBundle()

    private static func loadFromBundle() -> PatchCatalog {
        // 1) subdirectory (folder reference)
        let candidates: [URL?] = [
            Bundle.main.url(forResource: "catalog", withExtension: "json",
                            subdirectory: "Patches"),
            Bundle.main.url(forResource: "catalog", withExtension: "json"),
            Bundle.main.url(forResource: "catalog", withExtension: "json",
                            subdirectory: "Patches", localization: nil)
        ]
        for case let url? in candidates {
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode(PatchCatalog.self, from: data) {
                return decoded
            }
        }
        return PatchCatalog(version: 1, patches: [])
    }

    func entries(for bundleIDs: [String]) -> [PatchEntry] {
        patches.filter { bundleIDs.contains($0.bundleID) }
    }
}