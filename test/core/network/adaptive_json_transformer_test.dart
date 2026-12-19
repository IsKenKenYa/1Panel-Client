import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/network/adaptive_json_transformer.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/core/network/http_client_platform_io.dart';
import 'package:onepanel_client/core/network/panel_http_client.dart';

ResponseBody _jsonResponse(Uint8List bytes) => ResponseBody.fromBytes(
      bytes,
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json; charset=utf-8'],
      },
    );

void main() {
  group('AdaptiveJsonTransformer', () {
    test('阈值边界判定：小于 32KB 主线程直解，达到或超过 32KB 走后台 Isolate', () {
      final transformer = AdaptiveJsonTransformer();
      const threshold = 32 * 1024;
      expect(transformer.backgroundDecodeThresholdBytes, threshold);
      expect(transformer.shouldDecodeInBackground(0), isFalse);
      expect(transformer.shouldDecodeInBackground(threshold - 1), isFalse);
      expect(transformer.shouldDecodeInBackground(threshold), isTrue);
      expect(transformer.shouldDecodeInBackground(threshold * 4), isTrue);
    });

    test('小报文直解与大报文后台解码结果一致且保留 UTF-8 内容', () async {
      final transformer = AdaptiveJsonTransformer();
      final smallPayload = <String, dynamic>{
        'code': 200,
        'message': 'ok',
        'data': <String, dynamic>{'name': '主机-测试', 'count': 42},
      };
      final smallBytes = Uint8List.fromList(utf8.encode(jsonEncode(smallPayload)));
      expect(smallBytes.length, lessThan(32 * 1024));

      final smallDecoded = await transformer.transformResponse(
        RequestOptions(path: '/api/v2/small', responseType: ResponseType.json),
        _jsonResponse(smallBytes),
      );
      expect(smallDecoded, equals(smallPayload));

      final largeItems = List<Map<String, dynamic>>.generate(
        900,
        (i) => <String, dynamic>{
          'id': i,
          'name': 'container-$i-测试节点',
          'image': 'ghcr.io/example/service:$i',
          'status': i.isEven ? 'running' : 'stopped',
          'ports': <String>['8080:80', '8443:443'],
        },
      );
      final largePayload = <String, dynamic>{
        'code': 200,
        'message': 'ok',
        'data': <String, dynamic>{'items': largeItems, 'total': largeItems.length},
      };
      final largeBytes = Uint8List.fromList(utf8.encode(jsonEncode(largePayload)));
      expect(largeBytes.length, greaterThanOrEqualTo(32 * 1024));

      final largeDecoded = await transformer.transformResponse(
        RequestOptions(path: '/api/v2/large', responseType: ResponseType.json),
        _jsonResponse(largeBytes),
      );
      expect(largeDecoded, equals(largePayload));
    });

    test('空 JSON、空文本、HTML、流、字节与自定义解码器语义保持一致', () async {
      final transformer = AdaptiveJsonTransformer();
      final emptyJson = await transformer.transformResponse(
        RequestOptions(path: '/empty', responseType: ResponseType.json),
        _jsonResponse(Uint8List(0)),
      );
      expect(emptyJson, isNull);

      final emptyText = await transformer.transformResponse(
        RequestOptions(path: '/empty-text', responseType: ResponseType.plain),
        ResponseBody.fromBytes(Uint8List(0), 200),
      );
      expect(emptyText, '');

      final htmlBody = await transformer.transformResponse(
        RequestOptions(path: '/api/v2/missing', responseType: ResponseType.json),
        ResponseBody.fromString(
          '<!DOCTYPE html><html></html>',
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['text/html; charset=utf-8'],
          },
        ),
      );
      expect(htmlBody, '<!DOCTYPE html><html></html>');

      final rawStream = ResponseBody.fromBytes(Uint8List.fromList(<int>[1, 2]), 200);
      final streamOut = await transformer.transformResponse(
        RequestOptions(path: '/stream', responseType: ResponseType.stream),
        rawStream,
      );
      expect(identical(streamOut, rawStream), isTrue);

      final bytesOut = await transformer.transformResponse(
        RequestOptions(path: '/bytes', responseType: ResponseType.bytes),
        ResponseBody.fromBytes(Uint8List.fromList(<int>[7, 8, 9]), 200),
      );
      expect(bytesOut, equals(Uint8List.fromList(<int>[7, 8, 9])));

      final customOut = await transformer.transformResponse(
        RequestOptions(
          path: '/custom',
          responseType: ResponseType.json,
          responseDecoder: (bytes, options, body) => '{"custom":true}',
        ),
        _jsonResponse(Uint8List.fromList(utf8.encode('ignored'))),
      );
      expect(customOut, equals(<String, dynamic>{'custom': true}));
    });

    test('DioClient 与 PanelHttpClient 均已挂载 AdaptiveJsonTransformer', () {
      final dioClient = DioClient(baseUrl: 'http://127.0.0.1:8080');
      final panelDio = PanelHttpClient.create(
        baseUrl: 'http://127.0.0.1:8080',
        allowInsecureTls: false,
        logPackage: 'test.panel',
      );
      addTearDown(() {
        dioClient.close(force: true);
        panelDio.close(force: true);
      });
      expect(dioClient.dio.transformer, isA<AdaptiveJsonTransformer>());
      expect(panelDio.transformer, isA<AdaptiveJsonTransformer>());
    });

    test('连接池参数调优：maxConnectionsPerHost=12, idleTimeout=30s, autoUncompress=true',
        () {
      expect(AdaptiveJsonTransformer.maxConnectionsPerHost, 12);
      expect(AdaptiveJsonTransformer.idleTimeout, const Duration(seconds: 30));
      expect(AdaptiveJsonTransformer.autoUncompress, isTrue);

      final strictClient = createTunedHttpClient(allowInsecureTls: false);
      addTearDown(() {
        strictClient.close(force: true);
      });

      expect(strictClient.maxConnectionsPerHost, 12);
      expect(strictClient.idleTimeout, const Duration(seconds: 30));
      expect(strictClient.autoUncompress, isTrue);

      final strictDio = Dio();
      final insecureDio = Dio();
      addTearDown(() {
        strictDio.close(force: true);
        insecureDio.close(force: true);
      });
      expect(configureHttpClientPool(strictDio, allowInsecureTls: false), isFalse);
      expect(configureHttpClientPool(insecureDio, allowInsecureTls: true), isTrue);
    });

    test('真实 loopback HttpServer 长连接复用与大报文解码基准', () async {
      final largePayload = <String, dynamic>{
        'code': 200,
        'message': 'ok',
        'data': List<Map<String, dynamic>>.generate(
          2500,
          (i) => <String, dynamic>{
            'id': i,
            'name': 'file-entry-$i.log',
            'path': '/var/log/panel/node-$i/access.log',
            'size': i * 1024,
          },
        ),
      };
      final largeBytes = Uint8List.fromList(utf8.encode(jsonEncode(largePayload)));
      final smallBytes = Uint8List.fromList(
        utf8.encode(jsonEncode(<String, dynamic>{'code': 200, 'data': 'ok'})),
      );
      final clientPorts = <int>{};
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        final remotePort = req.connectionInfo?.remotePort;
        if (remotePort != null) {
          clientPorts.add(remotePort);
        }
        req.response.headers.contentType = ContentType.json;
        req.response.add(req.uri.path == '/api/v2/large' ? largeBytes : smallBytes);
        await req.response.close();
      });

      final client = DioClient(baseUrl: 'http://127.0.0.1:${server.port}');
      addTearDown(() => client.close(force: true));

      for (var i = 0; i < 6; i++) {
        final res = await client.get<Map<String, dynamic>>('/api/v2/small');
        expect(res.data?['code'], 200);
      }
      expect(clientPorts.length, 1, reason: '连续请求应复用同一持久化 TCP 连接');

      final smallWatch = Stopwatch()..start();
      await client.get<Map<String, dynamic>>('/api/v2/small');
      smallWatch.stop();

      final largeWatch = Stopwatch()..start();
      final largeRes = await client.get<Map<String, dynamic>>('/api/v2/large');
      largeWatch.stop();
      expect((largeRes.data?['data'] as List).length, 2500);

      // 输出真实量化数据，供基准结果记录。
      // ignore: avoid_print
      print(
        'BENCH network: keepAliveSockets=${clientPorts.length} '
        'smallBytes=${smallBytes.length} smallUs=${smallWatch.elapsedMicroseconds} '
        'largeBytes=${largeBytes.length} largeUs=${largeWatch.elapsedMicroseconds}',
      );
    });
  });
}
