import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// 持久化连接池配置，避免多模块并发首屏频繁重建 TLS 握手。
const int httpMaxConnectionsPerHost = 12;
const Duration httpIdleTimeout = Duration(seconds: 30);
const bool httpAutoUncompress = true;

final Converter<List<int>, Object?> _utf8JsonDecoder =
    const Utf8Decoder(allowMalformed: true).fuse(const JsonDecoder());

/// 配置原生 IO 连接池与可选的自签名 TLS 回调。
bool configurePlatformHttpClientAdapter(
  Dio dio, {
  required bool allowInsecureTls,
}) {
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () => createTunedHttpClient(
      allowInsecureTls: allowInsecureTls,
    ),
  );
  return allowInsecureTls;
}

/// 构造已调优连接池参数的 [HttpClient]，便于连接池测试直接核验参数。
HttpClient createTunedHttpClient({required bool allowInsecureTls}) {
  final client = HttpClient()
    ..maxConnectionsPerHost = httpMaxConnectionsPerHost
    ..idleTimeout = httpIdleTimeout
    ..autoUncompress = httpAutoUncompress;
  if (allowInsecureTls) {
    client.badCertificateCallback =
        (X509Certificate cert, String host, int port) => true;
  }
  return client;
}

/// 在后台 Isolate 一次性完成 UTF-8 解码与 JSON 解析，避免阻塞 UI 线程。
Future<dynamic> decodeJsonBytesInBackground(Uint8List bytes) {
  return Isolate.run(() => _decodeJsonBytes(bytes));
}

/// 在后台 Isolate 解码大 JSON 字符串。
Future<dynamic> decodeJsonStringInBackground(String text) {
  return Isolate.run(() => jsonDecode(text));
}

dynamic _decodeJsonBytes(Uint8List bytes) {
  return _utf8JsonDecoder.convert(bytes);
}
