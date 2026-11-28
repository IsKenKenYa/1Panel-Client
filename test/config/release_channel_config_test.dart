import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/features/shell/widgets/channel_watermark_badge_widget.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

void main() {
  test('调试默认渠道为 Beta 且允许调整日志级别', () {
    expect(AppReleaseChannelConfig.current, AppReleaseChannel.beta);
    expect(AppReleaseChannelConfig.channelStorageValue, 'beta');
    expect(AppReleaseChannelConfig.allowLogLevelSelection, isTrue);
  });

  testWidgets('Beta 水印标识平直显示且不旋转遮挡左侧列表', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('zh'),
        home: Scaffold(body: ChannelWatermarkBadgeWidget()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Beta'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ChannelWatermarkBadgeWidget),
        matching: find.byType(Transform),
      ),
      findsNothing,
    );
    final align = tester.widget<Align>(
      find.descendant(
        of: find.byType(ChannelWatermarkBadgeWidget),
        matching: find.byType(Align),
      ),
    );
    expect(align.alignment, Alignment.bottomRight);
  });
}
