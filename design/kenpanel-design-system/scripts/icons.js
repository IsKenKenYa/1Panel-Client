/* 四平台原生图标引擎
 * - mdui3   : Material Symbols Outlined（官方 SVG，对应 Flutter Icons.<name>_outlined，选中态用实心变体）
 * - fluent  : Fluent UI System Icons（官方 SVG，与 Windows 11 Segoe Fluent Icons 同一设计家族）
 * - apple   : 标注 SF Symbols 名称；SF Symbols 许可证不允许在 Apple 平台之外分发，预览以 Material Symbols Rounded 示意
 * - harmony : 标注 HarmonyOS Symbol 名称；预览以 Material Symbols Rounded 示意
 * 资源与清单来自 scripts/icon-assets.js（由 tools/build-icons.mjs 生成）。
 */
window.KP_ICONS = (() => {
  const manifest = window.KP_ICON_MANIFEST;
  const assets = window.KP_ICON_ASSETS;

  const SYSTEMS = {
    mdui3: {
      id: 'material-symbols',
      name: 'Material Symbols',
      runtime: 'Flutter Icons.*_outlined / 选中 Icons.*',
      preview: 'official',
      set: 'materialOutlined',
    },
    apple: {
      id: 'sf-symbols',
      name: 'SF Symbols',
      runtime: 'SwiftUI Image(systemName:)',
      preview: 'standin',
      set: 'materialRounded',
    },
    fluent: {
      id: 'fluent-icons',
      name: 'Segoe Fluent Icons',
      runtime: 'WinUI 3 FontIcon（Segoe Fluent Icons 字体）',
      preview: 'official',
      set: 'fluent',
    },
    harmony: {
      id: 'hm-symbol',
      name: 'HarmonyOS Symbol',
      runtime: "ArkUI SymbolGlyph($r('sys.symbol.*'))",
      preview: 'standin',
      set: 'materialRounded',
    },
  };

  const parser = new DOMParser();
  const cache = new Map();

  function entryOf(key) {
    const entry = manifest[key];
    if (!entry) throw new Error(`未知图标：${key}`);
    return entry;
  }

  function assetName(entry, set) {
    return set === 'fluent' ? entry.fluent : entry.material;
  }

  /* 各平台原生调用写法，用于对照矩阵与复制 */
  function nativeOf(key, platform) {
    const e = entryOf(key);
    switch (platform) {
      case 'mdui3':
        return { symbol: `Icons.${e.material}_outlined`, api: `Icon(Icons.${e.material}_outlined)` };
      case 'apple':
        return { symbol: e.sf, api: `Image(systemName: "${e.sf}")` };
      case 'fluent':
        return { symbol: `${e.segoe[0]} · U+${e.segoe[1]}`, api: `<FontIcon Glyph="&#x${e.segoe[1]};" />` };
      case 'harmony':
        return { symbol: e.hm, api: `SymbolGlyph($r('sys.symbol.${e.hm}'))` };
      default:
        throw new Error(`未知平台：${platform}`);
    }
  }

  function currentPlatform() {
    return document.documentElement.getAttribute('data-platform');
  }

  function render(key, size = 20, options = {}) {
    const platform = options.platform || currentPlatform();
    const sys = SYSTEMS[platform];
    if (!sys) throw new Error(`未知平台：${platform}`);
    const variant = options.filled ? 'fill' : 'outline';
    const cacheKey = `${platform}|${key}|${variant}|${size}`;
    const hit = cache.get(cacheKey);
    if (hit) return hit;

    const entry = entryOf(key);
    const raw = assets[sys.set][assetName(entry, sys.set)][variant];
    const svg = parser.parseFromString(raw, 'image/svg+xml').documentElement;
    svg.setAttribute('width', String(size));
    svg.setAttribute('height', String(size));
    svg.setAttribute('fill', 'currentColor');
    svg.setAttribute('aria-hidden', 'true');
    svg.setAttribute('focusable', 'false');
    svg.setAttribute('data-icon-name', key);
    svg.setAttribute('data-icon-system', sys.id);
    svg.setAttribute('data-icon-preview', sys.preview);
    svg.setAttribute('data-native-symbol', nativeOf(key, platform).symbol);
    const html = svg.outerHTML;
    cache.set(cacheKey, html);
    return html;
  }

  return { render, nativeOf, SYSTEMS, MANIFEST: manifest };
})();
