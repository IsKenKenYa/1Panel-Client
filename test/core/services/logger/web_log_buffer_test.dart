import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/logger/web_log_buffer.dart';

void main() {
  group('WebLogBuffer 行数上限', () {
    test('超过上限时丢弃最早的行', () {
      final buffer = WebLogBuffer(maxLines: 3, maxChars: 10000);
      buffer.addAll(<String>['a', 'b', 'c', 'd', 'e']);
      expect(buffer.lines, <String>['c', 'd', 'e']);
      expect(buffer.droppedCount, 2);
      expect(buffer.length, 3);
    });

    test('达到上限不丢弃', () {
      final buffer = WebLogBuffer(maxLines: 3, maxChars: 10000);
      buffer.addAll(<String>['a', 'b', 'c']);
      expect(buffer.lines, <String>['a', 'b', 'c']);
      expect(buffer.droppedCount, 0);
    });
  });

  group('WebLogBuffer 字符上限', () {
    test('字符数超限时按行丢弃，保留最新内容', () {
      final buffer = WebLogBuffer(maxLines: 100, maxChars: 20);
      buffer.add('0123456789');
      buffer.add('abcdefghij');
      buffer.add('最新一行');
      expect(buffer.lines.last, '最新一行');
      expect(buffer.chars <= 20, isTrue, reason: '字符数 ${buffer.chars}');
      expect(buffer.droppedCount, greaterThan(0));
    });

    test('单行超过字符上限时至少保留这一行', () {
      final buffer = WebLogBuffer(maxLines: 100, maxChars: 10);
      buffer.add('这一行本身就超过了上限');
      expect(buffer.lines.length, 1);
    });
  });

  group('WebLogBuffer 读取与替换', () {
    test('asText 用换行连接', () {
      final buffer = WebLogBuffer();
      buffer.addAll(<String>['第一行', '第二行']);
      expect(buffer.asText(), '第一行\n第二行');
    });

    test('replaceAll 重置丢弃计数', () {
      final buffer = WebLogBuffer(maxLines: 2, maxChars: 10000);
      buffer.addAll(<String>['a', 'b', 'c']);
      expect(buffer.droppedCount, 1);
      buffer.replaceAll(<String>['x', 'y']);
      expect(buffer.lines, <String>['x', 'y']);
      expect(buffer.droppedCount, 0);
    });

    test('replaceAll 后继续追加仍受上限约束', () {
      final buffer = WebLogBuffer(maxLines: 3, maxChars: 10000);
      buffer.replaceAll(<String>['h1', 'h2']);
      buffer.add('new');
      buffer.add('newer');
      expect(buffer.lines, <String>['h2', 'new', 'newer']);
    });

    test('clear 清空内容', () {
      final buffer = WebLogBuffer();
      buffer.addAll(<String>['a', 'b']);
      buffer.clear();
      expect(buffer.isEmpty, isTrue);
      expect(buffer.asText(), '');
    });

    test('lines 返回只读视图', () {
      final buffer = WebLogBuffer();
      buffer.add('a');
      expect(() => buffer.lines.add('b'), throwsUnsupportedError);
    });
  });

  group('WebLogBuffer 参数校验', () {
    test('非正数上限抛出错误', () {
      expect(() => WebLogBuffer(maxLines: 0), throwsArgumentError);
      expect(() => WebLogBuffer(maxChars: 0), throwsArgumentError);
    });
  });
}
