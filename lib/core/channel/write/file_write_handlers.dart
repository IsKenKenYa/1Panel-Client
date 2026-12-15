import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart' show MultipartFile;
import 'package:mime/mime.dart';
import 'package:onepanel_client/core/platform/services/platform_file_service.dart';

import '../../../data/repositories/files_repository.dart';
import 'package:onepanel_client/core/services/files/file_browser_service.dart';
import '../../config/api_constants.dart';
import '../../network/api_client_manager.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_services.dart';
import 'write_channel_support.dart';

/// 写通道文件域：文件与目录的增删改、设备上传下载、容器内文件写操作、
/// 权限与所有者、内容保存、收藏、压缩解压、移动复制与 Wget 远程下载。
class NativeChannelFileWriteHandlers {
  /// 删除文件或目录。参数：`{path: String, isDir: bool?}`
  static Future<Map<String, dynamic>> deleteFile(dynamic arguments) async {
    try {
      final path = arguments['path'] as String;
      final isDir = arguments['isDir'] as bool?;
      final service = FileBrowserService();
      await service.deleteFiles([path], isDir: isDir);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteFile failed: $e');
      return writeError(e);
    }
  }

  /// 创建目录。参数：`{path: String}`
  static Future<Map<String, dynamic>> createFolder(dynamic arguments) async {
    try {
      final path = arguments['path'] as String;
      final service = FileBrowserService();
      await service.createDirectory(path);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createFolder failed: $e');
      return writeError(e);
    }
  }

  /// 重命名文件或目录。参数：`{oldPath: String, newPath: String}`
  static Future<Map<String, dynamic>> renameFile(dynamic arguments) async {
    try {
      final oldPath = arguments['oldPath'] as String;
      final newPath = arguments['newPath'] as String;
      final service = FileBrowserService();
      await service.renameFile(oldPath, newPath);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'renameFile failed: $e');
      return writeError(e);
    }
  }

  // ── 文件深度（B2）───────────────────────────────────────────────────────
  // 契约单一事实源：docs/development/modules/b2_files_channel_contract.md。
  // 写语义：成功 `{success: true}`，失败 `{success: false, error}`；
  // 必填参数缺失时快速失败，不发出请求。

  /// 从设备选择文件并上传到服务器目录。参数：`{dir: String 目标目录必填}`
  static Future<Map<String, dynamic>> uploadFilesFromDevice(
      dynamic arguments) async {
    try {
      final dir = (arguments['dir'] as String? ?? '').trim();
      if (dir.isEmpty) {
        return {'success': false, 'error': 'dir is required'};
      }
      final paths = await PlatformFileService().pickFiles();
      if (paths.isEmpty) {
        return {'success': false, 'cancelled': true};
      }
      final service = FileBrowserService();
      for (final localPath in paths) {
        await service.uploadLocalFile(dir: dir, localPath: localPath);
      }
      return {'success': true, 'count': paths.length};
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'uploadFilesFromDevice failed: $e');
      return writeError(e);
    }
  }

  /// 从设备选择文件并上传到容器内目录。参数：
  /// `{containerId: String, path: String 容器内目录必填}`。
  /// 用户取消选择时返回 `cancelled`。
  static Future<Map<String, dynamic>> uploadFilesToContainer(
      dynamic arguments) async {
    try {
      final containerId = (arguments['containerId'] as String? ?? '').trim();
      final path = (arguments['path'] as String? ?? '').trim();
      if (containerId.isEmpty || path.isEmpty) {
        return {
          'success': false,
          'error': 'containerId and path are required',
        };
      }
      final localPaths = await PlatformFileService().pickFiles();
      if (localPaths.isEmpty) {
        return {'success': false, 'cancelled': true};
      }
      final service = writeContainerService();
      for (final localPath in localPaths) {
        final file = File(localPath);
        if (!await file.exists()) {
          return {'success': false, 'error': 'Local file not found: $localPath'};
        }
        await service.uploadContainerFile(
          containerId: containerId,
          path: path,
          file: await MultipartFile.fromFile(
            localPath,
            filename: localPath.split('/').last,
          ),
        );
      }
      return {'success': true, 'count': localPaths.length};
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'uploadFilesToContainer failed: $e');
      return writeError(e);
    }
  }

  /// 删除容器内文件。参数：`{containerId: String, paths: [String] 必填}`
  static Future<Map<String, dynamic>> deleteContainerFiles(
      dynamic arguments) async {
    try {
      final containerId = (arguments['containerId'] as String? ?? '').trim();
      final rawPaths = arguments['paths'];
      final paths = rawPaths is List
          ? rawPaths.map((entry) => '$entry'.trim()).where((p) => p.isNotEmpty).toList()
          : const <String>[];
      if (containerId.isEmpty || paths.isEmpty) {
        return {'success': false, 'error': 'containerId and paths are required'};
      }
      await writeContainerService().deleteContainerFiles(
        containerId: containerId,
        paths: paths,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteContainerFiles failed: $e');
      return writeError(e);
    }
  }

  /// 下载服务器文件到设备。参数：`{path: String 文件全路径必填}`
  static Future<Map<String, dynamic>> downloadFileToDevice(
      dynamic arguments) async {
    try {
      final path = (arguments['path'] as String? ?? '').trim();
      if (path.isEmpty) {
        return {'success': false, 'error': 'path is required'};
      }
      final bytes = await FileBrowserService().downloadFile(path);
      if (bytes.isEmpty) {
        return {'success': false, 'error': 'empty file content'};
      }
      final fileName = path.split('/').last;
      final outcome = await PlatformFileService().saveBytesStructured(
        fileName: fileName,
        bytes: Uint8List.fromList(bytes),
        mimeType: lookupMimeType(fileName),
      );
      if (outcome.isCancelled) {
        return {'success': false, 'cancelled': true};
      }
      return {
        'success': true,
        'uri': outcome.uri,
        'fileName': outcome.displayName,
        'privateFallbackUsed': outcome.privateFallbackUsed,
      };
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'downloadFileToDevice failed: $e');
      return writeError(e);
    }
  }

  /// 创建空文件（isDir=false 固定）。参数：`{path: String 全路径必填}`。
  /// POST /files。
  static Future<Map<String, dynamic>> createFileHandler(
      dynamic arguments) async {
    try {
      final path = arguments['path'] as String? ?? '';
      if (path.isEmpty) {
        return {'success': false, 'error': 'path is required'};
      }
      await FileBrowserService().createFile(path);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createFileHandler failed: $e');
      return writeError(e);
    }
  }

  /// 重命名文件/目录。参数：
  /// `{oldName: String 完整旧路径必填, newName: String 完整新路径必填}`。
  /// POST /files/rename。
  static Future<Map<String, dynamic>> renameFileHandler(
      dynamic arguments) async {
    try {
      final oldName = arguments['oldName'] as String? ?? '';
      final newName = arguments['newName'] as String? ?? '';
      if (oldName.isEmpty || newName.isEmpty) {
        return {'success': false, 'error': 'oldName and newName are required'};
      }
      await FileBrowserService().renameFile(oldName, newName);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'renameFileHandler failed: $e');
      return writeError(e);
    }
  }

  /// 移动/复制文件。参数：
  /// `{oldPaths: [String] 必填, newPath: String 目标目录必填,
  ///   type?: 'copy'|'cut'（缺省由 FileMove 默认 'cut'）}`。
  /// POST /files/move。
  static Future<Map<String, dynamic>> moveFilesHandler(
      dynamic arguments) async {
    try {
      final rawPaths = arguments['oldPaths'];
      final oldPaths =
          rawPaths is List ? rawPaths.map((e) => '$e').toList() : <String>[];
      final newPath = arguments['newPath'] as String? ?? '';
      if (oldPaths.isEmpty || newPath.isEmpty) {
        return {'success': false, 'error': 'oldPaths and newPath are required'};
      }
      await FileBrowserService().moveFiles(
        oldPaths,
        newPath,
        type: arguments['type'] as String?,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'moveFilesHandler failed: $e');
      return writeError(e);
    }
  }

  /// 压缩文件。参数：
  /// `{files: [String] 必填, type: String(zip|gz|tar.gz…) 必填,
  ///   dst: String 必填, name: String 必填}`。POST /files/compress。
  static Future<Map<String, dynamic>> compressFilesHandler(
      dynamic arguments) async {
    try {
      final rawFiles = arguments['files'];
      final files =
          rawFiles is List ? rawFiles.map((e) => '$e').toList() : <String>[];
      final dst = arguments['dst'] as String? ?? '';
      final name = arguments['name'] as String? ?? '';
      final type = arguments['type'] as String? ?? '';
      if (files.isEmpty) {
        return {'success': false, 'error': 'files is required'};
      }
      if (dst.isEmpty || name.isEmpty || type.isEmpty) {
        return {'success': false, 'error': 'dst, name and type are required'};
      }
      await FileBrowserService().compressFiles(
        files: files,
        dst: dst,
        name: name,
        type: type,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'compressFilesHandler failed: $e');
      return writeError(e);
    }
  }

  /// 解压文件。参数：
  /// `{path: String 必填, dst: String 必填, type: String 必填}`。
  /// POST /files/decompress。
  static Future<Map<String, dynamic>> decompressFileHandler(
      dynamic arguments) async {
    try {
      final path = arguments['path'] as String? ?? '';
      final dst = arguments['dst'] as String? ?? '';
      final type = arguments['type'] as String? ?? '';
      if (path.isEmpty || dst.isEmpty || type.isEmpty) {
        return {'success': false, 'error': 'path, dst and type are required'};
      }
      await FileBrowserService().extractFile(path: path, dst: dst, type: type);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'decompressFileHandler failed: $e');
      return writeError(e);
    }
  }

  /// 修改文件权限。参数：
  /// `{path: String 必填, mode: int 必填（八进制值的十进制表达，493=0755）}`。
  /// POST /files/mode。mode 为服务端 os.FileMode 的十进制整型，原样透传。
  static Future<Map<String, dynamic>> changeFileModeHandler(
      dynamic arguments) async {
    try {
      final path = arguments['path'] as String? ?? '';
      final mode = int.tryParse('${arguments['mode'] ?? ''}');
      if (path.isEmpty || mode == null) {
        return {'success': false, 'error': 'path and mode are required'};
      }
      await FileBrowserService().changeFileMode(path, mode);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'changeFileModeHandler failed: $e');
      return writeError(e);
    }
  }

  /// 修改文件所有者。参数：
  /// `{path: String 必填, user: String 必填, group: String 必填}`。
  /// POST /files/owner。
  static Future<Map<String, dynamic>> changeFileOwnerHandler(
      dynamic arguments) async {
    try {
      final path = arguments['path'] as String? ?? '';
      final user = arguments['user'] as String? ?? '';
      final group = arguments['group'] as String? ?? '';
      if (path.isEmpty || user.isEmpty || group.isEmpty) {
        return {'success': false, 'error': 'path, user and group are required'};
      }
      await FileBrowserService().changeFileOwner(path, user, group);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'changeFileOwnerHandler failed: $e');
      return writeError(e);
    }
  }

  /// 保存文件内容。参数：
  /// `{path: String 必填, content: String 必填（可为空串，用于清空文件）}`。
  /// POST /files/save。
  static Future<Map<String, dynamic>> saveFileContentHandler(
      dynamic arguments) async {
    try {
      final path = arguments['path'] as String? ?? '';
      final content = arguments['content'] as String?;
      if (path.isEmpty || content == null) {
        return {'success': false, 'error': 'path and content are required'};
      }
      await FileBrowserService().updateFileContent(path, content);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'saveFileContentHandler failed: $e');
      return writeError(e);
    }
  }

  /// 收藏文件/目录。参数：`{path: String 必填}`。POST /files/favorite。
  static Future<Map<String, dynamic>> addFavoriteHandler(
      dynamic arguments) async {
    try {
      final path = arguments['path'] as String? ?? '';
      if (path.isEmpty) {
        return {'success': false, 'error': 'path is required'};
      }
      await FileBrowserService().favoriteFile(path);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'addFavoriteHandler failed: $e');
      return writeError(e);
    }
  }

  /// 取消收藏。参数：`{id: int 必填}`。POST /files/favorite/del。
  /// 契约偏差：FileUnfavorite 模型仅含 path，而 Swagger
  /// request.FavoriteDelete 必填 id（上游前端同语义 `{id}`），
  /// 故按原始键直发，file_v2.dart 不改动。
  static Future<Map<String, dynamic>> removeFavoriteHandler(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/files/favorite/del'),
        data: {'id': id},
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'removeFavoriteHandler failed: $e');
      return writeError(e);
    }
  }

  /// Wget 远程下载。参数：
  /// `{url: String 必填, path: String 目标目录必填, name: String 保存名必填}`。
  /// POST /files/wget。
  static Future<Map<String, dynamic>> wgetDownloadHandler(
      dynamic arguments) async {
    try {
      final url = arguments['url'] as String? ?? '';
      final path = arguments['path'] as String? ?? '';
      final name = arguments['name'] as String? ?? '';
      if (url.isEmpty || path.isEmpty || name.isEmpty) {
        return {'success': false, 'error': 'url, path and name are required'};
      }
      await FilesRepository().wgetDownload(
        url: url,
        path: path,
        name: name,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'wgetDownloadHandler failed: $e');
      return writeError(e);
    }
  }
}
