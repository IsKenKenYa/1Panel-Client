import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查两份 ARB 的键集合与占位符是否一致。
///
/// 生成代码以英文 ARB 为模板；中文 ARB 少一个键时，运行时会出现「该语言缺少
/// 这条文案」的隐式回退，界面上看不出问题，翻译却漏掉了。反过来中文多出的键不会
/// 进入生成类，属于写了没人用的文案。
///
/// 占位符同样要一致：同一条文案在两种语言里参数个数不同时，运行时调用会报参数
/// 错误，而静态分析查不出来。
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

  final en = _valuesOf(enFile);
  final zh = _valuesOf(zhFile);
  final onlyEn = en.keys.toSet().difference(zh.keys.toSet()).toList()..sort();
  final onlyZh = zh.keys.toSet().difference(en.keys.toSet()).toList()..sort();
  var failed = false;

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
      '$key：英文 ${enPlaceholders.map((name) => '{$name}').join()} / '
      '中文 ${zhPlaceholders.map((name) => '{$name}').join()}',
    );
  }
  if (placeholderDiffs.isNotEmpty) {
    failed = true;
    stderr.writeln('占位符不一致：${placeholderDiffs.length} 条');
    for (final diff in placeholderDiffs) {
      stderr.writeln('  - $diff');
    }
  }

  if (!failed) {
    stdout.writeln('本地化键与占位符一致：各 ${en.length} 个键。');
    return;
  }
  exitCode = 1;
}

Map<String, String> _valuesOf(File file) {
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, dynamic>) {
    stderr.writeln('ARB 内容结构异常: ${file.path}');
    exitCode = 2;
    return const <String, String>{};
  }
  return <String, String>{
    for (final entry in decoded.entries)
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
