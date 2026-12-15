import 'dart:io';

import 'package:path/path.dart' as p;

/// 按变更文件统计行覆盖率，只做展示，不作为门禁。
///
/// 全仓覆盖率是一个比值（子集用例覆盖的行除以 `lib/` 全部逻辑行），功能代码增长
/// 时它会被压低，也回答不了「这次改动有没有被用例覆盖」。这个脚本把 `lcov.info`
/// 与 `git diff` 的变更文件求交，逐个文件给出覆盖率，供提交前自查。
///
/// 用法：
///
/// ```text
/// flutter test --coverage <子集>
/// dart run test/scripts/report_changed_coverage.dart                 # 对比 HEAD
/// dart run test/scripts/report_changed_coverage.dart --base f926b2ee # 对比指定提交
/// ```
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final lcovFile = File(p.join(root, 'coverage', 'lcov.info'));
  if (!lcovFile.existsSync()) {
    stderr.writeln('覆盖率文件不存在: ${lcovFile.path}');
    stderr.writeln('请先运行:flutter test --coverage <测试目录>');
    exitCode = 2;
    return;
  }

  final base = _argumentValue(args, '--base') ?? 'HEAD';
  final changed = _changedDartFiles(root, base);
  if (changed.isEmpty) {
    stdout.writeln('对比 $base 没有变更的 Dart 文件。');
    return;
  }

  final coverage = _parseLcov(lcovFile.readAsLinesSync(), root);
  var coveredFiles = 0;
  var uncoveredFiles = 0;
  var missingFiles = 0;
  var coveredLines = 0;
  var totalLines = 0;

  stdout.writeln('变更文件覆盖率（对比 $base，共 ${changed.length} 个文件）：');
  for (final file in changed) {
    final entry = coverage[file];
    if (entry == null || entry.total == 0) {
      missingFiles += 1;
      stdout.writeln('  无数据  $file');
      continue;
    }
    coveredLines += entry.hit;
    totalLines += entry.total;
    final percent = entry.hit * 100 / entry.total;
    if (entry.hit == 0) {
      uncoveredFiles += 1;
      stdout.writeln(
        '  ${percent.toStringAsFixed(1).padLeft(5)}%  $file  ${entry.hit}/${entry.total}',
      );
    } else {
      coveredFiles += 1;
      stdout.writeln(
        '  ${percent.toStringAsFixed(1).padLeft(5)}%  $file  ${entry.hit}/${entry.total}',
      );
    }
  }

  stdout.writeln('汇总：');
  stdout.writeln('  有覆盖 $coveredFiles 个，零覆盖 $uncoveredFiles 个，无数据 $missingFiles 个。');
  if (totalLines > 0) {
    final overall = coveredLines * 100 / totalLines;
    stdout.writeln(
      '  有数据的文件合计 ${overall.toStringAsFixed(1)}%（$coveredLines/$totalLines 行）。',
    );
  }
  stdout.writeln('说明：这是自查信息，不参与门禁；门禁口径见 T-B23。');
}

Map<String, _FileCoverage> _parseLcov(List<String> lines, String root) {
  final result = <String, _FileCoverage>{};
  String? current;
  var hit = 0;
  var total = 0;
  for (final line in lines) {
    if (line.startsWith('SF:')) {
      final path = line.substring(3).trim();
      current = p.relative(path, from: root);
      hit = 0;
      total = 0;
    } else if (line.startsWith('DA:')) {
      final parts = line.substring(3).split(',');
      if (parts.length < 2) continue;
      total += 1;
      final count = int.tryParse(parts[1].trim()) ?? 0;
      if (count > 0) {
        hit += 1;
      }
    } else if (line.startsWith('end_of_record')) {
      if (current != null) {
        result[current] = _FileCoverage(hit: hit, total: total);
      }
      current = null;
    }
  }
  return result;
}

List<String> _changedDartFiles(String root, String base) {
  final result = Process.runSync(
    'git',
    <String>['diff', '--name-only', '--diff-filter=ACMR', '$base..HEAD'],
    workingDirectory: root,
  );
  if (result.exitCode != 0) {
    stderr.writeln('取变更文件失败：${result.stderr}');
    exitCode = 2;
    return const <String>[];
  }
  final output = (result.stdout as String).trim();
  if (output.isEmpty) {
    return const <String>[];
  }
  return output
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.startsWith('lib/') && line.endsWith('.dart'))
      .where((line) => !line.endsWith('.g.dart') && !line.endsWith('.freezed.dart'))
      .toList();
}

String? _argumentValue(List<String> args, String name) {
  final index = args.indexOf(name);
  if (index == -1 || index + 1 >= args.length) {
    return null;
  }
  return args[index + 1];
}

class _FileCoverage {
  const _FileCoverage({required this.hit, required this.total});

  final int hit;
  final int total;
}
