import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/api/v2/app_v2.dart';
import 'package:onepanel_client/api/v2/cronjob_v2.dart';
import 'package:onepanel_client/api/v2/file_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/cronjob_form_request_models.dart';
import 'package:onepanel_client/data/models/cronjob_form_response_models.dart';

class _MockDioClient extends Mock implements DioClient {}

void main() {
  group('Batch A-1 File Share, Cronjob, App Sync v2.6.1', () {
    test('FileV2Api.resolveShareTarget posts to /files/share/resolve', () async {
      final client = _MockDioClient();
      when(
        () => client.post<Map<String, dynamic>>(
          '/api/v2/files/share/resolve',
          data: <String, dynamic>{'path': '/opt/link'},
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          statusCode: 200,
          data: <String, dynamic>{
            'data': <String, dynamic>{'targetPath': '/opt/real/file.txt'},
          },
          requestOptions: RequestOptions(path: '/api/v2/files/share/resolve'),
        ),
      );
      final api = FileV2Api(client);
      final result = await api.resolveShareTarget('/opt/link');
      expect(result.data, '/opt/real/file.txt');
    });

    test('FileV2Api.createShare surfaces HTTP 400 detail message', () async {
      final client = _MockDioClient();
      final reqOptions = RequestOptions(path: '/api/v2/files/share/create');
      when(
        () => client.post<Map<String, dynamic>>(
          '/api/v2/files/share/create',
          data: any(named: 'data'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: reqOptions,
          response: Response<Map<String, dynamic>>(
            statusCode: 400,
            data: <String, dynamic>{
              'code': 'ErrFileShareTargetConfirmation',
              'message': 'target path confirmation required',
            },
            requestOptions: reqOptions,
          ),
          type: DioExceptionType.badResponse,
        ),
      );
      final api = FileV2Api(client);
      expect(
        () => api.createShare(<String, dynamic>{'path': '/opt/link'}),
        throwsA(
          isA<DioException>().having(
            (DioException e) => e.message,
            'message',
            contains('ErrFileShareTargetConfirmation'),
          ),
        ),
      );
    });

    test('CronjobV2Api parses import warnings and capabilities', () async {
      final client = _MockDioClient();
      when(
        () => client.post<dynamic>(
          '/api/v2/cronjobs/import',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          statusCode: 200,
          data: <String, dynamic>{
            'data': <String, dynamic>{
              'warnings': <String>['website missing: example.test'],
            },
          },
          requestOptions: RequestOptions(path: '/api/v2/cronjobs/import'),
        ),
      );
      when(() => client.get<Map<String, dynamic>>('/api/v2/cronjobs/capabilities'))
          .thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          statusCode: 200,
          data: <String, dynamic>{
            'data': <String, dynamic>{'websiteSelectionVersion': 2},
          },
          requestOptions: RequestOptions(path: '/api/v2/cronjobs/capabilities'),
        ),
      );

      final api = CronjobV2Api(client);
      final importRes = await api.importCronjobs(
        const CronjobImportRequest(
          cronjobs: <CronjobTransItem>[
            CronjobTransItem(
              name: 'job',
              type: 'website',
              groupID: 0,
              specCustom: false,
              spec: '0 0 * * *',
              compressType: 'tar.gz',
            ),
          ],
        ),
      );
      expect(importRes.data?.warnings, <String>['website missing: example.test']);

      final caps = await api.getCapabilities();
      expect(caps.data?.websiteSelectionVersion, 2);
    });

    test('Cronjob operate models round-trip compressType', () {
      const req = CronjobOperateRequest(
        name: 'backup',
        groupID: 1,
        type: 'website',
        specCustom: false,
        spec: '0 0 * * *',
        compressType: 'zstd',
      );
      expect(req.toJson()['compressType'], 'zstd');

      final res = CronjobOperateResponse.fromJson(<String, dynamic>{
        'name': 'backup',
        'compressType': 'zstd',
      });
      expect(res.compressType, 'zstd');
    });

    test('AppV2Api.syncAppStore posts UUID taskID to /apps/sync/store', () async {
      final client = _MockDioClient();
      Map<String, dynamic>? captured;
      when(
        () => client.post<dynamic>(
          '/api/v2/apps/sync/store',
          data: any(named: 'data'),
        ),
      ).thenAnswer((invocation) async {
        captured = invocation.namedArguments[#data] as Map<String, dynamic>;
        return Response<dynamic>(
          statusCode: 200,
          requestOptions: RequestOptions(path: '/api/v2/apps/sync/store'),
        );
      });

      final api = AppV2Api(client);
      await api.syncAppStore();
      expect(captured?['taskID'], isA<String>());
      expect((captured?['taskID'] as String).length, 36);
    });
  });
}
