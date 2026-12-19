import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// 与原生端保持一致的连接池常量定义，Web 端连接池由浏览器管理。
const int httpMaxConnectionsPerHost = 12;
const Duration httpIdleTimeout = Duration(seconds: 30);
const bool httpAutoUncompress = true;

final Converter<List<int>, Object?> _utf8JsonDecoder =
    const Utf8Decoder(allowMalformed: true).fuse(const JsonDecoder());

/// Web 端使用浏览器网络实现，不替换适配器。
bool configurePlatformHttpClientAdapter(
  Dio dio, {
  required bool allowInsecureTls,
}) {
  return false;
}

/// Web 端无 `Isolate.run`，直接复用融合 UTF-8/JSON 解码器。
Future<dynamic> decodeJsonBytesInBackground(Uint8List bytes) async {
  return _utf8JsonDecoder.convert(bytes);
}

/// Web 端直接解码 JSON 字符串。
Future<dynamic> decodeJsonStringInBackground(String text) async {
  return jsonDecode(text);
}
