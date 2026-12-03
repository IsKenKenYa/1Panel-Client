import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查 `lib/` 顶层目录与残留目录。
///
/// 顶层目录必须全部在允许清单内，避免再次出现 `lib/pages`、`lib/widgets`
/// 这类历史遗留入口。清单调整需要同步更新 `docs/development/architecture_map.md`。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final libDir = Directory(p.join(root, 'lib'));
  if (!libDir.existsSync()) {
    stderr.writeln('代码目录不存在: ${libDir.path}');
    exitCode = 2;
    return;
  }

  final violations = <String>[];
  final pending = <String>[];
  final directories = libDir.listSync(followLinks: false).whereType<Directory>();
  for (final directory in directories) {
    final name = p.basename(directory.path);
    if (_allowedTopLevelDirectories.contains(name)) {
      continue;
    }
    if (_pendingMigrationDirectories.containsKey(name)) {
      pending.add('lib/$name：${_pendingMigrationDirectories[name]}');
      continue;
    }
    violations.add('lib/$name 不在允许的顶层目录清单内');
  }

  for (final forbidden in _forbiddenPaths) {
    if (FileSystemEntity.typeSync(p.join(root, forbidden)) !=
        FileSystemEntityType.notFound) {
      violations.add('$forbidden 已被移除，不应重新创建');
    }
  }

  if (violations.isNotEmpty) {
    stderr.writeln('lib 目录布局不符合约定：');
    for (final violation in violations) {
      stderr.writeln('  - $violation');
    }
    exitCode = 1;
    return;
  }

  for (final entry in pending) {
    stdout.writeln('待迁移目录：$entry');
  }
  stdout.writeln(
    'lib 目录布局检查通过：顶层目录 ${directories.length} 个。',
  );
}

/// `lib/` 允许的顶层目录，每一项都在 `docs/development/architecture_map.md` 有职责说明。
const Set<String> _allowedTopLevelDirectories = <String>{
  'api',
  'config',
  'core',
  'data',
  'features',
  'l10n',
  'shared',
  'ui',
};

/// 尚未迁移完成的历史目录，迁移后从本表删除并加入 `_forbiddenPaths`。
const Map<String, String> _pendingMigrationDirectories = <String, String>{
  'widgets': '按用途迁入 shared/widgets 或所属 feature，见 T-B01',
};

/// 已经删除的目录，出现即视为回归。
const List<String> _forbiddenPaths = <String>[
  'lib/pages',
  'lib/ui/mobile',
];
