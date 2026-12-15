import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/features/containers/pages/container_maintenance_page.dart';
import 'package:onepanel_client/features/containers/pages/image_operations_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

/// 容器维护与镜像操作页的分区卡由 SectionCard 承载，标题放在卡片外，
/// 页面只有 SectionCard 自带的一层 Card。
void main() {
  Widget wrap(Widget child, {Locale locale = const Locale('en')}) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: child,
    );
  }

  testWidgets('容器维护页两张分区卡使用 SectionCard 并显示清理说明', (tester) async {
    await tester.pumpWidget(wrap(const ContainerMaintenancePage()));
    await tester.pump();

    expect(find.byType(SectionCard), findsNWidgets(2));
    expect(find.byType(Card), findsNWidgets(2));
    final cards =
        tester.widgetList<SectionCard>(find.byType(SectionCard)).toList();
    expect(cards[0].title, 'Commit Container');
    expect(cards[1].title, 'Prune Stopped Containers');
    expect(
      find.text('Remove all stopped containers to reclaim disk space.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('容器维护页清理说明随语言切换为中文', (tester) async {
    await tester.pumpWidget(
      wrap(const ContainerMaintenancePage(), locale: const Locale('zh')),
    );
    await tester.pump();

    expect(find.text('清理全部已停止的容器以释放磁盘空间。'), findsOneWidget);
    expect(
      find.text('Remove all stopped containers to reclaim disk space.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('镜像操作页三张分区卡使用 SectionCard', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(const ImageOperationsPage()));
    await tester.pump();

    expect(find.byType(SectionCard), findsNWidgets(3));
    expect(find.byType(Card), findsNWidgets(3));
    final titles = tester
        .widgetList<SectionCard>(find.byType(SectionCard))
        .map((card) => card.title)
        .toList(growable: false);
    expect(titles, <String>['Push Image', 'Save Image to Tar', 'Tag Image']);
    expect(tester.takeException(), isNull);
  });
}
