import 'dart:io';

/// 校验全部 6 个存量基线文件相对基准分支只允许下降或持平，禁止上调。
Future<void> main(List<String> args) async {
  final baseRef = _readArg(args, '--base') ??
      Platform.environment['BASE_REF'] ??
      'dev-v2';

  String? resolvedBase = _resolveLocalRef(baseRef);
  if (resolvedBase == null) {
    final fetchResult = await Process.run(
      'git',
      <String>['fetch', 'origin', baseRef, '--depth=1'],
    );
    if (fetchResult.exitCode == 0) {
      resolvedBase = 'origin/$baseRef';
    }
  }
  if (resolvedBase == null) {
    stdout.writeln('跳过基线防上调对比：无法解析基准分支 $baseRef');
    return;
  }

  final checks = <_BaselineSpec>[
    const _BaselineSpec(
      path: 'test/scripts/analyze_baseline.txt',
      mode: _BaselineMode.spaceKeyValue,
      requiredKeys: <String>['info', 'warning', 'error'],
    ),
    const _BaselineSpec(
      path: 'test/scripts/architecture_boundaries_baseline.txt',
      mode: _BaselineMode.spaceKeyValue,
      requiredKeys: <String>[
        'feature_to_shell',
        'core_to_features',
        'feature_reexport_core',
      ],
    ),
    const _BaselineSpec(
      path: 'test/scripts/cross_feature_baseline.txt',
      mode: _BaselineMode.spaceKeyValue,
    ),
    const _BaselineSpec(
      path: 'test/scripts/api_request_body_baseline.txt',
      mode: _BaselineMode.lineCount,
    ),
    const _BaselineSpec(
      path: 'test/scripts/channel_direct_api_baseline.txt',
      mode: _BaselineMode.pipeKeyValue,
    ),
    const _BaselineSpec(
      path: 'test/scripts/duplicate_function_baseline.txt',
      mode: _BaselineMode.spaceKeyValue,
    ),
  ];

  final violations = <String>[];
  var compared = 0;

  for (final spec in checks) {
    final currentFile = File(spec.path);
    if (!currentFile.existsSync()) {
      violations.add('${spec.path}: 当前分支缺少基线文件');
      continue;
    }

    final baseContent = _readGitFile(resolvedBase, spec.path);
    if (baseContent == null) {
      stdout.writeln('跳过 ${spec.path}：$resolvedBase 尚无该基线文件');
      continue;
    }
    compared++;

    final baseCounts = _parseBaseline(baseContent, spec.mode);
    final currentCounts =
        _parseBaseline(currentFile.readAsStringSync(), spec.mode);

    for (final key in spec.requiredKeys) {
      if (!baseCounts.containsKey(key) || !currentCounts.containsKey(key)) {
        violations.add('${spec.path}: 缺少必需分项 $key');
      }
    }

    final baseTotal = baseCounts.values.fold<int>(0, (a, b) => a + b);
    final currentTotal = currentCounts.values.fold<int>(0, (a, b) => a + b);
    if (currentTotal > baseTotal) {
      violations.add(
        '${spec.path}: 总计数不允许上调 ($baseTotal -> $currentTotal)',
      );
    }

    for (final entry in currentCounts.entries) {
      final baseValue = baseCounts[entry.key];
      if (baseValue != null && entry.value > baseValue) {
        violations.add(
          '${spec.path}: 分项 ${entry.key} 不允许上调 ($baseValue -> ${entry.value})',
        );
      }
    }
  }

  if (violations.isNotEmpty) {
    stderr.writeln('基线防上调校验失败（基准: $resolvedBase）：');
    for (final violation in violations) {
      stderr.writeln('  - $violation');
    }
    exitCode = 1;
    return;
  }

  stdout.writeln(
    '基线防上调校验通过（基准: $resolvedBase，共核对 $compared/${checks.length} 个基线文件）。',
  );
}

enum _BaselineMode {
  spaceKeyValue,
  pipeKeyValue,
  lineCount,
}

class _BaselineSpec {
  const _BaselineSpec({
    required this.path,
    required this.mode,
    this.requiredKeys = const <String>[],
  });

  final String path;
  final _BaselineMode mode;
  final List<String> requiredKeys;
}

String? _readArg(List<String> args, String name) {
  for (var i = 0; i < args.length; i++) {
    if (args[i] == name && i + 1 < args.length) {
      return args[i + 1];
    }
    if (args[i].startsWith('$name=')) {
      return args[i].substring(name.length + 1);
    }
  }
  return null;
}

String? _resolveLocalRef(String ref) {
  final candidates = ref == 'HEAD'
      ? const <String>['HEAD']
      : <String>['origin/$ref', ref];
  for (final candidate in candidates) {
    final result = Process.runSync(
      'git',
      <String>['rev-parse', '--verify', '--quiet', candidate],
    );
    if (result.exitCode == 0) {
      return candidate;
    }
  }
  return null;
}

String? _readGitFile(String ref, String path) {
  final exists = Process.runSync(
    'git',
    <String>['cat-file', '-e', '$ref:$path'],
  );
  if (exists.exitCode != 0) {
    return null;
  }
  final show = Process.runSync('git', <String>['show', '$ref:$path']);
  if (show.exitCode != 0) {
    return null;
  }
  return show.stdout as String;
}

Map<String, int> _parseBaseline(String content, _BaselineMode mode) {
  final counts = <String, int>{};
  for (final rawLine in content.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) {
      continue;
    }
    switch (mode) {
      case _BaselineMode.lineCount:
        counts[line] = (counts[line] ?? 0) + 1;
      case _BaselineMode.pipeKeyValue:
        final idx = line.lastIndexOf('|');
        if (idx > 0 && idx + 1 < line.length) {
          final key = line.substring(0, idx).trim();
          final value = int.tryParse(line.substring(idx + 1).trim());
          if (value != null) {
            counts[key] = value;
          }
        }
      case _BaselineMode.spaceKeyValue:
        final parts = line.split(RegExp(r'\s+'));
        if (parts.length >= 2) {
          final value = int.tryParse(parts.last);
          if (value != null) {
            final key = parts.sublist(0, parts.length - 1).join(' ');
            counts[key] = value;
          }
        }
    }
  }
  return counts;
}
