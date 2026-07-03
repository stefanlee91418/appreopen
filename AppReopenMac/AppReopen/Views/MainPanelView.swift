import SwiftUI

struct MainPanelView: View {
    @EnvironmentObject private var store: AppStore
    @Binding var showingAddApp: Bool
    @Binding var showingCreateInstance: Bool
    let refreshToken: Int

    var body: some View {
        ScrollView {
            if store.profiles.isEmpty {
                emptyState
            } else {
                LazyVStack(alignment: .leading, spacing: 24) {
                    ForEach(store.profiles) { profile in
                        AppSectionView(
                            profile: profile,
                            showingCreateInstance: $showingCreateInstance,
                            refreshToken: refreshToken
                        )
                    }
                }
                .padding(20)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)

            Text("还没有添加应用")
                .font(.title2.weight(.semibold))

            Text("添加快捷应用或从 /Applications 选择任意 .app 开始多开")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                ForEach(AppPreset.builtIn) { preset in
                    Button {
                        do {
                            try store.addPreset(preset)
                        } catch {
                            store.lastError = error.localizedDescription
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if let path = preset.resolvedSourcePath() {
                                AppIconView(appPath: path, size: 28)
                            }
                            Text(preset.name)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered)
                    .disabled(preset.resolvedSourcePath() == nil)
                }

                Button("选择其他应用…") {
                    showingAddApp = true
                }
                .buttonStyle(.borderedProminent)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
}

struct AppSectionView: View {
    @EnvironmentObject private var store: AppStore
    let profile: AppProfile
    @Binding var showingCreateInstance: Bool
    let refreshToken: Int

    private var versionText: String {
        store.sourceVersion(for: profile)?.shortVersion ?? "—"
    }

    private var sectionTitle: String {
        "\(profile.name.uppercased()) · \(versionText) · \(profile.instances.count)"
    }

    private var sourceBundleID: String {
        profile.bundleIdentifier
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(sectionTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .tracking(0.4)

                    Spacer()

                    Button {
                        store.selectedProfileID = profile.id
                        showingCreateInstance = true
                    } label: {
                        Text("+ 新建\(profile.name)分身")
                            .font(.subheadline)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.blue)
                    .disabled(!profile.isSourceInstalled || store.isBusy || store.remainingInstanceSlots <= 0)
                }

                Text(sourceBundleID)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .textSelection(.enabled)
            }

            VStack(spacing: 8) {
                InstanceCardView(profile: profile, kind: .original)
                    .id("\(profile.id)-original-\(refreshToken)")

                ForEach(profile.instances) { instance in
                    InstanceCardView(profile: profile, kind: .clone(instance))
                        .id("\(instance.id)-\(refreshToken)")
                }
            }
        }
        .contextMenu {
            Button("打开原版") {
                store.launchSource(profile)
            }
            .disabled(!profile.isSourceInstalled)

            Button("新建分身") {
                store.selectedProfileID = profile.id
                showingCreateInstance = true
            }

            Divider()

            Button("移除应用", role: .destructive) {
                store.removeProfile(profile)
            }
        }
    }
}
