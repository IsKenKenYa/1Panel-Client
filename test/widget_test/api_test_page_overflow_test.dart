import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/features/settings/pages/api_test_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

import 'ui_overflow_test_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ApiTestPage overflow guard', () {
    final longName =
        'Primary Server ${List.filled(10, 'International-Node').join('-')}';
    final longUrl =
        'https://${List.filled(10, 'very-long-host-segment').join('.')}.example.com/${List.filled(12, 'api-path-segment').join('/')}';
    final apiKey = List.filled(40, 'a').join();

    final config = ApiConfig(
      id: 'server-1',
      name: longName,
      url: longUrl,
      apiKey: apiKey,
    );

    for (final variant in kCoreOverflowVariants) {
      testWidgets('config rows remain stable in ${variant.name}',
          (tester) async {
        await pumpOverflowHarness(
          tester,
          variant: variant,
          wrapWithScaffold: false,
          child: ApiTestView(
            config: config,
            selectedEndpoint: '/api/v2/dashboard/base/os',
            onEndpointChanged: (_) => fail('Unexpected endpoint change'),
            onRefresh: () => fail('Unexpected refresh'),
            onTest: () => fail('Unexpected request'),
          ),
        );

        await expectNoFlutterExceptions(
          tester,
          reason: 'ApiTestPage raised Flutter exceptions for ${variant.name}',
        );

        final nameFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Text && (widget.data?.contains(longName) ?? false),
        );
        expect(nameFinder, findsOneWidget);
        final nameWidget = tester.widget<Text>(nameFinder);
        expect(nameWidget.maxLines, 2);
        expect(nameWidget.overflow, TextOverflow.ellipsis);

        final urlFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Text && (widget.data?.contains(longUrl) ?? false),
        );
        expect(urlFinder, findsOneWidget);
        final urlWidget = tester.widget<Text>(urlFinder);
        expect(urlWidget.maxLines, 2);
        expect(urlWidget.overflow, TextOverflow.ellipsis);
      });
    }
  });

  testWidgets('只允许对 1Panel 执行诊断，短密钥保持隐藏', (tester) async {
    final config = ApiConfig(
      id: 'community-1',
      panelType: 'community',
      name: 'Community',
      url: 'https://localhost',
      apiKey: 'secret',
    );
    final variant = kCoreOverflowVariants.first;
    final l10n = lookupAppLocalizations(variant.locale);
    await pumpOverflowHarness(
      tester,
      variant: variant,
      wrapWithScaffold: false,
      child: ApiTestView(
        config: config,
        selectedEndpoint: '/api/v2/dashboard/base/os',
        onEndpointChanged: (_) => fail('Unexpected endpoint change'),
        onRefresh: () => fail('Unexpected refresh'),
        onTest: () => fail('Unexpected request'),
      ),
    );
    final action = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, l10n.apiTestRunButton),
    );
    expect(action.onPressed, isNull);
    expect(find.textContaining(config.apiKey), findsNothing);
  });

  testWidgets('ApiTestView 英文界面完全英文，中文界面显示中文', (tester) async {
    final config = ApiConfig(
      id: 'srv-1',
      name: 'Prod Node',
      url: 'https://example.test:8443',
      apiKey: 'TEST_TOKEN',
    );
    final enVariant = kCoreOverflowVariants.firstWhere(
      (v) => v.locale.languageCode == 'en',
      orElse: () => kCoreOverflowVariants.first,
    );
    await pumpOverflowHarness(
      tester,
      variant: enVariant,
      wrapWithScaffold: false,
      child: ApiTestView(
        config: config,
        selectedEndpoint: '/api/v2/dashboard/base/os',
        onEndpointChanged: (_) {},
        onRefresh: () {},
        onTest: () {},
      ),
    );
    expect(find.text('API Probe'), findsOneWidget);
    expect(find.text('Current API Configuration'), findsOneWidget);
    expect(find.text('Test API'), findsOneWidget);
    expect(find.text('Test Result'), findsOneWidget);
    expect(find.text('API Documentation'), findsOneWidget);
    final cjk = RegExp(r'[\u4e00-\u9fff]');
    for (final textWidget in tester.widgetList<Text>(find.byType(Text))) {
      expect(
        cjk.hasMatch(textWidget.data ?? ''),
        isFalse,
        reason: '英文界面发现未国际化中文: ${textWidget.data}',
      );
    }
  });
}
