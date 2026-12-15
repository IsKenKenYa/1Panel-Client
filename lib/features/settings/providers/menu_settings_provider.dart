import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/services/settings/settings_service.dart';

class MenuSettingsProvider extends ChangeNotifier with SafeChangeNotifier {
  MenuSettingsProvider({SettingsService? service})
      : _service = service ?? SettingsService();

  final SettingsService _service;

  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;
  List<String> _menus = const <String>[];

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;
  List<String> get menus => List<String>.unmodifiable(_menus);

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _menus = await _service.getDefaultMenus();
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'features.settings.menu_settings_provider',
        'load menus failed',
        error: error,
        stackTrace: stackTrace,
      );
      _error = ErrorMessageUtils.userFacingMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void addMenu(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty || _menus.contains(normalized)) {
      return;
    }
    _menus = <String>[..._menus, normalized];
    notifyListeners();
  }

  void updateMenu(int index, String value) {
    if (index < 0 || index >= _menus.length) return;
    final normalized = value.trim();
    if (normalized.isEmpty) return;
    final next = List<String>.from(_menus);
    next[index] = normalized;
    _menus = next;
    notifyListeners();
  }

  void deleteMenu(int index) {
    if (index < 0 || index >= _menus.length) return;
    final next = List<String>.from(_menus)..removeAt(index);
    _menus = next;
    notifyListeners();
  }

  /// 接收 onReorderItem 的索引：newIndex 已按移除后的位置调整。
  void reorderMenu(int oldIndex, int newIndex) {
    final next = List<String>.from(_menus);
    final item = next.removeAt(oldIndex);
    next.insert(newIndex, item);
    _menus = next;
    notifyListeners();
  }

  Future<bool> save() async {
    _isSaving = true;
    _error = null;
    notifyListeners();

    try {
      final filtered = _menus
          .map((String item) => item.trim())
          .where((String item) => item.isNotEmpty)
          .toList(growable: false);
      await _service.updateMenuSettings(filtered);
      _menus = filtered;
      return true;
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'features.settings.menu_settings_provider',
        'save menus failed',
        error: error,
        stackTrace: stackTrace,
      );
      _error = ErrorMessageUtils.userFacingMessage(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
