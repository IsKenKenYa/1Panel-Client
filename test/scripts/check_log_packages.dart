import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查日志调用是否都带包名。
///
/// `appLogger.d('...')` 这类不带包名的调用无法按模块过滤，日志里只剩一条
/// 不知道出处的消息。全部改用 `dWithPackage('包名', '...')` 形式。
///
/// 基线文件 `test/scripts/log_package_baseline.txt` 记录存量：每行 `路径 数量`，
/// 只允许下降。
void main(List<String> args) {
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      p.join(Directory.current.path, 'test/scripts/log_package_baseline.txt');
  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('日志包名基线文件不存在: $baselinePath');
    exitCode = 2;
    return;
  }
  final baseline = _readBaseline(baselineFile);
  if (baseline == null) {
    stderr.writeln('日志包名基线文件格式错误，每行应为「路径 数量」: $baselinePath');
    exitCode = 2;
    return;
  }

  final found = _scan(Directory(p.join(Directory.current.path, 'lib')));
  final stalePackages = _findStaleFeaturePackages(
    Directory(p.join(Directory.current.path, 'lib')),
  );
  if (stalePackages.isNotEmpty) {
    stderr.writeln('核心层与数据层的日志包名不应再使用 features.* 前缀：');
    for (final item in stalePackages) {
      stderr.writeln('  - $item');
    }
    exitCode = 1;
    return;
  }
  final newViolations = <String>[];
  final decreased = <String>[];
  for (final entry in found.entries) {
    final allowed = baseline[entry.key] ?? 0;
    if (entry.value > allowed) {
      newViolations.add('${entry.key} 现有 ${entry.value} 处，基线 $allowed 处');
    } else if (entry.value < allowed) {
      decreased.add('${entry.key} $allowed → ${entry.value}');
    }
  }
  for (final entry in baseline.entries) {
    if (!found.containsKey(entry.key) && entry.value > 0) {
      decreased.add('${entry.key} ${entry.value} → 0');
    }
  }

  if (newViolations.isNotEmpty) {
    stderr.writeln('发现不带包名的日志调用，请改用 xWithPackage：');
    for (final violation in newViolations) {
      stderr.writeln('  - $violation');
    }
    exitCode = 1;
    return;
  }

  if (decreased.isNotEmpty) {
    stdout.writeln('不带包名的日志调用数量下降，建议同步下调基线：');
    for (final entry in decreased) {
      stdout.writeln('  - $entry');
    }
  }
  final total = found.values.fold<int>(0, (sum, count) => sum + count);
  stdout.writeln('日志包名检查通过：当前存量 $total 处。');
}

final _bareLoggerPattern = RegExp(
  r'appLogger\.(?:d|i|w|e|t|f)\(',
);

Map<String, int> _scan(Directory libDir) {
  final result = <String, int>{};
  if (!libDir.existsSync()) {
    return result;
  }
  for (final file
      in libDir.listSync(recursive: true, followLinks: false).whereType<File>()) {
    if (!file.path.endsWith('.dart')) {
      continue;
    }
    final relative = p.relative(file.path, from: Directory.current.path);
    final count = _bareLoggerPattern.allMatches(file.readAsStringSync()).length;
    if (count > 0) {
      result[relative] = count;
    }
  }
  return result;
}

final _staleFeaturePackagePattern = RegExp(
  r'''WithPackage\(\s*['"]features\.[a-z_]+''',
);

/// 服务迁入核心层或数据层后，日志包名要跟随新位置；仍在 `lib/core` 与
/// `lib/data` 里使用 `features.*` 前缀说明搬迁时漏改了包名。
List<String> _findStaleFeaturePackages(Directory libDir) {
  final stale = <String>[];
  if (!libDir.existsSync()) {
    return stale;
  }
  for (final file
      in libDir.listSync(recursive: true, followLinks: false).whereType<File>()) {
    if (!file.path.endsWith('.dart')) {
      continue;
    }
    final relative = p
        .relative(file.path, from: Directory.current.path)
        .replaceAll('\\', '/');
    if (!relative.startsWith('lib/core/') && !relative.startsWith('lib/data/')) {
      continue;
    }
    final lines = file.readAsLinesSync();
    for (var index = 0; index < lines.length; index++) {
      if (lines[index].trimLeft().startsWith('//')) {
        continue;
      }
      if (_staleFeaturePackagePattern.hasMatch(lines[index])) {
        stale.add('$relative:${index + 1} 日志包名仍以 features.* 开头');
      }
    }
  }
  return stale;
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
