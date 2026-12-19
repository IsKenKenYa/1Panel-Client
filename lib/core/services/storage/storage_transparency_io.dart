import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../app_update/app_update_cache_service.dart';
import '../cache/app_icon_cache.dart';
import '../logger/log_file_manager_service.dart';
import '../logger/log_sanitizer.dart';

class StorageDirectoryStats {
  const StorageDirectoryStats({
    required this.path,
    required this.fileCount,
    required this.totalBytes,
  });

  final String path;
  final int fileCount;
  final int totalBytes;
}

Future<StorageDirectoryStats> _measureDirectory(Directory dir) async {
  final sanitizedPath = LogSanitizer.mask(dir.path);
  if (!await dir.exists()) {
    return StorageDirectoryStats(
      path: sanitizedPath,
      fileCount: 0,
      totalBytes: 0,
    );
  }
  var files = 0;
  var bytes = 0;
  await for (final entity in dir.list(recursive: true, followLinks: false)) {
    if (entity is File) {
      files++;
      bytes += await entity.length();
    }
  }
  return StorageDirectoryStats(
    path: sanitizedPath,
    fileCount: files,
    totalBytes: bytes,
  );
}

Future<StorageDirectoryStats> inspectDiagnosticLogsDirectory() async {
  final dir = await LogFileManagerService().getLogDirectory();
  return _measureDirectory(dir);
}

Future<StorageDirectoryStats> inspectTempAndExportDirectory() async {
  final tempBase = await getTemporaryDirectory();
  final supportBase = await getApplicationSupportDirectory();
  final dirs = <Directory>[
    Directory(p.join(tempBase.path, 'kenpanel_preview_viewer')),
    Directory(p.join(supportBase.path, 'kenpanel_app_icons')),
    Directory(p.join(supportBase.path, 'updates')),
  ];

  var totalFiles = 0;
  var totalBytes = 0;
  for (final dir in dirs) {
    final stats = await _measureDirectory(dir);
    totalFiles += stats.fileCount;
    totalBytes += stats.totalBytes;
  }
  return StorageDirectoryStats(
    path: LogSanitizer.mask(p.join(tempBase.path, 'kenpanel_preview_viewer')),
    fileCount: totalFiles,
    totalBytes: totalBytes,
  );
}

Future<int> clearTempAndExportDirectories() async {
  final before = await inspectTempAndExportDirectory();
  final tempBase = await getTemporaryDirectory();
  final viewerDir = Directory(p.join(tempBase.path, 'kenpanel_preview_viewer'));
  if (await viewerDir.exists()) {
    await viewerDir.delete(recursive: true);
  }
  await AppUpdateCacheService().clear();
  await AppIconCache.clear();
  return before.totalBytes;
}
