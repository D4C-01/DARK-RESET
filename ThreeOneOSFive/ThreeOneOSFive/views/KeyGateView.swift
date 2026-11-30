import SwiftUI

struct KeyGateView: View {
    @EnvironmentObject var license: LicenseStore
    @State private var code = ""
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            DRTheme.background

            VStack(spacing: 28) {
                Spacer()

                VStack(spacing: 10) {
                    Text("DARK RESET")
                        .font(.system(size: 42, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .tracking(5)
                    Text("FREE FIRE · AIM SYSTEM")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(DRTheme.muted)
                        .tracking(4)
                }

                VStack(spacing: 14) {
                    HStack(spacing: 10) {
                        Image(systemName: "key.horizontal.fill")
                            .foregroundStyle(.white.opacity(0.6))
                        TextField("DR-XXXXXXXXXXXX", text: $code)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .focused($focused)
                            .foregroundStyle(.white)
                            .font(.system(.body, design: .monospaced))
                            .submitLabel(.go)
                            .onSubmit { submit() }
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.08)))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .stroke(.white.opacity(0.15), lineWidth: 1))

                    if let err = license.errorMessage {
                        Text(err)
                            .font(.footnote)
                            .foregroundStyle(DRTheme.danger)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                    }

                    Button(action: submit) {
                        HStack(spacing: 8) {
                            if license.isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Image(systemName: "lock.open.fill")
                                Text("DESBLOQUEAR")
                                    .fontWeight(.bold)
                                    .tracking(2)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(RoundedRectangle(cornerRadius: 14)
                            .fill(LinearGradient(colors: [DRTheme.blue, DRTheme.blueDeep],
                                                 startPoint: .top, endPoint: .bottom)))
                        .overlay(RoundedRectangle(cornerRadius: 14)
                            .stroke(DRTheme.blue.opacity(0.7), lineWidth: 1))
                        .foregroundStyle(.white)
                    }
                    .disabled(!canSubmit)
                    .opacity(canSubmit ? 1 : 0.5)
                }
                .padding(.horizontal, 28)

                Spacer()

                Text("v1.0 · \(DeviceIdentity.stableID.suffix(6))")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.3))
                    .padding(.bottom, 16)
            }
        }
        .onAppear { focused = true }
    }

    private var canSubmit: Bool {
        !license.isLoading &&
        !code.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func submit() {
        guard canSubmit else { return }
        Haptics.tap()
        Task { await license.activate(code: code) }
    }
}