import 'dart:io';

/// 校验最近若干条提交的提交头是否符合 Conventional Commits 且带有 scope。
///
/// 钩子只影响本地，CI 用本脚本兜底。默认检查最近 10 条非合并提交；
/// PR 合并提交由平台生成，不参与规范校验。
void main(List<String> args) {
  final count = _readCount(args);
  final result = Process.runSync(
    'git',
    ['log', '--no-merges', '--format=%s', '-$count'],
    workingDirectory: Directory.current.path,
  );
  if (result.exitCode != 0) {
    stderr.writeln('读取提交历史失败: ${result.stderr}');
    exitCode = 2;
    return;
  }

  final headerPattern = RegExp(
    r'^(feat|fix|docs|style|refactor|perf|test|chore|build|ci|revert)\([a-z0-9._/-]+\): .+',
  );
  final failures = <String>[];
  final lines = (result.stdout as String)
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  for (final line in lines) {
    // 浅克隆的 PR 合并提交在本地没有父提交记录，--no-merges 无法识别，
    // 按 GitHub 生成的合并提交标题格式跳过。
    if (RegExp(
      r'^(?:Merge [0-9a-f]{7,40} into [0-9a-f]{7,40}|Merge pull request #\d+ from \S+)$',
    ).hasMatch(line)) {
      continue;
    }
    if (!headerPattern.hasMatch(line)) {
      failures.add(line);
    }
  }

  if (failures.isNotEmpty) {
    stderr.writeln('提交消息不符合规范（共 ${failures.length} 条）：');
    for (final failure in failures) {
      stderr.writeln('  - $failure');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln('提交消息检查通过：最近 $count 条提交都符合 Conventional Commits 且带有 scope。');
}

int _readCount(List<String> args) {
  for (var index = 0; index < args.length; index++) {
    final argument = args[index];
    if (argument == '--count' && index + 1 < args.length) {
      return int.tryParse(args[index + 1]) ?? 10;
    }
    if (argument.startsWith('--count=')) {
      return int.tryParse(argument.substring('--count='.length)) ?? 10;
    }
  }
  return 10;
}
