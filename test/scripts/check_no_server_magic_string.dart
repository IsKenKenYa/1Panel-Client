import 'dart:io';

import 'package:path/path.dart' as p;

/// 禁止在 `lib/` 里出现「未配置服务器」的历史异常文本。
///
/// 以前取客户端失败时抛 `StateError('No API config available')`，上层用
/// `e.toString().contains(...)` 判断，异常文本成了跨层的隐式约定：改一个字就
/// 会让所有判断静默失效。现在统一抛 `NoServerConfiguredException`，调用方按类
/// 型判断，这条文本不再需要出现在代码里。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final libDir = Directory(p.join(root, 'lib'));
  if (!libDir.existsSync()) {
    stderr.writeln('代码目录不存在: ${libDir.path}');
    exitCode = 2;
    return;
  }

  const forbidden = 'No API config available';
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
      if (lines[index].contains(forbidden)) {
        violations.add('${p.relative(entity.path, from: root)}:${index + 1}');
      }
    }
  }

  if (violations.isNotEmpty) {
    stderr.writeln('发现「未配置服务器」的历史异常文本：');
    for (final violation in violations) {
      stderr.writeln('  - $violation');
    }
    stderr.writeln('改用 NoServerConfiguredException，并按类型判断。');
    exitCode = 1;
    return;
  }
  stdout.writeln('未配置服务器异常文本检查通过：0 处。');
}
