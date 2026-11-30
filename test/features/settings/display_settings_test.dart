import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_text_scale.dart';
import 'package:onepanel_client/core/theme/theme_controller.dart';
import 'package:onepanel_client/features/settings/screens/theme_settings_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('字号与减少动画设置写入偏好并立即更新', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final theme = ThemeController();
    await theme.load();
    addTearDown(theme.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: theme,
        child: Provider<ColorScheme?>.value(
          value: null,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: ThemeSettingsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Large'));
    await tester.pump();
    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();
    expect(theme.textScale, AppTextScale.large);

    await tester.ensureVisible(
      find.widgetWithText(SwitchListTile, 'Reduce motion'),
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(SwitchListTile, 'Reduce motion'));
    await tester.pumpAndSettle();
    expect(theme.reduceMotion, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_text_scale'), 'large');
    expect(prefs.getBool('app_reduce_motion'), isTrue);
  });
}
