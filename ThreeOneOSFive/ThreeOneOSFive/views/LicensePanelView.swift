import SwiftUI

struct LicensePanelView: View {
    @EnvironmentObject var license: LicenseStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if let s = license.session {
                    Section("Key") {
                        LabeledContent("Código", value: s.code)
                        LabeledContent("Etiqueta", value: s.label.isEmpty ? "—" : s.label)
                        LabeledContent("Dispositivos máx.", value: "\(s.maxDevices)")
                    }
                    Section("Vencimiento") {
                        LabeledContent("Expira",
                            value: s.expiresAt.formatted(date: .abbreviated, time: .shortened))
                        LabeledContent("Restante", value: s.remainingText)
                        if s.isExpired {
                            Label("KEY VENCIDA", systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(DRTheme.danger)
                        }
                    }
                } else {
                    ContentUnavailableView("Sin licencia",
                        systemImage: "key.slash",
                        description: Text("Vuelve a ingresar una key."))
                }

                Section {
                    Button {
                        Task { await license.refresh() }
                    } label: {
                        Label("Actualizar estado", systemImage: "arrow.clockwise")
                    }
                    Button(role: .destructive) {
                        license.logout()
                        dismiss()
                    } label: {
                        Label("Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .navigationTitle("Mi licencia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}