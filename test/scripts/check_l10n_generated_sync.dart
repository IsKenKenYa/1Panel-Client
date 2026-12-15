import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查 ARB 的键是否都出现在生成文件里。
///
/// `flutter gen-l10n` 是本地化文案进入代码的唯一入口。改了 ARB 却忘了重新生成时，
/// 代码里引用的键会缺成员、编译报错，这种情况容易发现；反过来 ARB 里加了键却没有
/// 重新生成时，编译一切正常，只是那条文案永远拿不到。这个检查把第二种情况拦下来。
///
/// 判定：英文 ARB 的每个非 `@` 键，都必须在 `app_localizations.dart`、
/// `app_localizations_en.dart`、`app_localizations_zh.dart` 里出现对应的成员，
/// 形式为 `String get 名称` 或 `String 名称(`。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final arbFile = File(p.join(root, 'lib', 'l10n', 'app_en.arb'));
  final generatedFiles = <String, File>{
    'app_localizations.dart':
        File(p.join(root, 'lib', 'l10n', 'generated', 'app_localizations.dart')),
    'app_localizations_en.dart': File(
      p.join(root, 'lib', 'l10n', 'generated', 'app_localizations_en.dart'),
    ),
    'app_localizations_zh.dart': File(
      p.join(root, 'lib', 'l10n', 'generated', 'app_localizations_zh.dart'),
    ),
  };

  if (!arbFile.existsSync()) {
    stderr.writeln('找不到英文 ARB 文件: ${arbFile.path}');
    exitCode = 2;
    return;
  }
  for (final entry in generatedFiles.entries) {
    if (!entry.value.existsSync()) {
      stderr.writeln('找不到生成文件: ${entry.value.path}');
      exitCode = 2;
      return;
    }
  }

  final keys = _keysOf(arbFile);
  var failed = false;
  for (final entry in generatedFiles.entries) {
    final content = entry.value.readAsStringSync();
    final missing = <String>[];
    for (final key in keys) {
      if (!_declaresMember(content, key)) {
        missing.add(key);
      }
    }
    if (missing.isEmpty) {
      continue;
    }
    failed = true;
    stderr.writeln('${entry.key} 缺少 ${missing.length} 个键的成员：');
    for (final key in missing.take(20)) {
      stderr.writeln('  - $key');
    }
    if (missing.length > 20) {
      stderr.writeln('  ……共 ${missing.length} 个');
    }
  }

  if (failed) {
    stderr.writeln('请运行 flutter gen-l10n 重新生成后再提交。');
    exitCode = 1;
    return;
  }
  stdout.writeln('本地化生成文件与 ARB 同步：${keys.length} 个键。');
}

Set<String> _keysOf(File file) {
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, dynamic>) {
    stderr.writeln('ARB 内容结构异常: ${file.path}');
    exitCode = 2;
    return const <String>{};
  }
  return decoded.keys.where((key) => !key.startsWith('@')).toSet();
}

bool _declaresMember(String content, String key) {
  return content.contains('String get $key =>') ||
      content.contains('String get $key {') ||
      content.contains('String $key(') ||
      content.contains('String get $key;') ||
      content.contains('String $key(');
}
