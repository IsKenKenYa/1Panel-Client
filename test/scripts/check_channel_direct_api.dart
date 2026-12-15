import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查原生通道是否直接取 API 客户端。
///
/// 分层规则要求「原生通道 -> 服务/仓库 -> API」，通道层只做参数校验与结果整形。
/// 直接取客户端会让协议细节漏到平台桥接层，也会绕开仓库里的缓存与错误处理。
///
/// 现有调用登记在基线里，只允许下调：新出现的直接取用会被拦下。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final channelDir = Directory(p.join(root, 'lib', 'core', 'channel'));
  if (!channelDir.existsSync()) {
    stderr.writeln('通道目录不存在: ${channelDir.path}');
    exitCode = 2;
    return;
  }

  final pattern = RegExp(r'ApiClientManager\.instance\.get[A-Za-z]*Api\s*\(');
  final byFile = <String, int>{};
  for (final entity in channelDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final matches = pattern.allMatches(entity.readAsStringSync());
    if (matches.isEmpty) {
      continue;
    }
    final relative = p.relative(entity.path, from: root);
    byFile[relative] = matches.length;
  }

  final baselineFile =
      File(p.join(root, 'test', 'scripts', 'channel_direct_api_baseline.txt'));
  final known = <String, int>{};
  if (baselineFile.existsSync()) {
    for (final line in baselineFile.readAsLinesSync()) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) {
        continue;
      }
      final parts = trimmed.split('|');
      if (parts.length != 2) {
        continue;
      }
      known[parts[0].trim()] = int.tryParse(parts[1].trim()) ?? 0;
    }
  }

  final failures = <String>[];
  for (final entry in byFile.entries) {
    final limit = known[entry.key] ?? 0;
    if (entry.value > limit) {
      failures.add('${entry.key} 直接取用 ${entry.value} 处，基线 $limit 处');
    }
  }

  if (failures.isNotEmpty) {
    stderr.writeln('原生通道出现新的直接取用：');
    for (final failure in failures) {
      stderr.writeln('  - $failure');
    }
    stderr.writeln('通道层应调用服务或仓库；确需直接取用时登记基线并写清原因。');
    exitCode = 1;
    return;
  }

  final decreased = <String>[];
  for (final entry in known.entries) {
    final current = byFile[entry.key] ?? 0;
    if (current < entry.value) {
      decreased.add('${entry.key} ${entry.value} → $current');
    }
  }
  if (decreased.isNotEmpty) {
    stdout.writeln('直接取用数量下降，建议同步下调基线：');
    for (final item in decreased) {
      stdout.writeln('  - $item');
    }
  }
  final total = byFile.values.fold<int>(0, (sum, value) => sum + value);
  stdout.writeln('原生通道直接取用检查通过：当前 $total 处。');
}
