import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/features/onboarding/onboarding_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

/// reduceMotion 开启时引导页翻页直达终态：点击下一步后不经过位移动画，
/// 下一帧即显示第二页与返回按钮。
void main() {
  testWidgets('reduceMotion 开启时引导页翻页直达终态', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: OnboardingPage(),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('Manage multiple server panels in one client'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);

    await tester.tap(find.text('Next'));
    await tester.pump();

    expect(find.text('Keep everyday operations close'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
