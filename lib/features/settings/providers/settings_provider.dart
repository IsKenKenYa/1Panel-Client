import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import '../settings_data.dart';
import 'package:onepanel_client/core/services/settings/settings_service.dart';
import '../../../core/services/logger/logger_service.dart';

part 'settings_provider_files_part.dart';
part 'settings_provider_maintenance_part.dart';
part 'settings_provider_ssh_part.dart';
part 'settings_provider_system_part.dart';
part 'settings_provider_terminal_part.dart';

const String _settingsProviderPackage = 'features.settings.settings_provider';

class SettingsProvider extends ChangeNotifier with SafeChangeNotifier {
  SettingsProvider({
    SettingsService? service,
    this.serverUrl,
  }) : _service = service ?? SettingsService();

  SettingsProvider.forServer(ApiConfig server)
      : this(service: SettingsService.forServer(server), serverUrl: server.url);

  final String? serverUrl;
  SettingsData _data = const SettingsData();
  final SettingsService _service;

  SettingsData get data => _data;
  String? _loadError;
  String? get loadError => _loadError;
  int _loadGeneration = 0;

  bool _fileHistoryLoading = false;
  bool _fileHistoryEnabled = false;
  int? _fileHistoryMaxPerPath;
  int? _fileHistoryDiskQuotaMB;

  bool get fileHistoryLoading => _fileHistoryLoading;
  bool get fileHistoryEnabled => _fileHistoryEnabled;
  int? get fileHistoryMaxPerPath => _fileHistoryMaxPerPath;
  int? get fileHistoryDiskQuotaMB => _fileHistoryDiskQuotaMB;

  bool _terminalAiEnabled = false;
  String? _terminalAiAccountId;
  String? _terminalAiPrefix;
  String? _terminalAiRiskCommands;

  bool get terminalAiEnabled => _terminalAiEnabled;
  String? get terminalAiAccountId => _terminalAiAccountId;
  String? get terminalAiPrefix => _terminalAiPrefix;
  String? get terminalAiRiskCommands => _terminalAiRiskCommands;

  bool _filesAiEnabled = false;
  String? _filesAiAccountId;

  bool get filesAiEnabled => _filesAiEnabled;
  String? get filesAiAccountId => _filesAiAccountId;

  void _setError(
    String action,
    Object error, {
    StackTrace? stackTrace,
  }) {
    appLogger.eWithPackage(
      _settingsProviderPackage,
      '$action failed',
      error: error,
      stackTrace: stackTrace,
    );
    _data = _data.copyWith(
      isLoading: false,
      isRefreshing: false,
      error: '$action失败: ${ErrorMessageUtils.userFacingMessage(error)}',
    );
    notifyListeners();
  }

  /// The server API returns this value as inconsistent types (bool, num,
  /// String, Map, List) across different versions, so every branch must be
  /// handled defensively.
  bool _isSystemSettingsAvailable(dynamic status) {
    if (status == null) {
      return true;
    }
    if (status is bool) {
      return status;
    }
    if (status is num) {
      return status != 0;
    }
    if (status is String) {
      final normalized = status.trim().toLowerCase();
      if (normalized.isEmpty) {
        return true;
      }
      if (normalized == 'false' ||
          normalized == 'disable' ||
          normalized == 'disabled' ||
          normalized == '0' ||
          normalized == 'no') {
        return false;
      }
      if (normalized == 'true' ||
          normalized == 'enable' ||
          normalized == 'enabled' ||
          normalized == '1' ||
          normalized == 'yes') {
        return true;
      }
      return true;
    }
    if (status is Map) {
      final map = status.cast<dynamic, dynamic>();
      for (final key in <String>[
        'available',
        'isAvailable',
        'status',
        'enabled',
        'enable',
        'value',
      ]) {
        if (map.containsKey(key)) {
          return _isSystemSettingsAvailable(map[key]);
        }
      }
      return true;
    }
    if (status is List && status.length == 1) {
      return _isSystemSettingsAvailable(status.first);
    }
    return true;
  }

  Future<void> load() async {
    if (_data.isLoading || _data.isRefreshing) return;
    await loadSystemSettings();
  }

  Future<void> refresh() => load();

  void clearError() {
    _data = _data.copyWith(error: null);
    notifyListeners();
  }
}
