import 'dart:async';
import 'dart:convert';
import 'dart:io' hide HttpException;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/channel/native_channel_manager.dart';
import 'package:onepanel_client/core/channel/native_file_preview_handlers.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/core/services/files/file_preview_service.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

class _StreamingTestFilePreviewService extends FilePreviewService {
  _StreamingTestFilePreviewService({
    Map<String, List<int>>? binaryFiles,
    Map<String, String>? textFiles,
  })  : _binaryFiles = binaryFiles ?? <String, List<int>>{},
        _textFiles = textFiles ?? <String, String>{};

  final Map<String, List<int>> _binaryFiles;
  final Map<String, String> _textFiles;
  final List<String> streamedPaths = <String>[];
  final List<String> readTextPaths = <String>[];

  Future<int> Function(
    String path,
    String savePath, {
    CancelToken? cancelToken,
  })? onDownloadToPath;

  @override
  Future<int> downloadFileToPath(
    String path,
    String savePath, {
    CancelToken? cancelToken,
  }) async {
    streamedPaths.add(path);
    final custom = onDownloadToPath;
    if (custom != null) {
      return custom(path, savePath, cancelToken: cancelToken);
    }
    final data = _binaryFiles[path];
    if (data == null) {
      throw StateError('Unexpected binary path: $path');
    }
    final file = File(savePath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data, flush: true);
    return data.length;
  }

  @override
  Future<String> getFileContent(String path) async {
    readTextPaths.add(path);
    final data = _textFiles[path];
    if (data == null) {
      throw StateError('Unexpected text path: $path');
    }
    return data;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    HttpOverrides.global = null;
  });

  late Directory sandboxDir;
  late _StreamingTestFilePreviewService streamingService;
  late List<String> lifecycleEvents;
  late int allocatedCounter;

  setUp(() async {
    sandboxDir = await Directory.systemTemp.createTemp('native_file_preview_');
    streamingService = _StreamingTestFilePreviewService(
      binaryFiles: <String, List<int>>{
        '/srv/example/photo.png': Uint8List.fromList(<int>[137, 80, 78, 71]),
        '/srv/example/second.webp': <int>[82, 73, 70, 70, 1, 2],
        '/srv/example/audio.mp3': <int>[73, 68, 51, 3, 0],
        '/srv/example/video.mp4': <int>[0, 0, 0, 24, 102, 116, 121, 112],
        '/srv/example/manual.pdf': <int>[37, 80, 68, 70, 45, 49, 46, 55],
        '/srv/example/raw_asset': <int>[1, 2, 3, 4, 5],
      },
      textFiles: <String, String>{
        '/srv/example/nginx.conf': 'worker_processes auto;\n',
        '/srv/example/README.md': '# Example\n\nPreview body\n',
        '/srv/example/notes.txt': 'ELF\u0000binary-header',
        '/srv/example/guide.markdown': 'head\u0000tail',
      },
    );
    lifecycleEvents = <String>[];
    allocatedCounter = 0;

    NativeFilePreviewHandlers.previewServiceFactory = () => streamingService;
    NativeFilePreviewHandlers.tempFilePathAllocator = (String fileName) async {
      allocatedCounter += 1;
      final localPath = p.join(sandboxDir.path, '$allocatedCounter-$fileName');
      lifecycleEvents.add('allocate:$localPath');
      return localPath;
    };
    NativeFilePreviewHandlers.tempFileReleaser = (String localPath) async {
      lifecycleEvents.add('release:$localPath');
      final file = File(localPath);
      if (await file.exists()) {
        await file.delete();
      }
    };
  });

  tearDown(() async {
    NativeFilePreviewHandlers.resetForTesting();
    if (await sandboxDir.exists()) {
      await sandboxDir.delete(recursive: true);
    }
  });

  group('handles 与 dispatch 方法分发', () {
    test('handles 仅匹配预览获取与释放通道方法', () {
      expect(NativeFilePreviewHandlers.handles('getNativeFilePreview'), isTrue);
      expect(
        NativeFilePreviewHandlers.handles('releaseNativeFilePreview'),
        isTrue,
      );
      expect(
        NativeFilePreviewHandlers.handles('getHarmonyFilePreview'),
        isFalse,
      );
      expect(NativeFilePreviewHandlers.handles('unknownMethod'), isFalse);
    });

    test('未知方法抛出 MissingPluginException', () async {
      await expectLater(
        () => NativeFilePreviewHandlers.dispatch(
          'unsupportedPreviewMethod',
          const <String, Object?>{},
        ),
        throwsA(
          isA<MissingPluginException>().having(
            (e) => e.message,
            'message',
            'unsupportedPreviewMethod',
          ),
        ),
      );
    });
  });

  group('classifyFileKind 扩展名分类', () {
    test('按大小写无关规则区分 image、audio、video、pdf、markdown 与 text', () {
      const expected = <String, String>{
        'photo.png': 'image',
        'PHOTO.PNG': 'image',
        'cover.jpg': 'image',
        'Cover.JPG': 'image',
        'banner.webp': 'image',
        'Banner.WebP': 'image',
        'icon.svg': 'image',
        'ICON.SVG': 'image',
        'track.mp3': 'audio',
        'TRACK.MP3': 'audio',
        'voice.wav': 'audio',
        'Voice.WAV': 'audio',
        'master.flac': 'audio',
        'MASTER.FLAC': 'audio',
        'clip.mp4': 'video',
        'CLIP.MP4': 'video',
        'demo.mov': 'video',
        'Demo.MOV': 'video',
        'movie.mkv': 'video',
        'MOVIE.MKV': 'video',
        'report.pdf': 'pdf',
        'REPORT.PDF': 'pdf',
        'README.md': 'markdown',
        'README.MD': 'markdown',
        'guide.markdown': 'markdown',
        'Guide.MarkDown': 'markdown',
        'nginx.conf': 'text',
        'NGINX.CONF': 'text',
        'compose.yaml': 'text',
        'Compose.YAML': 'text',
        'Makefile': 'text',
        '/srv/example/LICENSE': 'text',
      };

      for (final entry in expected.entries) {
        expect(
          NativeFilePreviewHandlers.classifyFileKind(entry.key),
          entry.value,
          reason: 'fileName=${entry.key}',
        );
      }
    });
  });

  group('getNativeFilePreview 正式流式下载路径', () {
    test('通过 downloadFileToPath 写入真实磁盘文件并返回预览元数据', () async {
      final cases = <({
        String path,
        String fileName,
        String kind,
        List<int> expectedBytes,
      })>[
        (
          path: '/srv/example/photo.png',
          fileName: 'photo.png',
          kind: 'image',
          expectedBytes: <int>[137, 80, 78, 71],
        ),
        (
          path: '/srv/example/audio.mp3',
          fileName: 'audio.mp3',
          kind: 'audio',
          expectedBytes: <int>[73, 68, 51, 3, 0],
        ),
        (
          path: '/srv/example/video.mp4',
          fileName: 'video.mp4',
          kind: 'video',
          expectedBytes: <int>[0, 0, 0, 24, 102, 116, 121, 112],
        ),
        (
          path: '/srv/example/manual.pdf',
          fileName: 'manual.pdf',
          kind: 'pdf',
          expectedBytes: <int>[37, 80, 68, 70, 45, 49, 46, 55],
        ),
      ];

      for (var i = 0; i < cases.length; i++) {
        final item = cases[i];
        final result = await NativeFilePreviewHandlers.dispatch(
          'getNativeFilePreview',
          <String, Object?>{
            'path': item.path,
            'session': 'session-$i',
          },
        );

        final localPath = result['localPath'] as String?;
        expect(result['kind'], item.kind);
        expect(result['fileName'], item.fileName);
        expect(result['size'], item.expectedBytes.length);
        expect(result['content'], '');
        expect(localPath, isNotNull);
        expect(await File(localPath!).exists(), isTrue);
        expect(await File(localPath).readAsBytes(), equals(item.expectedBytes));
      }

      expect(streamingService.streamedPaths, <String>[
        '/srv/example/photo.png',
        '/srv/example/audio.mp3',
        '/srv/example/video.mp4',
        '/srv/example/manual.pdf',
      ]);
      expect(streamingService.readTextPaths, isEmpty);
    });

    test('传入非空 name 时优先按去空白后的 name 识别类型并命名', () async {
      final result = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/raw_asset',
          'session': 'session-custom-name',
          'name': '  clip.MP4  ',
        },
      );

      final localPath = result['localPath'] as String;
      expect(result['kind'], 'video');
      expect(result['fileName'], 'clip.MP4');
      expect(result['size'], 5);
      expect(result['content'], '');
      expect(p.basename(localPath), '1-clip.MP4');
      expect(await File(localPath).readAsBytes(), <int>[1, 2, 3, 4, 5]);
    });
  });

  group('session 生命周期、取消与代际清理', () {
    test('同 session 再次预览会先释放旧文件再写入新文件，且不干扰其他 session', () async {
      final first = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/photo.png',
          'session': 'session-alpha',
        },
      );
      final other = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/manual.pdf',
          'session': 'session-beta',
        },
      );
      final second = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/second.webp',
          'session': 'session-alpha',
        },
      );

      final firstPath = first['localPath'] as String;
      final otherPath = other['localPath'] as String;
      final secondPath = second['localPath'] as String;

      expect(lifecycleEvents, <String>[
        'allocate:$firstPath',
        'allocate:$otherPath',
        'release:$firstPath',
        'allocate:$secondPath',
      ]);
      expect(await File(firstPath).exists(), isFalse);
      expect(await File(otherPath).exists(), isTrue);
      expect(await File(secondPath).exists(), isTrue);
    });

    test('releaseNativeFilePreview 幂等释放文件并清理代际追踪记录', () async {
      final preview = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/audio.mp3',
          'session': 'session-release',
        },
      );
      final localPath = preview['localPath'] as String;
      expect(await File(localPath).exists(), isTrue);
      expect(NativeFilePreviewHandlers.debugTrackedGenerationCount, 1);

      final firstRelease = await NativeFilePreviewHandlers.dispatch(
        'releaseNativeFilePreview',
        <String, Object?>{'session': 'session-release'},
      );
      final secondRelease = await NativeFilePreviewHandlers.dispatch(
        'releaseNativeFilePreview',
        <String, Object?>{'session': 'session-release'},
      );
      final missingSessionRelease = await NativeFilePreviewHandlers.dispatch(
        'releaseNativeFilePreview',
        const <String, Object?>{},
      );

      expect(firstRelease, <String, Object?>{'success': true});
      expect(secondRelease, <String, Object?>{'success': true});
      expect(missingSessionRelease, <String, Object?>{'success': true});
      expect(await File(localPath).exists(), isFalse);
      expect(NativeFilePreviewHandlers.debugTrackedGenerationCount, 0);
      expect(lifecycleEvents, <String>[
        'allocate:$localPath',
        'release:$localPath',
      ]);
    });

    test('路径分配挂起期间释放会话不会启动后续下载且清空代际记录', () async {
      final allocateGate = Completer<void>();
      final allocateEntered = Completer<void>();
      NativeFilePreviewHandlers.tempFilePathAllocator = (String fileName) async {
        allocateEntered.complete();
        await allocateGate.future;
        return p.join(sandboxDir.path, 'late-$fileName');
      };

      final pendingPreview = NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/video.mp4',
          'session': 'session-alloc-cancel',
        },
      );
      await allocateEntered.future;

      await NativeFilePreviewHandlers.dispatch(
        'releaseNativeFilePreview',
        <String, Object?>{'session': 'session-alloc-cancel'},
      );
      allocateGate.complete();

      final result = await pendingPreview;
      expect(result['localPath'], isNull);
      expect(streamingService.streamedPaths, isEmpty);
      expect(NativeFilePreviewHandlers.debugTrackedGenerationCount, 0);
    });

    test('下载进行中释放会话立即触发 CancelToken 并清理半成品文件', () async {
      final downloadStarted = Completer<void>();
      CancelToken? capturedToken;
      String? capturedSavePath;

      streamingService.onDownloadToPath = (
        String path,
        String savePath, {
        CancelToken? cancelToken,
      }) async {
        capturedToken = cancelToken;
        capturedSavePath = savePath;
        await File(savePath).writeAsBytes(<int>[1, 2, 3], flush: true);
        downloadStarted.complete();
        await cancelToken!.whenCancel;
        throw DioException.requestCancelled(
          requestOptions: RequestOptions(path: path),
          reason: cancelToken.cancelError,
        );
      };

      final pendingPreview = NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/video.mp4',
          'session': 'session-inflight-cancel',
        },
      );
      await downloadStarted.future;
      expect(capturedToken?.isCancelled, isFalse);

      await NativeFilePreviewHandlers.dispatch(
        'releaseNativeFilePreview',
        <String, Object?>{'session': 'session-inflight-cancel'},
      );

      await expectLater(pendingPreview, throwsA(isA<DioException>()));
      expect(capturedToken?.isCancelled, isTrue);
      expect(await File(capturedSavePath!).exists(), isFalse);
      expect(NativeFilePreviewHandlers.debugTrackedGenerationCount, 0);
    });

    test('流式写入失败时自动清理临时文件且不保留脏会话', () async {
      String? failedSavePath;
      streamingService.onDownloadToPath = (
        String path,
        String savePath, {
        CancelToken? cancelToken,
      }) async {
        failedSavePath = savePath;
        await File(savePath).writeAsBytes(<int>[9, 9], flush: true);
        throw const FileSystemException('disk full');
      };

      await expectLater(
        NativeFilePreviewHandlers.dispatch(
          'getNativeFilePreview',
          <String, Object?>{
            'path': '/srv/example/photo.png',
            'session': 'session-disk-fail',
          },
        ),
        throwsA(isA<FileSystemException>()),
      );

      expect(failedSavePath, isNotNull);
      expect(await File(failedSavePath!).exists(), isFalse);
      expect(NativeFilePreviewHandlers.debugTrackedGenerationCount, 0);
    });

    test('同 session 从媒体切换到文本预览时会释放先前临时文件并清理代际', () async {
      final media = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/photo.png',
          'session': 'session-switch',
        },
      );
      final localPath = media['localPath'] as String;

      final text = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/nginx.conf',
          'session': 'session-switch',
        },
      );

      expect(text['kind'], 'text');
      expect(text['localPath'], isNull);
      expect(await File(localPath).exists(), isFalse);
      expect(NativeFilePreviewHandlers.debugTrackedGenerationCount, 0);
      expect(lifecycleEvents, <String>[
        'allocate:$localPath',
        'release:$localPath',
      ]);
    });
  });

  group('FilePreviewService 真实 HTTP 流式下载与错误信封校验', () {
    late HttpServer server;
    late String serverUrl;
    final secureStore = <String, String>{};
    const secureChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      secureStore.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureChannel, (MethodCall call) async {
        final args = call.arguments as Map<dynamic, dynamic>?;
        final key = args?['key'] as String?;
        switch (call.method) {
          case 'read':
            return key == null ? null : secureStore[key];
          case 'write':
            if (key != null && args?['value'] != null) {
              secureStore[key] = args!['value'] as String;
            }
            return null;
          case 'delete':
            if (key != null) secureStore.remove(key);
            return null;
          case 'deleteAll':
            secureStore.clear();
            return null;
          case 'readAll':
            return Map<String, String>.from(secureStore);
          case 'containsKey':
            return key != null && secureStore.containsKey(key);
          default:
            return null;
        }
      });

      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serverUrl = 'http://${server.address.host}:${server.port}';
      server.listen((HttpRequest request) async {
        final requestedPath = request.uri.queryParameters['path'] ?? '';
        if (requestedPath == '/srv/example/missing.mp4') {
          // 模拟 1Panel helper.InternalServer：HTTP 200 返回无 Content-Disposition 的 JSON 错误体。
          request.response.statusCode = 200;
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode(<String, dynamic>{
            'code': 500,
            'message': 'open /srv/example/missing.mp4: no such file or directory',
          }));
          await request.response.close();
          return;
        }
        final bytes = <int>[37, 80, 68, 70, 45, 49, 46, 55, 10];
        request.response.statusCode = 200;
        request.response.headers.set(
          'content-disposition',
          'attachment; filename*=utf-8\'\'manual.pdf',
        );
        request.response.headers.contentType = ContentType.binary;
        request.response.add(bytes);
        await request.response.close();
      });

      await ApiConfigManager.saveConfig(
        ApiConfig(
          id: 'preview-http-test',
          name: 'Loopback Panel',
          url: serverUrl,
          apiKey: 'TEST_TOKEN',
        ),
      );
      await ApiConfigManager.setCurrentConfig('preview-http-test');
      NativeFilePreviewHandlers.previewServiceFactory = null;
    });

    tearDown(() async {
      ApiClientManager.instance.removeClient('preview-http-test');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureChannel, null);
      await server.close(force: true);
    });

    test('真实流式下载成功写入磁盘并经 releaseNativeFilePreview 清理', () async {
      final result = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/manual.pdf',
          'session': 'http-real-pdf',
        },
      );

      final localPath = result['localPath'] as String;
      expect(result['kind'], 'pdf');
      expect(result['size'], 9);
      expect(await File(localPath).exists(), isTrue);
      expect(
        await File(localPath).readAsBytes(),
        <int>[37, 80, 68, 70, 45, 49, 46, 55, 10],
      );

      await NativeFilePreviewHandlers.dispatch(
        'releaseNativeFilePreview',
        <String, Object?>{'session': 'http-real-pdf'},
      );
      expect(await File(localPath).exists(), isFalse);
      expect(NativeFilePreviewHandlers.debugTrackedGenerationCount, 0);
    });

    test('HTTP 200 JSON 错误信封被拒绝且自动删除临时文件', () async {
      await expectLater(
        NativeFilePreviewHandlers.dispatch(
          'getNativeFilePreview',
          <String, Object?>{
            'path': '/srv/example/missing.mp4',
            'session': 'http-json-error',
          },
        ),
        throwsA(
          isA<HttpException>()
              .having((e) => e.statusCode, 'statusCode', 500)
              .having(
                (e) => e.message,
                'message',
                contains('no such file or directory'),
              ),
        ),
      );

      final leftovers = await sandboxDir.list().toList();
      expect(leftovers, isEmpty);
      expect(NativeFilePreviewHandlers.debugTrackedGenerationCount, 0);
    });
  });

  group('getNativeFilePreview 文本、Markdown 与空字节检测', () {
    test('text 与 markdown 直接读取文本内容且不创建临时文件', () async {
      final textResult = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/nginx.conf',
          'session': 'session-text',
        },
      );
      final markdownResult = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/README.md',
          'session': 'session-md',
        },
      );

      expect(textResult, <String, Object?>{
        'kind': 'text',
        'localPath': null,
        'fileName': 'nginx.conf',
        'size': 'worker_processes auto;\n'.length,
        'content': 'worker_processes auto;\n',
      });
      expect(markdownResult, <String, Object?>{
        'kind': 'markdown',
        'localPath': null,
        'fileName': 'README.md',
        'size': '# Example\n\nPreview body\n'.length,
        'content': '# Example\n\nPreview body\n',
      });
      expect(lifecycleEvents, isEmpty);
      expect(streamingService.streamedPaths, isEmpty);
      expect(streamingService.readTextPaths, <String>[
        '/srv/example/nginx.conf',
        '/srv/example/README.md',
      ]);
      expect(NativeFilePreviewHandlers.debugTrackedGenerationCount, 0);
    });

    test('文本或 Markdown 内容包含 NUL 字符时归类为 binary 且清空 content', () async {
      final binaryText = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/notes.txt',
          'session': 'session-nul-text',
        },
      );
      final binaryMarkdown = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/guide.markdown',
          'session': 'session-nul-md',
        },
      );

      expect(binaryText, <String, Object?>{
        'kind': 'binary',
        'localPath': null,
        'fileName': 'notes.txt',
        'size': 'ELF\u0000binary-header'.length,
        'content': '',
      });
      expect(binaryMarkdown, <String, Object?>{
        'kind': 'binary',
        'localPath': null,
        'fileName': 'guide.markdown',
        'size': 'head\u0000tail'.length,
        'content': '',
      });
      expect(lifecycleEvents, isEmpty);
    });
  });

  group('参数校验与路径分配失败保护', () {
    test('缺失、空白或非字符串 path 或 session 抛出 ArgumentError', () async {
      final invalidArguments = <dynamic>[
        null,
        const <String, Object?>{'session': 'session-1'},
        const <String, Object?>{'path': '', 'session': 'session-1'},
        const <String, Object?>{'path': '   ', 'session': 'session-1'},
        const <String, Object?>{'path': 42, 'session': 'session-1'},
        const <String, Object?>{'path': '/srv/example/nginx.conf'},
        const <String, Object?>{'path': '/srv/example/nginx.conf', 'session': ''},
        const <String, Object?>{
          'path': '/srv/example/nginx.conf',
          'session': '  \t  ',
        },
        const <String, Object?>{
          'path': '/srv/example/nginx.conf',
          'session': 100,
        },
      ];

      for (final args in invalidArguments) {
        await expectLater(
          () => NativeFilePreviewHandlers.dispatch(
            'getNativeFilePreview',
            args,
          ),
          throwsA(isA<ArgumentError>()),
          reason: 'args=$args',
        );
      }

      expect(streamingService.streamedPaths, isEmpty);
      expect(streamingService.readTextPaths, isEmpty);
    });

    test('tempFilePathAllocator 返回空字符串时抛出 StateError 且不登记无效 session', () async {
      NativeFilePreviewHandlers.tempFilePathAllocator = (String fileName) async =>
          '';
      await expectLater(
        () => NativeFilePreviewHandlers.dispatch(
          'getNativeFilePreview',
          <String, Object?>{
            'path': '/srv/example/photo.png',
            'session': 'session-empty-alloc',
          },
        ),
        throwsA(isA<StateError>()),
      );

      await NativeFilePreviewHandlers.dispatch(
        'releaseNativeFilePreview',
        <String, Object?>{'session': 'session-empty-alloc'},
      );
      expect(lifecycleEvents, isEmpty);
      expect(NativeFilePreviewHandlers.debugTrackedGenerationCount, 0);
    });
  });

  group('NativeChannelManager 路由集成', () {
    test('handleMethodCall 正确路由 getNativeFilePreview 与 releaseNativeFilePreview',
        () async {
      final binaryResult = Map<String, Object?>.from(
        await NativeChannelManager.instance.handleMethodCall(
          'getNativeFilePreview',
          <String, Object?>{
            'path': '/srv/example/manual.pdf',
            'session': 'manager-session',
          },
        ) as Map,
      );

      final localPath = binaryResult['localPath'] as String?;
      expect(binaryResult['kind'], 'pdf');
      expect(binaryResult['fileName'], 'manual.pdf');
      expect(binaryResult['size'], 8);
      expect(binaryResult['content'], '');
      expect(localPath, isNotNull);
      expect(await File(localPath!).exists(), isTrue);

      final releaseResult = Map<String, Object?>.from(
        await NativeChannelManager.instance.handleMethodCall(
          'releaseNativeFilePreview',
          <String, Object?>{'session': 'manager-session'},
        ) as Map,
      );

      expect(releaseResult, <String, Object?>{'success': true});
      expect(await File(localPath).exists(), isFalse);
      expect(lifecycleEvents, <String>[
        'allocate:$localPath',
        'release:$localPath',
      ]);

      final markdownResult = Map<String, Object?>.from(
        await NativeChannelManager.instance.handleMethodCall(
          'getNativeFilePreview',
          <String, Object?>{
            'path': '/srv/example/README.md',
            'session': 'manager-session',
          },
        ) as Map,
      );
      expect(markdownResult['kind'], 'markdown');
      expect(markdownResult['localPath'], isNull);
      expect(markdownResult['content'], '# Example\n\nPreview body\n');
    });
  });
}
