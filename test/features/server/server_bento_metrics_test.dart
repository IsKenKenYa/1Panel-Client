import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/metric_colors.dart';
import 'package:onepanel_client/data/models/server_models.dart';
import 'package:onepanel_client/data/panels/dpanel_adapter.dart';
import 'package:onepanel_client/features/server/widgets/server_card.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final light = l1 > l2 ? l1 : l2;
  final dark = l1 > l2 ? l2 : l1;
  return (light + 0.05) / (dark + 0.05);
}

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
    final cpuCell = tester.getRect(
      find.ancestor(of: find.text('2.3%'), matching: find.byType(Container)).first,
    );
    final memCell = tester.getRect(
      find.ancestor(of: find.text('14.9%'), matching: find.byType(Container)).first,
    );
    expect(cpuCell.height, closeTo(memCell.height, 0.5));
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
        cpuPercent: 48.0,
        containerCpuPercent: 0.2,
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
    expect(find.text('20.5 MB'), findsOneWidget);
    expect(find.text('CPU 0.2%'), findsOneWidget);
    final imgCell = tester.getRect(
      find.ancestor(of: find.text('69'), matching: find.byType(Container)).first,
    );
    final usageCell = tester.getRect(
      find.ancestor(of: find.text('20.5 MB'), matching: find.byType(Container)).first,
    );
    expect(imgCell.height, closeTo(usageCell.height, 0.5));
    expect(tester.takeException(), isNull);

    await pumpCard(tester, data: dockerCard, width: 280, textScale: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('英文不可达标签在窄屏放大字号下换行且不溢出，指标文本满足 4.5:1 对比度', (
    tester,
  ) async {
    final offlineCard = ServerCardViewModel(
      config: ApiConfig(
        id: 'host-offline',
        name: 'Very Long Production Node Name',
        url: 'https://offline.example.com:8443',
        apiKey: '',
      ),
      isCurrent: false,
      metrics: const ServerMetricsSnapshot(isReachable: false),
    );

    await pumpCard(
      tester,
      data: offlineCard,
      width: 280,
      textScale: 2,
      locale: const Locale('en'),
    );
    expect(find.text('Panel unreachable'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final brightness in [Brightness.light, Brightness.dark]) {
      final scheme = ColorScheme.fromSeed(
        seedColor: AppDesignTokens.seedColor,
        brightness: brightness,
      );
      for (final semantic in [
        AppDesignTokens.success,
        AppDesignTokens.warning,
        AppDesignTokens.danger,
      ]) {
        final fg = accessibleMetricTextColor(semantic, scheme);
        final pillBg = Color.alphaBlend(
          semantic.withValues(alpha: 0.14),
          scheme.surfaceContainerLow,
        );
        expect(
          _contrastRatio(fg, pillBg),
          greaterThanOrEqualTo(4.5),
          reason: '$brightness $semantic 对比度不足',
        );
      }
    }
  });

  testWidgets('离线主机卡片中 CPU 与内存的 -- 数值与标签同行靠右展示', (tester) async {
    final offlineCard = ServerCardViewModel(
      config: ApiConfig(
        id: 'host-offline-align',
        name: 'Offline Node',
        url: 'https://offline.example.test:8443',
        apiKey: '',
      ),
      isCurrent: false,
      metrics: const ServerMetricsSnapshot(isReachable: false),
    );

    await pumpCard(
      tester,
      data: offlineCard,
      width: 390,
      textScale: 1,
      locale: const Locale('zh'),
    );

    for (final label in ['负载', 'CPU', '内存']) {
      final labelRect = tester.getRect(find.text(label));
      final cellRect = tester.getRect(
        find
            .ancestor(of: find.text(label), matching: find.byType(Container))
            .first,
      );
      final dashInCell = find.descendant(
        of: find
            .ancestor(of: find.text(label), matching: find.byType(Container))
            .first,
        matching: find.text('--'),
      );
      final dashRect = tester
          .widgetList(dashInCell)
          .map((_,) => null)
          .toList();
      expect(dashRect, isNotEmpty);
      final headerDashRect = dashInCell
          .evaluate()
          .map((element) => (element.renderObject! as RenderBox))
          .map((box) => box.localToGlobal(Offset.zero) & box.size)
          .firstWhere((rect) => (rect.center.dy - labelRect.center.dy).abs() < 8);
      expect(
        headerDashRect.center.dy,
        closeTo(labelRect.center.dy, 2.0),
        reason: '$label 的 -- 未与标签同行居中',
      );
      expect(
        headerDashRect.left,
        greaterThan(labelRect.right),
        reason: '$label 的 -- 未在标签右侧展示',
      );
      expect(
        headerDashRect.center.dx,
        greaterThan(cellRect.center.dx),
        reason: '$label 的 -- 未靠右展示',
      );
    }
    expect(tester.takeException(), isNull);
  });
}
