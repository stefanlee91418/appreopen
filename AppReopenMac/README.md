# AppReopen

macOS 应用多开工具。通过克隆 `.app` 并修改 Bundle ID，让微信、钉钉等单实例应用可以同时运行多个账号。

## 原理

macOS 使用 **Bundle Identifier** 区分应用，沙盒数据存储在 `~/Library/Containers/{BundleID}/`。

AppReopen 对每个副本执行：

1. 复制源应用到 `~/Library/Application Support/AppReopen/Clones/`（不在启动台显示）
2. 修改 `Info.plist` 中的 `CFBundleIdentifier`（每个副本唯一）
3. 清除隔离属性（`xattr -rc`）
4. 本地 ad-hoc 重签名（`codesign --force --deep --sign -`）

这样 macOS 会把每个副本当作独立应用，各自拥有独立的登录状态和数据目录。

## 功能

- 快捷添加微信、钉钉（自动检测安装路径）
- 支持手动选择任意 `.app` 应用
- 创建、启动、更新、删除副本
- 源应用升级后，一键更新过期副本（保留原有数据）
- 显示运行状态与版本信息

## 环境要求

- macOS 14.0+
- Xcode 15+

## 构建与运行

```bash
cd AppReopenMac
xcodebuild -scheme AppReopen -configuration Debug -derivedDataPath build build
open build/Build/Products/Debug/AppReopen.app
```

或在 Xcode 中打开 `AppReopen.xcodeproj`，按 ⌘R 运行。

Release 打包：

```bash
cd AppReopenMac
xcodebuild -scheme AppReopen -configuration Release -derivedDataPath build clean build
rm -rf dist/AppReopen.app
cp -R build/Build/Products/Release/AppReopen.app dist/
ditto -c -k --sequesterRsrc --keepParent dist/AppReopen.app dist/AppReopen-v1.0-universal.zip
```

## 使用步骤

1. 启动 AppReopen
2. 在左侧点击「微信」或「钉钉」快捷添加，或通过「+」选择其他应用
3. 选中应用后，点击「新建副本」
4. 点击「启动」打开副本，首次使用需单独登录账号
5. 源应用更新后，若副本标记为「需更新」，点击「更新」重建副本（聊天记录等数据保留在对应 Container 中）

## 存储位置

| 内容 | 路径 |
|------|------|
| 应用副本 | `~/Library/Application Support/AppReopen/Clones/` |
| 配置文件 | `~/Library/Application Support/AppReopen/profiles.json` |
| 副本数据 | `~/Library/Containers/com.appreopen.{id}.slot{N}/` |

## 注意事项

- 首次启动副本时，macOS 可能提示安全警告，可在「系统设置 → 隐私与安全性」中允许
- 删除副本应用不会自动删除 Container 数据；如需彻底清理，可手动删除对应 Container 目录
- 本工具不修改源应用，仅在用户目录下创建副本
- 部分应用可能有额外的单实例检测机制，如遇问题请反馈

## 项目结构

```
AppReopen/
├── AppReopenApp.swift      # 入口
├── AppStore.swift          # 状态管理与持久化
├── Models/
│   └── AppProfile.swift    # 应用与副本模型
├── Services/
│   ├── AppCloneService.swift    # 克隆、签名、版本检测
│   ├── AppLaunchService.swift   # 启动与进程管理
│   └── AppMetadataService.swift # 读取 Bundle 信息
└── Views/
    ├── ContentView.swift
    ├── InstanceListView.swift
    └── Sheets.swift
```

## License

MIT
