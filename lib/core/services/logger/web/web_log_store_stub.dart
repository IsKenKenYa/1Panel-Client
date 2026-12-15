/// 非 Web 平台的占位实现。
///
/// 桌面与移动端把日志写入文件，调用方用 `kIsWeb` 区分，不会走到这里。
class BrowserLogStore {
  const BrowserLogStore();

  static const BrowserLogStore instance = BrowserLogStore();

  Future<List<String>> readAll() async =>
      throw UnsupportedError('浏览器日志持久化只在 Web 平台可用');

  Future<void> write(List<String> lines) async =>
      throw UnsupportedError('浏览器日志持久化只在 Web 平台可用');

  Future<void> clear() async =>
      throw UnsupportedError('浏览器日志持久化只在 Web 平台可用');
}
