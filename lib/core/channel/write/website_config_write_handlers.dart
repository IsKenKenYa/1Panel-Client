import '../../../data/repositories/website_config_repository.dart';
import '../../config/api_constants.dart';
import '../../network/api_client_manager.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_support.dart';

/// 写通道网站配置中心：反向代理、重定向、伪静态、CORS、防盗链、BasicAuth、
/// 代理缓存、真实 IP、TCP/UDP 转发与路径认证。
class NativeChannelWebsiteConfigWriteHandlers {
  // ── 网站配置中心（B1）───────────────────────────────────────────────────
  // 契约单一事实源：docs/development/modules/b1_website_channel_contract.md。
  // 写语义：成功 `{success: true}`，失败 `{success: false, error}`；
  // 必填参数缺失时快速失败，不发出请求。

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
}
