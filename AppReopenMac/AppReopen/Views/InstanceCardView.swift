import AppKit
import SwiftUI

enum InstanceKind {
    case original
    case clone(AppInstance)
}

struct InstanceCardView: View {
    @EnvironmentObject private var store: AppStore
    let profile: AppProfile
    let kind: InstanceKind
    @State private var isHovered = false

    private var title: String {
        switch kind {
        case .original: return profile.name
        case .clone(let instance): return instance.displayName
        }
    }

    private var appPath: String {
        switch kind {
        case .original: return profile.sourcePath
        case .clone(let instance): return instance.clonePath
        }
    }

    private var bundleInfo: AppBundleInfo {
        switch kind {
        case .original:
            return AppMetadataService.shared.readBundleInfo(
                from: profile.sourcePath,
                fallbackBundleID: profile.bundleIdentifier
            )
        case .clone(let instance):
            return AppMetadataService.shared.readBundleInfo(
                from: instance.clonePath,
                fallbackBundleID: instance.bundleIdentifier
            )
        }
    }

    private var bundleIdentifier: String {
        bundleInfo.bundleIdentifier
    }

    private var isRunning: Bool {
        AppLaunchService.shared.isRunning(bundleIdentifier: bundleIdentifier)
    }

    private var isAvailable: Bool {
        switch kind {
        case .original: return profile.isSourceInstalled
        case .clone(let instance): return instance.isClonePresent
        }
    }

    private var isOutdated: Bool {
        if case .clone(let instance) = kind {
            return store.isOutdated(profile: profile, instance: instance)
        }
        return false
    }

    private var subtitle: String {
        var parts: [String] = []
        switch kind {
        case .original: parts.append("原版")
        case .clone: parts.append("分身")
        }

        if !isAvailable {
            parts.append("不可用")
        } else if isOutdated {
            parts.append("需修复")
        } else if isRunning {
            parts.append("运行中")
        } else {
            parts.append("未运行")
        }
        return parts.joined(separator: " · ")
    }

    private var subtitleColor: Color {
        if !isAvailable { return .red }
        if isOutdated { return .orange }
        if isRunning { return .green }
        return .secondary
    }

    var body: some View {
        HStack(spacing: 14) {
            AppIconView(appPath: appPath, size: 48)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(subtitleColor)

                Text(bundleInfo.bundleIdentifier)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .textSelection(.enabled)

                HStack(spacing: 8) {
                    if let version = bundleInfo.versionDisplay {
                        Label(version, systemImage: "number")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Text(bundleInfo.bundlePath)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                }
            }

            Spacer()

            if isHovered {
                actionButtons
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(isHovered ? 0.08 : 0.04))
        }
        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onHover { isHovered = $0 }
        .onTapGesture(count: 2) {
            launch()
        }
        .contextMenu {
            Button("启动") { launch() }
                .disabled(!isAvailable)

            if case .clone(let instance) = kind {
                if isOutdated || !instance.isClonePresent {
                    Button("修复分身") {
                        Task {
                            await store.refreshInstance(profileID: profile.id, instanceID: instance.id)
                        }
                    }
                }
                Button("在 Finder 中显示") {
                    NSWorkspace.shared.selectFile(instance.clonePath, inFileViewerRootedAtPath: "")
                }
                Divider()
                Button("删除分身", role: .destructive) {
                    store.deleteInstance(profileID: profile.id, instanceID: instance.id)
                }
            }
        }
        .animation(.easeOut(duration: 0.15), value: isHovered)
    }

    @ViewBuilder
    private var actionButtons: some View {
        HStack(spacing: 6) {
            Button("启动") { launch() }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .disabled(!isAvailable)

            if case .clone(let instance) = kind, isOutdated || !instance.isClonePresent {
                Button("修复") {
                    Task {
                        await store.refreshInstance(profileID: profile.id, instanceID: instance.id)
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .disabled(store.isBusy)
            }
        }
    }

    private func launch() {
        switch kind {
        case .original:
            store.launchSource(profile)
        case .clone(let instance):
            store.launchInstance(instance)
        }
    }
}
