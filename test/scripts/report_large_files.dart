import 'dart:io';

import 'package:path/path.dart' as p;

/// 列出超过推荐行数阈值的文件，只做展示，不作为门禁。
///
/// 仓库规范给的是两级推荐阈值（逻辑文件 500 行、界面文件 800 行）与强制上限
/// （1500 行，由 `check_flutter_ui_guards.dart` 阻断）。推荐阈值没有机器检查，
/// 这个脚本给出清单，便于按模块排期把大文件拆开。
///
/// 统计口径与非空非注释行一致：跳过空行、`//` 开头的行，跳过 `*.g.dart`、
/// `*.freezed.dart` 与 `lib/l10n/generated`。
///
/// 用法：
///
/// ```text
/// dart run test/scripts/report_large_files.dart              # 列出超过推荐阈值的文件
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

  final uiFiles = <_FileSize>[];
  final logicFiles = <_FileSize>[];
  final overLimit = <_FileSize>[];
  var scanned = 0;

  for (final entity in libDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    var relative = p.relative(entity.path, from: root);
    if (relative.endsWith('.g.dart') ||
        relative.endsWith('.freezed.dart') ||
        relative.startsWith(p.join('lib', 'l10n', 'generated'))) {
      continue;
    }
    scanned += 1;
    final size = _FileSize(
      path: relative,
      lines: _countCodeLines(entity.readAsLinesSync()),
    );
    if (size.lines > 1500) {
      overLimit.add(size);
    } else if (_isUiFile(relative)) {
      if (size.lines > 800) {
        uiFiles.add(size);
      }
    } else if (size.lines > 500) {
      logicFiles.add(size);
    }
  }

  int byDesc(_FileSize a, _FileSize b) => b.lines.compareTo(a.lines);

  stdout.writeln('扫描 $scanned 个 Dart 文件。');
  if (overLimit.isNotEmpty) {
    overLimit.sort(byDesc);
    stdout.writeln('超过 1500 行强制上限（应当blocking）：${overLimit.length} 个');
    for (final file in overLimit.take(limit)) {
      stdout.writeln('  ${file.lines} 行  ${file.path}');
    }
  }
  uiFiles.sort(byDesc);
  stdout.writeln('界面文件超过 800 行推荐阈值：${uiFiles.length} 个');
  for (final file in uiFiles.take(limit)) {
    stdout.writeln('  ${file.lines} 行  ${file.path}');
  }
  logicFiles.sort(byDesc);
  stdout.writeln('逻辑文件超过 500 行推荐阈值：${logicFiles.length} 个');
  for (final file in logicFiles.take(limit)) {
    stdout.writeln('  ${file.lines} 行  ${file.path}');
  }
  stdout.writeln('说明：这是自查信息，不参与门禁；拆分计划见治理任务池。');
}

bool _isUiFile(String relativePath) {
  final name = p.basename(relativePath);
  // 二级阈值按文件性质选择：界面文件 800 行、逻辑文件 500 行。
  // 目录位置是意图的权威声明，widgets/ 下的文件一律按界面文件判定；
  // 文件名后缀补充覆盖不在 widgets/ 下但明显是界面部件的文件。
  if (relativePath.contains(p.join('lib', 'ui', '')) ||
      relativePath.contains(p.join('widgets', '')) ||
      relativePath.contains(p.join('pages', ''))) {
    return true;
  }
  return name.endsWith('_page.dart') ||
      name.endsWith('_pages.dart') ||
      name.endsWith('_widget.dart') ||
      name.endsWith('_widgets.dart') ||
      name.endsWith('_sheet.dart') ||
      name.endsWith('_sheets.dart') ||
      name.endsWith('_dialog.dart') ||
      name.endsWith('_dialogs.dart') ||
      name.endsWith('_tab.dart') ||
      name.endsWith('_tabs.dart');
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
