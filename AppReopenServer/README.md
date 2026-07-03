# AppReopen 激活服务（Go）

硬件绑定的激活码服务端：首次激活绑定 `deviceId`，其他设备二次激活返回 `DEVICE_MISMATCH`。

## 环境要求

- Go 1.22+
- 现有 Ed25519 私钥：`keys/private.pem`（与 macOS 客户端内置公钥配对）

## 快速开始

```bash
cd AppReopenServer
go mod tidy
go run ./cmd/generate-code 1    # 生成 1 个测试激活码
go run ./cmd/server             # http://127.0.0.1:8787
```

## 生成激活码

```bash
go run ./cmd/generate-code              # 1 个随机码
go run ./cmd/generate-code 5            # 5 个随机码
go run ./cmd/generate-code 1 1 ABCD1234EFGH5678   # 指定 16 位码
```

数据库只存 `sha256(激活码)`，不存明文。可直接复用已有 `data/license.db`。

## 编译

```bash
go build -o bin/license-server ./cmd/server
go build -o bin/generate-code ./cmd/generate-code
./bin/license-server
```

## API

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/health` | 健康检查 |
| POST | `/api/v1/license/activate` | 激活并返回 Ed25519 签名 license |
| POST | `/api/v1/license/deactivate` | 本机解绑 |
| POST | `/api/v1/license/heartbeat` | 心跳校验 |

### 激活请求示例

```bash
curl -X POST http://127.0.0.1:8787/api/v1/license/activate \
  -H 'Content-Type: application/json' \
  -d '{
    "code": "XXXX-XXXX-XXXX-XXXX",
    "deviceId": "your-device-fingerprint-sha256",
    "deviceName": "My Mac",
    "appVersion": "1.0"
  }'
```

## Docker

```bash
docker compose up -d --build
docker compose exec license-server /app/generate-code 1
```

## 配置

| 环境变量 | 默认值 | 说明 |
|---------|--------|------|
| `PORT` | `8787` | 监听端口 |
| `APPREOPEN_SERVER_ROOT` | 当前工作目录 | 数据与密钥根目录 |

## 密钥

- 私钥：`keys/private.pem`（仅服务端，勿提交仓库）
- 公钥：已内置在 macOS 客户端 `LicenseVerifier.swift`

更换密钥对后需同步更新客户端公钥。
