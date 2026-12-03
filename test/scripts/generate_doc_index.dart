import 'dart:io';

import 'package:path/path.dart' as p;

/// 生成 `docs/development/index.md` 文档索引。
///
/// 用法：
///   dart run test/scripts/generate_doc_index.dart           # 写入索引
///   dart run test/scripts/generate_doc_index.dart --check    # 只校验，索引过期时退出 1
void main(List<String> args) {
  final checkOnly = args.contains('--check');
  final root = Directory.current.absolute.path;
  final docsRoot = Directory(p.join(root, 'docs/development'));
  if (!docsRoot.existsSync()) {
    stderr.writeln('文档目录不存在: ${docsRoot.path}');
    exitCode = 2;
    return;
  }

  final content = _buildIndex(docsRoot);
  final indexPath = p.join(docsRoot.path, 'index.md');
  final indexFile = File(indexPath);

  if (checkOnly) {
    if (!indexFile.existsSync()) {
      stderr.writeln('文档索引不存在: $indexPath');
      stderr.writeln('请运行: dart run test/scripts/generate_doc_index.dart');
      exitCode = 1;
      return;
    }
    if (indexFile.readAsStringSync() != content) {
      stderr.writeln('文档索引已过期: $indexPath');
      stderr.writeln('请运行: dart run test/scripts/generate_doc_index.dart');
      exitCode = 1;
      return;
    }
    stdout.writeln('文档索引与目录结构一致。');
    return;
  }

  indexFile.writeAsStringSync(content);
  stdout.writeln('文档索引已更新: $indexPath');
}

String _buildIndex(Directory docsRoot) {
  final topLevel = _topLevelDocs(docsRoot);
  final modules = _moduleDocs(docsRoot);
  final archived = _archiveDocs(docsRoot);

  final buffer = StringBuffer()
    ..writeln('# 开发文档索引')
    ..writeln()
    ..writeln('> 本文件由 `test/scripts/generate_doc_index.dart` 生成，请勿手工编辑。')
    ..writeln('> 校验命令：`dart run test/scripts/generate_doc_index.dart --check`')
    ..writeln()
    ..writeln('## 治理与现行文档')
    ..writeln()
    ..writeln('| 文档 | 行数 | 标题 |')
    ..writeln('| --- | --- | --- |');
  for (final doc in topLevel) {
    buffer.writeln('| `${doc.relativePath}` | ${doc.lineCount} | ${doc.title} |');
  }

  buffer
    ..writeln()
    ..writeln('## 模块文档')
    ..writeln()
    ..writeln('模块文档按目录聚合。模块当前状态以 `modules/阶段总计划.md` 为准，')
    ..writeln('各模块目录下的索引与设计文档只作为背景与证据。')
    ..writeln()
    ..writeln('| 模块目录 | 文档数 | 入口文档 |')
    ..writeln('| --- | --- | --- |');
  for (final module in modules) {
    buffer.writeln(
      '| `${module.directory}` | ${module.documentCount} | ${module.entry} |',
    );
  }

  buffer
    ..writeln()
    ..writeln('## 归档文档')
    ..writeln()
    ..writeln('归档文档共 ${archived.documentCount} 份，清单与归档原因见 '
        '[`archive/README.md`](archive/README.md)。')
    ..writeln('归档文档仅作历史参考，不作为当前事实来源。')
    ..writeln();

  return buffer.toString();
}

List<_DocEntry> _topLevelDocs(Directory docsRoot) {
  final entries = <_DocEntry>[];
  for (final entity in docsRoot.listSync(followLinks: false)) {
    if (entity is! File || !entity.path.endsWith('.md')) {
      continue;
    }
    final name = p.basename(entity.path);
    if (name == 'index.md') {
      continue;
    }
    entries.add(_docEntry(docsRoot, entity));
  }
  entries.sort((a, b) => a.relativePath.compareTo(b.relativePath));
  return entries;
}

List<_ModuleEntry> _moduleDocs(Directory docsRoot) {
  final modulesDir = Directory(p.join(docsRoot.path, 'modules'));
  if (!modulesDir.existsSync()) {
    return const <_ModuleEntry>[];
  }

  final byDirectory = <String, List<File>>{};
  for (final entity in modulesDir.listSync(recursive: true, followLinks: false)) {
    if (entity is! File || !entity.path.endsWith('.md')) {
      continue;
    }
    final relative = p.relative(entity.path, from: modulesDir.path);
    final segments = p.split(relative);
    final key = segments.length == 1 ? '(根目录)' : segments.first;
    byDirectory.putIfAbsent(key, () => <File>[]).add(entity);
  }

  final entries = <_ModuleEntry>[];
  for (final entry in byDirectory.entries) {
    final files = entry.value..sort((a, b) => a.path.compareTo(b.path));
    final entryFile = _pickEntryFile(files);
    entries.add(
      _ModuleEntry(
        directory: entry.key == '(根目录)' ? 'modules' : 'modules/${entry.key}',
        documentCount: files.length,
        entry: '`${p.basename(entryFile.path)}`',
      ),
    );
  }
  entries.sort((a, b) => a.directory.compareTo(b.directory));
  return entries;
}

_ArchiveStats _archiveDocs(Directory docsRoot) {
  final archiveDir = Directory(p.join(docsRoot.path, 'archive'));
  if (!archiveDir.existsSync()) {
    return const _ArchiveStats(0);
  }
  final count = archiveDir
      .listSync(followLinks: false)
      .whereType<File>()
      .where((file) => file.path.endsWith('.md'))
      .length;
  return _ArchiveStats(count);
}

File _pickEntryFile(List<File> files) {
  for (final file in files) {
    if (p.basename(file.path) == '阶段总计划.md') {
      return file;
    }
  }
  for (final file in files) {
    if (p.basename(file.path).contains('index')) {
      return file;
    }
  }
  return files.first;
}

_DocEntry _docEntry(Directory docsRoot, File file) {
  final lines = file.readAsLinesSync();
  var title = p.basenameWithoutExtension(file.path);
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.startsWith('# ')) {
      title = trimmed.substring(2).trim();
      break;
    }
  }
  return _DocEntry(
    relativePath: p.relative(file.path, from: docsRoot.path),
    lineCount: lines.length,
    title: title.replaceAll('|', r'\|'),
  );
}

class _DocEntry {
  final String relativePath;
  final int lineCount;
  final String title;

  const _DocEntry({
    required this.relativePath,
    required this.lineCount,
    required this.title,
  });
}

class _ModuleEntry {
  final String directory;
  final int documentCount;
  final String entry;

  const _ModuleEntry({
    required this.directory,
    required this.documentCount,
    required this.entry,
  });
}

class _ArchiveStats {
  final int documentCount;

  const _ArchiveStats(this.documentCount);
}
