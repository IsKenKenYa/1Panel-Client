/* KenPanel 跨平台设计系统主控制器 */
(() => {
  const icon = (n, s = 18, opts) => window.KP_ICONS.render(n, s, opts);
  const params = new URLSearchParams(window.location.search);

  const validPlatforms = ['mdui3', 'apple', 'fluent', 'harmony'];
  const validViewports = ['desktop', 'tablet', 'mobile'];
  const validThemes = ['light', 'dark'];
  const validAccents = window.KP_DATA.accents.map((a) => a.id);

  const state = {
    platform: validPlatforms.includes(params.get('platform')) ? params.get('platform') : 'mdui3',
    viewport: validViewports.includes(params.get('viewport')) ? params.get('viewport') : 'desktop',
    theme: validThemes.includes(params.get('theme')) ? params.get('theme') : 'light',
    accent: validAccents.includes(params.get('accent')) ? params.get('accent') : 'neutral',
    reducedMotion: params.get('reducedMotion') === 'true',
    page: params.get('page') || 'foundations',
    currentServerId: 'srv-prod-01',
    tokenFormat: 'css',
    engTab: 'swiftui',
    mfaEnabled: true,
    autoRefresh: true,
    firewallEnabled: true,
    demoL2Error: false,
    demoL3Error: true,
    demoFormError: '',
    demoFormUrl: 'https://panel.example.test:18443',
    serverFilter: 'all',
    serverQuery: '',
    iconQuery: '',
    containerTab: 'containers',
    containerFilter: 'all',
    selectedContainers: [],
    fileView: 'list',
    appTab: 'all',
    dbEngine: 'postgresql',
    monTab: 'processes',
    logLevel: 'ALL',
    settingsTab: 'preferences',
    termFontSize: 13,
    termLines: null,
  };

  const pageMeta = {
    foundations: { title: '基础与设计令牌', sub: '色彩对比度、三层表面、健康阈值与 W3C DTCG Tokens' },
    components: { title: '核心组件与三层反馈', sub: '按钮、表单校验、分组列表与 L1/L2/L3 反馈规范' },
    engineering: { title: '原生工程规范映射', sub: 'SwiftUI · Flutter · WinUI 3 · HarmonyOS ArkUI' },
    servers: { title: '服务器集群', sub: '1Panel V2 与 DPanel 多机统一管理' },
    dashboard: { title: '概览仪表板', sub: '主机健康指标、负载趋势与快捷运维入口' },
    containers: { title: '容器管理', sub: '容器、镜像、编排与网络生命周期控制' },
    files: { title: '文件管理', sub: '远程目录浏览、权限检查与配置文件预览' },
    websites: { title: '网站与证书', sub: '域名代理配置与 TLS 证书到期巡检' },
    apps: { title: '应用商店', sub: '已安装服务升级与目录一键部署' },
    databases: { title: '数据库管理', sub: 'PostgreSQL / MySQL / Redis 实例与加密备份' },
    ai: { title: 'AI / Ollama / MCP', sub: 'GPU 监控、本地模型与 MCP 服务接入' },
    terminal: { title: '终端模拟器', sub: '多会话安全终端与快捷运维指令' },
    firewall: { title: '防火墙安全', sub: '入站端口策略与内网管理面访问控制' },
    monitoring: { title: '进程与日志中心', sub: '实时进程巡检与系统审计日志检索' },
    settings: { title: '设置、备份与节点引导', sub: '外观动态色、安全锁定、备份恢复与首次连接' },
  };

  function applyRootAttributes() {
    const html = document.documentElement;
    html.setAttribute('data-platform', state.platform);
    html.setAttribute('data-theme', state.theme);
    html.setAttribute('data-accent', state.accent);
    html.setAttribute('data-reduced-motion', String(state.reducedMotion));

    const root = document.getElementById('workbench-root');
    root.setAttribute('data-viewport', state.viewport);

    document.getElementById('workbench-subtitle').textContent =
      window.KP_DATA.platforms[state.platform].name;
  }

  function renderWorkbenchBar() {
    const platEl = document.getElementById('platform-switcher');
    platEl.innerHTML = Object.values(window.KP_DATA.platforms)
      .map(
        (p) =>
          `<button type="button" class="wb-seg-btn" aria-pressed="${state.platform === p.id}" data-action="set-platform" data-value="${p.id}">${p.short}</button>`
      )
      .join('');

    const vpEl = document.getElementById('viewport-switcher');
    vpEl.innerHTML = [
      { id: 'desktop', label: '桌面', ic: 'monitor' },
      { id: 'tablet', label: '平板', ic: 'tablet' },
      { id: 'mobile', label: '手机', ic: 'smartphone' },
    ]
      .map(
        (v) =>
          `<button type="button" class="wb-seg-btn" aria-pressed="${state.viewport === v.id}" data-action="set-viewport" data-value="${v.id}" aria-label="切换至${v.label}视口">${icon(v.ic, 15)}<span>${v.label}</span></button>`
      )
      .join('');

    const accEl = document.getElementById('accent-switcher');
    accEl.innerHTML = window.KP_DATA.accents
      .map(
        (a) =>
          `<button type="button" class="wb-swatch" style="background:${a.swatch};" aria-label="强调色：${a.name}" title="${a.name}" aria-pressed="${state.accent === a.id}" data-action="set-accent" data-value="${a.id}"></button>`
      )
      .join('');

    const themeBtn = document.getElementById('btn-theme-toggle');
    themeBtn.innerHTML =
      state.theme === 'dark'
        ? `${icon('sun', 16)}<span>浅色</span>`
        : `${icon('moon', 16)}<span>深色</span>`;

    const motionBtn = document.getElementById('btn-motion-toggle');
    motionBtn.setAttribute('aria-pressed', String(state.reducedMotion));
    motionBtn.innerHTML = `${icon('accessibility', 16)}<span>${state.reducedMotion ? '已减弱动效' : '标准动效'}</span>`;
  }

  function renderSidebar() {
    const server =
      window.KP_DATA.servers.find((s) => s.id === state.currentServerId) || window.KP_DATA.servers[0];
    const sidebar = document.getElementById('app-sidebar');

    sidebar.innerHTML = `
      <button type="button" class="sidebar-server-picker" data-action="navigate" data-page="servers" aria-label="切换当前服务器：${server.name}">
        <span class="kp-dot ${server.status === 'online' ? 'kp-dot-success' : 'kp-dot-danger'}"></span>
        <span class="server-picker-info">
          <span class="server-picker-name" style="display:block;">${server.name}</span>
          <span class="server-picker-sub kp-mono" style="display:block;">${server.host} · ${server.panelType}</span>
        </span>
        <span class="sidebar-chevron" style="color:var(--kp-text-muted);">${icon('chevronDown', 16)}</span>
      </button>

      ${window.KP_DATA.navGroups
        .map(
          (g) => `
            <div class="nav-group">
              <div class="nav-group-label">${g.label}</div>
              ${g.items
                .map(
                  (it) => `
                    <button type="button" class="nav-item" ${state.page === it.id ? 'aria-current="page"' : ''} data-action="navigate" data-page="${it.id}">
                      ${icon(it.icon, 18, { filled: state.page === it.id })}
                      <span>${it.label}</span>
                      ${it.badge ? `<span class="nav-item-badge kp-num">${it.badge}</span>` : ''}
                    </button>`
                )
                .join('')}
            </div>`
        )
        .join('')}
    `;
  }

  function renderTopbar() {
    const meta = pageMeta[state.page] || pageMeta.foundations;
    const plat = window.KP_DATA.platforms[state.platform];
    const topbar = document.getElementById('app-topbar');

    topbar.innerHTML = `
      <div class="topbar-left">
        ${
          state.viewport === 'mobile'
            ? `<button type="button" class="kp-icon-action" data-action="open-mobile-menu" aria-label="打开完整模块菜单">${icon('menu', 19)}</button>`
            : ''
        }
        <div style="min-width:0;">
          <h1 class="topbar-title">${meta.title}</h1>
          <div class="topbar-subtitle">${meta.sub}</div>
        </div>
      </div>
      <div class="topbar-actions">
        <span class="kp-badge kp-badge-neutral">${plat.short} · ${window.KP_ICONS.SYSTEMS[state.platform].name.split(' ')[0]}</span>
        <button type="button" class="kp-icon-action" data-action="toast" data-msg="已同步当前页面数据（耗时 42ms）" aria-label="刷新当前页面">
          ${icon('refresh', 17)}
        </button>
      </div>
    `;
  }

  function renderBottomNav() {
    const nav = document.getElementById('app-bottom-nav');
    nav.innerHTML = window.KP_DATA.mobileTabs
      .map((t) => {
        const isCurrent = t.id !== 'more' && state.page === t.id;
        return `
          <button type="button" class="bottom-nav-btn" ${isCurrent ? 'aria-current="page"' : ''} data-action="${t.id === 'more' ? 'open-mobile-menu' : 'navigate'}" data-page="${t.id}">
            <span class="bottom-nav-pill">${icon(t.icon, 18, { filled: isCurrent })}</span>
            <span>${t.label}</span>
          </button>`;
      })
      .join('');
  }

  function renderMainContent() {
    const main = document.getElementById('main-content');
    const renderers = {
      foundations: () => window.KP_SPEC_VIEWS.renderFoundations(state),
      components: () => window.KP_SPEC_VIEWS.renderComponents(state),
      engineering: () => window.KP_SPEC_VIEWS.renderEngineering(state),
      servers: () => window.KP_PAGES_CORE.renderServers(state),
      dashboard: () => window.KP_PAGES_CORE.renderDashboard(state),
      containers: () => window.KP_PAGES_CORE.renderContainers(state),
      files: () => window.KP_PAGES_CORE.renderFiles(state),
      websites: () => window.KP_PAGES_CORE.renderWebsites(state),
      apps: () => window.KP_PAGES_CORE.renderApps(state),
      databases: () => window.KP_PAGES_OPS.renderDatabases(state),
      ai: () => window.KP_PAGES_OPS.renderAI(state),
      terminal: () => window.KP_PAGES_OPS.renderTerminal(state),
      firewall: () => window.KP_PAGES_OPS.renderFirewall(state),
      monitoring: () => window.KP_PAGES_OPS.renderMonitoring(state),
      settings: () => window.KP_PAGES_OPS.renderSettings(state),
    };
    main.innerHTML = (renderers[state.page] || renderers.foundations)();
  }

  function showToast(message) {
    const host = document.getElementById('kp-toast-host');
    const toast = document.createElement('div');
    toast.className = 'kp-toast';
    toast.innerHTML = `${icon('info', 16)}<span style="flex:1;">${message}</span>`;
    host.appendChild(toast);
    setTimeout(() => {
      toast.remove();
    }, 3200);
  }

  function openDialog(title, body) {
    document.getElementById('kp-dialog-title').textContent = title;
    document.getElementById('kp-dialog-body').textContent = body;
    document.getElementById('kp-dialog-close-btn').innerHTML = icon('close', 18);
    document.getElementById('kp-dialog-overlay').hidden = false;
  }

  function closeDialog() {
    document.getElementById('kp-dialog-overlay').hidden = true;
  }

  function openDrawer(title, htmlContent) {
    document.getElementById('kp-drawer-title').textContent = title;
    document.getElementById('kp-drawer-close-btn').innerHTML = icon('close', 18);
    document.getElementById('kp-drawer-body').innerHTML = htmlContent;
    document.getElementById('kp-drawer-overlay').hidden = false;
  }

  function closeDrawer() {
    document.getElementById('kp-drawer-overlay').hidden = true;
  }

  function openMobileMenuDrawer() {
    const html = window.KP_DATA.navGroups
      .map(
        (g) => `
          <div class="nav-group" style="margin-bottom:14px;">
            <div class="nav-group-label">${g.label}</div>
            ${g.items
              .map(
                (it) => `
                  <button type="button" class="nav-item" ${state.page === it.id ? 'aria-current="page"' : ''} data-action="navigate-close-drawer" data-page="${it.id}">
                    ${icon(it.icon, 18)}
                    <span>${it.label}</span>
                    ${it.badge ? `<span class="nav-item-badge kp-num">${it.badge}</span>` : ''}
                  </button>`
              )
              .join('')}
          </div>`
      )
      .join('');
    openDrawer('全部页面与规范模块', html);
  }

  function executeTerminalCommand(cmd) {
    const clean = (cmd || '').trim();
    if (!clean) return;
    if (!state.termLines) {
      state.termLines = [
        '<span class="term-muted"># Connected to prod-hk-edge-01 (10.24.0.12) via WebSocket HMAC-SHA256</span>',
      ];
    }
    const outputs = {
      'df -h': 'Filesystem      Size  Used Avail Use% Mounted on\n/dev/nvme0n1p2  512G  264G  248G  52% /',
      'free -m': '               total        used        free      available\nMem:           32768       20971        4120          11797',
      'uname -a': 'Linux prod-hk-edge-01 6.1.0-28-amd64 #1 SMP PREEMPT_DYNAMIC Debian x86_64 GNU/Linux',
      'ss -tlnp': 'LISTEN 0 4096 0.0.0.0:443  users:(("openresty",pid=618))\nLISTEN 0 4096 127.0.0.1:5432 users:(("postgres",pid=942))',
    };
    const out = outputs[clean] || `模拟输出：已接收命令 "${clean.replace(/</g, '&lt;')}"（演示环境未连接真实主机）`;
    state.termLines.push(
      `<span class="term-prompt">ops@prod-hk-edge-01</span>:<span class="term-path">/opt/1panel</span>$ ${clean.replace(/</g, '&lt;')}`
    );
    out.split('\n').forEach((line) => state.termLines.push(line));
    renderMainContent();
  }

  function renderAll() {
    applyRootAttributes();
    renderWorkbenchBar();
    renderSidebar();
    renderTopbar();
    renderBottomNav();
    renderMainContent();
  }

  document.addEventListener('click', (e) => {
    const target = e.target.closest('[data-action]');
    if (!target) {
      if (e.target.id === 'kp-dialog-overlay') closeDialog();
      if (e.target.id === 'kp-drawer-overlay') closeDrawer();
      return;
    }

    const action = target.dataset.action;
    switch (action) {
      case 'set-platform':
        state.platform = target.dataset.value;
        renderAll();
        break;
      case 'set-viewport':
        state.viewport = target.dataset.value;
        renderAll();
        break;
      case 'set-accent':
        state.accent = target.dataset.value;
        renderAll();
        break;
      case 'toggle-theme':
        state.theme = state.theme === 'dark' ? 'light' : 'dark';
        renderAll();
        break;
      case 'toggle-reduced-motion':
        state.reducedMotion = !state.reducedMotion;
        renderAll();
        break;
      case 'navigate':
        state.page = target.dataset.page;
        if (target.dataset.sub) state.settingsTab = target.dataset.sub;
        renderAll();
        document.getElementById('main-content').scrollTop = 0;
        break;
      case 'navigate-close-drawer':
        state.page = target.dataset.page;
        closeDrawer();
        renderAll();
        document.getElementById('main-content').scrollTop = 0;
        break;
      case 'open-mobile-menu':
        openMobileMenuDrawer();
        break;
      case 'token-format':
        state.tokenFormat = target.dataset.value;
        renderMainContent();
        break;
      case 'eng-tab':
        state.engTab = target.dataset.value;
        renderMainContent();
        break;
      case 'set-field':
        state[target.dataset.key] = target.dataset.value;
        renderMainContent();
        break;
      case 'toggle-state':
        state[target.dataset.key] = !state[target.dataset.key];
        renderMainContent();
        break;
      case 'select-server':
        state.currentServerId = target.dataset.id;
        state.page = 'dashboard';
        renderAll();
        showToast('已切换当前活动服务器节点');
        break;
      case 'toggle-container-select': {
        const id = target.dataset.id;
        const idx = state.selectedContainers.indexOf(id);
        if (idx >= 0) state.selectedContainers.splice(idx, 1);
        else state.selectedContainers.push(id);
        renderMainContent();
        break;
      }
      case 'clear-container-selection':
        state.selectedContainers = [];
        renderMainContent();
        break;
      case 'demo-trigger-form-err':
        state.demoFormUrl = 'panel.example.test';
        state.demoFormError = '地址缺少协议头，请输入以 https:// 或 http:// 开头的完整面板地址。';
        renderMainContent();
        break;
      case 'toast':
        showToast(target.dataset.msg || '操作已完成');
        break;
      case 'copy-text': {
        const text = decodeURIComponent(target.dataset.text || '');
        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(text).catch(() => {});
        }
        showToast('已复制到剪贴板');
        break;
      }
      case 'open-confirm':
        openDialog(target.dataset.title || '确认操作', target.dataset.body || '');
        break;
      case 'close-dialog':
        closeDialog();
        break;
      case 'confirm-dialog':
        closeDialog();
        showToast('已执行确认操作');
        break;
      case 'open-drawer': {
        const raw = decodeURIComponent(target.dataset.body || '');
        openDrawer(
          target.dataset.title || '详情预览',
          `<pre class="kp-code-block">${raw.replace(/</g, '&lt;')}</pre>`
        );
        break;
      }
      case 'close-drawer':
        closeDrawer();
        break;
      case 'term-font':
        state.termFontSize = Math.min(18, Math.max(11, state.termFontSize + Number(target.dataset.delta || 0)));
        renderMainContent();
        break;
      case 'term-clear':
        state.termLines = ['<span class="term-muted"># Terminal screen cleared</span>'];
        renderMainContent();
        break;
      case 'term-quick':
        executeTerminalCommand(target.dataset.cmd);
        break;
      default:
        break;
    }
  });

  document.getElementById('btn-theme-toggle').addEventListener('click', () => {
    state.theme = state.theme === 'dark' ? 'light' : 'dark';
    renderAll();
  });

  document.getElementById('btn-motion-toggle').addEventListener('click', () => {
    state.reducedMotion = !state.reducedMotion;
    renderAll();
  });

  document.addEventListener('input', (e) => {
    if (e.target.dataset.input === 'serverQuery' || e.target.dataset.input === 'iconQuery') {
      const key = e.target.dataset.input;
      state[key] = e.target.value;
      renderMainContent();
      const input = document.querySelector(`[data-input="${key}"]`);
      if (input) {
        input.focus();
        input.setSelectionRange(input.value.length, input.value.length);
      }
    }
  });

  document.addEventListener('submit', (e) => {
    const formType = e.target.dataset.form;
    if (!formType) return;
    e.preventDefault();

    if (formType === 'demo-validate') {
      const val = (new FormData(e.target).get('url') || '').toString().trim();
      state.demoFormUrl = val;
      if (!/^https?:\/\/.+/.test(val)) {
        state.demoFormError = '地址格式无效：必须包含 https:// 或 http:// 协议头。';
      } else {
        state.demoFormError = '';
        showToast('面板地址校验通过');
      }
      renderMainContent();
    } else if (formType === 'term-exec') {
      const cmd = (new FormData(e.target).get('cmd') || '').toString();
      executeTerminalCommand(cmd);
    } else if (formType === 'add-server') {
      showToast('已通过 HMAC-SHA256 连通性测试并保存节点配置（示例演示）');
      state.page = 'servers';
      renderAll();
    }
  });

  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
      closeDialog();
      closeDrawer();
    }
  });

  renderAll();
})();
