import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 统计 V2 接口定义与客户端实现的覆盖关系。
///
/// 只输出报告，不改代码、不阻断提交；补齐到 100% 之后再改为门禁。
/// 口径：
/// - 接口定义来源：`docs/OpenSource/1Panel/core/cmd/server/docs/swagger.json`
/// - 客户端来源：`lib/api/v2/` 下所有 `buildApiPath(...)` 与 `primaryPath`/`legacyPath`，
///   以及 `lib/core/network/panel_session_client.dart` 的会话鉴权端点
/// - 路径参数统一归一为 `{}`，忽略 HTTP 方法差异，按路径比对
bool _isNonApiLiteral(String path) {
  return path == '/' ||
      path == '/api/' ||
      path == '/files/' ||
      path.startsWith('/storage/');
}

void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final strict = args.contains('--strict');

  final swaggerFile = File(p.join(
    root,
    'docs/OpenSource/1Panel/core/cmd/server/docs/swagger.json',
  ));
  if (!swaggerFile.existsSync()) {
    stderr.writeln('找不到接口定义文件：${swaggerFile.path}');
    exitCode = 2;
    return;
  }
  final swagger = jsonDecode(swaggerFile.readAsStringSync()) as Map<String, dynamic>;
  final paths = swagger['paths'] as Map<String, dynamic>;

  final swaggerPaths = <String>{};
  final tagsByPath = <String, Set<String>>{};
  for (final entry in paths.entries) {
    final path = _normalize(entry.key);
    swaggerPaths.add(path);
    final operations = entry.value as Map<String, dynamic>;
    for (final operation in operations.values) {
      if (operation is! Map) {
        continue;
      }
      final tags = operation['tags'];
      if (tags is List) {
        for (final tag in tags) {
          tagsByPath.putIfAbsent(path, () => <String>{}).add('$tag');
        }
      }
    }
  }

  final apiDir = Directory(p.join(root, 'lib', 'api', 'v2'));
  final clientPaths = <String>{};
  final pathSource = <String, String>{};
  final pathPattern = RegExp(r"buildApiPath\(\s*'([^']*)'");
  final literalPattern = RegExp(r"\(\s*'(/[^']*)'");
  final keyPattern = RegExp(r"(?:primaryPath|legacyPath):\s*'([^']*)'");
  final apiFiles = <File>[];
  final perClientPaths = <String, Set<String>>{};
  final perClientCalls = <String, int>{};
  void recordClient(String name, String path) {
    perClientPaths.putIfAbsent(name, () => <String>{}).add(path);
    perClientCalls[name] = (perClientCalls[name] ?? 0) + 1;
  }
  for (final entity in apiDir.listSync()) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    if (entity.path.endsWith('.g.dart')) {
      continue;
    }
    apiFiles.add(entity);
    final name = p.basename(entity.path);
    final source = entity.readAsStringSync();
    for (final match in pathPattern.allMatches(_sanitizeInterpolation(source))) {
      final path = _normalize(match.group(1)!);
      if (_isNonApiLiteral(path)) continue;
      recordClient(name, path);
      clientPaths.add(path);
      pathSource.putIfAbsent(path, () => name);
    }
    for (final match in keyPattern.allMatches(source)) {
      final path = _normalize(match.group(1)!);
      if (_isNonApiLiteral(path)) continue;
      recordClient(name, path);
      clientPaths.add(path);
      pathSource.putIfAbsent(path, () => name);
    }
    for (final match in literalPattern.allMatches(_sanitizeInterpolation(source))) {
      final path = _normalize(match.group(1)!);
      if (_isNonApiLiteral(path)) continue;
      recordClient(name, path);
      clientPaths.add(path);
      pathSource.putIfAbsent(path, () => name);
    }
  }

  final sessionClientFile =
      File(p.join(root, 'lib', 'core', 'network', 'panel_session_client.dart'));
  if (sessionClientFile.existsSync()) {
    final source =
        _sanitizeInterpolation(sessionClientFile.readAsStringSync());
    for (final path in _extractSessionClientPaths(source)) {
      final normalized = _normalize(path);
      if (_isNonApiLiteral(normalized)) continue;
      recordClient('panel_session_client.dart', normalized);
      clientPaths.add(normalized);
      pathSource.putIfAbsent(normalized, () => 'panel_session_client.dart');
    }
  }

  final libDir = Directory(p.join(root, 'lib'));
  for (final entity in libDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    if (entity.path.endsWith('.g.dart')) {
      continue;
    }
    final relative = p.relative(entity.path, from: root);
    if (relative.startsWith(p.join('lib', 'api', 'v2'))) {
      continue;
    }
    if (relative.startsWith(p.join('lib', 'data', 'panels')) ||
        relative.startsWith(p.join('lib', 'api', 'github')) ||
        relative.startsWith(p.join('lib', 'core', 'platform'))) {
      continue;
    }
    final source = entity.readAsStringSync();
    for (final match in pathPattern.allMatches(_sanitizeInterpolation(source))) {
      final path = _normalize(match.group(1)!);
      if (_isNonApiLiteral(path)) continue;
      clientPaths.add(path);
      pathSource.putIfAbsent(path, () => relative);
    }
    for (final match in literalPattern.allMatches(_sanitizeInterpolation(source))) {
      final path = _normalize(match.group(1)!);
      if (_isNonApiLiteral(path)) continue;
      clientPaths.add(path);
      pathSource.putIfAbsent(path, () => relative);
    }
  }

  final covered = swaggerPaths.intersection(clientPaths);
  final uncovered = swaggerPaths.difference(clientPaths);
  final notInSwagger = clientPaths.difference(swaggerPaths);
  final excluded = _loadExclusions(root);
  final excludedHit = uncovered.where(excluded.containsKey).toList()..sort();
  final remaining = uncovered.where((path) => !excluded.containsKey(path)).toList()..sort();
  final classifications = _loadNotInSwaggerClassifications(root);
  final unclassifiedNotInSwagger =
      notInSwagger.where((path) => !classifications.containsKey(path)).toList()
        ..sort();
  final staleClassifications = classifications.keys
      .where((path) => !notInSwagger.contains(path))
      .toList()
    ..sort();

  final moduleTags = <String>{
    for (final tags in tagsByPath.values) ...tags,
  };

  stdout.writeln('V2 接口模块（swagger tag）：${moduleTags.length} 个');
  stdout.writeln('接口路径（swagger）：${swaggerPaths.length} 条');
  stdout.writeln(
    '客户端路径（lib/api/v2 与 panel_session_client.dart）：'
    '${clientPaths.length} 条',
  );
  stdout.writeln('已覆盖：${covered.length} 条，覆盖率 '
      '${(covered.length * 100 / swaggerPaths.length).toStringAsFixed(1)}%');
  stdout.writeln('未覆盖：${uncovered.length} 条（其中排除 ${excludedHit.length} 条，'
      '剩余 ${remaining.length} 条）');
  for (final path in remaining) {
    stdout.writeln('  未覆盖 $path  模块=${tagsByPath[path]?.join('、') ?? '未知'}');
  }
  for (final path in excludedHit) {
    stdout.writeln('  排除 $path  理由=${excluded[path]}');
  }
  stdout.writeln(
    '客户端有、接口定义没有：${notInSwagger.length} 条（已归类 '
    '${notInSwagger.length - unclassifiedNotInSwagger.length} 条，'
    '待核对 ${unclassifiedNotInSwagger.length} 条）',
  );
  for (final path in staleClassifications) {
    stdout.writeln('  登记已不存在 $path，请从 not_in_swagger_paths.txt 移除');
  }
  if (args.contains('--not-in-swagger')) {
    final paths = notInSwagger.toList()..sort();
    for (final path in paths) {
      final classification = classifications[path];
      final suffix = classification == null
          ? '未归类'
          : '${classification.category} | ${classification.evidence}';
      stdout.writeln(
        '  $path | ${pathSource[path] ?? '未知'} | $suffix',
      );
    }
  }

  if (args.contains('--per-client')) {
    stdout.writeln('客户端文件 | 路径数 | 调用处数');
    final names = perClientPaths.keys.toList()..sort();
    for (final name in names) {
      stdout.writeln(
        '$name | ${perClientPaths[name]!.length} | ${perClientCalls[name]}',
      );
    }
  }

  final excludedCallers = _loadNoCallerExclusions(root);
  final callers = <String>[];
  final methodPattern = RegExp(
    r'Future<(?:[^<>]|<(?:[^<>]|<[^<>]*>)*>)*>\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(',
  );
  for (final file in apiFiles) {
    final name = p.basename(file.path);
    final source = file.readAsStringSync();
    for (final match in methodPattern.allMatches(source)) {
      final method = match.group(1)!;
      if (method.startsWith('_')) {
        continue;
      }
      final used = _methodUsedOutsideApi(root, method);
      if (!used) {
        callers.add('$name.$method');
      }
    }
  }
  final unexplainedCallers =
      callers.where((entry) => !excludedCallers.contains(entry)).toList();
  stdout.writeln('客户端方法无调用方：${callers.length} 个'
      '（其中契约保留 ${excludedCallers.length} 个）');
  for (final entry in callers) {
    stdout.writeln('  无调用方 $entry');
  }

  final failures = <String>[];
  if (remaining.isNotEmpty) {
    failures.add('还有 ${remaining.length} 条接口路径没有客户端方法');
  }
  if (unexplainedCallers.isNotEmpty) {
    failures.add('还有 ${unexplainedCallers.length} 个客户端方法没有调用方且未登记');
  }
  if (unclassifiedNotInSwagger.isNotEmpty) {
    failures.add(
      '还有 ${unclassifiedNotInSwagger.length} 条客户端多余路径没有登记归属',
    );
  }
  if (staleClassifications.isNotEmpty) {
    failures.add(
      'not_in_swagger_paths.txt 有 ${staleClassifications.length} 条登记已不在客户端路径中',
    );
  }
  if (strict && failures.isNotEmpty) {
    stderr.writeln(failures.join('；'));
    exitCode = 1;
  }
}

Set<String> _loadNoCallerExclusions(String root) {
  final file = File(p.join(root, 'test/scripts/no_caller_exclusions.txt'));
  if (!file.existsSync()) {
    return const <String>{};
  }
  final entries = <String>{};
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    entries.add(trimmed.split('|').first.trim());
  }
  return entries;
}

Map<String, String> _loadExclusions(String root) {
  final file = File(p.join(root, 'test/scripts/api_coverage_exclusions.txt'));
  if (!file.existsSync()) {
    return const <String, String>{};
  }
  final result = <String, String>{};
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    final parts = trimmed.split('|');
    if (parts.length < 2) {
      continue;
    }
    result[parts[0].trim()] = parts.sublist(1).join('|').trim();
  }
  return result;
}

/// 读取「客户端有、接口定义没有」的路径登记，格式：路径 | 归类 | 依据。
Map<String, ({String category, String evidence})>
    _loadNotInSwaggerClassifications(String root) {
  final file = File(p.join(root, 'test/scripts/not_in_swagger_paths.txt'));
  if (!file.existsSync()) {
    return const <String, ({String category, String evidence})>{};
  }
  final result = <String, ({String category, String evidence})>{};
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    final parts = trimmed.split('|');
    if (parts.length < 3) {
      continue;
    }
    result[parts[0].trim()] = (
      category: parts[1].trim(),
      evidence: parts.sublist(2).join('|').trim(),
    );
  }
  return result;
}

/// 提取会话客户端里的请求路径。
///
/// 该文件用 `_requestMap/_requestData('POST', '/path')` 发起请求，也允许直接写
/// `'/path'` 常量；两种写法按源码位置去重，同一次调用只统计一次。
List<String> _extractSessionClientPaths(String source) {
  final patterns = <RegExp>[
    RegExp(r"_(?:requestMap|requestData)\(\s*'[A-Z]+'\s*,\s*'(/[^']*)'"),
    RegExp(r"'(/[^']*)'"),
  ];
  final spans = <({int start, int end, String path})>[];
  for (final pattern in patterns) {
    for (final match in pattern.allMatches(source)) {
      spans.add((start: match.start, end: match.end, path: match.group(1)!));
    }
  }
  spans.sort((a, b) => a.start.compareTo(b.start));
  final paths = <String>[];
  var lastEnd = -1;
  for (final span in spans) {
    if (span.start < lastEnd) continue;
    lastEnd = span.end;
    paths.add(span.path);
  }
  return paths;
}

String _sanitizeInterpolation(String source) {
  return source.replaceAllMapped(RegExp(r'\$\{[^}]*\}'), (_) => '{}');
}

String _normalize(String path) {
  var normalized = path.trim();
  normalized = normalized.replaceAllMapped(
    RegExp(r'\{[^}]+\}'),
    (_) => '{}',
  );
  normalized = normalized.replaceAllMapped(
    RegExp(r':[A-Za-z_][A-Za-z0-9_]*'),
    (_) => '{}',
  );
  normalized = normalized.replaceAllMapped(
    RegExp(r'\$\{[^}]+\}'),
    (_) => '{}',
  );
  normalized = normalized.replaceAllMapped(
    RegExp(r'\$[A-Za-z_][A-Za-z0-9_]*'),
    (_) => '{}',
  );
  if (!normalized.startsWith('/')) {
    normalized = '/$normalized';
  }
  return normalized;
}

bool _methodUsedOutsideApi(String root, String method) {
  final pattern = RegExp(r'\b' + RegExp.escape(method) + r'\b');
  final callPattern = RegExp(RegExp.escape(method) + r'\(');
  for (final base in <String>['lib', 'test', 'integration_test']) {
    final dir = Directory(p.join(root, base));
    if (!dir.existsSync()) {
      continue;
    }
    for (final entity in dir.listSync(recursive: true).whereType<File>()) {
      if (!entity.path.endsWith('.dart')) {
        continue;
      }
      if (entity.path.endsWith('.g.dart')) {
        continue;
      }
      final source = entity.readAsStringSync();
      if (entity.path.contains('/api/v2/')) {
        // 客户端内部互相调用也算有调用方，声明本身计一次。
        if (callPattern.allMatches(source).length > 1) {
          return true;
        }
        continue;
      }
      if (pattern.hasMatch(source)) {
        return true;
      }
    }
  }
  return false;
}
