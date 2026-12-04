import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_clam_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_device_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_fail2ban_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_ftp_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_supervisor_page.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_clam_provider.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_device_provider.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_fail2ban_provider.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_ftp_provider.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:provider/provider.dart';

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
        ChangeNotifierProvider<ToolboxDeviceProvider>(
          create: (_) => ToolboxDeviceProvider(),
        ),
        ChangeNotifierProvider<ToolboxFail2banProvider>(
          create: (_) => ToolboxFail2banProvider(),
        ),
        ChangeNotifierProvider<ToolboxFtpProvider>(
          create: (_) => ToolboxFtpProvider(),
        ),
        ChangeNotifierProvider<ToolboxClamProvider>(
          create: (_) => ToolboxClamProvider(),
        ),
      ],
      child: child,
    ),
  );
}

void main() {
  testWidgets('工具箱设备页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const ToolboxDevicePage()));
    await tester.pump();

    expect(find.byType(ToolboxDevicePage), findsOneWidget);
  });

  testWidgets('工具箱 Fail2ban 页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const ToolboxFail2banPage()));
    await tester.pump();

    expect(find.byType(ToolboxFail2banPage), findsOneWidget);
  });

  testWidgets('工具箱 FTP 页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const ToolboxFtpPage()));
    await tester.pump();

    expect(find.byType(ToolboxFtpPage), findsOneWidget);
  });

  testWidgets('工具箱病毒扫描页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const ToolboxClamPage()));
    await tester.pump();

    expect(find.byType(ToolboxClamPage), findsOneWidget);
  });

  testWidgets('Supervisor 页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const ToolboxSupervisorPage()));
    await tester.pump();

    expect(find.byType(ToolboxSupervisorPage), findsOneWidget);
  });
}
