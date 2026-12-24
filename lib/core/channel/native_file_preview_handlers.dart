import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../services/cache/file_preview_cache_manager.dart';
import '../services/files/file_preview_service.dart';

/// 跨原生平台复用的文件预览通道分发器。
///
/// 媒体文件通过流式下载直接写入受管的临时预览目录并按 session 追踪，切换或关闭预览时统一取消并释放。
class NativeFilePreviewHandlers {
  NativeFilePreviewHandlers._();

  static const Set<String> methods = <String>{
    'getNativeFilePreview',
    'releaseNativeFilePreview',
  };

  static const Set<String> _imageExtensions = <String>{
    '.png',
    '.jpg',
    '.jpeg',
    '.gif',
    '.webp',
    '.bmp',
    '.ico',
    '.heic',
    '.tiff',
    '.tif',
    '.svg',
  };

  static const Set<String> _audioExtensions = <String>{
    '.mp3',
    '.wav',
    '.m4a',
    '.aac',
    '.flac',
    '.ogg',
    '.opus',
  };

  static const Set<String> _videoExtensions = <String>{
    '.mp4',
    '.mov',
    '.m4v',
    '.webm',
    '.mkv',
    '.avi',
  };

  static const Set<String> _markdownExtensions = <String>{
    '.md',
    '.markdown',
  };

  static const Set<String> _binaryPreviewKinds = <String>{
    'image',
    'audio',
    'video',
    'pdf',
  };

  static FilePreviewService Function()? previewServiceFactory;
  static Future<String> Function(String fileName)? tempFilePathAllocator;
  static Future<void> Function(String localPath)? tempFileReleaser;

  static final Map<String, String> _sessionFiles = <String, String>{};
  static final Map<String, int> _sessionGenerations = <String, int>{};
  static final Map<String, int> _activeLoads = <String, int>{};
  static final Map<String, CancelToken> _sessionCancelTokens =
      <String, CancelToken>{};

  @visibleForTesting
  static int get debugTrackedGenerationCount => _sessionGenerations.length;

  static void resetForTesting() {
    for (final token in _sessionCancelTokens.values) {
      if (!token.isCancelled) {
        token.cancel('Preview handler reset');
      }
    }
    _sessionCancelTokens.clear();
    previewServiceFactory = null;
    tempFilePathAllocator = null;
    tempFileReleaser = null;
    _sessionFiles.clear();
    _sessionGenerations.clear();
    _activeLoads.clear();
  }

  static int _bumpSessionGeneration(String session) {
    final existingToken = _sessionCancelTokens.remove(session);
    if (existingToken != null && !existingToken.isCancelled) {
      existingToken.cancel('Preview session superseded or released');
    }
    final next = (_sessionGenerations[session] ?? 0) + 1;
    _sessionGenerations[session] = next;
    return next;
  }

  static bool handles(String method) => methods.contains(method);

  static String classifyFileKind(String fileName) {
    final ext = p.posix.extension(fileName).toLowerCase();
    if (_imageExtensions.contains(ext)) return 'image';
    if (_audioExtensions.contains(ext)) return 'audio';
    if (_videoExtensions.contains(ext)) return 'video';
    if (ext == '.pdf') return 'pdf';
    if (_markdownExtensions.contains(ext)) return 'markdown';
    return 'text';
  }

  static Future<Map<String, Object?>> dispatch(
    String method,
    dynamic arguments,
  ) async {
    switch (method) {
      case 'getNativeFilePreview':
        return _getNativeFilePreview(_asMap(arguments));
      case 'releaseNativeFilePreview':
        return _releaseNativeFilePreview(_asMap(arguments));
      default:
        throw MissingPluginException(method);
    }
  }

  static Future<Map<String, Object?>> _getNativeFilePreview(
    Map<String, Object?> args,
  ) async {
    final filePath = _requireNonEmptyString(args, 'path');
    final session = _requireNonEmptyString(args, 'session');
    final rawName = args['name'];
    final fileName = (rawName is String && rawName.trim().isNotEmpty)
        ? rawName.trim()
        : p.posix.basename(filePath);

    _activeLoads[session] = (_activeLoads[session] ?? 0) + 1;
    final generation = _bumpSessionGeneration(session);
    final cancelToken = CancelToken();
    _sessionCancelTokens[session] = cancelToken;

    try {
      await _releaseSessionFile(session);

      final kind = classifyFileKind(fileName);
      if (cancelToken.isCancelled || _sessionGenerations[session] != generation) {
        return _stalePreviewPayload(kind: kind, fileName: fileName);
      }

      final service = previewServiceFactory?.call() ?? FilePreviewService();

      if (_binaryPreviewKinds.contains(kind)) {
        final releaser =
            tempFileReleaser ?? FilePreviewCacheManager().releaseViewerFile;
        final allocator = tempFilePathAllocator ??
            FilePreviewCacheManager().allocateViewerFilePath;
        final targetPath = await allocator(fileName);
        if (targetPath.isEmpty) {
          throw StateError('Failed to allocate preview temp file: $fileName');
        }

        // 在路径分配等待期间若会话已被释放或新请求覆盖，直接放弃下载并清理路径。
        if (cancelToken.isCancelled ||
            _sessionGenerations[session] != generation) {
          await releaser(targetPath);
          return _stalePreviewPayload(kind: kind, fileName: fileName);
        }

        final int size;
        try {
          size = await service.downloadFileToPath(
            filePath,
            targetPath,
            cancelToken: cancelToken,
          );
        } catch (_) {
          await releaser(targetPath);
          rethrow;
        }

        if (cancelToken.isCancelled ||
            _sessionGenerations[session] != generation) {
          await releaser(targetPath);
          return _stalePreviewPayload(
            kind: kind,
            fileName: fileName,
            size: size,
          );
        }
        final previousPath = _sessionFiles[session];
        _sessionFiles[session] = targetPath;
        if (previousPath != null &&
            previousPath.isNotEmpty &&
            previousPath != targetPath) {
          await releaser(previousPath);
        }
        return <String, Object?>{
          'kind': kind,
          'localPath': targetPath,
          'fileName': fileName,
          'size': size,
          'content': '',
        };
      }

      final text = await service.getFileContent(filePath);
      if (text.contains('\u0000')) {
        return <String, Object?>{
          'kind': 'binary',
          'localPath': null,
          'fileName': fileName,
          'size': text.length,
          'content': '',
        };
      }
      return <String, Object?>{
        'kind': kind,
        'localPath': null,
        'fileName': fileName,
        'size': text.length,
        'content': text,
      };
    } finally {
      if (identical(_sessionCancelTokens[session], cancelToken)) {
        _sessionCancelTokens.remove(session);
      }
      final remaining = (_activeLoads[session] ?? 1) - 1;
      if (remaining <= 0) {
        _activeLoads.remove(session);
        if (!_sessionFiles.containsKey(session)) {
          _sessionGenerations.remove(session);
        }
      } else {
        _activeLoads[session] = remaining;
      }
    }
  }

  static Map<String, Object?> _stalePreviewPayload({
    required String kind,
    required String fileName,
    int size = 0,
  }) {
    return <String, Object?>{
      'kind': kind,
      'localPath': null,
      'fileName': fileName,
      'size': size,
      'content': '',
    };
  }

  static Future<Map<String, Object?>> _releaseNativeFilePreview(
    Map<String, Object?> args,
  ) async {
    final session = args['session'];
    if (session is String && session.isNotEmpty) {
      final existingToken = _sessionCancelTokens.remove(session);
      if (existingToken != null && !existingToken.isCancelled) {
        existingToken.cancel('Preview session released');
      }
      if ((_activeLoads[session] ?? 0) > 0) {
        _sessionGenerations[session] = (_sessionGenerations[session] ?? 0) + 1;
      } else {
        _sessionGenerations.remove(session);
      }
      await _releaseSessionFile(session);
    }
    return <String, Object?>{'success': true};
  }

  static Future<void> _releaseSessionFile(String session) async {
    final localPath = _sessionFiles.remove(session);
    if (localPath == null || localPath.isEmpty) {
      return;
    }
    final releaser =
        tempFileReleaser ?? FilePreviewCacheManager().releaseViewerFile;
    await releaser(localPath);
  }

  static Map<String, Object?> _asMap(dynamic arguments) {
    if (arguments is Map<String, Object?>) return arguments;
    if (arguments is Map) return Map<String, Object?>.from(arguments);
    return const <String, Object?>{};
  }

  static String _requireNonEmptyString(Map<String, Object?> args, String key) {
    final value = args[key];
    if (value is! String || value.trim().isEmpty) {
      throw ArgumentError.value(value, key, '$key must be a non-empty string');
    }
    return value;
  }
}
