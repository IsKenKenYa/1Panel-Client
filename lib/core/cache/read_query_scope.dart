import 'package:onepanel_client/core/config/api_config.dart';

/// 当前服务器标识与配置版本；连接或凭据变化会更换 revision。
///
/// 仓库的只读查询缓存共用这一份标识，避免各模块各写一份派生逻辑。
/// [server] 用于调用方已经持有连接配置的场景（例如按服务器构造的仓库），
/// 未传入时读取当前连接。
Future<String> readQueryServerKey({ApiConfig? server}) async {
  final config = server ?? await ApiConfigManager.getCurrentConfig();
  if (config == null) return 'unconfigured';
  return '${config.id}:${config.revision}';
}

/// 按服务器 ID 解析缓存键，未传入 ID 时回退当前连接。
Future<String> readQueryServerKeyById(String? serverId) async {
  if (serverId == null) return readQueryServerKey();
  final config = await ApiConfigManager.getConfig(serverId);
  return readQueryServerKey(server: config);
}

/// 只读查询缓存键：服务器标识 + 模块域 + 资源。
String readQueryKey(String serverKey, String domain, String resource) =>
    '$serverKey|$domain|$resource';
