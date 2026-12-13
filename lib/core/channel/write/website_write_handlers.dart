import '../../../data/models/website_ssl_crud_models.dart';
import '../../../data/models/website_models.dart';
import '../../../data/repositories/website_config_repository.dart';
import '../../../data/repositories/website_repository.dart';
import '../../../features/websites/services/websites_service.dart';
import '../../config/api_constants.dart';
import '../../network/api_client_manager.dart';
import '../../services/group_service.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_services.dart';
import 'write_channel_support.dart';

/// 写通道网站域：网站启停与删除、HTTPS、反向代理、重定向、伪静态、CORS、
/// 防盗链、BasicAuth、代理缓存、真实 IP、TCP/UDP 转发、负载均衡与域名。
class NativeChannelWebsiteWriteHandlers {
  /// 切换网站运行状态。参数：`{id: int, currentStatus: String}`
  static Future<Map<String, dynamic>> toggleWebsiteStatus(
      dynamic arguments) async {
    try {
      final id = writeInt(arguments['id']);
      final currentStatus = arguments['currentStatus'] as String? ?? '';
      final service = WebsitesService();
      if (currentStatus == 'running') {
        await service.stopWebsite(id);
      } else {
        await service.startWebsite(id);
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'toggleWebsiteStatus failed: $e');
      return writeError(e);
    }
  }

  /// 删除网站。参数：`{id: int}`
  static Future<Map<String, dynamic>> deleteWebsite(dynamic arguments) async {
    try {
      final id = writeInt(arguments['id']);
      final service = WebsitesService();
      await service.deleteWebsite(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteWebsite failed: $e');
      return writeError(e);
    }
  }

  // ── 网站配置中心（B1）───────────────────────────────────────────────────
  // 契约单一事实源：docs/development/modules/b1_website_channel_contract.md。
  // 写语义：成功 `{success: true}`，失败 `{success: false, error}`；
  // 必填参数缺失时快速失败，不发出请求。

  /// 网站 HTTPS 配置。参数：
  /// `{websiteId: int, enable: bool, websiteSSLId?: int, type: 'existed'|'manual',
  ///   certificate?: String, privateKey?: String, httpConfig: String,
  ///   sslProtocol: [String], algorithm: String, hsts?: bool,
  ///   hstsIncludeSubDomains?: bool, http3?: bool}`
  /// POST /websites/{websiteId}/https（sslProtocol 映射为服务端 SSLProtocol）。
  static Future<Map<String, dynamic>> updateWebsiteHttpsConfig(
      dynamic arguments) async {
    try {
      final websiteId =
          int.tryParse('${arguments['websiteId'] ?? arguments['websiteID'] ?? ''}');
      if (websiteId == null) {
        return {'success': false, 'error': 'websiteId is required'};
      }
      await WebsiteConfigRepository().updateHttpsConfig(
        websiteId: websiteId,
        request: WebsiteHttpsUpdateRequest(
          websiteId: websiteId,
          enable: arguments['enable'] as bool?,
          type: arguments['type'] as String?,
          websiteSSLId: int.tryParse('${arguments['websiteSSLId'] ?? ''}'),
          certificate: arguments['certificate'] as String?,
          privateKey: arguments['privateKey'] as String?,
          httpConfig: arguments['httpConfig'] as String?,
          sslProtocol:
              (arguments['sslProtocol'] as List?)?.whereType<String>().toList(),
          algorithm: arguments['algorithm'] as String?,
          hsts: arguments['hsts'] as bool?,
          hstsIncludeSubDomains: arguments['hstsIncludeSubDomains'] as bool?,
          http3: arguments['http3'] as bool?,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteHttpsConfig failed: $e');
      return writeError(e);
    }
  }

  static const Set<String> _proxyOperates = {'create', 'edit'};

  /// 网站反向代理建/改。参数（全部扁平）：
  /// `{websiteID: int, operate: 'create'|'edit', name: String, match: String,
  ///   proxyProtocol: String, proxyAddress: String, proxyHost?: String,
  ///   sni?: bool, proxySSLName?, sslVerify?: bool, cache?: bool,
  ///   serverCacheTime?: int, serverCacheUnit?: String, browserCache?: String,
  ///   cacheTime?: int, cacheUnit?: String, cors?: bool, allowOrigins?: String,
  ///   allowMethods?: String, allowHeaders?: String, allowCredentials?: bool,
  ///   preflight?: bool}`
  /// POST /websites/proxies/update。
  /// 上游前端保存语义（proxy/create/index.vue）：
  /// proxyPass = proxyProtocol + proxyAddress，缺省字段取上游 initData 默认值。
  /// WebsiteV2Api.updateWebsiteProxy 签名为 (websiteId, name, content)，与
  /// 契约扁平结构体不匹配（服务端吃完整 WebsiteProxyConfig），故按上游形状
  /// 直发，website_v2.dart 不改动。
  static Future<Map<String, dynamic>> updateWebsiteProxy(
      dynamic arguments) async {
    try {
      final operate = (arguments['operate'] as String? ?? '').trim();
      final name = (arguments['name'] as String? ?? '').trim();
      final match = (arguments['match'] as String? ?? '').trim();
      final proxyAddress = (arguments['proxyAddress'] as String? ?? '').trim();
      if (!_proxyOperates.contains(operate)) {
        return {'success': false, 'error': 'Unsupported operate: $operate'};
      }
      if (name.isEmpty || match.isEmpty || proxyAddress.isEmpty) {
        return {'success': false,
            'error': 'name, match and proxyAddress are required'};
      }
      final proxyProtocol =
          (arguments['proxyProtocol'] as String? ?? 'http://').trim();
      final client = await ApiClientManager.instance.getCurrentClient();
      await client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/websites/proxies/update'),
        data: {
          'id': int.tryParse('${arguments['id'] ?? 0}') ?? 0,
          'operate': operate,
          // 契约未携带 enable：与上游 initData 一致默认开启。
          'enable': arguments['enable'] ?? true,
          'name': name,
          'match': match,
          'proxyPass': '$proxyProtocol$proxyAddress',
          'proxyProtocol': proxyProtocol,
          'proxyAddress': proxyAddress,
          'proxyHost': arguments['proxyHost'] ?? r'$host',
          'sni': arguments['sni'] ?? false,
          // 服务端 ProxySSLName 为 string；契约声明 bool——原样透传不转类型。
          'proxySSLName': arguments['proxySSLName'] ?? '',
          'sslVerify': arguments['sslVerify'] ?? false,
          'cache': arguments['cache'] ?? false,
          'cacheTime': int.tryParse('${arguments['cacheTime'] ?? 0}') ?? 0,
          'cacheUnit': arguments['cacheUnit'] ?? '',
          'serverCacheTime':
              int.tryParse('${arguments['serverCacheTime'] ?? 10}') ?? 10,
          'serverCacheUnit': arguments['serverCacheUnit'] ?? 'm',
          'browserCache': arguments['browserCache'] ?? 'noModify',
          'cors': arguments['cors'] ?? false,
          'allowOrigins': arguments['allowOrigins'] ?? '*',
          'allowMethods':
              arguments['allowMethods'] ?? 'GET,POST,OPTIONS,PUT,DELETE',
          'allowHeaders': arguments['allowHeaders'] ?? '',
          'allowCredentials': arguments['allowCredentials'] ?? false,
          'preflight': arguments['preflight'] ?? true,
          'modifier': '',
          'filePath': '',
          'replaces': <String, dynamic>{},
        },
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteProxy failed: $e');
      return writeError(e);
    }
  }

  /// 删除网站反向代理。参数：`{id: int, name: String}`。POST /websites/proxies/delete。
  static Future<Map<String, dynamic>> deleteWebsiteProxy(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      final name = (arguments['name'] as String? ?? '').trim();
      if (id == null || name.isEmpty) {
        return {'success': false, 'error': 'id and name are required'};
      }
      await WebsiteConfigRepository()
          .deleteProxy({'id': id, 'name': name});
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteWebsiteProxy failed: $e');
      return writeError(e);
    }
  }

  static const Set<String> _proxyStatuses = {'enable', 'disable'};

  /// 网站反向代理启停。参数：
  /// `{id: int, name: String, status: 'enable'|'disable'}`。POST /websites/proxies/status。
  static Future<Map<String, dynamic>> updateWebsiteProxyStatus(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments['id'] ?? ''}');
      final name = (arguments['name'] as String? ?? '').trim();
      final status = (arguments['status'] as String? ?? '').trim();
      if (id == null || name.isEmpty) {
        return {'success': false, 'error': 'id and name are required'};
      }
      if (!_proxyStatuses.contains(status)) {
        return {'success': false, 'error': 'Unsupported status: $status'};
      }
      await WebsiteConfigRepository()
          .updateProxyStatus({'id': id, 'name': name, 'status': status});
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteProxyStatus failed: $e');
      return writeError(e);
    }
  }

  static const Set<String> _redirectOperates = {
    'create', 'edit', 'delete', 'enable', 'disable',
  };

  /// 网站重定向操作。参数（全部扁平）：
  /// `{websiteID: int, operate: 'create'|'edit'|'delete'|'enable'|'disable',
  ///   enable: bool, name: String, keepPath?: bool, type: 'domain'|'path'|'404',
  ///   redirect: '301'|'302', path?: String, target?: String, domains?: [String]}`
  /// POST /websites/redirect/update（键名与服务端 NginxRedirectReq 一致）。
  static Future<Map<String, dynamic>> updateWebsiteRedirect(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      final operate = (arguments['operate'] as String? ?? '').trim();
      final name = (arguments['name'] as String? ?? '').trim();
      if (websiteID == null) {
        return {'success': false, 'error': 'websiteID is required'};
      }
      if (!_redirectOperates.contains(operate)) {
        return {'success': false, 'error': 'Unsupported operate: $operate'};
      }
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      await WebsiteConfigRepository().updateRedirectRules({
        'websiteID': websiteID,
        'operate': operate,
        'enable': arguments['enable'] ?? false,
        'name': name,
        if (arguments['keepPath'] != null) 'keepPath': arguments['keepPath'],
        'type': arguments['type'] as String? ?? '',
        'redirect': arguments['redirect'] as String? ?? '',
        if (arguments['redirectRoot'] != null)
          'redirectRoot': arguments['redirectRoot'],
        if (arguments['path'] != null) 'path': arguments['path'],
        if (arguments['target'] != null) 'target': arguments['target'],
        if (arguments['domains'] is List)
          'domains': (arguments['domains'] as List)
              .map((e) => '$e')
              .toList(),
      });
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteRedirect failed: $e');
      return writeError(e);
    }
  }

  /// 网站伪静态保存。参数：
  /// `{websiteID: int, name: String, content: String}`。POST /websites/rewrite/update。
  static Future<Map<String, dynamic>> updateWebsiteRewrite(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      final name = (arguments['name'] as String? ?? '').trim();
      if (websiteID == null) {
        return {'success': false, 'error': 'websiteID is required'};
      }
      if (name.isEmpty) {
        return {'success': false, 'error': 'name is required'};
      }
      await WebsiteConfigRepository().updateRewrite(
        websiteId: websiteID,
        name: name,
        content: arguments['content'] as String? ?? '',
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteRewrite failed: $e');
      return writeError(e);
    }
  }

  /// 网站 CORS 配置。参数：
  /// `{websiteID: int, cors: bool, allowOrigins: String, allowMethods: String,
  ///   allowHeaders?: String, allowCredentials?: bool, preflight?: bool}`
  /// POST /websites/cors/update（键名与服务端 CorsConfigReq 一致）。
  static Future<Map<String, dynamic>> updateWebsiteCors(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      if (websiteID == null) {
        return {'success': false, 'error': 'websiteID is required'};
      }
      await WebsiteConfigRepository().updateCorsConfig({
        'websiteID': websiteID,
        'cors': arguments['cors'] ?? false,
        'allowOrigins': arguments['allowOrigins'] as String? ?? '',
        'allowMethods': arguments['allowMethods'] as String? ?? '',
        'allowHeaders': arguments['allowHeaders'] as String? ?? '',
        'allowCredentials': arguments['allowCredentials'] ?? false,
        'preflight': arguments['preflight'] ?? false,
      });
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteCors failed: $e');
      return writeError(e);
    }
  }

  /// 网站防盗链配置。参数：
  /// `{websiteID: int, enable: bool, extends: String, serverNames: [String],
  ///   noneRef?: bool, blocked?: bool, return_: '400'|'403'|'404', cache?: bool,
  ///   cacheTime?: int, cacheUint?: String, logEnable?: bool}`
  /// POST /websites/leech/update。`return` 是 Dart 保留字：参数键 `return_`
  /// 映射回服务端键 `return`；`cacheUint` 为上游既有拼写，原样保留。
  static Future<Map<String, dynamic>> updateWebsiteLeech(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      if (websiteID == null) {
        return {'success': false, 'error': 'websiteID is required'};
      }
      await WebsiteConfigRepository().updateLeechConfig({
        'websiteID': websiteID,
        'enable': arguments['enable'] ?? false,
        'extends': arguments['extends'] as String? ?? '',
        'serverNames': (arguments['serverNames'] as List?)
                ?.map((e) => '$e')
                .toList() ??
            const <String>[],
        'noneRef': arguments['noneRef'] ?? false,
        'blocked': arguments['blocked'] ?? false,
        'return': arguments['return_'] as String? ?? '',
        'cache': arguments['cache'] ?? false,
        'cacheTime': int.tryParse('${arguments['cacheTime'] ?? 0}') ?? 0,
        'cacheUint': arguments['cacheUint'] as String? ?? '',
        'logEnable': arguments['logEnable'] ?? false,
      });
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteLeech failed: $e');
      return writeError(e);
    }
  }

  static const Set<String> _authOperates = {
    'create', 'edit', 'delete', 'enable', 'disable',
  };

  /// 网站 BasicAuth 操作。参数：
  /// `{websiteID: int, operate: 'create'|'edit'|'delete'|'enable'|'disable',
  ///   scope: 'root', username?: String, password?: String, remark?: String}`
  /// POST /websites/auths/update。
  static Future<Map<String, dynamic>> updateWebsiteAuth(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      final operate = (arguments['operate'] as String? ?? '').trim();
      if (websiteID == null) {
        return {'success': false, 'error': 'websiteID is required'};
      }
      if (!_authOperates.contains(operate)) {
        return {'success': false, 'error': 'Unsupported operate: $operate'};
      }
      await WebsiteConfigRepository().updateWebsiteAuthConfig({
        'websiteID': websiteID,
        'operate': operate,
        'scope': arguments['scope'] as String? ?? 'root',
        'username': arguments['username'] as String? ?? '',
        'password': arguments['password'] as String? ?? '',
        'remark': arguments['remark'] as String? ?? '',
      });
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteAuth failed: $e');
      return writeError(e);
    }
  }

  /// 网站反向代理缓存配置。参数：
  /// `{websiteID: int, open: bool, cacheLimit: int, cacheLimitUnit: String,
  ///   shareCache: int, shareCacheUnit: String, cacheExpire: int,
  ///   cacheExpireUnit: String}`。POST /websites/proxy/config。
  static Future<Map<String, dynamic>> updateWebsiteProxyCache(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      if (websiteID == null) {
        return {'success': false, 'error': 'websiteID is required'};
      }
      final cacheLimit = _boundedInt(arguments['cacheLimit'], 'cacheLimit');
      final shareCache = _boundedInt(arguments['shareCache'], 'shareCache');
      final cacheExpire = _boundedInt(arguments['cacheExpire'], 'cacheExpire');
      if (cacheLimit == null || shareCache == null || cacheExpire == null) {
        return {
          'success': false,
          'error': 'cacheLimit, shareCache and cacheExpire are required',
        };
      }
      await WebsiteConfigRepository().updateProxyCacheConfig({
        'websiteID': websiteID,
        'open': arguments['open'] ?? false,
        'cacheLimit': cacheLimit,
        'cacheLimitUnit': arguments['cacheLimitUnit'] as String? ?? 'g',
        'shareCache': shareCache,
        'shareCacheUnit': arguments['shareCacheUnit'] as String? ?? 'm',
        'cacheExpire': cacheExpire,
        'cacheExpireUnit': arguments['cacheExpireUnit'] as String? ?? 'h',
      });
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteProxyCache failed: $e');
      return writeError(e);
    }
  }

  /// 清理网站代理缓存。参数：`{id: int 必填}`。POST /websites/proxy/clear。
  static Future<Map<String, dynamic>> clearWebsiteProxyCache(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['id'] ?? ''}');
      if (websiteID == null) {
        return {'success': false, 'error': 'id is required'};
      }
      await WebsiteConfigRepository()
          .clearProxyCache({'websiteID': websiteID});
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'clearWebsiteProxyCache failed: $e');
      return writeError(e);
    }
  }

  /// 网站真实 IP 配置。参数：
  /// `{websiteID: int, open: bool, ipFrom: String, ipHeader: String,
  ///   ipOther: String}`。POST /websites/realip/config。
  static Future<Map<String, dynamic>> updateWebsiteRealIP(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      if (websiteID == null) {
        return {'success': false, 'error': 'websiteID is required'};
      }
      final open = arguments['open'] == true;
      final ipFrom = (arguments['ipFrom'] as String? ?? '').trim();
      final ipHeader = (arguments['ipHeader'] as String? ?? '').trim();
      final ipOther = (arguments['ipOther'] as String? ?? '').trim();
      if (open && ipFrom.isEmpty) {
        return {'success': false, 'error': 'ipFrom is required'};
      }
      if (open && ipHeader.isEmpty) {
        return {'success': false, 'error': 'ipHeader is required'};
      }
      if (open && ipHeader == 'other' && ipOther.isEmpty) {
        return {'success': false, 'error': 'ipOther is required'};
      }
      await WebsiteConfigRepository().updateRealIpConfig({
        'websiteID': websiteID,
        'open': open,
        'ipFrom': ipFrom.isEmpty ? '127.0.0.1' : ipFrom,
        'ipHeader': ipHeader.isEmpty ? 'X-Real-IP' : ipHeader,
        'ipOther': ipOther,
      });
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteRealIP failed: $e');
      return writeError(e);
    }
  }

  /// 网站 TCP/UDP 转发配置。参数：
  /// `{websiteID: int, streamPorts: String, udp: bool, name: String,
  ///   algorithm: String, servers: [Map]}`。POST /websites/stream/update。
  static Future<Map<String, dynamic>> updateWebsiteStream(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      if (websiteID == null) {
        return {'success': false, 'error': 'websiteID is required'};
      }
      final streamPorts = (arguments['streamPorts'] as String? ?? '').trim();
      if (streamPorts.isEmpty) {
        return {'success': false, 'error': 'streamPorts is required'};
      }
      await WebsiteConfigRepository().updateStreamConfig({
        'websiteID': websiteID,
        'streamPorts': streamPorts,
        'udp': arguments['udp'] == true,
        'name': arguments['name'] as String? ?? '',
        'algorithm': arguments['algorithm'] as String? ?? '',
        'servers': (arguments['servers'] as List?)
                ?.whereType<Map>()
                .map((server) => server.cast<String, dynamic>())
                .toList() ??
            const <Map<String, dynamic>>[],
      });
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsiteStream failed: $e');
      return writeError(e);
    }
  }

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

  static int? _boundedInt(Object? value, String field) {
    final parsed = int.tryParse('$value');
    if (parsed == null || parsed < 0 || parsed > 9999) {
      return null;
    }
    return parsed;
  }

  static const Set<String> _pathAuthOperates = {'create', 'edit', 'delete'};

  /// 网站路径 BasicAuth 操作。参数：
  /// `{websiteID: int, operate: 'create'|'edit'|'delete', path?: String,
  ///   username?: String, password?: String, name?: String}`
  /// POST /websites/auths/path/update。
  static Future<Map<String, dynamic>> updateWebsitePathAuth(
      dynamic arguments) async {
    try {
      final websiteID = int.tryParse('${arguments['websiteID'] ?? ''}');
      final operate = (arguments['operate'] as String? ?? '').trim();
      if (websiteID == null) {
        return {'success': false, 'error': 'websiteID is required'};
      }
      if (!_pathAuthOperates.contains(operate)) {
        return {'success': false, 'error': 'Unsupported operate: $operate'};
      }
      await WebsiteConfigRepository().updatePathAuthConfig({
        'websiteID': websiteID,
        'operate': operate,
        'path': arguments['path'] as String? ?? '',
        'username': arguments['username'] as String? ?? '',
        'password': arguments['password'] as String? ?? '',
        'name': arguments['name'] as String? ?? '',
        'remark': arguments['remark'] as String? ?? '',
      });
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateWebsitePathAuth failed: $e');
      return writeError(e);
    }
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

  /// OpenResty 未安装判定（/websites/check preCheck 返回项）。
  /// 上游建站向导语义：未安装时拦截创建并提示先装 OpenResty，
  /// 而不是提交一个注定以 "record not found" 失败的创建。
  static bool openrestyMissingInPreCheck(List<Map<String, dynamic>> checks) =>
      checks.any(
        (item) =>
            '${item['appName'] ?? ''}'.toLowerCase().contains('openresty') &&
            '${item['status'] ?? ''}'.contains('未安装'),
      );

  /// 新建网站（WinUI3 网站页新建表单，最小字段集对齐 Flutter 建站向导
  /// 的 deployment 缺省路径）。参数：
  /// `{primaryDomain: String, alias?: String, port?: int|String(default 80),
  ///   type?: String(default 'deployment'), remark?: String}`
  static Future<Map<String, dynamic>> createWebsite(dynamic arguments) async {
    try {
      final primaryDomain =
          (arguments['primaryDomain'] as String? ?? '').trim();
      if (primaryDomain.isEmpty) {
        return {'success': false, 'error': 'primaryDomain is required'};
      }
      final alias =
          (arguments['alias'] as String? ?? '').trim().isNotEmpty
              ? (arguments['alias'] as String).trim()
              : primaryDomain.replaceAll('.', '_');
      final port = int.tryParse('${arguments['port'] ?? 80}') ?? 80;
      final type = arguments['type'] as String? ?? 'deployment';
      final remark = (arguments['remark'] as String? ?? '').trim();

      // 服务端要求 webSiteGroupId 必填且必须存在（record not found 兜底）：
      // 新装面板无 website 分组时先创建默认分组。
      var groups = await GroupService().listGroups('website');
      if (groups.isEmpty) {
        groups = await GroupService().createGroup(
          type: 'website',
          name: '默认网站',
        );
      }
      final groupId = groups.first.id ?? 1;

      // 与 Flutter 建站向导同序：先 preCheck 再 create；OpenResty 未安装时
      // 快速失败，不提交注定失败的创建。
      final checks = await WebsiteRepository().preCheckWebsite({});
      if (openrestyMissingInPreCheck(checks)) {
        return {
          'success': false,
          'error': 'OpenResty 未安装，请先在 1Panel 应用商店安装 OpenResty 后再创建网站',
        };
      }
      // 服务端按 appInstallID 定位 openresty 安装实例（record not found 实测根因）。
      int? openrestyInstallId;
      try {
        final installed = await writeAppService().getInstalledApps();
        for (final a in installed) {
          if ((a.appKey ?? '').toLowerCase() == 'openresty' &&
              a.id != null &&
              a.id! > 0) {
            openrestyInstallId = a.id;
            break;
          }
        }
      } catch (e) {
        appLogger.wWithPackage('core.channel', 'createWebsite: discover openresty install failed: $e');
      }
      await WebsiteRepository().createWebsite(
        WebsiteCreate(
          alias: alias,
          name: primaryDomain,
          remark: remark.isEmpty ? null : remark,
          type: type,
          // 服务端要求 appType 枚举（new/installed）：静态部署挂已装 OpenResty
          appType: type == 'deployment' ? 'installed' : null,
          appInstallId: openrestyInstallId,
          webSiteGroupId: groupId,
          port: port,
          domains: [
            WebsiteDomain(domain: primaryDomain, port: port, ssl: false),
          ],
          taskId: DateTime.now().millisecondsSinceEpoch.toString(),
          ipv6: false,
        ),
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createWebsite failed: $e');
      return writeError(e);
    }
  }
}
