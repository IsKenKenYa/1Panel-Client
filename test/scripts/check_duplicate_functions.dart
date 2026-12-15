import 'dart:io';

import 'package:path/path.dart' as p;

/// 冻结逐字符相同的函数体。
///
/// 判定方式：在 `lib/` 的 Dart 文件里找出带方法体的函数，把方法体压成单行
/// （去掉空白与行内注释），要求至少包含三条语句才参与统计。同一个函数名
/// 在多个文件里出现完全相同的函数体时算一组重复。
///
/// 只覆盖逐字符相同的函数体；语义相同但写法不同的重复发现不了，因此这项
/// 检查不能代替人工阅读。
///
/// 基线文件 `test/scripts/duplicate_function_baseline.txt` 每行「函数名 组内文件数」，
/// 只允许下调。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      p.join(root, 'test/scripts/duplicate_function_baseline.txt');
  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('重复函数基线不存在: $baselinePath');
    exitCode = 2;
    return;
  }
  final baseline = <String, int>{};
  for (final line in baselineFile.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length != 2) {
      stderr.writeln('基线格式应为「函数名 组内文件数」: $trimmed');
      exitCode = 2;
      return;
    }
    final count = int.tryParse(parts.last);
    if (count == null || count < 2) {
      stderr.writeln('基线数量必须是不小于 2 的整数: $trimmed');
      exitCode = 2;
      return;
    }
    baseline[parts.first] = count;
  }

  final groups = _scan(root);
  final failures = <String>[];
  for (final group in groups.entries) {
    final allowed = baseline[group.key];
    if (allowed == null) {
      failures.add('${group.key} 有 ${group.value.length} 处相同实现，但没有登记基线');
      for (final file in group.value) {
        failures.add('    $file');
      }
      continue;
    }
    if (group.value.length > allowed) {
      failures.add(
        '${group.key} 现有 ${group.value.length} 处相同实现，基线允许 $allowed 处',
      );
      for (final file in group.value) {
        failures.add('    $file');
      }
    }
  }

  if (failures.isNotEmpty) {
    stderr.writeln('重复函数检查失败：');
    for (final failure in failures) {
      stderr.writeln('  - $failure');
    }
    stderr.writeln('处理方式：提取共享实现，或在确认必须成对存在时登记基线并写明原因。');
    exitCode = 1;
    return;
  }

  final shrunk = <String>[];
  for (final entry in baseline.entries) {
    final actual = groups[entry.key]?.length ?? 0;
    if (actual < entry.value) {
      shrunk.add('${entry.key} ${entry.value} → $actual');
    }
  }
  if (shrunk.isNotEmpty) {
    stdout.writeln('重复数量下降，建议同步下调基线：');
    for (final entry in shrunk) {
      stdout.writeln('  - $entry');
    }
  }
  stdout.writeln('重复函数检查通过：${groups.length} 个已知分组。');
}

/// 框架与生成代码里天然重复的方法名，不参与判定。
const Set<String> _frameworkMethodNames = <String>{
  'initState',
  'dispose',
  'build',
  'toJson',
  'fromJson',
  'props',
  'toString',
  'didUpdateWidget',
  'didChangeDependencies',
  'createState',
};

final RegExp _methodStart = RegExp(
  r'^  (?:Future|Stream|void|bool|int|double|String|dynamic|Widget|Color|IconData|Map|List|Set|T|R)[A-Za-z0-9_<>?, ]*? ([A-Za-z_][A-Za-z0-9_]*)\([^;]*$',
);

Map<String, List<String>> _scan(String root) {
  final files = <String, String>{};
  for (final file
      in Directory(p.join(root, 'lib')).listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.dart') ||
        file.path.endsWith('.g.dart') ||
        file.path.endsWith('.freezed.dart')) {
      continue;
    }
    files[p.relative(file.path, from: root)] = file.readAsStringSync();
  }

  final byBody = <String, List<String>>{};
  for (final entry in files.entries) {
    final lines = entry.value.split('\n');
    for (var index = 0; index < lines.length; index++) {
      final match = _methodStart.firstMatch(lines[index]);
      if (match == null) {
        continue;
      }
      final name = match.group(1)!;
      if (_frameworkMethodNames.contains(name)) {
        continue;
      }
      final body = StringBuffer();
      var depth = 0;
      var started = false;
      var cursor = index;
      while (cursor < lines.length) {
        final line = lines[cursor];
        body.write(line.replaceAll(RegExp(r'\s+'), ' ').trim());
        if (line.contains('{')) {
          started = true;
        }
        depth += line.split('{').length - 1;
        depth -= line.split('}').length - 1;
        if (started && depth <= 0) {
          break;
        }
        cursor++;
        if (cursor - index > 60) {
          break;
        }
      }
      if (!started) {
        continue;
      }
      final normalized = body.toString().replaceAll(RegExp(r'//[^/]*'), '');
      // 只统计方法体内部的语句：切掉签名里的第一个 `{` 之前的部分。
      final bodyStart = normalized.indexOf('{');
      if (bodyStart < 0) {
        continue;
      }
      final bodyStatements =
          normalized.substring(bodyStart + 1).split(';').length - 1;
      if (bodyStatements < 3) {
        continue;
      }
      byBody
          .putIfAbsent(normalized, () => <String>[])
          .add('$name|${entry.key}');
    }
  }

  final groups = <String, List<String>>{};
  for (final entry in byBody.entries) {
    if (entry.value.length < 2) {
      continue;
    }
    final names = entry.value.map((item) => item.split('|').first).toSet();
    if (names.length != 1) {
      continue;
    }
    groups[names.first] = entry.value
        .map((item) => item.split('|')[1])
        .toList(growable: false);
  }
  return groups;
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
