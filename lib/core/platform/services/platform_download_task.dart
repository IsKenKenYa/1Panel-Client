/// 下载任务的数据定义。
///
/// 目前只有 HarmonyOS 原生下载器（`OhosDownloadService`）产出这种任务；
/// Android 走 `flutter_downloader` 的 `DownloadTask`，两者在
/// `TransferManagerProvider` 里各自转换后再合并展示。
class PlatformDownloadTask {
  const PlatformDownloadTask({
    required this.id,
    required this.url,
    required this.savedDir,
    this.fileName,
    this.progress = 0,
    this.status = 'unknown',
  });

  final String id;
  final String url;
  final String savedDir;
  final String? fileName;
  final int progress;
  final String status;
}
