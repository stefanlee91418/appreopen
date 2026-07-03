import SwiftUI

struct FooterBar: View {
    private let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    private let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"

    var body: some View {
        HStack {
            HStack(spacing: 6) {
                Text("v\(appVersion) (\(buildNumber))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
                Text("已是最新版本")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("联系作者：379454125@qq.com")
                .font(.caption)
                .foregroundStyle(.secondary)  
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(Color(nsColor: .controlBackgroundColor))
        .overlay(alignment: .top) {
            Divider()
        }
    }
}
