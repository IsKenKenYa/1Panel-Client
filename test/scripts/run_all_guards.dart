import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 统一守卫入口：把 unit 门禁内的只读 Dart 守卫脚本收拢为一次调用。
///
/// 用法：
///   dart run test/scripts/run_all_guards.dart                    # 执行全部守卫
///   dart run test/scripts/run_all_guards.dart --only=<守卫名>     # 只执行一项
///   dart run test/scripts/run_all_guards.dart --list             # 列出全部守卫
///
/// 每个守卫脚本仍然可以单独执行，例如 `dart run test/scripts/check_empty_catches.dart`。
/// 注册表内的守卫均为只读检查（只读取仓库文件并打印结果），因此按并发上限同时执行；
/// 每项输出原样保留，任一守卫非零退出时整体退出 1。守卫的判定逻辑不在本入口修改。
const int _maxConcurrency = 4;

class _Guard {
  const _Guard(
    this.script,
    this.label, {
    this.arguments = const <String>[],
  });

  final String script;
  final String label;
  final List<String> arguments;

  String get name => p.basenameWithoutExtension(script);

  String get commandLine => <String>[script, ...arguments].join(' ');
}

/// 注册顺序与 unit 门禁逐项执行的历史顺序保持一致，便于比对输出。
const List<_Guard> _guards = <_Guard>[
  _Guard('test/scripts/check_harmony_design_guards.dart', 'HarmonyOS 设计规范检查'),
  _Guard('test/scripts/check_flutter_ui_guards.dart', 'Flutter UI 复用与分层守卫检查'),
  _Guard('test/scripts/check_architecture_boundaries.dart', '架构边界检查'),
  _Guard('test/scripts/check_doc_metrics.dart', '文档数字检查'),
  _Guard(
    'test/scripts/generate_doc_index.dart',
    '文档索引检查',
    arguments: <String>['--check'],
  ),
  _Guard('test/scripts/check_empty_catches.dart', '空捕获检查'),
  _Guard('test/scripts/check_log_packages.dart', '日志包名检查'),
  _Guard('test/scripts/check_directory_layout.dart', '目录布局检查'),
  _Guard('test/scripts/check_cross_feature_imports.dart', '横向依赖检查'),
  _Guard('test/scripts/check_duplicate_types.dart', '同名类型检查'),
  _Guard('test/scripts/check_api_request_bodies.dart', '请求体字段检查'),
  _Guard('test/scripts/check_envelope_unwrapping.dart', '信封解包检查'),
  _Guard('test/scripts/check_workflow_triggers.dart', '工作流触发检查'),
  _Guard('test/scripts/check_unreferenced_files.dart', '孤立文件检查'),
  _Guard('test/scripts/check_platform_capability_consumers.dart', '平台能力开关检查'),
  _Guard('test/scripts/check_duplicate_functions.dart', '重复函数检查'),
  _Guard('test/scripts/check_duplicate_endpoints.dart', '重复端点检查'),
  _Guard('test/scripts/check_channel_direct_api.dart', '原生通道分层检查'),
  _Guard('test/scripts/check_raw_error_strings.dart', '原始错误文本检查'),
  _Guard('test/scripts/check_no_server_magic_string.dart', '未配置服务器异常文本检查'),
  _Guard('test/scripts/check_machine_coded_exceptions.dart', '机器编码异常文本检查'),
  _Guard('test/scripts/check_l10n_key_parity.dart', '本地化键集合检查'),
  _Guard('test/scripts/check_l10n_generated_sync.dart', '本地化生成文件同步检查'),
  _Guard('test/scripts/check_l10n_generated_text.dart', '本地化文案正文检查'),
  _Guard(
    'test/scripts/report_api_coverage.dart',
    '接口覆盖检查',
    arguments: <String>['--strict'],
  ),
  _Guard(
    'test/scripts/report_page_coverage.dart',
    '页面覆盖检查',
    arguments: <String>['--strict'],
  ),
  _Guard('test/scripts/check_harmony_page_inventory.dart', '鸿蒙页面清单检查'),
  _Guard('test/scripts/check_sensitive_hosts.dart', '敏感地址检查'),
  _Guard('test/scripts/check_design_tokens.dart', '设计令牌生成物检查'),
  _Guard('test/scripts/check_compact_density.dart', '紧凑密度存量检查'),
];

class _GuardResult {
  _GuardResult({
    required this.guard,
    required this.order,
    required this.exitCode,
    required this.output,
    required this.duration,
  });

  final _Guard guard;
  final int order;
  final int exitCode;
  final String output;
  final Duration duration;

  bool get passed => exitCode == 0;
}

Future<void> main(List<String> args) async {
  String? only;
  var listOnly = false;
  for (final arg in args) {
    if (arg == '--list') {
      listOnly = true;
      continue;
    }
    if (arg.startsWith('--only=')) {
      only = arg.substring('--only='.length).trim();
      continue;
    }
    stderr.writeln('未知参数: $arg');
    stderr.writeln(_usage);
    exitCode = 1;
    return;
  }

  final root = Directory.current.absolute.path;
  if (!Directory(p.join(root, 'test', 'scripts')).existsSync()) {
    stderr.writeln('当前目录不是仓库根目录，缺少 test/scripts: $root');
    exitCode = 1;
    return;
  }

  if (listOnly) {
    _printRegistry();
    return;
  }

  final selected = _selectGuards(only);
  if (selected == null) {
    exitCode = 1;
    return;
  }

  final missing = selected
      .map((guard) => guard.script)
      .where((script) => !File(p.join(root, script)).existsSync())
      .toList();
  if (missing.isNotEmpty) {
    stderr.writeln('守卫脚本缺失，无法执行统一入口：');
    for (final script in missing) {
      stderr.writeln('  - $script');
    }
    exitCode = 1;
    return;
  }

  final concurrency =
      selected.length < _maxConcurrency ? selected.length : _maxConcurrency;
  stdout.writeln(
    '统一守卫入口: ${selected.length} 项，并发上限 $concurrency，工作目录 $root',
  );
  final startedAt = DateTime.now();
  final results = await _runGuards(selected, root, concurrency);
  final elapsed = DateTime.now().difference(startedAt);

  for (final result in results) {
    _printSection(result, selected.length);
  }

  final failed = results.where((result) => !result.passed).toList();
  stdout.writeln('');
  if (failed.isEmpty) {
    stdout.writeln(
      '守卫汇总: 通过 ${results.length} 项，失败 0 项，耗时 ${_formatDuration(elapsed)}。',
    );
    return;
  }
  stderr.writeln(
    '守卫汇总: 通过 ${results.length - failed.length} 项，'
    '失败 ${failed.length} 项，耗时 ${_formatDuration(elapsed)}。',
  );
  for (final result in failed) {
    stderr.writeln(
      '  - ${result.guard.label} (${result.guard.commandLine}) 退出码 ${result.exitCode}',
    );
  }
  exitCode = 1;
}

const String _usage =
    '用法: dart run test/scripts/run_all_guards.dart [--list] [--only=<守卫名>]';

void _printRegistry() {
  stdout.writeln('统一守卫入口注册表（共 ${_guards.length} 项）：');
  for (var index = 0; index < _guards.length; index++) {
    final guard = _guards[index];
    stdout.writeln(
      '  ${index + 1}. ${guard.name} - ${guard.label} (${guard.commandLine})',
    );
  }
}

/// 返回待执行的守卫；`--only` 未匹配到守卫时返回 null 并打印可用名称。
List<_Guard>? _selectGuards(String? only) {
  if (only == null || only.isEmpty) {
    return _guards;
  }
  final normalized = only.endsWith('.dart') ? only : '$only.dart';
  for (final guard in _guards) {
    if (guard.script == only ||
        guard.name == only ||
        p.basename(guard.script) == normalized) {
      return <_Guard>[guard];
    }
  }
  stderr.writeln('未找到守卫: $only');
  stderr.writeln('可用守卫: ${_guards.map((guard) => guard.name).join('、')}');
  return null;
}

Future<List<_GuardResult>> _runGuards(
  List<_Guard> guards,
  String root,
  int concurrency,
) async {
  final results = List<_GuardResult?>.filled(guards.length, null);
  var nextIndex = 0;

  Future<void> worker() async {
    while (true) {
      final index = nextIndex;
      nextIndex++;
      if (index >= guards.length) {
        return;
      }
      final guard = guards[index];
      final startedAt = DateTime.now();
      final result = await Process.run(
        Platform.resolvedExecutable,
        <String>['run', guard.script, ...guard.arguments],
        workingDirectory: root,
      );
      results[index] = _GuardResult(
        guard: guard,
        order: index + 1,
        exitCode: result.exitCode,
        output: '${result.stdout}${result.stderr}',
        duration: DateTime.now().difference(startedAt),
      );
    }
  }

  await Future.wait(<Future<void>>[
    for (var workerIndex = 0; workerIndex < concurrency; workerIndex++) worker(),
  ]);
  return results.cast<_GuardResult>();
}

void _printSection(_GuardResult result, int total) {
  final status = result.passed ? '✅ 通过' : '❌ 失败 (退出码 ${result.exitCode})';
  stdout.writeln('');
  stdout.writeln('===== [${result.order}/$total] ${result.guard.label} =====');
  stdout.writeln(
    '命令: dart run ${result.guard.commandLine}  '
    '耗时: ${_formatDuration(result.duration)}  结果: $status',
  );
  final output = result.output;
  if (output.isNotEmpty) {
    stdout.write(output);
    if (!output.endsWith('\n')) {
      stdout.writeln('');
    }
  }
}

String _formatDuration(Duration duration) {
  final seconds = duration.inMilliseconds / 1000;
  return '${seconds.toStringAsFixed(1)}s';
}
