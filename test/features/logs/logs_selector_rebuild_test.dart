import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/services/logs/logs_service.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/file/file_read_by_line.dart';
import 'package:onepanel_client/data/models/logs_models.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/data/models/task_log_models.dart';
import 'package:onepanel_client/features/logs/pages/logs_center_page.dart';
import 'package:onepanel_client/features/logs/providers/logs_provider.dart';
import 'package:onepanel_client/features/logs/providers/system_logs_provider.dart';
import 'package:onepanel_client/features/logs/providers/task_logs_provider.dart';
import 'package:onepanel_client/features/logs/widgets/logs_operation_tab_widget.dart';
import 'package:onepanel_client/features/logs/widgets/logs_system_tab_widget.dart';
import 'package:onepanel_client/features/logs/widgets/logs_task_tab_widget.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/models/task_log_detail_args.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:provider/provider.dart';

class _FixtureLogsService extends LogsService {
  List<OperationLogEntry> operationItems = const [
    OperationLogEntry(
      id: 1,
      method: 'POST',
      path: '/api/v2/websites',
      status: 'Success',
      detailZh: '创建网站',
      detailEn: 'Create website',
      createdAt: '2026-12-19T00:00:00Z',
    ),
  ];
  List<LoginLogEntry> loginItems = const [
    LoginLogEntry(
      id: 1,
      ip: '127.0.0.1',
      address: 'Local',
      agent: 'Agent',
      status: 'Success',
      message: 'ok',
    ),
  ];
  List<TaskLog> taskItems = const [
    TaskLog(
      id: 't-1',
      name: 'Backup',
      type: 'backup',
      status: 'Success',
      currentStep: 'done',
      logFile: '/var/log/task-1.log',
      createdAt: '2026-12-19T00:00:00Z',
    ),
  ];
  List<String> systemFiles = const ['1panel.log'];
  String fileContent = 'line 1';

  @override
  Future<PageResult<OperationLogEntry>> searchOperationLogs(
    OperationLogSearchRequest request,
  ) async {
    return PageResult<OperationLogEntry>(
      items: operationItems,
      total: operationItems.length,
    );
  }

  @override
  Future<PageResult<LoginLogEntry>> searchLoginLogs(
    LoginLogSearchRequest request,
  ) async {
    return PageResult<LoginLogEntry>(
      items: loginItems,
      total: loginItems.length,
    );
  }

  @override
  Future<PageResult<TaskLog>> searchTaskLogs(TaskLogSearch request) async {
    return PageResult<TaskLog>(items: taskItems, total: taskItems.length);
  }

  @override
  Future<int> loadExecutingTaskCount() async => 0;

  @override
  Future<List<String>> loadSystemLogFiles() async => systemFiles;

  @override
  Future<FileReadByLineResponse> loadSystemLogContent({
    required String fileName,
    bool useCoreLogs = false,
    int page = 1,
    int pageSize = PagedQuery.logPageSize,
    bool latest = true,
  }) async {
    return FileReadByLineResponse(
      lines: <String>[fileContent],
      total: 1,
      end: true,
      path: '/var/log/$fileName',
    );
  }

  @override
  Future<FileReadByLineResponse> loadTaskLogContent({
    required String taskId,
    String? taskType,
    String? taskOperate,
    int? resourceId,
    int page = 1,
    int pageSize = PagedQuery.logPageSize,
    bool latest = true,
  }) async {
    return FileReadByLineResponse(
      lines: <String>[fileContent],
      total: 1,
      end: true,
      path: '/var/log/$taskId.log',
    );
  }
}

class _ActiveServerController extends CurrentServerController {
  final ApiConfig _server = ApiConfig(
    id: 'server-1',
    name: 'demo',
    url: 'https://example.test',
    apiKey: 'TEST_TOKEN',
  );

  @override
  bool get hasServer => true;

  @override
  ApiConfig? get currentServer => _server;

  @override
  String? get currentServerId => _server.id;
}

class _RebuildProbe {
  _RebuildProbe(this._root);

  final Element _root;

  Future<int> measure(
    WidgetTester tester,
    Future<void> Function() mutate,
  ) async {
    var rebuilds = 0;
    debugOnRebuildDirtyWidget = (element, _) {
      if (identical(element, _root) || _isDescendantOf(element, _root)) {
        rebuilds += 1;
      }
    };
    try {
      await mutate();
      await tester.pump();
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    return rebuilds;
  }
}

bool _isDescendantOf(Element element, Element ancestor) {
  var found = false;
  element.visitAncestorElements((candidate) {
    if (identical(candidate, ancestor)) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

void main() {
  late _FixtureLogsService service;
  late LogsProvider logsProvider;
  late TaskLogsProvider taskLogsProvider;
  late SystemLogsProvider systemLogsProvider;

  setUp(() {
    service = _FixtureLogsService();
    logsProvider = LogsProvider(service: service);
    taskLogsProvider = TaskLogsProvider(service: service);
    systemLogsProvider = SystemLogsProvider(service: service);
  });

  tearDown(() {
    logsProvider.dispose();
    taskLogsProvider.dispose();
    systemLogsProvider.dispose();
  });

  Future<void> pumpCenter(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CurrentServerController>(
            create: (_) => _ActiveServerController(),
          ),
          ChangeNotifierProvider<LogsProvider>.value(value: logsProvider),
          ChangeNotifierProvider<TaskLogsProvider>.value(
            value: taskLogsProvider,
          ),
          ChangeNotifierProvider<SystemLogsProvider>.value(
            value: systemLogsProvider,
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: LogsCenterPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('登录日志更新不重建操作日志页签', (tester) async {
    await pumpCenter(tester);
    final opProbe = _RebuildProbe(
      tester.element(find.byType(LogsOperationTabWidget)),
    );

    final unrelated = await opProbe.measure(tester, () async {
      service.loginItems = const [
        LoginLogEntry(
          id: 2,
          ip: '127.0.0.1',
          address: 'Remote',
          agent: 'Agent',
          status: 'Failed',
          message: 'bad',
        ),
      ];
      await logsProvider.loadLoginLogs();
    });
    expect(unrelated, 0);

    final related = await opProbe.measure(tester, () async {
      service.operationItems = const [
        OperationLogEntry(
          id: 2,
          method: 'DELETE',
          path: '/api/v2/websites',
          status: 'Success',
          detailZh: '删除网站',
          detailEn: 'Delete website',
          createdAt: '2026-12-19T01:00:00Z',
        ),
      ];
      await logsProvider.loadOperationLogs();
    });
    expect(related, greaterThan(0));
  });

  testWidgets('任务详情与系统日志内容更新不重建对应列表页签', (tester) async {
    await pumpCenter(tester);
    // 切到 Task 页签再测 Task，确保子树已挂载
    await tester.tap(find.text('Task'));
    await tester.pumpAndSettle();
    final taskProbe = _RebuildProbe(
      tester.element(find.byType(LogsTaskTabWidget)),
    );
    final taskUnrelated = await taskProbe.measure(tester, () async {
      service.fileContent = 'detail updated';
      await taskLogsProvider.initializeDetail(
        const TaskLogDetailArgs(
          taskId: 't-1',
          taskName: 'Backup',
          taskType: 'backup',
          status: 'Success',
          logFile: '/var/log/task-1.log',
        ),
      );
    });
    expect(taskUnrelated, 0);

    // 切到 System 页签验证文件内容轮询不重建文件列表页签
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    final sysProbe = _RebuildProbe(
      tester.element(find.byType(LogsSystemTabWidget)),
    );
    final sysUnrelated = await sysProbe.measure(tester, () async {
      systemLogsProvider.selectFile('1panel.log');
      service.fileContent = 'line 2';
      await systemLogsProvider.loadSelectedFile(latest: true);
    });
    expect(sysUnrelated, 0);
  });
}
