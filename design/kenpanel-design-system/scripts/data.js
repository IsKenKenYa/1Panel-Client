/* KenPanel 跨平台设计系统样例数据（全部使用中性占位域名与私网地址） */
window.KP_DATA = {
  platforms: {
    mdui3: {
      id: 'mdui3',
      short: 'MDUI3',
      name: 'Android / Linux / Web · MDUI3 Expressive',
      navNote: '底栏（服务器 + 2 个底部标签 + 设置）与「更多」抽屉 → NavigationRail → 侧栏',
      surfaceNote: '零投影 Border-Only + M3 Tonal Surface 容器抬升',
      radiusNote: 'sm 10 / md 14 / lg 20 / xl 28 / 按钮胶囊',
      motionNote: '150ms / 240ms · cubic-bezier(0.2, 0, 0, 1)',
      tapTarget: '48×48dp（桌面紧凑 >= 44px）',
      iconLib: 'Material Symbols Outlined（官方 SVG）· Flutter Icons.*_outlined，选中态用实心',
    },
    apple: {
      id: 'apple',
      short: 'Apple Glass',
      name: 'Apple iOS 26/27 & macOS 26 · Liquid Glass',
      navNote: '悬浮胶囊 GlassTabBar.bottom（4 项）→ NavigationSplitView 侧栏',
      surfaceNote: '仅导航与浮层使用折射玻璃；内容卡片强制 solid 实体表面',
      radiusNote: 'sm 10 / md 16 / lg 22 / ConcentricRectangle / 胶囊',
      motionNote: '180ms / 320ms · iOS Spring (0.22, 1, 0.36, 1)',
      tapTarget: '44×44pt 严格执行',
      iconLib: 'SF Symbols · Image(systemName:)（网页预览为示意图形）',
    },
    fluent: {
      id: 'fluent',
      short: 'Fluent 2',
      name: 'Windows · WinUI 3 Fluent 2',
      navNote: 'NavigationView (48px Compact ↔ 264px Expanded) + CommandBar',
      surfaceNote: '主窗口 Mica 长驻底材 + 瞬态弹窗/抽屉 Acrylic 材质',
      radiusNote: '控件 4px / 输入 6px / 卡片与弹窗 8px + 3px 左侧指示条',
      motionNote: '150ms / 220ms · Decelerate (0, 0, 0, 1)',
      tapTarget: '桌面指针 36-44px / 触控 44px',
      iconLib: 'Segoe Fluent Icons · FontIcon Glyph（预览为同家族 Fluent UI System Icons 官方 SVG）',
    },
    harmony: {
      id: 'harmony',
      short: 'HarmonyOS',
      name: 'HarmonyOS NEXT · 沉浸光感 / 光场',
      navNote: '悬浮 TabBar (56px) → 自适应多栏侧栏 (256px) + 4/8/12 栅格',
      surfaceNote: '微透系统导航层 + 高可读实体卡片 + 克制边缘微光高光',
      radiusNote: 'sm 10 / md 16 / lg 22 / xl 24 连续曲率 Squircle / 胶囊',
      motionNote: '180ms / 280ms · Harmony Spring (0.25, 1, 0.5, 1)',
      tapTarget: '48×48vp',
      iconLib: "HarmonyOS Symbol · SymbolGlyph($r('sys.symbol.*'))（网页预览为示意图形）",
    },
  },

  accents: [
    { id: 'neutral', name: '中性默认', swatch: '#4B5563', note: '工具默认低彩度（AppDesignTokens.seedColor）' },
    { id: 'emerald', name: '运维翡翠', swatch: '#0A7F3E', note: '高对比绿色强调（>= 4.9:1）' },
    { id: 'cobalt', name: '系统钴蓝', swatch: '#1D4ED8', note: '系统级蓝色强调（>= 6.7:1）' },
    { id: 'teal', name: '青碧色调', swatch: '#0F766E', note: '低疲劳青碧强调（>= 5.4:1）' },
    { id: 'amber', name: '暖琥珀', swatch: '#B45309', note: '高辨识度暖色强调（>= 5.0:1）' },
  ],

  /* 页面注册表：标题、图标与模块语义色沿用应用 ClientModule 与「更多」抽屉的真实取值 */
  pages: {
    foundations: { label: '基础与令牌', icon: 'palette', sub: '色彩对比度、三层表面、健康阈值与 W3C DTCG Tokens' },
    components: { label: '组件与反馈', icon: 'layers', sub: '按钮、表单校验、分组列表与 L1/L2/L3 反馈规范' },
    engineering: { label: '原生工程映射', icon: 'code', sub: 'SwiftUI · Flutter · WinUI 3 · ArkUI 与四平台图标对照' },
    servers: { label: '服务器', icon: 'servers', accent: '#2563EB', sub: '1Panel 与 DPanel 多机统一管理', fab: '添加服务器' },
    files: { label: '文件', icon: 'files', accent: '#2563EB', sub: '远程目录浏览、权限检查与配置文件预览', fab: '上传文件' },
    containers: { label: '容器管理', short: '容器', icon: 'containers', accent: '#0891B2', sub: '容器、镜像、编排与网络生命周期控制', fab: '创建容器' },
    apps: { label: '应用管理', short: '应用', icon: 'apps', accent: '#4F46E5', sub: '已安装应用升级与应用商店部署' },
    websites: { label: '网站管理', icon: 'websites', accent: '#16A34A', experimental: true, sub: '域名代理配置与 TLS 证书到期巡检', fab: '创建网站' },
    ai: { label: 'AI', icon: 'ai', accent: '#7C3AED', experimental: true, sub: 'GPU 监控、Ollama 本地模型与 MCP 服务' },
    vm: { label: '虚拟机', icon: 'vm', accent: '#0D9488', sub: '实例、镜像、存储与网络管理' },
    verification: { label: '安全', icon: 'verification', accent: '#DC2626', sub: '面板账号密码、MFA、Passkey 与 API 密钥' },
    settings: { label: '设置', icon: 'settings', accent: '#475569', sub: '外观、应用锁、备份与节点引导' },
    dashboard: { label: '仪表盘', icon: 'dashboard', accent: '#16A34A', sub: '主机健康指标、负载趋势与快捷入口' },
    databases: { label: '数据库', icon: 'databases', accent: '#EA580C', sub: 'PostgreSQL / MySQL / Redis 实例与加密备份' },
    monitoring: { label: '监控', icon: 'monitoring', accent: '#0D9488', sub: '实时进程巡检与系统日志检索' },
    firewall: { label: '防火墙', icon: 'firewall', accent: '#DC2626', sub: '入站端口策略与管理面访问控制' },
    terminal: { label: '终端', icon: 'terminal', accent: '#64748B', sub: '多会话安全终端与快捷指令' },
    operations: { label: '运维中心', icon: 'operations', accent: '#0EA5E9', sub: '服务器运维入口、服务管理与常用命令' },
    alert: { label: '告警中心', icon: 'alert', accent: '#D97706', sub: '告警规则、通知渠道与告警记录' },
    openresty: { label: 'OpenResty', icon: 'openresty', accent: '#0D9488', sub: 'OpenResty 配置与模块管理' },
  },

  /* 桌面侧栏：服务器 + 全部可固定模块 + 设置（shellModulesForPanel），系统控制来自「更多」抽屉 */
  navGroups: [
    { label: '设计规范', items: ['foundations', 'components', 'engineering'] },
    { label: '功能模块', items: ['servers', 'files', 'containers', 'apps', 'websites', 'ai', 'vm', 'verification', 'settings'] },
    { label: '系统控制', items: ['dashboard', 'databases', 'monitoring', 'firewall', 'terminal'] },
  ],

  /* 移动底栏：服务器 + 默认底部标签（文件、容器）+ 设置 */
  mobileTabs: ['servers', 'files', 'containers', 'settings'],
  pinnedModules: ['files', 'containers'],
  pinnableModules: ['files', 'containers', 'apps', 'websites', 'ai', 'vm', 'verification'],
  systemQuickLinks: ['dashboard', 'databases', 'monitoring', 'firewall', 'terminal'],

  vms: [
    { name: 'ci-runner-01', os: 'Ubuntu 24.04', vcpu: 4, mem: '8 GB', disk: '80 GB', ip: '10.24.3.21', status: 'running' },
    { name: 'win-build-02', os: 'Windows Server 2025', vcpu: 8, mem: '16 GB', disk: '160 GB', ip: '10.24.3.22', status: 'running' },
    { name: 'sandbox-03', os: 'Debian 12', vcpu: 2, mem: '4 GB', disk: '40 GB', ip: '10.24.3.23', status: 'stopped' },
  ],

  servers: [
    {
      id: 'srv-prod-01',
      name: 'prod-hk-edge-01',
      panelType: '1Panel V2',
      host: '10.24.0.12',
      port: 18443,
      os: 'Debian 12.8 · x86_64',
      status: 'online',
      cpu: 38,
      mem: 64,
      disk: 52,
      uptime: '42 天 11 小时',
      group: '生产集群',
      version: 'v2.0.14',
    },
    {
      id: 'srv-ai-gpu',
      name: 'lab-gpu-node-02',
      panelType: '1Panel V2',
      host: '10.24.1.28',
      port: 18443,
      os: 'Ubuntu 24.04 LTS · CUDA 12.6',
      status: 'online',
      cpu: 72,
      mem: 88,
      disk: 76,
      uptime: '18 天 04 小时',
      group: '推理节点',
      version: 'v2.0.14',
    },
    {
      id: 'srv-dpanel-03',
      name: 'home-nas-docker',
      panelType: 'DPanel',
      host: '10.24.2.5',
      port: 8807,
      os: 'Alpine Linux 3.21 · arm64',
      status: 'online',
      cpu: 21,
      mem: 44,
      disk: 61,
      uptime: '87 天 19 小时',
      group: '家庭实验室',
      version: 'v1.6.2',
    },
    {
      id: 'srv-backup-04',
      name: 'dr-backup-eu-04',
      panelType: '1Panel V2',
      host: '10.24.9.40',
      port: 18443,
      os: 'Rocky Linux 9.5 · x86_64',
      status: 'offline',
      cpu: null,
      mem: null,
      disk: 48,
      uptime: '离线 · 12 分钟前断开',
      group: '灾备节点',
      version: 'v2.0.12',
    },
  ],

  containers: [
    { id: 'c1', name: 'openresty-gateway', image: '1panel/openresty:1.25.3.2', status: 'running', ports: '80:80, 443:443', cpu: 4.2, mem: '148 MB', uptime: '19 天' },
    { id: 'c2', name: 'postgres-primary', image: 'postgres:16.6-alpine', status: 'running', ports: '127.0.0.1:5432', cpu: 12.6, mem: '1.42 GB', uptime: '42 天' },
    { id: 'c3', name: 'redis-session', image: 'redis:7.4-alpine', status: 'running', ports: '127.0.0.1:6379', cpu: 1.8, mem: '96 MB', uptime: '42 天' },
    { id: 'c4', name: 'ollama-runtime', image: 'ollama/ollama:0.5.7', status: 'running', ports: '127.0.0.1:11434', cpu: 41.5, mem: '8.60 GB', uptime: '6 天' },
    { id: 'c5', name: 'worker-pdf-export', image: 'ghcr.io/example/pdf-worker:2.4', status: 'error', ports: '9010:9010', cpu: 0.0, mem: '0 MB', uptime: '退出码 137 (OOM)' },
    { id: 'c6', name: 'stage-preview-web', image: 'nginx:1.27-alpine', status: 'exited', ports: '8088:80', cpu: 0.0, mem: '0 MB', uptime: '已停止 · 3 小时前' },
  ],

  files: [
    { name: 'openresty', type: 'directory', size: '--', perm: 'drwxr-xr-x', owner: 'root:root', updated: '2026-12-13 02:18' },
    { name: 'docker-compose', type: 'directory', size: '--', perm: 'drwxr-xr-x', owner: 'root:root', updated: '2026-12-12 21:40' },
    { name: 'backups', type: 'directory', size: '--', perm: 'drwx------', owner: 'root:root', updated: '2026-12-13 03:00' },
    { name: 'nginx.conf', type: 'file', size: '4.8 KB', perm: '-rw-r--r--', owner: 'root:root', updated: '2026-12-12 19:05', preview: 'worker_processes auto;\nevents {\n  worker_connections 4096;\n}\nhttp {\n  include mime.types;\n  gzip on;\n  ssl_protocols TLSv1.3;\n  include /opt/1panel/apps/openresty/conf.d/*.conf;\n}' },
    { name: 'compose.prod.yml', type: 'file', size: '2.1 KB', perm: '-rw-r-----', owner: 'ops:docker', updated: '2026-12-11 14:22', preview: 'services:\n  api:\n    image: registry.example.test/core-api:2.14.0\n    restart: unless-stopped\n    mem_limit: 1024m\n    healthcheck:\n      test: ["CMD", "curl", "-f", "http://127.0.0.1:8080/healthz"]' },
    { name: 'panel-audit.log', type: 'file', size: '18.4 MB', perm: '-rw-r-----', owner: 'root:adm', updated: '2026-12-13 04:20', preview: '2026-12-13T04:18:02Z INFO  auth.mfa   verified session user=ops_admin\n2026-12-13T04:19:15Z INFO  container  restarted openresty-gateway\n2026-12-13T04:20:01Z WARN  disk.watch /var/lib/docker reached 76%' },
  ],

  websites: [
    { domain: 'portal.example.test', type: '反向代理', runtime: 'OpenResty 1.25', sslDays: 68, sslStatus: 'active', status: 'running', reqPerMin: '1,420' },
    { domain: 'docs.example.test', type: '静态站点', runtime: 'Static / HTTP3', sslDays: 84, sslStatus: 'active', status: 'running', reqPerMin: '380' },
    { domain: 'api.example.test', type: '反向代理', runtime: 'Go Upstream :8080', sslDays: 9, sslStatus: 'expiring', status: 'running', reqPerMin: '4,890' },
    { domain: 'staging.example.test', type: 'PHP 8.3', runtime: 'PHP-FPM 8.3', sslDays: 0, sslStatus: 'inactive', status: 'stopped', reqPerMin: '0' },
  ],

  apps: [
    { name: 'OpenResty', category: 'Web 服务器', version: '1.25.3.2', latest: '1.25.3.2', installed: true, status: 'running', desc: '高性能反向代理、WAF 与 TLS 终止网关' },
    { name: 'PostgreSQL', category: '数据库', version: '16.5', latest: '16.6', installed: true, status: 'update', desc: '关系型数据库主实例，含自动 WAL 归档' },
    { name: 'Redis', category: '缓存', version: '7.4.1', latest: '7.4.1', installed: true, status: 'running', desc: '会话存储与速率限制内存数据库' },
    { name: 'Ollama', category: 'AI 推理', version: '0.5.4', latest: '0.5.7', installed: true, status: 'update', desc: '本地大语言模型推理运行时与模型仓库' },
    { name: 'Grafana', category: '监控观测', version: '11.4.0', latest: '11.4.0', installed: false, status: 'store', desc: '指标可视化面板与多数据源告警工作台' },
    { name: 'MinIO', category: '对象存储', version: '2026.11', latest: '2026.11', installed: false, status: 'store', desc: 'S3 兼容私有对象存储服务' },
  ],

  databases: {
    mysql: [
      { name: 'billing_core', charset: 'utf8mb4', size: '2.8 GB', conns: 28, status: 'online', backup: '今日 03:00' },
      { name: 'cms_content', charset: 'utf8mb4', size: '640 MB', conns: 9, status: 'online', backup: '今日 03:00' },
    ],
    postgresql: [
      { name: 'ops_telemetry', charset: 'UTF8', size: '14.2 GB', conns: 54, status: 'online', backup: '今日 02:30' },
      { name: 'identity_vault', charset: 'UTF8', size: '410 MB', conns: 12, status: 'online', backup: '今日 02:30' },
    ],
    redis: [
      { name: 'db0 · session-cache', charset: 'binary', size: '96 MB', conns: 41, status: 'online', backup: 'RDB 每小时' },
      { name: 'db1 · job-queue', charset: 'binary', size: '32 MB', conns: 15, status: 'online', backup: 'AOF 实时' },
    ],
  },

  aiModels: [
    { name: 'qwen2.5-coder:14b', quant: 'Q4_K_M', size: '9.0 GB', vram: '10.4 GB', state: 'loaded' },
    { name: 'llama3.3:8b-instruct', quant: 'Q8_0', size: '8.5 GB', vram: '0 GB', state: 'installed' },
    { name: 'bge-m3:latest', quant: 'FP16', size: '1.2 GB', vram: '1.4 GB', state: 'loaded' },
  ],

  mcpServers: [
    { name: 'postgres-readonly-mcp', transport: 'SSE', endpoint: 'http://127.0.0.1:9101/sse', enabled: true },
    { name: 'docker-inspect-mcp', transport: 'Streamable HTTP', endpoint: 'http://127.0.0.1:9102/mcp', enabled: true },
    { name: 'log-triage-mcp', transport: 'SSE', endpoint: 'http://127.0.0.1:9103/sse', enabled: false },
  ],

  firewallRules: [
    { id: 'fw1', port: '443', proto: 'TCP', source: '0.0.0.0/0', action: 'allow', note: 'HTTPS 入口网关' },
    { id: 'fw2', port: '22', proto: 'TCP', source: '10.24.0.0/16', action: 'allow', note: '内网堡垒机 SSH 管理' },
    { id: 'fw3', port: '18443', proto: 'TCP', source: '10.24.0.0/16', action: 'allow', note: '1Panel 管理端口（仅内网）' },
    { id: 'fw4', port: '5432', proto: 'TCP', source: '0.0.0.0/0', action: 'deny', note: '拒绝公网直连 PostgreSQL' },
  ],

  processes: [
    { pid: 1842, name: 'ollama serve', user: 'ollama', cpu: 41.5, mem: 8806, status: 'running' },
    { pid: 942, name: 'postgres: writer', user: 'postgres', cpu: 12.6, mem: 1454, status: 'running' },
    { pid: 618, name: 'openresty: worker', user: 'www-data', cpu: 4.2, mem: 152, status: 'running' },
    { pid: 412, name: '1panel-core', user: 'root', cpu: 2.1, mem: 118, status: 'running' },
    { pid: 1104, name: 'containerd-shim', user: 'root', cpu: 0.8, mem: 64, status: 'sleeping' },
  ],

  logs: [
    { time: '04:21:14', level: 'INFO', source: 'openresty', msg: 'TLS certificate check passed for portal.example.test (68 days remaining)' },
    { time: '04:20:48', level: 'WARN', source: 'disk.monitor', msg: 'Volume /var/lib/docker usage crossed 76% warning watermark on lab-gpu-node-02' },
    { time: '04:19:03', level: 'ERROR', source: 'containerd', msg: 'Container worker-pdf-export terminated with exit code 137 (OOMKilled)' },
    { time: '04:16:30', level: 'INFO', source: 'backup.cron', msg: 'Encrypted snapshot postgres-primary-20261213.tar.zst uploaded to S3 bucket' },
    { time: '04:12:09', level: 'INFO', source: 'auth.mfa', msg: 'API HMAC-SHA256 session renewed for client KenPanel-macOS' },
  ],

  backups: [
    { name: 'postgres-primary-20261213.tar.zst', target: 'S3 异地桶', type: '数据库', size: '3.42 GB', time: '今日 03:00', status: 'success' },
    { name: 'website-portal-20261213.tar.zst', target: '本地加密卷', type: '网站配置', size: '418 MB', time: '今日 02:45', status: 'success' },
    { name: 'system-snapshot-20261212.tar.zst', target: 'S3 异地桶', type: '整机快照', size: '1.16 GB', time: '昨日 03:15', status: 'failed' },
  ],
};

/* 按 metric_colors.dart 阈值计算健康语义色级 */
window.kpMetricTier = function (percent) {
  if (percent == null) return { level: 'neutral', bar: 'var(--kp-text-muted)', badge: 'kp-badge-neutral', label: '离线' };
  if (percent >= 85) return { level: 'danger', bar: 'var(--kp-danger)', badge: 'kp-badge-danger', label: '高负载' };
  if (percent >= 60) return { level: 'warning', bar: 'var(--kp-warning)', badge: 'kp-badge-warning', label: '警示' };
  return { level: 'success', bar: 'var(--kp-success)', badge: 'kp-badge-success', label: '健康' };
};
