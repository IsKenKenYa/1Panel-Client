import 'package:flutter/foundation.dart';
import 'package:kenpanel_cache/read_query_cache.dart';

import '../../config/api_config.dart';
import '../../config/logger_config.dart';
import '../../storage/preferences_store.dart';
import '../cache/file_preview_cache_manager.dart';
import '../logger/diagnostic_center.dart';
import '../logger/log_file_manager_service.dart';
import 'storage_transparency_stub.dart'
    if (dart.library.io) 'storage_transparency_io.dart' as platform_storage;

/// 单个目录扫描统计。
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

/// 单个本地数据分区的透明化快照。
class StoragePartitionSnapshot {
  const StoragePartitionSnapshot({
    required this.id,
    required this.path,
    required this.fileCount,
    required this.totalBytes,
    required this.clearable,
    required this.exportable,
    required this.encrypted,
    required this.includedInDiagnosticBundle,
    required this.details,
  });

  final String id;
  final String path;
  final int fileCount;
  final int totalBytes;
  final bool clearable;
  final bool exportable;
  final bool encrypted;
  final bool includedInDiagnosticBundle;
  final Map<String, Object?> details;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'path': path,
        'fileCount': fileCount,
        'totalBytes': totalBytes,
        'clearable': clearable,
        'exportable': exportable,
        'encrypted': encrypted,
        'includedInDiagnosticBundle': includedInDiagnosticBundle,
        'details': details,
      };
}

/// 五大本地数据分区的完整透明化汇总。
class StorageTransparencySummary {
  const StorageTransparencySummary({
    required this.partitions,
    required this.totalBytes,
    required this.isWeb,
    required this.generatedAt,
  });

  final List<StoragePartitionSnapshot> partitions;
  final int totalBytes;
  final bool isWeb;
  final DateTime generatedAt;

  StoragePartitionSnapshot? partitionById(String id) {
    for (final partition in partitions) {
      if (partition.id == id) return partition;
    }
    return null;
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'partitions':
            partitions.map((item) => item.toJson()).toList(growable: false),
        'totalBytes': totalBytes,
        'isWeb': isWeb,
        'generatedAt': generatedAt.toIso8601String(),
      };
}

/// 透明化存储与缓存治理服务。
///
/// 统一统计并管理五大本地分区：
/// 1. `credentialVault`：加密凭据保险库（仅统计服务器数量，绝不导出）
/// 2. `memoryQueryCache`：内存查询缓存（实时命中率、条目数、并发合并与淘汰）
/// 3. `diagnosticLogs`：诊断日志文件（脱敏目录、文件数、字节数、保留策略）
/// 4. `tempAndExportCache`：临时与导出缓存（更新包/图标/预览临时文件）
/// 5. `localPreferencesAndDirectory`：本地偏好与服务器目录（明确不进入诊断包）
class StorageTransparencyService {
  StorageTransparencyService({
    ReadQueryCache? queryCache,
    LogFileManagerService? logFileManager,
    FilePreviewCacheManager? previewCacheManager,
    DiagnosticCenter? diagnosticCenter,
  })  : _queryCache = queryCache ?? ReadQueryCache.instance,
        _logFileManager = logFileManager ?? LogFileManagerService(),
        _previewCacheManager = previewCacheManager ?? FilePreviewCacheManager(),
        _diagnosticCenter = diagnosticCenter ?? DiagnosticCenter.instance;

  static final StorageTransparencyService instance =
      StorageTransparencyService();

  final ReadQueryCache _queryCache;
  final LogFileManagerService _logFileManager;
  final FilePreviewCacheManager _previewCacheManager;
  final DiagnosticCenter _diagnosticCenter;

  Future<StorageTransparencySummary> snapshot() async {
    final directory = await ApiConfigManager.getServerDirectory();
    final serverCount = directory.servers.length;
    final prefs = await PreferencesStore.load();
    final prefKeyCount = prefs.getKeys().length;

    final queryStats = _queryCache.snapshotStats();
    final previewStats = _previewCacheManager.getMemoryCacheStats();
    final previewBytes = (previewStats['currentSizeBytes'] as num?)?.toInt() ?? 0;

    final logStats = await platform_storage.inspectDiagnosticLogsDirectory();
    final tempStats = await platform_storage.inspectTempAndExportDirectory();

    final partitions = <StoragePartitionSnapshot>[
      StoragePartitionSnapshot(
        id: 'credentialVault',
        path: kIsWeb ? 'IndexedDB (AES-GCM encrypted)' : 'Platform Secure Vault',
        fileCount: serverCount,
        totalBytes: 0,
        clearable: false,
        exportable: false,
        encrypted: true,
        includedInDiagnosticBundle: false,
        details: <String, Object?>{
          'configuredServerCount': serverCount,
          'neverExported': true,
        },
      ),
      StoragePartitionSnapshot(
        id: 'memoryQueryCache',
        path: 'RAM (in-process LRU)',
        fileCount: queryStats.entries,
        totalBytes: previewBytes,
        clearable: true,
        exportable: false,
        encrypted: false,
        includedInDiagnosticBundle: false,
        details: <String, Object?>{
          'hits': queryStats.hits,
          'misses': queryStats.misses,
          'coalesced': queryStats.coalesced,
          'evictions': queryStats.evictions,
          'entries': queryStats.entries,
          'inflight': queryStats.inflight,
          'maxEntries': queryStats.maxEntries,
          'totalRequests': queryStats.totalRequests,
          'hitRate': queryStats.hitRate,
          'previewMemoryBytes': previewBytes,
          'previewMemoryItems':
              (previewStats['itemCount'] as num?)?.toInt() ?? 0,
        },
      ),
      StoragePartitionSnapshot(
        id: 'diagnosticLogs',
        path: logStats.path,
        fileCount: logStats.fileCount,
        totalBytes: logStats.totalBytes,
        clearable: true,
        exportable: true,
        encrypted: false,
        includedInDiagnosticBundle: true,
        details: <String, Object?>{
          'retentionDays': LoggerConfig.logRetentionDays,
          'maxFiles': LoggerConfig.maxLogFiles,
          'maxFileSizeBytes': LoggerConfig.maxLogFileSize,
          'errorCount': _diagnosticCenter.errors.length,
          'breadcrumbCount': _diagnosticCenter.breadcrumbs.length,
        },
      ),
      StoragePartitionSnapshot(
        id: 'tempAndExportCache',
        path: tempStats.path,
        fileCount: tempStats.fileCount,
        totalBytes: tempStats.totalBytes,
        clearable: true,
        exportable: false,
        encrypted: false,
        includedInDiagnosticBundle: false,
        details: <String, Object?>{
          'includes': const <String>[
            'updates',
            'kenpanel_preview_viewer',
            'kenpanel_app_icons',
          ],
        },
      ),
      StoragePartitionSnapshot(
        id: 'localPreferencesAndDirectory',
        path: kIsWeb ? 'localStorage / PreferencesStore' : 'SharedPreferences',
        fileCount: prefKeyCount,
        totalBytes: 0,
        clearable: false,
        exportable: false,
        encrypted: false,
        includedInDiagnosticBundle: false,
        details: <String, Object?>{
          'preferenceKeyCount': prefKeyCount,
          'serverDirectoryCount': serverCount,
        },
      ),
    ];

    final totalBytes = partitions.fold<int>(
      0,
      (sum, partition) => sum + partition.totalBytes,
    );
    return StorageTransparencySummary(
      partitions: List<StoragePartitionSnapshot>.unmodifiable(partitions),
      totalBytes: totalBytes,
      isWeb: kIsWeb,
      generatedAt: DateTime.now(),
    );
  }

  ReadQueryCacheStats clearMemoryQueryCache({bool resetStats = false}) {
    _queryCache.clear();
    if (resetStats) {
      _queryCache.resetStats();
    }
    return _queryCache.snapshotStats();
  }

  Future<void> clearDiagnosticLogs({bool clearMemoryRing = false}) async {
    await _logFileManager.clearLogs();
    if (clearMemoryRing) {
      _diagnosticCenter.clear();
    }
  }

  Future<int> clearTempCache() async {
    return platform_storage.clearTempAndExportDirectories();
  }
}
