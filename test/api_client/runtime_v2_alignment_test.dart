import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/runtime_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';

/// 运行时客户端的路由与请求体校验。
///
/// 原先这两个用例写在容器客户端的对齐测试里；PHP 容器配置端点归运行时客户端后，
/// 用例随之改名并收窄到运行时。
void main() {
  group('RuntimeV2Api alignment', () {
    late HttpServer server;
    late DioClient client;
    late Map<String, dynamic>? requestBody;
    late String requestMethod;
    late String requestPath;
    late Map<String, dynamic> Function() responseBuilder;

    setUp(() async {
      requestBody = null;
      requestMethod = '';
      requestPath = '';
      responseBuilder = () => <String, dynamic>{'code': 200, 'data': null};

      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest request) async {
        requestMethod = request.method;
        requestPath = request.uri.path;

        final payload = await utf8.decoder.bind(request).join();
        requestBody = payload.isEmpty
            ? null
            : jsonDecode(payload) as Map<String, dynamic>;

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

    test('aligns /runtimes/php/container/{id} route and parsing', () async {
      responseBuilder = () => <String, dynamic>{
            'code': 200,
            'data': <String, dynamic>{
              'id': 9,
              'containerName': 'php-84',
            },
          };

      final api = RuntimeV2Api(client);
      final response = await api.loadPhpContainerConfig(9);

      expect(requestMethod, 'GET');
      expect(requestPath, '/api/v2/runtimes/php/container/9');
      expect(response.data?.id, 9);
      expect(response.data?.containerName, 'php-84');
    });

    test('aligns /runtimes/php/container/update route and payload', () async {
      final api = RuntimeV2Api(client);

      await api.updatePhpContainerConfig(
        const PHPContainerConfig(id: 9, containerName: 'php-84'),
      );

      expect(requestMethod, 'POST');
      expect(requestPath, '/api/v2/runtimes/php/container/update');
      expect(requestBody, <String, dynamic>{
        'id': 9,
        'containerName': 'php-84',
      });
    });
  });
}
