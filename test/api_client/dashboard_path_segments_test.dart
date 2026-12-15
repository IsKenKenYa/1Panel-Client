import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/dashboard_v2.dart';
import 'package:onepanel_client/core/network/dio_client.dart';

/// 回环 HTTP 契约用例：仪表盘指标端点把可选段先算成变量再拼路径，
/// 避免三元表达式让路径提取脚本截断成伪端点。
void main() {
  group('仪表盘路径段拼装', () {
    late HttpServer server;
    late DioClient client;
    late List<String> requestPaths;

    setUp(() async {
      requestPaths = <String>[];

      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest request) async {
        requestPaths.add(request.uri.path);
        await utf8.decoder.bind(request).join();

        request.response.statusCode = 200;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(<String, dynamic>{
          'code': 200,
          'message': 'success',
          'data': <String, dynamic>{'cpuUsedPercent': 12.5},
        }));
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

    test('基础指标缺省段走 default/default', () async {
      final api = DashboardV2Api(client);
      final response = await api.getDashboardBase();

      expect(requestPaths.single, '/api/v2/dashboard/base/default/default');
      expect(response.data?['cpuUsedPercent'], 12.5);
    });

    test('基础指标按入参拼路径段', () async {
      final api = DashboardV2Api(client);
      await api.getDashboardBase(ioOption: 'custom', netOption: 'default');

      expect(requestPaths.single, '/api/v2/dashboard/base/custom/default');
    });

    test('实时指标缺省段走 default/default', () async {
      final api = DashboardV2Api(client);
      await api.getCurrentMetrics();

      expect(requestPaths.single, '/api/v2/dashboard/current/default/default');
    });
  });
}
