import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/data/models/logs_models.dart';
import 'package:onepanel_client/data/models/task_log_models.dart';
import 'package:onepanel_client/features/logs/providers/logs_provider.dart';
import 'package:onepanel_client/features/logs/widgets/website_log_tab_widget.dart';
import 'package:onepanel_client/features/logs/providers/system_logs_provider.dart';
import 'package:onepanel_client/features/logs/providers/task_logs_provider.dart';
import 'package:onepanel_client/features/logs/widgets/logs_login_tab_widget.dart';
import 'package:onepanel_client/features/logs/widgets/logs_operation_tab_widget.dart';
import 'package:onepanel_client/features/logs/widgets/logs_system_tab_widget.dart';
import 'package:onepanel_client/features/logs/widgets/logs_task_tab_widget.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:provider/provider.dart';

class LogsCenterPage extends StatefulWidget {
  const LogsCenterPage({super.key});

  @override
  State<LogsCenterPage> createState() => _LogsCenterPageState();
}

class _LogsCenterPageState extends State<LogsCenterPage> {
  late final TextEditingController _operationController;
  late final TextEditingController _sourceController;
  late final TextEditingController _loginIpController;
  late final TextEditingController _taskTypeController;

  @override
  void initState() {
    super.initState();
    _operationController = TextEditingController();
    _sourceController = TextEditingController();
    _loginIpController = TextEditingController();
    _taskTypeController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !context.read<CurrentServerController>().hasServer) {
        return;
      }
      _loadAll();
    });
  }

  @override
  void dispose() {
    _operationController.dispose();
    _sourceController.dispose();
    _loginIpController.dispose();
    _taskTypeController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() {
    return Future.wait<void>(<Future<void>>[
      context.read<LogsProvider>().loadAll(),
      context.read<TaskLogsProvider>().load(),
      context.read<SystemLogsProvider>().loadFiles(),
    ]);
  }

  Future<void> _copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    SnackBarUtils.showSuccess(context, context.l10n.commonCopySuccess);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 5,
      child: ServerAwarePageScaffold(
        title: l10n.operationsLogsTitle,
        onServerChanged: _loadAll,
        actions: <Widget>[
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _loadAll,
          ),
        ],
        bottom: TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          indicatorPadding: const EdgeInsets.symmetric(
            horizontal: 3,
            vertical: 6,
          ),
          tabs: <Tab>[
            Tab(text: l10n.logsCenterTabOperation),
            Tab(text: l10n.logsCenterTabLogin),
            Tab(text: l10n.logsCenterTabTask),
            Tab(text: l10n.logsCenterTabSystem),
            Tab(text: l10n.logsCenterTabWebsite),
          ],
        ),
        body: TabBarView(
          children: <Widget>[
            Selector<
                LogsProvider,
                (List<OperationLogEntry>, bool, String?, String)>(
              selector: (_, p) => (
                p.operationItems,
                p.operationLoading,
                p.operationError,
                p.operationStatus,
              ),
              builder: (context, _, _) => LogsOperationTabWidget(
                provider: context.read<LogsProvider>(),
                operationController: _operationController,
                sourceController: _sourceController,
                onCopy: _copyText,
              ),
            ),
            Selector<
                LogsProvider,
                (List<LoginLogEntry>, bool, String?, String)>(
              selector: (_, p) => (
                p.loginItems,
                p.loginLoading,
                p.loginError,
                p.loginStatus,
              ),
              builder: (context, _, _) => LogsLoginTabWidget(
                provider: context.read<LogsProvider>(),
                ipController: _loginIpController,
                onCopy: _copyText,
              ),
            ),
            Selector<
                TaskLogsProvider,
                (List<TaskLog>, bool, String?, String, int)>(
              selector: (_, p) => (
                p.items,
                p.isLoading,
                p.errorMessage,
                p.statusFilter,
                p.executingCount,
              ),
              builder: (context, _, _) => LogsTaskTabWidget(
                provider: context.read<TaskLogsProvider>(),
                typeController: _taskTypeController,
                onCopy: _copyText,
              ),
            ),
            Selector<
                SystemLogsProvider,
                (List<String>, bool, String?, SystemLogSource)>(
              selector: (_, p) => (
                p.files,
                p.filesLoading,
                p.filesError,
                p.source,
              ),
              builder: (context, _, _) => LogsSystemTabWidget(
                provider: context.read<SystemLogsProvider>(),
              ),
            ),
            const WebsiteLogTabWidget(),
          ],
        ),
      ),
    );
  }
}
