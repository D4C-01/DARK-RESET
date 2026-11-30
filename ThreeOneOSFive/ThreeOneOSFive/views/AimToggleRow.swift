import SwiftUI

struct AimToggleRow: View {
    let entry: PatchEntry
    let isActive: Bool
    let isBusy: Bool
    let onTap: () -> Void

    private var icon: String {
        switch entry.key {
        case "aim-drag":  return "scope"
        case "aim-neck":  return "figure.walk.motion"
        case "aim-pecho": return "target"
        case "antena":    return "antenna.radiowaves.left.and.right"
        default:          return "sparkles"
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(DRTheme.blue.opacity(0.4))
                        .frame(width: 48, height: 48)
                    Image(systemName: icon)
                        .foregroundStyle(.white)
                        .font(.system(size: 21, weight: .semibold))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.name)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(isActive ? DRTheme.success : .white.opacity(0.35))
                            .frame(width: 6, height: 6)
                        Text(isActive ? "ACTIVADO" : "DESACTIVADO")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(isActive ? DRTheme.success : .white.opacity(0.4))
                            .tracking(1.6)
                    }
                }
                Spacer()
                if isBusy {
                    ProgressView().tint(.white).scaleEffect(0.85)
                } else {
                    ZStack {
                        Capsule()
                            .fill(isActive ? DRTheme.success.opacity(0.25) : .white.opacity(0.08))
                            .frame(width: 44, height: 26)
                        Circle()
                            .fill(isActive ? DRTheme.success : .white.opacity(0.55))
                            .frame(width: 20, height: 20)
                            .offset(x: isActive ? 9 : -9)
                            .animation(.spring(response: 0.3, dampingFraction: 0.75),
                                       value: isActive)
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 18)
                .fill(.white.opacity(isActive ? 0.10 : 0.06)))
            .overlay(RoundedRectangle(cornerRadius: 18)
                .stroke(isActive ? DRTheme.blue.opacity(0.85) : .white.opacity(0.08),
                        lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
    }
}