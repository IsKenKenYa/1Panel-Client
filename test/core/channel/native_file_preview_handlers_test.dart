import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/channel/native_channel_manager.dart';
import 'package:onepanel_client/core/channel/native_file_preview_handlers.dart';
import 'package:onepanel_client/core/services/files/file_preview_service.dart';

class _FakeFilePreviewService extends FilePreviewService {
  _FakeFilePreviewService({
    Map<String, List<int>>? binaryFiles,
    Map<String, String>? textFiles,
  })  : _binaryFiles = binaryFiles ?? <String, List<int>>{},
        _textFiles = textFiles ?? <String, String>{};

  final Map<String, List<int>> _binaryFiles;
  final Map<String, String> _textFiles;
  final List<String> downloadedPaths = <String>[];
  final List<String> readTextPaths = <String>[];

  @override
  Future<List<int>> downloadFileBytes(String path) async {
    downloadedPaths.add(path);
    final data = _binaryFiles[path];
    if (data == null) {
      throw StateError('Unexpected binary path: $path');
    }
    return data;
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

  late _FakeFilePreviewService fakeService;
  late Map<String, Uint8List> activeTempFiles;
  late List<String> lifecycleEvents;
  late int savedFileCounter;

  setUp(() {
    fakeService = _FakeFilePreviewService(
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
    activeTempFiles = <String, Uint8List>{};
    lifecycleEvents = <String>[];
    savedFileCounter = 0;

    NativeFilePreviewHandlers.previewServiceFactory = () => fakeService;
    NativeFilePreviewHandlers.tempFileSaver = (
      Uint8List bytes,
      String fileName,
    ) async {
      savedFileCounter += 1;
      final localPath = '/var/cache/preview/$savedFileCounter-$fileName';
      activeTempFiles[localPath] = bytes;
      lifecycleEvents.add('save:$localPath');
      return localPath;
    };
    NativeFilePreviewHandlers.tempFileReleaser = (String localPath) async {
      lifecycleEvents.add('release:$localPath');
      activeTempFiles.remove(localPath);
    };
  });

  tearDown(() {
    NativeFilePreviewHandlers.resetForTesting();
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

  group('getNativeFilePreview 二进制媒体预览', () {
    test('下载 image、audio、video、pdf 字节并写入临时文件返回预览元数据', () async {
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
        expect(localPath, '/var/cache/preview/${i + 1}-${item.fileName}');
        expect(activeTempFiles[localPath], equals(item.expectedBytes));
      }

      expect(fakeService.downloadedPaths, <String>[
        '/srv/example/photo.png',
        '/srv/example/audio.mp3',
        '/srv/example/video.mp4',
        '/srv/example/manual.pdf',
      ]);
      expect(fakeService.readTextPaths, isEmpty);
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

      expect(result['kind'], 'video');
      expect(result['fileName'], 'clip.MP4');
      expect(result['size'], 5);
      expect(result['content'], '');
      expect(result['localPath'], '/var/cache/preview/1-clip.MP4');
    });
  });

  group('session 临时文件生命周期与幂等释放', () {
    test('同 session 再次预览会先释放旧临时文件再保存新文件，且不干扰其他 session', () async {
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
        'save:$firstPath',
        'save:$otherPath',
        'release:$firstPath',
        'save:$secondPath',
      ]);
      expect(activeTempFiles.containsKey(firstPath), isFalse);
      expect(activeTempFiles.containsKey(otherPath), isTrue);
      expect(activeTempFiles.containsKey(secondPath), isTrue);
    });

    test('releaseNativeFilePreview 释放当前 session 文件且重复调用保持幂等', () async {
      final preview = await NativeFilePreviewHandlers.dispatch(
        'getNativeFilePreview',
        <String, Object?>{
          'path': '/srv/example/audio.mp3',
          'session': 'session-release',
        },
      );
      final localPath = preview['localPath'] as String;
      expect(activeTempFiles.containsKey(localPath), isTrue);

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
      expect(activeTempFiles, isEmpty);
      expect(lifecycleEvents, <String>[
        'save:$localPath',
        'release:$localPath',
      ]);
    });

    test('同 session 从媒体切换到文本预览时会释放先前临时文件', () async {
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
      expect(activeTempFiles, isEmpty);
      expect(lifecycleEvents, <String>[
        'save:$localPath',
        'release:$localPath',
      ]);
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
      expect(activeTempFiles, isEmpty);
      expect(lifecycleEvents, isEmpty);
      expect(fakeService.downloadedPaths, isEmpty);
      expect(fakeService.readTextPaths, <String>[
        '/srv/example/nginx.conf',
        '/srv/example/README.md',
      ]);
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
      expect(activeTempFiles, isEmpty);
      expect(lifecycleEvents, isEmpty);
    });
  });

  group('参数校验与临时文件保存失败保护', () {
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

      expect(fakeService.downloadedPaths, isEmpty);
      expect(fakeService.readTextPaths, isEmpty);
    });

    test('tempFileSaver 返回 null 或空字符串时抛出 StateError 且不登记无效 session', () async {
      NativeFilePreviewHandlers.tempFileSaver = (
        Uint8List bytes,
        String fileName,
      ) async =>
          null;
      await expectLater(
        () => NativeFilePreviewHandlers.dispatch(
          'getNativeFilePreview',
          <String, Object?>{
            'path': '/srv/example/photo.png',
            'session': 'session-null-save',
          },
        ),
        throwsA(isA<StateError>()),
      );

      NativeFilePreviewHandlers.tempFileSaver = (
        Uint8List bytes,
        String fileName,
      ) async =>
          '';
      await expectLater(
        () => NativeFilePreviewHandlers.dispatch(
          'getNativeFilePreview',
          <String, Object?>{
            'path': '/srv/example/photo.png',
            'session': 'session-empty-save',
          },
        ),
        throwsA(isA<StateError>()),
      );

      await NativeFilePreviewHandlers.dispatch(
        'releaseNativeFilePreview',
        <String, Object?>{'session': 'session-null-save'},
      );
      await NativeFilePreviewHandlers.dispatch(
        'releaseNativeFilePreview',
        <String, Object?>{'session': 'session-empty-save'},
      );
      expect(lifecycleEvents, isEmpty);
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
      expect(localPath, '/var/cache/preview/1-manual.pdf');
      expect(activeTempFiles.containsKey(localPath), isTrue);

      final releaseResult = Map<String, Object?>.from(
        await NativeChannelManager.instance.handleMethodCall(
          'releaseNativeFilePreview',
          <String, Object?>{'session': 'manager-session'},
        ) as Map,
      );

      expect(releaseResult, <String, Object?>{'success': true});
      expect(activeTempFiles, isEmpty);
      expect(lifecycleEvents, <String>[
        'save:$localPath',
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
