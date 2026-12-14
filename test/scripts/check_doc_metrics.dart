import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 校验 README、README.zh 与 CLAUDE 中的关键数字与代码一致。
///
/// 统计口径：
/// - 模型文件：`lib/data/models` 下排除 `*.g.dart`、`*.freezed.dart`。
/// - API 客户端文件：`lib/api/v2` 顶层 `.dart` 文件。
/// - V2 接口模块：swagger 每个接口的 `tags` 去重。
/// - 功能模块：`lib/features` 顶层目录。
/// - API 路径：`ApiConstants.buildApiPath` 的路径字面量。
void main() {
  final root = Directory.current.absolute.path;
  final metrics = _collectMetrics(root);
  final documents = <String, String>{
    'README.md': File(p.join(root, 'README.md')).readAsStringSync(),
    'README.zh.md': File(p.join(root, 'README.zh.md')).readAsStringSync(),
    'CLAUDE.md': File(p.join(root, 'CLAUDE.md')).readAsStringSync(),
  };

  final expected = <String, String>{
    '139': metrics.modelFiles.toString(),
    '34': metrics.apiClientFiles.toString(),
    '58': metrics.swaggerModules.toString(),
    '32': metrics.featureModules.toString(),
    '795': metrics.distinctPaths.toString(),
    '850': metrics.pathCalls.toString(),
  };

  final failures = <String>[];
  for (final entry in documents.entries) {
    for (final marker in expected.keys) {
      if (!entry.value.contains(marker)) {
        failures.add('${entry.key} 缺少数字 $marker');
      }
    }
  }

  if (metrics.modelFiles != 139 ||
      metrics.apiClientFiles != 34 ||
      metrics.swaggerModules != 58 ||
      metrics.featureModules != 32 ||
      metrics.distinctPaths != 795 ||
      metrics.pathCalls != 850) {
    failures.add(
      '代码统计已变化：模型 ${metrics.modelFiles}、客户端 ${metrics.apiClientFiles}、'
      'V2 接口模块 ${metrics.swaggerModules}、功能模块 ${metrics.featureModules}、'
      '路径 ${metrics.distinctPaths}、调用 ${metrics.pathCalls}。'
      '请同步 README 与 CLAUDE 后再更新本脚本的期望值。',
    );
  }

  if (failures.isNotEmpty) {
    stderr.writeln('文档数字校验失败：');
    for (final failure in failures) {
      stderr.writeln('  - $failure');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln(
    '文档数字校验通过：模型 ${metrics.modelFiles}、客户端 ${metrics.apiClientFiles}、'
    'V2 接口模块 ${metrics.swaggerModules}、功能模块 ${metrics.featureModules}、'
    '路径 ${metrics.distinctPaths}、调用 ${metrics.pathCalls}。',
  );
}

_Metrics _collectMetrics(String root) {
  final modelsDir = Directory(p.join(root, 'lib/data/models'));
  final modelFiles = modelsDir
      .listSync(recursive: true, followLinks: false)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .where((file) => !file.path.endsWith('.g.dart'))
      .where((file) => !file.path.endsWith('.freezed.dart'))
      .length;

  final apiDir = Directory(p.join(root, 'lib/api/v2'));
  final apiClientFiles = apiDir
      .listSync(followLinks: false)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .length;

  final featureDir = Directory(p.join(root, 'lib/features'));
  final featureModules =
      featureDir.listSync(followLinks: false).whereType<Directory>().length;

  final swaggerModules = _swaggerModuleCount(root);

  final paths = <String>{};
  var pathCalls = 0;
  for (final file in Directory(p.join(root, 'lib'))
      .listSync(recursive: true, followLinks: false)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))) {
    final content = file.readAsStringSync();
    for (final match
        in RegExp(r"buildApiPath\(\s*'([^']+)'").allMatches(content)) {
      paths.add(match.group(1)!);
      pathCalls++;
    }
  }

  return _Metrics(
    modelFiles: modelFiles,
    apiClientFiles: apiClientFiles,
    swaggerModules: swaggerModules,
    featureModules: featureModules,
    distinctPaths: paths.length,
    pathCalls: pathCalls,
  );
}

int _swaggerModuleCount(String root) {
  final file = File(p.join(
    root,
    'docs/OpenSource/1Panel/core/cmd/server/docs/swagger.json',
  ));
  if (!file.existsSync()) {
    return 0;
  }
  final swagger = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final paths = swagger['paths'] as Map<String, dynamic>;
  final tags = <String>{};
  for (final entry in paths.entries) {
    final operations = entry.value as Map<String, dynamic>;
    for (final operation in operations.values) {
      if (operation is! Map) {
        continue;
      }
      final operationTags = operation['tags'];
      if (operationTags is List) {
        for (final tag in operationTags) {
          tags.add('$tag');
        }
      }
    }
  }
  return tags.length;
}

class _Metrics {
  final int modelFiles;
  final int apiClientFiles;
  final int swaggerModules;
  final int featureModules;
  final int distinctPaths;
  final int pathCalls;

  const _Metrics({
    required this.modelFiles,
    required this.apiClientFiles,
    required this.swaggerModules,
    required this.featureModules,
    required this.distinctPaths,
    required this.pathCalls,
  });
}
