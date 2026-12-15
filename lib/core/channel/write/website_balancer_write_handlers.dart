import '../../../data/repositories/website_config_repository.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_support.dart';

/// 写通道网站负载均衡与域名：负载均衡的建立、修改、删除与源文件保存，
/// 网站域名的追加与删除。
class NativeChannelWebsiteBalancerWriteHandlers {
  /// 新建网站负载均衡。参数：
  /// `{websiteID: int, name: String, algorithm: String, servers: List<Map>}`。
  /// POST /websites/lbs/create。
  static Future<Map<String, dynamic>> createWebsiteLoadBalancer(
      dynamic arguments) {
    return _submitWebsiteLoadBalancer(arguments, update: false);
  }

  /// 修改网站负载均衡。参数同新建。POST /websites/lbs/update。
  static Future<Map<String, dynamic>> updateWebsiteLoadBalancer(
      dynamic arguments) {
    return _submitWebsiteLoadBalancer(arguments, update: true);
  }

  /// 删除网站负载均衡。参数：`{websiteID: int, name: String}`。
  /// POST /websites/lbs/del。
  static Future<Map<String, dynamic>> deleteWebsiteLoadBalancer(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      final name = (arguments['name'] as String? ?? '').trim();
      if (websiteID == null || name.isEmpty) {
        return {'success': false, 'error': 'websiteID and name are required'};
      }
      await WebsiteConfigRepository()
          .deleteWebsiteLoadBalancer({'websiteID': websiteID, 'name': name});
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteWebsiteLoadBalancer failed: $e');
      return writeError(e);
    }
  }

  /// 修改负载均衡源文件。参数：
  /// `{websiteID: int, name: String, content: String}`。POST /websites/lbs/file。
  /// 服务端要求 name 为不含路径分段的文件名。
  static Future<Map<String, dynamic>> updateWebsiteLoadBalancerFile(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      final name = (arguments['name'] as String? ?? '').trim();
      final content = arguments['content'] as String? ?? '';
      if (websiteID == null || name.isEmpty || content.trim().isEmpty) {
        return {
          'success': false,
          'error': 'websiteID, name and content are required',
        };
      }
      if (name.contains('/') || name.contains('..')) {
        return {'success': false, 'error': 'name must be a plain file name'};
      }
      await WebsiteConfigRepository().saveLoadBalancerFile({
        'websiteID': websiteID,
        'name': name,
        'content': content,
      });
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteLoadBalancerFile failed: $e');
      return writeError(e);
    }
  }

  static Future<Map<String, dynamic>> _submitWebsiteLoadBalancer(
    dynamic arguments, {
    required bool update,
  }) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      final name = (arguments['name'] as String? ?? '').trim();
      final algorithm = (arguments['algorithm'] as String? ?? '').trim();
      if (websiteID == null || name.isEmpty || algorithm.isEmpty) {
        return {
          'success': false,
          'error': 'websiteID, name and algorithm are required',
        };
      }
      if (!_loadBalancerAlgorithms.contains(algorithm)) {
        return {'success': false, 'error': 'Unsupported algorithm: $algorithm'};
      }
      final servers = _loadBalancerServers(arguments['servers']);
      if (servers == null || servers.isEmpty) {
        return {'success': false, 'error': 'servers are required'};
      }
      if (algorithm == 'ip_hash' &&
          servers.any((server) => server['flag'] == 'backup')) {
        return {
          'success': false,
          'error': 'ip_hash does not support backup servers',
        };
      }
      final payload = <String, dynamic>{
        'websiteID': websiteID,
        'name': name,
        'algorithm': algorithm,
        'servers': servers,
      };
      final repository = WebsiteConfigRepository();
      if (update) {
        await repository.updateLoadBalancer(payload);
      } else {
        await repository.createLoadBalancer(payload);
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'submitWebsiteLoadBalancer failed: $e');
      return writeError(e);
    }
  }

  static const Set<String> _loadBalancerAlgorithms = {
    'default',
    'ip_hash',
    'least_conn',
  };

  static const Set<String> _loadBalancerFlags = {'', 'down', 'backup'};

  static List<Map<String, dynamic>>? _loadBalancerServers(Object? raw) {
    if (raw is! List) return null;
    final servers = <Map<String, dynamic>>[];
    for (final entry in raw) {
      if (entry is! Map) return null;
      final server = (entry['server'] as String? ?? '').trim();
      final weight = _loadBalancerInt(entry['weight'], 100);
      final maxFails = _loadBalancerInt(entry['maxFails'], 1000);
      final maxConns = _loadBalancerInt(entry['maxConns'], 10000);
      final failTimeout = _loadBalancerInt(entry['failTimeout'], 300);
      final unit = (entry['failTimeoutUnit'] as String? ?? 's').trim();
      final flag = (entry['flag'] as String? ?? '').trim();
      if (server.isEmpty ||
          weight == null ||
          maxFails == null ||
          maxConns == null ||
          failTimeout == null ||
          !_loadBalancerFlags.contains(flag)) {
        return null;
      }
      servers.add(<String, dynamic>{
        'server': server,
        'weight': weight,
        'maxFails': maxFails,
        'maxConns': maxConns,
        'failTimeout': failTimeout,
        'failTimeoutUnit': unit.isEmpty ? 's' : unit,
        'flag': flag,
      });
    }
    return servers;
  }

  static int? _loadBalancerInt(Object? value, int max) {
    if (value == null || '$value'.trim().isEmpty) return 0;
    final parsed = int.tryParse('$value');
    if (parsed == null || parsed < 0 || parsed > max) return null;
    return parsed;
  }

  /// 网站追加域名。参数：
  /// `{websiteID: int, domains: [{domain: String, port: int, ssl: bool}]}`
  /// POST /websites/domains。
  static Future<Map<String, dynamic>> addWebsiteDomains(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      if (websiteID == null) {
        return {'success': false, 'error': 'websiteID is required'};
      }
      final rawDomains = arguments['domains'];
      if (rawDomains is! List || rawDomains.isEmpty) {
        return {'success': false, 'error': 'domains is required'};
      }
      await WebsiteConfigRepository().addDomains(
        websiteId: websiteID,
        domains: rawDomains
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'addWebsiteDomains failed: $e');
      return writeError(e);
    }
  }

  /// 删除网站域名。参数：`{id: int}`。POST /websites/domains/del。
  static Future<Map<String, dynamic>> deleteWebsiteDomain(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      if (id == null) {
        return {'success': false, 'error': 'id is required'};
      }
      await WebsiteConfigRepository().deleteDomain(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteWebsiteDomain failed: $e');
      return writeError(e);
    }
  }
}
