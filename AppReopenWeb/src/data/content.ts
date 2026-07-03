export const site = {
  name: '小应多开',
  tagline: '跨平台应用多开工具',
  description:
    '微信、钉钉多账号同时在线 — 不装虚拟机，不碰原版应用。支持 macOS 与 Windows。',
  email: '379454125@qq.com',
  version: '1.0',
};

export const nav = [
  { href: '/mac', label: 'macOS' },
  { href: '/pricing', label: '定价' },
  { href: '/docs/install', label: '文档' },
];

export const heroTags = [
  '激活后不限分身',
  '聊天记录不串',
  '3 步搞定',
  '永久使用',
];

export const painPoints = [
  'Mac 微信只能登录一个号，工作号和生活号来回切换',
  '钉钉、企业微信多账号管理，退出重登太麻烦',
  '虚拟机太重，双系统太折腾，就想轻量多开',
  '网上工具不放心，担心账号数据被上传',
];

export const features = [
  {
    icon: '🔒',
    title: '数据完全独立',
    description:
      '每个分身独立数据目录，聊天记录、文件互不影响，绝不串号',
  },
  {
    icon: '💻',
    title: '纯本地运行',
    description: '所有操作在你电脑上完成，数据不上传，隐私有保障',
  },
  {
    icon: '⚡',
    title: '一键创建分身',
    description: '微信、钉钉自动检测路径，点一下就能多开，新手也会用',
  },
  {
    icon: '🔄',
    title: '升级自动修复',
    description: '源应用更新后分身打不开？点「修复」重建，聊天记录完整保留',
  },
  {
    icon: '🖥',
    title: '全平台支持',
    description: 'macOS Intel/M 芯片通用；Windows 10/11 微信多开（实验性）',
  },
  {
    icon: '📦',
    title: '不碰原版应用',
    description: '副本独立存放，不出现在启动台，原版微信钉钉完全不受影响',
  },
];

export const macFeatures = [
  {
    icon: '🔒',
    title: 'Container 隔离',
    description:
      '每个分身独立 Container 目录（~/Library/Containers/），数据完全隔离',
  },
  {
    icon: '🧬',
    title: 'Bundle ID 克隆',
    description: '复制 .app 并修改 CFBundleIdentifier，macOS 视为独立应用',
  },
  {
    icon: '✍️',
    title: '本地重签名',
    description: 'ad-hoc codesign，无需开发者账号，用户目录下完成全部操作',
  },
  {
    icon: '🔄',
    title: '源应用升级修复',
    description: '微信更新后点「更新」重建副本，Container 数据完整保留',
  },
  {
    icon: '🖥',
    title: '全芯片兼容',
    description: 'Intel + Apple M1/M2/M3/M4 通用，macOS 14.0 及以上',
  },
  {
    icon: '📦',
    title: '不碰原版',
    description:
      '副本存在 ~/Library/Application Support/AppReopen/Clones/，原版不受影响',
  },
];

export const winFeatures = [
  {
    icon: '🔓',
    title: 'Mutex 多开',
    description: '关闭微信单实例 Mutex 后启动新进程，实现多账号同时在线',
  },
  {
    icon: '🔍',
    title: '自动检测路径',
    description: '从注册表、常见目录或运行中进程自动定位微信安装位置',
  },
  {
    icon: '⚡',
    title: '轻量 POC',
    description: 'Tauri + Rust 原生实现，体积小、启动快',
  },
  {
    icon: '🔑',
    title: '许可证复用',
    description: '与 macOS 版共用 AppReopenServer 激活体系',
  },
  {
    icon: '🖥',
    title: 'Windows 10/11',
    description: '需 WebView2 运行时（Win11 自带）',
  },
  {
    icon: '⚠️',
    title: '实验性版本',
    description: '当前为 POC，部分场景可能需要管理员权限',
  },
];

export const steps = [
  {
    title: '安装并激活',
    description: '安装 App 后输入激活码，升级专业版（未激活无法创建分身）',
  },
  {
    title: '创建分身',
    description: '点击「新建副本」或「添加应用」，自动创建独立实例',
  },
  {
    title: '启动使用',
    description: '点击「启动」打开分身，登录另一个账号，原版与分身同时在线',
  },
];

export const supportedApps = [
  { emoji: '💬', name: '微信' },
  { emoji: '📌', name: '钉钉' },
  { emoji: '📱', name: 'WhatsApp' },
];

export const pricing = {
  plan: '专业版 · 永久激活',
  price: '¥19.9',
  unit: '一机一码',
  perks: [
    '激活后分身数量不限',
    '未激活仅可浏览，无法新建分身',
    '含安装包 + 激活码 + 图文教程 + 售后',
    '最多绑定 5 台设备，支持解绑转移',
  ],
};

export const trustItems = [
  { icon: '🛡', title: '不修改原版', description: '只克隆副本\n原版安全无忧' },
  { icon: '🔑', title: '一码一机', description: '支持解绑转移\n换电脑也能用' },
  { icon: '💬', title: '售后保障', description: '激活失败包退\n新手包教会' },
];

export const faqItems = [
  {
    question: '不激活能用吗？',
    answer:
      '可以安装并浏览界面，但无法创建分身。输入激活码升级专业版后，即可不限数量创建微信、钉钉等分身。',
  },
  {
    question: '聊天记录会丢失吗？',
    answer:
      '不会。每个分身数据独立存储，源应用升级后点「修复」也会保留全部聊天记录。',
  },
  {
    question: '会被封号吗？',
    answer:
      '本工具仅创建独立应用副本，不修改应用内部逻辑，与正常多设备登录性质相同。请遵守平台用户协议。',
  },
  {
    question: '打不开提示无法验证开发者？',
    answer:
      '前往「系统设置 → 隐私与安全性」点击「仍要打开」即可，非 App Store 应用的正常现象。',
  },
  {
    question: '我的 Mac 能用吗？',
    answer:
      '支持 macOS 14.0 及以上，Intel 和 Apple 芯片（M1/M2/M3/M4）均可，请先确认系统版本再下单。',
  },
  {
    question: 'Windows 版稳定吗？',
    answer:
      'Windows 版当前为实验性 POC，主要支持微信多开。枚举进程句柄可能需要管理员权限，请关注版本更新。',
  },
];

export const macRequirements = [
  'macOS 14.0 或更高版本',
  'Intel 或 Apple 芯片（M1/M2/M3/M4）',
  '约 50 MB 磁盘空间',
];

export const winRequirements = [
  'Windows 10 / 11（64 位）',
  'WebView2 运行时',
  'Rust 构建环境（仅开发者）',
];

export const downloadLinks = {
  mac: 'https://share.fnnas.net/s/59e2cb871bf14e26b3',
  windows: '#',
};
