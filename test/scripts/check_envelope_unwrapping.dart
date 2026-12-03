import 'dart:io';

import 'package:path/path.dart' as p;

/// 冻结 API 客户端里手工解信封的写法。
///
/// 统一入口是 `lib/api/v2/api_response_parser.dart`：`asMap`、`asList`、
/// `asMapOrNull` 等已经处理了 `{code, message, data}` 信封、根 map 回退与
/// 空值兜底。客户端里再写 `response.data?['data']` 或 `response.data as Map`
/// 会把信封假设扩散到每个方法，改一处信封规则要改几十个文件。
///
/// 基线文件 `test/scripts/envelope_unwrapping_baseline.txt` 每行「文件 数量」，
/// 只允许下调。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      p.join(root, 'test/scripts/envelope_unwrapping_baseline.txt');
  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('信封解包基线文件不存在: $baselinePath');
    exitCode = 2;
    return;
  }
  final baseline = _readBaseline(baselineFile);
  if (baseline == null) {
    stderr.writeln('信封解包基线格式错误，每行应为「文件 数量」: $baselinePath');
    exitCode = 2;
    return;
  }

  final found = _scan(Directory(p.join(root, 'lib/api/v2')));
  final increased = <String>[];
  final decreased = <String>[];
  for (final entry in found.entries) {
    final allowed = baseline[entry.key] ?? 0;
    if (entry.value > allowed) {
      increased.add('${entry.key} 现有 ${entry.value} 处，基线 $allowed 处');
    } else if (entry.value < allowed) {
      decreased.add('${entry.key} $allowed → ${entry.value}');
    }
  }
  for (final entry in baseline.entries) {
    if (!found.containsKey(entry.key) && entry.value > 0) {
      decreased.add('${entry.key} ${entry.value} → 0');
    }
  }

  if (increased.isNotEmpty) {
    stderr.writeln('新增手工解信封，请改用 ApiResponseParser：');
    for (final entry in increased) {
      stderr.writeln('  - $entry');
    }
    exitCode = 1;
    return;
  }
  if (decreased.isNotEmpty) {
    stdout.writeln('手工解信封数量下降，建议同步下调基线：');
    for (final entry in decreased) {
      stdout.writeln('  - $entry');
    }
  }
  final total = found.values.fold<int>(0, (sum, value) => sum + value);
  stdout.writeln('信封解包检查通过：当前存量 $total 处。');
}

/// 只匹配「从 HTTP 响应载荷里取 data」的写法，不管列表元素的类型断言。
final _dataIndexPattern = RegExp(
  r'''response\.data\??\?*\[['"]data['"]\]''',
);
final _dataCastPattern = RegExp(
  r'response\.data as (?:Map|List)(?:<[^>]*>)?',
);

Map<String, int> _scan(Directory clientsDir) {
  final counts = <String, int>{};
  if (!clientsDir.existsSync()) {
    return counts;
  }
  for (final file in clientsDir.listSync().whereType<File>()) {
    if (!file.path.endsWith('.dart') || file.path.endsWith('.g.dart')) {
      continue;
    }
    final relative = p.relative(file.path, from: Directory.current.path);
    final content = file.readAsStringSync();
    final count = _dataIndexPattern.allMatches(content).length +
        _dataCastPattern.allMatches(content).length;
    if (count > 0) {
      counts[relative] = count;
    }
  }
  return counts;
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
