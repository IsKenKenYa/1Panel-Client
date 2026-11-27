import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/data/panels/dpanel_adapter.dart';
import 'package:onepanel_client/features/server/server_models.dart';
import 'package:onepanel_client/features/server/widgets/server_card.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester, {
    required ServerCardViewModel data,
    double width = 390,
    double textScale = 1,
    Locale locale = const Locale('zh'),
  }) async {
    await tester.binding.setSurfaceSize(Size(width, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ServerCard(
              data: data,
              onTap: () {},
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('1Panel 主机卡片展示负载、CPU、内存、磁盘与运行时长且窄屏放大不溢出', (
    tester,
  ) async {
    final hostCard = ServerCardViewModel(
      config: ApiConfig(
        id: 'host-1',
        name: '生产节点 A',
        url: 'https://prod.example.com:8443',
        apiKey: '',
      ),
      isCurrent: true,
      metrics: const ServerMetricsSnapshot(
        cpuPercent: 2.3,
        memoryPercent: 14.9,
        diskPercent: 22.0,
        load: 0.12,
        loadPercent: 1.0,
        cpuCores: 8,
        memoryUsedBytes: 15891378995,
        diskUsedBytes: 105334077849,
        diskMountPath: '/',
        uptimeSeconds: 72 * 86400,
        isReachable: true,
        latencyMs: 18,
      ),
    );

    await pumpCard(tester, data: hostCard, width: 390, textScale: 1);
    expect(find.text('生产节点 A'), findsOneWidget);
    expect(find.text('72天'), findsOneWidget);
    expect(find.text('流畅'), findsOneWidget);
    expect(find.text('8核'), findsOneWidget);
    expect(find.text('2.3%'), findsOneWidget);
    expect(find.text('14.9%'), findsOneWidget);
    expect(find.text('22%'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpCard(tester, data: hostCard, width: 280, textScale: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DPanel 容器面板卡片展示容器运行数、镜像数、引擎版本与容器占用且窄屏不溢出', (
    tester,
  ) async {
    final dockerCard = ServerCardViewModel(
      config: ApiConfig(
        id: 'dp-1',
        name: 'Local Docker',
        url: 'http://127.0.0.1:18807',
        apiKey: '',
        panelType: DPanelAdapter.panelTypeId,
      ),
      isCurrent: false,
      metrics: const ServerMetricsSnapshot(
        cpuPercent: 0.2,
        containersTotal: 19,
        containersRunning: 1,
        containersStopped: 18,
        imagesCount: 69,
        containerMemoryUsedBytes: 21454848,
        engineVersion: 'Docker 29.9.3',
        panelVersion: '1.11.3',
        isReachable: true,
        latencyMs: 12,
      ),
    );

    await pumpCard(tester, data: dockerCard, width: 390, textScale: 1);
    expect(find.text('Local Docker'), findsOneWidget);
    expect(find.text('1 / 19'), findsOneWidget);
    expect(find.text('已停止 18'), findsOneWidget);
    expect(find.text('69'), findsOneWidget);
    expect(find.text('Docker 29.9.3'), findsOneWidget);
    expect(find.text('0.2% · 20.5 MB'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpCard(tester, data: dockerCard, width: 280, textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
