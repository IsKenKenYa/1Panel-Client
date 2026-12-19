import {
  FlutterPlugin,
  FlutterPluginBinding,
  Log,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
} from '@ohos/flutter_ohos';
import common from '@ohos.app.ability.common';
import bundleManager from '@ohos.bundle.bundleManager';

const TAG = 'OhosPackageInfoPlugin';
const CHANNEL = 'dev.fluttercommunity.plus/package_info';

export default class OhosPackageInfoPlugin
  implements FlutterPlugin, MethodCallHandler
{
  private channel: MethodChannel | null = null;
  private applicationContext: common.Context | null = null;

  getUniqueClassName(): string {
    return 'OhosPackageInfoPlugin';
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.applicationContext = binding.getApplicationContext() as common.Context;
    this.channel = new MethodChannel(binding.getBinaryMessenger(), CHANNEL);
    this.channel.setMethodCallHandler(this);
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    if (this.channel != null) {
      this.channel.setMethodCallHandler(null);
      this.channel = null;
    }
    this.applicationContext = null;
  }

  private resolveAppName(bundleInfo: bundleManager.BundleInfo): string {
    const appInfo = bundleInfo.appInfo;
    if (this.applicationContext != null && appInfo != null && appInfo.labelId > 0) {
      try {
        const resolved = this.applicationContext.resourceManager.getStringSync(appInfo.labelId);
        if (resolved.length > 0 && !resolved.startsWith('$string:')) {
          return resolved;
        }
      } catch (error) {
        Log.w(TAG, `Failed to resolve app label resource: ${error}`);
      }
    }
    const rawLabel = appInfo?.label ?? '';
    if (rawLabel.length > 0 && !rawLabel.startsWith('$string:')) {
      return rawLabel;
    }
    return 'KenPanel';
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    try {
      if (call.method !== 'getAll') {
        result.notImplemented();
        return;
      }

      const bundleInfo = bundleManager.getBundleInfoForSelfSync(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION,
      );
      result.success({
        appName: this.resolveAppName(bundleInfo),
        packageName: bundleInfo.name ?? '',
        version: bundleInfo.versionName ?? '',
        buildNumber: `${bundleInfo.versionCode ?? ''}`,
        buildSignature: '',
        installerStore: null,
        installTime:
          bundleInfo.installTime != null ? `${bundleInfo.installTime}` : null,
        updateTime:
          bundleInfo.updateTime != null ? `${bundleInfo.updateTime}` : null,
      });
    } catch (error) {
      Log.e(TAG, `Failed to handle ${call.method}`, error);
      result.error('package_info_error', `${error}`, null);
    }
  }
}
