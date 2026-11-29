import 'package:shared_preferences/shared_preferences.dart';

/// `SharedPreferences` 的统一访问入口。
///
/// 业务模块通过本入口读取平台偏好存储，守卫脚本禁止其他文件直接调用
/// `SharedPreferences.getInstance()`，便于后续统一替换存储实现与初始化时机。
abstract final class PreferencesStore {
  const PreferencesStore._();

  static Future<SharedPreferences> load() => SharedPreferences.getInstance();
}
