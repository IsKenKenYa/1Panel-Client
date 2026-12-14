// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/container_extension_models.dart';
import 'package:onepanel_client/shared/widgets/log_viewer/log_parser.dart';

/// 大样本解析基准：给「是否需要用 Isolate 隔离」提供实测依据。
///
/// 判定阈值取 4 毫秒（一帧 16 毫秒的四分之一）。
/// 断言只校验解析结果正确，耗时用打印输出，避免不同机器上阈值抖动。
void main() {
  const sampleSize = 2000;

  String buildContainerPayload() {
    return jsonEncode(
      List<Map<String, dynamic>>.generate(sampleSize, (index) {
        return <String, dynamic>{
          'id': 'sha256:${index.toString().padLeft(8, '0')}',
          'repoTags': <String>['app$index:latest', 'app$index:v1'],
          'repoDigests': 'app$index@sha256:abc$index',
          'size': 1024 * 1024 * (index % 200 + 1),
          'created': '2026-12-14 10:00:00',
          'labels': 'com.example.app=app$index',
          'architecture': 'amd64',
          'os': 'linux',
        };
      }),
    );
  }

  String buildLogPayload() {
    final buffer = StringBuffer();
    for (var index = 0; index < sampleSize; index++) {
      final level = switch (index % 5) {
        0 => 'ERROR',
        1 => 'WARN',
        2 => 'INFO',
        3 => 'DEBUG',
        _ => 'TRACE',
      };
      buffer.writeln(
        '2026-12-14 10:00:${(index % 60).toString().padLeft(2, '0')} '
        '[$level] 第 $index 行日志内容，包含一些常见字段 host=node-1 '
        'container=app$index message="request handled"',
      );
    }
    return buffer.toString();
  }

  int measureMs(void Function() action, {int repeat = 3}) {
    var best = 1 << 30;
    for (var round = 0; round < repeat; round++) {
      final stopwatch = Stopwatch()..start();
      action();
      stopwatch.stop();
      if (stopwatch.elapsedMicroseconds < best) {
        best = stopwatch.elapsedMicroseconds;
      }
    }
    return (best / 1000).round();
  }

  test('容器镜像 2000 条 JSON 解析耗时', () {
    final raw = buildContainerPayload();
    final decoded = jsonDecode(raw) as List<dynamic>;

    final elapsed = measureMs(() {
      final images = decoded
          .map((item) => ContainerImage.fromJson(item as Map<String, dynamic>))
          .toList();
      expect(images, hasLength(sampleSize));
      expect(images.first.repoTags, hasLength(2));
    });

    print('容器镜像解析：$sampleSize 条最短 ${elapsed}ms');
    expect(elapsed, lessThan(1000));
  });

  test('容器镜像 2000 条 JSON 解码耗时', () {
    final raw = buildContainerPayload();

    final elapsed = measureMs(() {
      final decoded = jsonDecode(raw) as List<dynamic>;
      expect(decoded, hasLength(sampleSize));
    });

    print('容器镜像 JSON 解码：$sampleSize 条最短 ${elapsed}ms');
    expect(elapsed, lessThan(1000));
  });

  test('日志 2000 行解析耗时（含 Isolate 调度）', () async {
    final raw = buildLogPayload();
    var best = 1 << 30;

    for (var round = 0; round < 3; round++) {
      final stopwatch = Stopwatch()..start();
      final lines = await LogParser.parse(raw);
      stopwatch.stop();
      expect(lines, hasLength(sampleSize));
      if (stopwatch.elapsedMicroseconds < best) {
        best = stopwatch.elapsedMicroseconds;
      }
    }

    print('日志解析：$sampleSize 行最短 ${(best / 1000).round()}ms（走 compute 隔离）');
    expect(best, lessThan(5000000));
  });
}
