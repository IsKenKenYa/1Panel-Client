import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/features/websites/widgets/website_lifecycle_type_specific_form_widgets.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

/// 网站创建/编辑表单的三个分组卡由 SectionCard 承载：卡片外不重复标题，
/// 字段与回调保持原样，每张卡只有 SectionCard 自带的一层 Card。
void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );
  }

  testWidgets('运行环境卡使用 SectionCard 并保留运行时与站点目录输入', (tester) async {
    String? changedDir;
    await tester.pumpWidget(
      wrap(
        WebsiteLifecycleRuntimeCard(
          runtimes: const <RuntimeInfo>[RuntimeInfo(id: 11, name: 'php-8.2')],
          value: 11,
          siteDir: '/var/www/example',
          onRuntimeChanged: (_) {},
          onSiteDirChanged: (value) => changedDir = value,
        ),
      ),
    );

    expect(find.byType(SectionCard), findsOneWidget);
    expect(find.byType(Card), findsOneWidget, reason: '卡片只由 SectionCard 提供');
    expect(find.text('php-8.2'), findsOneWidget);
    expect(find.text('/var/www/example'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '/var/www/next');
    expect(changedDir, '/var/www/next');
    expect(tester.takeException(), isNull);
  });

  testWidgets('反向代理卡使用 SectionCard 并保留三个输入回调', (tester) async {
    String? changedType;
    String? changedAddress;
    String? changedPort;
    await tester.pumpWidget(
      wrap(
        WebsiteLifecycleProxyCard(
          proxyType: 'http',
          proxyAddress: '127.0.0.1',
          port: '8080',
          onProxyTypeChanged: (value) => changedType = value,
          onProxyAddressChanged: (value) => changedAddress = value,
          onPortChanged: (value) => changedPort = value,
        ),
      ),
    );

    expect(find.byType(SectionCard), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('127.0.0.1'), findsOneWidget);
    expect(find.text('8080'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '10.0.0.2');
    await tester.enterText(find.byType(TextFormField).last, '9090');
    expect(changedAddress, '10.0.0.2');
    expect(changedPort, '9090');
    expect(changedType, isNull);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('tcp').last);
    await tester.pumpAndSettle();
    expect(changedType, 'tcp');
    expect(tester.takeException(), isNull);
  });

  testWidgets('父站点卡使用 SectionCard 并保留站点选择', (tester) async {
    int? changed;
    await tester.pumpWidget(
      wrap(
        WebsiteLifecycleParentCard(
          websites: const <WebsiteInfo>[
            WebsiteInfo(id: 1, primaryDomain: 'one.example.com'),
            WebsiteInfo(id: 2, primaryDomain: 'two.example.com'),
          ],
          value: 1,
          onChanged: (value) => changed = value,
        ),
      ),
    );

    expect(find.byType(SectionCard), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
    expect(find.text('one.example.com'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('two.example.com').last);
    await tester.pumpAndSettle();
    expect(changed, 2);
    expect(tester.takeException(), isNull);
  });
}
