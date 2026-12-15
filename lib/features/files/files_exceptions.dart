/// 目录不支持直接下载。
///
/// 下载入口按文件逐个触发，正常路径不会碰到目录；这里作为守卫，防止调用方把
/// 目录传进下载流程。用专门类型而不是异常文本，界面可以据此给出明确提示。
class DirectoryDownloadNotSupportedException implements Exception {
  const DirectoryDownloadNotSupportedException();

  @override
  String toString() => '目录不支持下载';
}
