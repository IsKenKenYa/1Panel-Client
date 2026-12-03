/// Web 端日志的内存环形缓冲。
///
/// 浏览器无法直接写文件，日志先进入这里，再由 `BrowserLogStore` 定期写入
/// IndexedDB。缓冲按行数与字符数双重上限裁剪，避免长时间运行把内存占满。
class WebLogBuffer {
  WebLogBuffer({this.maxLines = 2000, this.maxChars = 512 * 1024}) {
    if (maxLines <= 0) {
      throw ArgumentError.value(maxLines, 'maxLines', '必须为正数');
    }
    if (maxChars <= 0) {
      throw ArgumentError.value(maxChars, 'maxChars', '必须为正数');
    }
  }

  final int maxLines;
  final int maxChars;

  final List<String> _lines = <String>[];
  int _chars = 0;
  int _dropped = 0;

  List<String> get lines => List<String>.unmodifiable(_lines);

  /// 因上限被丢弃的行数，用于判断缓冲是否已经覆盖更早的历史。
  int get droppedCount => _dropped;

  int get length => _lines.length;

  int get chars => _chars;

  bool get isEmpty => _lines.isEmpty;

  void add(String line) {
    _append(line);
    _trim();
  }

  void addAll(Iterable<String> lines) {
    for (final line in lines) {
      _append(line);
    }
    _trim();
  }

  /// 用持久化中读到的历史替换当前内容，并立即按上限裁剪。
  void replaceAll(Iterable<String> lines) {
    _lines.clear();
    _chars = 0;
    _dropped = 0;
    addAll(lines);
  }

  String asText() => _lines.join('\n');

  void clear() {
    _lines.clear();
    _chars = 0;
    _dropped = 0;
  }

  void _append(String line) {
    _lines.add(line);
    _chars += line.length + 1;
  }

  void _trim() {
    // 至少保留最新一行：单行超长时也让它留在缓冲里，便于看到最后一条日志。
    while (_lines.length > 1 &&
        (_lines.length > maxLines || _chars > maxChars)) {
      final removed = _lines.removeAt(0);
      _chars -= removed.length + 1;
      _dropped++;
    }
  }
}
