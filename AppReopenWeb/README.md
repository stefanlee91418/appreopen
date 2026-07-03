# AppReopenWeb

AppReopen 产品官网 — Astro 静态站点，用于产品推广、下载引导与文档说明。

## 技术栈

- [Astro](https://astro.build/) 4.x
- Tailwind CSS 3.x
- 纯静态输出，可部署至任意静态托管

## 快速开始

```bash
cd AppReopenWeb
npm install
npm run dev      # http://localhost:4321
npm run build    # 输出到 dist/
npm run preview  # 预览构建结果
```

## 页面结构

| 路径 | 说明 |
|------|------|
| `/` | 首页 Landing Page |
| `/mac` | macOS 版专页 |
| `/windows` | Windows 版专页（实验性 POC） |
| `/pricing` | 定价与功能对比 |
| `/docs/install` | 安装指南 |
| `/docs/activate` | 激活教程 |
| `/privacy` | 隐私政策 |

## 部署（GitHub Pages）

**线上地址：** https://appreopen.bitack.cn

仓库：[stefanlee91418/appreopen](https://github.com/stefanlee91418/appreopen)

推送到 `main` 分支后，GitHub Actions 自动构建并发布 `AppReopenWeb/dist`。

### 首次配置（必做，否则会 deploy 404 或 Jekyll 报错）

**不要用 `jekyll-gh-pages.yml`** — 本站是 Astro 项目，Jekyll 无法构建 `.astro` 文件。

1. 打开 https://github.com/stefanlee91418/appreopen/settings/pages
2. **Build and deployment → Source** 选择 **GitHub Actions**
3. 若仓库里有 `jekyll-gh-pages.yml` workflow，到 Actions 页或 `.github/workflows/` **删除它**
4. 在 Pages 设置中选择 workflow：**Deploy AppReopenWeb**（不是 Jekyll）
5. 到 Actions → **Deploy AppReopenWeb** → **Run workflow** 手动触发一次
6. Custom domain 填 `appreopen.bitack.cn`，DNS 生效后勾选 **Enforce HTTPS**

> 若仓库是 **Private**，需 GitHub Pro 才支持 Pages；公开仓库（Public）免费可用。

2. **阿里云 DNS**（域名 `bitack.cn`）
   - 记录类型：`CNAME`
   - 主机记录：`appreopen`
   - 记录值：`stefanlee91418.github.io`

3. **站长验证**（可选）
   - 复制 `.env.example` 为 `.env`，填入验证码后重新构建部署

### 本地构建

```bash
cd AppReopenWeb
npm install
npm run build    # 输出到 dist/
```

域名配置在 `astro.config.mjs` 的 `site` 字段，SEO 会自动读取。

## 内容维护

文案与数据集中在 `src/data/content.ts`，SEO 元数据在 `src/data/seo.ts`，修改后重新构建即可。

## SEO

本站已针对 **Google** 与 **百度** 做基础优化：

| 能力 | 说明 |
|------|------|
| 页面 meta | 每页独立 title / description / keywords |
| Open Graph / Twitter Card | 社交分享预览 |
| JSON-LD | Organization、WebSite、SoftwareApplication、FAQPage、BreadcrumbList |
| sitemap.xml | 静态站点地图（`public/sitemap.xml`） |
| robots.txt | 允许 Googlebot / Baiduspider 抓取 |
| 百度适配 | `applicable-device`、`mobile-agent`、`renderer` meta |

### 站长验证

复制 `.env.example` 为 `.env`，填入验证码后重新构建：

```bash
PUBLIC_BAIDU_VERIFICATION=百度站长平台token
PUBLIC_GOOGLE_VERIFICATION=Google Search Console token
```

### 上线后提交

1. [Google Search Console](https://search.google.com/search-console) — 提交 `sitemap.xml`
2. [百度搜索资源平台](https://ziyuan.baidu.com) — 提交 sitemap 与域名
3. 确认 `astro.config.mjs` 中 `site` 为实际域名

## License

MIT
