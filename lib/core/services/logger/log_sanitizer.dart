import 'dart:core';

/// 日志脱敏：把公网 IP 替换为固定掩码，保留局域网与回环地址；同时对
/// 带凭据或查询参数的 URL 做遮蔽。
///
/// 日志写入控制台与文件前都会经过这里。IPv4 与 IPv6 都覆盖，避免只在
/// IPv4 上生效造成“看起来已脱敏”的误判。
abstract final class LogSanitizer {
  static final _ipv4Regex = RegExp(
    r'\b(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\b',
  );

  /// 带 scheme 的 URL，直到空白或常见分隔符为止。
  static final _urlRegex = RegExp(
    r'[a-zA-Z][a-zA-Z0-9+.\-]*://[^\s<>"`{}|\\^\[\]]+',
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

  static const String _ipv4Mask = '***.***.***.***';
  static const String _ipv6Mask = '****:****:****:****:****:****:****:****';

  static String mask(String text) {
    final urlMasked = text.replaceAllMapped(_urlRegex, (match) {
      return maskUrl(match.group(0)!);
    });
    final mappedMasked = urlMasked.replaceAllMapped(_ipv4MappedRegex, (match) {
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

  /// 遮蔽 URL 里的账号密码与查询参数值，保留 scheme、主机与路径，
  /// 让日志仍然可以看出“请求了哪个接口”。
  ///
  /// 没有凭据也没有查询参数的 URL 原样返回。
  static String maskUrl(String url) {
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
    if (atIndex >= 0) {
      authority = '***:***${authority.substring(atIndex)}';
    }

    var rest = url.substring(authorityEnd);
    final queryIndex = rest.indexOf('?');
    if (queryIndex >= 0) {
      final fragmentIndex = rest.indexOf('#', queryIndex);
      final query = fragmentIndex >= 0
          ? rest.substring(queryIndex + 1, fragmentIndex)
          : rest.substring(queryIndex + 1);
      final fragment = fragmentIndex >= 0 ? rest.substring(fragmentIndex) : '';
      rest = '${rest.substring(0, queryIndex)}?${_maskQuery(query)}$fragment';
    }

    final maskedAuthority = authority;
    return '${url.substring(0, authorityStart)}$maskedAuthority$rest';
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
  static bool isPrivateIpv6(String ip) {
    final groups = _parseIpv6(ip);
    if (groups == null) return true;
    return isPrivateIpv6Groups(groups);
  }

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
