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

  const pages = window.KP_DATA.pages;
  if (!pages[state.page]) state.page = 'foundations';
  // 工作台控制栏在设备画布之外，固定使用 Material 图标，不跟随预览平台切换
  const wbIcon = (n, s = 16) => window.KP_ICONS.render(n, s, { platform: 'mdui3' });
  const isMobile = () => state.viewport === 'mobile';
  const currentServer = () =>
    window.KP_DATA.servers.find((s) => s.id === state.currentServerId) || window.KP_DATA.servers[0];

  // 模块徽标：对应应用 SectionEntryIconBadge（语义色 12% 底 + 向正文色混合的前景）
  function moduleBadge(id, size = 20) {
    const p = pages[id];
    return `<span class="kp-mod-badge" style="--mod:${p.accent || 'var(--kp-accent)'};">${icon(p.icon, size)}</span>`;
  }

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
      { id: 'desktop', label: '桌面', ic: 'desktop' },
      { id: 'tablet', label: '平板', ic: 'tablet' },
      { id: 'mobile', label: '手机', ic: 'phone' },
    ]
      .map(
        (v) =>
          `<button type="button" class="wb-seg-btn" aria-pressed="${state.viewport === v.id}" data-action="set-viewport" data-value="${v.id}" aria-label="切换至${v.label}视口">${wbIcon(v.ic, 16)}<span>${v.label}</span></button>`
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
        ? `${wbIcon('lightMode')}<span>浅色</span>`
        : `${wbIcon('darkMode')}<span>深色</span>`;

    const motionBtn = document.getElementById('btn-motion-toggle');
    motionBtn.setAttribute('aria-pressed', String(state.reducedMotion));
    motionBtn.innerHTML = `${wbIcon('accessibility')}<span>${state.reducedMotion ? '已减弱动效' : '标准动效'}</span>`;
  }

  function navItem(id, action = 'navigate') {
    const p = pages[id];
    const selected = state.page === id;
    return `
      <button type="button" class="nav-item" ${selected ? 'aria-current="page"' : ''} data-action="${action}" data-page="${id}">
        ${icon(p.icon, 20, { filled: selected })}
        <span>${p.label}</span>
        ${p.experimental ? '<span class="nav-item-badge">实验</span>' : ''}
      </button>`;
  }

  function renderSidebar() {
    const server = currentServer();
    const sidebar = document.getElementById('app-sidebar');

    sidebar.innerHTML = `
      <button type="button" class="sidebar-server-picker" data-action="navigate" data-page="servers" aria-label="切换服务器：${server.name}">
        <span class="kp-dot ${server.status === 'online' ? 'kp-dot-success' : 'kp-dot-danger'}"></span>
        <span class="server-picker-info">
          <span class="server-picker-name" style="display:block;">${server.name}</span>
          <span class="server-picker-sub kp-mono" style="display:block;">${server.host} · ${server.panelType}</span>
        </span>
        <span class="sidebar-chevron" style="color:var(--kp-text-muted);">${icon('unfold', 18)}</span>
      </button>

      ${window.KP_DATA.navGroups
        .map(
          (g) => `
            <div class="nav-group">
              <div class="nav-group-label">${g.label}</div>
              ${g.items.map((id) => navItem(id)).join('')}
            </div>`
        )
        .join('')}
    `;
  }

  /* 顶栏按平台呈现不同结构：
   * Fluent — 面包屑 + CommandBar 文字按钮；Apple / HarmonyOS 手机 — 紧凑顶栏，大标题放进滚动区；
   * MDUI3 — 左对齐标题 + 图标操作。 */
  function renderTopbar() {
    const p = pages[state.page];
    const topbar = document.getElementById('app-topbar');
    const menuBtn = isMobile()
      ? `<button type="button" class="kp-icon-action" data-action="open-mobile-menu" aria-label="打开更多模块">${icon('menu', 22)}</button>`
      : '';
    const largeTitle = isMobile() && (state.platform === 'apple' || state.platform === 'harmony');

    let titleBlock;
    if (state.platform === 'fluent') {
      titleBlock = `
        <nav aria-label="面包屑" class="fluent-breadcrumb">
          <span>${currentServer().name}</span>
          ${icon('chevronRight', 14)}
          <h1 class="topbar-title">${p.label}</h1>
        </nav>`;
    } else if (largeTitle) {
      // 大标题放在滚动区顶部，紧凑顶栏只保留操作
      titleBlock = '';
    } else {
      titleBlock = `
        <div style="min-width:0;">
          <h1 class="topbar-title">${p.label}</h1>
          <div class="topbar-subtitle">${p.sub}</div>
        </div>`;
    }

    const actions =
      state.platform === 'fluent' && !isMobile()
        ? `<div class="fluent-commandbar" role="toolbar" aria-label="命令栏">
            <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="toast" data-msg="已同步当前页面数据">${icon('refresh', 18)}刷新</button>
            ${p.fab ? `<button type="button" class="kp-btn kp-btn-primary kp-btn-sm" data-action="toast" data-msg="已打开：${p.fab}">${icon('add', 18)}${p.fab}</button>` : ''}
          </div>`
        : `<button type="button" class="kp-icon-action" data-action="toast" data-msg="已同步当前页面数据" aria-label="刷新当前页面">${icon('refresh', 20)}</button>`;

    topbar.innerHTML = `
      <div class="topbar-left">${menuBtn}${titleBlock}</div>
      <div class="topbar-actions">${actions}</div>
    `;
  }

  function renderBottomNav() {
    const nav = document.getElementById('app-bottom-nav');
    nav.innerHTML = window.KP_DATA.mobileTabs
      .map((id) => {
        const p = pages[id];
        const isCurrent = state.page === id;
        return `
          <button type="button" class="bottom-nav-btn" ${isCurrent ? 'aria-current="page"' : ''} data-action="navigate" data-page="${id}">
            <span class="bottom-nav-pill">${icon(p.icon, 22, { filled: isCurrent })}</span>
            <span>${p.short || p.label}</span>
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
      vm: () => window.KP_PAGES_MODULES.renderVm(state),
      verification: () => window.KP_PAGES_MODULES.renderVerification(state),
    };
    const p = pages[state.page];
    const largeTitle =
      isMobile() && (state.platform === 'apple' || state.platform === 'harmony')
        ? `<h1 class="large-title">${p.label}</h1>`
        : '';
    // MDUI3 与 HarmonyOS 手机端用悬浮操作按钮承载页面主操作
    const fab =
      isMobile() && p.fab && (state.platform === 'mdui3' || state.platform === 'harmony')
        ? `<button type="button" class="kp-fab" data-action="toast" data-msg="已打开：${p.fab}" aria-label="${p.fab}">${icon('add', 24)}</button>`
        : '';
    main.innerHTML = largeTitle + renderers[state.page]();
    document.getElementById('app-fab-host').innerHTML = fab;
  }

  function showToast(message) {
    const host = document.getElementById('kp-toast-host');
    const toast = document.createElement('div');
    toast.className = 'kp-toast';
    toast.innerHTML = `${icon('info', 20)}<span style="flex:1;">${message}</span>`;
    host.appendChild(toast);
    setTimeout(() => {
      toast.remove();
    }, 3200);
  }

  function openDialog(title, body) {
    document.getElementById('kp-dialog-title').textContent = title;
    document.getElementById('kp-dialog-body').textContent = body;
    document.getElementById('kp-dialog-close-btn').innerHTML = icon('close', 20);
    document.getElementById('kp-dialog-overlay').hidden = false;
  }

  function closeDialog() {
    document.getElementById('kp-dialog-overlay').hidden = true;
  }

  function openDrawer(title, htmlContent, side = 'end') {
    document.getElementById('kp-drawer-title').textContent = title;
    document.getElementById('kp-drawer-close-btn').innerHTML = icon('close', 20);
    document.getElementById('kp-drawer-body').innerHTML = htmlContent;
    const overlay = document.getElementById('kp-drawer-overlay');
    overlay.dataset.side = side;
    overlay.hidden = false;
  }

  function closeDrawer() {
    document.getElementById('kp-drawer-overlay').hidden = true;
  }

  /* 「更多」抽屉：结构对应应用 MobileMoreModulesDrawer
   * 服务器卡片 → 底部标签 → 功能模块 → 系统控制 → 底部「服务器 / 设置」按钮 */
  function openMobileMenuDrawer() {
    const server = currentServer();
    const entryRow = (id) => `
      <button type="button" class="kp-list-row kp-list-row-interactive drawer-entry" data-action="navigate-close-drawer" data-page="${id}" ${state.page === id ? 'aria-current="page"' : ''}>
        ${moduleBadge(id)}
        <span style="flex:1;text-align:left;font-weight:500;">${pages[id].label}</span>
        ${state.page === id ? `<span style="color:var(--kp-accent);">${icon('checkCircle', 18, { filled: true })}</span>` : ''}
        <span style="color:var(--kp-text-muted);">${icon('chevronRight', 20)}</span>
      </button>`;
    const otherModules = window.KP_DATA.pinnableModules.filter((id) => !window.KP_DATA.pinnedModules.includes(id));

    const html = `
      <div class="kp-stack">
        <button type="button" class="kp-card kp-list-row-interactive drawer-server-card" data-action="navigate-close-drawer" data-page="servers" aria-label="切换服务器：${server.name}">
          ${moduleBadge('servers')}
          <span style="flex:1;min-width:0;text-align:left;">
            <strong style="display:block;">${server.name}</strong>
            <span class="kp-mono kp-section-desc">https://${server.host}:${server.port}</span>
          </span>
          <span style="color:var(--kp-text-muted);">${icon('unfold', 20)}</span>
        </button>

        <section>
          <div class="kp-between" style="margin-bottom:8px;">
            <h3 class="kp-section-title">底部标签</h3>
            <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="toast" data-msg="已打开底部标签自定义">${icon('openresty', 18)}自定义</button>
          </div>
          <div class="kp-grid-2" style="grid-template-columns:1fr 1fr;">
            ${window.KP_DATA.pinnedModules
              .map(
                (id) => `
                <button type="button" class="kp-card kp-card-compact kp-row pinned-tile" data-action="navigate-close-drawer" data-page="${id}" ${state.page === id ? 'aria-current="page"' : ''}>
                  ${moduleBadge(id)}<span style="font-weight:600;">${pages[id].label}</span>
                </button>`
              )
              .join('')}
          </div>
        </section>

        <section>
          <h3 class="kp-section-title" style="margin-bottom:8px;">功能模块</h3>
          <div class="kp-group">${otherModules.map(entryRow).join('')}</div>
        </section>

        <section>
          <h3 class="kp-section-title" style="margin-bottom:8px;">系统控制</h3>
          <div class="kp-group">${window.KP_DATA.systemQuickLinks.map(entryRow).join('')}</div>
        </section>

        <section>
          <h3 class="kp-section-title" style="margin-bottom:8px;">设计规范</h3>
          <div class="kp-group">${['foundations', 'components', 'engineering'].map(entryRow).join('')}</div>
        </section>

        <div class="kp-grid-2" style="grid-template-columns:1fr 1fr;">
          <button type="button" class="kp-btn kp-btn-outline" data-action="navigate-close-drawer" data-page="servers">${icon('servers', 18)}服务器</button>
          <button type="button" class="kp-btn kp-btn-tonal" data-action="navigate-close-drawer" data-page="settings">${icon('settings', 18)}设置</button>
        </div>
      </div>`;
    openDrawer('更多', html, 'start');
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
