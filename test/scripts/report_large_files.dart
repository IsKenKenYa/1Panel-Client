import 'dart:io';

import 'package:path/path.dart' as p;

/// 列出大文件，供拆分评估参考；不作为门禁。
///
/// 仓库规范不设行数硬性上限：1500–2000 行为常见参考区间，按业务形态决定。
/// 文件按业务逻辑边界组织：每个文件约 3 个左右业务逻辑为宜，避免几十个模块堆入同一文件。
///
/// 统计口径与非空非注释行一致：跳过空行、`//` 开头的行，跳过 `*.g.dart`、
/// `*.freezed.dart` 与 `lib/l10n/generated`。
///
/// 用法：
///
/// ```text
/// dart run test/scripts/report_large_files.dart              # 列出超过参考区间的文件
/// dart run test/scripts/report_large_files.dart --limit 30    # 只列前 30 个
/// ```
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final libDir = Directory(p.join(root, 'lib'));
  if (!libDir.existsSync()) {
    stderr.writeln('代码目录不存在: ${libDir.path}');
    exitCode = 2;
    return;
  }
  const limitArg = '--limit';
  final limitIndex = args.indexOf(limitArg);
  final limit = limitIndex >= 0 && limitIndex + 1 < args.length
      ? int.tryParse(args[limitIndex + 1]) ?? 200
      : 200;

  final overLimit = <_FileSize>[];
  final referenceBand = <_FileSize>[];
  var scanned = 0;

  for (final entity in libDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final relative = p.relative(entity.path, from: root).replaceAll('\\', '/');
    if (relative.endsWith('.g.dart') ||
        relative.endsWith('.freezed.dart') ||
        relative.startsWith(p.join('lib', 'l10n', 'generated').replaceAll('\\', '/'))) {
      continue;
    }
    scanned += 1;
    final size = _FileSize(
      path: relative,
      lines: _countCodeLines(entity.readAsLinesSync()),
    );
    if (size.lines > 2000) {
      overLimit.add(size);
    } else if (size.lines >= 1500) {
      referenceBand.add(size);
    }
  }

  int byDesc(_FileSize a, _FileSize b) => b.lines.compareTo(a.lines);

  stdout.writeln('扫描 $scanned 个 Dart 文件。');
  overLimit.sort(byDesc);
  stdout.writeln('超过 2000 行（建议评估按业务边界拆分）：${overLimit.length} 个');
  for (final file in overLimit.take(limit)) {
    stdout.writeln('  ${file.lines} 行  ${file.path}');
  }
  referenceBand.sort(byDesc);
  stdout.writeln('1500–2000 行（常见参考区间）：${referenceBand.length} 个');
  for (final file in referenceBand.take(limit)) {
    stdout.writeln('  ${file.lines} 行  ${file.path}');
  }
  stdout.writeln('说明：行数不设硬上限，1500–2000 行为常见参考区间；这里只做报表，不参与门禁。');
}

int _countCodeLines(List<String> lines) {
  var count = 0;
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('//')) {
      continue;
    }
    count += 1;
  }
  return count;
}

class _FileSize {
  const _FileSize({required this.path, required this.lines});

  final String path;
  final int lines;
}
