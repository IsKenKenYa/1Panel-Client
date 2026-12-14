/* 虚拟机与安全两个功能模块页面（对应 ClientModule.vm 与 ClientModule.verification） */
window.KP_PAGES_MODULES = (() => {
  const icon = (n, s = 20, opts) => window.KP_ICONS.render(n, s, opts);

  function renderVm(state) {
    const tab = state.vmTab || 'instances';
    const tabs = [
      { id: 'overview', label: '概览' },
      { id: 'instances', label: '实例' },
      { id: 'iso', label: 'ISO 镜像' },
      { id: 'templates', label: '模板' },
      { id: 'storages', label: '存储' },
      { id: 'networks', label: '网络' },
    ];
    const running = window.KP_DATA.vms.filter((v) => v.status === 'running').length;

    const body =
      tab === 'instances'
        ? `<div class="kp-group">
            ${window.KP_DATA.vms
              .map(
                (v) => `
                <div class="kp-list-row kp-list-row-interactive">
                  <span class="kp-icon-box">${icon('vm')}</span>
                  <div style="flex:1;min-width:0;">
                    <div class="kp-row" style="gap:8px;">
                      <strong class="kp-mono">${v.name}</strong>
                      <span class="kp-badge ${v.status === 'running' ? 'kp-badge-success' : 'kp-badge-neutral'}">${v.status === 'running' ? '运行中' : '已关机'}</span>
                    </div>
                    <div class="kp-mono kp-section-desc">${v.os} · ${v.vcpu} vCPU · ${v.mem} · ${v.disk} · ${v.ip}</div>
                  </div>
                  <div class="kp-row">
                    <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="已打开 ${v.name} 监控">监控</button>
                    ${
                      v.status === 'running'
                        ? `<button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="open-confirm" data-title="关闭虚拟机 ${v.name}？" data-body="将向客户机发送 ACPI 关机信号，未保存的数据可能丢失。">关机</button>`
                        : `<button type="button" class="kp-btn kp-btn-tonal kp-btn-sm" data-action="toast" data-msg="已启动 ${v.name}">启动</button>`
                    }
                  </div>
                </div>`
              )
              .join('')}
          </div>`
        : `<div class="kp-card kp-blocking-error">
            <span class="kp-icon-box">${icon('vm')}</span>
            <strong>${tabs.find((t) => t.id === tab).label}</strong>
            <p class="kp-section-desc">该分区与实例列表使用同一套行组件、状态徽标与确认弹窗，切换到「实例」查看完整样式。</p>
            <button type="button" class="kp-btn kp-btn-tonal kp-btn-sm" data-action="set-field" data-key="vmTab" data-value="instances">查看实例</button>
          </div>`;

    return `
      <div class="kp-stack">
        <section class="kp-grid-3">
          <div class="kp-card"><div class="kp-section-desc">运行实例</div><div class="kp-num" style="font-size:24px;font-weight:700;">${running} / ${window.KP_DATA.vms.length}</div></div>
          <div class="kp-card"><div class="kp-section-desc">已分配 vCPU</div><div class="kp-num" style="font-size:24px;font-weight:700;">14 / 32</div></div>
          <div class="kp-card"><div class="kp-section-desc">已分配内存</div><div class="kp-num" style="font-size:24px;font-weight:700;">28 / 64 GB</div></div>
        </section>
        <div class="kp-tabs" role="tablist" aria-label="虚拟机分区">
          ${tabs
            .map(
              (t) => `<button type="button" class="kp-tab" role="tab" aria-selected="${tab === t.id}" data-action="set-field" data-key="vmTab" data-value="${t.id}">${t.label}</button>`
            )
            .join('')}
        </div>
        ${body}
      </div>
    `;
  }

  function renderVerification(state) {
    const keyVisible = Boolean(state.apiKeyVisible);
    const rows = [
      { title: '登录密码', desc: '上次修改于 46 天前', action: '修改密码', icon: 'lock' },
      { title: 'MFA 动态口令', desc: state.mfaEnabled ? '已启用 · TOTP' : '未启用', action: state.mfaEnabled ? '重新绑定' : '启用', icon: 'verification' },
      { title: 'Passkey', desc: '已登记 2 个设备', action: '管理', icon: 'checkCircle' },
    ];
    return `
      <div class="kp-stack">
        <section class="kp-card kp-between">
          <div class="kp-row">
            <span class="kp-mod-badge" style="--mod:#DC2626;">${icon('verification')}</span>
            <div>
              <h2 class="kp-section-title">面板账号安全</h2>
              <p class="kp-section-desc">在面板中管理密码、MFA、Passkey 和 API 密钥。</p>
            </div>
          </div>
          <span class="kp-badge kp-badge-success">${icon('checkCircle', 16, { filled: true })}安全检查通过</span>
        </section>

        <div class="kp-group">
          ${rows
            .map(
              (r) => `
              <div class="kp-list-row">
                <span class="kp-icon-box">${icon(r.icon)}</span>
                <div style="flex:1;min-width:0;">
                  <div style="font-weight:600;">${r.title}</div>
                  <div class="kp-section-desc">${r.desc}</div>
                </div>
                <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="需要先完成会话认证：${r.action}">${r.action}</button>
              </div>`
            )
            .join('')}
        </div>

        <section class="kp-card">
          <div class="kp-card-header">
            <div>
              <h3 class="kp-section-title">API 密钥</h3>
              <p class="kp-section-desc">客户端用 HMAC-SHA256 签名请求，密钥不进入请求 URL。</p>
            </div>
            <button type="button" class="kp-btn kp-btn-danger kp-btn-sm" data-action="open-confirm" data-title="重置 API 密钥？" data-body="重置后所有使用旧密钥的客户端都需要重新配置。">重置密钥</button>
          </div>
          <div class="kp-row">
            <code class="kp-mono kp-input" style="display:flex;align-items:center;flex:1;">${keyVisible ? 'TEST_TOKEN_EXAMPLE_ONLY' : '••••••••••••••••••••'}</code>
            <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toggle-state" data-key="apiKeyVisible" aria-pressed="${keyVisible}">${keyVisible ? '隐藏' : '显示'}</button>
            <button type="button" class="kp-icon-action" data-action="toast" data-msg="已复制 API 密钥" aria-label="复制 API 密钥">${icon('copy')}</button>
          </div>
        </section>
      </div>
    `;
  }

  return { renderVm, renderVerification };
})();
