import 'storage_transparency_service.dart';

Future<StorageDirectoryStats> inspectDiagnosticLogsDirectory() async =>
    const StorageDirectoryStats(
      path: 'IndexedDB://onepanel_web_logs',
      fileCount: 0,
      totalBytes: 0,
    );

Future<StorageDirectoryStats> inspectTempAndExportDirectory() async =>
    const StorageDirectoryStats(
      path: 'browser://memory-cache',
      fileCount: 0,
      totalBytes: 0,
    );

Future<int> clearTempAndExportDirectories() async => 0;
