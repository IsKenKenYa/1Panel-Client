// 从官方图标包生成 scripts/icon-assets.js（原始 SVG 字符串，渲染时由浏览器 DOMParser 解析）。
// 用法：
//   npm pack @material-symbols/svg-400 @fluentui/svg-icons 并解压到任意目录后执行
//   node tools/build-icons.mjs --material <material-symbols-svg-400/package> --fluent <fluentui-svg-icons/package>
import fs from 'node:fs';
import path from 'node:path';
import { parseArgs } from 'node:util';

const { values } = parseArgs({
  options: {
    material: { type: 'string' },
    fluent: { type: 'string' },
  },
});
if (!values.material || !values.fluent) {
  throw new Error('需要同时提供 --material 与 --fluent 两个官方包目录');
}

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
const manifest = JSON.parse(fs.readFileSync(path.join(root, 'icons/manifest.json'), 'utf8'));
const materialPkg = JSON.parse(fs.readFileSync(path.join(values.material, 'package.json'), 'utf8'));
const fluentPkg = JSON.parse(fs.readFileSync(path.join(values.fluent, 'package.json'), 'utf8'));

// 文件缺失时 readFileSync 直接抛出，保证清单里的每个名字都真实存在于官方包
const read = (file) => fs.readFileSync(file, 'utf8').trim();

const assets = { materialOutlined: {}, materialRounded: {}, fluent: {} };
for (const entry of Object.values(manifest.icons)) {
  const m = entry.material;
  assets.materialOutlined[m] ??= {
    outline: read(path.join(values.material, 'outlined', `${m}.svg`)),
    fill: read(path.join(values.material, 'outlined', `${m}-fill.svg`)),
  };
  assets.materialRounded[m] ??= {
    outline: read(path.join(values.material, 'rounded', `${m}.svg`)),
    fill: read(path.join(values.material, 'rounded', `${m}-fill.svg`)),
  };
  const f = entry.fluent;
  assets.fluent[f] ??= {
    outline: read(path.join(values.fluent, 'icons', `${f}_regular.svg`)),
    fill: read(path.join(values.fluent, 'icons', `${f}_filled.svg`)),
  };
}

const header = [
  '/* 由 tools/build-icons.mjs 生成，请勿手动编辑。',
  ` * Material Symbols ${materialPkg.version} (Apache-2.0) · Fluent UI System Icons ${fluentPkg.version} (MIT)`,
  ' * 许可证见 icons/licenses/。 */',
].join('\n');
const body = `window.KP_ICON_MANIFEST = ${JSON.stringify(manifest.icons)};\nwindow.KP_ICON_ASSETS = ${JSON.stringify(assets)};\n`;
fs.writeFileSync(path.join(root, 'scripts/icon-assets.js'), `${header}\n${body}`);
console.log(
  `icon-assets.js: ${Object.keys(manifest.icons).length} semantic icons, ` +
    `${Object.keys(assets.materialOutlined).length} material, ${Object.keys(assets.fluent).length} fluent`
);
