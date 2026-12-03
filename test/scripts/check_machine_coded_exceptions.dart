import 'dart:io';

import 'package:path/path.dart' as p;

/// 禁止把机器编码当成异常文本来抛。
///
/// 以前出现过 `throw Exception('cannot_download_directory')` 与
/// `throw StateError('No API config available')` 这类写法：异常文本是给程序读的
/// 编码，上层靠比对文本判断分支，改一个字就静默失效，用户还会看到原始编码。
///
/// 现在要求：跨层判断一律用专门异常类型；确实需要文本时用完整的中文说明。
/// 判定规则：`Exception('...')`、`StateError('...')`、`ArgumentError('...')`
/// 的文本如果只由小写字母、数字与下划线组成，视为机器编码。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final libDir = Directory(p.join(root, 'lib'));
  if (!libDir.existsSync()) {
    stderr.writeln('代码目录不存在: ${libDir.path}');
    exitCode = 2;
    return;
  }

  final pattern = RegExp(r"(Exception|StateError|ArgumentError)\('([a-z0-9_]+)'\)");
  final violations = <String>[];

  for (final entity in libDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final name = p.basename(entity.path);
    if (name.endsWith('.g.dart') || name.endsWith('.freezed.dart')) {
      continue;
    }
    final lines = entity.readAsLinesSync();
    for (var index = 0; index < lines.length; index += 1) {
      final match = pattern.firstMatch(lines[index]);
      if (match == null) {
        continue;
      }
      violations.add(
        '${p.relative(entity.path, from: root)}:${index + 1} '
        '(${match.group(1)}: ${match.group(2)})',
      );
    }
  }

  if (violations.isNotEmpty) {
    stderr.writeln('发现机器编码形式的异常文本：');
    for (final violation in violations) {
      stderr.writeln('  - $violation');
    }
    stderr.writeln('改用专门异常类型；需要文本时写完整中文说明。');
    exitCode = 1;
    return;
  }
  stdout.writeln('机器编码异常文本检查通过：0 处。');
}
