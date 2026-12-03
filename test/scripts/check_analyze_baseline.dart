import 'dart:io';

Future<void> main(List<String> args) async {
  final baselinePath = _argumentValue(args, '--baseline-file') ??
      'test/scripts/analyze_baseline.txt';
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

  final flutter = Platform.isWindows ? 'flutter.bat' : 'flutter';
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
  File('analyze-output.txt').writeAsStringSync(output);

  if (result.exitCode != 0) {
    stdout.write(output);
    stderr.writeln(
      '静态分析发现错误，退出码 ${result.exitCode}；本次基线只允许 info/warning 存量，错误必须立即修复。',
    );
    exitCode = 1;
    return;
  }

  final count = _parseIssueCount(output);
  if (count == null) {
    stdout.write(output);
    stderr.writeln('无法从 flutter analyze 输出中读取问题总数。');
    exitCode = 2;
    return;
  }

  if (count > baseline) {
    stdout.write(output);
    stderr.writeln(
      '静态分析问题数增加: 当前 $count，基线 $baseline。请修复新增问题，或经评审后下调基线。',
    );
    exitCode = 1;
    return;
  }

  if (count < baseline) {
    stdout.writeln(
      '静态分析问题数下降: 当前 $count，基线 $baseline。建议把基线下调为 $count。',
    );
  }
  stdout.writeln('静态分析基线检查通过: 当前 $count 项，基线 $baseline 项。');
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

int? _readBaseline(File file) {
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    return int.tryParse(trimmed);
  }
  return null;
}

int? _parseIssueCount(String output) {
  if (output.contains('No issues found')) {
    return 0;
  }
  final matches = RegExp(r'(\d+) issues? found\.').allMatches(output);
  if (matches.isEmpty) {
    return null;
  }
  final match = matches.last;
  return int.parse(match.group(1)!);
}
