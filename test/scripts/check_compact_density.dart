import 'dart:io';

import 'package:path/path.dart' as p;

/// 冻结 `VisualDensity.compact` 的使用位置。
///
/// 该设置把 Material 的填充命中区从 48 逻辑像素压到 40，视觉上只是间距略紧，
/// 交互上却低于无障碍要求的触控目标下限。存量记录在
/// `test/scripts/compact_density_baseline.txt`，每行格式为 `相对路径 次数`，
/// 只允许下调。
///
/// 新增交互组件需要更紧的间距时，用 `visualDensity: VisualDensity.standard`
/// 或调整 padding，不要复用 compact 密度。
Future<void> main(List<String> args) async {
  final root = Directory.current.absolute.path;
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      p.join(root, 'test/scripts/compact_density_baseline.txt');
  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('紧凑密度基线文件不存在: $baselinePath');
    exitCode = 2;
    return;
  }
  final baseline = _readBaseline(baselineFile);
  if (baseline == null) {
    stderr.writeln('紧凑密度基线格式错误，每行应为「相对路径 次数」: $baselinePath');
    exitCode = 2;
    return;
  }

  final counts = _scan(Directory(p.join(root, 'lib')));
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
    stderr.writeln('紧凑密度使用超出基线，命中区会低于 48 逻辑像素:');
    for (final line in increased) {
      stderr.writeln('  - $line');
    }
    stderr.writeln('请改用 VisualDensity.standard 或调整 padding；确实需要保留时先评估触控目标。');
    exitCode = 1;
    return;
  }

  final total = counts.values.fold<int>(0, (sum, value) => sum + value);
  if (decreased.isNotEmpty) {
    decreased.sort();
    stdout.writeln('紧凑密度使用下降，建议同步下调基线:');
    for (final line in decreased) {
      stdout.writeln('  - $line');
    }
  }
  stdout.writeln('紧凑密度检查通过：$total 处，共 ${counts.length} 个文件。');
}

Map<String, int>? _readBaseline(File file) {
  final counts = <String, int>{};
  for (final rawLine in file.readAsLinesSync()) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) {
      continue;
    }
    final parts = line.split(RegExp(r'\s+'));
    if (parts.length != 2) {
      return null;
    }
    final count = int.tryParse(parts[1]);
    if (count == null) {
      return null;
    }
    counts[parts[0]] = count;
  }
  return counts;
}

Map<String, int> _scan(Directory libRoot) {
  final counts = <String, int>{};
  if (!libRoot.existsSync()) {
    return counts;
  }
  for (final entity in libRoot.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final content = entity.readAsStringSync();
    final occurrences = _countOccurrences(content);
    if (occurrences == 0) {
      continue;
    }
    final relative = p.relative(entity.path, from: Directory.current.absolute.path);
    counts[relative.replaceAll('\\', '/')] = occurrences;
  }
  return counts;
}

int _countOccurrences(String content) {
  var count = 0;
  var index = content.indexOf('VisualDensity.compact');
  while (index != -1) {
    count++;
    index = content.indexOf('VisualDensity.compact', index + 1);
  }
  return count;
}

String? _argumentValue(List<String> args, String name) {
  for (var i = 0; i < args.length - 1; i++) {
    if (args[i] == name) {
      return args[i + 1];
    }
  }
  return null;
}
