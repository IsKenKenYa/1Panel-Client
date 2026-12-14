import 'dart:io';

import 'package:path/path.dart' as p;

/// 冻结功能模块之间的横向依赖。
///
/// 功能模块之间互相 import 会让模块无法独立阅读与测试，也会让一次改动牵动
/// 多个模块。存量记录在 `test/scripts/cross_feature_baseline.txt`，每行格式为
/// `源模块|目标路径 次数`，只允许下调。
///
/// shell 相关的依赖由 `check_architecture_boundaries.dart` 的 `feature_to_shell`
/// 单独统计，本脚本不重复计算。
Future<void> main(List<String> args) async {
  final root = Directory.current.absolute.path;
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      p.join(root, 'test/scripts/cross_feature_baseline.txt');
  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('横向依赖基线文件不存在: $baselinePath');
    exitCode = 2;
    return;
  }
  final baseline = _readBaseline(baselineFile);
  if (baseline == null) {
    stderr.writeln('横向依赖基线格式错误，每行应为「源模块|目标路径 次数」: $baselinePath');
    exitCode = 2;
    return;
  }

  final featureRoot = p.join(root, 'lib/features');
  final counts = _scan(Directory(featureRoot), root);
  final increased = <String>[];
  final decreased = <String>[];
  for (final entry in counts.entries) {
    final allowed = baseline[entry.key] ?? 0;
    if (entry.value > allowed) {
      increased.add('${entry.key} 现有 ${entry.value} 次，基线 $allowed 次');
    } else if (entry.value < allowed) {
      decreased.add('${entry.key} $allowed → ${entry.value}');
    }
  }
  for (final entry in baseline.entries) {
    if (!counts.containsKey(entry.key)) {
      decreased.add('${entry.key} ${entry.value} → 0');
    }
  }

  if (increased.isNotEmpty) {
    stderr.writeln('新增功能模块之间的横向依赖，请先把共用能力迁到 core 或 shared：');
    for (final entry in increased) {
      stderr.writeln('  - $entry');
    }
    exitCode = 1;
    return;
  }

  if (decreased.isNotEmpty) {
    stdout.writeln('横向依赖数量下降，建议同步下调基线：');
    for (final entry in decreased) {
      stdout.writeln('  - $entry');
    }
  }
  stdout.writeln(
    '功能模块横向依赖检查通过：${counts.length} 条边，共 '
    '${counts.values.fold<int>(0, (sum, value) => sum + value)} 处 import。',
  );
}

/// 扫描功能模块之间的 import 与 export。
///
/// 同时解析 `package:onepanel_client/features/...` 与相对路径（如
/// `../settings/providers/settings_provider.dart`），并跳过整行注释。
/// 过去的正则只匹配单引号 package import，相对路径依赖不会被统计。
Map<String, int> _scan(Directory featureRoot, String root) {
  final counts = <String, int>{};
  if (!featureRoot.existsSync()) {
    return counts;
  }
  final featureRootAbs = p.normalize(featureRoot.absolute.path);
  for (final file in featureRoot
      .listSync(recursive: true, followLinks: false)
      .whereType<File>()) {
    if (!file.path.endsWith('.dart')) {
      continue;
    }
    final source = p.normalize(file.absolute.path);
    final relative = p.relative(source, from: featureRootAbs);
    final sourceModule = p.split(relative).first;
    for (final directive in _importsOf(file)) {
      final resolved = _resolveImport(
        root: root,
        source: source,
        directive: directive,
      );
      if (resolved == null || !p.isWithin(featureRootAbs, resolved)) {
        continue;
      }
      final target = p
          .relative(resolved, from: featureRootAbs)
          .replaceAll('\\', '/');
      final targetModule = p.split(target).first;
      if (targetModule == sourceModule) {
        continue;
      }
      if (sourceModule == 'shell' || targetModule == 'shell') {
        continue;
      }
      final key = '$sourceModule|$target';
      counts[key] = (counts[key] ?? 0) + 1;
    }
  }
  return counts;
}

List<String> _importsOf(File file) {
  final directives = <String>[];
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('//') ||
        (!trimmed.startsWith('import ') && !trimmed.startsWith('export '))) {
      continue;
    }
    final start = trimmed.indexOf("'");
    if (start < 0) {
      continue;
    }
    final end = trimmed.indexOf("'", start + 1);
    if (end < 0) {
      continue;
    }
    directives.add(trimmed.substring(start + 1, end));
  }
  return directives;
}

String? _resolveImport({
  required String root,
  required String source,
  required String directive,
}) {
  if (directive.startsWith('package:onepanel_client/')) {
    return p.normalize(
      p.join(root, 'lib', directive.substring('package:onepanel_client/'.length)),
    );
  }
  if (directive.startsWith('package:') || directive.startsWith('dart:')) {
    return null;
  }
  return p.normalize(p.join(p.dirname(source), directive));
}

Map<String, int>? _readBaseline(File file) {
  final values = <String, int>{};
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length != 2) {
      return null;
    }
    final count = int.tryParse(parts.last);
    if (count == null || count < 0) {
      return null;
    }
    if (values.containsKey(parts.first)) {
      return null;
    }
    values[parts.first] = count;
  }
  return values;
}

String? _argumentValue(List<String> args, String name) {
  for (var index = 0; index < args.length; index++) {
    final argument = args[index];
    if (argument == name && index + 1 < args.length) {
      return args[index + 1];
    }
    if (argument.startsWith('$name=')) {
      return argument.substring(name.length + 1);
    }
  }
  return null;
}
