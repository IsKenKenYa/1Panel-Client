import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';
import 'package:onepanel_client/features/runtimes/widgets/runtime_detail_advanced_tab_widget.dart';
import 'package:onepanel_client/features/runtimes/widgets/runtime_detail_config_tab_widget.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

/// 运行时详情配置页与高级页的分区卡由 SectionCard 承载，页面只有一层 Card。
void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: child,
    );
  }

  final runtime = RuntimeInfo(
    id: 11,
    name: 'php-8.2',
    type: 'php',
    image: 'php:8.2',
    codeDir: '/opt/php',
    path: '/opt/php/bin',
    port: '9000',
    container: 'php-8.2',
    params: const <String, dynamic>{'memory_limit': '256M'},
  );

  testWidgets('运行时配置页由 SectionCard 承载并保留参数与配置行', (tester) async {
    await tester.pumpWidget(wrap(RuntimeDetailConfigTabWidget(runtime: runtime)));
    await tester.pumpAndSettle();

    expect(find.byType(SectionCard), findsOneWidget);
    expect(find.byType(Card), findsOneWidget, reason: '卡片只由 SectionCard 提供');
    expect(find.textContaining('php:8.2'), findsOneWidget);
    expect(find.textContaining('/opt/php/bin'), findsOneWidget);
    expect(find.textContaining('memory_limit: 256M'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('运行时高级页由 SectionCard 承载并保留备注与操作入口', (tester) async {
    final controller = TextEditingController(text: 'remark');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      wrap(
        RuntimeDetailAdvancedTabWidget(
          runtime: runtime,
          remarkController: controller,
          onSaveRemark: () async {},
          canOpenAdvanced: true,
          isSavingRemark: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SectionCard), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
