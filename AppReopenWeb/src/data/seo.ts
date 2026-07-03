import { site, faqItems, pricing } from './content';

/** 部署域名，与 astro.config.mjs 中 site 保持一致 */
export const SEO = {
  siteUrl: import.meta.env.SITE,
  siteName: site.name,
  alternateName: 'AppReopen',
  locale: 'zh_CN',
  language: 'zh-CN',
  defaultImage: '/og-image.png',
  screenshot: '/screenshots/macos-app.png',
  twitterCard: 'summary_large_image' as const,
  author: site.name,
  /** 在 .env 中设置 PUBLIC_BAIDU_VERIFICATION / PUBLIC_GOOGLE_VERIFICATION */
  baiduVerification: import.meta.env.PUBLIC_BAIDU_VERIFICATION ?? '',
  googleVerification: import.meta.env.PUBLIC_GOOGLE_VERIFICATION ?? '',
};

export interface PageSeo {
  title: string;
  description: string;
  keywords: string;
  ogType?: 'website' | 'article';
}

/** 各页面 SEO 元数据（title ≤ 60 字，description ≤ 160 字为宜） */
export const pageSeo: Record<string, PageSeo> = {
  '/': {
    title: '小应多开 AppReopen — Mac/Windows 微信钉钉应用多开工具',
    description:
      '小应多开（AppReopen）让微信、钉钉、WhatsApp 多账号同时在线。macOS 克隆 .app 独立 Bundle ID，Windows 微信 Mutex 多开。本地运行，数据不上传，激活后分身不限。',
    keywords:
      '应用多开,微信多开,Mac微信多开,钉钉多开,小应多开,AppReopen,Mac多开,微信双开,应用分身,WhatsApp多开,macOS多开工具',
  },
  '/mac': {
    title: 'Mac 微信钉钉多开 — 小应多开 macOS 版下载',
    description:
      '小应多开 macOS 版：克隆 .app 修改 Bundle ID，微信钉钉 WhatsApp 多账号同时登录。Intel/M 芯片通用，数据独立 Container 隔离，不修改原版应用。',
    keywords:
      'Mac微信多开,macOS多开,微信双开Mac,钉钉多开Mac,Bundle ID克隆,应用分身Mac,小应多开Mac,AppReopen Mac,WhatsApp多开Mac',
  },
  '/windows': {
    title: 'Windows 微信多开 — 小应多开 Win 版（实验性）',
    description:
      '小应多开 Windows 版：关闭微信 Mutex 实现多开，支持微信 3.x/4.x。Tauri + Rust 轻量原生，自动检测安装路径，与 macOS 版共用激活码。',
    keywords:
      'Windows微信多开,微信多开Win,微信双开电脑,Mutex多开,小应多开Windows,AppReopen Win,微信4.0多开',
  },
  '/pricing': {
    title: '定价与激活 — 小应多开专业版 ¥19.9 永久授权',
    description:
      '小应多开专业版 ¥19.9 永久激活，分身数量不限，最多绑定 5 台设备支持解绑。含安装包、激活码、图文教程与售后支持。',
    keywords:
      '小应多开价格,AppReopen激活码,微信多开软件购买,Mac多开激活,应用多开专业版',
  },
  '/docs/install': {
    title: '安装指南 — 小应多开 macOS / Windows 下载安装',
    description:
      '小应多开安装教程：macOS 解压 .app 并允许安全打开；Windows 运行安装包，多开失败可尝试管理员权限。含开发者构建说明。',
    keywords:
      '小应多开安装,AppReopen下载,Mac多开安装教程,微信多开怎么装',
    ogType: 'article',
  },
  '/docs/activate': {
    title: '激活教程 — 小应多开专业版激活码使用说明',
    description:
      '如何在客户端输入 XXXX-XXXX-XXXX-XXXX 格式激活码升级专业版。一码一机、最多 5 台设备、支持解绑转移，激活需联网。',
    keywords:
      '小应多开激活码,AppReopen激活,专业版激活教程,多开软件激活',
    ogType: 'article',
  },
  '/privacy': {
    title: '隐私政策 — 小应多开 AppReopen',
    description:
      '小应多开隐私政策：核心功能本地运行，不上传聊天记录。激活时仅发送设备指纹与激活码哈希用于许可证校验。',
    keywords: '小应多开隐私,AppReopen隐私政策',
  },
};

export function normalizePath(pathname: string): string {
  const path = pathname.replace(/\/index\.html$/, '').replace(/\/$/, '') || '/';
  return path;
}

export function getPageSeo(pathname: string): PageSeo {
  return pageSeo[normalizePath(pathname)] ?? pageSeo['/'];
}

export function absoluteUrl(path: string, base = SEO.siteUrl): string {
  return new URL(path, base).href;
}

export interface FaqItem {
  question: string;
  answer: string;
}

export interface BreadcrumbItem {
  name: string;
  href: string;
}

export interface JsonLdOptions {
  pathname: string;
  seo: PageSeo;
  faq?: FaqItem[];
  breadcrumbs?: BreadcrumbItem[];
}

export function buildJsonLd(options: JsonLdOptions): Record<string, unknown>[] {
  const { pathname, seo, faq, breadcrumbs } = options;
  const path = normalizePath(pathname);
  const pageUrl = absoluteUrl(path);
  const schemas: Record<string, unknown>[] = [];

  schemas.push({
    '@context': 'https://schema.org',
    '@type': 'Organization',
    name: SEO.siteName,
    alternateName: SEO.alternateName,
    url: SEO.siteUrl,
    logo: absoluteUrl('/favicon.png'),
    email: site.email,
    description: site.description,
  });

  schemas.push({
    '@context': 'https://schema.org',
    '@type': 'WebSite',
    name: SEO.siteName,
    alternateName: SEO.alternateName,
    url: SEO.siteUrl,
    inLanguage: SEO.language,
    description: site.description,
    publisher: {
      '@type': 'Organization',
      name: SEO.siteName,
    },
  });

  if (path === '/' || path === '/mac' || path === '/windows') {
    const os =
      path === '/mac'
        ? 'macOS'
        : path === '/windows'
          ? 'Windows'
          : 'macOS, Windows';

    schemas.push({
      '@context': 'https://schema.org',
      '@type': 'SoftwareApplication',
      name: SEO.siteName,
      alternateName: SEO.alternateName,
      applicationCategory: 'UtilitiesApplication',
      operatingSystem: os,
      description: seo.description,
      url: pageUrl,
      image: absoluteUrl(SEO.screenshot),
      screenshot: absoluteUrl(SEO.screenshot),
      softwareVersion: site.version,
      author: {
        '@type': 'Organization',
        name: SEO.siteName,
      },
      offers: {
        '@type': 'Offer',
        price: pricing.price.replace('¥', ''),
        priceCurrency: 'CNY',
        availability: 'https://schema.org/InStock',
        url: absoluteUrl('/pricing'),
      },
    });
  }

  if (breadcrumbs && breadcrumbs.length > 0) {
    schemas.push({
      '@context': 'https://schema.org',
      '@type': 'BreadcrumbList',
      itemListElement: breadcrumbs.map((item, index) => ({
        '@type': 'ListItem',
        position: index + 1,
        name: item.name,
        item: absoluteUrl(item.href),
      })),
    });
  }

  const faqSource = faq ?? (path === '/' || path === '/pricing' ? faqItems : undefined);
  if (faqSource && faqSource.length > 0) {
    schemas.push({
      '@context': 'https://schema.org',
      '@type': 'FAQPage',
      mainEntity: faqSource.map((item) => ({
        '@type': 'Question',
        name: item.question,
        acceptedAnswer: {
          '@type': 'Answer',
          text: item.answer,
        },
      })),
    });
  }

  return schemas;
}
