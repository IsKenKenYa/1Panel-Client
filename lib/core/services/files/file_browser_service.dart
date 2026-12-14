import 'dart:io';

import '../../../core/config/api_config.dart';
import 'package:dio/dio.dart' show MultipartFile;
import 'package:onepanel_client/data/models/paged_query.dart';
import '../../../data/models/file_models.dart';
import '../../../data/repositories/files_repository.dart';
import 'file_transfer_service.dart';

class FileBrowserService {
  FileBrowserService({FilesRepository? repository})
      : _repository = repository ?? FilesRepository();

  final FilesRepository _repository;

  Future<ApiConfig?> getCurrentServer() => _repository.getCurrentServer();

  void clearCache() => _repository.clearCache();

  Future<FileSearchResponse> searchFiles({
    required String path,
    String? search,
    int page = 1,
    int pageSize = PagedQuery.listPageSize,
    bool? expand,
    String? sortBy,
    String? sortOrder,
  }) async {
    final api = await _repository.getApi();
    final response = await api.searchFiles(
      FileSearch(
        path: path,
        search: search,
        page: page,
        pageSize: pageSize,
        expand: expand,
        sortBy: sortBy,
        sortOrder: sortOrder,
      ),
    );
    return response.data ?? const FileSearchResponse(items: [], total: 0);
  }

  Future<List<FileInfo>> getFiles({
    required String path,
    String? search,
    int page = 1,
    int pageSize = PagedQuery.listPageSize,
    bool expand = true,
    String? sortBy,
    String? sortOrder,
    bool? showHidden,
  }) async {
    final api = await _repository.getApi();
    final response = await api.getFiles(
      FileSearch(
        path: path,
        search: search,
        page: page,
        pageSize: pageSize,
        expand: expand,
        sortBy: sortBy,
        sortOrder: sortOrder,
        showHidden: showHidden,
      ),
    );
    return response.data ?? const <FileInfo>[];
  }

  Future<void> createDirectory(String path) async {
    final api = await _repository.getApi();
    await api.createDirectory(FileCreate(path: path, isDir: true));
  }

  Future<void> createFile(String path, {String? content}) async {
    final api = await _repository.getApi();
    await api
        .createFile(FileCreate(path: path, content: content, isDir: false));
  }

  Future<void> deleteFiles(
    List<String> paths, {
    bool? force,
    bool? isDir,
  }) async {
    final api = await _repository.getApi();
    if (paths.length == 1) {
      await api.deleteFile(
        FileDelete(path: paths.first, isDir: isDir, forceDelete: force),
      );
      return;
    }
    await api.deleteFiles(FileBatchDelete(paths: paths, isDir: isDir));
  }

  Future<void> renameFile(String oldPath, String newPath) async {
    final api = await _repository.getApi();
    await api.renameFile(FileRename(oldPath: oldPath, newPath: newPath));
  }

  Future<void> moveFiles(
    List<String> paths,
    String targetPath, {
    String? type,
  }) async {
    final api = await _repository.getApi();
    await api.moveFiles(
      FileMove(paths: paths, targetPath: targetPath, type: type ?? 'cut'),
    );
  }

  Future<void> copyFiles(
    List<String> paths,
    String targetPath, {
    String? newName,
  }) async {
    final api = await _repository.getApi();
    for (final sourcePath in paths) {
      final normalizedSourcePath =
          sourcePath.endsWith('/') && sourcePath.length > 1
              ? sourcePath.substring(0, sourcePath.length - 1)
              : sourcePath;
      final separatorIndex = normalizedSourcePath.lastIndexOf('/');
      final sourceDir = separatorIndex > 0
          ? normalizedSourcePath.substring(0, separatorIndex)
          : '';
      final sourceName = separatorIndex >= 0
          ? normalizedSourcePath.substring(separatorIndex + 1)
          : normalizedSourcePath;

      // When copying to the same directory, auto-rename to avoid overwriting
      // the source file (e.g. "file.txt" -> "file (1).txt").
      var nextName = newName;
      if (sourceDir == targetPath && nextName == null) {
        nextName = _generateCopyName(sourceName);
      }

      await api.moveFiles(
        FileMove(
          paths: <String>[sourcePath],
          targetPath: targetPath,
          type: 'copy',
          name: nextName,
        ),
      );
    }
  }

  Future<String> getFileContent(String path) async {
    final api = await _repository.getApi();
    final response = await api.getFileContent(path);
    return response.data ?? '';
  }

  Future<void> updateFileContent(String path, String content) async {
    final api = await _repository.getApi();
    await api.updateFileContent(FileContent(path: path, content: content));
  }

  Future<void> compressFiles({
    required List<String> files,
    required String dst,
    required String name,
    required String type,
    String? secret,
    String? taskId,
  }) async {
    final api = await _repository.getApi();
    await api.compressFiles(
      FileCompress(
        files: files,
        dst: dst,
        name: name,
        type: type,
        secret: secret,
        taskID: taskId,
      ),
    );
  }

  Future<void> stopCompress(String taskId) async {
    final api = await _repository.getApi();
    await api.stopCompress(taskId: taskId);
  }

  Future<void> extractFile({
    required String path,
    required String dst,
    required String type,
    String? secret,
    String? taskId,
  }) async {
    final api = await _repository.getApi();
    await api.decompressFile(
      FileExtract(
        path: path,
        dst: dst,
        type: type,
        secret: secret,
        taskID: taskId,
      ),
    );
  }

  Future<void> stopDecompress(String taskId) async {
    final api = await _repository.getApi();
    await api.stopDecompress(taskId: taskId);
  }

  Future<void> changeFileMode(String path, int mode, {bool? sub}) async {
    final api = await _repository.getApi();
    await api.updateFileMode(FileModeChange(path: path, mode: mode, sub: sub));
  }

  Future<void> changeFileOwner(
    String path,
    String user,
    String group, {
    bool? sub,
  }) async {
    final api = await _repository.getApi();
    await api.updateFileOwner(
      FileOwnerChange(path: path, user: user, group: group, sub: sub),
    );
  }

  Future<void> batchChangeFileRole({
    required List<String> paths,
    int? mode,
    String? user,
    String? group,
    bool? sub,
  }) async {
    final api = await _repository.getApi();
    await api.batchChangeFileRole(
      FileBatchRoleRequest(
        paths: paths,
        mode: mode,
        user: user,
        group: group,
        sub: sub,
      ),
    );
  }

  Future<FileCheckResult> checkFile(String path) async {
    final api = await _repository.getApi();
    final response = await api.checkFile(FileCheck(path: path));
    return response.data ??
        const FileCheckResult(
          exists: false,
          readable: false,
          writable: false,
          isDirectory: false,
          isFile: false,
        );
  }

  Future<FileTree> getFileTree({
    required String path,
    int? maxDepth,
    bool? includeFiles,
    bool? includeHidden,
  }) async {
    final api = await _repository.getApi();
    final response = await api.getFileTree(
      FileTreeRequest(
        path: path,
        maxDepth: maxDepth,
        includeFiles: includeFiles,
        includeHidden: includeHidden,
      ),
    );
    return response.data ??
        const FileTree(
          path: '',
          name: '',
          type: 'dir',
          size: 0,
          children: <FileTree>[],
          depth: 0,
        );
  }

  Future<FileSizeInfo> getFileSize(String path, {bool? recursive}) async {
    final api = await _repository.getApi();
    final response = await api.getFileSize(
      FileSizeRequest(path: path, recursive: recursive),
    );
    return response.data ??
        const FileSizeInfo(
          totalSize: 0,
          fileCount: 0,
          directoryCount: 0,
        );
  }

  Future<void> favoriteFile(
    String path, {
    String? name,
    String? description,
  }) async {
    final api = await _repository.getApi();
    await api.favoriteFile(
        FileFavorite(path: path, name: name, description: description));
  }

  Future<void> unfavoriteFile(String path) async {
    final api = await _repository.getApi();
    await api.unfavoriteFile(FileUnfavorite(path: path));
  }

  Future<List<FileInfo>> searchFavoriteFiles({
    required String path,
    int page = 1,
    int pageSize = PagedQuery.listPageSize,
  }) async {
    final api = await _repository.getApi();
    final response = await api.searchFavoriteFiles(
      FileSearch(path: path, page: page, pageSize: pageSize),
    );
    return response.data ?? const <FileInfo>[];
  }

  Future<FileDepthSizeInfo> getDepthSize(List<String> paths) async {
    final api = await _repository.getApi();
    final response = await api.getDepthSize(FileDepthSizeRequest(paths: paths));
    return response.data ??
        const FileDepthSizeInfo(sizes: <String, int>{}, totalSize: 0);
  }

  Future<List<FileMountInfo>> getMountInfo() async {
    final api = await _repository.getApi();
    final response = await api.getMountInfo();
    return response.data ?? const <FileMountInfo>[];
  }

  Future<void> createFileLink({
    required String sourcePath,
    required String linkPath,
    required String linkType,
    bool? overwrite,
  }) async {
    final api = await _repository.getApi();
    await api.createFileLink(
      FileLinkCreate(
        sourcePath: sourcePath,
        linkPath: linkPath,
        linkType: linkType,
        overwrite: overwrite,
      ),
    );
  }

  Future<FileUserGroupResponse> getUserGroup() async {
    final api = await _repository.getApi();
    final response = await api.getUserGroup();
    return response.data ??
        const FileUserGroupResponse(
          users: <FileUserGroup>[],
          groups: <String>[],
        );
  }

  Future<FileBatchCheckResult> batchCheckFiles(List<String> paths) async {
    final api = await _repository.getApi();
    final response =
        await api.batchCheckFiles(FileBatchCheckRequest(paths: paths));
    return response.data ??
        const FileBatchCheckResult(results: <String, FileCheckResult>{});
  }

  Future<void> saveFile(
    String path,
    String content, {
    String? encoding,
    bool? createDir,
  }) async {
    final api = await _repository.getApi();
    await api.saveFile(
      FileSave(
        path: path,
        content: content,
        encoding: encoding,
        createDir: createDir,
      ),
    );
  }

  Future<void> convertFiles({
    required List<FileMediaConvertItem> files,
    required String outputPath,
    bool deleteSource = false,
    String? taskId,
  }) async {
    final api = await _repository.getApi();
    await api.convertFiles(
      FileMediaConvertRequest(
        files: files,
        outputPath: outputPath,
        deleteSource: deleteSource,
        taskID: taskId,
      ),
    );
  }

  Future<List<FileConvertLogEntry>> loadConvertLogs({
    int page = 1,
    int pageSize = 20,
  }) async {
    final api = await _repository.getApi();
    final response = await api.convertFileLog(
      FileConvertLogRequest(page: page, pageSize: pageSize),
    );
    return response.data ?? const <FileConvertLogEntry>[];
  }

  Future<Map<String, String>> getFileRemarks(List<String> paths) async {
    if (paths.isEmpty) {
      return const <String, String>{};
    }

    final api = await _repository.getApi();
    final response =
        await api.batchGetFileRemarks(FileRemarkBatch(paths: paths));
    return response.data?.remarks ?? const <String, String>{};
  }

  Future<void> setFileRemark(String path, String remark) async {
    final api = await _repository.getApi();
    await api.setFileRemark(FileRemarkUpdate(path: path, remark: remark));
  }

  Future<String> readFile(
    String path, {
    int? offset,
    int? length,
    String? encoding,
  }) async {
    final api = await _repository.getApi();
    final response = await api.readFile(
      FileRead(path: path, offset: offset, length: length, encoding: encoding),
    );
    return response.data ?? '';
  }

  Future<void> uploadFile(String path, dynamic file) async {
    final api = await _repository.getApi();
    await api.uploadFile(path, file);
  }

  /// 上传设备本地文件到指定目录。
  ///
  /// 大文件按分片上传，见 [FileTransferService.uploadChunkedLocalFile]。
  Future<void> uploadLocalFile({
    required String dir,
    required String localPath,
    String? fileName,
    void Function(double progress)? onProgress,
    bool Function()? cancelled,
  }) async {
    final api = await _repository.getApi();
    final file = File(localPath);
    if (!await file.exists()) {
      throw FileSystemException('文件不存在', localPath);
    }
    final size = await file.length();
    final resolvedName = fileName ?? localPath.split('/').last;
    if (size <= FileTransferService.chunkSize) {
      await api.uploadFile(
        dir,
        await MultipartFile.fromFile(localPath, filename: resolvedName),
      );
      onProgress?.call(1);
      return;
    }
    await FileTransferService(repository: _repository).uploadChunkedLocalFile(
      localPath: localPath,
      targetPath: dir,
      fileName: resolvedName,
      onProgress: onProgress,
      cancelled: cancelled,
    );
  }

  /// 下载服务器文件内容。
  Future<List<int>> downloadFile(String path) async {
    final api = await _repository.getApi();
    final response = await api.downloadFile(path);
    return response.data ?? const <int>[];
  }

  String _generateCopyName(String originalName) {
    final lastDot = originalName.lastIndexOf('.');
    final hasExtension = lastDot > 0;
    final baseName =
        hasExtension ? originalName.substring(0, lastDot) : originalName;
    final extension = hasExtension ? originalName.substring(lastDot) : '';
    return '$baseName (1)$extension';
  }
}
