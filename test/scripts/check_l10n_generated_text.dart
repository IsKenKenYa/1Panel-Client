import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// 检查生成文件里的文案正文是否与 ARB 一致。
///
/// `check_l10n_generated_sync.dart` 只判断「键有成员」，改文案却不重新生成时它看不出
/// 来：成员还在，内容却是旧的。这个检查把生成文件里每条文案的字面量与 ARB 值比对，
/// 覆盖「改了文案没重新生成」。
///
/// 判定范围：只比对不含占位符与复数语法的键；这类键在生成文件里是
/// `String get 名称 => '文本';` 或换行后接字面量的写法。
void main(List<String> args) {
  final root = Directory.current.absolute.path;
  final enArb = File(p.join(root, 'lib', 'l10n', 'app_en.arb'));
  final zhArb = File(p.join(root, 'lib', 'l10n', 'app_zh.arb'));
  final enGenerated = File(
    p.join(root, 'lib', 'l10n', 'generated', 'app_localizations_en.dart'),
  );
  final zhGenerated = File(
    p.join(root, 'lib', 'l10n', 'generated', 'app_localizations_zh.dart'),
  );
  for (final file in <File>[enArb, zhArb, enGenerated, zhGenerated]) {
    if (!file.existsSync()) {
      stderr.writeln('找不到文件: ${file.path}');
      exitCode = 2;
      return;
    }
  }

  var checked = 0;
  final mismatches = <String>[];
  for (final pair in <({File generated, File arb, String label})>[
    (generated: enGenerated, arb: enArb, label: 'app_localizations_en'),
    (generated: zhGenerated, arb: zhArb, label: 'app_localizations_zh'),
  ]) {
    final values = _valuesOf(pair.arb);
    final generatedContent = pair.generated.readAsStringSync();
    for (final entry in values.entries) {
      if (entry.value.contains('{')) {
        continue;
      }
      final literal = _generatedLiteral(generatedContent, entry.key);
      if (literal == null) {
        continue;
      }
      checked += 1;
      final expected = _icuUnescape(entry.value);
      if (literal != expected) {
        mismatches.add(
          '${pair.label} / ${entry.key}\n'
          '    ARB   : $expected\n'
          '    生成  : $literal',
        );
      }
    }
  }

  if (mismatches.isEmpty) {
    stdout.writeln('本地化文案正文与 ARB 一致：比对 $checked 条。');
    return;
  }
  stderr.writeln('生成文件里的文案与 ARB 不一致：${mismatches.length} 条');
  for (final mismatch in mismatches.take(20)) {
    stderr.writeln('  - $mismatch');
  }
  if (mismatches.length > 20) {
    stderr.writeln('  ……共 ${mismatches.length} 条');
  }
  stderr.writeln('请运行 flutter gen-l10n 重新生成后再提交。');
  exitCode = 1;
}

Map<String, String> _valuesOf(File file) {
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, dynamic>) {
    stderr.writeln('ARB 内容结构异常: ${file.path}');
    return const <String, String>{};
  }
  return <String, String>{
    for (final entry in decoded.entries)
      if (!entry.key.startsWith('@')) entry.key: '${entry.value}',
  };
}

String? _generatedLiteral(String content, String key) {
  final marker = 'String get $key =>';
  final index = content.indexOf(marker);
  if (index < 0) {
    return null;
  }
  var position = index + marker.length;
  var quote = '';
  var escaped = false;
  while (position < content.length) {
    final char = content[position];
    if (quote.isEmpty) {
      if (char == '\'' || char == '"') {
        quote = char;
      } else if (char == ';') {
        break;
      }
    } else if (escaped) {
      escaped = false;
    } else if (char == r'\') {
      escaped = true;
    } else if (char == quote) {
      quote = '';
    }
    position += 1;
  }
  if (position >= content.length) {
    return null;
  }
  final raw = content.substring(index + marker.length, position).trim();
  return _unescape(raw);
}

String _icuUnescape(String value) => value.replaceAll("''", "'");

String _unescape(String raw) {
  final builder = StringBuffer();
  var index = 0;
  while (index < raw.length) {
    final char = raw[index];
    if (char == r'\' && index + 1 < raw.length) {
      final next = raw[index + 1];
      switch (next) {
        case 'n':
          builder.write('\n');
        case 'r':
          builder.write('\r');
        case 't':
          builder.write('\t');
        default:
          builder.write(next);
      }
      index += 2;
      continue;
    }
    builder.write(char);
    index += 1;
  }
  final text = builder.toString();
  final singleQuoted = text.startsWith('\'') && text.endsWith('\'');
  final doubleQuoted = text.startsWith('"') && text.endsWith('"');
  if (text.length >= 2 && (singleQuoted || doubleQuoted)) {
    return _unescape(text.substring(1, text.length - 1));
  }
  return text;
}
