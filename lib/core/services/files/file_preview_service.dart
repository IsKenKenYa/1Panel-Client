import 'dart:convert';
import 'dart:io' hide HttpException;

import 'package:dio/dio.dart';

import '../../../api/v2/file_v2.dart';
import '../../../core/network/api_client_manager.dart';
import '../../../core/network/network_exceptions.dart';
import '../../../core/services/logger/logger_service.dart';
import '../../../core/services/transfer/one_panel_download_source.dart';
import '../../../data/models/file_models.dart';
import '../../../data/repositories/files_repository.dart';

class FilePreviewService {
  FilePreviewService({FilesRepository? repository})
      : _repository = repository ?? FilesRepository();

  final FilesRepository _repository;
  FileV2Api? _previewApi;
  late final String cacheConnectionId;

  Future<FileV2Api> _api() async {
    return _previewApi ?? await _repository.getApi();
  }

  Future<void> ensureServer() async {
    if (_previewApi != null) return;
    final server = await _repository.getCurrentServer() ??
        (throw const NetworkConnectionException('未配置服务器连接'));
    if (_previewApi != null) return;
    _previewApi = _repository.getApiForConfig(server);
    cacheConnectionId = server.revision.isEmpty ? server.id : server.revision;
  }

  Future<String> getFileContent(String path) async {
    final api = await _api();
    final response = await api.getFileContent(path);
    return response.data ?? '';
  }

  Future<String> previewFile(
    String path, {
    int? line,
    int? limit,
  }) async {
    final api = await _api();
    final response = await api.previewFile(
      FilePreviewRequest(path: path, line: line, limit: limit),
    );
    return response.data ?? '';
  }

  Future<void> saveFile(
    String path,
    String content, {
    String? encoding,
    bool? createDir,
  }) async {
    final api = await _api();
    await api.saveFile(
      FileSave(
        path: path,
        content: content,
        encoding: encoding,
        createDir: createDir,
      ),
    );
  }

  Future<String> readFile(
    String path, {
    int? offset,
    int? length,
    String? encoding,
  }) async {
    final api = await _api();
    final response = await api.readFile(
      FileRead(path: path, offset: offset, length: length, encoding: encoding),
    );
    return response.data ?? '';
  }

  Future<List<int>> downloadFileBytes(String path) async {
    final api = await _api();
    final response = await api.downloadFile(path);
    return response.data ?? const <int>[];
  }

  static const int _maxJsonErrorInspectBytes = 64 * 1024;

  /// 将远程媒体文件以流式直接写入本地临时路径，避免全量驻留内存。
  Future<int> downloadFileToPath(
    String path,
    String savePath, {
    CancelToken? cancelToken,
  }) async {
    final server = await _repository.getCurrentServer() ??
        (throw const NetworkConnectionException('未配置服务器连接'));
    final downloadUrl = OnePanelDownloadSource.urlFor(server, path);
    final client = ApiClientManager.instance.getClientForConfig(server);
    final response = await client.download(
      downloadUrl.toString(),
      savePath,
      cancelToken: cancelToken,
    );
    final file = File(savePath);
    final statusCode = response.statusCode;
    if (statusCode != null && statusCode >= 400) {
      await _deleteFileQuietly(file);
      throw HttpException(
        '下载文件失败（HTTP $statusCode）',
        statusCode: statusCode,
      );
    }
    final contentType =
        response.headers.value(Headers.contentTypeHeader)?.toLowerCase() ?? '';
    final contentDisposition =
        response.headers.value('content-disposition')?.trim() ?? '';
    final fileSize = await file.length();
    // 1Panel 文件下载出错时经 helper.ErrorWithDetail 以 HTTP 200 返回无 Content-Disposition 的 JSON 错误体。
    if (contentType.contains('application/json') &&
        contentDisposition.isEmpty &&
        fileSize > 0 &&
        fileSize <= _maxJsonErrorInspectBytes) {
      final jsonError = await _tryExtractJsonErrorEnvelope(file);
      if (jsonError != null) {
        await _deleteFileQuietly(file);
        throw HttpException(
          jsonError.message,
          statusCode: jsonError.code,
        );
      }
    }
    return fileSize;
  }

  Future<({int code, String message})?> _tryExtractJsonErrorEnvelope(
    File file,
  ) async {
    try {
      final rawText = await file.readAsString();
      final decoded = jsonDecode(rawText);
      if (decoded is! Map<String, dynamic>) return null;
      final code = (decoded['code'] as num?)?.toInt();
      if (code == null || code == 200) return null;
      final rawMessage =
          (decoded['message'] ?? decoded['error'] ?? '').toString().trim();
      final message = rawMessage.isNotEmpty
          ? rawMessage
          : '下载文件失败（错误码 $code）';
      return (code: code, message: message);
    } on FormatException catch (error) {
      appLogger.dWithPackage(
        'core.services.file_preview',
        '预览下载文件非 JSON 错误信封，按普通文件继续处理',
        error: error,
      );
      return null;
    } on FileSystemException catch (error) {
      appLogger.dWithPackage(
        'core.services.file_preview',
        '读取预览文件检查错误信封失败',
        error: error,
      );
      return null;
    }
  }

  Future<void> _deleteFileQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException catch (error) {
      appLogger.wWithPackage(
        'core.services.file_preview',
        '清理无效预览临时文件失败',
        error: error,
      );
    }
  }
}
