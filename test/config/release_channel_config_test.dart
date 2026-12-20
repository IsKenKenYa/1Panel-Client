import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/features/shell/widgets/channel_watermark_badge_widget.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

double _contrast(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  return ((l1 > l2 ? l1 : l2) + 0.05) / ((l1 > l2 ? l2 : l1) + 0.05);
}

void main() {
  test('调试默认渠道为 Beta 且允许调整日志级别', () {
    expect(AppReleaseChannelConfig.current, AppReleaseChannel.beta);
    expect(AppReleaseChannelConfig.channelStorageValue, 'beta');
    expect(AppReleaseChannelConfig.allowLogLevelSelection, isTrue);
  });

  testWidgets('Beta 水印标识平直显示在顶部居中，不遮挡底栏与左侧列表', (tester) async {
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
    expect(align.alignment, Alignment.topCenter);
    // 徽标垂直中心应与 AppBar (kToolbarHeight = 56) 标题行居中齐平，不再贴近顶部状态栏。
    final badgeRect = tester.getRect(find.text('Beta'));
    expect(badgeRect.center.dy, closeTo(kToolbarHeight / 2, 1.0));
  });

  test('模块着色图标底块在深浅主题下均满足 3:1 以上无障碍对比度', () {
    const accents = [
      Color(0xFF2563EB),
      Color(0xFF0284C7),
      Color(0xFF0891B2),
      Color(0xFF4F46E5),
      Color(0xFF059669),
      Color(0xFF7C3AED),
      Color(0xFF0D9488),
      Color(0xFFE11D48),
      Color(0xFF475569),
      Color(0xFF16A34A),
      Color(0xFF0EA5E9),
      Color(0xFFEA580C),
      Color(0xFFD97706),
      Color(0xFFDC2626),
      Color(0xFF64748B),
    ];
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final scheme = ColorScheme.fromSeed(
        seedColor: AppDesignTokens.seedColor,
        brightness: brightness,
      );
      for (final accent in accents) {
        final bg = Color.alphaBlend(
          SectionEntryIconBadge.backgroundFor(accent, scheme),
          scheme.surfaceContainer,
        );
        final fg = SectionEntryIconBadge.foregroundFor(accent, scheme);
        expect(
          _contrast(fg, bg),
          greaterThanOrEqualTo(3.0),
          reason: '$brightness $accent 对比度不足',
        );
      }
    }
  });
}
