import 'dart:io';

import 'package:path/path.dart' as p;

import '../../tool/generate_design_tokens.dart' as generator;

/// 设计令牌一致性守卫：在内存中按 `design/kenpanel-design-system/tokens.json`
/// 重新生成 Flutter 常量与三端原生令牌文件，与仓库里已提交的生成物逐字符比对。
/// 另外核对设计系统预览的模块徽标色与 `tokens.json` 的 `color.module` 一致。
///
/// 用法：
///   dart run test/scripts/check_design_tokens.dart
///
/// 不一致时打印差异行并退出 1，一致时打印令牌数量并退出 0。
void main() {
  final root = Directory.current.absolute.path;
  final tokensFile = File(p.join(root, generator.tokensRelativePath));
  if (!tokensFile.existsSync()) {
    stderr.writeln('令牌文件不存在: ${tokensFile.path}');
    exitCode = 2;
    return;
  }

  final tokens = generator.decodeTokens(tokensFile.readAsStringSync());
  final expectedOutputs = generator.renderAllGeneratedFiles(tokens);
  var mismatches = 0;
  for (final entry in expectedOutputs.entries) {
    final generatedFile = File(p.join(root, entry.key));
    if (!generatedFile.existsSync()) {
      stderr.writeln('设计令牌生成物不存在: ${generatedFile.path}');
      stderr.writeln('请运行: dart run tool/generate_design_tokens.dart');
      mismatches++;
      continue;
    }
    final actual = generatedFile.readAsStringSync();
    if (actual == entry.value) {
      continue;
    }
    stderr.writeln('设计令牌生成物与 tokens.json 不一致: ${generatedFile.path}');
    _printDifference(entry.value, actual);
    mismatches++;
  }
  if (mismatches > 0) {
    stderr.writeln('请运行: dart run tool/generate_design_tokens.dart');
    exitCode = 1;
    return;
  }

  final previewIssues = _checkModuleColorMirrors(root, tokens);
  if (previewIssues.isNotEmpty) {
    for (final issue in previewIssues) {
      stderr.writeln(issue);
    }
    exitCode = 1;
    return;
  }

  final entryIssues = _checkModuleEntryColorSource(root);
  if (entryIssues.isNotEmpty) {
    for (final issue in entryIssues) {
      stderr.writeln(issue);
    }
    exitCode = 1;
    return;
  }

  final windowsIssues = _checkWindowsTokenConsumption(root);
  if (windowsIssues.isNotEmpty) {
    for (final issue in windowsIssues) {
      stderr.writeln(issue);
    }
    exitCode = 1;
    return;
  }

  final summary = generator.summarizeDesignTokens(tokens);
  stdout.writeln(
    '设计令牌一致（${expectedOutputs.length} 个生成物，'
    '模块徽标色与预览、设计总纲一致，Windows 宿主已挂载并消费）：'
    '${generator.tokenSummaryLine(summary)}；'
    '平台覆写 ${summary.platformKeys.length} 组'
    '（${summary.platformKeys.join('、')}）由原生轨道各自消费。',
  );
}

/// 核对 Windows 原生轨道实际消费生成的令牌：`App.xaml` 合并 `DesignTokens.xaml`，
/// 破坏性确认对话框使用语义危险色画刷。
List<String> _checkWindowsTokenConsumption(String root) {
  final issues = <String>[];
  final hostRoot = p.join(
    root,
    'windows',
    'runner',
    'native_host',
    'OnePanelNativeHost',
  );
  final appXaml = File(p.join(hostRoot, 'App.xaml'));
  if (!appXaml.existsSync()) {
    issues.add('缺少 Windows 原生宿主 App.xaml: ${appXaml.path}');
  } else if (!appXaml.readAsStringSync().contains('Theme/DesignTokens.xaml')) {
    issues.add('App.xaml 未合并 Theme/DesignTokens.xaml');
  }
  final confirmDialog = File(p.join(hostRoot, 'ConfirmDialog.cs'));
  if (!confirmDialog.existsSync()) {
    issues.add('缺少 Windows 原生宿主 ConfirmDialog.cs: ${confirmDialog.path}');
  } else if (!confirmDialog
      .readAsStringSync()
      .contains('KenPanelSemanticDangerBrush')) {
    issues.add('ConfirmDialog.cs 的破坏性按钮未使用 KenPanelSemanticDangerBrush');
  }
  return issues;
}

/// 核对 `tokens.json` 的 `color.module` 与设计系统里的两处镜像：
/// `scripts/data.js` 的模块强调色、`MASTER.md` 的模块语义色表。
List<String> _checkModuleColorMirrors(
  String root,
  Map<String, dynamic> tokens,
) {
  final colorGroup = tokens['color'];
  final moduleGroup = colorGroup is Map<String, dynamic>
      ? colorGroup['module']
      : null;
  if (moduleGroup is! Map<String, dynamic>) {
    return <String>['tokens.json 缺少 color.module 分组'];
  }
  final moduleColors = <String, String>{};
  for (final entry in moduleGroup.entries) {
    if (entry.key.startsWith(r'$')) {
      continue;
    }
    final value = entry.value;
    final hex = value is Map<String, dynamic> ? value[r'$value'] : null;
    if (hex is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)) {
      return <String>['color.module.${entry.key} 缺少 #RRGGBB 颜色值'];
    }
    moduleColors[entry.key] = hex.toUpperCase();
  }
  if (moduleColors.isEmpty) {
    return <String>['tokens.json 的 color.module 分组为空'];
  }

  final issues = <String>[];
  final designRoot = p.join(root, 'design', 'kenpanel-design-system');

  final dataFile = File(p.join(designRoot, 'scripts', 'data.js'));
  if (!dataFile.existsSync()) {
    issues.add('缺少设计预览数据: ${dataFile.path}');
  } else {
    final accentPattern = RegExp(
      r"^\s*(\w+):\s*\{[^\n]*accent:\s*'(#[0-9a-fA-F]{6})'",
      multiLine: true,
    );
    final dataColors = <String, String>{};
    for (final match in accentPattern.allMatches(dataFile.readAsStringSync())) {
      dataColors[match.group(1)!] = match.group(2)!.toUpperCase();
    }
    for (final entry in moduleColors.entries) {
      final dataHex = dataColors[entry.key];
      if (dataHex == null) {
        issues.add('data.js 缺少模块 ${entry.key} 的 accent');
      } else if (dataHex != entry.value) {
        issues.add(
          'data.js 模块 ${entry.key} 的 accent 为 $dataHex，'
          'tokens.json color.module 为 ${entry.value}',
        );
      }
    }
    for (final key in dataColors.keys) {
      if (!moduleColors.containsKey(key)) {
        issues.add('data.js 的模块 $key 在 tokens.json color.module 中没有对应项');
      }
    }
  }

  final masterFile = File(p.join(designRoot, 'MASTER.md'));
  if (!masterFile.existsSync()) {
    issues.add('缺少设计总纲: ${masterFile.path}');
  } else {
    final tablePattern = RegExp(
      r'^\|\s*(\w+)\s*\|\s*[^|]+\|\s*`[^`]+`\s*\|\s*`(#[0-9a-fA-F]{6})`\s*\|',
      multiLine: true,
    );
    var rows = 0;
    final masterKeys = <String>{};
    for (final match in tablePattern.allMatches(masterFile.readAsStringSync())) {
      rows++;
      final key = match.group(1)!;
      masterKeys.add(key);
      final masterHex = match.group(2)!.toUpperCase();
      final tokenHex = moduleColors[key];
      if (tokenHex == null) {
        issues.add('MASTER.md 的模块 $key 在 tokens.json color.module 中没有对应项');
      } else if (tokenHex != masterHex) {
        issues.add(
          'MASTER.md 模块 $key 的语义色为 $masterHex，'
          'tokens.json color.module 为 $tokenHex',
        );
      }
    }
    if (rows == 0) {
      issues.add('MASTER.md 未找到模块语义色表');
    }
    for (final key in moduleColors.keys) {
      if (!masterKeys.contains(key)) {
        issues.add('MASTER.md 缺少模块 $key 的语义色行');
      }
    }
  }
  return issues;
}

/// 系统控制入口与「更多」抽屉的模块图标色必须取自生成令牌。
List<String> _checkModuleEntryColorSource(String root) {
  final issues = <String>[];
  const consumers = <String>[
    'lib/shared/panels/one_panel_module_sections.dart',
    'lib/features/shell/widgets/mobile_more_modules_drawer.dart',
  ];
  final rawColorPattern = RegExp(r'iconColor:\s*(?:const\s+)?Color\(0x');
  final tokenPattern = RegExp(r'GeneratedDesignTokens\.module[A-Za-z]+');
  for (final relative in consumers) {
    final file = File(p.join(root, relative));
    if (!file.existsSync()) {
      issues.add('缺少模块入口文件: $relative');
      continue;
    }
    final content = file.readAsStringSync();
    final rawCount = rawColorPattern.allMatches(content).length;
    if (rawCount > 0) {
      issues.add(
        '$relative 的 iconColor 仍使用字面色值（$rawCount 处），'
        '改用 GeneratedDesignTokens.module*',
      );
    }
    if (tokenPattern.allMatches(content).isEmpty) {
      issues.add('$relative 的 iconColor 未引用 GeneratedDesignTokens.module*');
    }
  }
  return issues;
}

/// 打印第一处不一致的行号与相邻差异，最多 [_maxReportedLines] 处。
void _printDifference(String expected, String actual) {
  final expectedLines = expected.split('\n');
  final actualLines = actual.split('\n');
  final lineCount = expectedLines.length > actualLines.length
      ? expectedLines.length
      : actualLines.length;
  var reported = 0;
  for (var index = 0; index < lineCount; index++) {
    final expectedLine = index < expectedLines.length
        ? expectedLines[index]
        : '<缺失>';
    final actualLine = index < actualLines.length ? actualLines[index] : '<缺失>';
    if (expectedLine == actualLine) {
      continue;
    }
    stderr.writeln('  第 ${index + 1} 行');
    stderr.writeln('    期望: $expectedLine');
    stderr.writeln('    实际: $actualLine');
    reported++;
    if (reported >= _maxReportedLines) {
      break;
    }
  }
}

const int _maxReportedLines = 10;
