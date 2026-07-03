import SwiftUI

private enum SidebarTab: String, CaseIterable, Identifiable {
    case announcement = "公告"
    case guide = "使用说明"

    var id: String { rawValue }
}

struct RightSidebarView: View {
    @State private var selectedTab: SidebarTab = .guide

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            Divider()
            tabContent
                .frame(maxHeight: .infinity)
            Divider()
            aboutCard
        }
        .frame(width: 280)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(SidebarTab.allCases) { tab in
                Button {
                    selectedTab = tab
                } label: {
                    Text(tab.rawValue)
                        .font(.subheadline.weight(selectedTab == tab ? .semibold : .regular))
                        .foregroundStyle(selectedTab == tab ? .primary : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            selectedTab == tab
                                ? Color(nsColor: .windowBackgroundColor)
                                : Color.clear
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }

    @ViewBuilder
    private var tabContent: some View {
        ScrollView {
            switch selectedTab {
            case .announcement:
                announcementContent
            case .guide:
                guideContent
            }
        }
        .padding(16)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var announcementContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("欢迎使用多开助手")
                .font(.headline)

            Text("本工具为开源项目，通过克隆应用并修改 Bundle ID 实现多开，不修改原版应用，数据各自独立存储。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            infoBox(
                icon: "sparkles",
                title: "v1.0 已发布",
                message: "支持微信、钉钉快捷添加，以及任意 .app 自定义多开。"
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var guideContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            guideStep(number: 1, text: "点击「+ 新建微信分身」或「添加应用」，创建独立副本。")
            guideStep(number: 2, text: "双击实例卡片，或点击「启动」打开对应分身。")
            guideStep(number: 3, text: "源应用升级后，若分身异常，点击「修复」重建副本，聊天记录不会丢失。")

            infoBox(
                icon: "info.circle",
                title: "数据说明",
                message: "每个分身的数据保存在 ~/Library/Containers/ 下，与 Bundle ID 一一对应，互不影响。"
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func guideStep(number: Int, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Circle().fill(Color.blue))

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func infoBox(icon: String, title: String, message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.blue)
                .font(.subheadline)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.blue.opacity(0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "app.badge.checkmark")
                    .font(.title2)
                    .foregroundStyle(.blue)
                    .frame(width: 36, height: 36)
                    .background(Color.blue.opacity(0.12), in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text("AppReopen")
                        .font(.subheadline.weight(.semibold))
                    Text("开源 · 本地运行 · 数据不上传")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Text("副本目录：\(AppCloneService.shared.clonesRootDisplayPath)/")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(16)
    }
}
