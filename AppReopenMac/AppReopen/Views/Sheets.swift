import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct AddAppSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("添加应用")
                .font(.title2.bold())

            Text("选择要支持多开的 .app 应用。AppReopen 会复制应用并修改 Bundle ID，使 macOS 将其视为独立应用。")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Spacer()
                Button("取消") {
                    dismiss()
                }
                Button("选择应用...") {
                    pickApplication()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 420)
    }

    private func pickApplication() {
        let panel = NSOpenPanel()
        panel.title = "选择应用"
        panel.allowedContentTypes = [.application]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")

        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            try store.addProfile(from: url)
            dismiss()
        } catch {
            store.lastError = error.localizedDescription
        }
    }
}

struct CreateInstanceSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let profile: AppProfile
    @State private var displayName = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("新建\(profile.name)分身")
                .font(.title2.bold())

            Text("为 \(profile.name) 创建一个新的独立分身。首次启动时需要单独登录账号。")
                .foregroundStyle(.secondary)

            TextField("分身名称（可选）", text: $displayName)
                .textFieldStyle(.roundedBorder)

            HStack {
                Spacer()
                Button("取消") {
                    dismiss()
                }
                Button("创建") {
                    Task {
                        await store.createInstance(for: profile.id, displayName: displayName)
                        dismiss()
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(store.isBusy)
            }
        }
        .padding(24)
        .frame(width: 420)
    }
}

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var apiBaseURL = UserDefaults.standard.string(forKey: "licenseAPIBaseURL")
        ?? LicenseAPIConfig.defaultBaseURL.absoluteString

    var body: some View {
        Form {
            Section {
                LabeledContent("当前版本") {
                    Text(store.licenseTierName)
                }
                LabeledContent("激活服务") {
                    TextField("API 地址", text: $apiBaseURL)
                        .textFieldStyle(.roundedBorder)
                }
            } header: {
                Text("许可证")
            }

            Section {
                LabeledContent("克隆目录") {
                    Text("\(AppCloneService.shared.clonesRootDisplayPath)/")
                        .textSelection(.enabled)
                }
                LabeledContent("配置目录") {
                    Text("~/Library/Application Support/AppReopen/")
                        .textSelection(.enabled)
                }
            } header: {
                Text("存储位置")
            }
        }
        .formStyle(.grouped)
        .frame(width: 860, height: 560)
        .onDisappear {
            UserDefaults.standard.set(apiBaseURL, forKey: "licenseAPIBaseURL")
        }
    }
}
