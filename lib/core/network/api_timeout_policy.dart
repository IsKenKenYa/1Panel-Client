import '../config/api_constants.dart';

/// 端点级超时策略的单一来源。
///
/// 默认值来自 `ApiConstants`：连接、接收、发送都是 8 秒，适用于绝大多数
/// 面板 CRUD 接口。下表按“为什么需要等待”分组，覆盖那些默认值不够用的端点。
/// 新增端点时优先复用已有分组；确实需要新分组时在这里追加并写明原因，
/// 不要在调用处就地写 `Duration` 字面量。
///
/// 完整对照表见 `docs/development/api_timeout_policy.md`。
abstract final class ApiTimeoutPolicy {
  /// 默认接收超时，等于全局值。用于给调用方一个不需要导入 `ApiConstants`
  /// 的等价入口。
  static const Duration defaultConnect = Duration(seconds: ApiConstants.connectTimeout);
  static const Duration defaultReceive = Duration(seconds: ApiConstants.receiveTimeout);
  static const Duration defaultSend = Duration(seconds: ApiConstants.sendTimeout);

  /// 外部服务等待：面板把请求跳转到第三方 CDN 或外部接口，响应时间不受面板控制。
  ///
  /// 使用处：应用图标 302 跳转、GitHub 发行说明。
  static const Duration externalServiceReceive = Duration(seconds: 30);

  /// 搜索与日志查询：服务端需要遍历日志文件或做模糊匹配，耗时可随数据量增长。
  ///
  /// 使用处：SSH 登录日志搜索。
  static const Duration logQueryReceive = Duration(seconds: 30);

  /// 服务端聚合查询：接口内部汇总多个系统状态，但仍在一次交互内返回。
  ///
  /// 使用处：升级版本列表、FTP 基础信息、虚拟机环境探测。
  static const Duration aggregateQueryReceive = Duration(minutes: 2);

  /// 服务端异步任务：接口立即返回 taskID，实际工作在后台执行。
  ///
  /// 使用处：应用安装、虚拟机创建与快照、模型下载。
  static const Duration asyncTaskSend = Duration(minutes: 1);
  static const Duration asyncTaskReceive = Duration(minutes: 5);

  /// 磁盘探测：按磁盘与快照数量增长，比异步任务的固定等待更长。
  ///
  /// 使用处：虚拟机详情携带 checkDisks 时。
  static const Duration diskProbeReceive = Duration(minutes: 3);

  /// 系统状态读取：面板侧读取 sshd 等系统服务状态，部分主机响应明显慢于普通接口。
  ///
  /// 使用处：SSH 信息查询。
  static const Duration systemStatusReceive = Duration(seconds: 40);

  /// 系统状态读取的原生通道版本：同一条端点在原生侧走长连接，部分主机需要 20 秒以上，
  /// 与面板侧 40 秒分开记录，便于分别调整。
  ///
  /// 使用处：原生通道读取 SSH 信息。
  static const Duration nativeSystemStatusReceive = Duration(minutes: 6);

  /// 文件下载：连接建立较快，传输时间取决于文件大小与网络。
  ///
  /// 使用处：应用自更新下载、GitHub 发行包下载。
  static const Duration downloadConnect = Duration(seconds: 15);
  static const Duration downloadReceive = Duration(minutes: 10);

  /// 非 1Panel 面板适配器的默认超时。
  ///
  /// DPanel 等面板的单次请求普遍比 1Panel 慢，连接 10 秒、接收 15 秒、发送 10 秒。
  static const Duration externalPanelConnect = Duration(seconds: 10);
  static const Duration externalPanelReceive = Duration(seconds: 15);
  static const Duration externalPanelSend = Duration(seconds: 10);

  /// 流式响应的接收超时：`Duration.zero` 表示不设上限，由调用方的启停控制。
  static const Duration streamingReceive = Duration.zero;
}
