import 'dart:io';

import 'package:path/path.dart' as p;

/// 对照上游 Go 结构体检查 API 客户端的请求体字段。
///
/// 权威来源是 `docs/OpenSource/1Panel` 下的 Go 代码本身：路由注释给出端点，
/// handler 里的 `var req dto.X` 给出请求结构体，结构体的 `json` 与 `validate`
/// 标签给出字段名与必填要求。swagger 只作参考，因为个别注释与实际实现不一致。
///
/// 覆盖面：只检查客户端方法里 `data:` 为 `<请求模型>.toJson()`、`<请求模型>`
/// 本身、或内联字面量映射的情况。其他形式（列表、字符串、经变量传递）跳过并
/// 计入未覆盖数量，避免给出不可靠结论。
///
/// 基线文件 `test/scripts/api_request_body_baseline.txt` 每行
/// `方法标识|缺失字段`，只允许下调。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      p.join(root, 'test/scripts/api_request_body_baseline.txt');
  final upstream = p.join(root, 'docs/OpenSource/1Panel');

  final goDto = _parseGoStructs(upstream);
  if (goDto.structs.isEmpty) {
    stderr.writeln('未能解析上游 Go 结构体，检查 docs/OpenSource/1Panel 是否完整');
    exitCode = 2;
    return;
  }
  final routes = _parseGoRoutes(upstream);
  final models = _parseModelJsonKeys(Directory(p.join(root, 'lib/data/models')));
  final calls = _parseClientCalls(Directory(p.join(root, 'lib/api/v2')));

  final violations = <String, List<String>>{};
  var covered = 0;
  var skipped = 0;
  for (final call in calls) {
    final dtoName = routes['${call.method} ${call.path}'];
    if (dtoName == null) {
      skipped++;
      continue;
    }
    final fields = goDto.structs[dtoName];
    if (fields == null) {
      skipped++;
      continue;
    }
    final required = fields.where((f) => f.required).map((f) => f.name).toList();
    if (required.isEmpty) {
      covered++;
      continue;
    }
    final payloadKeys = call.payloadKeys(models);
    if (payloadKeys == null) {
      skipped++;
      continue;
    }
    covered++;
    // Go 的 encoding/json 匹配键名时忽略大小写，比较也按小写处理。
    final lowerKeys = payloadKeys.map((k) => k.toLowerCase()).toSet();
    final missing = required
        .where((f) => !lowerKeys.contains(f.toLowerCase()))
        .toList();
    if (missing.isNotEmpty) {
      violations['${call.client}|${call.name} -> ${call.path}'] = missing;
    }
  }

  final baselineFile = File(baselinePath);
  final baseline = baselineFile.existsSync() ? _readBaseline(baselineFile) : <String>{};
  if (baseline.isEmpty && !baselineFile.existsSync()) {
    stderr.writeln('请求体基线文件不存在: $baselinePath');
    exitCode = 2;
    return;
  }

  final added = violations.keys.where((k) => !baseline.contains(k)).toList();
  final resolved = baseline.where((k) => !violations.containsKey(k)).toList();

  if (added.isNotEmpty) {
    stderr.writeln('以下请求体缺少上游必填字段：');
    for (final key in added) {
      final call = calls.firstWhere(
        (c) => '${c.client}|${c.name} -> ${c.path}' == key,
      );
      stderr.writeln(
        '  - $key，缺少 ${violations[key]!.join('、')}，'
        '客户端外调用 ${_callSiteCount(root, call.name)} 处',
      );
    }
    exitCode = 1;
    return;
  }
  if (resolved.isNotEmpty) {
    stdout.writeln('已修复的条目，建议从基线移除：');
    for (final key in resolved) {
      stdout.writeln('  - $key');
    }
  }
  stdout.writeln(
    '请求体字段检查通过：覆盖 $covered 处、跳过 $skipped 处、基线内待修 '
    '${violations.length} 处。',
  );
}

class _GoField {
  final String name;
  final bool required;

  const _GoField(this.name, this.required);
}

class _GoStructs {
  final Map<String, List<_GoField>> structs;

  const _GoStructs(this.structs);
}

_GoStructs _parseGoStructs(String upstreamRoot) {
  final structs = <String, List<_GoField>>{};
  final embedded = <String, List<String>>{};
  final structPattern = RegExp(
    r'type\s+([A-Za-z0-9_]+)\s+struct\s*\{([\s\S]*?)\n\}',
  );
  final fieldPattern = RegExp(
    r'([A-Za-z0-9_]+)\s+([\[\]\*A-Za-z0-9_.]+)\s+`json:"([^"]+)"([^`]*)`',
  );
  final embeddedPattern = RegExp(r'^\s*([A-Za-z0-9_]+)\s*$', multiLine: true);
  for (final dir in const <String>['agent/app/dto', 'core/app/dto']) {
    final directory = Directory(p.join(upstreamRoot, dir));
    if (!directory.existsSync()) {
      continue;
    }
    for (final file in directory.listSync().whereType<File>()) {
      if (!file.path.endsWith('.go')) {
        continue;
      }
      final content = file.readAsStringSync();
      for (final match in structPattern.allMatches(content)) {
        final name = match.group(1)!;
        final body = match.group(2)!;
        final fields = <_GoField>[];
        for (final field in fieldPattern.allMatches(body)) {
          final jsonName = field.group(3)!.split(',').first;
          if (jsonName == '-') {
            continue;
          }
          fields.add(_GoField(jsonName, field.group(4)!.contains('required')));
        }
        structs[name] = fields;
        final parents = <String>[];
        final withoutTags = body.replaceAll(RegExp(r'`[^`]*`'), '');
        for (final line in withoutTags.split('\n')) {
          final embeddedMatch = embeddedPattern.firstMatch(line);
          if (embeddedMatch != null) {
            parents.add(embeddedMatch.group(1)!);
          }
        }
        embedded[name] = parents;
      }
    }
  }
  // 展开内嵌结构体：Go 的 `PageInfo` 这类内嵌字段会一起参与 JSON 绑定与校验。
  for (final name in structs.keys.toList()) {
    final merged = <_GoField>[...structs[name]!];
    final visited = <String>{name};
    var queue = <String>[...?embedded[name]];
    while (queue.isNotEmpty) {
      final parent = queue.removeAt(0);
      if (!visited.add(parent)) {
        continue;
      }
      final parentFields = structs[parent];
      if (parentFields == null) {
        continue;
      }
      merged.addAll(parentFields);
      queue = <String>[...queue, ...?embedded[parent]];
    }
    structs[name] = merged;
  }
  return _GoStructs(structs);
}

/// 路由注释 + handler 绑定类型：`POST /containers/network/del` → `dto.BatchDelete`。
Map<String, String> _parseGoRoutes(String upstreamRoot) {
  final routes = <String, String>{};
  final routerPattern = RegExp(r'@Router\s+([^\s\[]+)\s+\[(\w+)\]');
  final reqPattern = RegExp(r'var\s+req\s+dto\.([A-Za-z0-9_]+)');
  for (final dir in const <String>['agent/app/api/v2', 'core/app/api/v2']) {
    final directory = Directory(p.join(upstreamRoot, dir));
    if (!directory.existsSync()) {
      continue;
    }
    for (final file in directory.listSync().whereType<File>()) {
      if (!file.path.endsWith('.go')) {
        continue;
      }
      final lines = file.readAsLinesSync();
      String? pendingPath;
      String? pendingMethod;
      for (final line in lines) {
        final router = routerPattern.firstMatch(line);
        if (router != null) {
          pendingPath = router.group(1);
          pendingMethod = router.group(2)!.toUpperCase();
          continue;
        }
        if (pendingPath == null) {
          continue;
        }
        final req = reqPattern.firstMatch(line);
        if (req != null) {
          routes['$pendingMethod $pendingPath'] = req.group(1)!;
          pendingPath = null;
          pendingMethod = null;
        }
      }
    }
  }
  return routes;
}

/// 模型文件里 `toJson()` 返回的键。
Map<String, Set<String>> _parseModelJsonKeys(Directory modelsRoot) {
  final keysByClass = <String, Set<String>>{};
  if (!modelsRoot.existsSync()) {
    return keysByClass;
  }
  final classPattern = RegExp(r'^class\s+([A-Za-z0-9_]+)');
  final keyPattern = RegExp(r"'([A-Za-z0-9_\-]+)':");
  for (final file
      in modelsRoot.listSync(recursive: true, followLinks: false).whereType<File>()) {
    if (!file.path.endsWith('.dart') ||
        file.path.endsWith('.g.dart') ||
        file.path.endsWith('.freezed.dart')) {
      continue;
    }
    final lines = file.readAsLinesSync();
    String? currentClass;
    for (final line in lines) {
      final classMatch = classPattern.firstMatch(line);
      if (classMatch != null) {
        final className = classMatch.group(1)!;
        currentClass = className;
        keysByClass.putIfAbsent(className, () => <String>{});
        continue;
      }
      if (currentClass == null) {
        continue;
      }
      for (final key in keyPattern.allMatches(line)) {
        keysByClass[currentClass]!.add(key.group(1)!);
      }
    }
  }
  return keysByClass;
}

class _ClientCall {
  final String client;
  final String name;
  final String method;
  final String path;
  final String? requestType;
  final Set<String>? literalKeys;

  const _ClientCall({
    required this.client,
    required this.name,
    required this.method,
    required this.path,
    this.requestType,
    this.literalKeys,
  });

  Set<String>? payloadKeys(Map<String, Set<String>> models) {
    final type = requestType;
    final modelKeys = type == null ? null : models[type];
    if (literalKeys != null && modelKeys != null) {
      return <String>{...literalKeys!, ...modelKeys};
    }
    if (literalKeys != null) {
      return literalKeys;
    }
    if (modelKeys == null || modelKeys.isEmpty) {
      return null;
    }
    return modelKeys;
  }
}

final _methodPattern = RegExp(
  r'^  (?:Future|Stream|Response|List|void|dynamic)[^;]*\s+([A-Za-z0-9_]+)\s*\(',
);
final _pathPattern = RegExp(r"buildApiPath\('([^']+)'\)");
final _literalKeyPattern = RegExp(r"'([A-Za-z0-9_\-]+)':");

List<_ClientCall> _parseClientCalls(Directory clientsRoot) {
  final calls = <_ClientCall>[];
  if (!clientsRoot.existsSync()) {
    return calls;
  }
  for (final file in clientsRoot.listSync().whereType<File>()) {
    if (!file.path.endsWith('.dart') || file.path.endsWith('.g.dart')) {
      continue;
    }
    final lines = file.readAsLinesSync();
    final clientName = p.basenameWithoutExtension(file.path);
    for (var index = 0; index < lines.length; index++) {
      final methodMatch = _methodPattern.firstMatch(lines[index]);
      if (methodMatch == null) {
        continue;
      }
      final methodName = methodMatch.group(1)!;
      var cursor = index;
      var braceDepth = 0;
      var started = false;
      final block = <String>[];
      while (cursor < lines.length) {
        final line = lines[cursor];
        block.add(line);
        if (!started && line.contains('{')) {
          started = true;
        }
        braceDepth += _braceDelta(line);
        if (started && braceDepth == 0) {
          break;
        }
        cursor++;
        if (cursor - index > 80) {
          break;
        }
      }
      index = cursor;
      final blockText = block.join('\n');
      final pathMatch = _pathPattern.firstMatch(blockText);
      if (pathMatch == null) {
        continue;
      }
      final method = blockText.contains('_client.post')
          ? 'POST'
          : blockText.contains('_client.get')
              ? 'GET'
              : null;
      if (method == null) {
        continue;
      }

      final requestType = _requestTypeOf(_signatureOf(block));
      Set<String>? literalKeys;
      final dataLine = _dataLineOf(block);
      if (dataLine != null) {
        final inline = _literalKeyPattern.allMatches(dataLine);
        final keys = inline.map((m) => m.group(1)!).toSet();
        if (keys.isNotEmpty) {
          literalKeys = keys;
        }
      }
      calls.add(
        _ClientCall(
          client: clientName,
          name: methodName,
          method: method,
          path: pathMatch.group(1)!,
          requestType: requestType,
          literalKeys: literalKeys,
        ),
      );
    }
  }
  return calls;
}

/// 方法签名可能跨多行，拼到括号配平为止，避免漏掉请求参数类型。
String _signatureOf(List<String> block) {
  final buffer = StringBuffer(block.first);
  var index = 1;
  while (_parenBalance(buffer.toString()) > 0 && index < block.length) {
    buffer.write('\n');
    buffer.write(block[index]);
    index++;
  }
  return buffer.toString();
}

int _parenBalance(String text) {
  var depth = 0;
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (char == '(') {
      depth++;
    } else if (char == ')') {
      depth--;
    }
  }
  return depth;
}

/// 从方法签名里取第一个非空请求参数的类型，例如 `NetworkCreate request`。
String? _requestTypeOf(String signatureLine) {
  final open = signatureLine.indexOf('(');
  if (open < 0) {
    return null;
  }
  final close = signatureLine.indexOf(')', open);
  if (close < 0) {
    return null;
  }
  final params = _matchBalanced(signatureLine, open);
  if (params == null) {
    return null;
  }
  for (final raw in params.split(',')) {
    final part = raw.trim();
    if (part.isEmpty || part.startsWith('{') || part.contains('=')) {
      continue;
    }
    final pieces = part.split(RegExp(r'\s+'));
    if (pieces.length != 2) {
      continue;
    }
    final type = pieces.first;
    if (type == 'String' ||
        type == 'int' ||
        type == 'bool' ||
        type == 'double' ||
        type.startsWith('Map') ||
        type.startsWith('List')) {
      continue;
    }
    return type;
  }
  return null;
}

String? _matchBalanced(String text, int openIndex) {
  var depth = 0;
  for (var i = openIndex; i < text.length; i++) {
    final char = text[i];
    if (char == '(') {
      depth++;
    } else if (char == ')') {
      depth--;
      if (depth == 0) {
        return text.substring(openIndex + 1, i);
      }
    }
  }
  return null;
}

String? _dataLineOf(List<String> block) {
  for (var i = 0; i < block.length; i++) {
    if (!block[i].contains('data:')) {
      continue;
    }
    final buffer = StringBuffer(block[i]);
    var depth = block[i].split('{').length - 1;
    var cursor = i;
    while (depth > 0 && cursor + 1 < block.length) {
      cursor++;
      buffer.write(block[cursor]);
      depth += block[cursor].split('{').length - 1;
      depth -= block[cursor].split('}').length - 1;
    }
    return buffer.toString();
  }
  return null;
}

Set<String> _readBaseline(File file) {  final entries = <String>{};
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    entries.add(trimmed);
  }
  return entries;
}

String? _argumentValue(List<String> args, String name) {
  for (var index = 0; index < args.length; index++) {
    final argument = args[index];
    if (argument == name && index + 1 < args.length) {
      return args[index + 1];
    }
    if (argument.startsWith('$name=')) {
      return argument.substring(name.length + 1);
    }
  }
  return null;
}

int _braceDelta(String line) =>
    line.split('{').length - line.split('}').length;

/// 统计 `lib/` 里对该客户端方法的调用次数，用于判断该漏字段的方法是否仍在用。
int _callSiteCount(String root, String methodName) {
  final pattern = RegExp(r'\b' + RegExp.escape(methodName) + r'\(');
  var count = 0;
  for (final file
      in Directory(p.join(root, 'lib')).listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.dart') || file.path.contains('lib/api/v2')) {
      continue;
    }
    final content = file.readAsStringSync();
    count += pattern.allMatches(content).length;
  }
  return count;
}
