import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/data/panels/dpanel_adapter.dart';
import 'package:onepanel_client/data/panels/panel_adapter.dart';

void main() {
  final liveUrl = Platform.environment['DPANEL_LIVE_URL'] ?? '';
  final username = Platform.environment['DPANEL_LIVE_USER'] ?? 'admin';
  final password = Platform.environment['DPANEL_LIVE_PASSWORD'] ?? '';

  test(
    'DPanelAdapter 与真实 DPanel 容器联调：登录、连接探测、能力、指标与容器列表',
    () async {
      final config = ApiConfig(
        id: 'dpanel-live',
        name: 'Local DPanel',
        url: liveUrl,
        apiKey: '',
        panelType: DPanelAdapter.panelTypeId,
        additionalCredentials: {
          DPanelAdapter.fieldUsername: username,
          DPanelAdapter.fieldPassword: password,
        },
      );
      final session = const DPanelAdapter().open(config);
      addTearDown(session.close);

      final conn = await session.testConnection();
      expect(conn.success, isTrue, reason: conn.errorMessage);
      expect(conn.operatingSystem, isNotNull);
      expect(conn.responseTime, isNotNull);

      final caps = await session.loadCapabilities();
      expect(caps['connection'], PanelAccess.read);
      expect(caps['metrics'], PanelAccess.read);
      expect(caps['containers'], PanelAccess.write);

      final overview = await session.loadOverview();
      expect(overview.panelVersion, isNotNull);
      expect(overview.dockerVersion, isNotNull);
      expect(overview.containerCount, greaterThan(0));
      expect(overview.runningCount, greaterThan(0));

      final metrics = await session.loadMetrics();
      expect(metrics.isReachable, isTrue);
      expect(metrics.hasDockerSummary, isTrue);
      expect(metrics.containersTotal, greaterThan(0));
      expect(metrics.containersRunning, greaterThan(0));
      expect(metrics.imagesCount, greaterThan(0));
      expect(metrics.engineVersion, startsWith('Docker '));

      final containers = await session.listContainers();
      expect(containers, isNotEmpty);
      expect(
        containers.any((c) => c.name.contains('kenpanel-dpanel')),
        isTrue,
      );

      final images = await session.listImages();
      expect(images, isNotEmpty);

      final networks = await session.listNetworks();
      expect(networks, isNotEmpty);

      final detail = await session.getContainerDetail(containers.first.id);
      expect(detail['info'], isA<Map>());
    },
    skip: liveUrl.isEmpty || password.isEmpty
        ? '未设置 DPANEL_LIVE_URL / DPANEL_LIVE_PASSWORD'
        : false,
  );
}
