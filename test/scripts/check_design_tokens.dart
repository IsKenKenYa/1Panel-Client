import 'dart:io';

import 'package:path/path.dart' as p;

import '../../tool/generate_design_tokens.dart' as generator;

/// 设计令牌一致性守卫：在内存中按 `design/kenpanel-design-system/tokens.json`
/// 重新生成 `packages/kenpanel_design_tokens/lib/generated_design_tokens.dart` 的内容，与仓库里
/// 已提交的生成物逐字符比对。
///
/// 用法：
///   dart run test/scripts/check_design_tokens.dart
///
/// 不一致时打印差异行并退出 1，一致时打印令牌数量并退出 0。
void main() {
  final root = Directory.current.absolute.path;
  final tokensFile = File(p.join(root, generator.tokensRelativePath));
  if (!tokensFile.existsSync()) {
    stderr.writeln('令牌文件不存在: ${tokensFile.path}');
    exitCode = 2;
    return;
  }

  final generatedFile = File(p.join(root, generator.generatedRelativePath));
  if (!generatedFile.existsSync()) {
    stderr.writeln('设计令牌生成物不存在: ${generatedFile.path}');
    stderr.writeln('请运行: dart run tool/generate_design_tokens.dart');
    exitCode = 1;
    return;
  }

  final tokens = generator.decodeTokens(tokensFile.readAsStringSync());
  final expected = generator.renderGeneratedDesignTokens(tokens);
  final actual = generatedFile.readAsStringSync();
  if (actual != expected) {
    stderr.writeln('设计令牌生成物与 tokens.json 不一致: ${generatedFile.path}');
    _printDifference(expected, actual);
    stderr.writeln('请运行: dart run tool/generate_design_tokens.dart');
    exitCode = 1;
    return;
  }

  final summary = generator.summarizeDesignTokens(tokens);
  stdout.writeln(
    '设计令牌一致：颜色 ${summary.colorCount} 条、间距 ${summary.spacingCount} 条、'
    '字号 ${summary.typographyCount} 条，共 ${summary.totalCount} 条；'
    '平台覆写 ${summary.platformKeys.length} 组'
    '（${summary.platformKeys.join('、')}）由原生轨道各自消费。',
  );
}

/// 打印第一处不一致的行号与相邻差异，最多 [_maxReportedLines] 处。
void _printDifference(String expected, String actual) {
  final expectedLines = expected.split('\n');
  final actualLines = actual.split('\n');
  final lineCount = expectedLines.length > actualLines.length
      ? expectedLines.length
      : actualLines.length;
  var reported = 0;
  for (var index = 0; index < lineCount; index++) {
    final expectedLine = index < expectedLines.length
        ? expectedLines[index]
        : '<缺失>';
    final actualLine = index < actualLines.length ? actualLines[index] : '<缺失>';
    if (expectedLine == actualLine) {
      continue;
    }
    stderr.writeln('  第 ${index + 1} 行');
    stderr.writeln('    期望: $expectedLine');
    stderr.writeln('    实际: $actualLine');
    reported++;
    if (reported >= _maxReportedLines) {
      break;
    }
  }
}

const int _maxReportedLines = 10;
