import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/api/v2/host_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/core/services/host_assets/host_asset_service.dart';
import 'package:onepanel_client/data/models/host_asset_models.dart';
import 'package:onepanel_client/data/models/system_group_models.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/features/host_assets/providers/host_asset_form_provider.dart';

class _MockDioClient extends Mock implements DioClient {}

class _MockHostAssetService extends Mock implements HostAssetService {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const HostConnTest(
        addr: '127.0.0.1',
        port: 22,
        user: 'root',
        authMode: 'password',
      ),
    );
  });

  group('Host v2.6.1 breaking changes & helpers', () {
    test('HostOperate and HostConnTest validate conditional bootstrapAuth', () {
      const invalidOperate = HostOperate(
        name: 'n',
        addr: '127.0.0.1',
        port: 22,
        user: 'root',
        authMode: 'passwordless',
        configurePasswordless: true,
      );
      expect(() => invalidOperate.toJson(), throwsArgumentError);

      const validOperate = HostOperate(
        name: 'n',
        addr: '127.0.0.1',
        port: 22,
        user: 'root',
        authMode: 'passwordless',
        configurePasswordless: true,
        bootstrapAuth: 'password',
      );
      final json = validOperate.toJson();
      expect(json['configurePasswordless'], isTrue);
      expect(json['bootstrapAuth'], 'password');

      const connTest = HostConnTest(
        addr: '127.0.0.1',
        port: 22,
        user: 'root',
        authMode: 'passwordless',
        configurePasswordless: true,
        bootstrapAuth: 'key',
      );
      expect(connTest.toJson()['bootstrapAuth'], 'key');
    });

    test('HostV2Api.testHostAssetByInfo converts HTTP 500 to ServerException', () async {
      final client = _MockDioClient();
      final reqOptions = RequestOptions(path: '/api/v2/hosts/test/byinfo');
      when(
        () => client.post<Map<String, dynamic>>(
          '/api/v2/hosts/test/byinfo',
          data: any(named: 'data'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: reqOptions,
          response: Response<Map<String, dynamic>>(
            statusCode: 500,
            data: <String, dynamic>{'message': 'ssh handshake failed'},
            requestOptions: reqOptions,
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      final api = HostV2Api(client);
      expect(
        () => api.testHostAssetByInfo(
          const HostConnTest(
            addr: '127.0.0.1',
            port: 22,
            user: 'root',
            authMode: 'password',
          ),
        ),
        throwsA(
          isA<ServerException>().having(
            (ServerException e) => e.message,
            'message',
            'ssh handshake failed',
          ),
        ),
      );
    });

    test('HostV2Api calls /hosts/users and /hosts/disks/dependencies', () async {
      final client = _MockDioClient();
      when(
        () => client.post<Map<String, dynamic>>(
          '/api/v2/hosts/users',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          statusCode: 200,
          data: <String, dynamic>{'data': <String>['root', 'deploy']},
          requestOptions: RequestOptions(path: '/api/v2/hosts/users'),
        ),
      );
      when(
        () => client.get<Map<String, dynamic>>(
          '/api/v2/hosts/disks/dependencies',
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          statusCode: 200,
          data: <String, dynamic>{
            'data': <String, dynamic>{'installed': true},
          },
          requestOptions: RequestOptions(path: '/api/v2/hosts/disks/dependencies'),
        ),
      );

      final api = HostV2Api(client);
      final users = await api.listHostUsers();
      expect(users.data, <String>['root', 'deploy']);

      final deps = await api.getPartitionDependencies();
      expect(deps.data?.installed, isTrue);
    });

    test('ClamBaseInfo parses v2.6.1 canScan and daemon status fields', () {
      final info = ClamBaseInfo.fromJson(<String, dynamic>{
        'canScan': true,
        'version': '1.4.0',
        'isActive': true,
        'isExist': true,
        'freshVersion': '1.4.0',
        'freshIsActive': false,
        'freshIsExist': true,
      });
      expect(info.canScan, isTrue);
      expect(info.version, '1.4.0');
      expect(info.freshIsActive, isFalse);
      expect(info.toJson()['canScan'], isTrue);
    });

    test('HostAssetFormProvider forwards passwordless bootstrap fields', () async {
      final service = _MockHostAssetService();
      when(() => service.loadGroups(forceRefresh: any(named: 'forceRefresh')))
          .thenAnswer(
        (_) async => const <GroupInfo>[
          GroupInfo(id: 1, name: 'Default', type: 'host', isDefault: true),
        ],
      );
      when(() => service.resolveDefaultGroupId(any())).thenReturn(1);
      HostConnTest? captured;
      when(() => service.testHostByInfo(any())).thenAnswer((invocation) async {
        captured = invocation.positionalArguments.first as HostConnTest;
        return true;
      });

      final provider = HostAssetFormProvider(service: service);
      await provider.initialize(null);
      provider.updateBasic(name: 'node-a', addr: '192.0.2.5');
      provider.updateAuth(
        user: 'root',
        authMode: 'passwordless',
        configurePasswordless: true,
        bootstrapAuth: 'password',
        password: 'secret',
      );
      final ok = await provider.testConnection();
      expect(ok, isTrue);
      expect(captured?.authMode, 'passwordless');
      expect(captured?.configurePasswordless, isTrue);
      expect(captured?.bootstrapAuth, 'password');
      expect(captured?.password, 'secret');
    });
  });
}
