import SwiftUI

struct TopStatusBar: View {
    @EnvironmentObject private var store: AppStore
    @Binding var showingAddApp: Bool
    @Binding var showingActivatePro: Bool
    @Binding var showingDeviceManagement: Bool

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                StatusBadge(
                    text: store.licenseTierName,
                    style: store.isPro ? .accent : .neutral
                )
                Text(statusText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                showingActivatePro = true
            } label: {
                Label("输入激活码", systemImage: "bolt.fill")
            }
            .buttonStyle(.bordered)
            .disabled(store.isPro)

            Button {
                showingDeviceManagement = true
            } label: {
                Label("设备管理", systemImage: "laptopcomputer")
            }
            .buttonStyle(.bordered)

            Button {
                showingAddApp = true
            } label: {
                Label("添加应用", systemImage: "plus.app")
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Color(nsColor: .controlBackgroundColor))
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    private var statusText: String {
        if store.isPro {
            return "已创建分身 \(store.totalInstanceCount) 个 · 不限数量"
        }
        return "未激活 · 请先输入激活码再创建分身"
    }
}

struct StatusBadge: View {
    enum Style {
        case neutral, success, warning, accent

        var background: Color {
            switch self {
            case .neutral: return Color(nsColor: .quaternaryLabelColor).opacity(0.35)
            case .success: return Color.green.opacity(0.15)
            case .warning: return Color.orange.opacity(0.15)
            case .accent: return Color.blue.opacity(0.12)
            }
        }

        var foreground: Color {
            switch self {
            case .neutral: return .secondary
            case .success: return .green
            case .warning: return .orange
            case .accent: return .blue
            }
        }
    }

    let text: String
    var style: Style = .neutral

    var body: some View {
        Text(text)
            .font(.caption.weight(.medium))
            .foregroundStyle(style.foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(style.background, in: Capsule())
    }
}
