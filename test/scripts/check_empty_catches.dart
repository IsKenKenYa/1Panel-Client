import 'dart:io';

import 'package:path/path.dart' as p;

/// 禁止新增空捕获。
///
/// 空捕获（`catch (...) {}`）会把错误完全吞掉，排查时没有任何线索。
/// 确实需要容忍失败时，写入日志并注明原因。
///
/// 基线文件 `test/scripts/empty_catch_baseline.txt` 记录存量：每行 `路径 数量`。
/// 只允许下降；新增文件或超出基线数量时退出 1。
void main(List<String> args) {
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      p.join(Directory.current.path, 'test/scripts/empty_catch_baseline.txt');
  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('空捕获基线文件不存在: $baselinePath');
    exitCode = 2;
    return;
  }
  final baseline = _readBaseline(baselineFile);
  if (baseline == null) {
    stderr.writeln('空捕获基线文件格式错误，每行应为「路径 数量」: $baselinePath');
    exitCode = 2;
    return;
  }

  final found = _scan(Directory(p.join(Directory.current.path, 'lib')));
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
    stderr.writeln('发现新增空捕获（`catch (...) {}`），请写入日志并说明容忍原因：');
    for (final violation in newViolations) {
      stderr.writeln('  - $violation');
    }
    exitCode = 1;
    return;
  }

  if (decreased.isNotEmpty) {
    stdout.writeln('空捕获数量下降，建议同步下调基线：');
    for (final entry in decreased) {
      stdout.writeln('  - $entry');
    }
  }
  stdout.writeln('空捕获检查通过：当前存量 ${found.values.fold<int>(0, (a, b) => a + b)} 处。');
}

final _emptyCatchPattern = RegExp(
  r'catch\s*\(\s*[^)]*\)\s*\{\s*\}',
  multiLine: true,
  dotAll: true,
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
    final content = file.readAsStringSync();
    final count = _emptyCatchPattern.allMatches(content).length;
    if (count > 0) {
      result[relative] = count;
    }
  }
  return result;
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
