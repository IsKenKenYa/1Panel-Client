import 'dart:io';

import '../test_env_config.dart';

class TestRunner {
  static final Map<String, String> _dotEnv = TestEnvConfig.loadDotEnv();
  static const String reset = '\x1B[0m';
  static const String red = '\x1B[31m';
  static const String green = '\x1B[32m';
  static const String yellow = '\x1B[33m';
  static const String blue = '\x1B[34m';
  static const String cyan = '\x1B[36m';

  static int _passedTests = 0;
  static int _skippedTests = 0;
  static int _failedSuites = 0;

  static void _resetTestStats() {
    _passedTests = 0;
    _skippedTests = 0;
    _failedSuites = 0;
  }

  static void _recordTestStats(int exitCode, String output) {
    if (exitCode != 0) {
      _failedSuites++;
      return;
    }
    final matches = RegExp(r'\+(\d+)(?: ~(\d+))?').allMatches(output);
    if (matches.isEmpty) {
      return;
    }
    final match = matches.last;
    _passedTests += int.parse(match.group(1)!);
    _skippedTests += int.tryParse(match.group(2) ?? '') ?? 0;
  }

  static void _printTestStats(String label) {
    stdout.writeln(
      '$label 统计: 通过 $_passedTests 项，跳过 $_skippedTests 项，失败套件 $_failedSuites 个。',
    );
  }

  static void printColor(String message, String color) {
    stdout.writeln('$color$message$reset');
  }

  static void printHeader(String title) {
    stdout.writeln('');
    stdout.writeln('$blue========================================$reset');
    stdout.writeln('$blue$title$reset');
    stdout.writeln('$blue========================================$reset');
    stdout.writeln('');
  }

  static void printSuccess(String message) {
    printColor('✅ $message', green);
  }

  static void printError(String message) {
    printColor('❌ $message', red);
  }

  static void printWarning(String message) {
    printColor('⚠️  $message', yellow);
  }

  static void printInfo(String message) {
    printColor('ℹ️  $message', cyan);
  }

  static Future<int> runCommand(
    String command,
    List<String> args, {
    bool recordTestStats = false,
  }) async {
    final result = await Process.run(command, args);
    stdout.write(result.stdout);
    stderr.write(result.stderr);
    if (recordTestStats) {
      _recordTestStats(result.exitCode, '${result.stdout}${result.stderr}');
    }
    return result.exitCode;
  }

  static String get flutterCommand {
    final configured = Platform.environment['FLUTTER_BIN'];
    if (configured != null && configured.isNotEmpty) {
      return configured;
    }
    return Platform.isWindows ? 'flutter.bat' : 'flutter';
  }

  static String _fileName(String path) => path.replaceAll('\\', '/').split('/').last;

  static Future<bool> runTests(String testPath, {String? description}) async {
    return runTestsBatch(<String>[testPath], description: description);
  }

  static Future<bool> runTestsBatch(
    List<String> testPaths, {
    String? description,
  }) async {
    if (testPaths.isEmpty) {
      return true;
    }
    if (description != null) {
      printHeader(description);
    }

    final exitCode = await runCommand(
      flutterCommand,
      ['test', ...testPaths, '--reporter=expanded'],
      recordTestStats: true,
    );

    if (exitCode == 0) {
      printSuccess('测试通过');
      return true;
    }
    printError('测试失败 (退出码: $exitCode)');
    return false;
  }

  static String get liveTestTimeout {
    return TestEnvConfig.read('LIVE_API_TEST_TIMEOUT', _dotEnv) ?? '60s';
  }

  static int get liveTestRetries {
    final retries = TestEnvConfig.readInt(
      'LIVE_API_TEST_RETRIES',
      _dotEnv,
      defaultValue: 1,
    );
    return retries < 1 ? 1 : retries;
  }

  static bool get liveApiEnabled =>
      TestEnvConfig.liveTestsEnabled(_dotEnv);

  /// 面板配置写入类套件（设置、快照、SSH、终端）只在破坏性模式下运行，
  /// 避免默认真服务器门禁修改测试主机的面板配置或生成快照。
  static bool get destructiveEnabled =>
      TestEnvConfig.readBool('RUN_DESTRUCTIVE_TESTS', _dotEnv);

  static bool _isPanelConfigLiveSuite(String path) {
    final name = _fileName(path).toLowerCase();
    return name.startsWith('setting') ||
        name.startsWith('snapshot') ||
        name.startsWith('panel_snapshot') ||
        name.startsWith('ssh_api_client') ||
        name.startsWith('terminal_api_client');
  }

  static Future<bool> runLiveTestWithRetry(
    String testPath, {
    String? description,
  }) async {
    if (description != null) {
      printHeader(description);
    }

    var attempt = 0;
    var success = false;

    while (attempt < liveTestRetries && !success) {
      attempt++;
      if (attempt > 1) {
        printWarning('重试 $attempt/$liveTestRetries: $testPath');
      }

      final exitCode = await runCommand(
        flutterCommand,
        [
          'test',
          testPath,
          '--reporter=expanded',
          '--timeout=$liveTestTimeout',
        ],
        recordTestStats: true,
      );

      success = exitCode == 0;
      if (!success && attempt < liveTestRetries) {
        await Future<void>.delayed(Duration(seconds: attempt));
      }
    }

    if (success) {
      printSuccess('测试通过');
    } else {
      printError('测试失败 (重试后仍未通过)');
    }
    return success;
  }

  static Future<bool> runAllTests({String? moduleFilter}) async {
    printHeader('运行全量回归测试');
    // 按分档串行执行（unit -> ui -> integration），与单档门禁语义一致。
    // 不再使用单条 `flutter test` 全目录并发跑：真服务器套件并发会触发
    // 服务器限流/拦截页造成偶发假失败，且会覆盖分档各自的门控语义。
    var ok = true;

    final unitOk = await runUnitTests(moduleFilter: moduleFilter);
    if (!unitOk) ok = false;

    final uiOk = await runUiTests();
    if (!uiOk) ok = false;

    final integrationOk = await runIntegrationTests(
      moduleFilter: moduleFilter,
    );
    if (!integrationOk) ok = false;

    if (ok) {
      if (!liveApiEnabled) {
        printSuccess('全量测试完成: 单元与 UI 通过，集成测试已跳过 (RUN_LIVE_API_TESTS 未开启)');
      } else {
        printSuccess('全量测试通过');
      }
    } else {
      printError('全量测试失败');
    }
    return ok;
  }

  static const List<String> _uiTestExcludedPrefixes = <String>[
    'test/api/',
    'test/api_client/',
    'test/auth/',
    'test/benchmarks/',
    'test/debug/',
    'test/integration/',
    'test/scripts/',
  ];

  static Future<List<String>> _discoverAlignmentTests(
      {String? moduleFilter}) async {
    final apiClientDir = Directory('test/api_client');
    if (!await apiClientDir.exists()) {
      return const <String>[];
    }

    final normalizedFilter = moduleFilter?.toLowerCase();
    final files = await apiClientDir.list().toList();
    final tests = files
        .whereType<File>()
        .map((f) => f.path)
        .where((path) => path.endsWith('_alignment_test.dart'))
        .where((path) {
      if (normalizedFilter == null || normalizedFilter.isEmpty) {
        return true;
      }
      final name = _fileName(path).toLowerCase();
      return name.contains(normalizedFilter);
    }).toList()
      ..sort();
    return tests;
  }

  static Future<Map<String, List<String>>> _discoverFeaturePureDartTests(
      {String? moduleFilter}) async {
    final featuresRoot = Directory('test/features');
    if (!await featuresRoot.exists()) {
      return const <String, List<String>>{};
    }

    final normalizedFilter = moduleFilter?.toLowerCase();
    final grouped = <String, List<String>>{};
    final files = await _discoverPureDartTests('test/features');
    for (final file in files) {
      final normalizedPath = file.replaceAll('\\', '/');
      final segments = normalizedPath.split('/');
      final featureIndex = segments.indexOf('features');
      final module =
          featureIndex >= 0 && featureIndex + 1 < segments.length
              ? segments[featureIndex + 1]
              : 'root';
      if (normalizedFilter != null &&
          normalizedFilter.isNotEmpty &&
          module.toLowerCase() != normalizedFilter) {
        continue;
      }
      grouped.putIfAbsent(module, () => <String>[]).add(file);
    }

    final sortedKeys = grouped.keys.toList()..sort();
    return <String, List<String>>{
      for (final key in sortedKeys) key: grouped[key]!,
    };
  }

  static Future<List<String>> _discoverUiTests() async {
    final testRoot = Directory('test');
    if (!await testRoot.exists()) {
      return const <String>[];
    }

    final uiTests = <String>[];
    await for (final entity
        in testRoot.list(recursive: true, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('_test.dart')) {
        continue;
      }

      final normalizedPath = entity.path.replaceAll('\\', '/');
      if (_uiTestExcludedPrefixes.any(normalizedPath.startsWith)) {
        continue;
      }

      // test/ui 整目录原先由 CI 直接 `flutter test test/ui` 执行，
      // 其中包含不调用 testWidgets 的纯 Dart 用例，不能在 UI 发现逻辑里漏掉。
      if (normalizedPath.startsWith('test/ui/')) {
        uiTests.add(entity.path);
        continue;
      }

      final content = await entity.readAsString();
      final isWidgetTest = content.contains('testWidgets(') ||
          content.contains('matchesGoldenFile(');
      if (!isWidgetTest) {
        continue;
      }

      uiTests.add(entity.path);
    }

    uiTests.sort();
    return uiTests;
  }

  /// 查找由单元测试命令负责的纯 Dart 测试。
  static Future<List<String>> _discoverPureDartTests(
    String dirPath, {
    bool recursive = true,
  }) async {
    final dir = Directory(dirPath);
    if (!await dir.exists()) {
      return const <String>[];
    }
    final pure = <String>[];
    await for (final entity
        in dir.list(recursive: recursive, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('_test.dart')) {
        continue;
      }
      final content = await entity.readAsString();
      if (!content.contains('testWidgets(') &&
          !content.contains('matchesGoldenFile(')) {
        pure.add(entity.path);
      }
    }
    pure.sort();
    return pure;
  }

  static Future<bool> runUnitTests({String? moduleFilter}) async {
    printHeader('运行单元测试');
    _resetTestStats();
    printHeader('HarmonyOS 设计规范检查');
    final harmonyDesignExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_harmony_design_guards.dart'],
    );
    printHeader('Flutter UI 复用与分层守卫检查');
    final flutterUiGuardExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_flutter_ui_guards.dart'],
    );
    printHeader('架构边界检查');
    final architectureBoundaryExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_architecture_boundaries.dart'],
    );
    printHeader('文档数字检查');
    final docMetricsExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_doc_metrics.dart'],
    );
    printHeader('文档索引检查');
    final docIndexExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/generate_doc_index.dart', '--check'],
    );
    printHeader('空捕获检查');
    final emptyCatchExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_empty_catches.dart'],
    );
    printHeader('日志包名检查');
    final logPackageExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_log_packages.dart'],
    );
    printHeader('目录布局检查');
    final directoryLayoutExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_directory_layout.dart'],
    );
    printHeader('横向依赖检查');
    final crossFeatureExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_cross_feature_imports.dart'],
    );
    printHeader('同名类型检查');
    final duplicateTypeExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_duplicate_types.dart'],
    );
    printHeader('请求体字段检查');
    final requestBodyExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_api_request_bodies.dart'],
    );
    printHeader('信封解包检查');
    final envelopeUnwrapExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_envelope_unwrapping.dart'],
    );
    printHeader('工作流触发检查');
    final workflowTriggerExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_workflow_triggers.dart'],
    );
    printHeader('孤立文件检查');
    final unreferencedFileExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_unreferenced_files.dart'],
    );
    printHeader('平台能力开关检查');
    final platformCapabilityExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_platform_capability_consumers.dart'],
    );
    printHeader('重复函数检查');
    final duplicateFunctionExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_duplicate_functions.dart'],
    );
    printHeader('重复端点检查');
    final duplicateEndpointExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_duplicate_endpoints.dart'],
    );
    printHeader('原生通道分层检查');
    final channelDirectApiExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_channel_direct_api.dart'],
    );
    printHeader('原始错误文本检查');
    final rawErrorStringExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_raw_error_strings.dart'],
    );
    printHeader('未配置服务器异常文本检查');
    final noServerMagicExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_no_server_magic_string.dart'],
    );
    printHeader('机器编码异常文本检查');
    final machineCodedExceptionExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_machine_coded_exceptions.dart'],
    );
    printHeader('本地化键集合检查');
    final l10nKeyParityExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_l10n_key_parity.dart'],
    );
    printHeader('本地化生成文件同步检查');
    final l10nGeneratedSyncExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_l10n_generated_sync.dart'],
    );
    printHeader('本地化文案正文检查');
    final l10nGeneratedTextExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_l10n_generated_text.dart'],
    );
    printHeader('接口覆盖检查');
    final apiCoverageExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/report_api_coverage.dart', '--strict'],
    );
    printHeader('页面覆盖检查');
    final pageCoverageExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/report_page_coverage.dart', '--strict'],
    );
    printHeader('鸿蒙页面清单检查');
    final harmonyPageInventoryExitCode = await runCommand(
      Platform.resolvedExecutable,
      ['run', 'test/scripts/check_harmony_page_inventory.dart'],
    );
    final normalizedFilter = moduleFilter?.toLowerCase();
    var failures = 0;
    if (harmonyDesignExitCode != 0) failures++;
    if (flutterUiGuardExitCode != 0) failures++;
    if (architectureBoundaryExitCode != 0) failures++;
    if (docMetricsExitCode != 0) failures++;
    if (docIndexExitCode != 0) failures++;
    if (emptyCatchExitCode != 0) failures++;
    if (logPackageExitCode != 0) failures++;
    if (directoryLayoutExitCode != 0) failures++;
    if (crossFeatureExitCode != 0) failures++;
    if (duplicateTypeExitCode != 0) failures++;
    if (requestBodyExitCode != 0) failures++;
    if (envelopeUnwrapExitCode != 0) failures++;
    if (workflowTriggerExitCode != 0) failures++;
    if (unreferencedFileExitCode != 0) failures++;
    if (platformCapabilityExitCode != 0) failures++;
    if (duplicateFunctionExitCode != 0) failures++;
    if (duplicateEndpointExitCode != 0) failures++;
    if (channelDirectApiExitCode != 0) failures++;
    if (rawErrorStringExitCode != 0) failures++;
    if (noServerMagicExitCode != 0) failures++;
    if (machineCodedExceptionExitCode != 0) failures++;
    if (l10nKeyParityExitCode != 0) failures++;
    if (l10nGeneratedSyncExitCode != 0) failures++;
    if (l10nGeneratedTextExitCode != 0) failures++;
    if (apiCoverageExitCode != 0) failures++;
    if (pageCoverageExitCode != 0) failures++;
    if (harmonyPageInventoryExitCode != 0) failures++;

    final baseUnitPaths = <String>[];
    if (normalizedFilter == null || normalizedFilter.isEmpty) {
      for (final dir in const <String>[
        'test/api/',
        'test/auth/',
        'test/bugfix/',
        'test/core/',
      ]) {
        if (await Directory(dir).exists()) {
          baseUnitPaths.add(dir);
        }
      }
      // 回归盲区收口：widget_test 中不带 testWidgets 的纯 Dart 断言
      // （UI 档扫不到）并入同一批次。
      baseUnitPaths.addAll(await _discoverPureDartTests('test/widget_test'));
    } else {
      printInfo('已启用模块过滤: $normalizedFilter');
    }

    if (normalizedFilter == null ||
        normalizedFilter.isEmpty ||
        normalizedFilter == 'panels') {
      baseUnitPaths.addAll(
        await _discoverPureDartTests('test/data/panels', recursive: false),
      );
    }

    final alignmentTests =
        await _discoverAlignmentTests(moduleFilter: normalizedFilter);
    baseUnitPaths.addAll(alignmentTests);

    if (baseUnitPaths.isEmpty) {
      printInfo('未发现基础单元测试');
    } else {
      final ok = await _runUnitBatchWithDiagnosis(
        baseUnitPaths,
        description: '单元测试: 基础与对齐',
      );
      if (!ok) failures++;
    }

    final featureUnitTests =
        await _discoverFeaturePureDartTests(moduleFilter: normalizedFilter);
    final featureFiles = <String>[
      for (final entry in featureUnitTests.entries) ...entry.value,
    ];
    if (featureFiles.isEmpty) {
      printInfo('未发现匹配的 feature 纯 Dart 单元测试');
    } else {
      const featureGroupCount = 4;
      final groupSize =
          (featureFiles.length / featureGroupCount).ceil().clamp(1, 1 << 30);
      for (var start = 0; start < featureFiles.length; start += groupSize) {
        final end = (start + groupSize).clamp(0, featureFiles.length);
        final group = featureFiles.sublist(start, end);
        final ok = await _runUnitBatchWithDiagnosis(
          group,
          description: 'Feature单测: 第 ${start ~/ groupSize + 1} 组',
        );
        if (!ok) failures++;
      }
    }

    final result = _reportFailures('单元测试', failures);
    _printTestStats('单元测试');
    return result;
  }

  /// 批量执行单元测试；失败时逐文件重跑以定位具体套件。
  static Future<bool> _runUnitBatchWithDiagnosis(
    List<String> testPaths, {
    required String description,
  }) async {
    final ok = await runTestsBatch(testPaths, description: description);
    if (ok) {
      return true;
    }
    printError('批量执行失败，改为逐文件定位');
    for (final testPath in testPaths) {
      await runTests(
        testPath,
        description: '单元测试定位: ${_fileName(testPath)}',
      );
    }
    return false;
  }

  static bool _reportFailures(String label, int failures) {
    if (failures > 0) {
      printError('$label共 $failures 个套件失败');
      return false;
    }
    return true;
  }

  static Future<bool> runIntegrationTests({
    String? moduleFilter,
    bool requireLive = false,
  }) async {
    printHeader('运行集成测试');
    _resetTestStats();
    if (!liveApiEnabled) {
      printWarning('未开启真实API测试环境，跳过集成测试');
      printInfo('提示: 设置 RUN_LIVE_API_TESTS=true 以运行真实API测试');
      _printTestStats('集成测试');
      if (requireLive) {
        printError('集成测试命令要求 RUN_LIVE_API_TESTS=true，当前未开启');
        return false;
      }
      return true;
    }

    final credentialIssue = TestEnvConfig.missingLiveCredentials(_dotEnv);
    if (credentialIssue != null) {
      printError(credentialIssue);
      _printTestStats('集成测试');
      return false;
    }

    final normalizedFilter = moduleFilter?.toLowerCase();
    var failures = 0;
    var discovered = 0;

    // test/api_client: 真实 API 契约测试（排除 *_alignment_test.dart 静态套件）。
    final apiDir = Directory('test/api_client');
    if (await apiDir.exists()) {
      final files = await apiDir.list().toList();
      final testFiles = files
          .whereType<File>()
          .where((f) =>
              f.path.endsWith('_test.dart') &&
              !f.path.contains('_alignment_test.dart') &&
              (destructiveEnabled || !_isPanelConfigLiveSuite(f.path)))
          .where((f) => _matchesModuleFilter(f.path, normalizedFilter))
          .map((f) => f.path)
          .toList();

      discovered += testFiles.length;
      printInfo(
          '发现 ${testFiles.length} 个 api_client 集成测试，超时时间: $liveTestTimeout，重试次数: $liveTestRetries');
      if (!destructiveEnabled) {
        printWarning('未开启 RUN_DESTRUCTIVE_TESTS，已跳过面板设置/快照/SSH/终端写入套件');
      }

      for (final testFile in testFiles) {
        final name = _fileName(testFile);
        final ok =
            await runLiveTestWithRetry(testFile, description: '集成测试: $name');
        if (!ok) failures++;
      }
    }

    // test/integration/: 模块级真服务器套件（文件内部自带 SkipConditions 门控）。
    final integrationDir = Directory('test/integration');
    if (await integrationDir.exists()) {
      final files = await integrationDir.list().toList();
      final testFiles = files
          .whereType<File>()
          .where((f) => f.path.endsWith('_test.dart'))
          .where((f) => _matchesModuleFilter(f.path, normalizedFilter))
          .map((f) => f.path)
          .toList()
        ..sort();

      discovered += testFiles.length;
      printInfo('发现 ${testFiles.length} 个 integration 目录测试');

      for (final testFile in testFiles) {
        final name = _fileName(testFile);
        final ok =
            await runLiveTestWithRetry(testFile, description: '集成测试: $name');
        if (!ok) failures++;
      }
    }

    if (discovered == 0) {
      printError('未发现匹配的集成测试，不能把空集合视为通过');
      _printTestStats('集成测试');
      return false;
    }

    final result = _reportFailures('集成测试', failures);
    _printTestStats('集成测试');
    return result;
  }

  static bool _matchesModuleFilter(String path, String? normalizedFilter) {
    if (normalizedFilter == null || normalizedFilter.isEmpty) {
      return true;
    }
    return _fileName(path).toLowerCase().contains(normalizedFilter);
  }

  static Future<bool> runUiTests() async {
    printHeader('运行UI/Widget测试');
    _resetTestStats();
    final uiTests = await _discoverUiTests();
    if (uiTests.isEmpty) {
      printInfo('未发现 UI/Widget 测试文件');
      _printTestStats('UI测试');
      return true;
    }

    printInfo('发现 ${uiTests.length} 个 UI/Widget 测试文件');

    // 单进程串行跑：一次依赖解析加一次编译，比逐文件起进程快数倍。
    // 并发会引入假失败（用例共享静态状态），因此固定 -j 1。
    printInfo('批量执行（单进程串行）');
    final exitCode = await runCommand(
      flutterCommand,
      ['test', ...uiTests, '--reporter=compact', '-j', '1'],
      recordTestStats: true,
    );
    if (exitCode == 0) {
      printSuccess('测试通过');
      _printTestStats('UI测试');
      return true;
    }

    // 失败时逐文件重跑，定位具体套件并保留逐条结果。
    printError('批量执行失败，改为逐文件定位');
    var failures = 0;
    for (final testFile in uiTests) {
      final name = _fileName(testFile);
      final ok = await runTests(testFile, description: 'UI测试: $name');
      if (!ok) failures++;
    }
    final result = _reportFailures('UI测试', failures);
    _printTestStats('UI测试');
    return result;
  }
}

void main(List<String> args) async {
  if (args.isEmpty) {
    // ignore: avoid_print
    print('''
${TestRunner.cyan}使用方法:${TestRunner.reset}
  dart run test/scripts/test_runner.dart <command> [--module=<name>]

${TestRunner.cyan}可用命令:${TestRunner.reset}
  ${TestRunner.green}all${TestRunner.reset}         运行全量测试
  ${TestRunner.green}unit${TestRunner.reset}        仅运行单元测试
  ${TestRunner.green}integration${TestRunner.reset} 仅运行集成测试 (需要配置真实环境)
  ${TestRunner.green}ui${TestRunner.reset}          仅运行UI/Widget测试

${TestRunner.cyan}可选参数:${TestRunner.reset}
  --module=<name>      按模块名过滤 unit/integration 测试（例如: --module=ai）

${TestRunner.cyan}环境变量:${TestRunner.reset}
  FLUTTER_BIN            指定flutter可执行文件路径
  RUN_LIVE_API_TESTS     设为true启用真实API测试 (集成测试需要)
  LIVE_API_TEST_TIMEOUT  API测试超时时间 (默认: 60s)
  LIVE_API_TEST_RETRIES  API测试失败重试次数 (默认: 1)
''');
    exit(1);
  }

  final command = args[0];
  String? moduleFilter;
  for (final arg in args.skip(1)) {
    if (arg.startsWith('--module=')) {
      moduleFilter = arg.substring('--module='.length).trim();
    }
  }

  var ok = false;
  switch (command) {
    case 'all':
      ok = await TestRunner.runAllTests(moduleFilter: moduleFilter);
      break;
    case 'unit':
      ok = await TestRunner.runUnitTests(moduleFilter: moduleFilter);
      break;
    case 'integration':
      ok = await TestRunner.runIntegrationTests(
        moduleFilter: moduleFilter,
        requireLive: true,
      );
      break;
    case 'ui':
      ok = await TestRunner.runUiTests();
      break;
    default:
      TestRunner.printError('未知的命令: $command');
      exit(1);
  }

  if (!ok) {
    exit(1);
  }
}
