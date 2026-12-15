import 'dart:io';

import 'package:path/path.dart' as p;

Future<void> main(List<String> args) async {
  final root = Directory.current.absolute.path;
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      p.join(root, 'test/scripts/architecture_boundaries_baseline.txt');
  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('架构边界基线文件不存在: $baselinePath');
    exitCode = 2;
    return;
  }
  final baseline = _readBaseline(baselineFile);
  if (baseline == null) {
    stderr.writeln('架构边界基线文件格式错误: $baselinePath');
    exitCode = 2;
    return;
  }

  final counts = _countBoundaries(Directory(p.join(root, 'lib')));
  final increased = <String>[];
  final decreased = <String>[];
  for (final key in _boundaryKeys) {
    final current = counts[key]!;
    final allowed = baseline[key]!;
    if (current > allowed) {
      increased.add('$key $current > $allowed');
    } else if (current < allowed) {
      decreased.add('$key $current < $allowed');
    }
  }

  if (increased.isNotEmpty) {
    stderr.writeln(
      '架构边界依赖增加: ${increased.join('，')}。请迁移到 shared/core，或经评审后调整基线。',
    );
    exitCode = 1;
    return;
  }
  if (decreased.isNotEmpty) {
    stdout.writeln('架构边界依赖下降: ${decreased.join('，')}。建议下调对应基线。');
  }
  stdout.writeln(
    '架构边界检查通过: feature_to_shell ${counts['feature_to_shell']}/${baseline['feature_to_shell']}，'
    'core_to_features ${counts['core_to_features']}/${baseline['core_to_features']}，'
    'feature_reexport_core ${counts['feature_reexport_core']}/${baseline['feature_reexport_core']}。',
  );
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
    final key = parts.first;
    if (!_boundaryKeys.contains(key)) {
      return null;
    }
    if (values.containsKey(key)) {
      return null;
    }
    final value = int.tryParse(parts.last);
    if (value == null || value < 0) {
      return null;
    }
    values[key] = value;
  }
  if (values.length != _boundaryKeys.length) {
    return null;
  }
  return values;
}

const Set<String> _boundaryKeys = <String>{
  'feature_to_shell',
  'core_to_features',
  'feature_reexport_core',
};

Map<String, int> _countBoundaries(Directory libDir) {
  var featureToShell = 0;
  var coreToFeatures = 0;
  var featureReexportCore = 0;
  if (!libDir.existsSync()) {
    return <String, int>{
      'feature_to_shell': 0,
      'core_to_features': 0,
      'feature_reexport_core': 0,
    };
  }

  final featureRoot = p.join(libDir.absolute.path, 'features');
  final coreRoot = p.join(libDir.absolute.path, 'core');
  final shellRoot = p.join(featureRoot, 'shell');

  for (final entity in libDir.listSync(recursive: true, followLinks: false)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final source = p.normalize(entity.absolute.path);
    if (p.isWithin(featureRoot, source)) {
      featureReexportCore += _coreExportsOf(entity).length;
    }
    final imports = _importsOf(entity);
    for (final import in imports) {
      final target = _resolveImport(root: libDir.parent.absolute.path, source: source, import: import);
      if (target == null) {
        continue;
      }
      final normalizedTarget = p.normalize(target);
      final sourceInFeatures = p.isWithin(featureRoot, source);
      final sourceInShell = p.isWithin(shellRoot, source);
      final targetInShell = p.isWithin(shellRoot, normalizedTarget);
      if (sourceInFeatures && !sourceInShell && targetInShell) {
        featureToShell++;
      }
      if (p.isWithin(coreRoot, source) && p.isWithin(featureRoot, normalizedTarget)) {
        coreToFeatures++;
      }
    }
  }

  return <String, int>{
    'feature_to_shell': featureToShell,
    'core_to_features': coreToFeatures,
    'feature_reexport_core': featureReexportCore,
  };
}

/// 功能模块直接转发 `lib/core` 的 export 指令。
///
/// 功能模块转发 core 会让调用方从功能目录取到 core 的能力，形成隐性耦合，
/// 也让 core 的调整需要同步改功能目录。需要共享的能力由调用方直接 import core。
List<String> _coreExportsOf(File file) {
  final exports = <String>[];
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trimLeft();
    if (!trimmed.startsWith('export ')) {
      continue;
    }
    if (!trimmed.contains("'package:onepanel_client/core/")) {
      continue;
    }
    exports.add('${file.path}: $trimmed');
  }
  return exports;
}

List<String> _importsOf(File file) {
  final imports = <String>[];
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trimLeft();
    if (!trimmed.startsWith('import ')) {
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
    imports.add(trimmed.substring(start + 1, end));
  }
  return imports;
}

String? _resolveImport({
  required String root,
  required String source,
  required String import,
}) {
  if (import.startsWith('package:onepanel_client/')) {
    return p.join(root, 'lib', import.substring('package:onepanel_client/'.length));
  }
  if (import.startsWith('package:') || import.startsWith('dart:')) {
    return null;
  }
  return p.normalize(p.join(p.dirname(source), import));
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
