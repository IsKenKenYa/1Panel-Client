import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/services/logs/logs_service.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/system_log_models.dart';
import 'package:onepanel_client/features/logs/pages/system_log_entries_page.dart';
import 'package:onepanel_client/features/logs/providers/system_log_entries_provider.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:provider/provider.dart';

class _MockLogsService extends Mock implements LogsService {}

class _ActiveServerController extends CurrentServerController {
  static final ApiConfig _server = ApiConfig(
    id: 'server-1',
    name: 'demo-panel',
    url: 'https://demo.example.com',
    apiKey: 'fixture-key',
  );

  @override
  bool get hasServer => true;

  @override
  ApiConfig? get currentServer => _server;

  @override
  String? get currentServerId => _server.id;
}

void main() {
  late _MockLogsService service;

  setUpAll(() {
    registerFallbackValue(const SystemLogSearch());
  });

  setUp(() {
    service = _MockLogsService();
    when(() => service.loadRunningServices())
        .thenAnswer((_) async => <String>[]);
    when(() => service.readSystemLogs(any())).thenAnswer(
      (_) async => const SystemLogPage(),
    );
  });

  Widget wrap() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
        ),
        ChangeNotifierProvider<SystemLogEntriesProvider>(
          create: (_) => SystemLogEntriesProvider(service: service),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const SystemLogEntriesPage(),
      ),
    );
  }

  testWidgets('journalctl 来源没有说明文本时不渲染空状态卡', (tester) async {
    when(() => service.loadSystemLogStatus()).thenAnswer(
      (_) async => const SystemLogStatus(
        source: SystemLogSourceKind.journalctl,
        version: 'v2',
        keywordFilterSupported: true,
      ),
    );

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('journalctl'), findsOneWidget);
    expect(find.text('v2'), findsOneWidget);
    expect(
      find.byType(SectionCard),
      findsNothing,
      reason: '没有说明文本时只渲染标题行，不出现空卡片',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('file 来源带服务端说明时用 SectionCard 展示', (tester) async {
    when(() => service.loadSystemLogStatus()).thenAnswer(
      (_) async => const SystemLogStatus(
        source: SystemLogSourceKind.file,
        message: 'file source cannot filter by keyword',
        keywordFilterSupported: false,
      ),
    );

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('file'), findsOneWidget);
    expect(find.byType(SectionCard), findsOneWidget);
    expect(find.text('file source cannot filter by keyword'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
