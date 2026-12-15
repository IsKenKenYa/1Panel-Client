import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/host_v2.dart';
import 'package:onepanel_client/api/v2/toolbox_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/core/network/panel_session_client.dart';
import 'package:onepanel_client/data/models/host_models.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';

/// 回归测试：SPA 回退页识别、主机主路径与 Toolbox 信封解包修复
///
/// 问题描述（真机走查确认）：
/// 1Panel 服务端对不存在的路由返回 HTTP 200 + index.html（SPA fallback，
/// content-type text/html）。客户端此前三类缺陷：
///
/// 1. DioClient 把 200+HTML 回退页当作成功响应，Map 泛型强转抛 TypeError，
///    主机资产整页加载失败。
/// 2. HostV2Api 曾把主机增删改查指向自造的 `/core/hosts/*` 路径，真实服务端
///    只提供 `/hosts/*`，请求落到 SPA 回退页。
/// 3. ToolboxV2Api 多个方法把 {code,message,data} 信封直接喂给
///    fromJson/PageResult.fromJson，信封字段被当业务字段解析。
///
/// 修复方式：
/// 1. DioClient._executeRequest 统一识别 /api/ 前缀请求的 200+HTML 回退页，
///    抛出 EndpointNotFoundException（「当前面板版本不支持该功能」）。
/// 2. HostV2Api 主机主路径改为 `/hosts/*`，不再请求 `/core/hosts/*`。
/// 3. ToolboxV2Api 全部改用 ApiResponseParser（asMap/asList）解包信封。
void main() {
  const htmlFallbackPage =
      '<!DOCTYPE html><html><head><title>1Panel</title></head><body></body></html>';

  late HttpServer server;
  late String baseUrl;
  late DioClient client;
  late bool coreHostsRequested;

  setUp(() async {
    coreHostsRequested = false;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    baseUrl = 'http://127.0.0.1:${server.port}';
    client = DioClient(baseUrl: baseUrl);
    server.listen((request) async {
      final path = request.uri.path;
      final response = request.response;
      response.statusCode = 200;
      if (path == '/api/v2/core/hosts/search') {
        // 主机主路径已改为 /hosts/search；走到这里说明客户端仍在请求旧路径。
        coreHostsRequested = true;
        response.headers.contentType = ContentType.html;
        response.write(htmlFallbackPage);
      } else if (path == '/api/v2/hosts/search') {
        // 主机主路径返回正常信封
        response.headers.contentType = ContentType.json;
        response.write(jsonEncode(<String, dynamic>{
          'code': 200,
          'message': 'ok',
          'data': <String, dynamic>{
            'items': <Map<String, dynamic>>[
              <String, dynamic>{'id': 1, 'name': 'local', 'addr': '127.0.0.1'},
            ],
            'total': 1,
          },
        }));
      } else if (path == '/api/v2/core/auth/passkey/list' ||
          path == '/api/v2/core/auth/mfa') {
        response.headers.contentType = ContentType.html;
        response.write(htmlFallbackPage);
      } else if (path == '/api/v2/toolbox/clam/base') {
        response.headers.contentType = ContentType.json;
        response.write(jsonEncode(<String, dynamic>{
          'code': 200,
          'message': 'ok',
          'data': <String, dynamic>{
            'id': 1,
            'name': 'clam-daily',
            'status': 'enable',
            'path': '/home',
          },
        }));
      } else if (path == '/api/v2/toolbox/ftp/search') {
        response.headers.contentType = ContentType.json;
        response.write(jsonEncode(<String, dynamic>{
          'code': 200,
          'message': 'ok',
          'data': <String, dynamic>{
            'items': <Map<String, dynamic>>[
              <String, dynamic>{'id': 3, 'user': 'ftp-user'},
            ],
            'total': 1,
          },
        }));
      } else if (path == '/api/v2/toolbox/scan') {
        response.headers.contentType = ContentType.json;
        response.write(jsonEncode(<String, dynamic>{
          'code': 200,
          'message': 'ok',
          'data': <String, dynamic>{
            'systemClean': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'system',
                'label': 'system',
                'type': 'system',
                'name': 'system',
                'size': 10,
                'canDelete': true,
                'children': <dynamic>[],
              },
            ],
          },
        }));
      } else {
        response.statusCode = 404;
      }
      await response.close();
    });
  });

  tearDown(() async {
    client.dio.close();
    await server.close(force: true);
  });

  group('HostV2Api 主机主路径', () {
    test('searchHosts 直接请求 /hosts/search 且不访问 /core/hosts/search', () async {
      final api = HostV2Api(client);
      final response = await api.searchHosts(
        const HostSearch(page: 1, pageSize: 10),
      );

      expect(response.data, isNotNull);
      expect(response.data!.total, 1);
      expect(response.data!.items, hasLength(1));
      expect(response.data!.items.first.name, 'local');
      expect(coreHostsRequested, isFalse);
    });
  });

  group('会话客户端检查账号接口响应', () {
    test('Passkey 列表返回 HTML 时报告错误', () async {
      final session = PanelSessionClient(baseUrl: baseUrl);
      addTearDown(session.close);

      await expectLater(
        session.listPasskeys(),
        throwsA(
          isA<PanelSessionException>().having(
            (error) => error.serverKey,
            'serverKey',
            'ErrSessionHtmlFallback',
          ),
        ),
      );
    });

    test('loadMfaSetup 拒绝 HTML 响应', () async {
      final session = PanelSessionClient(baseUrl: baseUrl);
      addTearDown(session.close);

      await expectLater(
        session.loadMfaSetup(),
        throwsA(
          isA<PanelSessionException>().having(
            (error) => error.serverKey,
            'serverKey',
            'ErrSessionHtmlFallback',
          ),
        ),
      );
    });
  });

  group('ToolboxV2Api 信封解包', () {
    test('getClamBaseInfo 解包 {code,message,data} 信封', () async {
      final api = ToolboxV2Api(client);
      final response = await api.getClamBaseInfo();

      expect(response.data, isNotNull);
      expect(response.data!.id, 1);
      expect(response.data!.name, 'clam-daily');
      expect(response.data!.status, 'enable');
    });

    test('searchFtp 解包信封后按 PageResult 解析', () async {
      final api = ToolboxV2Api(client);
      final response = await api.searchFtp(
        const FtpSearch(info: '', page: 1, pageSize: 20),
      );

      expect(response.data!.total, 1);
      expect(response.data!.items, hasLength(1));
      expect(response.data!.items.first.user, 'ftp-user');
    });

    test('scanSystem 解包信封后按 CleanData 解析', () async {
      final api = ToolboxV2Api(client);
      final response = await api.scanSystem();

      expect(response.data, isNotNull);
      expect(response.data!.systemClean, hasLength(1));
      expect(response.data!.systemClean.single.label, 'system');
      expect(response.data!.systemClean.single.size, 10);
    });
  });
}
