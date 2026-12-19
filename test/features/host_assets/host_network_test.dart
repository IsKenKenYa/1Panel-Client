import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/api/v2/host_network_v2.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/host_network_models.dart';
import 'package:onepanel_client/data/repositories/host_network_repository.dart';
import 'package:onepanel_client/features/host_assets/pages/host_network_page.dart';
import 'package:onepanel_client/features/host_assets/providers/host_network_provider.dart';
import 'package:onepanel_client/features/host_assets/services/host_network_service.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:provider/provider.dart';

class _MockDioClient extends Mock implements DioClient {}

class _FakeCurrentServerController extends CurrentServerController {
  final ApiConfig _config = ApiConfig(
    id: 'server-1',
    name: 'Test Server',
    url: 'https://example.test',
    apiKey: 'TEST_TOKEN',
  );

  @override
  bool get hasServer => true;

  @override
  ApiConfig? get currentServer => _config;

  @override
  String? get currentServerId => _config.id;
}

class _FakeHostNetworkRepository extends HostNetworkRepository {
  _FakeHostNetworkRepository({required this.overview});

  final HostNetworkOverview overview;
  bool failNextOverview = false;
  int batchCallCount = 0;
  final List<int> batchSizes = <int>[];
  String? lastAction;
  String? lastConfirmation;

  @override
  Future<HostNetworkOverview> getOverview() async {
    if (failNextOverview) {
      throw StateError('refresh failed');
    }
    return overview;
  }

  @override
  Future<void> addAddress(HostNetworkAddressChange request) async {
    lastAction = 'addAddress:${request.interfaceName}:${request.address}';
    lastConfirmation = request.confirmation;
  }

  @override
  Future<void> deleteAddress(HostNetworkAddressChange request) async {
    lastAction = 'deleteAddress:${request.interfaceName}:${request.address}';
    lastConfirmation = request.confirmation;
  }

  @override
  Future<void> addRoute(HostNetworkRouteChange request) async {
    lastAction = 'addRoute:${request.route.destination}';
    lastConfirmation = request.confirmation;
  }

  @override
  Future<void> deleteRoute(HostNetworkRouteChange request) async {
    lastAction = 'deleteRoute:${request.route.destination}';
    lastConfirmation = request.confirmation;
  }

  @override
  Future<HostNetworkRouteCheck> checkRoute(HostNetworkRoute route) async {
    return const HostNetworkRouteCheck(reachable: true, message: 'ok');
  }

  @override
  Future<List<HostNetworkRouteCheck>> checkRoutesBatch(
    List<HostNetworkRoute> routes,
  ) async {
    batchCallCount++;
    batchSizes.add(routes.length);
    return List<HostNetworkRouteCheck>.generate(
      routes.length,
      (_) => const HostNetworkRouteCheck(reachable: true, message: 'ok'),
    );
  }
}

void main() {
  const sampleOverview = HostNetworkOverview(
    persistence: HostNetworkPersistence(
      supported: true,
      os: 'ubuntu',
      reason: 'netplan',
    ),
    interfaces: <HostNetworkInterface>[
      HostNetworkInterface(
        name: 'eth0',
        state: 'up',
        mac: '00:11:22:33:44:55',
        mtu: 1500,
        addresses: <HostNetworkAddress>[
          HostNetworkAddress(
            address: '192.0.2.10/24',
            family: 'IPv4',
            scope: 'global',
            editable: true,
          ),
        ],
      ),
    ],
    routes: <HostNetworkRoute>[
      HostNetworkRoute(
        destination: '198.51.100.0/24',
        gateway: '192.0.2.1',
        interfaceName: 'eth0',
        metric: 100,
        family: 'IPv4',
        editable: true,
      ),
    ],
  );

  group('HostNetwork models & API', () {
    test('HostNetworkRouteBatchCheck enforces 1..16 range', () {
      expect(
        () => const HostNetworkRouteBatchCheck(routes: <HostNetworkRoute>[])
            .validate(),
        throwsArgumentError,
      );
      final tooMany = List<HostNetworkRoute>.generate(
        17,
        (index) => HostNetworkRoute(
          destination: '198.51.100.$index/32',
          family: 'IPv4',
        ),
      );
      expect(
        () => HostNetworkRouteBatchCheck(routes: tooMany).validate(),
        throwsArgumentError,
      );
    });

    test('HostNetworkV2Api calls all 7 routes', () async {
      final client = _MockDioClient();
      when(() => client.get<Map<String, dynamic>>('/api/v2/hosts/network'))
          .thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          statusCode: 200,
          data: <String, dynamic>{'data': sampleOverview.toJson()},
          requestOptions: RequestOptions(path: '/api/v2/hosts/network'),
        ),
      );
      when(
        () => client.post<void>(
          any(),
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response<void>(
          statusCode: 200,
          requestOptions: RequestOptions(path: '/api/v2/hosts/network'),
        ),
      );
      when(
        () => client.post<Map<String, dynamic>>(
          '/api/v2/hosts/network/routes/check',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          statusCode: 200,
          data: <String, dynamic>{
            'data': <String, dynamic>{'reachable': true, 'message': 'ok'},
          },
          requestOptions: RequestOptions(path: '/api/v2/hosts/network/routes/check'),
        ),
      );
      when(
        () => client.post<Map<String, dynamic>>(
          '/api/v2/hosts/network/routes/check/batch',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          statusCode: 200,
          data: <String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{'reachable': true, 'message': 'ok'},
            ],
          },
          requestOptions:
              RequestOptions(path: '/api/v2/hosts/network/routes/check/batch'),
        ),
      );

      final api = HostNetworkV2Api(client);
      final overview = await api.getOverview();
      expect(overview.data?.interfaces.single.name, 'eth0');

      const addrChange = HostNetworkAddressChange(
        interfaceName: 'eth0',
        address: '192.0.2.20/24',
        confirmation: 'eth0',
      );
      await api.addAddress(addrChange);
      await api.deleteAddress(addrChange);

      final route = sampleOverview.routes.single;
      final routeChange = HostNetworkRouteChange(
        route: route,
        confirmation: route.destination,
      );
      await api.addRoute(routeChange);
      await api.deleteRoute(routeChange);

      final singleCheck = await api.checkRoute(route);
      expect(singleCheck.data?.reachable, isTrue);

      final batchCheck = await api.checkRoutesBatch(
        HostNetworkRouteBatchCheck(routes: <HostNetworkRoute>[route]),
      );
      expect(batchCheck.data?.single.reachable, isTrue);
    });

    test('HostNetworkService chunks batch route checks at 16', () async {
      final repo = _FakeHostNetworkRepository(overview: sampleOverview);
      final service = HostNetworkService(repository: repo);
      final routes = List<HostNetworkRoute>.generate(
        18,
        (index) => HostNetworkRoute(
          destination: '198.51.100.$index/32',
          family: 'IPv4',
        ),
      );
      final results = await service.checkRoutes(routes);
      expect(results.length, 18);
      expect(repo.batchCallCount, 2);
      expect(repo.batchSizes, <int>[16, 2]);
    });
  });

  group('HostNetworkPage widget', () {
    testWidgets('renders interfaces, routes, and updates check badge', (
      WidgetTester tester,
    ) async {
      final repo = _FakeHostNetworkRepository(overview: sampleOverview);
      final provider = HostNetworkProvider(
        service: HostNetworkService(repository: repo),
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider<CurrentServerController>(
                create: (_) => _FakeCurrentServerController(),
              ),
              ChangeNotifierProvider<HostNetworkProvider>.value(
                value: provider,
              ),
            ],
            child: const HostNetworkPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('eth0'), findsOneWidget);
      expect(find.text('192.0.2.10/24'), findsOneWidget);
      expect(find.text('198.51.100.0/24 (IPv4)'), findsOneWidget);

      final checkButton = find.byTooltip('检测路由 198.51.100.0/24');
      await tester.ensureVisible(checkButton);
      await tester.pumpAndSettle();
      await tester.tap(checkButton);
      await tester.pumpAndSettle();

      expect(find.textContaining('可达'), findsWidgets);
    });

    testWidgets('delete route sends interfaceName as confirmation', (
      WidgetTester tester,
    ) async {
      final repo = _FakeHostNetworkRepository(overview: sampleOverview);
      final provider = HostNetworkProvider(
        service: HostNetworkService(repository: repo),
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider<CurrentServerController>(
                create: (_) => _FakeCurrentServerController(),
              ),
              ChangeNotifierProvider<HostNetworkProvider>.value(
                value: provider,
              ),
            ],
            child: const HostNetworkPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final deleteButton = find.byTooltip('删除 198.51.100.0/24');
      await tester.ensureVisible(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, '删除'));
      await tester.pumpAndSettle();

      expect(repo.lastAction, 'deleteRoute:198.51.100.0/24');
      expect(repo.lastConfirmation, 'eth0');
    });

    test('provider mutation returns false when post-mutation refresh fails', () async {
      final repo = _FakeHostNetworkRepository(overview: sampleOverview);
      final provider = HostNetworkProvider(
        service: HostNetworkService(repository: repo),
      );
      await provider.load();
      repo.failNextOverview = true;

      final ok = await provider.addAddress(
        const HostNetworkAddressChange(
          interfaceName: 'eth0',
          address: '192.0.2.30/24',
          confirmation: 'eth0',
        ),
      );

      expect(ok, isFalse);
      expect(provider.errorMessage, isNotNull);
    });
  });
}
