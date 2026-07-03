import AppKit
import SwiftUI

struct ActivateProSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var activationCode = ""
    @State private var isActivating = false
    @State private var localError: String?

    private var normalizedCode: String {
        activationCode.uppercased().replacingOccurrences(of: "-", with: "")
    }

    private var canActivate: Bool {
        normalizedCode.count == 16 && !isActivating
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    inputSection
                    actionButtons
                    faqSection
                }
                .padding(24)
            }

            Divider()

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color(nsColor: .controlBackgroundColor))
        }
        .frame(width: 440, height: 600)
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "key.fill")
                .font(.system(size: 28))
                .foregroundStyle(.blue)
                .frame(width: 56, height: 56)
                .background(Color.blue.opacity(0.12), in: Circle())

            Text("激活专业版")
                .font(.title2.bold())
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(spacing: 4) {
                Text("请输入激活码")
                    .font(.subheadline)
                Text("激活码格式：XXXX-XXXX-XXXX-XXXX")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 6) {
                Text("激活码")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                TextField("请输入激活码", text: $activationCode)
                    .textFieldStyle(.plain)
                    .font(.body.monospaced())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(localError != nil ? Color.red : Color.blue.opacity(0.5), lineWidth: 1.5)
                    )
                    .onChange(of: activationCode) { newValue in
                        activationCode = formatAsTyping(newValue)
                        localError = nil
                    }
            }

            if let localError {
                Text(localError)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                activate()
            } label: {
                Label("立即激活", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!canActivate)

            Button {
                if let url = URL(string: "https://github.com") {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                Label("没有激活码？去购买专业版", systemImage: "cart")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .tint(.orange)
        }
    }

    private var faqSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("常见问题")
                .font(.subheadline.weight(.semibold))

            faqItem(
                icon: "envelope.fill",
                title: "没有收到激活码？",
                detail: "请检查邮件垃圾箱，或联系客服获取"
            )

            faqItem(
                icon: "questionmark.circle.fill",
                title: "激活码无效？",
                detail: "请确保激活码输入正确，注意大小写"
            )
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func faqItem(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.blue)
                .frame(width: 20)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func activate() {
        isActivating = true
        localError = nil

        Task {
            do {
                try await store.activatePro(code: activationCode)
                dismiss()
            } catch {
                localError = error.localizedDescription
            }
            isActivating = false
        }
    }

    private func formatAsTyping(_ input: String) -> String {
        let filtered = input.uppercased().filter { $0.isLetter || $0.isNumber }
        let limited = String(filtered.prefix(16))
        return stride(from: 0, to: limited.count, by: 4).map { index in
            let start = limited.index(limited.startIndex, offsetBy: index)
            let end = limited.index(start, offsetBy: min(4, limited.count - index))
            return String(limited[start..<end])
        }.joined(separator: "-")
    }
}

struct DeviceManagementSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var showingActivate = false
    @State private var isDeactivating = false
    @State private var localError: String?

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("设备管理")
                    .font(.title3.bold())
                Text(store.licenseTierName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 20)
            .padding(.bottom, 16)

            ScrollView {
                VStack(spacing: 16) {
                    currentDeviceCard
                    activatedDevicesSection
                    licenseLimitsCard

                    if let localError {
                        Text(localError)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if store.isPro {
                        Button(role: .destructive) {
                            deactivateLicense()
                        } label: {
                            Label("解绑本机（转移许可证）", systemImage: "rectangle.portrait.and.arrow.right")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(isDeactivating)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }

            Divider()

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color(nsColor: .controlBackgroundColor))
        }
        .frame(width: 460, height: 520)
        .sheet(isPresented: $showingActivate) {
            ActivateProSheet()
        }
    }

    private var currentDeviceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "desktopcomputer")
                    .foregroundStyle(.blue)
                Text("当前设备")
                    .font(.subheadline.weight(.semibold))
            }

            VStack(alignment: .leading, spacing: 8) {
                LabeledRow(label: "设备名称", value: DeviceInfoService.shared.deviceName)
                LabeledRow(label: "设备 ID", value: DeviceInfoService.shared.shortDeviceID, monospaced: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.blue.opacity(0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var activatedDevicesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("已激活设备 (\(store.activatedDeviceCount)/\(store.maxDevices))")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button {
                    store.refreshLicenseDevices()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }

            if store.activatedDevices.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "laptopcomputer.trianglebadge.exclamationmark")
                        .font(.system(size: 36))
                        .foregroundStyle(.tertiary)
                    Text("暂无激活设备")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            } else {
                ForEach(store.activatedDevices) { device in
                    HStack(spacing: 10) {
                        Image(systemName: device.isCurrent ? "desktopcomputer" : "laptopcomputer")
                            .foregroundStyle(device.isCurrent ? .blue : .secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(device.name)
                                    .font(.subheadline.weight(.medium))
                                if device.isCurrent {
                                    Text("本机")
                                        .font(.caption2)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(Color.blue.opacity(0.12), in: Capsule())
                                        .foregroundStyle(.blue)
                                }
                            }
                            Text(String(device.id.prefix(12)) + "...")
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(10)
                    .background(Color(nsColor: .windowBackgroundColor), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var licenseLimitsCard: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text("许可证限制：")
                    .font(.subheadline.weight(.semibold))

                Text("• 可绑定设备：\(store.maxDevices) 台")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("• 创建分身：\(store.isPro ? "已激活，数量不限" : "需激活专业版")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if !store.isPro {
                Button("升级到专业版") {
                    showingActivate = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
                .controlSize(.regular)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func deactivateLicense() {
        isDeactivating = true
        localError = nil
        Task {
            do {
                try await store.deactivatePro()
            } catch {
                localError = error.localizedDescription
            }
            isDeactivating = false
        }
    }
}

private struct LabeledRow: View {
    let label: String
    let value: String
    var monospaced = false

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(monospaced ? .caption.monospaced() : .caption)
        }
    }
}
