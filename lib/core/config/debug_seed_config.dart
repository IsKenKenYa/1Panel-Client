import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:onepanel_client/data/repositories/server_repository.dart';

import '../services/logger/logger_service.dart';
import '../../data/panels/dpanel_adapter.dart';
import 'api_config.dart';

/// 持有调试语义句柄，避免被回收导致语义树关闭。
SemanticsHandle? _debugSemanticsHandle;

/// 调试走查：构建参数 `ONEPANEL_FORCE_SEMANTICS=true` 时强制开启语义树，
/// 供 uiautomator 读取 Flutter 界面元素（仅调试构建生效）。
void applyDebugSemanticsIfRequested() {
  if (!kDebugMode) return;
  const requested = bool.fromEnvironment('ONEPANEL_FORCE_SEMANTICS');
  if (!requested) return;
  _debugSemanticsHandle ??= WidgetsBinding.instance.ensureSemantics();
  appLogger.iWithPackage('core.config', 'debug semantics enabled for UI automation');
}

/// 调试走查用的服务器种子配置入口。
///
/// 桌面临时环境变量（`ONEPANEL_SEED_SERVER_URL` / `ONEPANEL_SEED_API_KEY`）
/// 在启动时直接读取；iOS 由原生壳把同样的环境变量经通道转发给
/// [applySeedConfig]。
Future<void> applyDebugSeedConfig() async {
  if (!kDebugMode || kIsWeb) return;
  const defineUrl = String.fromEnvironment('ONEPANEL_SEED_SERVER_URL');
  const defineKey = String.fromEnvironment('ONEPANEL_SEED_API_KEY');
  const defineName = String.fromEnvironment('ONEPANEL_SEED_SERVER_NAME');
  final url = Platform.environment['ONEPANEL_SEED_SERVER_URL'] ??
      (defineUrl.isEmpty ? null : defineUrl);
  final apiKey = Platform.environment['ONEPANEL_SEED_API_KEY'] ??
      (defineKey.isEmpty ? null : defineKey);
  if (url != null && url.isNotEmpty && apiKey != null && apiKey.isNotEmpty) {
    final envName = Platform.environment['ONEPANEL_SEED_SERVER_NAME'];
    await applySeedConfig(
      url: url,
      apiKey: apiKey,
      name: envName ?? (defineName.isEmpty ? null : defineName),
    );
  } else {
    appLogger.dWithPackage('core.config', '1Panel seed config skipped: no environment seed values');
  }

  const defineDpanelUrl = String.fromEnvironment('DPANEL_SEED_SERVER_URL');
  const defineDpanelUser = String.fromEnvironment('DPANEL_SEED_USERNAME');
  const defineDpanelPass = String.fromEnvironment('DPANEL_SEED_PASSWORD');
  const defineDpanelName = String.fromEnvironment('DPANEL_SEED_SERVER_NAME');
  final dpanelUrl = Platform.environment['DPANEL_SEED_SERVER_URL'] ??
      (defineDpanelUrl.isEmpty ? null : defineDpanelUrl);
  final dpanelUser = Platform.environment['DPANEL_SEED_USERNAME'] ??
      (defineDpanelUser.isEmpty ? null : defineDpanelUser);
  final dpanelPass = Platform.environment['DPANEL_SEED_PASSWORD'] ??
      (defineDpanelPass.isEmpty ? null : defineDpanelPass);
  if (dpanelUrl != null &&
      dpanelUrl.isNotEmpty &&
      dpanelUser != null &&
      dpanelUser.isNotEmpty &&
      dpanelPass != null &&
      dpanelPass.isNotEmpty) {
    final envDpanelName = Platform.environment['DPANEL_SEED_SERVER_NAME'];
    await applyDPanelSeedConfig(
      url: dpanelUrl,
      username: dpanelUser,
      password: dpanelPass,
      name: envDpanelName ?? (defineDpanelName.isEmpty ? null : defineDpanelName),
    );
  }
}

/// 将 DPanel 调试种子服务器写入正式配置存储，保留既有服务器条目。
Future<void> applyDPanelSeedConfig({
  required String url,
  required String username,
  required String password,
  String? name,
}) async {
  final seedName = name == null || name.isEmpty ? 'Local DPanel' : name;
  final configs = await ApiConfigManager.getServerMetadata();
  final matched = configs
      .where(
        (config) =>
            config.panelType == DPanelAdapter.panelTypeId && config.url == url,
      )
      .firstOrNull;
  final config = ApiConfig(
    id: matched?.id ?? 'dpanel_seed_${DateTime.now().millisecondsSinceEpoch}',
    name: matched?.name ?? seedName,
    panelType: DPanelAdapter.panelTypeId,
    url: url,
    apiKey: '',
    additionalCredentials: {
      DPanelAdapter.fieldUsername: username,
      DPanelAdapter.fieldPassword: password,
    },
    allowInsecureTls: matched?.allowInsecureTls ?? false,
    isDefault: matched?.isDefault ?? false,
    lastUsed: matched?.lastUsed,
  );
  const repository = ServerRepository();
  await repository.saveConfig(config);
  appLogger.iWithPackage('core.config', 'DPanel seed config applied');
}

/// 将种子服务器写入正式配置存储并设为当前服务器。
///
/// 相同地址的既有配置沿用其标识与名称，不会产生重复条目。
Future<void> applySeedConfig({
  required String url,
  required String apiKey,
  String? name,
}) async {
  final seedName = name == null || name.isEmpty ? 'Seed Server' : name;
  final configs = await ApiConfigManager.getServerMetadata();
  // 同地址的既有条目沿用标识与名称；凭据由本次传入的 apiKey 覆盖，
  // 因此不读取旧凭据，历史上损坏的条目也能修复。
  final matched = configs.where((config) =>
      config.panelType == ApiConfig.onePanelType && config.url == url).firstOrNull;
  final config = ApiConfig(
    id: matched?.id ?? 'server_seed_${DateTime.now().millisecondsSinceEpoch}',
    name: matched?.name ?? seedName,
    panelType: ApiConfig.onePanelType,
    tokenValidity: matched?.tokenValidity ?? 0,
    allowInsecureTls: matched?.allowInsecureTls ?? false,
    isDefault: matched?.isDefault ?? false,
    lastUsed: matched?.lastUsed,
    url: url,
    apiKey: apiKey,
  );
  const repository = ServerRepository();
  await repository.saveConfig(config);
  await repository.setCurrent(config.id);
  appLogger.iWithPackage('core.config', 'seed config applied');
}
