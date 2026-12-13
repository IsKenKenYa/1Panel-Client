// 运维中心、进程、计划任务、备份与编排相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/backups/models/backup_account_form_args.dart';
import 'package:onepanel_client/features/backups/models/backup_records_args.dart';
import 'package:onepanel_client/features/backups/models/backup_recover_args.dart';
import 'package:onepanel_client/features/backups/pages/backup_account_form_page.dart';
import 'package:onepanel_client/features/backups/pages/backup_accounts_page.dart';
import 'package:onepanel_client/features/backups/pages/backup_records_page.dart';
import 'package:onepanel_client/features/backups/pages/backup_recover_page.dart';
import 'package:onepanel_client/features/backups/providers/backup_account_form_provider.dart';
import 'package:onepanel_client/features/backups/providers/backup_accounts_provider.dart';
import 'package:onepanel_client/features/backups/providers/backup_records_provider.dart';
import 'package:onepanel_client/features/backups/providers/backup_recover_provider.dart';
import 'package:onepanel_client/features/cronjobs/models/cronjob_form_args.dart';
import 'package:onepanel_client/features/cronjobs/models/cronjob_records_args.dart';
import 'package:onepanel_client/features/cronjobs/pages/cronjob_form_page.dart';
import 'package:onepanel_client/features/cronjobs/pages/cronjob_records_page.dart';
import 'package:onepanel_client/features/cronjobs/pages/cronjobs_page.dart';
import 'package:onepanel_client/features/cronjobs/providers/cronjob_form_provider.dart';
import 'package:onepanel_client/features/cronjobs/providers/cronjob_records_provider.dart';
import 'package:onepanel_client/features/cronjobs/providers/cronjobs_provider.dart';
import 'package:onepanel_client/features/group/pages/group_center_page.dart';
import 'package:onepanel_client/features/group/providers/group_center_provider.dart';
import 'package:onepanel_client/features/operations_center/pages/operations_center_page.dart';
import 'package:onepanel_client/features/orchestration/orchestration_page.dart';
import 'package:onepanel_client/features/processes/pages/process_detail_page.dart';
import 'package:onepanel_client/features/processes/pages/processes_page.dart';
import 'package:onepanel_client/features/processes/providers/process_detail_provider.dart';
import 'package:onepanel_client/features/processes/providers/processes_provider.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildOperationsRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.processes: shellAwareModuleEntry(
      routeName: AppRoutes.processes,
      defaultBuilder: (_, __) => ChangeNotifierProvider<ProcessesProvider>(
        create: (_) => ProcessesProvider(),
        child: const ProcessesPage(),
      ),
    ),
    AppRoutes.processDetail: shellAwareModuleEntry(
      routeName: AppRoutes.processDetail,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is int) {
          return ChangeNotifierProvider<ProcessDetailProvider>(
            create: (_) => ProcessDetailProvider(),
            child: ProcessDetailPage(pid: arg),
          );
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.cronjobs: shellAwareModuleEntry(
      routeName: AppRoutes.cronjobs,
      defaultBuilder: (_, __) => ChangeNotifierProvider<CronjobsProvider>(
        create: (_) => CronjobsProvider(),
        child: const CronjobsPage(),
      ),
    ),
    AppRoutes.cronjobForm: shellAwareModuleEntry(
      routeName: AppRoutes.cronjobForm,
      defaultBuilder: (context, settings) =>
          ChangeNotifierProvider<CronjobFormProvider>(
        create: (context) {
          final provider = CronjobFormProvider();
          final currentServer = Provider.of<CurrentServerController?>(
            context,
            listen: false,
          );
          if (currentServer?.hasServer ?? false) {
            provider.initialize(
              readRouteArg<CronjobFormArgs>(settings.arguments) ??
                  const CronjobFormArgs(),
            );
          }
          return provider;
        },
        child: CronjobFormPage(
          args: readRouteArg<CronjobFormArgs>(settings.arguments) ??
              const CronjobFormArgs(),
        ),
      ),
    ),
    AppRoutes.cronjobRecords: shellAwareModuleEntry(
      routeName: AppRoutes.cronjobRecords,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is CronjobRecordsArgs) {
          return ChangeNotifierProvider<CronjobRecordsProvider>(
            create: (_) => CronjobRecordsProvider(),
            child: CronjobRecordsPage(args: arg),
          );
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.backups: shellAwareModuleEntry(
      routeName: AppRoutes.backups,
      defaultBuilder: (_, __) =>
          ChangeNotifierProvider<BackupAccountsProvider>(
        create: (_) => BackupAccountsProvider(),
        child: const BackupAccountsPage(),
      ),
    ),
    AppRoutes.backupAccountForm: shellAwareModuleEntry(
      routeName: AppRoutes.backupAccountForm,
      defaultBuilder: (context, settings) =>
          ChangeNotifierProvider<BackupAccountFormProvider>(
        create: (context) {
          final provider = BackupAccountFormProvider();
          final currentServer = Provider.of<CurrentServerController?>(
            context,
            listen: false,
          );
          if (currentServer?.hasServer ?? false) {
            provider.initialize(
              readRouteArg<BackupAccountFormArgs>(settings.arguments) ??
                  const BackupAccountFormArgs(),
            );
          }
          return provider;
        },
        child: BackupAccountFormPage(
          args: readRouteArg<BackupAccountFormArgs>(settings.arguments) ??
              const BackupAccountFormArgs(),
        ),
      ),
    ),
    AppRoutes.backupRecords: shellAwareModuleEntry(
      routeName: AppRoutes.backupRecords,
      defaultBuilder: (_, settings) =>
          ChangeNotifierProvider<BackupRecordsProvider>(
        create: (_) => BackupRecordsProvider(),
        child: BackupRecordsPage(
          args: readRouteArg<BackupRecordsArgs>(settings.arguments) ??
              const BackupRecordsArgs(),
        ),
      ),
    ),
    AppRoutes.backupRecover: shellAwareModuleEntry(
      routeName: AppRoutes.backupRecover,
      defaultBuilder: (_, settings) =>
          ChangeNotifierProvider<BackupRecoverProvider>(
        create: (_) => BackupRecoverProvider(),
        child: BackupRecoverPage(
          args: readRouteArg<BackupRecoverArgs>(settings.arguments) ??
              const BackupRecoverArgs(),
        ),
      ),
    ),
    AppRoutes.operations: shellAwareModuleEntry(
      routeName: AppRoutes.operations,
      defaultBuilder: (_, __) => const OperationsCenterPage(),
    ),
    AppRoutes.groupCenter: shellAwareModuleEntry(
      routeName: AppRoutes.groupCenter,
      defaultBuilder: (_, __) => ChangeNotifierProvider<GroupCenterProvider>(
        create: (_) => GroupCenterProvider(),
        child: const GroupCenterPage(),
      ),
    ),
    AppRoutes.orchestration: shellAwareModuleEntry(
      routeName: AppRoutes.orchestration,
      defaultBuilder: (_, __) => const OrchestrationPage(),
    ),
  };
}
