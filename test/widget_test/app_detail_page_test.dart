import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/features/apps/app_detail_page.dart';
import 'package:onepanel_client/core/services/apps/app_service.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

class MockAppService extends Mock implements AppService {}

void main() {
  late MockAppService mockAppService;
  late AppItem testApp;

  setUp(() {
    mockAppService = MockAppService();
    testApp = AppItem(
      id: 1,
      key: 'test-app',
      name: 'Test App',
      type: 'runtime',
      versions: ['1.0.0'],
    );
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Provider<AppService>.value(
        value: mockAppService,
        child: AppDetailPage(app: testApp),
      ),
    );
  }

  testWidgets('AppDetailPage renders without crashing', (tester) async {
    when(() => mockAppService.getAppByKey(any()))
        .thenAnswer((_) async => testApp);
    when(() => mockAppService.getAppDetail(any(), any(), any()))
        .thenAnswer((_) async => testApp);

    await tester.pumpWidget(createWidgetUnderTest());

    expect(find.byType(AppDetailPage), findsOneWidget);
  });

  testWidgets('AppDetailPage shows skeleton loading then MDUI3E sections',
      (tester) async {
    final detailedApp = AppItem(
      id: 1,
      key: 'redis',
      name: 'Test App',
      type: 'runtime',
      versions: ['1.0.0'],
      architectures: 'amd64,arm64',
      memoryRequired: 512 * 1024 * 1024,
      gpuSupport: false,
      website: 'https://redis.io',
      github: 'https://github.com/redis/redis',
      readMe: 'Detailed Readme Content',
      description: 'Detailed Description',
    );

    when(() => mockAppService.getAppByKey(any())).thenAnswer((_) async {
      await Future.delayed(const Duration(milliseconds: 80));
      return detailedApp;
    });
    when(() => mockAppService.getAppDetail(any(), any(), any()))
        .thenAnswer((_) async {
      await Future.delayed(const Duration(milliseconds: 80));
      return detailedApp;
    });

    await tester.pumpWidget(createWidgetUnderTest());

    expect(find.byType(AppSkeletonList), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('Detailed Readme Content'), findsOneWidget);
    expect(find.text('Detailed Description'), findsOneWidget);
    expect(find.byType(SectionPropertyList), findsOneWidget);
    expect(find.text('redis'), findsOneWidget);
    expect(find.text('amd64,arm64'), findsOneWidget);
    expect(find.text('Website'), findsOneWidget);
    expect(find.text('GitHub'), findsOneWidget);
  });

  testWidgets('AppDetailPage does not throw ProviderNotFoundException',
      (tester) async {
    when(() => mockAppService.getAppByKey(any()))
        .thenAnswer((_) async => testApp);
    when(() => mockAppService.getAppDetail(any(), any(), any()))
        .thenAnswer((_) async => testApp);

    await tester.pumpWidget(createWidgetUnderTest());
    expect(tester.takeException(), isNull);
  });
}
