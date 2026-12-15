import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查 `lib/` 下没有其他文件引用的 Dart 文件。
///
/// 判定方式：一个文件的文件名（去掉 `.dart`）如果没有出现在任何其他 `lib/`
/// 文件的内容里，就认为 `lib/` 内部没有引用它。这种判定覆盖 import、export、
/// part 与字符串拼接出的路径；本仓没有反射获取类型的用法。
///
/// 允许清单 `test/scripts/unreferenced_file_allowlist.txt` 每行
/// `文件|原因`，用于登记确实应当保留的孤立文件：入口文件、条件导入的桩与实现、
/// 只在测试里引用的调试页面、与原生通道成对存在但尚未启用的桥接类。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final allowlistPath = _argumentValue(args, '--allowlist-file') ??
      p.join(root, 'test/scripts/unreferenced_file_allowlist.txt');
  final allowlistFile = File(allowlistPath);
  if (!allowlistFile.existsSync()) {
    stderr.writeln('允许清单不存在: $allowlistPath');
    exitCode = 2;
    return;
  }
  final allowlist = <String, String>{};
  for (final line in allowlistFile.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    final separator = trimmed.indexOf('|');
    if (separator < 0) {
      stderr.writeln('允许清单格式应为「文件|原因」: $trimmed');
      exitCode = 2;
      return;
    }
    allowlist[trimmed.substring(0, separator).trim()] =
        trimmed.substring(separator + 1).trim();
  }

  final libFiles = <String, String>{};
  for (final file
      in Directory(p.join(root, 'lib')).listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.dart') ||
        file.path.endsWith('.g.dart') ||
        file.path.endsWith('.freezed.dart')) {
      continue;
    }
    libFiles[p.relative(file.path, from: root)] = file.readAsStringSync();
  }

  final orphans = <String>[];
  for (final entry in libFiles.entries) {
    final base = p.basenameWithoutExtension(entry.key);
    var referenced = false;
    for (final other in libFiles.entries) {
      if (other.key == entry.key) {
        continue;
      }
      if (other.value.contains(base)) {
        referenced = true;
        break;
      }
    }
    if (!referenced) {
      orphans.add(entry.key);
    }
  }
  orphans.sort();

  final unexpected = orphans.where((file) => !allowlist.containsKey(file)).toList();
  final stale = allowlist.keys.where((file) => !orphans.contains(file)).toList();

  if (unexpected.isNotEmpty) {
    stderr.writeln('以下文件在 lib/ 内部没有引用，也没有登记在允许清单里：');
    for (final file in unexpected) {
      stderr.writeln('  - $file');
    }
    stderr.writeln('确认要保留时，在 ${p.basename(allowlistPath)} 里写「文件|原因」。');
    exitCode = 1;
    return;
  }
  if (stale.isNotEmpty) {
    stdout.writeln('以下允许清单条目已不再孤立，建议从清单移除：');
    for (final file in stale) {
      stdout.writeln('  - $file');
    }
  }
  stdout.writeln('孤立文件检查通过：${orphans.length} 个已登记，0 个未登记。');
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
