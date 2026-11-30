import Foundation
import Combine

enum PatchInstallError: LocalizedError {
    case containerNotFound(String)
    case sourceMissing(String)
    case writeFailed(String, String)
    case restoreFailed(String, String)

    var errorDescription: String? {
        switch self {
        case .containerNotFound(let b):
            return "No se encontró \(b). Instala y abre Free Fire una vez."
        case .sourceMissing(let p):
            return "Recurso del parche ausente en el bundle: \(p)"
        case .writeFailed(let f, let m):
            return "Error aplicando \(f): \(m)"
        case .restoreFailed(let f, let m):
            return "Error restaurando \(f): \(m)"
        }
    }
}

@MainActor
final class PatchesInstaller: ObservableObject {
    /// Keys de parches aplicados actualmente (persistido).
    @Published private(set) var activeKeys: Set<String> = []
    @Published private(set) var busyKey: String?

    private let persistKey  = "darkreset.activePatches.v1"
    private let store       = ContainerStore()

    init() {
        if let arr = UserDefaults.standard.array(forKey: persistKey) as? [String] {
            activeKeys = Set(arr)
        }
    }

    // MARK: - API pública

    func isActive(_ entry: PatchEntry) -> Bool { activeKeys.contains(entry.key) }

    func isFreeFireInstalled() -> Bool {
        ["com.dts.freefireth", "com.dts.freefiremax"].contains {
            store.resolveAppContainerPath(bundleID: $0) != nil
        }
    }

    /// Devuelve true si quedó ACTIVADO, false si quedó DESACTIVADO.
    @discardableResult
    func toggle(_ entry: PatchEntry) async throws -> Bool {
        guard busyKey == nil else { return isActive(entry) }
        busyKey = entry.key
        defer { busyKey = nil }

        if isActive(entry) {
            try await restore(entry)
            activeKeys.remove(entry.key)
            persist()
            return false
        } else {
            try await apply(entry)
            activeKeys.insert(entry.key)
            persist()
            return true
        }
    }

    func apply(_ entry: PatchEntry) async throws {
        let container = try resolveContainer(for: entry)
        for file in entry.files {
            let src = try bundleURL(folder: entry.folder, file: file.name)
            let dst = container.appendingPathComponent(file.relativePath)
            try install(from: src, to: dst, kind: .write)
        }
    }

    func restore(_ entry: PatchEntry) async throws {
        let container = try resolveContainer(for: entry)
        for file in entry.files {
            let src = try bundleURL(folder: entry.originalFolder, file: file.name)
            let dst = container.appendingPathComponent(file.relativePath)
            try install(from: src, to: dst, kind: .restore)
        }
    }

    /// Restaura TODO lo que esté activo (botón "Restablecer todo").
    func restoreAll() async {
        let entries = PatchCatalog.shared.patches.filter { activeKeys.contains($0.key) }
        for e in entries {
            do { try await restore(e); activeKeys.remove(e.key) }
            catch { print("restoreAll failed for \(e.key): \(error)") }
        }
        persist()
    }

    // MARK: - Privados

    private enum InstallKind { case write, restore }

    private func resolveContainer(for entry: PatchEntry) throws -> URL {
        for bundleID in entry.alternateBundleIDs {
            if let path = store.resolveAppContainerPath(bundleID: bundleID) {
                return URL(fileURLWithPath: path, isDirectory: true)
            }
        }
        throw PatchInstallError.containerNotFound(entry.bundleID)
    }

    private func bundleURL(folder: String, file: String) throws -> URL {
        // 1) folder reference real
        if let url = Bundle.main.url(forResource: file, withExtension: nil,
                                     subdirectory: "Patches/\(folder)") {
            return url
        }
        // 2) group resource aplanada
        if let url = Bundle.main.url(forResource: file, withExtension: nil,
                                     subdirectory: folder) {
            return url
        }
        // 3) flat
        if let url = Bundle.main.url(forResource: file, withExtension: nil) {
            return url
        }
        throw PatchInstallError.sourceMissing("\(folder)/\(file)")
    }

    private func install(from src: URL, to dst: URL, kind: InstallKind) throws {
        let dir = dst.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        do {
            if FileManager.default.fileExists(atPath: dst.path) {
                _ = try FileReplacementService.replace(target: dst, with: src)
            } else {
                try FileManager.default.copyItem(at: src, to: dst)
            }
        } catch {
            switch kind {
            case .write:   throw PatchInstallError.writeFailed(dst.lastPathComponent, error.localizedDescription)
            case .restore: throw PatchInstallError.restoreFailed(dst.lastPathComponent, error.localizedDescription)
            }
        }
    }

    private func persist() {
        UserDefaults.standard.set(Array(activeKeys), forKey: persistKey)
    }
}