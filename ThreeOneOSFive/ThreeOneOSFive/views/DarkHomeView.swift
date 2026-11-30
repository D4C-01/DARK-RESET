import SwiftUI

struct DarkHomeView: View {
    @EnvironmentObject var license: LicenseStore
    @StateObject private var installer = PatchesInstaller()
    @State private var toast: String?
    @State private var errorMessage: String?
    @State private var showLicensePanel = false

    private var entries: [PatchEntry] {
        PatchCatalog.shared.entries(for: ["com.dts.freefireth", "com.dts.freefiremax"])
    }

    private var activeCount: Int {
        entries.filter { installer.isActive($0) }.count
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DRTheme.background

                ScrollView {
                    VStack(spacing: 14) {
                        header
                        statusStrip
                        sectionHeader("AIM SYSTEM")
                        if entries.isEmpty {
                            emptyState
                        } else {
                            ForEach(entries) { entry in
                                AimToggleRow(
                                    entry: entry,
                                    isActive: installer.isActive(entry),
                                    isBusy: installer.busyKey == entry.key
                                ) { toggle(entry) }
                            }
                        }
                        if activeCount > 0 { restoreAllButton }
                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                }
            }
            .navigationTitle("DARK RESET")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showLicensePanel = true } label: {
                        Image(systemName: "person.crop.circle")
                            .foregroundStyle(.white)
                    }
                }
            }
            .sheet(isPresented: $showLicensePanel) {
                LicensePanelView().environmentObject(license)
            }
            .overlay(alignment: .bottom) { toastOverlay }
            .alert("Error", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    // MARK: - Subviews

    private var header: some View {
        VStack(spacing: 2) {
            Text("FREE FIRE · TOGGLE SYSTEM")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(DRTheme.muted)
                .tracking(3)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 2)
    }

    private var statusStrip: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(installer.isFreeFireInstalled() ? DRTheme.success : Color.orange)
                .frame(width: 9, height: 9)
            Text(installer.isFreeFireInstalled()
                 ? "Free Fire detectado"
                 : "Free Fire no instalado")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.85))
            Spacer()
            if let s = license.session {
                Text("⏳ \(s.remainingText)")
                    .font(.caption2.monospaced())
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .padding(13)
        .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.06)))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .stroke(.white.opacity(0.08), lineWidth: 1))
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "tray")
                .font(.system(size: 30))
                .foregroundStyle(.white.opacity(0.4))
            Text("Sin parches disponibles")
                .foregroundStyle(.white.opacity(0.7))
            Text("Verifica que Patches/catalog.json esté incluido en el bundle.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.4))
                .multilineTextAlignment(.center)
        }
        .padding(30)
    }

    private var restoreAllButton: some View {
        Button {
            Task {
                await installer.restoreAll()
                Haptics.success()
                showToast("TODO RESTABLECIDO")
            }
        } label: {
            HStack {
                Image(systemName: "arrow.uturn.backward")
                Text("RESTABLECER TODO")
                    .fontWeight(.bold).tracking(1.5)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(RoundedRectangle(cornerRadius: 14)
                .fill(DRTheme.danger.opacity(0.18)))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .stroke(DRTheme.danger.opacity(0.55), lineWidth: 1))
            .foregroundStyle(.white)
        }
        .padding(.top, 6)
    }

    private func sectionHeader(_ t: String) -> some View {
        HStack {
            Text(t)
                .font(.system(size: 10.5, weight: .bold))
                .tracking(3)
                .foregroundStyle(.white.opacity(0.55))
            Spacer()
            Text("\(activeCount)/\(entries.count)")
                .font(.caption2.monospaced())
                .foregroundStyle(.white.opacity(0.4))
        }
        .padding(.top, 4)
    }

    private var toastOverlay: some View {
        Group {
            if let t = toast {
                Text(t)
                    .font(.system(size: 13.5, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(Color.black.opacity(0.78)))
                    .overlay(Capsule().stroke(.white.opacity(0.14)))
                    .padding(.bottom, 30)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: toast)
    }

    // MARK: - Acción

    private func toggle(_ entry: PatchEntry) {
        Task {
            do {
                let nowActive = try await installer.toggle(entry)
                Haptics.medium()
                showToast("\(entry.name) \(nowActive ? "ACTIVADO" : "DESACTIVADO")")
            } catch {
                Haptics.error()
                errorMessage = error.localizedDescription
            }
        }
    }

    private func showToast(_ text: String) {
        toast = text
        Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if toast == text { toast = nil }
        }
    }
}