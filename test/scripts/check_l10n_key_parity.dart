import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查两份 ARB 的键集合是否一致。
///
/// 生成代码以英文 ARB 为模板；中文 ARB 少一个键时，运行时会出现「该语言缺少
/// 这条文案」的隐式回退，界面上看不出问题，翻译却漏掉了。反过来中文多出的键不会
/// 进入生成类，属于写了没人用的文案。
///
/// 判定：只比较不以 `@` 开头的键（`@` 开头是元数据）。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final enFile = File(p.join(root, 'lib', 'l10n', 'app_en.arb'));
  final zhFile = File(p.join(root, 'lib', 'l10n', 'app_zh.arb'));
  if (!enFile.existsSync() || !zhFile.existsSync()) {
    stderr.writeln('找不到 ARB 文件：lib/l10n/app_en.arb 或 app_zh.arb');
    exitCode = 2;
    return;
  }

  final enKeys = _keysOf(enFile);
  final zhKeys = _keysOf(zhFile);
  final onlyEn = enKeys.difference(zhKeys).toList()..sort();
  final onlyZh = zhKeys.difference(enKeys).toList()..sort();

  if (onlyEn.isEmpty && onlyZh.isEmpty) {
    stdout.writeln('本地化键集合一致：各 ${enKeys.length} 个。');
    return;
  }

  if (onlyEn.isNotEmpty) {
    stderr.writeln('英文有、中文缺的键（运行时回退到英文）：${onlyEn.length} 个');
    for (final key in onlyEn) {
      stderr.writeln('  - $key');
    }
  }
  if (onlyZh.isNotEmpty) {
    stderr.writeln('中文有、英文缺的键（不会进入生成类）：${onlyZh.length} 个');
    for (final key in onlyZh) {
      stderr.writeln('  - $key');
    }
  }
  exitCode = 1;
}

Set<String> _keysOf(File file) {
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, dynamic>) {
    stderr.writeln('ARB 内容结构异常: ${file.path}');
    exitCode = 2;
    return const <String>{};
  }
  return decoded.keys
      .where((key) => !key.startsWith('@'))
      .toSet();
}
