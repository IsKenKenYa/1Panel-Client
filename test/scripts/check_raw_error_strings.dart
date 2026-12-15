import 'dart:io';

import 'package:path/path.dart' as p;

/// 冻结「把原始异常文本直接放进界面状态」的写法。
///
/// 判定方式：在 `lib/` 的 Dart 文件里找形如 `_error = e.toString()` 的字段赋值。
/// 这类写法会把 `Exception: xxx` 原样显示给用户，绕过了
/// `lib/core/utils/error_message_utils.dart` 的类型翻译与截断。
///
/// 只认字段名以 `_` 开头且以 `error` 结尾的赋值；局部变量（例如
/// `final errorMsg = e.toString();` 用于判断取消状态）不在范围内。
///
/// 基线文件 `test/scripts/raw_error_strings_baseline.txt` 每行「文件路径 数量」，
/// 只允许下调。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      p.join(root, 'test/scripts/raw_error_strings_baseline.txt');
  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('原始错误文本基线不存在: $baselinePath');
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
      stderr.writeln('基线格式应为「文件路径 数量」: $trimmed');
      exitCode = 2;
      return;
    }
    final count = int.tryParse(parts.last);
    if (count == null || count < 1) {
      stderr.writeln('基线数量必须是不小于 1 的整数: $trimmed');
      exitCode = 2;
      return;
    }
    baseline[parts.first] = count;
  }

  final occurrences = _scan(root);
  final failures = <String>[];
  for (final entry in occurrences.entries) {
    final allowed = baseline[entry.key];
    if (allowed == null) {
      failures.add('${entry.key} 有 ${entry.value} 处原始错误文本赋值，但没有登记基线');
      continue;
    }
    if (entry.value > allowed) {
      failures.add('${entry.key} 现有 ${entry.value} 处，基线允许 $allowed 处');
    }
  }

  final removable = <String>[];
  for (final entry in baseline.entries) {
    final actual = occurrences[entry.key] ?? 0;
    if (actual < entry.value) {
      removable.add('${entry.key} ${entry.value} → $actual');
    }
  }

  if (failures.isNotEmpty) {
    stderr.writeln('原始错误文本检查失败：');
    for (final failure in failures) {
      stderr.writeln('  - $failure');
    }
    stderr.writeln('改用 ErrorMessageUtils.userFacingMessage(error) 处理异常。');
    exitCode = 1;
    return;
  }

  if (removable.isNotEmpty) {
    stdout.writeln('原始错误文本数量下降，建议同步下调基线：');
    for (final entry in removable) {
      stdout.writeln('  - $entry');
    }
  }
  final total = occurrences.values.fold<int>(0, (sum, value) => sum + value);
  stdout.writeln('原始错误文本检查通过：当前存量 $total 处。');
}

final RegExp _pattern =
    RegExp(r'(_[a-zA-Z0-9]*[Ee]rror)\s*=\s*[^;\n]*\.toString\(\)');

Map<String, int> _scan(String root) {
  final libDir = Directory(p.join(root, 'lib'));
  final result = <String, int>{};
  if (!libDir.existsSync()) {
    return result;
  }
  for (final entity in libDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final name = p.basename(entity.path);
    if (name.endsWith('.g.dart') || name.endsWith('.freezed.dart')) {
      continue;
    }
    var count = 0;
    for (final line in entity.readAsLinesSync()) {
      if (line.trimLeft().startsWith('//')) {
        continue;
      }
      if (_pattern.hasMatch(line)) {
        count += 1;
      }
    }
    if (count > 0) {
      result[p.relative(entity.path, from: root)] = count;
    }
  }
  return result;
}

String? _argumentValue(List<String> args, String flag) {
  for (var index = 0; index < args.length; index += 1) {
    if (args[index] == flag && index + 1 < args.length) {
      return args[index + 1];
    }
  }
  return null;
}
