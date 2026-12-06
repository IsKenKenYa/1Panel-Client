import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/features/host_assets/pages/host_diagnostics_page.dart';
import 'package:onepanel_client/features/logs/pages/system_log_entries_page.dart';
import 'package:onepanel_client/features/openresty/pages/openresty_source_editor_page.dart';
import 'package:onepanel_client/features/runtimes/models/runtime_manage_args.dart';
import 'package:onepanel_client/features/runtimes/pages/node_modules_page.dart';
import 'package:onepanel_client/features/runtimes/pages/node_scripts_page.dart';
import 'package:onepanel_client/features/runtimes/pages/php_config_page.dart';
import 'package:onepanel_client/features/runtimes/pages/php_extensions_page.dart';
import 'package:onepanel_client/features/runtimes/pages/php_supervisor_page.dart';
import 'package:onepanel_client/features/settings/pages/feedback_center_page.dart';
import 'package:onepanel_client/features/settings/pages/menu_settings_page.dart';
import 'package:onepanel_client/features/settings/pages/upgrade_page.dart';
import 'package:onepanel_client/features/logs/providers/system_log_entries_provider.dart';
import 'package:onepanel_client/features/openresty/providers/openresty_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/node_modules_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/node_scripts_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/php_config_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/php_extensions_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/php_supervisor_provider.dart';
import 'package:onepanel_client/features/settings/providers/menu_settings_provider.dart';
import 'package:onepanel_client/features/settings/providers/settings_provider.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:provider/provider.dart';

const RuntimeManageArgs _runtimeArgs = RuntimeManageArgs(
  runtimeId: 1,
  runtimeName: 'php-8.2',
  runtimeKind: 'php',
  codeDir: '/opt/1panel/runtime/php',
);

Widget _wrap(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrentServerController>(
          create: (_) => CurrentServerController(),
        ),
        ChangeNotifierProvider<SystemLogEntriesProvider>(
          create: (_) => SystemLogEntriesProvider(),
        ),
        ChangeNotifierProvider<OpenRestyProvider>(
          create: (_) => OpenRestyProvider(),
        ),
        ChangeNotifierProvider<NodeModulesProvider>(
          create: (_) => NodeModulesProvider(),
        ),
        ChangeNotifierProvider<NodeScriptsProvider>(
          create: (_) => NodeScriptsProvider(),
        ),
        ChangeNotifierProvider<PhpConfigProvider>(
          create: (_) => PhpConfigProvider(),
        ),
        ChangeNotifierProvider<PhpExtensionsProvider>(
          create: (_) => PhpExtensionsProvider(),
        ),
        ChangeNotifierProvider<PhpSupervisorProvider>(
          create: (_) => PhpSupervisorProvider(),
        ),
        ChangeNotifierProvider<MenuSettingsProvider>(
          create: (_) => MenuSettingsProvider(),
        ),
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider(),
        ),
      ],
      child: child,
    ),
  );
}

Future<void> _pumpPage(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(_wrap(page));
  await tester.pump();
}

void main() {
  testWidgets('主机诊断页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const HostDiagnosticsPage());
    expect(find.byType(HostDiagnosticsPage), findsOneWidget);
  });

  testWidgets('系统日志条页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const SystemLogEntriesPage());
    expect(find.byType(SystemLogEntriesPage), findsOneWidget);
  });

  testWidgets('OpenResty 源码编辑页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const OpenRestySourceEditorPage());
    expect(find.byType(OpenRestySourceEditorPage), findsOneWidget);
  });

  testWidgets('Node 模块页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const NodeModulesPage(args: _runtimeArgs));
    expect(find.byType(NodeModulesPage), findsOneWidget);
  });

  testWidgets('Node 脚本页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const NodeScriptsPage(args: _runtimeArgs));
    expect(find.byType(NodeScriptsPage), findsOneWidget);
  });

  testWidgets('PHP 配置页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const PhpConfigPage(args: _runtimeArgs));
    expect(find.byType(PhpConfigPage), findsOneWidget);
  });

  testWidgets('PHP 扩展页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const PhpExtensionsPage(args: _runtimeArgs));
    expect(find.byType(PhpExtensionsPage), findsOneWidget);
  });

  testWidgets('PHP Supervisor 页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const PhpSupervisorPage(args: _runtimeArgs));
    expect(find.byType(PhpSupervisorPage), findsOneWidget);
  });

  testWidgets('反馈中心页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const FeedbackCenterPage());
    expect(find.byType(FeedbackCenterPage), findsOneWidget);
  });

  testWidgets('菜单设置页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const MenuSettingsPage());
    expect(find.byType(MenuSettingsPage), findsOneWidget);
  });

  testWidgets('升级页呈现页面骨架', (tester) async {
    await _pumpPage(tester, const UpgradePage());
    expect(find.byType(UpgradePage), findsOneWidget);
  });
}
