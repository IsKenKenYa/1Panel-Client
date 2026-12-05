import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查同一个端点在多个客户端里重复定义。
///
/// 客户端按模块划分，一个端点理应只属于一个客户端。出现重复通常有三种原因：
///
/// 1. 聚合型客户端把别的模块的端点也写了进去（例如设置客户端里写了 SSL、监控、SSH 的端点）；
/// 2. 历史遗留的旧实现没有删除（例如认证客户端与 `user_v2`）；
/// 3. 端点本身跨模块复用（例如容器文件与文件模块都要访问容器内的文件）。
///
/// 三种原因的处理方式不同，所以脚本只做数量冻结：已知重复登记在基线与清单里，
/// 只允许下调；新出现的重复直接失败。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final apiDir = Directory(p.join(root, 'lib', 'api', 'v2'));
  if (!apiDir.existsSync()) {
    stderr.writeln('客户端目录不存在: ${apiDir.path}');
    exitCode = 2;
    return;
  }

  final endpointPattern = RegExp(r"buildApiPath\('([^']+)'\)");
  final byEndpoint = <String, Set<String>>{};
  for (final entity in apiDir.listSync()) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final name = p.basename(entity.path);
    if (name.endsWith('.g.dart')) {
      continue;
    }
    for (final match in endpointPattern.allMatches(entity.readAsStringSync())) {
      final endpoint = match.group(1)!;
      byEndpoint.putIfAbsent(endpoint, () => <String>{}).add(name);
    }
  }
  final duplicates = <String>{
    for (final entry in byEndpoint.entries)
      if (entry.value.length > 1) entry.key,
  };

  final exclusionsFile =
      File(p.join(root, 'test', 'scripts', 'duplicate_endpoint_exclusions.txt'));
  final excluded = <String>{};
  if (exclusionsFile.existsSync()) {
    for (final line in exclusionsFile.readAsLinesSync()) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) {
        continue;
      }
      excluded.add(trimmed.split('|').first.trim());
    }
  }
  duplicates.removeAll(excluded);

  final baselineFile = File(p.join(root, 'test', 'scripts', 'duplicate_endpoint_baseline.txt'));
  final known = <String>{};
  if (baselineFile.existsSync()) {
    for (final line in baselineFile.readAsLinesSync()) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) {
        continue;
      }
      known.add(trimmed);
    }
  }

  final newDuplicates = duplicates.difference(known).toList()..sort();
  final resolved = known.difference(duplicates).toList()..sort();

  if (newDuplicates.isNotEmpty) {
    stderr.writeln('出现新的重复端点：${newDuplicates.length} 个');
    for (final endpoint in newDuplicates) {
      stderr.writeln('  - $endpoint -> ${byEndpoint[endpoint]!.join(', ')}');
    }
    stderr.writeln('端点只应属于一个客户端；确实要跨模块复用时登记在基线并写清原因。');
    exitCode = 1;
    return;
  }
  if (resolved.isNotEmpty) {
    stdout.writeln('重复端点数量下降，建议同步下调基线：');
    for (final endpoint in resolved) {
      stdout.writeln('  - $endpoint');
    }
  }
  stdout.writeln('重复端点检查通过：当前 ${duplicates.length} 个已知重复。');
}
