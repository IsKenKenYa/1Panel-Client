import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查平台能力开关是否有真实调用方，并是否登记在对照表里。
///
/// 规则来源 `docs/development/platform_capability_matrix.md`：
/// 1. `platform_capabilities.dart` 里每个 `bool` 开关必须在 `lib/` 其他文件里
///    至少被引用一次；没有调用方的开关既证明不了能力，也会误导后来的人。
/// 2. 每个开关必须出现在对照表文档里，新增开关时同步写清界面行为。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final capabilitiesPath = p.join(root, 'lib/core/platform/platform_capabilities.dart');
  final matrixPath = p.join(root, 'docs/development/platform_capability_matrix.md');
  final capabilitiesFile = File(capabilitiesPath);
  final matrixFile = File(matrixPath);
  if (!capabilitiesFile.existsSync()) {
    stderr.writeln('能力文件不存在: $capabilitiesPath');
    exitCode = 2;
    return;
  }
  if (!matrixFile.existsSync()) {
    stderr.writeln('对照表不存在: $matrixPath');
    exitCode = 2;
    return;
  }

  final switches = <String>[];
  final getterPattern = RegExp(r'bool get ([A-Za-z0-9_]+)');
  for (final line in capabilitiesFile.readAsLinesSync()) {
    final match = getterPattern.firstMatch(line);
    if (match != null) {
      switches.add(match.group(1)!);
    }
  }
  if (switches.isEmpty) {
    stderr.writeln('没有从能力文件里解析到任何开关，检查文件结构是否变化');
    exitCode = 2;
    return;
  }

  final sources = <String, String>{};
  for (final file
      in Directory(p.join(root, 'lib')).listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.dart') ||
        p.equals(file.path, capabilitiesPath)) {
      continue;
    }
    sources[p.relative(file.path, from: root)] = file.readAsStringSync();
  }

  final matrixContent = matrixFile.readAsStringSync();
  final failures = <String>[];
  for (final name in switches) {
    final usagePattern = RegExp('\\.${RegExp.escape(name)}\\b');
    var consumerCount = 0;
    for (final content in sources.values) {
      consumerCount += usagePattern.allMatches(content).length;
    }
    if (consumerCount == 0) {
      failures.add('$name 在 lib/ 里没有调用方，删除该开关或补上真实消费方');
    }
    if (!matrixContent.contains('`$name`')) {
      failures.add('$name 没有登记在 platform_capability_matrix.md 的对照表里');
    }
  }

  if (failures.isNotEmpty) {
    stderr.writeln('平台能力开关检查失败：');
    for (final failure in failures) {
      stderr.writeln('  - $failure');
    }
    exitCode = 1;
    return;
  }
  stdout.writeln('平台能力开关检查通过：${switches.length} 个开关都有调用方且已登记。');
}
