import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/api/v2/ai_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/ai/agent_account_model_pool_models.dart';
import 'package:onepanel_client/data/models/ai/agent_account_models.dart';
import 'package:onepanel_client/data/models/ai_models.dart';

class _MockDioClient extends Mock implements DioClient {}

void main() {
  group('AI v2.6.1 breaking changes & incremental DTOs', () {
    test('AgentAccountModelUpdateReq emits models array and optional verifyModel', () {
      const req = AgentAccountModelUpdateReq(
        accountId: 7,
        models: <AgentAccountModel>[
          AgentAccountModel(recordId: 1, id: 'm-1', name: 'Model 1', isVerifyModel: true),
        ],
        verifyModel: 'm-1',
      );
      final json = req.toJson();
      expect(json['accountId'], 7);
      expect(json['models'], isA<List<dynamic>>());
      expect((json['models'] as List<dynamic>).length, 1);
      expect(json['verifyModel'], 'm-1');
      expect((json['models'] as List<dynamic>).first['isVerifyModel'], isTrue);
    });

    test('AgentAccountModelUpdateReq rejects empty models list', () {
      final parsed = AgentAccountModelUpdateReq.fromJson(<String, dynamic>{
        'accountId': 7,
        'models': const <dynamic>[],
      });
      expect(() => parsed.toJson(), throwsArgumentError);
    });

    test('AgentAccountModelUpdateReq parses legacy single model object', () {
      final parsed = AgentAccountModelUpdateReq.fromJson(<String, dynamic>{
        'accountId': 3,
        'model': <String, dynamic>{'recordId': 2, 'id': 'legacy', 'name': 'Legacy'},
      });
      expect(parsed.accountId, 3);
      expect(parsed.models.length, 1);
      expect(parsed.models.first.id, 'legacy');
    });

    test('AgentAccountItem supports v2.6.1 string status and legacy boolean verified', () {
      final v261Success = AgentAccountItem.fromJson(<String, dynamic>{
        'id': 1,
        'status': 'Success',
      });
      expect(v261Success.status, 'Success');
      expect(v261Success.isVerified, isTrue);

      final v261Failed = AgentAccountItem.fromJson(<String, dynamic>{
        'id': 2,
        'status': 'Failed',
        'verifyError': 'unauthorized',
        'verified': true,
      });
      expect(v261Failed.isVerified, isFalse);
      expect(v261Failed.verifyError, 'unauthorized');

      final legacy = AgentAccountItem.fromJson(<String, dynamic>{
        'id': 3,
        'verified': true,
      });
      expect(legacy.status, isEmpty);
      expect(legacy.isVerified, isTrue);
    });

    test('AgentAccountModelDiscoverReq validates required_without=AccountID', () {
      const byAccountId = AgentAccountModelDiscoverReq(accountId: 5);
      expect(() => byAccountId.validate(), returnsNormally);

      const missingFields = AgentAccountModelDiscoverReq(provider: 'openai');
      expect(() => missingFields.validate(), throwsArgumentError);

      const complete = AgentAccountModelDiscoverReq(
        provider: 'openai',
        baseURL: 'https://example.test/v1',
        apiKey: 'TEST_TOKEN',
        apiType: 'openai-completions',
        authMode: 'bearer',
      );
      expect(() => complete.validate(), returnsNormally);
    });

    test('AgentAccountSearch and ProviderInfo parse incremental fields', () {
      const search = AgentAccountSearch(
        excludeCodingPlanProviders: <String>['coding-a'],
        apiType: 'openai-responses',
        textOnly: true,
      );
      final searchJson = search.toJson();
      expect(searchJson['excludeCodingPlanProviders'], <String>['coding-a']);
      expect(searchJson['apiType'], 'openai-responses');
      expect(searchJson['textOnly'], isTrue);

      final provider = ProviderInfo.fromJson(<String, dynamic>{
        'provider': 'custom',
        'accountTypes': <Map<String, dynamic>>[
          <String, dynamic>{
            'key': 'api_key',
            'apiTypes': <Map<String, dynamic>>[
              <String, dynamic>{
                'apiType': 'openai-completions',
                'supportsModelDiscovery': true,
                'authModes': <String>['bearer'],
              },
            ],
          },
        ],
      });
      expect(provider.accountTypes.single.key, 'api_key');
      expect(
        provider.accountTypes.single.apiTypes.single.supportsModelDiscovery,
        isTrue,
      );
    });

    test('ModelGPUDevices parses sharedMemory, warnings, roceAddresses, vendorWarnings', () {
      final parsed = ModelGPUDevices.fromJson(<String, dynamic>{
        'roceAddresses': <Map<String, dynamic>>[
          <String, dynamic>{'interface': 'eth0', 'ip': '192.0.2.10'},
        ],
        'vendorWarnings': <String, dynamic>{
          'nvidia': <String>['driver mismatch'],
        },
        'devices': <Map<String, dynamic>>[
          <String, dynamic>{
            'index': 0,
            'id': 'gpu-0',
            'name': 'TestGPU',
            'sharedMemory': true,
            'warnings': <String>['limited memory'],
            'available': true,
          },
        ],
        'warnings': <String>['global warning'],
        'numaNodes': <Map<String, dynamic>>[
          <String, dynamic>{'id': 0, 'cpus': '0-7', 'memory': true},
        ],
      });
      expect(parsed.roceAddresses.single.interfaceName, 'eth0');
      expect(parsed.vendorWarnings['nvidia'], <String>['driver mismatch']);
      expect(parsed.devices.single.sharedMemory, isTrue);
      expect(parsed.devices.single.warnings, <String>['limited memory']);
      expect(parsed.numaNodes.single.cpus, '0-7');
    });

    test('OllamaModelDescriptionUpdateReq enforces max 256 characters', () {
      expect(
        () => OllamaModelDescriptionUpdateReq(
          id: 1,
          description: 'a' * 257,
        ),
        throwsA(isA<AssertionError>()),
      );
      const valid = OllamaModelDescriptionUpdateReq(id: 1, description: 'ok');
      expect(valid.toJson(), <String, dynamic>{'id': 1, 'description': 'ok'});
    });

    test('AIV2Api.updateOllamaModelDescription posts to /ai/ollama/model/description', () async {
      final client = _MockDioClient();
      when(
        () => client.post<void>(
          '/api/v2/ai/ollama/model/description',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response<void>(
          statusCode: 200,
          requestOptions: RequestOptions(path: '/api/v2/ai/ollama/model/description'),
        ),
      );
      final api = AIV2Api(client);
      await api.updateOllamaModelDescription(
        const OllamaModelDescriptionUpdateReq(id: 9, description: 'desc'),
      );
      verify(
        () => client.post<void>(
          '/api/v2/ai/ollama/model/description',
          data: <String, dynamic>{'id': 9, 'description': 'desc'},
        ),
      ).called(1);
    });
  });
}
