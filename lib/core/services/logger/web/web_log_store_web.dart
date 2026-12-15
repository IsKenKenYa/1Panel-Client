import 'package:hive_flutter/hive_flutter.dart';

/// 浏览器日志持久化，底层是 Hive 的 IndexedDB 存储。
///
/// 整份日志以字符串列表保存，由 `LogFileManagerService` 按节流写入，
/// 刷新页面后仍能读到刷新前的日志。
class BrowserLogStore {
  const BrowserLogStore();

  static const BrowserLogStore instance = BrowserLogStore();
  static const String _boxName = 'onepanel_web_logs';
  static const String _linesKey = 'lines';

  Future<Box<dynamic>> _openBox() async {
    await Hive.initFlutter();
    if (Hive.isBoxOpen(_boxName)) {
      return Hive.box(_boxName);
    }
    return Hive.openBox<dynamic>(_boxName);
  }

  Future<List<String>> readAll() async {
    final box = await _openBox();
    final raw = box.get(_linesKey);
    if (raw is List) {
      return raw.whereType<String>().toList(growable: false);
    }
    return const <String>[];
  }

  Future<void> write(List<String> lines) async {
    final box = await _openBox();
    await box.put(_linesKey, lines);
  }

  Future<void> clear() async {
    final box = await _openBox();
    await box.delete(_linesKey);
  }
}
