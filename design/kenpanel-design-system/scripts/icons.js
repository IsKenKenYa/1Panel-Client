/* 四平台原生图标引擎：
 * - mdui3   : Material Symbols Rounded (Flutter Symbols.* / Icons.*)
 * - apple   : SF Symbols 6 (SwiftUI Image(systemName:))
 * - fluent  : Fluent UI System Icons / Segoe Fluent Icons (WinUI 3 FontIcon / SymbolIcon)
 * - harmony : HarmonyOS Symbol / HMSymbol (ArkUI SymbolGlyph($r('sys.symbol.*')))
 *
 * 所有平台均内置按各自官方设计语言独立构建的 24px 矢量路径（零外部 CDN 依赖、零 Emoji），
 * 并在切换平台与激活态时自动切换轮廓风格、线宽、圆角曲率与实心/分层变体。
 */
window.KP_ICONS = (() => {
  const SYSTEMS = {
    mdui3: {
      id: 'material-symbols',
      name: 'Material Symbols Rounded',
      sdk: 'Flutter / Android · Symbols.*_rounded',
      strokeWidth: 1.85,
      linecap: 'round',
      linejoin: 'round',
    },
    apple: {
      id: 'sf-symbols',
      name: 'SF Symbols 6',
      sdk: 'SwiftUI · Image(systemName:)',
      strokeWidth: 1.55,
      linecap: 'round',
      linejoin: 'round',
    },
    fluent: {
      id: 'fluent-icons',
      name: 'Segoe Fluent / Fluent System Icons',
      sdk: 'WinUI 3 · FontIcon / SymbolIcon',
      strokeWidth: 1.5,
      linecap: 'square',
      linejoin: 'miter',
    },
    harmony: {
      id: 'hm-symbol',
      name: 'HarmonyOS Symbol (HMSymbol 2.1)',
      sdk: 'ArkUI · SymbolGlyph($r("sys.symbol.*"))',
      strokeWidth: 1.8,
      linecap: 'round',
      linejoin: 'round',
    },
  };

  /* 语义图标 -> 四平台官方原生符号名与 SDK 调用元数据
   * HarmonyOS 符号名全部校对于本地官方字典 hmsymbol-map.json (v2.1)
   */
  const NATIVE_MAP = {
    palette: {
      label: '主题与令牌',
      mdui3: { symbol: 'palette', api: 'Symbols.palette_rounded' },
      apple: { symbol: 'paintpalette', api: 'Image(systemName: "paintpalette")' },
      fluent: { symbol: 'ColorRegular', glyph: 'E790', api: 'FontIcon(Glyph="\\uE790")' },
      harmony: { symbol: 'paintbrush', api: "SymbolGlyph($r('sys.symbol.paintbrush'))" },
    },
    layers: {
      label: '组件与层次',
      mdui3: { symbol: 'layers', api: 'Symbols.layers_rounded' },
      apple: { symbol: 'square.3.layers.3d', api: 'Image(systemName: "square.3.layers.3d")' },
      fluent: { symbol: 'LayerRegular', glyph: 'E81E', api: 'FontIcon(Glyph="\\uE81E")' },
      harmony: { symbol: 'square_fill_grid_2x2', api: "SymbolGlyph($r('sys.symbol.square_fill_grid_2x2'))" },
    },
    code: {
      label: '工程映射',
      mdui3: { symbol: 'code', api: 'Symbols.code_rounded' },
      apple: { symbol: 'chevron.left.forwardslash.chevron.right', api: 'Image(systemName: "chevron.left.forwardslash.chevron.right")' },
      fluent: { symbol: 'CodeRegular', glyph: 'E943', api: 'FontIcon(Glyph="\\uE943")' },
      harmony: { symbol: 'doc_plaintext', api: "SymbolGlyph($r('sys.symbol.doc_plaintext'))" },
    },
    server: {
      label: '服务器集群',
      mdui3: { symbol: 'dns', api: 'Symbols.dns_rounded' },
      apple: { symbol: 'server.rack', api: 'Image(systemName: "server.rack")' },
      fluent: { symbol: 'ServerRegular', glyph: 'E968', api: 'FontIcon(Glyph="\\uE968")' },
      harmony: { symbol: 'externaldrive', api: "SymbolGlyph($r('sys.symbol.externaldrive'))" },
    },
    gauge: {
      label: '概览仪表板',
      mdui3: { symbol: 'speed', api: 'Symbols.speed_rounded' },
      apple: { symbol: 'gauge.with.dots.needle.67percent', api: 'Image(systemName: "gauge.with.dots.needle.67percent")' },
      fluent: { symbol: 'GaugeRegular', glyph: 'EC4A', api: 'FontIcon(Glyph="\\uEC4A")' },
      harmony: { symbol: 'stopwatch_2', api: "SymbolGlyph($r('sys.symbol.stopwatch_2'))" },
    },
    box: {
      label: '容器管理',
      mdui3: { symbol: 'deployed_code', api: 'Symbols.deployed_code_rounded' },
      apple: { symbol: 'shippingbox', api: 'Image(systemName: "shippingbox")' },
      fluent: { symbol: 'BoxRegular', glyph: 'E7B8', api: 'FontIcon(Glyph="\\uE7B8")' },
      harmony: { symbol: 'square_grid_2x2', api: "SymbolGlyph($r('sys.symbol.square_grid_2x2'))" },
    },
    folder: {
      label: '文件管理',
      mdui3: { symbol: 'folder', api: 'Symbols.folder_rounded' },
      apple: { symbol: 'folder', api: 'Image(systemName: "folder")' },
      fluent: { symbol: 'FolderRegular', glyph: 'E8B7', api: 'FontIcon(Glyph="\\uE8B7")' },
      harmony: { symbol: 'folder', api: "SymbolGlyph($r('sys.symbol.folder'))" },
    },
    file: {
      label: '配置文件',
      mdui3: { symbol: 'description', api: 'Symbols.description_rounded' },
      apple: { symbol: 'doc.text', api: 'Image(systemName: "doc.text")' },
      fluent: { symbol: 'DocumentRegular', glyph: 'E8A5', api: 'FontIcon(Glyph="\\uE8A5")' },
      harmony: { symbol: 'doc_text', api: "SymbolGlyph($r('sys.symbol.doc_text'))" },
    },
    globe: {
      label: '网站与域名',
      mdui3: { symbol: 'language', api: 'Symbols.language_rounded' },
      apple: { symbol: 'globe', api: 'Image(systemName: "globe")' },
      fluent: { symbol: 'GlobeRegular', glyph: 'E774', api: 'FontIcon(Glyph="\\uE774")' },
      harmony: { symbol: 'worldclock', api: "SymbolGlyph($r('sys.symbol.worldclock'))" },
    },
    store: {
      label: '应用商店',
      mdui3: { symbol: 'storefront', api: 'Symbols.storefront_rounded' },
      apple: { symbol: 'bag', api: 'Image(systemName: "bag")' },
      fluent: { symbol: 'ShoppingBagRegular', glyph: 'E7BF', api: 'FontIcon(Glyph="\\uE7BF")' },
      harmony: { symbol: 'house', api: "SymbolGlyph($r('sys.symbol.house'))" },
    },
    database: {
      label: '数据库',
      mdui3: { symbol: 'database', api: 'Symbols.database_rounded' },
      apple: { symbol: 'cylinder.split.1x2', api: 'Image(systemName: "cylinder.split.1x2")' },
      fluent: { symbol: 'DatabaseRegular', glyph: 'E9F5', api: 'FontIcon(Glyph="\\uE9F5")' },
      harmony: { symbol: 'externaldrive_fill', api: "SymbolGlyph($r('sys.symbol.externaldrive_fill'))" },
    },
    sparkles: {
      label: 'AI / Ollama',
      mdui3: { symbol: 'auto_awesome', api: 'Symbols.auto_awesome_rounded' },
      apple: { symbol: 'sparkles', api: 'Image(systemName: "sparkles")' },
      fluent: { symbol: 'SparkleRegular', glyph: 'E734', api: 'FontIcon(Glyph="\\uE734")' },
      harmony: { symbol: 'star', api: "SymbolGlyph($r('sys.symbol.star'))" },
    },
    terminal: {
      label: '终端模拟器',
      mdui3: { symbol: 'terminal', api: 'Symbols.terminal_rounded' },
      apple: { symbol: 'apple.terminal', api: 'Image(systemName: "apple.terminal")' },
      fluent: { symbol: 'WindowConsoleRegular', glyph: 'E756', api: 'FontIcon(Glyph="\\uE756")' },
      harmony: { symbol: 'keyboard_square', api: "SymbolGlyph($r('sys.symbol.keyboard_square'))" },
    },
    shield: {
      label: '防火墙安全',
      mdui3: { symbol: 'shield', api: 'Symbols.shield_rounded' },
      apple: { symbol: 'checkmark.shield', api: 'Image(systemName: "checkmark.shield")' },
      fluent: { symbol: 'ShieldCheckmarkRegular', glyph: 'EA18', api: 'FontIcon(Glyph="\\uEA18")' },
      harmony: { symbol: 'checkmark_shield', api: "SymbolGlyph($r('sys.symbol.checkmark_shield'))" },
    },
    activity: {
      label: '进程与日志',
      mdui3: { symbol: 'monitoring', api: 'Symbols.monitoring_rounded' },
      apple: { symbol: 'waveform.path.ecg', api: 'Image(systemName: "waveform.path.ecg")' },
      fluent: { symbol: 'PulseRegular', glyph: 'E9D9', api: 'FontIcon(Glyph="\\uE9D9")' },
      harmony: { symbol: 'dot_radiowaves_left_and_right', api: "SymbolGlyph($r('sys.symbol.dot_radiowaves_left_and_right'))" },
    },
    settings: {
      label: '系统设置',
      mdui3: { symbol: 'settings', api: 'Symbols.settings_rounded' },
      apple: { symbol: 'gearshape', api: 'Image(systemName: "gearshape")' },
      fluent: { symbol: 'SettingsRegular', glyph: 'E713', api: 'FontIcon(Glyph="\\uE713")' },
      harmony: { symbol: 'gearshape', api: "SymbolGlyph($r('sys.symbol.gearshape'))" },
    },
    search: {
      label: '搜索',
      mdui3: { symbol: 'search', api: 'Symbols.search_rounded' },
      apple: { symbol: 'magnifyingglass', api: 'Image(systemName: "magnifyingglass")' },
      fluent: { symbol: 'SearchRegular', glyph: 'E721', api: 'FontIcon(Glyph="\\uE721")' },
      harmony: { symbol: 'magnifyingglass', api: "SymbolGlyph($r('sys.symbol.magnifyingglass'))" },
    },
    plus: {
      label: '新建',
      mdui3: { symbol: 'add', api: 'Symbols.add_rounded' },
      apple: { symbol: 'plus', api: 'Image(systemName: "plus")' },
      fluent: { symbol: 'AddRegular', glyph: 'E710', api: 'FontIcon(Glyph="\\uE710")' },
      harmony: { symbol: 'plus', api: "SymbolGlyph($r('sys.symbol.plus'))" },
    },
    refresh: {
      label: '刷新',
      mdui3: { symbol: 'refresh', api: 'Symbols.refresh_rounded' },
      apple: { symbol: 'arrow.clockwise', api: 'Image(systemName: "arrow.clockwise")' },
      fluent: { symbol: 'ArrowClockwiseRegular', glyph: 'E72C', api: 'FontIcon(Glyph="\\uE72C")' },
      harmony: { symbol: 'arrow_clockwise', api: "SymbolGlyph($r('sys.symbol.arrow_clockwise'))" },
    },
    trash: {
      label: '删除',
      mdui3: { symbol: 'delete', api: 'Symbols.delete_rounded' },
      apple: { symbol: 'trash', api: 'Image(systemName: "trash")' },
      fluent: { symbol: 'DeleteRegular', glyph: 'E74D', api: 'FontIcon(Glyph="\\uE74D")' },
      harmony: { symbol: 'trash', api: "SymbolGlyph($r('sys.symbol.trash'))" },
    },
    lock: {
      label: '安全锁 / TLS',
      mdui3: { symbol: 'lock', api: 'Symbols.lock_rounded' },
      apple: { symbol: 'lock', api: 'Image(systemName: "lock")' },
      fluent: { symbol: 'LockClosedRegular', glyph: 'E72E', api: 'FontIcon(Glyph="\\uE72E")' },
      harmony: { symbol: 'lock', api: "SymbolGlyph($r('sys.symbol.lock'))" },
    },
    unlock: {
      label: '未加密',
      mdui3: { symbol: 'lock_open', api: 'Symbols.lock_open_rounded' },
      apple: { symbol: 'lock.open', api: 'Image(systemName: "lock.open")' },
      fluent: { symbol: 'LockOpenRegular', glyph: 'E785', api: 'FontIcon(Glyph="\\uE785")' },
      harmony: { symbol: 'key_shield', api: "SymbolGlyph($r('sys.symbol.key_shield'))" },
    },
    upload: {
      label: '上传',
      mdui3: { symbol: 'upload', api: 'Symbols.upload_rounded' },
      apple: { symbol: 'square.and.arrow.up', api: 'Image(systemName: "square.and.arrow.up")' },
      fluent: { symbol: 'ArrowUploadRegular', glyph: 'E898', api: 'FontIcon(Glyph="\\uE898")' },
      harmony: { symbol: 'arrow_up_to_line', api: "SymbolGlyph($r('sys.symbol.arrow_up_to_line'))" },
    },
    download: {
      label: '下载',
      mdui3: { symbol: 'download', api: 'Symbols.download_rounded' },
      apple: { symbol: 'arrow.down.circle', api: 'Image(systemName: "arrow.down.circle")' },
      fluent: { symbol: 'ArrowDownloadRegular', glyph: 'E896', api: 'FontIcon(Glyph="\\uE896")' },
      harmony: { symbol: 'arrow_down_circle', api: "SymbolGlyph($r('sys.symbol.arrow_down_circle'))" },
    },
    alert: {
      label: '警告提示',
      mdui3: { symbol: 'warning', api: 'Symbols.warning_rounded' },
      apple: { symbol: 'exclamationmark.triangle', api: 'Image(systemName: "exclamationmark.triangle")' },
      fluent: { symbol: 'WarningRegular', glyph: 'E7BA', api: 'FontIcon(Glyph="\\uE7BA")' },
      harmony: { symbol: 'exclamationmark_triangle_fill', api: "SymbolGlyph($r('sys.symbol.exclamationmark_triangle_fill'))" },
    },
    info: {
      label: '信息提示',
      mdui3: { symbol: 'info', api: 'Symbols.info_rounded' },
      apple: { symbol: 'info.circle', api: 'Image(systemName: "info.circle")' },
      fluent: { symbol: 'InfoRegular', glyph: 'E946', api: 'FontIcon(Glyph="\\uE946")' },
      harmony: { symbol: 'info_circle', api: "SymbolGlyph($r('sys.symbol.info_circle'))" },
    },
    check: {
      label: '确认 / 通过',
      mdui3: { symbol: 'check', api: 'Symbols.check_rounded' },
      apple: { symbol: 'checkmark', api: 'Image(systemName: "checkmark")' },
      fluent: { symbol: 'CheckmarkRegular', glyph: 'E73E', api: 'FontIcon(Glyph="\\uE73E")' },
      harmony: { symbol: 'checkmark', api: "SymbolGlyph($r('sys.symbol.checkmark'))" },
    },
    close: {
      label: '关闭',
      mdui3: { symbol: 'close', api: 'Symbols.close_rounded' },
      apple: { symbol: 'xmark', api: 'Image(systemName: "xmark")' },
      fluent: { symbol: 'DismissRegular', glyph: 'E711', api: 'FontIcon(Glyph="\\uE711")' },
      harmony: { symbol: 'xmark', api: "SymbolGlyph($r('sys.symbol.xmark'))" },
    },
    copy: {
      label: '复制',
      mdui3: { symbol: 'content_copy', api: 'Symbols.content_copy_rounded' },
      apple: { symbol: 'doc.on.doc', api: 'Image(systemName: "doc.on.doc")' },
      fluent: { symbol: 'CopyRegular', glyph: 'E8C8', api: 'FontIcon(Glyph="\\uE8C8")' },
      harmony: { symbol: 'text_clipboard', api: "SymbolGlyph($r('sys.symbol.text_clipboard'))" },
    },
    archive: {
      label: '备份归档',
      mdui3: { symbol: 'inventory_2', api: 'Symbols.inventory_2_rounded' },
      apple: { symbol: 'archivebox', api: 'Image(systemName: "archivebox")' },
      fluent: { symbol: 'ArchiveRegular', glyph: 'E7B8', api: 'FontIcon(Glyph="\\uE7B8")' },
      harmony: { symbol: 'icloud', api: "SymbolGlyph($r('sys.symbol.icloud'))" },
    },
    accessibility: {
      label: '无障碍与动效',
      mdui3: { symbol: 'accessibility_new', api: 'Symbols.accessibility_new_rounded' },
      apple: { symbol: 'figure.arms.open', api: 'Image(systemName: "figure.arms.open")' },
      fluent: { symbol: 'AccessibilityRegular', glyph: 'E776', api: 'FontIcon(Glyph="\\uE776")' },
      harmony: { symbol: 'figure_arms_open', api: "SymbolGlyph($r('sys.symbol.figure_arms_open'))" },
    },
    sun: {
      label: '浅色模式',
      mdui3: { symbol: 'light_mode', api: 'Symbols.light_mode_rounded' },
      apple: { symbol: 'sun.max', api: 'Image(systemName: "sun.max")' },
      fluent: { symbol: 'WeatherSunnyRegular', glyph: 'E706', api: 'FontIcon(Glyph="\\uE706")' },
      harmony: { symbol: 'sun_max', api: "SymbolGlyph($r('sys.symbol.sun_max'))" },
    },
    moon: {
      label: '深色模式',
      mdui3: { symbol: 'dark_mode', api: 'Symbols.dark_mode_rounded' },
      apple: { symbol: 'moon', api: 'Image(systemName: "moon")' },
      fluent: { symbol: 'WeatherMoonRegular', glyph: 'E708', api: 'FontIcon(Glyph="\\uE708")' },
      harmony: { symbol: 'moon_fill', api: "SymbolGlyph($r('sys.symbol.moon_fill'))" },
    },
    monitor: {
      label: '桌面端',
      mdui3: { symbol: 'desktop_windows', api: 'Symbols.desktop_windows_rounded' },
      apple: { symbol: 'macbook', api: 'Image(systemName: "macbook")' },
      fluent: { symbol: 'DesktopRegular', glyph: 'E7F4', api: 'FontIcon(Glyph="\\uE7F4")' },
      harmony: { symbol: 'full_screen_fill', api: "SymbolGlyph($r('sys.symbol.full_screen_fill'))" },
    },
    tablet: {
      label: '平板端',
      mdui3: { symbol: 'tablet_mac', api: 'Symbols.tablet_mac_rounded' },
      apple: { symbol: 'ipad', api: 'Image(systemName: "ipad")' },
      fluent: { symbol: 'TabletRegular', glyph: 'E70A', api: 'FontIcon(Glyph="\\uE70A")' },
      harmony: { symbol: 'rectangle', api: "SymbolGlyph($r('sys.symbol.rectangle'))" },
    },
    smartphone: {
      label: '手机端',
      mdui3: { symbol: 'smartphone', api: 'Symbols.smartphone_rounded' },
      apple: { symbol: 'iphone', api: 'Image(systemName: "iphone")' },
      fluent: { symbol: 'PhoneRegular', glyph: 'E8EA', api: 'FontIcon(Glyph="\\uE8EA")' },
      harmony: { symbol: 'mobiledata', api: "SymbolGlyph($r('sys.symbol.mobiledata'))" },
    },
    menu: {
      label: '更多菜单',
      mdui3: { symbol: 'menu', api: 'Symbols.menu_rounded' },
      apple: { symbol: 'line.3.horizontal', api: 'Image(systemName: "line.3.horizontal")' },
      fluent: { symbol: 'NavigationRegular', glyph: 'E700', api: 'FontIcon(Glyph="\\uE700")' },
      harmony: { symbol: 'more', api: "SymbolGlyph($r('sys.symbol.more'))" },
    },
    list: {
      label: '列表视图',
      mdui3: { symbol: 'view_list', api: 'Symbols.view_list_rounded' },
      apple: { symbol: 'list.bullet', api: 'Image(systemName: "list.bullet")' },
      fluent: { symbol: 'TextBulletListRegular', glyph: 'E8FD', api: 'FontIcon(Glyph="\\uE8FD")' },
      harmony: { symbol: 'list_bullet', api: "SymbolGlyph($r('sys.symbol.list_bullet'))" },
    },
    grid: {
      label: '网格视图',
      mdui3: { symbol: 'grid_view', api: 'Symbols.grid_view_rounded' },
      apple: { symbol: 'square.grid.2x2', api: 'Image(systemName: "square.grid.2x2")' },
      fluent: { symbol: 'GridRegular', glyph: 'F0E2', api: 'FontIcon(Glyph="\\uF0E2")' },
      harmony: { symbol: 'grid', api: "SymbolGlyph($r('sys.symbol.grid'))" },
    },
    chevronDown: {
      label: '展开下拉',
      mdui3: { symbol: 'expand_more', api: 'Symbols.expand_more_rounded' },
      apple: { symbol: 'chevron.down', api: 'Image(systemName: "chevron.down")' },
      fluent: { symbol: 'ChevronDownRegular', glyph: 'E70D', api: 'FontIcon(Glyph="\\uE70D")' },
      harmony: { symbol: 'chevron_down', api: "SymbolGlyph($r('sys.symbol.chevron_down'))" },
    },
    cpu: {
      label: '处理器',
      mdui3: { symbol: 'memory', api: 'Symbols.memory_rounded' },
      apple: { symbol: 'cpu', api: 'Image(systemName: "cpu")' },
      fluent: { symbol: 'DeveloperBoardRegular', glyph: 'E950', api: 'FontIcon(Glyph="\\uE950")' },
      harmony: { symbol: 'hd_square_fill', api: "SymbolGlyph($r('sys.symbol.hd_square_fill'))" },
    },
    hardDrive: {
      label: '存储磁盘',
      mdui3: { symbol: 'hard_drive', api: 'Symbols.hard_drive_rounded' },
      apple: { symbol: 'internaldrive', api: 'Image(systemName: "internaldrive")' },
      fluent: { symbol: 'HardDriveRegular', glyph: 'EDA2', api: 'FontIcon(Glyph="\\uEDA2")' },
      harmony: { symbol: 'externaldrive', api: "SymbolGlyph($r('sys.symbol.externaldrive'))" },
    },
    network: {
      label: '网络吞吐',
      mdui3: { symbol: 'lan', api: 'Symbols.lan_rounded' },
      apple: { symbol: 'network', api: 'Image(systemName: "network")' },
      fluent: { symbol: 'EthernetRegular', glyph: 'E839', api: 'FontIcon(Glyph="\\uE839")' },
      harmony: { symbol: 'wifi', api: "SymbolGlyph($r('sys.symbol.wifi'))" },
    },
  };

  /* 四平台差异化原生构图生成器：
   * 关键差异体现在各平台标志性符号形态（如 server.rack vs dns vs ServerRegular vs externaldrive；
   * apple.terminal vs terminal vs WindowConsoleRegular；checkmark.shield vs shield；
   * Apple Hierarchical 填充层次、Windows 锐角几何、MDUI3 Rounded 柔和圆角、HarmonyOS 连续曲率）。
   */
  function getGlyphPaths(name, platform, filled) {
    const f = filled ? 'fill="currentColor" fill-opacity="0.18"' : 'fill="none"';
    const sfSub = filled ? 'fill="currentColor" fill-opacity="0.22"' : 'fill="currentColor" fill-opacity="0.10"';
    const rx = platform === 'fluent' ? '1.5' : platform === 'harmony' ? '3.5' : '2.5';

    switch (name) {
      case 'server':
        if (platform === 'apple') {
          return `<rect x="3" y="3.5" width="18" height="5" rx="1.6" ${sfSub}/><rect x="3" y="9.5" width="18" height="5" rx="1.6" ${sfSub}/><rect x="3" y="15.5" width="18" height="5" rx="1.6" ${sfSub}/><circle cx="6.5" cy="6" r="0.8" fill="currentColor"/><circle cx="6.5" cy="12" r="0.8" fill="currentColor"/><circle cx="6.5" cy="18" r="0.8" fill="currentColor"/>`;
        }
        if (platform === 'fluent') {
          return `<rect x="4" y="2.5" width="16" height="19" rx="1.5" ${f}/><line x1="8" y1="7" x2="16" y2="7"/><line x1="8" y1="11" x2="16" y2="11"/><circle cx="12" cy="17" r="1.2" fill="currentColor"/>`;
        }
        if (platform === 'harmony') {
          return `<rect x="3" y="4" width="18" height="16" rx="4" ${f}/><line x1="3.5" y1="13.5" x2="20.5" y2="13.5"/><circle cx="16.5" cy="16.8" r="1.1" fill="currentColor"/><line x1="7" y1="16.8" x2="11" y2="16.8"/>`;
        }
        return `<rect x="3" y="3.5" width="18" height="7" rx="2.2" ${f}/><rect x="3" y="13.5" width="18" height="7" rx="2.2" ${f}/><circle cx="7" cy="7" r="1.1" fill="currentColor"/><circle cx="7" cy="17" r="1.1" fill="currentColor"/>`;

      case 'gauge':
        if (platform === 'apple') {
          return `<path d="M4.2 18.5a9.5 9.5 0 1 1 15.6 0" ${sfSub}/><circle cx="12" cy="14" r="1.8" fill="currentColor"/><path d="M12 14l4.5-4.8"/><circle cx="6.5" cy="12" r="0.6" fill="currentColor"/><circle cx="8.5" cy="7.5" r="0.6" fill="currentColor"/><circle cx="12" cy="6.2" r="0.6" fill="currentColor"/><circle cx="15.5" cy="7.5" r="0.6" fill="currentColor"/>`;
        }
        if (platform === 'fluent') {
          return `<circle cx="12" cy="12" r="9" ${f}/><path d="M12 12l4-4"/><line x1="12" y1="5.5" x2="12" y2="7"/><line x1="5.5" y1="12" x2="7" y2="12"/><line x1="17" y1="12" x2="18.5" y2="12"/>`;
        }
        if (platform === 'harmony') {
          return `<circle cx="12" cy="13" r="8" ${f}/><path d="M9.5 3h5"/><path d="M12 13l3.2-3.2"/><path d="M12 5v2"/>`;
        }
        return `<path d="M3.6 18.5a9.5 9.5 0 1 1 16.8 0"/><path d="M12 14.5l4.4-4.4"/><circle cx="12" cy="14.5" r="1.5" fill="currentColor"/>`;

      case 'box':
        if (platform === 'apple') {
          return `<path d="M20.5 7.5 12 3 3.5 7.5v9L12 21l8.5-4.5v-9Z" ${sfSub}/><path d="M3.5 7.5 12 12l8.5-4.5"/><path d="M12 12v9"/><path d="M7.8 5.2 16.2 9.8"/>`;
        }
        if (platform === 'fluent') {
          return `<polygon points="12 2.5 21 7 21 17 12 21.5 3 17 3 7 12 2.5" ${f}/><polyline points="3 7 12 11.5 21 7"/><line x1="12" y1="11.5" x2="12" y2="21.5"/>`;
        }
        if (platform === 'harmony') {
          return `<rect x="3.5" y="3.5" width="7" height="7" rx="2.4" ${f}/><rect x="13.5" y="3.5" width="7" height="7" rx="2.4" ${f}/><rect x="3.5" y="13.5" width="7" height="7" rx="2.4" ${f}/><rect x="13.5" y="13.5" width="7" height="7" rx="2.4" ${f}/>`;
        }
        return `<path d="M20.5 8a2 2 0 0 0-1-1.7L13 2.8a2 2 0 0 0-2 0L4.5 6.3a2 2 0 0 0-1 1.7v8a2 2 0 0 0 1 1.7l6.5 3.5a2 2 0 0 0 2 0l6.5-3.5a2 2 0 0 0 1-1.7V8Z" ${f}/><path d="M3.8 7.2 12 12l8.2-4.8M12 21.5V12"/>`;

      case 'folder':
        if (platform === 'fluent') {
          return `<path d="M2.5 5.5A1.5 1.5 0 0 1 4 4h5.2l2 2H20a1.5 1.5 0 0 1 1.5 1.5v11A1.5 1.5 0 0 1 20 20H4a1.5 1.5 0 0 1-1.5-1.5v-13Z" ${f}/>`;
        }
        if (platform === 'apple') {
          return `<path d="M3 6.8A2.3 2.3 0 0 1 5.3 4.5h3.8c.7 0 1.4.35 1.8.95l.8 1.05H18.7A2.3 2.3 0 0 1 21 8.8v8.9a2.3 2.3 0 0 1-2.3 2.3H5.3A2.3 2.3 0 0 1 3 17.7V6.8Z" ${sfSub}/><line x1="3.5" y1="9.2" x2="20.5" y2="9.2"/>`;
        }
        if (platform === 'harmony') {
          return `<path d="M3 7.5A3 3 0 0 1 6 4.5h3.4a2 2 0 0 1 1.6.8l1 1.2H18a3 3 0 0 1 3 3v7.5a3 3 0 0 1-3 3H6a3 3 0 0 1-3-3v-9.5Z" ${f}/>`;
        }
        return `<path d="M3 6a2 2 0 0 1 2-2h4.6l2 2H19a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6Z" ${f}/>`;

      case 'terminal':
        if (platform === 'apple') {
          return `<rect x="2.5" y="4" width="19" height="16" rx="3.2" ${sfSub}/><path d="m7.5 9.5 3 2.5-3 2.5"/><line x1="12.5" y1="14.5" x2="16.5" y2="14.5"/>`;
        }
        if (platform === 'fluent') {
          return `<rect x="2.5" y="4" width="19" height="16" rx="1.5" ${f}/><line x1="2.5" y1="8" x2="21.5" y2="8"/><polyline points="6.5 11.5 9.5 14 6.5 16.5"/><line x1="11.5" y1="16.5" x2="16.5" y2="16.5"/>`;
        }
        if (platform === 'harmony') {
          return `<rect x="3" y="4.5" width="18" height="15" rx="3.5" ${f}/><path d="m7.5 10 2.5 2-2.5 2"/><line x1="12" y1="14" x2="16.5" y2="14"/>`;
        }
        return `<polyline points="4 17 10 11 4 5"/><line x1="12" y1="19" x2="20" y2="19"/>`;

      case 'shield':
        if (platform === 'apple' || platform === 'fluent' || platform === 'harmony') {
          const fillAttr = platform === 'apple' ? sfSub : f;
          return `<path d="M12 2.5 19.5 5.5v5.8c0 4.9-3.2 8.7-7.5 10.2-4.3-1.5-7.5-5.3-7.5-10.2V5.5L12 2.5Z" ${fillAttr}/><path d="m9 12 2 2 4-4"/>`;
        }
        return `<path d="M12 2.5 19.5 5.5v5.8c0 4.9-3.2 8.7-7.5 10.2-4.3-1.5-7.5-5.3-7.5-10.2V5.5L12 2.5Z" ${f}/>`;

      case 'settings':
        if (platform === 'apple' || platform === 'harmony') {
          const fillAttr = platform === 'apple' ? sfSub : f;
          return `<circle cx="12" cy="12" r="3.2" ${fillAttr}/><path d="M12 2.8v2.1M12 19.1v2.1M4.8 7.4l1.8 1.1M17.4 15.5l1.8 1.1M4.8 16.6l1.8-1.1M17.4 8.5l1.8-1.1"/><circle cx="12" cy="12" r="6.8" stroke-dasharray="3.2 2.1"/>`;
        }
        if (platform === 'fluent') {
          return `<circle cx="12" cy="12" r="3" ${f}/><path d="M10.4 3h3.2l.6 2.3a6.9 6.9 0 0 1 1.7 1l2.2-.8 1.6 2.8-1.7 1.6a6.9 6.9 0 0 1 0 2.2l1.7 1.6-1.6 2.8-2.2-.8a6.9 6.9 0 0 1-1.7 1L13.6 21h-3.2l-.6-2.3a6.9 6.9 0 0 1-1.7-1l-2.2.8-1.6-2.8 1.7-1.6a6.9 6.9 0 0 1 0-2.2L4.3 8.3l1.6-2.8 2.2.8a6.9 6.9 0 0 1 1.7-1L10.4 3Z" ${f}/>`;
        }
        return `<circle cx="12" cy="12" r="3.1" ${f}/><path d="M19.4 15a1.6 1.6 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.6 1.6 0 0 0-1.8-.3 1.6 1.6 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.6 1.6 0 0 0-1-1.5 1.6 1.6 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.6 1.6 0 0 0 .3-1.8 1.6 1.6 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.6 1.6 0 0 0 1.5-1 1.6 1.6 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.6 1.6 0 0 0 1.8.3H9a1.6 1.6 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.6 1.6 0 0 0 1 1.5 1.6 1.6 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.6 1.6 0 0 0-.3 1.8V9a1.6 1.6 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.6 1.6 0 0 0-1.5 1Z"/>`;

      case 'store':
        if (platform === 'apple' || platform === 'fluent') {
          const fillAttr = platform === 'apple' ? sfSub : f;
          return `<path d="M5 8h14l-1 12.5a1.5 1.5 0 0 1-1.5 1.5h-9A1.5 1.5 0 0 1 6 20.5L5 8Z" ${fillAttr}/><path d="M8.5 8V6.2a3.5 3.5 0 0 1 7 0V8"/>`;
        }
        if (platform === 'harmony') {
          return `<path d="M4 10.5 12 4l8 6.5V19a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-8.5Z" ${f}/><path d="M9.5 21v-6h5v6"/>`;
        }
        return `<path d="m3 7 1.8-3.8A1.5 1.5 0 0 1 6.2 2.5h11.6a1.5 1.5 0 0 1 1.4.7L21 7" /><path d="M4.5 11v9.5a1 1 0 0 0 1 1h13a1 1 0 0 0 1-1V11" ${f}/><path d="M3 7h18v2.2a2 2 0 0 1-2 2 2 2 0 0 1-2-2 2 2 0 0 1-2 2 2 2 0 0 1-2-2 2 2 0 0 1-2 2 2 2 0 0 1-2-2 2 2 0 0 1-2 2 2 2 0 0 1-2-2V7Z"/>`;

      case 'sparkles':
        if (platform === 'apple') {
          return `<path d="M10.5 3.5 12 8.2l4.7 1.5-4.7 1.5-1.5 4.7-1.5-4.7-4.7-1.5 4.7-1.5 1.5-4.7Z" ${sfSub}/><path d="m17.8 14.5.7 2.2 2.2.7-2.2.7-.7 2.2-.7-2.2-2.2-.7 2.2-.7.7-2.2Z" fill="currentColor"/>`;
        }
        if (platform === 'harmony') {
          return `<path d="m12 3 2.6 5.6 6.1.8-4.5 4.2 1.1 6.1L12 16.7 6.7 19.7l1.1-6.1-4.5-4.2 6.1-.8L12 3Z" ${f}/>`;
        }
        return `<path d="m12 3-1.9 5.8a2 2 0 0 1-1.3 1.3L3 12l5.8 1.9a2 2 0 0 1 1.3 1.3L12 21l1.9-5.8a2 2 0 0 1 1.3-1.3L21 12l-5.8-1.9a2 2 0 0 1-1.3-1.3Z" ${f}/>`;

      case 'palette':
        if (platform === 'harmony') {
          return `<path d="M18.5 3.5a2.1 2.1 0 0 1 2 2L11 15l-4 1 1-4 9.5-9.5a2.1 2.1 0 0 1 1 1Z" ${f}/><path d="M4.5 19.5c1.5 0 3-.8 3.5-2.2.3-.9-.4-1.8-1.3-1.8-1.4 0-2.2 1.4-2.2 4Z" fill="currentColor"/>`;
        }
        return `<path d="M12 2.5C6.8 2.5 2.5 6.8 2.5 12s4.3 9.5 9.5 9.5c1 0 1.6-.7 1.6-1.5 0-.4-.1-.7-.4-1-.2-.2-.4-.6-.4-1 0-.8.7-1.5 1.5-1.5H16c3 0 5.5-2.5 5.5-5.5 0-4.7-4.2-8.5-9.5-8.5Z" ${platform === 'apple' ? sfSub : f}/><circle cx="8" cy="11" r="1" fill="currentColor"/><circle cx="10.5" cy="7.5" r="1" fill="currentColor"/><circle cx="15" cy="7.8" r="1" fill="currentColor"/><circle cx="17.2" cy="11.5" r="1" fill="currentColor"/>`;

      case 'layers':
        if (platform === 'harmony') {
          return `<rect x="3.5" y="3.5" width="7.2" height="7.2" rx="2.4" fill="currentColor" fill-opacity="0.22"/><rect x="13.3" y="3.5" width="7.2" height="7.2" rx="2.4" ${f}/><rect x="3.5" y="13.3" width="7.2" height="7.2" rx="2.4" ${f}/><rect x="13.3" y="13.3" width="7.2" height="7.2" rx="2.4" fill="currentColor" fill-opacity="0.22"/>`;
        }
        return `<polygon points="12 2.8 2.8 7.5 12 12.2 21.2 7.5 12 2.8" ${platform === 'apple' ? sfSub : f}/><polyline points="2.8 12.2 12 16.9 21.2 12.2"/><polyline points="2.8 16.8 12 21.5 21.2 16.8"/>`;

      case 'code':
        if (platform === 'apple') {
          return `<polyline points="7.5 8 3 12 7.5 16"/><polyline points="16.5 8 21 12 16.5 16"/><line x1="14" y1="6" x2="10" y2="18"/>`;
        }
        if (platform === 'harmony') {
          return `<rect x="4" y="3" width="16" height="18" rx="3.2" ${f}/><line x1="8" y1="9" x2="16" y2="9"/><line x1="8" y1="13" x2="16" y2="13"/><line x1="8" y1="17" x2="12.5" y2="17"/>`;
        }
        return `<polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/>`;

      case 'database':
        return `<ellipse cx="12" cy="5.5" rx="8.5" ry="2.8" ${platform === 'apple' ? sfSub : f}/><path d="M3.5 5.5v13c0 1.6 3.8 2.8 8.5 2.8s8.5-1.2 8.5-2.8v-13"/><path d="M3.5 12c0 1.6 3.8 2.8 8.5 2.8s8.5-1.2 8.5-2.8"/>`;

      case 'globe':
        return `<circle cx="12" cy="12" r="9.2" ${platform === 'apple' ? sfSub : f}/><ellipse cx="12" cy="12" rx="4.2" ry="9.2"/><line x1="2.8" y1="12" x2="21.2" y2="12"/>`;

      case 'file':
        return `<path d="M14 2.5H6.5A2 2 0 0 0 4.5 4.5v15a2 2 0 0 0 2 2h11a2 2 0 0 0 2-2V8L14 2.5Z" ${platform === 'apple' ? sfSub : f}/><polyline points="14 2.5 14 8 19.5 8"/><line x1="8.5" y1="13" x2="15.5" y2="13"/><line x1="8.5" y1="16.5" x2="13" y2="16.5"/>`;

      case 'activity':
        if (platform === 'harmony') {
          return `<circle cx="12" cy="12" r="2" fill="currentColor"/><path d="M8.5 8.5a5 5 0 0 0 0 7M15.5 8.5a5 5 0 0 1 0 7M5.5 5.5a9.2 9.2 0 0 0 0 13M18.5 5.5a9.2 9.2 0 0 1 0 13"/>`;
        }
        return `<polyline points="2.5 12 6.5 12 9.2 4.5 14.8 19.5 17.5 12 21.5 12"/>`;

      case 'search':
        return `<circle cx="11" cy="11" r="7.5" ${platform === 'apple' && filled ? sfSub : 'fill="none"'}/><line x1="16.6" y1="16.6" x2="21" y2="21"/>`;

      case 'plus':
        return `<line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/>`;

      case 'refresh':
        return `<path d="M20 11a8 8 0 1 0 2 5.3"/><polyline points="20 5 20 11 14 11"/>`;

      case 'trash':
        return `<line x1="4" y1="6.5" x2="20" y2="6.5"/><path d="M6.5 6.5 7.3 19.5a1.8 1.8 0 0 0 1.8 1.7h5.8a1.8 1.8 0 0 0 1.8-1.7l.8-13" ${f}/><path d="M9.5 6.5V4.2a1.2 1.2 0 0 1 1.2-1.2h2.6a1.2 1.2 0 0 1 1.2 1.2v2.3"/>`;

      case 'lock':
        return `<rect x="4" y="10.5" width="16" height="10.5" rx="${rx}" ${platform === 'apple' ? sfSub : f}/><path d="M8 10.5V7.5a4 4 0 0 1 8 0v3"/>`;

      case 'unlock':
        return `<rect x="4" y="10.5" width="16" height="10.5" rx="${rx}" ${f}/><path d="M8 10.5V7.5a4 4 0 0 1 7.6-1.7"/>`;

      case 'upload':
        if (platform === 'apple') {
          return `<path d="M12 15V4"/><polyline points="8 8 12 4 16 8"/><path d="M6 11H5a2 2 0 0 0-2 2v6.5a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V13a2 2 0 0 0-2-2h-1"/>`;
        }
        return `<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="17 8 12 3 7 8"/><line x1="12" y1="3" x2="12" y2="15"/>`;

      case 'download':
        if (platform === 'apple' || platform === 'harmony') {
          return `<circle cx="12" cy="12" r="9" ${platform === 'apple' ? sfSub : f}/><line x1="12" y1="8" x2="12" y2="15.5"/><polyline points="8.8 12.5 12 15.8 15.2 12.5"/>`;
        }
        return `<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/>`;

      case 'alert':
        return `<path d="m12 3.2 9.2 16a1.4 1.4 0 0 1-1.2 2.1H4a1.4 1.4 0 0 1-1.2-2.1l9.2-16Z" ${platform === 'apple' ? sfSub : f}/><line x1="12" y1="9.5" x2="12" y2="13.8"/><circle cx="12" cy="17.2" r="0.8" fill="currentColor"/>`;

      case 'info':
        return `<circle cx="12" cy="12" r="9.2" ${platform === 'apple' ? sfSub : f}/><line x1="12" y1="11" x2="12" y2="16.2"/><circle cx="12" cy="7.8" r="0.8" fill="currentColor"/>`;

      case 'check':
        return `<polyline points="20 6.5 9.5 17 4.5 12"/>`;

      case 'close':
        return `<line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/>`;

      case 'copy':
        return `<rect x="9" y="9" width="11.5" height="11.5" rx="${rx}" ${platform === 'apple' ? sfSub : f}/><path d="M6 15H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v1"/>`;

      case 'archive':
        return `<rect x="2.5" y="4" width="19" height="4.8" rx="${rx}" ${f}/><path d="M4.5 8.8v10a2 2 0 0 0 2 2h11a2 2 0 0 0 2-2v-10" ${platform === 'apple' ? sfSub : f}/><line x1="9.5" y1="13" x2="14.5" y2="13"/>`;

      case 'accessibility':
        return `<circle cx="12" cy="5" r="1.6" fill="currentColor"/><path d="m5 8.5 7 1.4 7-1.4"/><path d="M12 9.9V15l-3.4 6"/><path d="M12 15l3.4 6"/>`;

      case 'sun':
        return `<circle cx="12" cy="12" r="4.2" ${platform === 'apple' ? sfSub : f}/><path d="M12 2.5v2.2M12 19.3v2.2M4.9 4.9l1.6 1.6M17.5 17.5l1.6 1.6M2.5 12h2.2M19.3 12h2.2M4.9 19.1l1.6-1.6M17.5 6.5l1.6-1.6"/>`;

      case 'moon':
        return `<path d="M19.8 14.5A8.2 8.2 0 0 1 9.5 4.2a8.4 8.4 0 1 0 10.3 10.3Z" ${platform === 'apple' ? sfSub : f}/>`;

      case 'monitor':
        return `<rect x="2.5" y="3.5" width="19" height="13.5" rx="${rx}" ${f}/><line x1="8" y1="20.5" x2="16" y2="20.5"/><line x1="12" y1="17" x2="12" y2="20.5"/>`;

      case 'tablet':
        return `<rect x="4" y="2.5" width="16" height="19" rx="${rx}" ${f}/><line x1="10" y1="18" x2="14" y2="18"/>`;

      case 'smartphone':
        return `<rect x="5.5" y="2.5" width="13" height="19" rx="${rx}" ${f}/><line x1="10.5" y1="18.2" x2="13.5" y2="18.2"/>`;

      case 'menu':
        if (platform === 'harmony') {
          return `<circle cx="6" cy="12" r="1.6" fill="currentColor"/><circle cx="12" cy="12" r="1.6" fill="currentColor"/><circle cx="18" cy="12" r="1.6" fill="currentColor"/>`;
        }
        return `<line x1="4" y1="7" x2="20" y2="7"/><line x1="4" y1="12" x2="20" y2="12"/><line x1="4" y1="17" x2="20" y2="17"/>`;

      case 'list':
        return `<line x1="8.5" y1="6.5" x2="20.5" y2="6.5"/><line x1="8.5" y1="12" x2="20.5" y2="12"/><line x1="8.5" y1="17.5" x2="20.5" y2="17.5"/><circle cx="4.5" cy="6.5" r="1" fill="currentColor"/><circle cx="4.5" cy="12" r="1" fill="currentColor"/><circle cx="4.5" cy="17.5" r="1" fill="currentColor"/>`;

      case 'grid':
        return `<rect x="3.5" y="3.5" width="7" height="7" rx="${rx}" ${f}/><rect x="13.5" y="3.5" width="7" height="7" rx="${rx}" ${f}/><rect x="3.5" y="13.5" width="7" height="7" rx="${rx}" ${f}/><rect x="13.5" y="13.5" width="7" height="7" rx="${rx}" ${f}/>`;

      case 'chevronDown':
        return `<polyline points="6 9.5 12 15.5 18 9.5"/>`;

      case 'cpu':
        return `<rect x="4.5" y="4.5" width="15" height="15" rx="${rx}" ${f}/><rect x="9" y="9" width="6" height="6" rx="1" ${platform === 'apple' ? sfSub : f}/><path d="M9 2v2.5M15 2v2.5M9 19.5V22M15 19.5V22M2 9h2.5M2 15h2.5M19.5 9H22M19.5 15H22"/>`;

      case 'hardDrive':
        return `<rect x="2.5" y="6" width="19" height="12" rx="${rx}" ${platform === 'apple' ? sfSub : f}/><line x1="2.5" y1="13" x2="21.5" y2="13"/><circle cx="17" cy="15.5" r="0.9" fill="currentColor"/>`;

      case 'network':
        return `<rect x="15.5" y="15.5" width="6" height="6" rx="1.2" ${f}/><rect x="2.5" y="15.5" width="6" height="6" rx="1.2" ${f}/><rect x="9" y="2.5" width="6" height="6" rx="1.2" ${f}/><path d="M5.5 15.5v-3a1 1 0 0 1 1-1h11a1 1 0 0 1 1 1v3M12 11.5v-3"/>`;

      default:
        return `<circle cx="12" cy="12" r="8" ${f}/>`;
    }
  }

  function currentPlatform() {
    return document.documentElement.getAttribute('data-platform') || 'mdui3';
  }

  function render(name, size = 18, options = {}) {
    const platform = options.platform || currentPlatform();
    const filled = Boolean(options.filled);
    const sys = SYSTEMS[platform] || SYSTEMS.mdui3;
    const entry = NATIVE_MAP[name];
    const nativeInfo = entry ? entry[platform] : null;
    const nativeSymbol = nativeInfo ? nativeInfo.symbol : name;
    const inner = getGlyphPaths(name, platform, filled);

    return `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${sys.strokeWidth}" stroke-linecap="${sys.linecap}" stroke-linejoin="${sys.linejoin}" data-icon-name="${name}" data-icon-system="${sys.id}" data-native-symbol="${nativeSymbol}" aria-hidden="true">${inner}</svg>`;
  }

  return { render, SYSTEMS, NATIVE_MAP };
})();
