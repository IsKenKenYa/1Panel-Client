/* 6 个核心运维业务页面：Servers / Dashboard / Containers / Files / Websites / Apps */
window.KP_PAGES_CORE = (() => {
  const icon = (n, s = 18) => window.KP_ICONS.render(n, s);

  function renderServers(state) {
    const filter = state.serverFilter || 'all';
    const q = (state.serverQuery || '').trim().toLowerCase();
    const list = window.KP_DATA.servers.filter((s) => {
      if (filter !== 'all' && s.status !== filter) return false;
      if (q && !(`${s.name} ${s.host} ${s.panelType} ${s.group}`.toLowerCase().includes(q))) return false;
      return true;
    });

    return `
      <div class="kp-stack">
        <div class="kp-between">
          <div class="kp-row" style="flex:1;">
            <div class="kp-search-wrap">
              <span class="kp-search-icon">${icon('search', 16)}</span>
              <input class="kp-input" type="search" placeholder="搜索节点名称、内网 IP 或分组" aria-label="搜索服务器" value="${state.serverQuery || ''}" data-input="serverQuery" />
            </div>
            <div class="kp-row">
              ${[
                { id: 'all', label: '全部 (4)' },
                { id: 'online', label: '在线 (3)' },
                { id: 'offline', label: '离线 (1)' },
              ]
                .map(
                  (f) =>
                    `<button type="button" class="kp-chip" aria-pressed="${filter === f.id}" data-action="set-field" data-key="serverFilter" data-value="${f.id}">${f.label}</button>`
                )
                .join('')}
            </div>
          </div>
          <button type="button" class="kp-btn kp-btn-primary" data-action="navigate" data-page="settings" data-sub="onboarding">
            ${icon('add', 18)} 添加服务器
          </button>
        </div>

        <div class="kp-grid-2">
          ${list
            .map((s) => {
              const isCurrent = s.id === state.currentServerId;
              const cpuT = window.kpMetricTier(s.cpu);
              const memT = window.kpMetricTier(s.mem);
              return `
                <article class="kp-card" style="${isCurrent ? 'border-color:var(--kp-accent);' : ''}">
                  <div class="kp-between">
                    <div class="kp-row">
                      <span class="kp-icon-box">${icon('servers', 20)}</span>
                      <div>
                        <div class="kp-row" style="gap:6px;">
                          <strong style="font-size:15px;">${s.name}</strong>
                          <span class="kp-badge kp-badge-neutral">${s.panelType}</span>
                          ${isCurrent ? '<span class="kp-badge kp-badge-info">当前连接</span>' : ''}
                        </div>
                        <div class="kp-mono kp-section-desc">${s.host}:${s.port} · ${s.os}</div>
                      </div>
                    </div>
                    <span class="kp-badge ${s.status === 'online' ? 'kp-badge-success' : 'kp-badge-danger'}">
                      <span class="kp-dot ${s.status === 'online' ? 'kp-dot-success' : 'kp-dot-danger'}"></span>
                      ${s.status === 'online' ? '在线' : '离线'}
                    </span>
                  </div>

                  <div class="kp-grid-2" style="margin-top:14px;">
                    <div>
                      <div class="kp-between" style="font-size:12px;">
                        <span class="kp-section-desc">CPU</span>
                        <span class="kp-num" style="font-weight:600;">${s.cpu == null ? '--' : s.cpu + '%'}</span>
                      </div>
                      <div class="kp-progress-track" style="margin-top:5px;">
                        <div class="kp-progress-fill" style="width:${s.cpu || 0}%;background:${cpuT.bar};"></div>
                      </div>
                    </div>
                    <div>
                      <div class="kp-between" style="font-size:12px;">
                        <span class="kp-section-desc">内存</span>
                        <span class="kp-num" style="font-weight:600;">${s.mem == null ? '--' : s.mem + '%'}</span>
                      </div>
                      <div class="kp-progress-track" style="margin-top:5px;">
                        <div class="kp-progress-fill" style="width:${s.mem || 0}%;background:${memT.bar};"></div>
                      </div>
                    </div>
                  </div>

                  <div class="kp-between" style="margin-top:14px;padding-top:12px;border-top:1px solid var(--kp-border-subtle);">
                    <span class="kp-section-desc">${s.group} · ${s.uptime}</span>
                    <div class="kp-row">
                      <button type="button" class="kp-btn kp-btn-tonal kp-btn-sm" data-action="select-server" data-id="${s.id}">
                        ${isCurrent ? '进入概览' : '切换至此节点'}
                      </button>
                      <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="navigate" data-page="terminal">终端</button>
                    </div>
                  </div>
                </article>
              `;
            })
            .join('')}
        </div>
      </div>
    `;
  }

  function renderDashboard(state) {
    const server = window.KP_DATA.servers.find((s) => s.id === state.currentServerId) || window.KP_DATA.servers[0];
    const cpuVal = server.cpu ?? 0;
    const memVal = server.mem ?? 0;
    const diskVal = server.disk ?? 0;
    const cards = [
      { title: 'CPU 负载', value: server.cpu == null ? '--' : `${cpuVal}%`, sub: '8 vCPU · Load 1.42 / 1.18', pct: server.cpu, iconName: 'cpu' },
      { title: '内存占用', value: server.mem == null ? '--' : `${memVal}%`, sub: '20.5 GB / 32.0 GB', pct: server.mem, iconName: 'layers' },
      { title: '系统磁盘', value: `${diskVal}%`, sub: '264 GB / 512 GB NVMe', pct: diskVal, iconName: 'hardDrive' },
      { title: '实时网络', value: '18.4 MB/s', sub: '入站 14.2 · 出站 4.2 MB/s', pct: 34, iconName: 'network' },
    ];

    return `
      <div class="kp-stack">
        ${
          server.status === 'offline'
            ? `<div class="kp-partial-error" role="alert">
                <div class="kp-row">${icon('warning', 20)}<span>当前节点 ${server.name} 处于离线状态，展示最近一次同步的只读快照。</span></div>
                <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="正在重新探测节点 ${server.name}...">重新探测</button>
              </div>`
            : ''
        }

        <section class="kp-grid-4">
          ${cards
            .map((c) => {
              const t = window.kpMetricTier(c.pct);
              return `
                <div class="kp-card">
                  <div class="kp-between">
                    <span class="kp-section-desc" style="font-weight:600;">${c.title}</span>
                    <span class="kp-badge ${t.badge}">${t.label}</span>
                  </div>
                  <div class="kp-num" style="font-size:26px;font-weight:700;margin:8px 0 4px;letter-spacing:-0.02em;">${c.value}</div>
                  <div class="kp-section-desc kp-num-sans">${c.sub}</div>
                  <div class="kp-progress-track" style="margin-top:10px;">
                    <div class="kp-progress-fill" style="width:${c.pct || 0}%;background:${t.bar};"></div>
                  </div>
                </div>`;
            })
            .join('')}
        </section>

        <section class="kp-grid-2">
          <div class="kp-card">
            <div class="kp-card-header">
              <div>
                <h3 class="kp-section-title">CPU 与内存 60 分钟趋势</h3>
                <p class="kp-section-desc">采样间隔 1 分钟 · ${server.name} (${server.host})</p>
              </div>
              <div class="kp-row" style="font-size:12px;">
                <span class="kp-row" style="gap:5px;"><span class="kp-dot kp-dot-success"></span>CPU</span>
                <span class="kp-row" style="gap:5px;"><span class="kp-dot" style="background:var(--kp-info);"></span>内存</span>
              </div>
            </div>
            <svg viewBox="0 0 460 156" width="100%" height="156" role="img" aria-label="CPU 与内存趋势折线图">
              <line x1="0" y1="30" x2="460" y2="30" stroke="var(--kp-border-subtle)" stroke-dasharray="3 3" />
              <line x1="0" y1="78" x2="460" y2="78" stroke="var(--kp-border-subtle)" stroke-dasharray="3 3" />
              <line x1="0" y1="126" x2="460" y2="126" stroke="var(--kp-border-subtle)" />
              <polyline fill="none" stroke="var(--kp-info)" stroke-width="2.2" stroke-linejoin="round" points="10,72 60,68 110,64 160,65 210,61 260,58 310,59 360,55 410,56 450,54" />
              <polyline fill="none" stroke="var(--kp-success)" stroke-width="2.4" stroke-linejoin="round" points="10,104 60,96 110,100 160,88 210,92 260,76 310,84 360,94 410,89 450,91" />
              <text x="4" y="25" fill="var(--kp-text-muted)" font-size="11">85%</text>
              <text x="4" y="73" fill="var(--kp-text-muted)" font-size="11">50%</text>
              <text x="4" y="144" fill="var(--kp-text-muted)" font-size="11">-60m</text>
              <text x="216" y="144" fill="var(--kp-text-muted)" font-size="11">-30m</text>
              <text x="424" y="144" fill="var(--kp-text-muted)" font-size="11">现在</text>
            </svg>
          </div>

          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">快捷运维入口与资源总览</h3>
              <span class="kp-badge kp-badge-neutral">${server.panelType} · ${server.version}</span>
            </div>
            <div class="kp-grid-3" style="margin-bottom:14px;">
              <div class="kp-card kp-card-compact" style="background:var(--kp-surface-subtle);">
                <div class="kp-section-desc">容器运行</div>
                <div class="kp-num" style="font-size:20px;font-weight:700;margin-top:2px;">4 / 6</div>
              </div>
              <div class="kp-card kp-card-compact" style="background:var(--kp-surface-subtle);">
                <div class="kp-section-desc">在线站点</div>
                <div class="kp-num" style="font-size:20px;font-weight:700;margin-top:2px;">3 / 4</div>
              </div>
              <div class="kp-card kp-card-compact" style="background:var(--kp-surface-subtle);">
                <div class="kp-section-desc">待升应用</div>
                <div class="kp-num" style="font-size:20px;font-weight:700;margin-top:2px;">2</div>
              </div>
            </div>
            <div class="kp-row">
              <button type="button" class="kp-btn kp-btn-tonal kp-btn-sm" data-action="navigate" data-page="terminal">${icon('terminal', 18)} 打开终端</button>
              <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="navigate" data-page="containers">${icon('containers', 18)} 容器列表</button>
              <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="navigate" data-page="files">${icon('files', 18)} 文件管理</button>
              <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="navigate" data-page="firewall">${icon('firewall', 18)} 防火墙</button>
            </div>
          </div>
        </section>

        <section class="kp-grid-2">
          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">Top 进程</h3>
              <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="navigate" data-page="monitoring">全部进程</button>
            </div>
            <div class="kp-table-wrap">
              <table class="kp-table">
                <thead><tr><th>PID</th><th>进程</th><th>CPU</th><th>内存</th></tr></thead>
                <tbody>
                  ${window.KP_DATA.processes
                    .slice(0, 4)
                    .map(
                      (p) => `<tr><td class="kp-mono">${p.pid}</td><td style="font-weight:500;">${p.name}</td><td class="kp-mono">${p.cpu}%</td><td class="kp-mono">${p.mem} MB</td></tr>`
                    )
                    .join('')}
                </tbody>
              </table>
            </div>
          </div>

          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">最近审计事件</h3>
              <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="navigate" data-page="monitoring">日志中心</button>
            </div>
            <div class="kp-stack-sm">
              ${window.KP_DATA.logs
                .slice(0, 4)
                .map((l) => {
                  const badge = l.level === 'ERROR' ? 'kp-badge-danger' : l.level === 'WARN' ? 'kp-badge-warning' : 'kp-badge-info';
                  return `
                    <div style="display:flex;gap:10px;align-items:flex-start;padding-bottom:8px;border-bottom:1px solid var(--kp-border-subtle);">
                      <span class="kp-badge ${badge}">${l.level}</span>
                      <div style="min-width:0;flex:1;">
                        <div style="font-size:13px;">${l.msg}</div>
                        <div class="kp-mono kp-section-desc">${l.time} · ${l.source}</div>
                      </div>
                    </div>`;
                })
                .join('')}
            </div>
          </div>
        </section>
      </div>
    `;
  }

  function renderContainers(state) {
    const sub = state.containerTab || 'containers';
    const filter = state.containerFilter || 'all';
    const selected = state.selectedContainers || [];
    const rows = window.KP_DATA.containers.filter((c) => filter === 'all' || c.status === filter);

    return `
      <div class="kp-stack">
        <div class="kp-between">
          <div class="kp-tabs" role="tablist" aria-label="容器模块子导航">
            ${[
              { id: 'containers', label: '容器 (6)' },
              { id: 'images', label: '镜像 (18)' },
              { id: 'compose', label: '编排 (4)' },
              { id: 'networks', label: '网络 (5)' },
            ]
              .map(
                (t) => `<button type="button" class="kp-tab" role="tab" aria-selected="${sub === t.id}" data-action="set-field" data-key="containerTab" data-value="${t.id}">${t.label}</button>`
              )
              .join('')}
          </div>
          <div class="kp-row">
            <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="已清理 2 个悬空镜像，释放 412 MB">清理镜像</button>
            <button type="button" class="kp-btn kp-btn-primary kp-btn-sm" data-action="toast" data-msg="已打开创建容器向导">${icon('add', 18)} 创建容器</button>
          </div>
        </div>

        ${
          selected.length > 0
            ? `<div class="kp-card kp-card-compact kp-between" style="background:var(--kp-accent-container);color:var(--kp-on-accent-container);border-color:transparent;">
                <span style="font-weight:600;">已选中 ${selected.length} 个容器</span>
                <div class="kp-row">
                  <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="已批量重启选中的 ${selected.length} 个容器">批量重启</button>
                  <button type="button" class="kp-btn kp-btn-danger kp-btn-sm" data-action="open-confirm" data-title="批量删除 ${selected.length} 个容器？" data-body="确认删除选中的容器实例，操作不可撤销。">批量删除</button>
                  <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="clear-container-selection">取消选择</button>
                </div>
              </div>`
            : ''
        }

        <div class="kp-row">
          ${[
            { id: 'all', label: '全部' },
            { id: 'running', label: '运行中' },
            { id: 'error', label: '异常' },
            { id: 'exited', label: '已停止' },
          ]
            .map(
              (f) => `<button type="button" class="kp-chip" aria-pressed="${filter === f.id}" data-action="set-field" data-key="containerFilter" data-value="${f.id}">${f.label}</button>`
            )
            .join('')}
        </div>

        <div class="kp-group">
          ${rows
            .map((c) => {
              const checked = selected.includes(c.id);
              const badge = c.status === 'running' ? 'kp-badge-success' : c.status === 'error' ? 'kp-badge-danger' : 'kp-badge-neutral';
              const label = c.status === 'running' ? '运行中' : c.status === 'error' ? '异常退出' : '已停止';
              return `
                <div class="kp-list-row kp-list-row-interactive">
                  <input type="checkbox" aria-label="选择容器 ${c.name}" ${checked ? 'checked' : ''} data-action="toggle-container-select" data-id="${c.id}" style="width:18px;height:18px;accent-color:var(--kp-accent);" />
                  <div style="flex:1;min-width:0;">
                    <div class="kp-row" style="gap:8px;">
                      <strong style="font-size:14px;">${c.name}</strong>
                      <span class="kp-badge ${badge}">${label}</span>
                    </div>
                    <div class="kp-mono kp-section-desc" style="margin-top:2px;">${c.image} · 端口 ${c.ports}</div>
                  </div>
                  <div class="kp-mono kp-section-desc" style="text-align:right;">
                    <div>CPU ${c.cpu}% · ${c.mem}</div>
                    <div>${c.uptime}</div>
                  </div>
                  <div class="kp-row">
                    <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="open-drawer" data-title="容器日志 · ${c.name}" data-body="[${c.name}] stdout: ready to accept connections\n[${c.name}] healthcheck: status=healthy latency=4ms\n[${c.name}] image=${c.image} ports=${c.ports}">日志</button>
                    <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="toast" data-msg="已向容器 ${c.name} 发送重启指令">重启</button>
                  </div>
                </div>`;
            })
            .join('')}
        </div>
      </div>
    `;
  }

  function renderFiles(state) {
    const view = state.fileView || 'list';
    return `
      <div class="kp-stack">
        <div class="kp-between">
          <nav aria-label="文件路径面包屑" class="kp-row kp-mono" style="font-size:13px;">
            <span class="kp-badge kp-badge-neutral">/</span>
            <span class="kp-section-desc">/</span>
            <span class="kp-badge kp-badge-neutral">opt</span>
            <span class="kp-section-desc">/</span>
            <span class="kp-badge kp-badge-info">1panel</span>
          </nav>
          <div class="kp-row">
            <div class="kp-tabs" role="tablist" aria-label="文件视图模式">
              <button type="button" class="kp-tab" role="tab" aria-selected="${view === 'list'}" data-action="set-field" data-key="fileView" data-value="list">${icon('list', 18)} 列表</button>
              <button type="button" class="kp-tab" role="tab" aria-selected="${view === 'grid'}" data-action="set-field" data-key="fileView" data-value="grid">${icon('grid', 18)} 网格</button>
            </div>
            <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="已创建目录 /opt/1panel/new-folder">新建目录</button>
            <button type="button" class="kp-btn kp-btn-primary kp-btn-sm" data-action="toast" data-msg="已打开文件上传选择器">${icon('upload', 18)} 上传</button>
          </div>
        </div>

        ${
          view === 'grid'
            ? `<div class="kp-grid-3">
                ${window.KP_DATA.files
                  .map(
                    (f) => `
                      <div class="kp-card kp-card-compact">
                        <div class="kp-between">
                          <span class="kp-icon-box">${icon(f.type === 'directory' ? 'folder' : 'file', 18)}</span>
                          <span class="kp-mono kp-section-desc">${f.size}</span>
                        </div>
                        <div style="font-weight:600;margin-top:10px;">${f.name}</div>
                        <div class="kp-mono kp-section-desc" style="font-size:12px;margin-top:2px;">${f.perm} · ${f.updated}</div>
                        <div class="kp-row" style="margin-top:10px;">
                          ${
                            f.preview
                              ? `<button type="button" class="kp-btn kp-btn-tonal kp-btn-sm" data-action="open-drawer" data-title="预览 · ${f.name}" data-body="${encodeURIComponent(f.preview)}">预览</button>`
                              : `<button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="进入目录 /opt/1panel/${f.name}">打开</button>`
                          }
                        </div>
                      </div>`
                  )
                  .join('')}
              </div>`
            : `<div class="kp-card" style="padding:0;">
                <div class="kp-table-wrap">
                  <table class="kp-table">
                    <thead><tr><th>名称</th><th>权限</th><th>大小</th><th>修改时间</th><th>操作</th></tr></thead>
                    <tbody>
                      ${window.KP_DATA.files
                        .map(
                          (f) => `
                            <tr>
                              <td><div class="kp-row">${icon(f.type === 'directory' ? 'folder' : 'file', 17)}<strong>${f.name}</strong></div></td>
                              <td class="kp-mono kp-section-desc">${f.perm}</td>
                              <td class="kp-mono">${f.size}</td>
                              <td class="kp-mono kp-section-desc">${f.updated}</td>
                              <td>
                                ${
                                  f.preview
                                    ? `<button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="open-drawer" data-title="预览 · ${f.name}" data-body="${encodeURIComponent(f.preview)}">查看</button>`
                                    : `<button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="toast" data-msg="进入目录 /opt/1panel/${f.name}">进入</button>`
                                }
                              </td>
                            </tr>`
                        )
                        .join('')}
                    </tbody>
                  </table>
                </div>
              </div>`
        }
      </div>
    `;
  }

  function renderWebsites() {
    return `
      <div class="kp-stack">
        <div class="kp-between">
          <div>
            <h2 class="kp-section-title">网站与 SSL 证书中心</h2>
            <p class="kp-section-desc">实时监测域名运行状态、TLS 证书剩余有效期与 OpenResty 代理配置。</p>
          </div>
          <button type="button" class="kp-btn kp-btn-primary kp-btn-sm" data-action="toast" data-msg="已打开新建网站向导">${icon('add', 18)} 创建网站</button>
        </div>

        <div class="kp-group">
          ${window.KP_DATA.websites
            .map((w) => {
              const sslBadge = w.sslStatus === 'active' ? 'kp-badge-success' : w.sslStatus === 'expiring' ? 'kp-badge-warning' : 'kp-badge-neutral';
              const sslText = w.sslStatus === 'active' ? `HTTPS · 剩余 ${w.sslDays} 天` : w.sslStatus === 'expiring' ? `即将到期 · ${w.sslDays} 天` : '未配置 SSL';
              return `
                <div class="kp-list-row kp-list-row-interactive">
                  <span class="kp-icon-box">${icon('websites', 20)}</span>
                  <div style="flex:1;min-width:0;">
                    <div class="kp-row" style="gap:8px;">
                      <strong class="kp-mono" style="font-size:14px;">${w.domain}</strong>
                      <span class="kp-badge ${w.status === 'running' ? 'kp-badge-success' : 'kp-badge-neutral'}">${w.status === 'running' ? '运行中' : '已停止'}</span>
                    </div>
                    <div class="kp-section-desc" style="margin-top:2px;">${w.type} · ${w.runtime} · ${w.reqPerMin} req/min</div>
                  </div>
                  <span class="kp-badge ${sslBadge}">${icon(w.sslStatus === 'inactive' ? 'unlock' : 'lock', 16)} ${sslText}</span>
                  <div class="kp-row">
                    <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="已为 ${w.domain} 触发 ACME 证书续签检查">证书</button>
                    <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="toast" data-msg="正在打开 ${w.domain} 配置中心">配置</button>
                  </div>
                </div>`;
            })
            .join('')}
        </div>
      </div>
    `;
  }

  function renderApps(state) {
    const tab = state.appTab || 'all';
    const items = window.KP_DATA.apps.filter((a) => (tab === 'installed' ? a.installed : tab === 'store' ? !a.installed : true));
    return `
      <div class="kp-stack">
        <div class="kp-between">
          <div class="kp-tabs" role="tablist" aria-label="应用商店视图">
            <button type="button" class="kp-tab" role="tab" aria-selected="${tab === 'all'}" data-action="set-field" data-key="appTab" data-value="all">全部应用 (6)</button>
            <button type="button" class="kp-tab" role="tab" aria-selected="${tab === 'installed'}" data-action="set-field" data-key="appTab" data-value="installed">已安装 (4)</button>
            <button type="button" class="kp-tab" role="tab" aria-selected="${tab === 'store'}" data-action="set-field" data-key="appTab" data-value="store">应用目录 (2)</button>
          </div>
          <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="已同步最新应用商店清单">${icon('refresh', 18)} 同步列表</button>
        </div>

        <div class="kp-grid-3">
          ${items
            .map((a) => {
              const badge = a.status === 'update' ? 'kp-badge-warning' : a.installed ? 'kp-badge-success' : 'kp-badge-neutral';
              const statusTxt = a.status === 'update' ? `可升级 ${a.latest}` : a.installed ? '已运行' : '未安装';
              return `
                <article class="kp-card" style="display:flex;flex-direction:column;gap:10px;">
                  <div class="kp-between">
                    <span class="kp-icon-box">${icon('apps', 20)}</span>
                    <span class="kp-badge ${badge}">${statusTxt}</span>
                  </div>
                  <div>
                    <strong style="font-size:15px;">${a.name}</strong>
                    <div class="kp-mono kp-section-desc">${a.category} · v${a.version}</div>
                  </div>
                  <p class="kp-section-desc" style="flex:1;">${a.desc}</p>
                  <div class="kp-row">
                    ${
                      a.status === 'update'
                        ? `<button type="button" class="kp-btn kp-btn-primary kp-btn-sm" data-action="open-confirm" data-title="升级 ${a.name} 至 v${a.latest}？" data-body="升级前将自动备份应用配置与环境变量，完成后平滑重建容器。">立即升级</button>`
                        : a.installed
                          ? `<button type="button" class="kp-btn kp-btn-tonal kp-btn-sm" data-action="toast" data-msg="已打开 ${a.name} 参数配置">管理参数</button>`
                          : `<button type="button" class="kp-btn kp-btn-primary kp-btn-sm" data-action="toast" data-msg="已打开 ${a.name} 安装表单">安装应用</button>`
                    }
                  </div>
                </article>`;
            })
            .join('')}
        </div>
      </div>
    `;
  }

  return { renderServers, renderDashboard, renderContainers, renderFiles, renderWebsites, renderApps };
})();
