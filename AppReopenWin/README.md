# AppReopenWin

Windows 版应用多开 POC（Tauri 2 + Rust）。当前实现：**关闭微信 Mutex + 启动新进程**。

## 环境要求

- Windows 10/11
- [Rust](https://rustup.rs/) stable
- [Node.js](https://nodejs.org/) 18+
- WebView2（Windows 11 自带；Win10 需安装 [Runtime](https://developer.microsoft.com/microsoft-edge/webview2/)）

## 快速开始

```bash
cd AppReopenWin
npm install

# 首次构建前生成图标（复用 macOS 母版）
npm run tauri icon ../AppReopenMac/AppReopen/Assets.xcassets/AppIcon.appiconset/icon_1024x1024.png

npm run tauri dev
```

发布构建：

```bash
npm run tauri build
```

产物：`src-tauri/target/release/bundle/`

## 项目结构

```
AppReopenWin/
├── src/                    # 前端（Vite + 原生 JS）
├── src-tauri/
│   └── src/
│       ├── commands.rs     # Tauri 命令入口
│       └── core/
│           ├── wechat.rs   # 注册表解析安装路径
│           ├── mutex.rs    # 关闭单实例 Mutex
│           ├── process.rs  # 进程枚举与启动
│           ├── instance.rs # 多开编排
│           └── profile.rs  # profiles.json 持久化
│       └── platform/win32/
│           ├── registry.rs
│           ├── ntapi.rs    # 句柄枚举
│           └── privilege.rs
```

## 核心流程

1. `WeChatResolver` 从注册表读取 `WeChat.exe` / `XWeChat.exe`
2. 首次启动：直接 `CreateProcess`
3. 再次多开：枚举已有微信进程的 Mutant 句柄 → `DuplicateHandle(DUPLICATE_CLOSE_SOURCE)` → 再启动

## Mutex 名称

| 版本 | 名称 |
|------|------|
| 微信 3.x | `_WeChat_App_Instance_Identity_Mutex_Name` |
| 微信 4.x | `XWeChat_App_Instance_Identity_Mutex_Name` |

## 配置路径

```
%APPDATA%\AppReopen\profiles.json
```

## 权限说明

枚举其他进程句柄可能需要 **SeDebugPrivilege**。若多开失败，可尝试「以管理员身份运行」。

## 微信检测不到？

POC 会按以下顺序查找安装路径：

1. 注册表（HKCU / HKLM）：`InstallPath`、`InstallDir`、`InstallLocation`、`DisplayIcon`
2. 常见目录：`C:\Program Files\Tencent\WeChat` 等
3. 若微信**正在运行**，从进程路径反查

微信 4.x 主程序多为 **`Weixin.exe`**，常见路径：

```
C:\Program Files\Tencent\Weixin\Weixin.exe
```

手动确认：

```cmd
dir "C:\Program Files\Tencent\Weixin\Weixin.exe"
reg query "HKCU\Software\Tencent\Weixin" /v InstallPath
```

若仍检测失败，可先**打开微信**再点「添加到列表」。

## 与 macOS 版对齐

- 许可证 API 可复用 `AppReopenServer/`
- `profiles.json` 字段与 macOS 版概念一致（`AppProfile` / `AppInstance`）

## 开发注意

本仓库在 macOS 上仅用于编辑代码；**编译与运行需在 Windows 上执行**。非 Windows 平台 `cargo check` 会使用 stub 实现。
