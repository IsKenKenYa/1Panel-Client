import 'dart:core';

/// 日志与诊断包脱敏工具。
///
/// 写入控制台与文件前都会经过 [mask]；诊断包预览与导出必须经过
/// [sanitizeDiagnosticBundle]，在 [mask] 基础上进一步遮蔽域名、安全入口，
/// 并剔除与排错无关的应用偏好设置键值。
abstract final class LogSanitizer {
  static const String _ipv4Mask = '***.***.***.***';
  static const String _ipv6Mask = '****:****:****:****:****:****:****:****';
  static const String _privateKeyPlaceholder = '<REDACTED_PRIVATE_KEY>';
  static const String _jwtPlaceholder = '<REDACTED_JWT>';
  static const String _tokenPlaceholder = '<REDACTED_TOKEN>';
  static const String _secretPlaceholder = '<REDACTED>';
  static const String _emailPlaceholder = '<REDACTED_EMAIL>';
  static const String _hostPlaceholder = '<HOST>';
  static const String _entrancePlaceholder = '<ENTRANCE>';

  static const Set<String> _allowedPublicDomains = <String>{
    'github.com',
    'api.github.com',
    'flutter.dev',
    'docs.flutter.dev',
    'dart.dev',
    'pub.dev',
    '1panel.cn',
  };

  /// 与排错无关的应用偏好设置键名；诊断包中出现时会整行剔除。
  static const Set<String> _unrelatedPreferenceKeys = <String>{
    'app_theme_mode',
    'thememode',
    'theme_mode',
    'app_locale',
    'locale',
    'app_use_dynamic_color',
    'usedynamiccolor',
    'app_seed_color',
    'seedcolor',
    'app_text_scale',
    'textscale',
    'app_reduce_motion',
    'reducemotion',
    'app_ui_render_mode',
    'uirendermode',
    'app_update_auto_check',
    'app_update_wifi_only',
    'app_update_last_check_ms',
    'app_use_file_picker_for_file_operations',
    'app_file_save_sub_directory_name',
    'app_file_last_path_by_server',
    'panel_server_directory',
    'defaultmenus',
    'menuorder',
    'menus',
    'pinnedmodules',
    'pinned_modules',
    'app_lock_protected_modules',
    'protectedmoduleids',
    'dashboard_memo',
    'dashboardmemo',
  };

  /// PEM / SSH 私钥整段（支持多行与字面 `\n` 转义）。
  static final _privateKeyBlockRegex = RegExp(
    r'-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----(?:\\n|\r|\n|[\s\S])*?(?:-----END [A-Z0-9 ]*PRIVATE KEY-----|$)',
    caseSensitive: false,
  );

  static final _ipv4Regex = RegExp(
    r'\b(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\b',
  );

  /// 带 scheme 的 URL，直到空白或常见分隔符为止。
  static final _urlRegex = RegExp(
    r'[a-zA-Z][a-zA-Z0-9+.\-]*://[^\s<>"`{}|\\^\[\]]+',
  );

  /// JWT 三段式令牌。
  static final _jwtRegex = RegExp(
    r'\beyJ[A-Za-z0-9_\-]+\.eyJ[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]*',
  );

  /// Bearer 令牌。
  static final _bearerRegex = RegExp(
    r'\b(Bearer)\s+[A-Za-z0-9._\-+/=]+',
    caseSensitive: false,
  );

  /// 请求头 / 键值 / JSON 中的凭据与安全入口字段。
  static final _headerSecretRegex = RegExp(
    r'\b(authorization|cookie|set-cookie|1panel-token|x-api-key|api-key|x-auth-token|x-access-token)\s*:\s*([^\r\n;,]+)',
    caseSensitive: false,
  );

  static final _jsonSecretRegex = RegExp(
    r'"([A-Za-z0-9_.\-]*(?:api[_-]?key|access[_-]?key|access[_-]?token|refresh[_-]?token|id[_-]?token|auth[_-]?token|client[_-]?secret|secret(?:[_-]?key)?|token|password|passwd|pwd|pass[_-]?phrase|cookie|set-cookie|session(?:[_-]?id)?|psession|private[_-]?key|credential|security[_-]?entrance|entrance(?:code)?|1panel-token))"\s*:\s*"((?:\\.|[^"\\])*)"',
    caseSensitive: false,
  );

  /// Dart Map.toString() / YAML 风格的未加引号键值对（如 `{PANEL_DB_ROOT_PASSWORD: xxx}`）。
  static final _mapSecretRegex = RegExp(
    r'\b([A-Za-z0-9_.\-]*(?:api[_-]?key|access[_-]?key|access[_-]?token|refresh[_-]?token|id[_-]?token|auth[_-]?token|client[_-]?secret|secret(?:[_-]?key)?|token|password|passwd|pwd|pass[_-]?phrase|private[_-]?key|credential|security[_-]?entrance|1panel-token))\s*:\s*([^\s,}\]"'
    "'"
    r'\r\n]+)',
    caseSensitive: false,
  );

  static final _kvSecretRegex = RegExp(
    r'\b([A-Za-z0-9_.\-]*(?:api[_-]?key|access[_-]?key|access[_-]?token|refresh[_-]?token|id[_-]?token|auth[_-]?token|client[_-]?secret|secret(?:[_-]?key)?|token|password|passwd|pwd|pass[_-]?phrase|cookie|session(?:[_-]?id)?|psession|private[_-]?key|credential|security[_-]?entrance|entrance(?:code)?|1panel-token))\s*=\s*([^\s&,;"\x27\]]+)',
    caseSensitive: false,
  );

  /// 邮箱地址。
  static final _emailRegex = RegExp(
    r'\b[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}\b',
  );

  /// 本机操作系统用户目录。
  static final _macUserPathRegex = RegExp(r'/Users/([^/\s<>:"|?*]+)/');
  static final _linuxUserPathRegex = RegExp(r'/home/([^/\s<>:"|?*]+)/');
  static final _winUserPathRegex = RegExp(
    r'([A-Za-z]:\\Users\\)([^\\\s<>:"|?*]+)(\\)',
    caseSensitive: false,
  );
  static final _winUserForwardPathRegex = RegExp(
    r'([A-Za-z]:/Users/)([^/\s<>:"|?*]+)(/)',
    caseSensitive: false,
  );

  /// 诊断包中的独立域名（仅限常见 DNS TLD，避免误伤包名与文件名）。
  static final _standaloneDomainRegex = RegExp(
    r'(?<![A-Za-z0-9@._/\-])(?:[a-zA-Z0-9](?:[a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?\.)+(?:com|net|org|io|cn|me|dev|app|cloud|xyz|top|cc|tv|info|biz|co|ai|tech|site|online|vip|pro|shop|fun|icu|wang|ren|xin|club|space|store|link|live|work|group|ltd|zone|plus|uk|de|jp|fr|us|eu|ru|kr|hk|tw|sg|au|ca|nl|se|ch|it|es|br|in|gov|edu|test)\b(?![A-Za-z0-9_\-])',
    caseSensitive: false,
  );

  /// 诊断包中的单行无关偏好键。
  static final _unrelatedPrefLineRegex = RegExp(
    r'^\s*(?:[-*]\s*)?"?([A-Za-z0-9_]+)"?\s*[:=]',
  );

  static final _unrelatedJsonFieldRegex = RegExp(
    r'"([A-Za-z0-9_]+)"\s*:\s*(?:"(?:\\.|[^"\\])*"|-?\d+(?:\.\d+)?|true|false|null|\[[^\]]*\])\s*,?\s*',
  );

  /// IPv6 候选片段：两侧都不能紧邻十六进制字符、冒号或点号，保证
  /// 只匹配完整地址，不会把 `::ffff:192.168.1.9` 这类点分写法切成碎片。
  static final _ipv6CandidateRegex = RegExp(
    r'(?<![\dA-Fa-f:])[0-9A-Fa-f:]{2,}(?![\dA-Fa-f:.])',
  );

  /// 独立出现的 IPv4 映射或兼容写法，例如 `::ffff:192.168.1.9`。
  /// 前面的 lookbehind 保证只在整段地址的开头匹配，避免把
  /// `2001:db8::192.168.1.9` 的后半段单独当成映射地址。
  static final _ipv4MappedRegex = RegExp(
    r'(?<![0-9A-Fa-f:])::(?:ffff:)?(\d{1,3}(?:\.\d{1,3}){3})',
    caseSensitive: false,
  );

  static String mask(String text) {
    if (text.isEmpty) return text;
    var result = text;
    result = result.replaceAll(_privateKeyBlockRegex, _privateKeyPlaceholder);
    result = result.replaceAllMapped(_urlRegex, (match) {
      return maskUrl(match.group(0)!);
    });
    result = result.replaceAllMapped(_jsonSecretRegex, (match) {
      return '"${match.group(1)}": "$_secretPlaceholder"';
    });
    result = result.replaceAllMapped(_headerSecretRegex, (match) {
      return '${match.group(1)}: $_secretPlaceholder';
    });
    result = result.replaceAllMapped(_mapSecretRegex, (match) {
      final value = match.group(2)!;
      if (value == _secretPlaceholder ||
          value == _tokenPlaceholder ||
          value == _jwtPlaceholder ||
          value == _privateKeyPlaceholder) {
        return match.group(0)!;
      }
      return '${match.group(1)}: $_secretPlaceholder';
    });
    result = result.replaceAllMapped(_kvSecretRegex, (match) {
      return '${match.group(1)}=$_secretPlaceholder';
    });
    result = result.replaceAll(_jwtRegex, _jwtPlaceholder);
    result = result.replaceAllMapped(_bearerRegex, (match) {
      return '${match.group(1)} $_tokenPlaceholder';
    });
    result = result.replaceAll(_emailRegex, _emailPlaceholder);
    result = _maskLocalUserPaths(result);
    result = _maskIpAddresses(result);
    return result;
  }

  /// 对将要展示或导出的完整诊断包做最严格脱敏：
  /// 1. 剔除与排错无关的应用偏好设置键值；
  /// 2. 遮蔽所有 URL 中的凭据、查询参数、非允许公网域名与安全入口；
  /// 3. 执行全部 [mask] 规则（密钥/Bearer/JWT/Cookie/Session/密码/私钥/邮箱/用户名/IP）；
  /// 4. 遮蔽独立出现的非允许公网域名。
  static String sanitizeDiagnosticBundle(String raw) {
    if (raw.isEmpty) return raw;
    final filteredLines = <String>[];
    for (final line in raw.split('\n')) {
      if (_isUnrelatedPreferenceLine(line)) {
        continue;
      }
      filteredLines.add(_stripUnrelatedJsonFields(line));
    }
    var result = filteredLines.join('\n');
    result = result.replaceAll(_privateKeyBlockRegex, _privateKeyPlaceholder);
    result = result.replaceAllMapped(_urlRegex, (match) {
      return maskUrl(match.group(0)!, maskDomain: true, maskEntrance: true);
    });
    result = mask(result);
    result = result.replaceAllMapped(_standaloneDomainRegex, (match) {
      final host = match.group(0)!;
      return _shouldPreserveDomain(host) ? host : _hostPlaceholder;
    });
    return result;
  }

  static bool _isUnrelatedPreferenceLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return false;
    // JSON 整行对象（含多个键）交由 _stripUnrelatedJsonFields 精细裁剪。
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) return false;
    final match = _unrelatedPrefLineRegex.firstMatch(line);
    if (match == null) return false;
    final key = match.group(1)!.toLowerCase();
    return _unrelatedPreferenceKeys.contains(key) ||
        key.startsWith('panel_api_key_');
  }

  static String _stripUnrelatedJsonFields(String line) {
    if (!line.contains('{') || !line.contains('"')) return line;
    final cleaned = line.replaceAllMapped(_unrelatedJsonFieldRegex, (match) {
      final key = match.group(1)!.toLowerCase();
      if (_unrelatedPreferenceKeys.contains(key) ||
          key.startsWith('panel_api_key_')) {
        return '';
      }
      return match.group(0)!;
    });
    return cleaned.replaceAll(RegExp(r',\s*}'), '}');
  }

  static String _maskLocalUserPaths(String text) {
    var result = text.replaceAllMapped(_macUserPathRegex, (match) {
      final user = match.group(1)!;
      if (user == '<USER>') return match.group(0)!;
      return '/Users/<USER>/';
    });
    result = result.replaceAllMapped(_linuxUserPathRegex, (match) {
      final user = match.group(1)!;
      if (user == '<USER>') return match.group(0)!;
      return '/home/<USER>/';
    });
    result = result.replaceAllMapped(_winUserPathRegex, (match) {
      final user = match.group(2)!;
      if (user == '<USER>') return match.group(0)!;
      return '${match.group(1)}<USER>${match.group(3)}';
    });
    result = result.replaceAllMapped(_winUserForwardPathRegex, (match) {
      final user = match.group(2)!;
      if (user == '<USER>') return match.group(0)!;
      return '${match.group(1)}<USER>${match.group(3)}';
    });
    return result;
  }

  static String _maskIpAddresses(String text) {
    final mappedMasked = text.replaceAllMapped(_ipv4MappedRegex, (match) {
      final embedded = match.group(1)!;
      return isPrivateIpv4(embedded) ? match.group(0)! : _ipv6Mask;
    });
    final ipv4Masked = mappedMasked.replaceAllMapped(_ipv4Regex, (match) {
      final ip = match.group(0)!;
      return isPrivateIpv4(ip) ? ip : _ipv4Mask;
    });
    return ipv4Masked.replaceAllMapped(_ipv6CandidateRegex, (match) {
      final candidate = match.group(0)!;
      if (!candidate.contains(':')) {
        return candidate;
      }
      final address = _parseIpv6(candidate);
      if (address == null) {
        return candidate;
      }
      return isPrivateIpv6Groups(address) ? candidate : _ipv6Mask;
    });
  }

  static bool _shouldPreserveDomain(String host) {
    final normalized = host.toLowerCase();
    if (normalized == 'localhost' ||
        normalized == _hostPlaceholder.toLowerCase()) {
      return true;
    }
    if (isPrivateIpv4(normalized)) return true;
    return _allowedPublicDomains.contains(normalized);
  }

  static bool isPrivateIpv4(String ip) {
    if (ip == '0.0.0.0' || ip == '255.255.255.255') return true;
    final parts = ip.split('.');
    if (parts.length != 4) return false;
    final first = int.tryParse(parts[0]);
    final second = int.tryParse(parts[1]);
    if (first == null || second == null) return false;

    // 10.0.0.0/8
    if (first == 10) return true;
    // 172.16.0.0/12
    if (first == 172 && second >= 16 && second <= 31) return true;
    // 192.168.0.0/16
    if (first == 192 && second == 168) return true;
    // 127.0.0.0/8 回环
    if (first == 127) return true;
    // 169.254.0.0/16 链路本地
    if (first == 169 && second == 254) return true;

    return false;
  }

  /// 遮蔽 URL 里的账号密码与查询参数值；可选同时遮蔽非允许公网域名与安全入口。
  static String maskUrl(
    String url, {
    bool maskDomain = false,
    bool maskEntrance = false,
  }) {
    final schemeEnd = url.indexOf('://');
    if (schemeEnd < 0) {
      return url;
    }
    final authorityStart = schemeEnd + 3;
    var authorityEnd = url.length;
    for (final separator in const <String>['/', '?', '#']) {
      final index = url.indexOf(separator, authorityStart);
      if (index >= 0 && index < authorityEnd) {
        authorityEnd = index;
      }
    }

    var authority = url.substring(authorityStart, authorityEnd);
    final atIndex = authority.lastIndexOf('@');
    String userInfo = '';
    String hostPort = authority;
    if (atIndex >= 0) {
      userInfo = '***:***@';
      hostPort = authority.substring(atIndex + 1);
    }
    if (maskDomain) {
      hostPort = _maskAuthorityHost(hostPort);
    }
    authority = '$userInfo$hostPort';

    var rest = url.substring(authorityEnd);
    final queryIndex = rest.indexOf('?');
    final fragmentIndex = rest.indexOf('#');
    var pathEnd = rest.length;
    if (queryIndex >= 0 && queryIndex < pathEnd) pathEnd = queryIndex;
    if (fragmentIndex >= 0 && fragmentIndex < pathEnd) pathEnd = fragmentIndex;

    var urlPath = rest.substring(0, pathEnd);
    final suffix = rest.substring(pathEnd);
    if (maskEntrance) {
      urlPath = _maskEntrancePath(urlPath, hostPort: hostPort);
    }

    var maskedSuffix = suffix;
    final suffixQueryIndex = maskedSuffix.indexOf('?');
    if (suffixQueryIndex >= 0) {
      final suffixFragmentIndex = maskedSuffix.indexOf('#', suffixQueryIndex);
      final query = suffixFragmentIndex >= 0
          ? maskedSuffix.substring(suffixQueryIndex + 1, suffixFragmentIndex)
          : maskedSuffix.substring(suffixQueryIndex + 1);
      final fragment = suffixFragmentIndex >= 0
          ? maskedSuffix.substring(suffixFragmentIndex)
          : '';
      maskedSuffix =
          '${maskedSuffix.substring(0, suffixQueryIndex)}?${_maskQuery(query)}$fragment';
    }

    return '${url.substring(0, authorityStart)}$authority$urlPath$maskedSuffix';
  }

  static String _maskAuthorityHost(String hostPort) {
    if (hostPort.isEmpty) return hostPort;
    if (hostPort.startsWith('[')) {
      final closeBracket = hostPort.indexOf(']');
      if (closeBracket < 0) return hostPort;
      final ipv6Text = hostPort.substring(1, closeBracket);
      final parsed = _parseIpv6(ipv6Text);
      if (parsed != null && !isPrivateIpv6Groups(parsed)) {
        return '[$_ipv6Mask]${hostPort.substring(closeBracket + 1)}';
      }
      return hostPort;
    }
    final colonIndex = hostPort.lastIndexOf(':');
    final host = colonIndex >= 0 ? hostPort.substring(0, colonIndex) : hostPort;
    final port = colonIndex >= 0 ? hostPort.substring(colonIndex) : '';
    if (host == _ipv4Mask || host == _hostPlaceholder || _shouldPreserveDomain(host)) {
      return hostPort;
    }
    if (_ipv4Regex.hasMatch(host) && !isPrivateIpv4(host)) {
      return '$_ipv4Mask$port';
    }
    if (host.contains('.')) {
      return '$_hostPlaceholder$port';
    }
    return hostPort;
  }

  static String _maskEntrancePath(String urlPath, {required String hostPort}) {
    if (urlPath.isEmpty || urlPath == '/') return urlPath;
    final bareHost = hostPort.contains(':') && !hostPort.startsWith('[')
        ? hostPort.substring(0, hostPort.lastIndexOf(':'))
        : hostPort;
    if (_allowedPublicDomains.contains(bareHost.toLowerCase())) {
      return urlPath;
    }
    final apiIndex = urlPath.indexOf('/api/');
    if (apiIndex > 0) {
      return '/$_entrancePlaceholder${urlPath.substring(apiIndex)}';
    }
    final segments = urlPath.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty ||
        segments.first == 'api' ||
        segments.first == 'core' ||
        segments.first == 'files') {
      return urlPath;
    }
    if (segments.length == 1 && segments.first != _entrancePlaceholder) {
      return '/$_entrancePlaceholder';
    }
    return urlPath;
  }

  static String _maskQuery(String query) {
    if (query.isEmpty) {
      return query;
    }
    return query.split('&').map((pair) {
      final equalsIndex = pair.indexOf('=');
      if (equalsIndex <= 0) {
        return pair;
      }
      return '${pair.substring(0, equalsIndex)}=***';
    }).join('&');
  }

  /// 保留回环、未指定、链路本地与唯一本地地址；其余（含公网单播）都脱敏。
  static bool isPrivateIpv6Groups(List<int> groups) {
    if (groups.length != 8) return true;
    final first = groups[0];

    final isAllZero = groups.every((group) => group == 0);
    // :: 与 ::1
    if (isAllZero) return true;
    if (groups.sublist(0, 7).every((group) => group == 0) && groups[7] == 1) {
      return true;
    }
    // fc00::/7 唯一本地地址
    if ((first & 0xfe00) == 0xfc00) return true;
    // fe80::/10 链路本地地址
    if ((first & 0xffc0) == 0xfe80) return true;
    // ff00::/8 组播地址不指向具体主机
    if ((first & 0xff00) == 0xff00) return true;
    // IPv4 映射地址按内嵌的 IPv4 判定
    if (groups.sublist(0, 5).every((group) => group == 0) &&
        groups[5] == 0xffff) {
      final embedded = '${groups[6] >> 8}.${groups[6] & 0xff}.'
          '${groups[7] >> 8}.${groups[7] & 0xff}';
      return isPrivateIpv4(embedded);
    }

    return false;
  }

  /// 解析为 8 个十六进制分组；不是合法 IPv6 时返回 null。
  static List<int>? _parseIpv6(String text) {
    var candidate = text;
    if (candidate.startsWith('[') && candidate.endsWith(']')) {
      candidate = candidate.substring(1, candidate.length - 1);
    }
    final zoneIndex = candidate.indexOf('%');
    if (zoneIndex >= 0) {
      candidate = candidate.substring(0, zoneIndex);
    }
    if (!candidate.contains(':')) {
      return null;
    }
    try {
      // Uri.parseIPv6Address 是 dart:core 提供的 IPv6 校验入口。
      Uri.parseIPv6Address(candidate);
    } on FormatException {
      return null;
    }

    final doubleColon = candidate.indexOf('::');
    List<String> head;
    List<String> tail;
    if (doubleColon >= 0) {
      final headText = candidate.substring(0, doubleColon);
      final tailText = candidate.substring(doubleColon + 2);
      head = headText.isEmpty ? <String>[] : headText.split(':');
      tail = tailText.isEmpty ? <String>[] : tailText.split(':');
    } else {
      head = candidate.split(':');
      tail = <String>[];
    }

    final groups = <int>[];
    for (final part in head) {
      final value = int.tryParse(part, radix: 16);
      if (value == null) return null;
      groups.add(value);
    }
    final tailGroups = <int>[];
    for (final part in tail) {
      final value = int.tryParse(part, radix: 16);
      if (value == null) return null;
      tailGroups.add(value);
    }
    final explicitCount = groups.length + tailGroups.length;
    if (explicitCount > 8) return null;
    final padding = List<int>.filled(8 - explicitCount, 0);
    return <int>[...groups, ...padding, ...tailGroups];
  }
}
