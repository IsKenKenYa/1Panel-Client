import 'dart:io';

/// 测试配置的单一读取入口。
///
/// 优先级：进程环境变量 > 仓库根目录 `.env` > 调用方默认值。
/// test_runner 与 flutter test 内的 TestConfigManager/TestConfig 共用这份解析，
/// 避免“runner 认为没开、测试却认为开了”这类状态分裂。
class TestEnvConfig {
  const TestEnvConfig._();

  static Map<String, String> loadDotEnv({String path = '.env'}) {
    final file = File(path);
    if (!file.existsSync()) {
      return const <String, String>{};
    }
    try {
      return parse(file.readAsStringSync());
    } on FileSystemException {
      return const <String, String>{};
    }
  }

  static Map<String, String> parse(String content) {
    final values = <String, String>{};
    for (var rawLine in content.split('\n')) {
      var line = rawLine.trim();
      if (line.startsWith('export ')) {
        line = line.substring('export '.length).trim();
      }
      if (line.isEmpty || line.startsWith('#')) {
        continue;
      }
      final index = line.indexOf('=');
      if (index <= 0) {
        continue;
      }
      final key = line.substring(0, index).trim();
      var value = line.substring(index + 1).trim();
      if (value.length >= 2 &&
          ((value.startsWith('"') && value.endsWith('"')) ||
              (value.startsWith("'") && value.endsWith("'")))) {
        value = value.substring(1, value.length - 1);
      }
      values[key] = value;
    }
    return values;
  }

  static String? read(String key, Map<String, String> dotEnv) {
    final environmentValue = Platform.environment[key]?.trim();
    if (environmentValue != null && environmentValue.isNotEmpty) {
      return environmentValue;
    }
    final fileValue = dotEnv[key]?.trim();
    if (fileValue == null || fileValue.isEmpty) {
      return null;
    }
    return fileValue;
  }

  static bool readBool(
    String key,
    Map<String, String> dotEnv, {
    bool defaultValue = false,
  }) {
    final value = read(key, dotEnv)?.toLowerCase();
    if (value == null) {
      return defaultValue;
    }
    return value == 'true' || value == '1' || value == 'yes';
  }

  static int readInt(
    String key,
    Map<String, String> dotEnv, {
    int defaultValue = 0,
  }) {
    return int.tryParse(read(key, dotEnv) ?? '') ?? defaultValue;
  }

  /// live 测试统一开关：`RUN_LIVE_API_TESTS` 为准，
  /// `RUN_INTEGRATION_TESTS` 作为旧开关，任一为真即启用。
  static bool liveTestsEnabled(Map<String, String> dotEnv) {
    return readBool('RUN_LIVE_API_TESTS', dotEnv) ||
        readBool('RUN_INTEGRATION_TESTS', dotEnv);
  }

  /// live 测试缺少连接凭据时返回原因，配置完整时返回 null。
  static String? missingLiveCredentials(Map<String, String> dotEnv) {
    final baseUrl = read('PANEL_BASE_URL', dotEnv);
    if (baseUrl == null) {
      return '缺少 PANEL_BASE_URL，无法运行 live 测试';
    }
    final apiKey = read('PANEL_API_KEY', dotEnv);
    if (apiKey == null || apiKey == 'your_api_key_here') {
      return '缺少 PANEL_API_KEY，无法运行 live 测试';
    }
    return null;
  }

  /// 声明层 skip 统一入口：live 开关未开或凭据缺失时返回原因。
  static String? skipLiveTests(Map<String, String> dotEnv) {
    if (!liveTestsEnabled(dotEnv)) {
      return 'Live API tests disabled (set RUN_LIVE_API_TESTS=true)';
    }
    return missingLiveCredentials(dotEnv);
  }

  /// 破坏性测试未开启时返回原因。
  static String? skipDestructiveTests(Map<String, String> dotEnv) {
    return readBool('RUN_DESTRUCTIVE_TESTS', dotEnv)
        ? null
        : 'Destructive tests disabled (set RUN_DESTRUCTIVE_TESTS=true)';
  }
}
