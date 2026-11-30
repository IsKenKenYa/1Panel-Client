import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/data/models/app_update_models.dart';
import 'package:onepanel_client/features/app_update/services/app_update_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 为原生设置页提供只读更新检查，不下载、不安装。
class NativeChannelAppUpdateReadHandlers {
  static Future<Map<String, Object?>> checkAppUpdate(
    dynamic arguments, {
    AppUpdateService? service,
  }) async {
    final packageInfo = await PackageInfo.fromPlatform();
    final resolvedService = service ?? AppUpdateService();
    try {
      final result = await resolvedService.checkForUpdate(
        channel: AppReleaseChannelConfig.current,
        currentVersion: packageInfo.version,
      );
      final release = result.release;
      return <String, Object?>{
        'currentVersion': packageInfo.version,
        'buildNumber': packageInfo.buildNumber,
        'channel': AppReleaseChannelConfig.channelStorageValue,
        'updateAvailable': result.updateAvailable,
        'latestVersion': release?.version?.toString(),
        'tagName': release?.tagName,
        'releaseUrl': release == null
            ? 'https://github.com/IsKenKenYa/1Panel-Client/releases'
            : 'https://github.com/IsKenKenYa/1Panel-Client/releases/tag/${release.tagName}',
        'usedStableFallback': result.usedStableFallback,
      };
    } on AppUpdateException catch (error) {
      return <String, Object?>{
        'currentVersion': packageInfo.version,
        'buildNumber': packageInfo.buildNumber,
        'channel': AppReleaseChannelConfig.channelStorageValue,
        'updateAvailable': false,
        'errorKind': error.kind.name,
        'error': error.message,
      };
    }
  }
}
