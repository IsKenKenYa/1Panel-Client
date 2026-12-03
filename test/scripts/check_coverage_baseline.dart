import 'dart:convert';
import 'dart:io';

/// 校验 unit 子集覆盖率是否低于基线。
///
/// 输入：`coverage/coverage_report.json`（由 parse_coverage.dart 生成）。
/// 基线：`test/scripts/coverage_baseline.txt`。
void main() {
  final reportFile = File('coverage/coverage_report.json');
  if (!reportFile.existsSync()) {
    stderr.writeln('覆盖率报告不存在: ${reportFile.path}');
    stderr.writeln('请先运行: flutter test --coverage ... && dart run test/scripts/parse_coverage.dart');
    exitCode = 2;
    return;
  }

  final report = jsonDecode(reportFile.readAsStringSync()) as Map<String, dynamic>;
  final total = (report['total_coverage_pct'] as num).toDouble();
  final minimum = _readMinimum(File('test/scripts/coverage_baseline.txt'));
  if (minimum == null) {
    stderr.writeln('覆盖率基线文件缺失或格式错误');
    exitCode = 2;
    return;
  }

  if (total + 0.01 < minimum) {
    stderr.writeln(
      '覆盖率低于基线: 当前 ${total.toStringAsFixed(1)}%，下限 ${minimum.toStringAsFixed(1)}%。',
    );
    final directories = (report['directories'] as List)
        .cast<Map<String, dynamic>>()
        .take(10)
        .toList();
    for (final directory in directories) {
      stdout.writeln(
        '  ${directory['directory']}: ${directory['coverage_pct']}%',
      );
    }
    exitCode = 1;
    return;
  }

  stdout.writeln(
    '覆盖率基线通过: 当前 ${total.toStringAsFixed(1)}%，下限 ${minimum.toStringAsFixed(1)}%。',
  );
  if (total > minimum + 1.0) {
    stdout.writeln('覆盖率已高于基线下限 1 个点以上，建议上调 coverage_baseline.txt。');
  }
}

double? _readMinimum(File file) {
  if (!file.existsSync()) {
    return null;
  }
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length != 2 || parts.first != 'total_min') {
      return null;
    }
    return double.tryParse(parts.last);
  }
  return null;
}
