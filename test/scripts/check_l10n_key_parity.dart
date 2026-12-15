import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查两份 ARB 的键集合、占位符与元数据声明是否一致。
///
/// 生成代码以英文 ARB 为模板；中文 ARB 少一个键时，运行时会出现「该语言缺少
/// 这条文案」的隐式回退，界面上看不出问题，翻译却漏掉了。反过来中文多出的键不会
/// 进入生成类，属于写了没人用的文案。
///
/// 占位符同样要一致：同一条文案在两种语言里参数个数不同时，运行时调用会报参数
/// 错误，而静态分析查不出来。
///
/// 英文 ARB 的 `@键.placeholders` 声明必须与正文参数对应：声明多出的参数会成为
/// 生成代码里的必填参数，正文多出的参数会被生成器忽略，两种情况都会让调用方
/// 与文案对不上。
///
/// 判定：只比较不以 `@` 开头的键（`@` 开头是元数据）；占位符从文案正文里提取
/// `{名称}` 与 `{名称, 类型 ...}` 两种写法。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final enFile = File(p.join(root, 'lib', 'l10n', 'app_en.arb'));
  final zhFile = File(p.join(root, 'lib', 'l10n', 'app_zh.arb'));
  if (!enFile.existsSync() || !zhFile.existsSync()) {
    stderr.writeln('找不到 ARB 文件：lib/l10n/app_en.arb 或 app_zh.arb');
    exitCode = 2;
    return;
  }

  final enRaw = _decode(enFile);
  final zhRaw = _decode(zhFile);
  if (enRaw == null || zhRaw == null) {
    exitCode = 2;
    return;
  }
  final en = _valuesOf(enRaw);
  final zh = _valuesOf(zhRaw);
  var failed = false;

  final onlyEn = en.keys.toSet().difference(zh.keys.toSet()).toList()..sort();
  final onlyZh = zh.keys.toSet().difference(en.keys.toSet()).toList()..sort();
  if (onlyEn.isNotEmpty) {
    failed = true;
    stderr.writeln('英文有、中文缺的键（运行时回退到英文）：${onlyEn.length} 个');
    for (final key in onlyEn) {
      stderr.writeln('  - $key');
    }
  }
  if (onlyZh.isNotEmpty) {
    failed = true;
    stderr.writeln('中文有、英文缺的键（不会进入生成类）：${onlyZh.length} 个');
    for (final key in onlyZh) {
      stderr.writeln('  - $key');
    }
  }

  final placeholderDiffs = <String>[];
  for (final key in en.keys.toSet().intersection(zh.keys.toSet())) {
    final enPlaceholders = _placeholdersOf(en[key]!);
    final zhPlaceholders = _placeholdersOf(zh[key]!);
    if (enPlaceholders.length == zhPlaceholders.length &&
        enPlaceholders.difference(zhPlaceholders).isEmpty &&
        zhPlaceholders.difference(enPlaceholders).isEmpty) {
      continue;
    }
    placeholderDiffs.add(
      '$key：英文 ${_describe(enPlaceholders)} / 中文 ${_describe(zhPlaceholders)}',
    );
  }
  if (placeholderDiffs.isNotEmpty) {
    failed = true;
    stderr.writeln('占位符不一致：${placeholderDiffs.length} 条');
    for (final diff in placeholderDiffs) {
      stderr.writeln('  - $diff');
    }
  }

  final metadataDiffs = <String>[];
  for (final key in en.keys) {
    final metadata = enRaw['@$key'];
    if (metadata is! Map<String, dynamic>) {
      continue;
    }
    final placeholders = metadata['placeholders'];
    if (placeholders is! Map<String, dynamic>) {
      continue;
    }
    final declared = placeholders.keys.toSet();
    final actual = _placeholdersOf(en[key]!);
    if (declared.difference(actual).isEmpty &&
        actual.difference(declared).isEmpty) {
      continue;
    }
    metadataDiffs.add(
      '$key：声明 ${_describe(declared)} / 正文 ${_describe(actual)}',
    );
  }
  if (metadataDiffs.isNotEmpty) {
    failed = true;
    stderr.writeln('元数据声明与正文参数不一致：${metadataDiffs.length} 条');
    for (final diff in metadataDiffs) {
      stderr.writeln('  - $diff');
    }
  }

  if (!failed) {
    stdout.writeln(
      '本地化键、占位符与元数据一致：各 ${en.length} 个键。',
    );
    return;
  }
  exitCode = 1;
}

String _describe(Set<String> names) {
  if (names.isEmpty) {
    return '（无参数）';
  }
  final sorted = names.toList()..sort();
  return sorted.map((name) => '{$name}').join();
}

Map<String, dynamic>? _decode(File file) {
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, dynamic>) {
    stderr.writeln('ARB 内容结构异常: ${file.path}');
    return null;
  }
  return decoded;
}

Map<String, String> _valuesOf(Map<String, dynamic> raw) {
  return <String, String>{
    for (final entry in raw.entries)
      if (!entry.key.startsWith('@')) entry.key: '${entry.value}',
  };
}

final RegExp _placeholderPattern = RegExp(r'\{([a-zA-Z_][a-zA-Z0-9_]*)[,}]');

Set<String> _placeholdersOf(String value) {
  final names = <String>{};
  for (final match in _placeholderPattern.allMatches(value)) {
    names.add(match.group(1)!);
  }
  return names;
}
