import AppKit
import SwiftUI

struct AppIconView: View {
    let appPath: String
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let image = loadIcon() {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                Image(systemName: "app.fill")
                    .font(.system(size: size * 0.55))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
    }

    private func loadIcon() -> NSImage? {
        guard FileManager.default.fileExists(atPath: appPath) else { return nil }
        return NSWorkspace.shared.icon(forFile: appPath)
    }
}
