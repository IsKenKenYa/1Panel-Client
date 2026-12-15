import 'dart:io';

const String nativeUiRoot = 'ohos/entry/src/main/ets/native_ui';
const String nativeBridgePath =
    'ohos/entry/src/main/ets/native_ui/HarmonyNativeBridge.ets';
const String nativeShellPath =
    'ohos/entry/src/main/ets/native_ui/HarmonyNativeShell.ets';
const String designTokensPath = 'ohos/entry/src/main/ets/theme/DesignTokens.ets';
const String modulesPagePath =
    'ohos/entry/src/main/ets/native_ui/modules/HarmonyModulesPage.ets';
const String themePalettePagePath =
    'ohos/entry/src/main/ets/native_ui/settings/HarmonyThemePage.ets';
final RegExp _hexColorPattern = RegExp(
  r'#(?:[0-9A-Fa-f]{8}|[0-9A-Fa-f]{6}|[0-9A-Fa-f]{4}|[0-9A-Fa-f]{3})\b',
);
final RegExp _numericColorPattern = RegExp(r'\b0x[0-9A-Fa-f]{6,8}\b');
final RegExp _moduleTokenPattern = RegExp(r'DesignTokens\.module[A-Za-z]+');

void main() {
  final failures = <String>[];
  final nativeUiDirectory = Directory(nativeUiRoot);
  if (!nativeUiDirectory.existsSync()) {
    stderr.writeln('缺少 HarmonyOS 原生 UI 目录: $nativeUiRoot');
    exitCode = 1;
    return;
  }

  final files =
      nativeUiDirectory
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((file) => file.path.endsWith('.ets'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  for (final file in files) {
    final lines = file.readAsLinesSync();
    _checkCall(
      failures,
      file.path,
      lines,
      '.bindMenu(',
      'systemMaterial: menuMaterial',
      lookAhead: 4,
    );
    _checkCall(
      failures,
      file.path,
      lines,
      '.bindContextMenu(',
      'systemMaterial: menuMaterial',
      lookAhead: 4,
    );
    _checkCall(
      failures,
      file.path,
      lines,
      '.bindSheet(',
      'systemMaterial: sheetMaterial',
      lookAhead: 10,
    );
    _checkSplitPlaceholder(failures, file.path, lines);
  }

  _checkMaterialDefinition(
    failures,
    nativeBridgePath,
    'sheetMaterial',
    'uiMaterial.ImmersiveStyle.ULTRA_THICK',
  );
  _checkMaterialDefinition(
    failures,
    nativeBridgePath,
    'menuMaterial',
    'uiMaterial.ImmersiveStyle.THICK',
  );
  _checkMaterialDefinition(
    failures,
    nativeBridgePath,
    'titleBarMaterial',
    'uiMaterial.ImmersiveStyle.ULTRA_THIN',
  );
  _checkMaterialDefinition(
    failures,
    nativeShellPath,
    'navigationMaterial',
    'uiMaterial.ImmersiveStyle.THIN',
  );

  _checkDesignTokenUsage(failures, files);
  _checkResponsiveGrid(failures, files);

  if (failures.isNotEmpty) {
    for (final failure in failures) {
      stderr.writeln(failure);
    }
    stderr.writeln('HarmonyOS 设计规范检查失败: ${failures.length} 项');
    exitCode = 1;
    return;
  }

  stdout.writeln('HarmonyOS 设计规范检查通过: ${files.length} 个 ArkTS 文件');
}

void _checkCall(
  List<String> failures,
  String path,
  List<String> lines,
  String call,
  String requiredText, {
  required int lookAhead,
}) {
  for (var index = 0; index < lines.length; index++) {
    if (!lines[index].contains(call)) {
      continue;
    }
    final endIndex = index + lookAhead < lines.length
        ? index + lookAhead
        : lines.length;
    final block = lines.sublist(index, endIndex).join('\n');
    if (!block.contains(requiredText)) {
      failures.add('$path:${index + 1} 缺少 $requiredText');
    }
  }
}

void _checkSplitPlaceholder(
  List<String> failures,
  String path,
  List<String> lines,
) {
  for (var index = 0; index < lines.length; index++) {
    if (!lines[index].contains('.mode(NavigationMode.Auto)')) {
      continue;
    }
    final endIndex = index + 12 < lines.length ? index + 12 : lines.length;
    final block = lines.sublist(index, endIndex).join('\n');
    if (!block.contains('.splitPlaceholder(')) {
      failures.add('$path:${index + 1} 分栏模式缺少 .splitPlaceholder(');
    }
    if (!block.contains('.navBarWidthRange(') || !block.contains('.minContentWidth(')) {
      failures.add('$path:${index + 1} 分栏模式缺少 .navBarWidthRange( 或 .minContentWidth(');
    }
    return;
  }
}

void _checkMaterialDefinition(
  List<String> failures,
  String path,
  String name,
  String requiredStyle,
) {
  final file = File(path);
  if (!file.existsSync()) {
    failures.add('缺少文件: $path');
    return;
  }
  final content = file.readAsStringSync();
  final declaration = RegExp(
    '$name[\\s\\S]*?$requiredStyle',
    dotAll: true,
  );
  if (!declaration.hasMatch(content)) {
    failures.add('$path $name 未使用 $requiredStyle');
  }
}

/// 原生页面颜色与令牌约束：禁止硬编码 3/4/6/8 位十六进制颜色与 `0x` 数值
/// 颜色（主题页预设色板除外），至少一个页面接入 `theme/DesignTokens`，
/// 且 `HarmonyModulesPage` 的 13 个模块入口使用 `DesignTokens.module*`。
void _checkDesignTokenUsage(List<String> failures, List<File> files) {
  if (!File(designTokensPath).existsSync()) {
    failures.add('缺少设计令牌生成物: $designTokensPath');
  }
  var tokenConsumerCount = 0;
  var moduleAccentCount = 0;
  for (final file in files) {
    final normalizedPath = file.path.replaceAll('\\', '/');
    final lines = file.readAsLinesSync();
    var referencesTokens = false;
    for (var index = 0; index < lines.length; index++) {
      final code = _stripLineComment(lines[index]);
      if (code.trim().isEmpty) {
        continue;
      }
      if (code.contains('DesignTokens')) {
        referencesTokens = true;
      }
      if (_hexColorPattern.hasMatch(code)) {
        failures.add(
          '$normalizedPath:${index + 1} 原生页面禁止硬编码十六进制颜色，'
          "改用 \$r('sys.color.*') 或 DesignTokens",
        );
      }
      if (_numericColorPattern.hasMatch(code) &&
          normalizedPath != themePalettePagePath) {
        failures.add(
          '$normalizedPath:${index + 1} 原生页面禁止使用 0x 数值颜色，'
          "改用 \$r('sys.color.*') 或 DesignTokens（主题页预设色板除外）",
        );
      }
      if (normalizedPath == modulesPagePath) {
        moduleAccentCount += _moduleTokenPattern.allMatches(code).length;
      }
    }
    if (referencesTokens) {
      tokenConsumerCount++;
    }
  }
  if (tokenConsumerCount == 0) {
    failures.add('native_ui 下至少一个页面需要接入 theme/DesignTokens');
  }
  final modulesPage = File(modulesPagePath);
  if (!modulesPage.existsSync()) {
    failures.add('缺少模块入口页: $modulesPagePath');
  } else {
    final modulesContent = modulesPage.readAsStringSync();
    if (!modulesContent.contains("from '../../theme/DesignTokens'")) {
      failures.add('HarmonyModulesPage.ets 需要从 ../../theme/DesignTokens 引入令牌');
    }
    if (!modulesContent.contains('accessibleAccent(') ||
        !modulesContent.contains('isDarkMode(')) {
      failures.add(
        'HarmonyModulesPage.ets 的模块图标色需要经 accessibleAccent 在深色模式下校正对比度',
      );
    }
    if (moduleAccentCount < 13) {
      failures.add(
        'HarmonyModulesPage.ets 的模块入口需要至少 13 处 '
        'DesignTokens.module* 徽标色，当前 $moduleAccentCount 处',
      );
    }
  }
}

String _stripLineComment(String line) {
  final commentIndex = line.indexOf('//');
  if (commentIndex < 0) {
    return line;
  }
  return line.substring(0, commentIndex);
}

/// HarmonyOS 原生页面使用 4/8/12 栏响应式栅格：至少一个页面接入 GridRow 与
/// GridCol，容器列数为 4/8/12 三档，栅格跨度 4/4 对应 1/2/3 列卡片。
void _checkResponsiveGrid(List<String> failures, List<File> files) {
  var gridRowCount = 0;
  var gridColCount = 0;
  final columnsPattern = RegExp(
    r'columns:\s*\{\s*xs:\s*4,\s*sm:\s*4,\s*md:\s*8,\s*lg:\s*12\s*\}',
  );
  final spanPattern = RegExp(
    r'span:\s*\{\s*xs:\s*4,\s*sm:\s*4,\s*md:\s*4,\s*lg:\s*4\s*\}',
  );
  var hasColumns = false;
  var hasSpan = false;
  for (final file in files) {
    for (final line in file.readAsLinesSync()) {
      final code = _stripLineComment(line);
      if (code.contains('GridRow(')) {
        gridRowCount++;
      }
      if (code.contains('GridCol(')) {
        gridColCount++;
      }
      if (columnsPattern.hasMatch(code)) {
        hasColumns = true;
      }
      if (spanPattern.hasMatch(code)) {
        hasSpan = true;
      }
    }
  }
  if (gridRowCount == 0 || gridColCount == 0) {
    failures.add('native_ui 下至少一个页面需要使用 GridRow 与 GridCol 构成响应式栅格');
  }
  if (!hasColumns) {
    failures.add(
      'GridRow 的 columns 需要包含 4/8/12 三档（xs: 4, sm: 4, md: 8, lg: 12）',
    );
  }
  if (!hasSpan) {
    failures.add(
      'GridCol 的 span 需要包含 xs/sm/md/lg 均为 4，对应 4/8/12 栏下 1/2/3 列卡片',
    );
  }
}
