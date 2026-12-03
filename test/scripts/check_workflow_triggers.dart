import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查 GitHub 工作流的触发配置。
///
/// 规则来自 `AGENTS.md`「原生 UI 双轨门禁」：改动工作流文件时，必须把自身
/// 文件加进该工作流的 `paths`，否则只改 YAML 不会触发验证。另外每个工作流
/// 都要有可解析的 `name` 与至少一个触发条件，避免出现永远不运行的配置。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final workflowsDir = Directory(p.join(root, '.github/workflows'));
  if (!workflowsDir.existsSync()) {
    stderr.writeln('工作流目录不存在: ${workflowsDir.path}');
    exitCode = 2;
    return;
  }

  final failures = <String>[];
  final files = workflowsDir
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.yml') || file.path.endsWith('.yaml'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final file in files) {
    final name = p.basename(file.path);
    final relativePath = '.github/workflows/$name';
    final lines = file.readAsLinesSync();

    final hasName = lines.any((line) => line.startsWith('name:'));
    if (!hasName) {
      failures.add('$name 缺少顶层 name');
    }

    final hasTrigger = lines.any(
      (line) => line.trimRight().startsWith('on:') || line.startsWith('on:'),
    );
    if (!hasTrigger) {
      failures.add('$name 缺少 on 触发配置');
    }

    final usesPathsFilter = lines.any((line) => line.trim().startsWith('paths:'));
    if (!usesPathsFilter) {
      continue;
    }
    final mentionsOwnPath = lines.any(
      (line) =>
          line.contains("'$relativePath'") ||
          line.contains('"$relativePath"') ||
          line.contains(relativePath),
    );
    if (!mentionsOwnPath) {
      failures.add('$name 使用 paths 过滤但没有把自身文件加进 paths（应为 $relativePath）');
    }
  }

  if (failures.isNotEmpty) {
    stderr.writeln('工作流触发配置检查失败：');
    for (final failure in failures) {
      stderr.writeln('  - $failure');
    }
    exitCode = 1;
    return;
  }
  stdout.writeln('工作流触发配置检查通过：${files.length} 个工作流。');
}
