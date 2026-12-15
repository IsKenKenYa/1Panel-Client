import 'dart:io';

Future<void> main(List<String> args) async {
  final repoRoot = _findRepoRoot();
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      '${repoRoot.path}/test/scripts/analyze_baseline.txt';
  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('静态分析基线文件不存在: $baselinePath');
    exitCode = 2;
    return;
  }

  final baseline = _readBaseline(baselineFile);
  if (baseline == null) {
    stderr.writeln('静态分析基线文件格式错误: $baselinePath');
    exitCode = 2;
    return;
  }

  final flutter = _flutterCommand();
  ProcessResult result;
  try {
    result = await Process.run(
      flutter,
      const <String>[
        'analyze',
        '--no-pub',
        '--no-fatal-infos',
        '--no-fatal-warnings',
      ],
      runInShell: Platform.isWindows,
    );
  } on ProcessException catch (error) {
    stderr.writeln('无法执行 flutter analyze: ${error.message}');
    exitCode = 2;
    return;
  }

  final output = '${result.stdout}${result.stderr}';
  File('${repoRoot.path}/analyze-output.txt').writeAsStringSync(output);

  if (result.exitCode != 0) {
    stdout.write(output);
    stderr.writeln(
      '静态分析发现错误，退出码 ${result.exitCode}；error 必须立即修复。',
    );
    exitCode = 1;
    return;
  }

  final counts = _parseDiagnosticCounts(output);
  if (counts == null) {
    stdout.write(output);
    stderr.writeln('无法从 flutter analyze 输出中读取诊断数量。');
    exitCode = 2;
    return;
  }

  final increased = <String>[];
  final decreased = <String>[];
  for (final level in const <String>['info', 'warning', 'error']) {
    final current = counts[level]!;
    final allowed = baseline[level]!;
    if (current > allowed) {
      increased.add('$level $current > $allowed');
    } else if (current < allowed) {
      decreased.add('$level $current < $allowed');
    }
  }

  if (increased.isNotEmpty) {
    stdout.write(output);
    stderr.writeln('静态分析问题数增加: ${increased.join('，')}。请修复新增问题。');
    exitCode = 1;
    return;
  }

  if (decreased.isNotEmpty) {
    stdout.writeln('静态分析问题数下降: ${decreased.join('，')}。建议下调对应基线。');
  }
  stdout.writeln(
    '静态分析基线检查通过: info ${counts['info']}/${baseline['info']}，'
    'warning ${counts['warning']}/${baseline['warning']}，'
    'error ${counts['error']}/${baseline['error']}。',
  );
}

Directory _findRepoRoot() {
  var directory = Directory.current;
  while (true) {
    if (File('${directory.path}/pubspec.yaml').existsSync()) {
      return directory;
    }
    final parent = directory.parent;
    if (parent.path == directory.path) {
      return Directory.current;
    }
    directory = parent;
  }
}

String _flutterCommand() {
  final configured = Platform.environment['FLUTTER_BIN']?.trim();
  if (configured != null && configured.isNotEmpty) {
    return configured;
  }
  return Platform.isWindows ? 'flutter.bat' : 'flutter';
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

Map<String, int>? _readBaseline(File file) {
  final values = <String, int>{};
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length != 2) {
      return null;
    }
    final level = parts.first;
    if (!const <String>{'info', 'warning', 'error'}.contains(level)) {
      return null;
    }
    if (values.containsKey(level)) {
      return null;
    }
    final value = int.tryParse(parts.last);
    if (value == null || value < 0) {
      return null;
    }
    values[level] = value;
  }
  if (values.keys.toSet().length != 3) {
    return null;
  }
  return values;
}

Map<String, int>? _parseDiagnosticCounts(String output) {
  final counts = <String, int>{'info': 0, 'warning': 0, 'error': 0};
  final pattern = RegExp(
    r'^\s*(info|warning|error)\s*•',
    multiLine: true,
  );
  final matches = pattern.allMatches(output);
  if (matches.isEmpty) {
    if (output.contains('No issues found')) {
      return counts;
    }
    return null;
  }
  for (final match in matches) {
    final level = match.group(1)!;
    counts[level] = counts[level]! + 1;
  }
  return counts;
}
