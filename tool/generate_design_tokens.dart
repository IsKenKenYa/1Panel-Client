import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 设计令牌生成器：读取 `design/kenpanel-design-system/tokens.json`（W3C DTCG），
/// 生成 Flutter 常量与三端原生令牌文件：
///
/// - Flutter：`packages/kenpanel_design_tokens/lib/generated_design_tokens.dart`
/// - Apple：`ios/Runner/Theme/DesignTokens.swift` 与 `macos/Runner/Theme/DesignTokens.swift`
/// - Windows：`windows/runner/native_host/OnePanelNativeHost/Theme/DesignTokens.xaml`
/// - HarmonyOS：`ohos/entry/src/main/ets/theme/DesignTokens.ets`
///
/// 用法：
///   dart run tool/generate_design_tokens.dart
///
/// 生成内容只依赖 tokens.json，同一份 tokens.json 反复运行输出逐字节相同。
/// `test/scripts/check_design_tokens.dart` 复用本文件的渲染函数在内存中重新生成并比对。
const String tokensRelativePath = 'design/kenpanel-design-system/tokens.json';
const String generatedRelativePath =
    'packages/kenpanel_design_tokens/lib/generated_design_tokens.dart';
const List<String> swiftGeneratedRelativePaths = <String>[
  'ios/Runner/Theme/DesignTokens.swift',
  'macos/Runner/Theme/DesignTokens.swift',
];
const String xamlGeneratedRelativePath =
    'windows/runner/native_host/OnePanelNativeHost/Theme/DesignTokens.xaml';
const String etsGeneratedRelativePath =
    'ohos/entry/src/main/ets/theme/DesignTokens.ets';

/// 全部生成物路径，供生成器写入与守卫逐字节比对。
List<String> allGeneratedRelativePaths() => <String>[
  generatedRelativePath,
  ...swiftGeneratedRelativePaths,
  xamlGeneratedRelativePath,
  etsGeneratedRelativePath,
];

/// 渲染全部生成物，键为相对路径。
Map<String, String> renderAllGeneratedFiles(Map<String, dynamic> tokens) {
  return <String, String>{
    generatedRelativePath: renderGeneratedDesignTokens(tokens),
    for (final path in swiftGeneratedRelativePaths)
      path: renderSwiftDesignTokens(tokens),
    xamlGeneratedRelativePath: renderXamlDesignTokens(tokens),
    etsGeneratedRelativePath: renderEtsDesignTokens(tokens),
  };
}

/// 强调色令牌的四种用途，按固定顺序生成。
const List<String> accentColorModes = <String>[
  'light',
  'dark',
  'onLight',
  'onDark',
];

const String _valueKey = r'$value';

final RegExp _hexColorPattern = RegExp(r'^#[0-9a-fA-F]{6}$');
final RegExp _identifierPattern = RegExp(r'^[A-Za-z][A-Za-z0-9]*$');

void main() {
  final root = Directory.current.absolute.path;
  final tokensFile = File(p.join(root, tokensRelativePath));
  if (!tokensFile.existsSync()) {
    stderr.writeln('令牌文件不存在: ${tokensFile.path}');
    exitCode = 2;
    return;
  }

  final tokens = decodeTokens(tokensFile.readAsStringSync());
  final outputs = renderAllGeneratedFiles(tokens);
  for (final entry in outputs.entries) {
    final file = File(p.join(root, entry.key));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(entry.value);
    stdout.writeln('已生成 ${file.path}');
  }

  final summary = summarizeDesignTokens(tokens);
  stdout.writeln(
    '令牌数量：${tokenSummaryLine(summary)}；'
    '平台覆写 ${summary.platformKeys.length} 组'
    '（${summary.platformKeys.join('、')}），由原生轨道各自消费。',
  );
}

/// 令牌数量说明，生成器、生成物文件头与守卫共用同一段文字。
String tokenSummaryLine(DesignTokenSummary summary) {
  return '颜色 ${summary.colorCount} 条（强调 ${summary.accentColorCount} 条、'
      '语义 ${summary.semanticColorCount} 条、模块徽标 ${summary.moduleColorCount} 条）、'
      '间距 ${summary.spacingCount} 条、'
      '字号 ${summary.typographyCount} 条，共 ${summary.totalCount} 条';
}

/// 解析 tokens.json 文本，顶层必须是 JSON 对象。
Map<String, dynamic> decodeTokens(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('tokens.json 顶层结构应为 JSON 对象');
  }
  return decoded;
}

/// 生成 `generated_design_tokens.dart` 的完整内容。
String renderGeneratedDesignTokens(Map<String, dynamic> tokens) {
  final summary = summarizeDesignTokens(tokens);
  final colors = _colorGroups(tokens);
  final spacing = _dimensionTokens(tokens, 'spacing', 'spacing');
  final typography = _typographyTokens(tokens);

  final buffer = StringBuffer()
    ..writeln(
      '// 本文件由 tool/generate_design_tokens.dart 从 '
      'design/kenpanel-design-system/tokens.json 生成，不要手改。',
    )
    ..writeln('// 重新生成：dart run tool/generate_design_tokens.dart')
    ..writeln('// 一致性校验：dart run test/scripts/check_design_tokens.dart')
    ..writeln('//')
    ..writeln('// 平台覆写 platforms.* 由原生轨道各自消费，本文件不生成对应的 Flutter 常量：')
    ..writeln('//   ${summary.platformKeys.join(' / ')}')
    ..writeln('//')
    ..writeln('// 令牌数量：${tokenSummaryLine(summary)}。')
    ..writeln()
    ..writeln("import 'package:flutter/material.dart';")
    ..writeln()
    ..writeln('class GeneratedDesignTokens {')
    ..writeln('  const GeneratedDesignTokens._();');

  buffer
    ..writeln()
    ..writeln('  // color.accent.*（light / dark / onLight / onDark）');
  for (final color in colors.accent) {
    buffer.writeln(
      '  static const Color ${color.name} = Color(0xFF${color.hex});',
    );
  }

  buffer
    ..writeln()
    ..writeln('  // color.semantic.*');
  for (final color in colors.semantic) {
    buffer.writeln(
      '  static const Color ${color.name} = Color(0xFF${color.hex});',
    );
  }

  buffer
    ..writeln()
    ..writeln('  // color.module.*（模块入口徽标语义色）');
  for (final color in colors.module) {
    buffer.writeln(
      '  static const Color ${color.name} = Color(0xFF${color.hex});',
    );
  }

  buffer
    ..writeln()
    ..writeln('  // spacing.*');
  for (final token in spacing) {
    buffer.writeln(
      '  static const double ${token.name} = ${_formatDimension(token.value)};',
    );
  }

  buffer
    ..writeln()
    ..writeln('  // typography.scale.*');
  for (final token in typography) {
    buffer.writeln(
      '  static const double ${token.name} = ${_formatDimension(token.value)};',
    );
  }

  buffer.writeln('}');

  return buffer.toString();
}

/// 生成 Apple 端 `DesignTokens.swift` 的完整内容。
///
/// 颜色用 `Color(red:green:blue:)` 的 0 到 1 分量，尺寸用 `CGFloat`，
/// 供 iOS 与 macOS 两条 SwiftUI 轨道直接复用同一份常量。
String renderSwiftDesignTokens(Map<String, dynamic> tokens) {
  final summary = summarizeDesignTokens(tokens);
  final colors = _colorGroups(tokens);
  final spacing = _dimensionTokens(tokens, 'spacing', 'spacing');
  final typography = _typographyTokens(tokens);

  final buffer = StringBuffer()
    ..writeln(_nativeHeader('//', summary))
    ..writeln('import SwiftUI')
    ..writeln()
    ..writeln('/// KenPanel 设计令牌，iOS 与 macOS 共用。')
    ..writeln('enum DesignTokens {')
    ..writeln('    // 颜色')
    ..writeln('    // color.accent.*');
  for (final color in colors.accent) {
    buffer.writeln(
      '    static let ${color.name} = '
      'Color(red: ${_swiftComponent(color.hex, 0)}, '
      'green: ${_swiftComponent(color.hex, 2)}, '
      'blue: ${_swiftComponent(color.hex, 4)})',
    );
  }
  buffer
    ..writeln()
    ..writeln('    // color.semantic.*');
  for (final color in colors.semantic) {
    buffer.writeln(
      '    static let ${color.name} = '
      'Color(red: ${_swiftComponent(color.hex, 0)}, '
      'green: ${_swiftComponent(color.hex, 2)}, '
      'blue: ${_swiftComponent(color.hex, 4)})',
    );
  }
  buffer
    ..writeln()
    ..writeln('    // color.module.*');
  for (final color in colors.module) {
    buffer.writeln(
      '    static let ${color.name} = '
      'Color(red: ${_swiftComponent(color.hex, 0)}, '
      'green: ${_swiftComponent(color.hex, 2)}, '
      'blue: ${_swiftComponent(color.hex, 4)})',
    );
  }
  buffer
    ..writeln()
    ..writeln('    // spacing.*');
  for (final token in spacing) {
    buffer.writeln(
      '    static let ${token.name}: CGFloat = ${_formatDimension(token.value)}',
    );
  }
  buffer
    ..writeln()
    ..writeln('    // typography.scale.*');
  for (final token in typography) {
    buffer.writeln(
      '    static let ${token.name}: CGFloat = ${_formatDimension(token.value)}',
    );
  }
  buffer.writeln('}');
  return buffer.toString();
}

/// 生成 Windows 端 `DesignTokens.xaml` 的完整内容。
///
/// 颜色写成 `#AARRGGBB`，尺寸写成 `x:Double`，由 WinUI 3 资源字典直接取用。
String renderXamlDesignTokens(Map<String, dynamic> tokens) {
  final summary = summarizeDesignTokens(tokens);
  final colors = _colorGroups(tokens);
  final spacing = _dimensionTokens(tokens, 'spacing', 'spacing');
  final typography = _typographyTokens(tokens);

  final buffer = StringBuffer()
    ..writeln(_nativeHeader('<!--', summary, commentClose: '-->'))
    ..writeln('<ResourceDictionary')
    ..writeln('    xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"')
    ..writeln('    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">')
    ..writeln('    <!-- color.accent.* -->');
  for (final color in colors.accent) {
    buffer.writeln(
      '    <Color x:Key="${_pascalCase(color.name)}">#FF${color.hex}</Color>',
    );
  }
  buffer.writeln('    <!-- color.semantic.* -->');
  for (final color in colors.semantic) {
    buffer.writeln(
      '    <Color x:Key="${_pascalCase(color.name)}">#FF${color.hex}</Color>',
    );
  }
  buffer.writeln('    <!-- color.module.* -->');
  for (final color in colors.module) {
    buffer.writeln(
      '    <Color x:Key="${_pascalCase(color.name)}">#FF${color.hex}</Color>',
    );
  }
  buffer.writeln('    <!-- 语义与模块色的画刷映射，供代码后置取用 -->');
  for (final color in <_ColorToken>[...colors.semantic, ...colors.module]) {
    final name = _pascalCase(color.name);
    buffer.writeln(
      '    <SolidColorBrush x:Key="KenPanel${name}Brush"'
      ' Color="{StaticResource $name}" />',
    );
  }
  buffer.writeln('    <!-- spacing.* -->');
  for (final token in spacing) {
    buffer.writeln(
      '    <x:Double x:Key="${_pascalCase(token.name)}">'
      '${_formatDimension(token.value)}</x:Double>',
    );
  }
  buffer.writeln('    <!-- typography.scale.* -->');
  for (final token in typography) {
    buffer.writeln(
      '    <x:Double x:Key="${_pascalCase(token.name)}">'
      '${_formatDimension(token.value)}</x:Double>',
    );
  }
  buffer.writeln('</ResourceDictionary>');
  return buffer.toString();
}

/// 生成 HarmonyOS 端 `DesignTokens.ets` 的完整内容。
///
/// 颜色保留 `#RRGGBB` 字符串，尺寸写成 number，供 ArkUI 页面直接取用。
String renderEtsDesignTokens(Map<String, dynamic> tokens) {
  final summary = summarizeDesignTokens(tokens);
  final colors = _colorGroups(tokens);
  final spacing = _dimensionTokens(tokens, 'spacing', 'spacing');
  final typography = _typographyTokens(tokens);

  final buffer = StringBuffer()
    ..writeln(_nativeHeader('//', summary))
    ..writeln('/// KenPanel 设计令牌，HarmonyOS 原生轨道取用。')
    ..writeln('export class DesignTokens {')
    ..writeln('  private constructor() {}')
    ..writeln()
    ..writeln('  // color.accent.*');
  for (final color in colors.accent) {
    buffer.writeln(
      "  static readonly ${color.name}: string = '#${color.hex}';",
    );
  }
  buffer
    ..writeln()
    ..writeln('  // color.semantic.*');
  for (final color in colors.semantic) {
    buffer.writeln(
      "  static readonly ${color.name}: string = '#${color.hex}';",
    );
  }
  buffer
    ..writeln()
    ..writeln('  // color.module.*');
  for (final color in colors.module) {
    buffer.writeln(
      "  static readonly ${color.name}: string = '#${color.hex}';",
    );
  }
  buffer
    ..writeln()
    ..writeln('  // spacing.*');
  for (final token in spacing) {
    buffer.writeln(
      '  static readonly ${token.name}: number = '
      '${_formatDimension(token.value)};',
    );
  }
  buffer
    ..writeln()
    ..writeln('  // typography.scale.*');
  for (final token in typography) {
    buffer.writeln(
      '  static readonly ${token.name}: number = '
      '${_formatDimension(token.value)};',
    );
  }
  buffer.writeln('}');
  return buffer.toString();
}

/// 三端原生生成物的统一文件头。
String _nativeHeader(String prefix, DesignTokenSummary summary, {String? commentClose}) {
  final close = commentClose == null ? '' : ' $commentClose';
  return '$prefix 本文件由 tool/generate_design_tokens.dart 从 '
      'design/kenpanel-design-system/tokens.json 生成，不要手改。$close\n'
      '$prefix 重新生成：dart run tool/generate_design_tokens.dart$close\n'
      '$prefix 一致性校验：dart run test/scripts/check_design_tokens.dart$close\n'
      '$prefix 令牌数量：${tokenSummaryLine(summary)}。$close';
}

/// 把 6 位十六进制颜色按 2 位一组取成 0 到 1 的分量。
String _swiftComponent(String hex, int start) {
  final value = int.parse(hex.substring(start, start + 2), radix: 16);
  return (value / 255).toStringAsFixed(4);
}

String _pascalCase(String name) {
  return name.substring(0, 1).toUpperCase() + name.substring(1);
}

/// 汇总生成物覆盖的令牌数量与平台键。
DesignTokenSummary summarizeDesignTokens(Map<String, dynamic> tokens) {
  final colors = _colorGroups(tokens);
  return DesignTokenSummary(
    accentColorCount: colors.accent.length,
    semanticColorCount: colors.semantic.length,
    moduleColorCount: colors.module.length,
    spacingCount: _dimensionTokens(tokens, 'spacing', 'spacing').length,
    typographyCount: _typographyTokens(tokens).length,
    platformKeys: _platformKeys(tokens),
  );
}

/// 三类颜色令牌：强调色、语义色与模块徽标色。
_ColorGroups _colorGroups(Map<String, dynamic> tokens) {
  final colorGroup = _jsonObject(tokens, 'color');
  final accent = _jsonObject(colorGroup, 'accent');
  final semantic = _jsonObject(colorGroup, 'semantic');
  final module = _jsonObject(colorGroup, 'module');

  final accents = <_ColorToken>[];
  for (final key in _accentGroupKeys(tokens)) {
    final group = _jsonObject(accent, key);
    for (final mode in accentColorModes) {
      final path = 'color.accent.$key.$mode';
      accents.add(
        _ColorToken(
          name: _identifier(<String>['accent', key, mode], path),
          hex: _hexColorValue(_jsonObject(group, mode, path), path),
        ),
      );
    }
  }
  final semantics = <_ColorToken>[];
  for (final entry in semantic.entries) {
    final path = 'color.semantic.${entry.key}';
    semantics.add(
      _ColorToken(
        name: _identifier(<String>['semantic', entry.key], path),
        hex: _hexColorValue(_jsonObject(semantic, entry.key, path), path),
      ),
    );
  }
  final modules = <_ColorToken>[];
  for (final entry in module.entries) {
    if (entry.key.startsWith(r'$')) {
      continue;
    }
    final path = 'color.module.${entry.key}';
    modules.add(
      _ColorToken(
        name: _identifier(<String>['module', entry.key], path),
        hex: _hexColorValue(_jsonObject(module, entry.key, path), path),
      ),
    );
  }
  return _ColorGroups(accent: accents, semantic: semantics, module: modules);
}

class _ColorGroups {
  const _ColorGroups({
    required this.accent,
    required this.semantic,
    required this.module,
  });

  final List<_ColorToken> accent;
  final List<_ColorToken> semantic;
  final List<_ColorToken> module;
}

List<String> _accentGroupKeys(Map<String, dynamic> tokens) {
  return _jsonObject(_jsonObject(tokens, 'color'), 'accent').keys.toList();
}

List<_DimensionToken> _dimensionTokens(
  Map<String, dynamic> tokens,
  String group,
  String prefix,
) {
  final groupObject = _jsonObject(tokens, group);
  return <_DimensionToken>[
    for (final entry in groupObject.entries)
      _DimensionToken(
        name: _identifier(<String>[prefix, entry.key], '$group.${entry.key}'),
        value: _dimensionValue(
          _jsonObject(groupObject, entry.key, '$group.${entry.key}'),
          '$group.${entry.key}',
        ),
      ),
  ];
}

List<_DimensionToken> _typographyTokens(Map<String, dynamic> tokens) {
  final scale = _jsonObject(_jsonObject(tokens, 'typography'), 'scale');
  final result = <_DimensionToken>[];
  for (final entry in scale.entries) {
    final path = 'typography.scale.${entry.key}';
    result.add(
      _DimensionToken(
        name: _identifier(<String>['font', entry.key], path),
        value: _dimensionValue(_jsonObject(scale, entry.key, path), path),
      ),
    );
  }
  return result;
}

List<String> _platformKeys(Map<String, dynamic> tokens) {
  return _jsonObject(tokens, 'platforms').keys.toList();
}

Map<String, dynamic> _jsonObject(
  Map<String, dynamic> parent,
  String key, [
  String? path,
]) {
  final value = parent[key];
  if (value is! Map<String, dynamic>) {
    throw FormatException(
      path == null ? 'tokens.json 缺少 $key 分组' : '令牌 $path 应为 JSON 对象',
    );
  }
  return value;
}

String _hexColorValue(Map<String, dynamic> token, String path) {
  final value = token[_valueKey];
  if (value is! String || !_hexColorPattern.hasMatch(value)) {
    throw FormatException('令牌 $path 缺少 #RRGGBB 形式的颜色值');
  }
  return value.substring(1).toUpperCase();
}

double _dimensionValue(Map<String, dynamic> token, String path) {
  final value = token[_valueKey];
  if (value is! String || !value.endsWith('px')) {
    throw FormatException('令牌 $path 缺少以 px 结尾的尺寸值');
  }
  return double.parse(value.substring(0, value.length - 2));
}

String _identifier(List<String> segments, String path) {
  final buffer = StringBuffer(segments.first);
  for (final segment in segments.skip(1)) {
    buffer
      ..write(segment.substring(0, 1).toUpperCase())
      ..write(segment.substring(1));
  }
  final name = buffer.toString();
  if (!_identifierPattern.hasMatch(name)) {
    throw FormatException('令牌 $path 生成的 Dart 标识符非法: $name');
  }
  return name;
}

String _formatDimension(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toString();
}

/// 生成结果摘要，供生成器与守卫打印。
class DesignTokenSummary {
  const DesignTokenSummary({
    required this.accentColorCount,
    required this.semanticColorCount,
    required this.moduleColorCount,
    required this.spacingCount,
    required this.typographyCount,
    required this.platformKeys,
  });

  final int accentColorCount;
  final int semanticColorCount;
  final int moduleColorCount;
  final int spacingCount;
  final int typographyCount;
  final List<String> platformKeys;

  int get colorCount =>
      accentColorCount + semanticColorCount + moduleColorCount;

  int get totalCount => colorCount + spacingCount + typographyCount;
}

/// 一个待生成的 Color 常量。
class _ColorToken {
  const _ColorToken({required this.name, required this.hex});

  final String name;
  final String hex;
}

/// 一个待生成的 double 常量。
class _DimensionToken {
  const _DimensionToken({required this.name, required this.value});

  final String name;
  final double value;
}
