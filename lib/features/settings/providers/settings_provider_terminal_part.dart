part of 'settings_provider.dart';

extension SettingsProviderTerminal on SettingsProvider {
  Future<bool> loadTerminalSettings() async {
    try {
      final settings = await _service.getTerminalSettings();
      if (settings == null) throw const FormatException('Missing terminal settings');
      _data = _data.copyWith(terminalSettings: settings);
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _setError('加载终端设置', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> updateTerminalSettings({
    String? lineTheme,
    String? fontSize,
    String? fontFamily,
    String? backgroundColor,
    String? foregroundColor,
    String? cursorStyle,
    String? cursorBlink,
    String? scrollSensitivity,
    String? scrollback,
    String? lineHeight,
    String? letterSpacing,
  }) async {
    try {
      await _service.updateTerminalSettings(
        lineTheme: lineTheme,
        fontSize: fontSize,
        fontFamily: fontFamily,
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        cursorStyle: cursorStyle,
        cursorBlink: cursorBlink,
        scrollSensitivity: scrollSensitivity,
        scrollback: scrollback,
        lineHeight: lineHeight,
        letterSpacing: letterSpacing,
      );
      await loadTerminalSettings();
      return true;
    } catch (e, stackTrace) {
      _setError('更新终端设置', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> loadTerminalAiSetting() async {
    try {
      final setting = await _service.getTerminalAiSetting();
      if (isDisposed) return false;
      _terminalAiEnabled =
          setting?['aiStatus']?.toString().toLowerCase() == 'enable';
      _terminalAiAccountId = setting?['aiAccountId']?.toString();
      _terminalAiPrefix = setting?['aiPrefix']?.toString();
      _terminalAiRiskCommands = setting?['aiRiskCommands']?.toString();
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _setError('加载终端 AI 设置', e, stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> updateTerminalAiSetting({
    required bool enable,
    String? accountId,
    String? prefix,
    String? riskCommands,
  }) async {
    try {
      await _service.updateTerminalAiSetting(
        enable: enable,
        accountId: accountId,
        prefix: prefix,
        riskCommands: riskCommands,
      );
      await loadTerminalAiSetting();
      return true;
    } catch (e, stackTrace) {
      _setError('更新终端 AI 设置', e, stackTrace: stackTrace);
      return false;
    }
  }
}
