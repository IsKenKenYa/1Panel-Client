import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/logs_models.dart';
import 'package:onepanel_client/features/logs/widgets/login_log_card_widget.dart';
import 'package:onepanel_client/features/logs/widgets/system_log_file_card_widget.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';

/// 日志条目卡按列表卡标准渲染：AppCard 承载图标徽标、标题、信息行与操作，
/// 窄屏下长文本截断且不溢出。
void main() {
  Widget wrap(Widget child, {double width = 390}) {
    return MaterialApp(
      theme: AppTheme.getLightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('zh'),
      home: Scaffold(
        body: SizedBox(
          width: width,
          child: ListView(children: <Widget>[child]),
        ),
      ),
    );
  }

  testWidgets('登录日志卡使用 AppCard 并展示状态徽标、信息行与复制操作', (tester) async {
    var copied = false;
    await tester.pumpWidget(
      wrap(
        LoginLogCardWidget(
          item: const LoginLogEntry(
            id: 1,
            ip: '203.0.113.9',
            address: '中国 广东 深圳',
            agent: 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)',
            status: 'success',
            createdAt: '2026-12-14T10:00:00+08:00',
            message: '登录成功',
          ),
          onCopy: () => copied = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppCard), findsOneWidget);
    expect(find.byType(Card), findsOneWidget, reason: '卡片只由 AppCard 提供');
    expect(find.text('203.0.113.9'), findsOneWidget);
    expect(find.text('中国 广东 深圳'), findsOneWidget);
    expect(find.textContaining('Mozilla/5.0'), findsOneWidget);
    expect(find.textContaining('成功'), findsOneWidget);

    final badge = tester.widget<SectionEntryIconBadge>(
      find.byType(SectionEntryIconBadge),
    );
    expect(badge.color, AppDesignTokens.success);

    await tester.tap(find.byTooltip('复制'));
    await tester.pump();
    expect(copied, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('登录日志卡失败状态用危险色徽标，长文本窄屏不溢出', (tester) async {
    await tester.pumpWidget(
      wrap(
        LoginLogCardWidget(
          item: LoginLogEntry(
            ip: '198.51.100.254',
            address: '很长很长的归属地址文本用于验证窄屏截断行为' * 3,
            agent: 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36' * 4,
            status: 'failed',
            createdAt: '2026-12-14T10:00:00+08:00',
          ),
          onCopy: () {},
        ),
        width: 320,
      ),
    );
    await tester.pumpAndSettle();

    final badge = tester.widget<SectionEntryIconBadge>(
      find.byType(SectionEntryIconBadge),
    );
    expect(badge.color, AppDesignTokens.danger);
    expect(tester.takeException(), isNull);
  });

  testWidgets('系统日志文件卡使用 AppCard 并提供查看入口', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      wrap(
        SystemLogFileCardWidget(
          fileName: 'nginx-access.log',
          onOpen: () => opened = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppCard), findsOneWidget);
    expect(find.text('nginx-access.log'), findsOneWidget);
    final badge = tester.widget<SectionEntryIconBadge>(
      find.byType(SectionEntryIconBadge),
    );
    expect(badge.icon, Icons.description_outlined);

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(opened, isTrue);
    expect(tester.takeException(), isNull);
  });
}
