import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:onepanel_client/core/services/app_settings_controller.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/features/settings/pages/settings_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'KenPanel',
      packageName: 'com.iskenkenya.onepanel',
      version: '0.6.2',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  testWidgets('设置搜索按标题与副标题过滤并恢复', (tester) async {
    final settings = AppSettingsController();
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Software update');
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.widgetWithText(ListTile, 'Software update'), findsOneWidget);
    expect(find.text('App Lock', skipOffstage: false), findsNothing);
    expect(find.text('No matching settings'), findsNothing);

    await tester.enterText(find.byType(TextField), 'not-a-setting');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('No matching settings'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('App Lock', skipOffstage: false), findsOneWidget);
  });
}
