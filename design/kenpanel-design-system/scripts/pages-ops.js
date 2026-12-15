/* 6 个进阶与系统页面：Databases / AI Studio / Terminal / Firewall / Monitoring & Logs / Settings & Backups & Onboarding */
window.KP_PAGES_OPS = (() => {
  const icon = (n, s = 18) => window.KP_ICONS.render(n, s);

  function renderDatabases(state) {
    const engine = state.dbEngine || 'postgresql';
    const rows = window.KP_DATA.databases[engine] || [];
    return `
      <div class="kp-stack">
        <div class="kp-between">
          <div class="kp-tabs" role="tablist" aria-label="数据库引擎">
            <button type="button" class="kp-tab" role="tab" aria-selected="${engine === 'postgresql'}" data-action="set-field" data-key="dbEngine" data-value="postgresql">PostgreSQL</button>
            <button type="button" class="kp-tab" role="tab" aria-selected="${engine === 'mysql'}" data-action="set-field" data-key="dbEngine" data-value="mysql">MySQL</button>
            <button type="button" class="kp-tab" role="tab" aria-selected="${engine === 'redis'}" data-action="set-field" data-key="dbEngine" data-value="redis">Redis</button>
          </div>
          <button type="button" class="kp-btn kp-btn-primary kp-btn-sm" data-action="toast" data-msg="已打开新建 ${engine} 数据库弹窗">${icon('add', 18)} 创建数据库</button>
        </div>

        <div class="kp-group">
          ${rows
            .map(
              (d) => `
                <div class="kp-list-row kp-list-row-interactive">
                  <span class="kp-icon-box">${icon('databases', 20)}</span>
                  <div style="flex:1;min-width:0;">
                    <div class="kp-row" style="gap:8px;">
                      <strong class="kp-mono">${d.name}</strong>
                      <span class="kp-badge kp-badge-success">在线</span>
                    </div>
                    <div class="kp-section-desc">字符集 ${d.charset} · 活跃连接 ${d.conns} · 最近备份 ${d.backup}</div>
                  </div>
                  <span class="kp-mono" style="font-weight:600;">${d.size}</span>
                  <div class="kp-row">
                    <button type="button" class="kp-btn kp-btn-tonal kp-btn-sm" data-action="toast" data-msg="已启动 ${d.name} 即时加密备份">备份</button>
                    <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="已复制 ${d.name} 内网连接串（凭据脱敏）">连接信息</button>
                  </div>
                </div>`
            )
            .join('')}
        </div>
      </div>
    `;
  }

  function renderAI() {
    const vramTier = window.kpMetricTier(74);
    const computeTier = window.kpMetricTier(58);
    return `
      <div class="kp-stack">
        <section class="kp-grid-3">
          <div class="kp-card">
            <div class="kp-between"><span class="kp-section-desc">GPU 显存占用</span><span class="kp-badge ${vramTier.badge}">74%</span></div>
            <div class="kp-num" style="font-size:24px;font-weight:700;margin:6px 0 4px;">17.8 / 24.0 GB</div>
            <div class="kp-progress-track"><div class="kp-progress-fill" style="width:74%;background:${vramTier.bar};"></div></div>
          </div>
          <div class="kp-card">
            <div class="kp-between"><span class="kp-section-desc">计算单元利用率</span><span class="kp-badge ${computeTier.badge}">58%</span></div>
            <div class="kp-num" style="font-size:24px;font-weight:700;margin:6px 0 4px;">58% · 64°C</div>
            <div class="kp-progress-track"><div class="kp-progress-fill" style="width:58%;background:${computeTier.bar};"></div></div>
          </div>
          <div class="kp-card">
            <div class="kp-between"><span class="kp-section-desc">MCP 活跃服务</span><span class="kp-badge kp-badge-info">2 / 3</span></div>
            <div class="kp-num" style="font-size:24px;font-weight:700;margin:6px 0 4px;">Streamable HTTP</div>
            <div class="kp-section-desc">仅监听回环接口 127.0.0.1</div>
          </div>
        </section>

        <section class="kp-grid-2">
          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">Ollama 本地模型</h3>
              <button type="button" class="kp-btn kp-btn-primary kp-btn-sm" data-action="toast" data-msg="已打开模型拉取任务面板">${icon('download', 18)} 拉取模型</button>
            </div>
            <div class="kp-stack-sm">
              ${window.KP_DATA.aiModels
                .map(
                  (m) => `
                    <div class="kp-between" style="padding:10px 0;border-bottom:1px solid var(--kp-border-subtle);">
                      <div>
                        <div class="kp-row" style="gap:6px;">
                          <strong class="kp-mono">${m.name}</strong>
                          <span class="kp-badge ${m.state === 'loaded' ? 'kp-badge-success' : 'kp-badge-neutral'}">${m.state === 'loaded' ? '已常驻显存' : '已安装'}</span>
                        </div>
                        <div class="kp-mono kp-section-desc">${m.quant} · 体积 ${m.size} · 显存 ${m.vram}</div>
                      </div>
                      <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="${m.state === 'loaded' ? '已卸载显存中的 ' + m.name : '正在预热加载 ' + m.name}">${m.state === 'loaded' ? '释放显存' : '预热'}</button>
                    </div>`
                )
                .join('')}
            </div>
          </div>

          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">MCP Server 接入列表</h3>
              <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="已打开新建 MCP 服务配置">新增 MCP</button>
            </div>
            <div class="kp-stack-sm">
              ${window.KP_DATA.mcpServers
                .map(
                  (s) => `
                    <div class="kp-between" style="padding:10px 0;border-bottom:1px solid var(--kp-border-subtle);">
                      <div style="min-width:0;">
                        <strong class="kp-mono">${s.name}</strong>
                        <div class="kp-mono kp-section-desc">${s.transport} · ${s.endpoint}</div>
                      </div>
                      <span class="kp-badge ${s.enabled ? 'kp-badge-success' : 'kp-badge-neutral'}">${s.enabled ? '已启用' : '已停用'}</span>
                    </div>`
                )
                .join('')}
            </div>
          </div>
        </section>
      </div>
    `;
  }

  function renderTerminal(state) {
    const fontSize = state.termFontSize || 13;
    const lines = state.termLines || [
      '<span class="term-muted"># Connected to prod-hk-edge-01 (10.24.0.12) via WebSocket HMAC-SHA256</span>',
      '<span class="term-prompt">ops@prod-hk-edge-01</span>:<span class="term-path">/opt/1panel</span>$ uptime',
      ' 04:22:10 up 42 days, 11:04,  1 user,  load average: 1.42, 1.18, 1.09',
      '<span class="term-prompt">ops@prod-hk-edge-01</span>:<span class="term-path">/opt/1panel</span>$ docker ps --format "table {{.Names}}\\t{{.Status}}"',
      'NAMES               STATUS',
      'openresty-gateway   Up 19 days (healthy)',
      'postgres-primary    Up 42 days (healthy)',
      'redis-session       Up 42 days (healthy)',
    ];
    return `
      <div class="kp-stack">
        <div class="kp-between">
          <div class="kp-tabs" role="tablist" aria-label="终端会话标签">
            <button type="button" class="kp-tab" role="tab" aria-selected="true">prod-hk-edge-01 (SSH)</button>
            <button type="button" class="kp-tab" role="tab" aria-selected="false" data-action="toast" data-msg="已切换到 lab-gpu-node-02 终端会话">lab-gpu-node-02</button>
          </div>
          <div class="kp-row">
            <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="term-font" data-delta="-1" aria-label="缩小终端字号">A-</button>
            <span class="kp-mono kp-section-desc">${fontSize}px</span>
            <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="term-font" data-delta="1" aria-label="放大终端字号">A+</button>
            <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="term-clear">清屏</button>
          </div>
        </div>

        <div class="kp-terminal-screen" style="font-size:${fontSize}px;" aria-live="polite">
          ${lines.map((l) => `<div>${l}</div>`).join('')}
        </div>

        <form class="kp-row" data-form="term-exec">
          <label class="kp-sr-only" for="term-cmd-input">输入终端命令</label>
          <input id="term-cmd-input" name="cmd" class="kp-input kp-mono" placeholder="输入命令预览（如 df -h、free -m、uname -a）后回车" style="flex:1;" />
          <button type="submit" class="kp-btn kp-btn-primary">执行</button>
        </form>
        <div class="kp-row">
          <span class="kp-section-desc">快捷指令：</span>
          ${['df -h', 'free -m', 'uname -a', 'ss -tlnp']
            .map((cmd) => `<button type="button" class="kp-chip kp-mono" data-action="term-quick" data-cmd="${cmd}">${cmd}</button>`)
            .join('')}
        </div>
      </div>
    `;
  }

  function renderFirewall(state) {
    const enabled = state.firewallEnabled !== false;
    return `
      <div class="kp-stack">
        <section class="kp-card kp-between">
          <div class="kp-row">
            <span class="kp-icon-box">${icon('firewall', 20)}</span>
            <div>
              <h2 class="kp-section-title">系统防火墙（ufw / nftables）</h2>
              <p class="kp-section-desc">当前规则数 ${window.KP_DATA.firewallRules.length} 条 · 默认入站拒绝、出站放行。</p>
            </div>
          </div>
          <div class="kp-row">
            <span class="kp-badge ${enabled ? 'kp-badge-success' : 'kp-badge-danger'}">${enabled ? '防护已开启' : '防护已关闭'}</span>
            <button type="button" class="kp-switch" role="switch" aria-label="启用系统防火墙" aria-checked="${enabled}" data-action="toggle-state" data-key="firewallEnabled"></button>
            <button type="button" class="kp-btn kp-btn-primary kp-btn-sm" data-action="toast" data-msg="已打开新增防火墙端口规则对话框">${icon('add', 18)} 新增规则</button>
          </div>
        </section>

        <section class="kp-card" style="padding:0;">
          <div class="kp-table-wrap">
            <table class="kp-table">
              <thead><tr><th>端口</th><th>协议</th><th>来源网段</th><th>策略</th><th>说明</th><th>操作</th></tr></thead>
              <tbody>
                ${window.KP_DATA.firewallRules
                  .map(
                    (r) => `
                      <tr>
                        <td class="kp-mono" style="font-weight:700;">${r.port}</td>
                        <td class="kp-mono">${r.proto}</td>
                        <td class="kp-mono">${r.source}</td>
                        <td><span class="kp-badge ${r.action === 'allow' ? 'kp-badge-success' : 'kp-badge-danger'}">${r.action === 'allow' ? '允许' : '拒绝'}</span></td>
                        <td>${r.note}</td>
                        <td><button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="open-confirm" data-title="删除端口 ${r.port} 规则？" data-body="删除后将立即重载防火墙策略，请确认不会阻断当前管理通道。">删除</button></td>
                      </tr>`
                  )
                  .join('')}
              </tbody>
            </table>
          </div>
        </section>
      </div>
    `;
  }

  function renderMonitoring(state) {
    const sub = state.monTab || 'processes';
    const levelFilter = state.logLevel || 'ALL';
    const logs = window.KP_DATA.logs.filter((l) => levelFilter === 'ALL' || l.level === levelFilter);

    return `
      <div class="kp-stack">
        <div class="kp-between">
          <div class="kp-tabs" role="tablist" aria-label="监控与日志切换">
            <button type="button" class="kp-tab" role="tab" aria-selected="${sub === 'processes'}" data-action="set-field" data-key="monTab" data-value="processes">进程监控</button>
            <button type="button" class="kp-tab" role="tab" aria-selected="${sub === 'logs'}" data-action="set-field" data-key="monTab" data-value="logs">实时日志</button>
          </div>
          <div class="kp-row">
            ${
              sub === 'logs'
                ? ['ALL', 'INFO', 'WARN', 'ERROR']
                    .map(
                      (lv) => `<button type="button" class="kp-chip" aria-pressed="${levelFilter === lv}" data-action="set-field" data-key="logLevel" data-value="${lv}">${lv}</button>`
                    )
                    .join('')
                : `<button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="已刷新实时进程列表">${icon('refresh', 18)} 刷新</button>`
            }
          </div>
        </div>

        ${
          sub === 'processes'
            ? `<div class="kp-card" style="padding:0;">
                <div class="kp-table-wrap">
                  <table class="kp-table">
                    <thead><tr><th>PID</th><th>进程名</th><th>用户</th><th>CPU</th><th>内存</th><th>状态</th><th>操作</th></tr></thead>
                    <tbody>
                      ${window.KP_DATA.processes
                        .map(
                          (p) => `
                            <tr>
                              <td class="kp-mono">${p.pid}</td>
                              <td style="font-weight:600;">${p.name}</td>
                              <td class="kp-mono kp-section-desc">${p.user}</td>
                              <td class="kp-mono">${p.cpu}%</td>
                              <td class="kp-mono">${p.mem} MB</td>
                              <td><span class="kp-badge ${p.status === 'running' ? 'kp-badge-success' : 'kp-badge-neutral'}">${p.status}</span></td>
                              <td><button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="open-confirm" data-title="结束进程 ${p.name} (PID ${p.pid})？" data-body="强制终止进程可能导致正在进行的请求中断。">结束</button></td>
                            </tr>`
                        )
                        .join('')}
                    </tbody>
                  </table>
                </div>
              </div>`
            : `<div class="kp-card">
                <div class="kp-stack-sm">
                  ${logs
                    .map((l) => {
                      const badge = l.level === 'ERROR' ? 'kp-badge-danger' : l.level === 'WARN' ? 'kp-badge-warning' : 'kp-badge-info';
                      return `
                        <div class="kp-between" style="padding:10px 0;border-bottom:1px solid var(--kp-border-subtle);align-items:flex-start;">
                          <div class="kp-row" style="align-items:flex-start;">
                            <span class="kp-badge ${badge}">${l.level}</span>
                            <div>
                              <div class="kp-mono" style="font-size:13px;">${l.msg}</div>
                              <div class="kp-mono kp-section-desc" style="margin-top:2px;">${l.time} · ${l.source}</div>
                            </div>
                          </div>
                        </div>`;
                    })
                    .join('')}
                </div>
              </div>`
        }
      </div>
    `;
  }

  function renderSettings(state) {
    const sub = state.settingsTab || 'preferences';
    return `
      <div class="kp-stack">
        <div class="kp-tabs" role="tablist" aria-label="设置与系统子视图">
          <button type="button" class="kp-tab" role="tab" aria-selected="${sub === 'preferences'}" data-action="set-field" data-key="settingsTab" data-value="preferences">外观与安全设置</button>
          <button type="button" class="kp-tab" role="tab" aria-selected="${sub === 'backups'}" data-action="set-field" data-key="settingsTab" data-value="backups">备份管理</button>
          <button type="button" class="kp-tab" role="tab" aria-selected="${sub === 'onboarding'}" data-action="set-field" data-key="settingsTab" data-value="onboarding">登录与节点引导</button>
        </div>

        ${
          sub === 'preferences'
            ? `<div class="kp-grid-2">
                <div class="kp-group">
                  <div class="kp-list-row">
                    <span class="kp-icon-box">${icon('palette', 18)}</span>
                    <div style="flex:1;">
                      <div style="font-weight:600;">外观深浅模式</div>
                      <div class="kp-section-desc">当前：${state.theme === 'dark' ? '深色模式' : '浅色模式'}</div>
                    </div>
                    <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toggle-theme">切换模式</button>
                  </div>
                  <div class="kp-list-row">
                    <span class="kp-icon-box">${icon('accessibility', 18)}</span>
                    <div style="flex:1;">
                      <div style="font-weight:600;">减弱动态效果（Reduce Motion）</div>
                      <div class="kp-section-desc">关闭过渡动画，状态切换立即呈现终态</div>
                    </div>
                    <button type="button" class="kp-switch" role="switch" aria-label="减弱动态效果" aria-checked="${state.reducedMotion}" data-action="toggle-reduced-motion"></button>
                  </div>
                  <div class="kp-list-row">
                    <span class="kp-icon-box">${icon('lock', 18)}</span>
                    <div style="flex:1;">
                      <div style="font-weight:600;">应用生物识别与 MFA 锁定</div>
                      <div class="kp-section-desc">切后台超过 5 分钟自动锁定敏感凭据</div>
                    </div>
                    <button type="button" class="kp-switch" role="switch" aria-label="启用应用锁定" aria-checked="${state.mfaEnabled}" data-action="toggle-state" data-key="mfaEnabled"></button>
                  </div>
                </div>

                <div class="kp-card">
                  <h3 class="kp-section-title" style="margin-bottom:10px;">动态强调色（非强制品牌色）</h3>
                  <p class="kp-section-desc" style="margin-bottom:14px;">默认采用中性灰阶（seedColor #757575），所有可选色板均通过浅色与深色模式 WCAG AA 对比度校验。</p>
                  <div class="kp-stack-sm">
                    ${window.KP_DATA.accents
                      .map(
                        (a) => `
                          <button type="button" class="kp-list-row kp-list-row-interactive" style="border:1px solid ${state.accent === a.id ? 'var(--kp-accent)' : 'var(--kp-border-subtle)'};border-radius:var(--kp-radius-md);" data-action="set-accent" data-value="${a.id}">
                            <span style="width:20px;height:20px;border-radius:9999px;background:${a.swatch};flex-shrink:0;"></span>
                            <span style="flex:1;text-align:left;">
                              <strong style="display:block;">${a.name}</strong>
                              <span class="kp-section-desc">${a.note}</span>
                            </span>
                            ${state.accent === a.id ? '<span class="kp-badge kp-badge-info">当前</span>' : ''}
                          </button>`
                      )
                      .join('')}
                  </div>
                </div>
              </div>`
            : sub === 'backups'
              ? `<div class="kp-group">
                  ${window.KP_DATA.backups
                    .map(
                      (b) => `
                        <div class="kp-list-row kp-list-row-interactive">
                          <span class="kp-icon-box">${icon('backups', 20)}</span>
                          <div style="flex:1;min-width:0;">
                            <div class="kp-row" style="gap:8px;">
                              <strong class="kp-mono">${b.name}</strong>
                              <span class="kp-badge ${b.status === 'success' ? 'kp-badge-success' : 'kp-badge-danger'}">${b.status === 'success' ? '成功' : '失败'}</span>
                            </div>
                            <div class="kp-section-desc">${b.type} · ${b.target} · ${b.time} · ${b.size}</div>
                          </div>
                          <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="open-confirm" data-title="从 ${b.name} 恢复数据？" data-body="恢复过程将覆盖目标实例当前数据，建议先执行增量快照。">恢复</button>
                        </div>`
                    )
                    .join('')}
                </div>`
              : `<div class="kp-card" style="max-width:560px;">
                  <h3 class="kp-section-title">添加 1Panel / DPanel 服务器节点</h3>
                  <p class="kp-section-desc" style="margin:4px 0 16px;">API Key 仅保存在本机安全凭据库，通过 HMAC-SHA256 签名认证，不以明文进入请求 URL。</p>
                  <form class="kp-stack-sm" data-form="add-server">
                    <div class="kp-field-group">
                      <label class="kp-label" for="add-srv-name">节点备注名称</label>
                      <input id="add-srv-name" name="name" class="kp-input" value="prod-sg-api-05" required />
                    </div>
                    <div class="kp-field-group">
                      <label class="kp-label" for="add-srv-url">面板完整地址</label>
                      <input id="add-srv-url" name="url" class="kp-input kp-mono" value="https://panel-sg.example.test:18443" required />
                    </div>
                    <div class="kp-field-group">
                      <label class="kp-label" for="add-srv-key">API Key（示例占位符）</label>
                      <input id="add-srv-key" name="apiKey" type="password" class="kp-input kp-mono" value="TEST_TOKEN_EXAMPLE_ONLY" autocomplete="off" required />
                    </div>
                    <div class="kp-row" style="margin-top:6px;">
                      <button type="submit" class="kp-btn kp-btn-primary">测试连通并保存</button>
                      <button type="button" class="kp-btn kp-btn-outline" data-action="navigate" data-page="servers">返回节点列表</button>
                    </div>
                  </form>
                </div>`
        }
      </div>
    `;
  }

  return { renderDatabases, renderAI, renderTerminal, renderFirewall, renderMonitoring, renderSettings };
})();
