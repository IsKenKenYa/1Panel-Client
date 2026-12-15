import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/backup_account_v2.dart';
import 'package:onepanel_client/api/v2/command_v2.dart';
import 'package:onepanel_client/api/v2/database_v2.dart';
import 'package:onepanel_client/api/v2/file_v2.dart';
import 'package:onepanel_client/api/v2/firewall_v2.dart';
import 'package:onepanel_client/api/v2/host_v2.dart';
import 'package:onepanel_client/api/v2/script_library_v2.dart';
import 'package:onepanel_client/api/v2/toolbox_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/core/network/panel_session_client.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/script_library_models.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';

void main() {
  group('Whitelist endpoint alignment', () {
    late HttpServer server;
    late DioClient client;
    late String requestMethod;
    late String requestPath;
    late dynamic requestBody;
    late dynamic Function() responseBuilder;

    setUp(() async {
      requestMethod = '';
      requestPath = '';
      requestBody = null;
      responseBuilder = () => <String, dynamic>{'code': 200, 'data': null};

      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest request) async {
        requestMethod = request.method;
        requestPath = request.uri.path;

        final raw = await utf8.decoder.bind(request).join();
        if (raw.isNotEmpty) {
          requestBody = jsonDecode(raw);
        } else {
          requestBody = null;
        }

        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(responseBuilder()));
        await request.response.close();
      });

      client = DioClient(
        baseUrl: 'http://${server.address.host}:${server.port}',
        apiKey: 'test-key',
      );
    });

    tearDown(() async {
      await server.close(force: true);
    });

    group('Database - whitelist endpoints', () {
      test('searchDatabaseBackups aligns POST /databases/{id}/backups',
          () async {
        responseBuilder = () => <String, dynamic>{
              'code': 200,
              'data': <String, dynamic>{
                'total': 0,
                'items': <dynamic>[],
              },
            };

        final api = DatabaseV2Api(client);
        await api.searchDatabaseBackups(
          7,
          const DatabaseRecordSearch(page: 1, pageSize: 10),
        );

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/databases/7/backups');
        expect(requestBody, isNotNull);
        expect(requestBody!['page'], 1);
        expect(requestBody!['pageSize'], 10);
      });

      test('getDatabasePrivileges aligns GET /databases/{id}/privileges',
          () async {
        responseBuilder = () => <String, dynamic>{
              'code': 200,
              'data': <dynamic>[
                <String, dynamic>{'user': 'admin', 'privilege': 'all'},
              ],
            };

        final api = DatabaseV2Api(client);
        final response = await api.getDatabasePrivileges(5);

        expect(requestMethod, 'GET');
        expect(requestPath, '/api/v2/databases/5/privileges');
        expect(response.data, isNotNull);
      });

      test('updateDatabasePrivileges aligns POST /databases/{id}/privileges',
          () async {
        final api = DatabaseV2Api(client);
        await api.updateDatabasePrivileges(5, <String, dynamic>{
          'privileges': <String>['SELECT', 'INSERT'],
        });

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/databases/5/privileges');
        expect(requestBody, isNotNull);
        expect(requestBody!['privileges'], <String>['SELECT', 'INSERT']);
      });


      test('testDatabaseConnection aligns GET /databases/{id}/connection/test',
          () async {
        final api = DatabaseV2Api(client);
        await api.testDatabaseConnection(9);

        expect(requestMethod, 'GET');
        expect(requestPath, '/api/v2/databases/9/connection/test');
      });
    });

    group('Toolbox - scan/clean endpoints', () {
      test('scanSystem aligns POST /toolbox/scan and parses CleanData',
          () async {
        responseBuilder = () => <String, dynamic>{
              'code': 200,
              'data': <String, dynamic>{
                'systemClean': <dynamic>[
                  <String, dynamic>{
                    'id': 'cache',
                    'label': 'System cache',
                    'type': 'cache',
                    'name': 'system_cache',
                    'size': 1024,
                    'isCheck': true,
                    'isRecommend': true,
                    'canDelete': true,
                    'children': <dynamic>[],
                  },
                ],
              },
            };

        final api = ToolboxV2Api(client);
        final response = await api.scanSystem();

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/toolbox/scan');
        expect(response.data, isNotNull);
        expect(response.data!.systemClean, hasLength(1));
        expect(response.data!.systemClean.single.label, 'System cache');
        expect(response.data!.systemClean.single.canDelete, isTrue);
      });

      test('cleanSystem aligns POST /toolbox/clean and sends array', () async {
        responseBuilder = () => <String, dynamic>{'code': 200, 'data': null};

        final api = ToolboxV2Api(client);
        await api.cleanSystem(<Clean>[
          const Clean(treeType: 'cache', name: 'system_cache', size: 1024),
          const Clean(treeType: 'logs', name: 'system_logs', size: 2048),
        ]);

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/toolbox/clean');
        expect(requestBody, <Map<String, dynamic>>[
          <String, dynamic>{
            'treeType': 'cache',
            'name': 'system_cache',
            'size': 1024,
          },
          <String, dynamic>{
            'treeType': 'logs',
            'name': 'system_logs',
            'size': 2048,
          },
        ]);
      });
    });

    group('1Panel 当前 Go 路由证实但接口定义缺注解的路径', () {
      test('stopChunkUpload aligns POST /files/chunkupload/stop', () async {
        responseBuilder = () => <String, dynamic>{'code': 200, 'data': null};

        final api = FileV2Api(client);
        await api.stopChunkUpload('upload-1');

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/files/chunkupload/stop');
        expect(requestBody, <String, dynamic>{'key': 'upload-1'});
      });

      test('operatePort aligns POST /hosts/firewall/port', () async {
        responseBuilder = () => <String, dynamic>{'code': 200, 'data': null};

        final api = FirewallV2Api(client);
        await api.operatePort(<String, dynamic>{
          'oldPort': 80,
          'newPort': 8080,
        });

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/hosts/firewall/port');
        expect(requestBody, <String, dynamic>{
          'oldPort': 80,
          'newPort': 8080,
        });
      });
    });

    group('Setting - backup/MFA/reset/SSH endpoints', () {
      test('deleteBackupAccount aligns POST /backups/del', () async {
        final api = BackupAccountV2Api(client);
        await api.deleteBackupAccount(const OperateByID(id: 42));

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/backups/del');
        expect(requestBody, <String, dynamic>{'id': 42});
      });

      test('closeMfa sends no request body', () async {
        final session = PanelSessionClient(
          baseUrl: 'http://${server.address.host}:${server.port}',
        );
        addTearDown(session.close);

        await session.closeMfa();

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/core/auth/mfa/close');
        expect(requestBody, isNull);
      });

    });
    group('Host - testHostById', () {
      test('testHostById posts the host ID to /hosts/test/byid', () async {
        responseBuilder = () => <String, dynamic>{
              'code': 200,
              'data': true,
            };

        final api = HostV2Api(client);
        await api.testHostById(7);

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/hosts/test/byid');
        expect(requestBody, <String, dynamic>{'id': 7});
      });
    });

    group('Command - tree and script endpoints', () {
      test('getCommandTree aligns POST /core/commands/tree', () async {
        responseBuilder = () => <String, dynamic>{
              'code': 200,
              'data': <dynamic>[],
            };

        final api = CommandV2Api(client);
        await api.getCommandTree();

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/core/commands/tree');
        expect(requestBody, isNotNull);
      });

    });

    group('ScriptLibrary - core/script endpoints', () {
      test('searchScripts aligns POST /core/script/search', () async {
        responseBuilder = () => <String, dynamic>{
              'code': 200,
              'data': <String, dynamic>{
                'total': 0,
                'items': <dynamic>[],
              },
            };

        final api = ScriptLibraryV2Api(client);
        await api.searchScripts(
          const ScriptLibraryQuery(page: 1, pageSize: 10),
        );

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/core/script/search');
        expect(requestBody, isNotNull);
        expect(requestBody!['page'], 1);
      });

      test('syncScripts aligns POST /core/script/sync', () async {
        final api = ScriptLibraryV2Api(client);
        await api.syncScripts('task-123');

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/core/script/sync');
        expect(requestBody, <String, dynamic>{'taskID': 'task-123'});
      });

      test('deleteScripts aligns POST /core/script/del', () async {
        final api = ScriptLibraryV2Api(client);
        await api.deleteScripts(const ScriptDeleteRequest(ids: [1, 2, 3]));

        expect(requestMethod, 'POST');
        expect(requestPath, '/api/v2/core/script/del');
        expect(requestBody, <String, dynamic>{'ids': [1, 2, 3]});
      });
    });
  });
}
