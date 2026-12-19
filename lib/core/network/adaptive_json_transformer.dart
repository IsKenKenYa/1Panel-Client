import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'http_client_platform_io.dart'
    if (dart.library.js_interop) 'http_client_platform_web.dart' as platform;

/// 自适应 JSON 解码器：
/// - 响应字节小于 [backgroundDecodeThresholdBytes]（默认 32KB）时，在主线程使用
///   融合 [Utf8Decoder] + [JsonDecoder] 零额外拷贝直解，避免 Isolate 启动开销。
/// - 响应字节达到或超过阈值时，在非 Web 平台通过 `Isolate.run` 将 UTF-8 解码与
///   JSON 解析整体卸载到后台线程，消除大目录、大列表与网络拓扑造成的掉帧。
class AdaptiveJsonTransformer extends BackgroundTransformer {
  AdaptiveJsonTransformer({
    this.backgroundDecodeThresholdBytes = defaultBackgroundDecodeThresholdBytes,
  }) : super() {
    jsonDecodeCallback = _decodeJsonString;
  }

  /// 默认后台解码阈值：32KB。
  static const int defaultBackgroundDecodeThresholdBytes = 32 * 1024;

  /// 连接池配置常量，统一从平台配置导出供客户端与测试读取。
  static const int maxConnectionsPerHost = platform.httpMaxConnectionsPerHost;
  static const Duration idleTimeout = platform.httpIdleTimeout;
  static const bool autoUncompress = platform.httpAutoUncompress;

  /// 触发后台 Isolate 解码的最小 UTF-8 字节数。
  final int backgroundDecodeThresholdBytes;

  static final Converter<List<int>, Object?> _utf8JsonDecoder =
      const Utf8Decoder(allowMalformed: true).fuse(const JsonDecoder());

  /// 判断给定字节长度是否应卸载到后台 Isolate 解码。
  bool shouldDecodeInBackground(int byteLength) =>
      !kIsWeb && byteLength >= backgroundDecodeThresholdBytes;

  FutureOr<dynamic> _decodeJsonString(String text) {
    if (!shouldDecodeInBackground(text.codeUnits.length)) {
      return jsonDecode(text);
    }
    return platform.decodeJsonStringInBackground(text);
  }

  @override
  Future<dynamic> transformResponse(
    RequestOptions options,
    ResponseBody responseBody,
  ) async {
    final responseType = options.responseType;
    if (responseType == ResponseType.stream) {
      return responseBody;
    }

    final responseBytes = await _collectBytes(responseBody.stream);
    if (responseType == ResponseType.bytes) {
      return responseBytes;
    }

    final isJsonContent = Transformer.isJsonMimeType(
      responseBody.headers[Headers.contentTypeHeader]?.first,
    );
    final customDecoder = options.responseDecoder;
    if (customDecoder != null) {
      final decoded = customDecoder(
        responseBytes,
        options,
        responseBody..stream = const Stream.empty(),
      );
      final String? text;
      if (decoded is Future) {
        text = await decoded;
      } else {
        text = decoded;
      }
      if (text != null &&
          text.isNotEmpty &&
          responseType == ResponseType.json &&
          isJsonContent) {
        return _decodeJsonString(text);
      }
      return text;
    }

    if (responseType == ResponseType.json && isJsonContent) {
      if (responseBytes.isEmpty) {
        return null;
      }
      if (shouldDecodeInBackground(responseBytes.length)) {
        return platform.decodeJsonBytesInBackground(responseBytes);
      }
      return _utf8JsonDecoder.convert(responseBytes);
    }

    if (responseBytes.isEmpty) {
      return '';
    }
    return utf8.decode(responseBytes, allowMalformed: true);
  }

  Future<Uint8List> _collectBytes(Stream<Uint8List> stream) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }
}

/// 统一配置平台 HTTP 连接池与 TLS 设置；Web 端无操作。
bool configureHttpClientPool(
  Dio dio, {
  required bool allowInsecureTls,
}) =>
    platform.configurePlatformHttpClientAdapter(
      dio,
      allowInsecureTls: allowInsecureTls,
    );
