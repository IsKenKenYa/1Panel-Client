import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:onepanel_client/features/app_update/pages/app_update_page.dart';
import 'package:onepanel_client/features/app_update/providers/app_update_controller.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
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

  testWidgets('更新页显示当前版本与自动检查设置', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      final controller = AppUpdateController();
      await controller.load();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: controller,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: AppUpdatePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Software update'), findsOneWidget);
      expect(find.text('0.6.2 (1)'), findsOneWidget);
      expect(find.text('Not checked yet'), findsOneWidget);
      expect(find.text('Check for updates'), findsOneWidget);
      expect(
        find.text('Check for updates automatically'),
        findsOneWidget,
      );

      await tester.tap(
        find.widgetWithText(
          SwitchListTile,
          'Check for updates automatically',
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.autoCheckEnabled, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('app_update_auto_check'), isFalse);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
