import 'package:onepanel_client/core/storage/preferences_store.dart';
import 'log_level.dart';

class LogPreferencesService {
  static const String _minLogLevelKey = 'logger_min_level';

  Future<AppLogLevel> loadMinLogLevel() async {
    final prefs = await PreferencesStore.load();
    return AppLogLevel.fromStorage(prefs.getString(_minLogLevelKey));
  }

  Future<void> saveMinLogLevel(AppLogLevel level) async {
    final prefs = await PreferencesStore.load();
    await prefs.setString(_minLogLevelKey, level.storageValue);
  }
}
