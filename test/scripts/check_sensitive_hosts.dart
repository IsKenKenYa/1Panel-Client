import 'dart:io';

/// 扫描文档与代码中的真实公网 IPv4 字面量。
///
/// 默认扫描仓库根目录的 `docs/`、`lib/`、`test/`，并跳过只读的上游镜像
/// `docs/OpenSource/1Panel/`。位置参数用于替换扫描根目录，便于验证脚本
/// 在构造样本上的判定结果。
///
/// 判为敏感并退出 1 的情况：独立出现的公网 IPv4 地址。
/// 不参与判定：回环、私有网段、链路本地、CGNAT、示例网段、组播与保留段，
/// 以及明显是版本号或占位值的地址（例如紧随字母与连字符的版本串，或每段
/// 只有一位数字的占位地址）。
void main(List<String> args) {
  final roots = args.isEmpty ? const <String>['docs', 'lib', 'test'] : args;
  final findings = <String>[];

  for (final root in roots) {
    final directory = Directory(root);
    if (!directory.existsSync()) {
      stderr.writeln('扫描根目录不存在: $root');
      exitCode = 1;
      return;
    }
    for (final entity in directory.listSync(recursive: true, followLinks: false)) {
      if (entity is! File || !_isScannedFile(entity.path)) {
        continue;
      }
      findings.addAll(_scanFile(entity));
    }
  }

  if (findings.isEmpty) {
    stdout.writeln('check_sensitive_hosts: 未发现真实公网 IPv4 字面量');
    exitCode = 0;
    return;
  }

  for (final finding in findings) {
    stdout.writeln(finding);
  }
  stderr.writeln(
    'check_sensitive_hosts: 发现 ${findings.length} 处真实公网 IPv4 字面量，'
    '请替换为 example.test 后再提交',
  );
  exitCode = 1;
}

final RegExp _ipv4Pattern = RegExp(r'\d{1,3}(?:\.\d{1,3}){3}');

const Set<String> _textExtensions = <String>{
  '.dart',
  '.md',
  '.json',
  '.yaml',
  '.yml',
  '.txt',
  '.sh',
  '.py',
  '.xml',
  '.html',
  '.js',
  '.ts',
  '.kt',
  '.java',
  '.swift',
  '.c',
  '.h',
  '.m',
  '.mm',
  '.cs',
  '.ets',
  '.toml',
  '.ini',
  '.conf',
  '.properties',
};

bool _isScannedFile(String path) {
  final normalized = path.replaceAll(r'\', '/');
  if (normalized.startsWith('docs/OpenSource/1Panel/') ||
      normalized.contains('/docs/OpenSource/1Panel/')) {
    return false;
  }
  final dot = normalized.lastIndexOf('.');
  final slash = normalized.lastIndexOf('/');
  if (dot <= slash) {
    return false;
  }
  return _textExtensions.contains(normalized.substring(dot).toLowerCase());
}

List<String> _scanFile(File file) {
  final findings = <String>[];
  final lines = file.readAsLinesSync();
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index];
    for (final match in _ipv4Pattern.allMatches(line)) {
      if (_isVersionOrPlaceholder(line, match)) {
        continue;
      }
      final address = match.group(0)!;
      if (!_isPublicAddress(address)) {
        continue;
      }
      findings.add('${file.path}:${index + 1}: $address');
    }
  }
  return findings;
}

/// 匹配结果是否属于更大单词的一部分（版本号、域名片段等）。
bool _isVersionOrPlaceholder(String line, RegExpMatch match) {
  final start = match.start;
  final end = match.end;
  if (start > 0 && _isWordCharacter(line[start - 1])) {
    return true;
  }
  if (end < line.length && _isWordCharacter(line[end])) {
    return true;
  }
  final octets = _parseOctets(match.group(0)!);
  if (octets == null) {
    return true;
  }
  // 每段只有一位数字的地址按明显版本号或占位地址处理（例如档位示例）。
  return octets.every((octet) => octet <= 9);
}

bool _isWordCharacter(String character) {
  final code = character.codeUnitAt(0);
  final isDigit = code >= 0x30 && code <= 0x39;
  final isUpper = code >= 0x41 && code <= 0x5a;
  final isLower = code >= 0x61 && code <= 0x7a;
  return isDigit || isUpper || isLower || character == '.' || character == '-' || character == '_';
}

List<int>? _parseOctets(String address) {
  final parts = address.split('.');
  if (parts.length != 4) {
    return null;
  }
  final octets = <int>[];
  for (final part in parts) {
    final value = int.tryParse(part);
    if (value == null || value < 0 || value > 255) {
      return null;
    }
    octets.add(value);
  }
  return octets;
}

bool _isPublicAddress(String address) {
  final octets = _parseOctets(address);
  if (octets == null) {
    return false;
  }
  final first = octets[0];
  final second = octets[1];
  final third = octets[2];
  if (first == 0 || first == 10 || first == 127) {
    return false;
  }
  if (first == 100 && second >= 64 && second <= 127) {
    return false;
  }
  if (first == 169 && second == 254) {
    return false;
  }
  if (first == 172 && second >= 16 && second <= 31) {
    return false;
  }
  if (first == 192 && second == 168) {
    return false;
  }
  if (first == 192 && second == 0 && third == 2) {
    return false;
  }
  if (first == 198 && second == 51 && third == 100) {
    return false;
  }
  if (first == 203 && second == 0 && third == 113) {
    return false;
  }
  if (first >= 224) {
    return false;
  }
  return true;
}
