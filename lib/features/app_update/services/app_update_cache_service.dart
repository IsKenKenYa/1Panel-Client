import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:path_provider/path_provider.dart';

/// 管理更新安装包的下载目录，Web 平台不保存文件。
class AppUpdateCacheService {
  static const String _directoryName = 'updates';

  Future<Directory?> updatesDirectory({bool create = true}) async {
    if (kIsWeb) {
      return null;
    }
    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/$_directoryName');
    if (create && !directory.existsSync()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<String?> downloadPath({
    required String tag,
    required String assetName,
    bool create = true,
  }) async {
    final directory = await updatesDirectory(create: create);
    if (directory == null) {
      return null;
    }
    final safeTag = _safeSegment(tag);
    final safeAsset = _safeSegment(assetName);
    final target = Directory('${directory.path}/$safeTag');
    if (create && !target.existsSync()) {
      await target.create(recursive: true);
    }
    return '${target.path}/$safeAsset';
  }

  Future<int> totalSize() async {
    final directory = await updatesDirectory(create: false);
    if (directory == null || !directory.existsSync()) {
      return 0;
    }
    var total = 0;
    for (final entity in directory.listSync(recursive: true)) {
      if (entity is File) {
        total += entity.lengthSync();
      }
    }
    return total;
  }

  Future<void> clear() async {
    final directory = await updatesDirectory(create: false);
    if (directory == null || !directory.existsSync()) {
      return;
    }
    await directory.delete(recursive: true);
  }

  Future<void> cleanupStaleDownloads({
    Duration maxAge = const Duration(days: 7),
  }) async {
    final directory = await updatesDirectory(create: false);
    if (directory == null || !directory.existsSync()) {
      return;
    }
    final now = DateTime.now();
    for (final entity in directory.listSync(recursive: true)) {
      if (entity is! File && entity is! Directory) {
        continue;
      }
      final stat = entity.statSync();
      if (now.difference(stat.modified) <= maxAge) {
        continue;
      }
      try {
        await entity.delete(recursive: true);
      } catch (error, stackTrace) {
        appLogger.wWithPackage(
          'features.app_update.cache',
          '清理旧更新文件失败',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }

  String _safeSegment(String value) {
    return value.replaceAll(RegExp(r'[^0-9A-Za-z._+-]'), '_');
  }
}
