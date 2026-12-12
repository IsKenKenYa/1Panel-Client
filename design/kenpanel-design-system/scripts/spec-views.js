/* 设计系统规范视图：Foundations / Components / Native Engineering Mapping */
window.KP_SPEC_VIEWS = (() => {
  const icon = (n, s = 18, opts) => window.KP_ICONS.render(n, s, opts);

  function renderFoundations(state) {
    const plat = window.KP_DATA.platforms[state.platform];
    const tokenMode = state.tokenFormat || 'css';
    const tokenSnippet =
      tokenMode === 'css'
        ? `:root[data-platform="${state.platform}"][data-theme="${state.theme}"][data-accent="${state.accent}"] {\n  --kp-canvas: var(--kp-canvas);\n  --kp-surface: var(--kp-surface);\n  --kp-accent: var(--kp-accent);\n  --kp-success: #16A34A; /* < 60% */\n  --kp-warning: #F59E0B; /* 60% - 84% */\n  --kp-danger: #DC2626;  /* >= 85% */\n  --kp-radius-lg: var(--kp-radius-lg);\n  --kp-motion-normal: var(--kp-motion-normal);\n}`
        : `{\n  "platform": "${state.platform}",\n  "theme": "${state.theme}",\n  "accent": "${state.accent}",\n  "color.semantic.success": { "$value": "#16A34A", "$type": "color" },\n  "color.semantic.warning": { "$value": "#F59E0B", "$type": "color" },\n  "color.semantic.danger":  { "$value": "#DC2626", "$type": "color" },\n  "spacing.base": { "$value": "4px", "$type": "dimension" },\n  "touchTarget.min": { "$value": "${plat.tapTarget}", "$type": "string" }\n}`;

    return `
      <div class="kp-stack">
        <section class="kp-card">
          <div class="kp-between">
            <div>
              <h2 class="kp-section-title">${plat.name}</h2>
              <p class="kp-section-desc" style="margin-top:4px;">通过顶部工作台实时切换四大平台轨道、三种设备视口、浅色与深色主题及五组无障碍动态强调色。</p>
            </div>
            <span class="kp-badge kp-badge-info">${icon('accessibility', 14)} WCAG 2.2 AA >= 4.5:1</span>
          </div>
          <div class="kp-grid-4" style="margin-top:14px;">
            <div class="kp-card kp-card-compact" style="background:var(--kp-surface-subtle);">
              <div class="kp-section-desc">主导航架构</div>
              <div style="font-weight:600;margin-top:4px;font-size:13px;">${plat.navNote}</div>
            </div>
            <div class="kp-card kp-card-compact" style="background:var(--kp-surface-subtle);">
              <div class="kp-section-desc">材质与层次边界</div>
              <div style="font-weight:600;margin-top:4px;font-size:13px;">${plat.surfaceNote}</div>
            </div>
            <div class="kp-card kp-card-compact" style="background:var(--kp-surface-subtle);">
              <div class="kp-section-desc">圆角与形状体系</div>
              <div style="font-weight:600;margin-top:4px;font-size:13px;">${plat.radiusNote}</div>
            </div>
            <div class="kp-card kp-card-compact" style="background:var(--kp-surface-subtle);">
              <div class="kp-section-desc">原生图标库与动效</div>
              <div style="font-weight:600;margin-top:4px;font-size:13px;">${plat.iconLib} · ${plat.tapTarget}</div>
            </div>
          </div>
        </section>

        <section class="kp-grid-2">
          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">三层表面架构（Surface Hierarchy）</h3>
              <span class="kp-badge kp-badge-neutral">浅色灰底白卡 · 深色逐级抬升</span>
            </div>
            <div class="kp-stack-sm">
              <div style="padding:14px;border-radius:var(--kp-radius-md);background:var(--kp-canvas);border:1px dashed var(--kp-border);">
                <div class="kp-between">
                  <strong>Layer 1 · Page Canvas</strong>
                  <code class="kp-mono" style="font-size:12px;">--kp-canvas</code>
                </div>
                <p class="kp-section-desc" style="margin-top:4px;">页面最底层滚动画布。Windows 使用 Mica 窗口底材，MDUI3/Apple/HarmonyOS 使用低刺激灰底或深石墨底。</p>
                <div style="margin-top:10px;padding:12px;border-radius:var(--kp-radius-md);background:var(--kp-surface);border:1px solid var(--kp-border-subtle);">
                  <div class="kp-between">
                    <strong>Layer 2 · Content Card (Solid)</strong>
                    <code class="kp-mono" style="font-size:12px;">--kp-surface</code>
                  </div>
                  <p class="kp-section-desc" style="margin-top:4px;">列表、指标、表格与表单容器。在 Apple 轨道强制使用 solid 实体表面，保障长时间运维阅读清晰度。</p>
                </div>
              </div>
              <div style="padding:12px 14px;border-radius:var(--kp-radius-md);background:var(--kp-surface-elevated);border:1px solid var(--kp-border);box-shadow:var(--kp-shadow-float);">
                <div class="kp-between">
                  <strong>Layer 3 · Float &amp; Chrome Platter</strong>
                  <code class="kp-mono" style="font-size:12px;">--kp-chrome / --kp-surface-elevated</code>
                </div>
                <p class="kp-section-desc" style="margin-top:4px;">侧栏、顶栏、悬浮底栏、弹窗与抽屉。Apple 使用折射 Liquid Glass，Windows 瞬态浮层使用 Acrylic。</p>
              </div>
            </div>
          </div>

          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">语义健康色阈值（Metric Colors）</h3>
              <span class="kp-badge kp-badge-neutral">metric_colors.dart 单源对齐</span>
            </div>
            <div class="kp-stack-sm">
              ${[
                { label: '健康区间 (< 60%)', pct: 42, desc: '正常运行状态，进度条 #16A34A，文字经对比度混合达到 >= 7:1' },
                { label: '警示区间 (60% - 84%)', pct: 74, desc: '资源接近阈值，进度条 #F59E0B，提示用户关注扩容或清理' },
                { label: '危险区间 (>= 85%)', pct: 91, desc: '高负载或内存告急，进度条 #DC2626，同时附图标与文字标签' },
              ]
                .map((m) => {
                  const t = window.kpMetricTier(m.pct);
                  return `
                    <div class="kp-card kp-card-compact" style="background:var(--kp-surface-subtle);">
                      <div class="kp-between">
                        <span style="font-weight:600;font-size:13px;">${m.label}</span>
                        <span class="kp-badge ${t.badge} kp-num">${t.label} · ${m.pct}%</span>
                      </div>
                      <div class="kp-progress-track" style="margin:8px 0 6px;">
                        <div class="kp-progress-fill" style="width:${m.pct}%;background:${t.bar};"></div>
                      </div>
                      <div class="kp-section-desc">${m.desc}</div>
                    </div>`;
                })
                .join('')}
            </div>
          </div>
        </section>

        <section class="kp-grid-2">
          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">字体阶梯与等宽数字（Tabular Nums）</h3>
              <span class="kp-badge kp-badge-neutral">无极小不可读字号</span>
            </div>
            <div class="kp-stack-sm">
              <div class="kp-between" style="padding:6px 0;border-bottom:1px solid var(--kp-border-subtle);">
                <span style="font-size:24px;font-weight:700;letter-spacing:-0.02em;">Display · 概览标题</span>
                <span class="kp-mono kp-section-desc">24–28px / 700</span>
              </div>
              <div class="kp-between" style="padding:6px 0;border-bottom:1px solid var(--kp-border-subtle);">
                <span style="font-size:17px;font-weight:700;">Headline · 页面顶栏</span>
                <span class="kp-mono kp-section-desc">17–20px / 700</span>
              </div>
              <div class="kp-between" style="padding:6px 0;border-bottom:1px solid var(--kp-border-subtle);">
                <span style="font-size:15px;font-weight:600;">Title · 分区与卡片标题</span>
                <span class="kp-mono kp-section-desc">15–16px / 600</span>
              </div>
              <div class="kp-between" style="padding:6px 0;border-bottom:1px solid var(--kp-border-subtle);">
                <span style="font-size:14px;">Body · 列表正文与表单标签（主阅读字号）</span>
                <span class="kp-mono kp-section-desc">14px / 400-500</span>
              </div>
              <div class="kp-between" style="padding:6px 0;">
                <span class="kp-mono" style="font-size:13px;">10.24.0.12:18443 · CPU 38.4% · 14.2 GB</span>
                <span class="kp-mono kp-section-desc">Mono 13px tabular</span>
              </div>
            </div>
          </div>

          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">设计令牌导出（Design Tokens）</h3>
              <div class="kp-row">
                <div class="kp-tabs" role="tablist" aria-label="令牌导出格式">
                  <button type="button" class="kp-tab" role="tab" aria-selected="${tokenMode === 'css'}" data-action="token-format" data-value="css">CSS</button>
                  <button type="button" class="kp-tab" role="tab" aria-selected="${tokenMode === 'dtcg'}" data-action="token-format" data-value="dtcg">W3C DTCG</button>
                </div>
                <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="copy-text" data-text="${encodeURIComponent(tokenSnippet)}">${icon('copy', 15)} 复制</button>
              </div>
            </div>
            <pre class="kp-code-block">${tokenSnippet.replace(/</g, '&lt;')}</pre>
          </div>
        </section>

        <section class="kp-card">
          <div class="kp-card-header">
            <h3 class="kp-section-title">四平台规范横向对比矩阵</h3>
            <span class="kp-section-desc">共享同一业务核心，平台差异严格收敛于表现层</span>
          </div>
          <div class="kp-table-wrap">
            <table class="kp-table">
              <thead>
                <tr>
                  <th>维度</th>
                  <th>Android / Linux / Web (MDUI3)</th>
                  <th>Apple (Liquid Glass)</th>
                  <th>Windows (Fluent 2)</th>
                  <th>HarmonyOS (沉浸光感)</th>
                </tr>
              </thead>
              <tbody>
                <tr>
                  <td><strong>表面材质</strong></td>
                  <td>Border-Only 零阴影 + Tonal 分层</td>
                  <td>浮动层折射玻璃 + 内容层 Solid 实体</td>
                  <td>主窗 Mica + 瞬态浮层 Acrylic</td>
                  <td>微透顶底栏 + 实体卡 + 克制边缘高光</td>
                </tr>
                <tr>
                  <td><strong>圆角语言</strong></td>
                  <td>卡 20px · 弹层 28px · 胶囊按钮</td>
                  <td>卡 22px · 边界 Concentric · 胶囊</td>
                  <td>控件 4px · 卡片 8px · 弹窗 8px</td>
                  <td>卡 22px · 弹层 24px Squircle · 胶囊</td>
                </tr>
                <tr>
                  <td><strong>选中态</strong></td>
                  <td>Secondary Container 胶囊填充</td>
                  <td>液态高光胶囊 + 图标实心切换</td>
                  <td>左侧 3px 垂直强调色指示条</td>
                  <td>浅强调容器填充 + 连续曲率圆角</td>
                </tr>
                <tr>
                  <td><strong>官方原生图标库</strong></td>
                  <td>Material Symbols Rounded (<code>Symbols.*</code>)</td>
                  <td>SF Symbols 6 (<code>Image(systemName:)</code>)</td>
                  <td>Segoe Fluent / Fluent System Icons</td>
                  <td>HarmonyOS Symbol (<code>sys.symbol.*</code>)</td>
                </tr>
                <tr>
                  <td><strong>确认弹窗</strong></td>
                  <td>居中 AlertDialog (28px)</td>
                  <td>Centered Glass Alert / Sheet</td>
                  <td>居中 ContentDialog (8px)</td>
                  <td>底部或居中安全弹窗 (24px)</td>
                </tr>
              </tbody>
            </table>
          </div>
        </section>
      </div>
    `;
  }

  function renderComponents(state) {
    const showL2 = Boolean(state.demoL2Error);
    const showL3 = state.demoL3Error !== false;
    const formErr = state.demoFormError || '';
    const formUrl = state.demoFormUrl || 'https://panel.example.test:18443';

    return `
      <div class="kp-stack">
        <section class="kp-grid-2">
          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">按钮层级（Button Hierarchy）</h3>
              <span class="kp-badge kp-badge-neutral">最小触控 >= 44px</span>
            </div>
            <div class="kp-row" style="margin-bottom:12px;">
              <button type="button" class="kp-btn kp-btn-primary" data-action="toast" data-msg="已触发主操作：部署新容器">
                ${icon('plus', 16)} 主操作 Primary
              </button>
              <button type="button" class="kp-btn kp-btn-tonal" data-action="toast" data-msg="已触发次操作：刷新节点状态">
                ${icon('refresh', 16)} 次操作 Tonal
              </button>
              <button type="button" class="kp-btn kp-btn-outline" data-action="toast" data-msg="已触发轮廓按钮：导出配置">
                ${icon('download', 16)} 轮廓 Outline
              </button>
            </div>
            <div class="kp-row">
              <button type="button" class="kp-btn kp-btn-ghost" data-action="toast" data-msg="已触发文本按钮">文本 Ghost</button>
              <button type="button" class="kp-btn kp-btn-danger" data-action="open-confirm" data-title="删除测试容器？" data-body="删除后将停止运行中的进程并移除容器实例，已挂载的数据卷不会被清理。">
                ${icon('trash', 16)} 破坏性 Danger
              </button>
              <button type="button" class="kp-btn kp-btn-primary" disabled>禁用态 Disabled</button>
            </div>
          </div>

          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">弹窗、抽屉与焦点管理</h3>
              <span class="kp-badge kp-badge-info">支持 Esc 关闭</span>
            </div>
            <p class="kp-section-desc" style="margin-bottom:14px;">弹窗与右侧抽屉在 Apple 轨道走 Liquid Glass 浮层，在 Windows 轨道走 Acrylic 瞬态浮层，在 MDUI3 走 28px 大圆角容器。</p>
            <div class="kp-row">
              <button type="button" class="kp-btn kp-btn-outline" data-action="open-confirm" data-title="重启 OpenResty 网关？" data-body="重启将触发配置热校验并短时重载工作进程，约耗时 1-2 秒。">
                打开确认弹窗
              </button>
              <button type="button" class="kp-btn kp-btn-tonal" data-action="open-drawer" data-title="容器日志抽屉预览" data-body="2026-12-13T04:20:01Z INFO openresty worker reloaded\n2026-12-13T04:20:14Z INFO tls session ticket rotated\n2026-12-13T04:21:02Z INFO upstream health check ok (12ms)">
                打开详情抽屉
              </button>
            </div>
          </div>
        </section>

        <section class="kp-grid-2">
          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">表单校验与可访问标签</h3>
              <span class="kp-badge kp-badge-neutral">行内错误提示</span>
            </div>
            <form class="kp-stack-sm" data-form="demo-validate" novalidate>
              <div class="kp-field-group">
                <label class="kp-label" for="demo-server-url">面板访问地址（必填）</label>
                <input id="demo-server-url" name="url" class="kp-input kp-mono ${formErr ? 'kp-input-error' : ''}" type="url" value="${formUrl}" aria-invalid="${Boolean(formErr)}" aria-describedby="demo-url-help" />
                ${
                  formErr
                    ? `<div id="demo-url-help" class="kp-field-error" role="alert">${formErr}</div>`
                    : `<div id="demo-url-help" class="kp-field-hint">支持 HTTPS 与内网 HTTP；清空输入或去掉协议头可测试校验失败状态。</div>`
                }
              </div>
              <div class="kp-row">
                <button type="submit" class="kp-btn kp-btn-primary kp-btn-sm">验证地址格式</button>
                <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" data-action="demo-trigger-form-err">模拟非法地址</button>
              </div>
            </form>
          </div>

          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">分组列表与开关（Inset Grouped）</h3>
              <span class="kp-badge kp-badge-neutral">高可读 Solid 容器</span>
            </div>
            <div class="kp-group">
              <div class="kp-list-row">
                <span class="kp-icon-box">${icon('lock', 18)}</span>
                <div style="flex:1;min-width:0;">
                  <div style="font-weight:600;">MFA 二次验证保护</div>
                  <div class="kp-section-desc">敏感操作与删除容器前要求核验动态口令</div>
                </div>
                <button type="button" class="kp-switch" role="switch" aria-label="启用 MFA 二次验证" aria-checked="${state.mfaEnabled}" data-action="toggle-state" data-key="mfaEnabled"></button>
              </div>
              <div class="kp-list-row">
                <span class="kp-icon-box">${icon('activity', 18)}</span>
                <div style="flex:1;min-width:0;">
                  <div style="font-weight:600;">自动刷新实时指标</div>
                  <div class="kp-section-desc">每 5 秒轮询 CPU、内存与网络吞吐数据</div>
                </div>
                <button type="button" class="kp-switch" role="switch" aria-label="自动刷新实时指标" aria-checked="${state.autoRefresh}" data-action="toggle-state" data-key="autoRefresh"></button>
              </div>
            </div>
          </div>
        </section>

        <section class="kp-card">
          <div class="kp-card-header">
            <div>
              <h3 class="kp-section-title">三层用户反馈体系（L1 / L2 / L3 强制规范）</h3>
              <p class="kp-section-desc">严格对应 SnackBarUtils、ModuleErrorStateWidget 与 PartialErrorToastListener，禁止在列表内联报错横幅。</p>
            </div>
            <div class="kp-row">
              <button type="button" class="kp-btn kp-btn-tonal kp-btn-sm" data-action="toast" data-msg="L1 瞬态反馈：已保存防火墙规则（200 OK）">触发 L1 Toast</button>
              <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toggle-state" data-key="demoL2Error">${showL2 ? '隐藏' : '预览'} L2 阻塞态</button>
              <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toggle-state" data-key="demoL3Error">${showL3 ? '隐藏' : '预览'} L3 刷新失败条</button>
            </div>
          </div>

          <div class="kp-stack-sm">
            ${
              showL3
                ? `<div class="kp-partial-error" role="status">
                    <div class="kp-row">
                      ${icon('alert', 18)}
                      <span><strong>L3 缓存刷新失败：</strong>节点 lab-gpu-node-02 响应超时（保留 2 分钟前的缓存列表，不遮挡现有数据）。</span>
                    </div>
                    <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="toast" data-msg="已重新拉取节点状态并刷新缓存">立即重试</button>
                  </div>`
                : ''
            }
            ${
              showL2
                ? `<div class="kp-blocking-error" role="alert">
                    <span class="kp-icon-box" style="width:48px;height:48px;background:var(--kp-danger-bg);color:var(--kp-danger-text);">${icon('alert', 22)}</span>
                    <strong style="font-size:16px;">L2 首屏阻塞失败 · 无法连接到 dr-backup-eu-04</strong>
                    <p class="kp-section-desc" style="max-width:440px;">TLS 握手在 10 秒后超时。请确认目标面板服务已启动，且 API Key 签名时间偏差不超过 5 分钟。</p>
                    <div class="kp-row" style="margin-top:6px;">
                      <button type="button" class="kp-btn kp-btn-primary kp-btn-sm" data-action="toggle-state" data-key="demoL2Error">重新连接</button>
                      <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="navigate" data-page="servers">切换服务器</button>
                    </div>
                  </div>`
                : ''
            }
          </div>
        </section>
      </div>
    `;
  }

  function renderEngineering(state) {
    const tab = state.engTab || 'swiftui';
    const blocks = {
      swiftui: {
        title: 'Apple SwiftUI (iOS 26/27 & macOS 26 · Liquid Glass)',
        rules: [
          '使用 NavigationSplitView / NavigationStack + .navigationDestination(for:)，禁止过时 NavigationView。',
          '多个玻璃控件放进 GlassEffectContainer，.glassEffect(...) 置于布局修饰符之后并配 #available 回退。',
          '内容列表卡片保持实体表面（insetGrouped），玻璃仅用于导航栏、悬浮工具栏与弹层。',
          '使用 @Observable 细分数据依赖；ForEach 使用稳定 id；空状态用 ContentUnavailableView；表单用 LabeledContent。',
          '严禁读取 UIScreen.main；自适应折叠屏与多窗口使用 ViewThatFits 与 ConcentricRectangle()。',
        ],
        code: `struct ServerDashboardView: View {
  @Environment(ServerStore.self) private var store

  var body: some View {
    NavigationSplitView {
      List(store.servers, selection: $store.selectedID) { server in
        Label(server.name, systemImage: "server.rack")
          .tag(server.id)
      }
      .navigationTitle("服务器集群")
    } detail: {
      if let server = store.selectedServer {
        ScrollView {
          MetricGridSection(metrics: server.metrics)
            .padding()
        }
        .toolbar {
          ToolbarItemGroup(placement: .primaryAction) {
            GlassEffectContainer(spacing: 12) {
              Button("刷新指标", systemImage: "arrow.clockwise") {
                Task { await store.refreshSelected() }
              }
              .buttonStyle(.glass)
            }
          }
        }
      } else {
        ContentUnavailableView("未选择服务器", systemImage: "server.rack")
      }
    }
  }
}`,
      },
      flutter: {
        title: 'Flutter 共享核心 · MDUI3 Expressive & liquid_glass_widgets',
        rules: [
          '统一从 AppDesignTokens / AppTheme / metricHealthColor 取色与圆角，禁止页面内散落魔法色值。',
          '使用 GlassScaffold + GlassTabBar.bottom（旧 GlassBottomBar 已废弃），滚动内容卡显式设置 surfaceStyle: GlassSurfaceStyle.solid。',
          '禁止折射玻璃嵌套折射玻璃；GlassButton 使用 onTap，GlassIconButton 使用 onPressed，GlassAppBar 使用 actions。',
          '三层反馈强制使用 SnackBarUtils、ModuleErrorStateWidget、PartialErrorToastListener。',
        ],
        code: `GlassScaffold(
  appBar: GlassAppBar(
    title: const Text('概览仪表板'),
    actions: [
      GlassIconButton(
        icon: const Icon(CupertinoIcons.arrow_clockwise),
        onPressed: onRefresh,
      ),
    ],
  ),
  bottomBar: GlassTabBar.bottom(
    selectedIndex: currentIndex,
    onTabSelected: onSelectTab,
    tabs: navigationTabs,
  ),
  body: ListView(
    padding: AppDesignTokens.scrollPagePadding(context),
    children: [
      GlassGroupedSection(
        surfaceStyle: GlassSurfaceStyle.solid,
        header: const Text('实时指标'),
        children: metrics.map((m) => MetricListRow(metric: m)).toList(),
      ),
    ],
  ),
);`,
      },
      winui: {
        title: 'Windows · WinUI 3 Fluent 2 原生宿主',
        rules: [
          '主窗口背景使用 MicaBackdrop，瞬态轻触即闭浮层（Flyout / Menu / ContentDialog）使用 Acrylic。',
          '主导航使用标准 NavigationView（LeftCompact 48px ↔ LeftExpanded），并注册 BackRequested 处理返回。',
          '卡片与容器圆角严格使用 8px，按钮与输入框 4px，操作区采用顶部 CommandBar。',
          '所有业务数据通过既有通道复用 Dart Repository / Service，不在 C# 侧复制 1Panel 接口实现。',
        ],
        code: `<Window.SystemBackdrop>
  <MicaBackdrop Kind="Base" />
</Window.SystemBackdrop>

<NavigationView PaneDisplayMode="Auto" IsBackButtonVisible="Visible">
  <NavigationView.MenuItems>
    <NavigationViewItem Content="服务器集群" Icon="Globe" Tag="servers" />
    <NavigationViewItem Content="概览仪表板" Icon="SpeedHigh" Tag="dashboard" />
    <NavigationViewItem Content="容器管理" Icon="AllApps" Tag="containers" />
  </NavigationView.MenuItems>
  <Frame x:Name="ContentFrame" Padding="24,16" />
</NavigationView>`,
      },
      harmony: {
        title: 'HarmonyOS NEXT · ArkUI 沉浸光感 / 光场',
        rules: [
          '原生层承载 ArkUI 展示与平台能力桥接（PlatformFileService / OhosDownloadService），业务核心复用 Dart。',
          '沉浸导航层使用 API 26 系统材质；内容卡片维持高可读实体背景与 20-24vp 连续曲率圆角。',
          '遵循 4/8/12 断点栅格适配直板机、折叠屏与平板；所有触控热区不小于 48x48vp。',
        ],
        code: `Navigation(this.pageInfos) {
  GridRow({ columns: { sm: 4, md: 8, lg: 12 }, gutter: 12 }) {
    ForEach(this.metrics, (item: MetricItem) => {
      GridCol({ span: { sm: 4, md: 4, lg: 3 } }) {
        MetricCard({ item })
          .borderRadius(22)
          .backgroundColor($r('sys.color.comp_background_primary'))
      }
    }, (item: MetricItem) => item.id)
  }
  .padding({ left: 16, right: 16 })
}
.titleMode(NavigationTitleMode.Mini)`,
      },
    };
    const active = blocks[tab] || blocks.swiftui;

    return `
      <div class="kp-stack">
        <section class="kp-card">
          <div class="kp-between">
            <div>
              <h2 class="kp-section-title">四大原生平台工程规范映射</h2>
              <p class="kp-section-desc" style="margin-top:4px;">整合 swiftui-pro、swiftui-specialist、liquid-glass-widgets-usage 与 ui-ux-pro-max 工程守则。</p>
            </div>
            <div class="kp-tabs" role="tablist" aria-label="原生平台工程代码">
              <button type="button" class="kp-tab" role="tab" aria-selected="${tab === 'swiftui'}" data-action="eng-tab" data-value="swiftui">SwiftUI</button>
              <button type="button" class="kp-tab" role="tab" aria-selected="${tab === 'flutter'}" data-action="eng-tab" data-value="flutter">Flutter</button>
              <button type="button" class="kp-tab" role="tab" aria-selected="${tab === 'winui'}" data-action="eng-tab" data-value="winui">WinUI 3</button>
              <button type="button" class="kp-tab" role="tab" aria-selected="${tab === 'harmony'}" data-action="eng-tab" data-value="harmony">HarmonyOS</button>
            </div>
          </div>
        </section>

        <section class="kp-grid-2">
          <div class="kp-card">
            <h3 class="kp-section-title" style="margin-bottom:12px;">${active.title}</h3>
            <ul class="kp-stack-sm" style="list-style:none;">
              ${active.rules
                .map(
                  (r) => `
                  <li style="display:flex;gap:10px;align-items:flex-start;">
                    <span style="color:var(--kp-success-text);margin-top:2px;flex-shrink:0;">${icon('check', 16)}</span>
                    <span style="font-size:13.5px;color:var(--kp-text);">${r}</span>
                  </li>`
                )
                .join('')}
            </ul>
          </div>
          <div class="kp-card">
            <div class="kp-card-header">
              <h3 class="kp-section-title">参考骨架代码</h3>
              <button type="button" class="kp-btn kp-btn-outline kp-btn-sm" data-action="copy-text" data-text="${encodeURIComponent(active.code)}">${icon('copy', 15)} 复制</button>
            </div>
            <pre class="kp-code-block">${active.code.replace(/</g, '&lt;')}</pre>
          </div>
        </section>
        <section class="kp-card">
          <div class="kp-card-header">
            <div>
              <h3 class="kp-section-title">四平台原生图标库对照矩阵（Native Iconography Matrix）</h3>
              <p class="kp-section-desc">每个平台使用自带官方图标体系与对应笔画/圆角/分层特征，切换顶部平台时全站图标同步切换。点击任意单元格可复制对应原生 SDK 调用。</p>
            </div>
            <div class="kp-search-wrap" style="max-width:260px;">
              <span class="kp-search-icon">${icon('search', 16)}</span>
              <input class="kp-input" type="search" placeholder="筛选图标名称或官方符号" aria-label="筛选原生图标" value="${state.iconQuery || ''}" data-input="iconQuery" />
            </div>
          </div>
          <div class="kp-table-wrap">
            <table class="kp-table">
              <thead>
                <tr>
                  <th>语义图标</th>
                  <th>Android / Web · Material Symbols</th>
                  <th>Apple · SF Symbols 6</th>
                  <th>Windows · Segoe Fluent</th>
                  <th>HarmonyOS · HMSymbol 2.1</th>
                </tr>
              </thead>
              <tbody>
                ${Object.entries(window.KP_ICONS.NATIVE_MAP)
                  .filter(([k, v]) => {
                    const q = (state.iconQuery || '').trim().toLowerCase();
                    if (!q) return true;
                    return `${k} ${v.label} ${v.mdui3.symbol} ${v.apple.symbol} ${v.fluent.symbol} ${v.harmony.symbol}`
                      .toLowerCase()
                      .includes(q);
                  })
                  .slice(0, 18)
                  .map(
                    ([key, item]) => `
                      <tr>
                        <td>
                          <strong style="display:block;">${item.label}</strong>
                          <span class="kp-mono kp-section-desc">${key}</span>
                        </td>
                        ${['mdui3', 'apple', 'fluent', 'harmony']
                          .map((pid) => {
                            const info = item[pid];
                            return `
                              <td>
                                <button type="button" class="kp-btn kp-btn-ghost kp-btn-sm" style="justify-content:flex-start;padding:4px 8px;text-align:left;min-height:40px;" data-action="copy-text" data-text="${encodeURIComponent(info.api)}" title="复制 ${info.api}">
                                  ${icon(key, 19, { platform: pid, filled: pid === state.platform })}
                                  <span style="display:flex;flex-direction:column;line-height:1.25;">
                                    <span class="kp-mono" style="font-size:12px;color:var(--kp-text);">${info.symbol}</span>
                                    ${info.glyph ? `<span class="kp-mono kp-section-desc" style="font-size:11px;">\\u${info.glyph}</span>` : ''}
                                  </span>
                                </button>
                              </td>`;
                          })
                          .join('')}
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

  return { renderFoundations, renderComponents, renderEngineering };
})();
