# AppReopen

跨平台应用多开工具 monorepo。

## 子项目

| 目录 | 平台 | 说明 |
|------|------|------|
| [AppReopenMac/](AppReopenMac/) | macOS | SwiftUI 客户端，克隆 `.app` + 修改 Bundle ID |
| [AppReopenWin/](AppReopenWin/) | Windows | Tauri + Rust POC，Mutex 关闭 + 启动微信 |
| [AppReopenServer/](AppReopenServer/) | 服务端 | Go 许可证激活服务 |
| [AppReopenWeb/](AppReopenWeb/) | Web | Astro 静态官网，产品推广与下载 |

## 快速开始

**macOS 客户端：**

```bash
cd AppReopenMac
xcodebuild -scheme AppReopen -configuration Release -derivedDataPath build build
open dist/AppReopen.app
```

详见 [AppReopenMac/README.md](AppReopenMac/README.md)。

**Windows 客户端：**

```bash
cd AppReopenWin
npm install
npm run tauri dev
```

详见 [AppReopenWin/README.md](AppReopenWin/README.md)。

**许可证服务：**

```bash
cd AppReopenServer
go run ./cmd/server
```

详见 [AppReopenServer/README.md](AppReopenServer/README.md)。

**产品官网：**

```bash
cd AppReopenWeb
npm install
npm run dev
```

详见 [AppReopenWeb/README.md](AppReopenWeb/README.md)。

## License

MIT
