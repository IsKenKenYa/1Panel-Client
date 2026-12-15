import 'dart:io';

import 'package:path/path.dart' as p;

/// 禁止新增同名的公开顶层类型。
///
/// 两个不同文件定义同一个类名，调用方拿到哪一个取决于 import 顺序，
/// 属于“同一语义存在两套定义”的来源。条件导入（`if (dart.library...)`）的
/// stub 与 web 实现是同一类型的两种实现，登记在允许清单里。
///
/// 基线文件 `test/scripts/duplicate_type_baseline.txt` 每行 `类型名 定义文件数`，
/// 只允许下调。清单与处理方案见 `docs/development/duplicate_type_inventory.md`。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      p.join(root, 'test/scripts/duplicate_type_baseline.txt');
  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('同名类型基线文件不存在: $baselinePath');
    exitCode = 2;
    return;
  }
  final baseline = _readBaseline(baselineFile);
  if (baseline == null) {
    stderr.writeln('同名类型基线格式错误，每行应为「类型名 定义文件数」: $baselinePath');
    exitCode = 2;
    return;
  }

  final declarations = _scan(Directory(p.join(root, 'lib')));
  final increased = <String>[];
  final decreased = <String>[];
  for (final entry in declarations.entries) {
    if (entry.value.length < 2) {
      continue;
    }
    final name = entry.key;
    if (_allowedDuplicateNames.contains(name)) {
      continue;
    }
    final allowed = baseline[name];
    if (allowed == null) {
      increased.add(
        '$name（新增）定义于 ${entry.value.map((f) => p.relative(f)).join('、')}',
      );
      continue;
    }
    if (entry.value.length > allowed) {
      increased.add(
        '$name 现有 ${entry.value.length} 处定义，基线 $allowed 处：'
        '${entry.value.map((f) => p.relative(f)).join('、')}',
      );
    } else if (entry.value.length < allowed) {
      decreased.add('$name $allowed → ${entry.value.length}');
    }
  }
  for (final entry in baseline.entries) {
    final current = declarations[entry.key]?.length ?? 0;
    if (current < entry.value) {
      if (!decreased.contains('${entry.key} ${entry.value} → $current')) {
        decreased.add('${entry.key} ${entry.value} → $current');
      }
    }
  }

  if (increased.isNotEmpty) {
    stderr.writeln('发现新增的同名公开类型，请先合并或改名：');
    for (final entry in increased) {
      stderr.writeln('  - $entry');
    }
    exitCode = 1;
    return;
  }

  if (decreased.isNotEmpty) {
    stdout.writeln('同名类型数量下降，建议同步下调基线：');
    for (final entry in decreased) {
      stdout.writeln('  - $entry');
    }
  }
  final total = baseline.values.fold<int>(0, (sum, value) => sum + value);
  stdout.writeln('同名类型检查通过：基线内 ${baseline.length} 个名字、共 $total 处定义。');
}

/// 条件导入的同一类型：stub 与 web 实现同名是设计如此。
const Set<String> _allowedDuplicateNames = <String>{
  'BrowserDocumentService',
  'BrowserFileOperations',
  'BrowserLogStore',
  'BrowserPasswordAutofill',
  'BrowserVault',
};

final _declarationPattern = RegExp(
  r'^(?:abstract |base |final |sealed )?(?:class|enum|mixin|typedef)\s+([A-Za-z_][A-Za-z0-9_]*)',
);

Map<String, List<String>> _scan(Directory libDir) {
  final declarations = <String, List<String>>{};
  if (!libDir.existsSync()) {
    return declarations;
  }
  for (final file
      in libDir.listSync(recursive: true, followLinks: false).whereType<File>()) {
    if (!file.path.endsWith('.dart')) {
      continue;
    }
    final name = p.basename(file.path);
    if (name.endsWith('.g.dart') || name.endsWith('.freezed.dart')) {
      continue;
    }
    for (final line in file.readAsLinesSync()) {
      final match = _declarationPattern.firstMatch(line);
      if (match == null) {
        continue;
      }
      final typeName = match.group(1)!;
      if (typeName.startsWith('_')) {
        continue;
      }
      declarations.putIfAbsent(typeName, () => <String>[]).add(file.path);
    }
  }
  return declarations;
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
    if (count == null || count < 2) {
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
