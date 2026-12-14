import 'write/ai_write_handlers.dart';
import 'write/app_write_handlers.dart';
import 'write/container_write_handlers.dart';
import 'write/cronjob_write_handlers.dart';
import 'write/database_write_handlers.dart';
import 'write/file_write_handlers.dart';
import 'write/firewall_write_handlers.dart';
import 'write/gateway_write_handlers.dart';
import 'write/host_write_handlers.dart';
import 'write/observability_write_handlers.dart';
import 'write/server_write_handlers.dart';
import 'write/website_balancer_write_handlers.dart';
import 'write/website_config_write_handlers.dart';
import 'write/website_write_handlers.dart';

/// 所有 Native Channel 写操作 handlers 的公开入口。
///
/// 被 [NativeChannelManager] 的 dispatch switch 调用。方法按业务域委托到
/// `write/` 下的实现文件，公开通道名称、方法签名、参数与返回结构保持不变：
/// - [NativeChannelServerWriteHandlers]：服务器配置、客户端设置、预览缓存
/// - [NativeChannelWebsiteWriteHandlers]：网站生命周期
/// - [NativeChannelWebsiteConfigWriteHandlers]：网站配置中心
/// - [NativeChannelWebsiteBalancerWriteHandlers]：网站负载均衡与域名
/// - [NativeChannelContainerWriteHandlers]：容器运行时、镜像、网络、卷与编排
/// - [NativeChannelAppWriteHandlers]：应用安装与启停、运行环境
/// - [NativeChannelFileWriteHandlers]：文件与目录、设备上传下载、容器内文件
/// - [NativeChannelCronjobWriteHandlers]：定时任务、命令库与脚本库
/// - [NativeChannelAIWriteHandlers]：AI 模型、智能体渠道、MCP 与模型下载器
/// - [NativeChannelDatabaseWriteHandlers]：数据库与备份账户、备份记录
/// - [NativeChannelFirewallWriteHandlers]：防火墙规则、转发与端口策略
/// - [NativeChannelHostWriteHandlers]：SSH、工具箱与虚拟机
/// - [NativeChannelGatewayWriteHandlers]：OpenResty 网关与证书
/// - [NativeChannelObservabilityWriteHandlers]：告警中心与监控中心
class NativeChannelWriteHandlers {
  // ── 服务器 ────────────────────────────────────────────────────────────────

  /// 切换配置存储命名空间（仅调试构建）。
  static Future<Map<String, dynamic>> useTestStorageNamespace(
          dynamic arguments) =>
      NativeChannelServerWriteHandlers.useTestStorageNamespace(arguments);

  /// 调试走查种子配置写入。
  static Future<Map<String, dynamic>> seedDebugConfig(dynamic arguments) =>
      NativeChannelServerWriteHandlers.seedDebugConfig(arguments);

  /// 新增指定面板类型的服务器配置。
  static Future<Map<String, dynamic>> addServer(dynamic arguments) =>
      NativeChannelServerWriteHandlers.addServer(arguments);

  /// 切换当前服务器。参数：`{id: String}`
  static Future<Map<String, dynamic>> connectServer(dynamic arguments) =>
      NativeChannelServerWriteHandlers.connectServer(arguments);

  /// 删除服务器配置。参数：`{id: String}`
  static Future<Map<String, dynamic>> deleteServer(dynamic arguments) =>
      NativeChannelServerWriteHandlers.deleteServer(arguments);

  /// 使用编辑表单打开时的 revision 更新服务器配置。
  static Future<Map<String, dynamic>> updateServer(dynamic arguments) =>
      NativeChannelServerWriteHandlers.updateServer(arguments);

  // ── 网站 ────────────────────────────────────────────────────────────────

  /// 切换网站运行状态。参数：`{id: int, currentStatus: String}`
  static Future<Map<String, dynamic>> toggleWebsiteStatus(dynamic arguments) =>
      NativeChannelWebsiteWriteHandlers.toggleWebsiteStatus(arguments);

  /// 删除网站。参数：`{id: int}`
  static Future<Map<String, dynamic>> deleteWebsite(dynamic arguments) =>
      NativeChannelWebsiteWriteHandlers.deleteWebsite(arguments);

  /// 网站 HTTPS 配置。
  static Future<Map<String, dynamic>> updateWebsiteHttpsConfig(
          dynamic arguments) =>
      NativeChannelWebsiteWriteHandlers.updateWebsiteHttpsConfig(arguments);

  /// 网站反向代理建/改。
  static Future<Map<String, dynamic>> updateWebsiteProxy(dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsiteProxy(arguments);

  /// 删除网站反向代理。参数：`{id: int, name: String}`。
  static Future<Map<String, dynamic>> deleteWebsiteProxy(dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.deleteWebsiteProxy(arguments);

  /// 网站反向代理启停。参数：`{id: int, name: String, status}`。
  static Future<Map<String, dynamic>> updateWebsiteProxyStatus(
          dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsiteProxyStatus(
          arguments);

  /// 网站重定向操作。
  static Future<Map<String, dynamic>> updateWebsiteRedirect(
          dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsiteRedirect(arguments);

  /// 网站伪静态保存。
  static Future<Map<String, dynamic>> updateWebsiteRewrite(dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsiteRewrite(arguments);

  /// 网站 CORS 配置。
  static Future<Map<String, dynamic>> updateWebsiteCors(dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsiteCors(arguments);

  /// 网站防盗链配置。
  static Future<Map<String, dynamic>> updateWebsiteLeech(dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsiteLeech(arguments);

  /// 网站 BasicAuth 操作。
  static Future<Map<String, dynamic>> updateWebsiteAuth(dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsiteAuth(arguments);

  /// 网站反向代理缓存配置。
  static Future<Map<String, dynamic>> updateWebsiteProxyCache(
          dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsiteProxyCache(
          arguments);

  /// 清理网站代理缓存。参数：`{id: int 必填}`。
  static Future<Map<String, dynamic>> clearWebsiteProxyCache(
          dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.clearWebsiteProxyCache(arguments);

  /// 网站真实 IP 配置。
  static Future<Map<String, dynamic>> updateWebsiteRealIP(dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsiteRealIP(arguments);

  /// 网站 TCP/UDP 转发配置。
  static Future<Map<String, dynamic>> updateWebsiteStream(dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsiteStream(arguments);

  /// 新建网站负载均衡。
  static Future<Map<String, dynamic>> createWebsiteLoadBalancer(
          dynamic arguments) =>
      NativeChannelWebsiteBalancerWriteHandlers.createWebsiteLoadBalancer(
          arguments);

  /// 修改网站负载均衡。
  static Future<Map<String, dynamic>> updateWebsiteLoadBalancer(
          dynamic arguments) =>
      NativeChannelWebsiteBalancerWriteHandlers.updateWebsiteLoadBalancer(
          arguments);

  /// 删除网站负载均衡。参数：`{websiteID: int, name: String}`。
  static Future<Map<String, dynamic>> deleteWebsiteLoadBalancer(
          dynamic arguments) =>
      NativeChannelWebsiteBalancerWriteHandlers.deleteWebsiteLoadBalancer(
          arguments);

  /// 修改负载均衡源文件。
  static Future<Map<String, dynamic>> updateWebsiteLoadBalancerFile(
          dynamic arguments) =>
      NativeChannelWebsiteBalancerWriteHandlers.updateWebsiteLoadBalancerFile(
          arguments);

  /// 网站路径 BasicAuth 操作。
  static Future<Map<String, dynamic>> updateWebsitePathAuth(
          dynamic arguments) =>
      NativeChannelWebsiteConfigWriteHandlers.updateWebsitePathAuth(arguments);

  /// 网站追加域名。参数：`{websiteID: int, domains: [Map]}`
  static Future<Map<String, dynamic>> addWebsiteDomains(dynamic arguments) =>
      NativeChannelWebsiteBalancerWriteHandlers.addWebsiteDomains(arguments);

  /// 删除网站域名。参数：`{id: int}`。
  static Future<Map<String, dynamic>> deleteWebsiteDomain(
          dynamic arguments) =>
      NativeChannelWebsiteBalancerWriteHandlers.deleteWebsiteDomain(arguments);

  /// OpenResty 未安装判定（/websites/check preCheck 返回项）。
  static bool openrestyMissingInPreCheck(List<Map<String, dynamic>> checks) =>
      NativeChannelWebsiteWriteHandlers.openrestyMissingInPreCheck(checks);

  /// 新建网站（WinUI3 网站页新建表单）。
  static Future<Map<String, dynamic>> createWebsite(dynamic arguments) =>
      NativeChannelWebsiteWriteHandlers.createWebsite(arguments);

  // ── 容器与编排 ──────────────────────────────────────────────────────────

  /// 切换容器启停状态。参数：`{id: String, state: String}`
  static Future<Map<String, dynamic>> toggleContainerState(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.toggleContainerState(arguments);

  /// 重启容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> restartContainer(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.restartContainer(arguments);

  /// 强制停止容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> killContainer(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.killContainer(arguments);

  /// 暂停容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> pauseContainer(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.pauseContainer(arguments);

  /// 恢复已暂停容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> unpauseContainer(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.unpauseContainer(arguments);

  /// 启动容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> startContainer(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.startContainer(arguments);

  /// 停止容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> stopContainer(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.stopContainer(arguments);

  /// 新建容器。
  static Future<Map<String, dynamic>> createContainer(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.createContainer(arguments);

  /// 构建镜像。
  static Future<Map<String, dynamic>> buildContainerImage(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.buildContainerImage(arguments);

  /// 推送镜像到仓库。
  static Future<Map<String, dynamic>> pushContainerImage(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.pushContainerImage(arguments);

  /// 新建镜像仓库。
  static Future<Map<String, dynamic>> createContainerRepo(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.createContainerRepo(arguments);

  /// 删除镜像仓库。参数：`{id: int}`。
  static Future<Map<String, dynamic>> deleteContainerRepo(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.deleteContainerRepo(arguments);

  /// 新建编排模版。
  static Future<Map<String, dynamic>> createContainerTemplate(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.createContainerTemplate(arguments);

  /// 删除编排模版。参数：`{id: int}`。
  static Future<Map<String, dynamic>> deleteContainerTemplate(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.deleteContainerTemplate(arguments);

  /// 停止监听端口进程。参数：`{pid: int}`。
  static Future<Map<String, dynamic>> stopListeningProcess(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.stopListeningProcess(arguments);

  /// 删除容器。参数：`{id: String}`
  static Future<Map<String, dynamic>> deleteContainer(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.deleteContainer(arguments);

  /// 删除镜像。参数：`{id: String}`。
  static Future<Map<String, dynamic>> deleteContainerImage(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.deleteContainerImage(arguments);

  /// 拉取镜像。参数：`{image: String, tag?: String}`。
  static Future<Map<String, dynamic>> pullContainerImage(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.pullContainerImage(arguments);

  /// 删除网络。参数：`{name: String}`。
  static Future<Map<String, dynamic>> deleteContainerNetwork(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.deleteContainerNetwork(arguments);

  /// 创建网络。
  static Future<Map<String, dynamic>> createContainerNetwork(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.createContainerNetwork(arguments);

  /// 删除存储卷。参数：`{name: String}`。
  static Future<Map<String, dynamic>> deleteContainerVolume(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.deleteContainerVolume(arguments);

  /// 创建存储卷。参数：`{name: String, driver?: String}`。
  static Future<Map<String, dynamic>> createContainerVolume(
          dynamic arguments) =>
      NativeChannelContainerWriteHandlers.createContainerVolume(arguments);

  /// Compose 项目操作。
  static Future<Map<String, dynamic>> composeOperate(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.composeOperate(arguments);

  /// 新建 Compose。
  static Future<Map<String, dynamic>> createCompose(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.createCompose(arguments);

  /// 编辑 Compose 配置。
  static Future<Map<String, dynamic>> updateCompose(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.updateCompose(arguments);

  /// 校验 Compose 配置。
  static Future<Map<String, dynamic>> testCompose(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.testCompose(arguments);

  /// 清理 Compose 日志。
  static Future<Map<String, dynamic>> cleanComposeLog(dynamic arguments) =>
      NativeChannelContainerWriteHandlers.cleanComposeLog(arguments);

  // ── 应用与运行环境 ──────────────────────────────────────────────────────

  /// 启动应用。参数：`{installId: int}`
  static Future<Map<String, dynamic>> startApp(dynamic arguments) =>
      NativeChannelAppWriteHandlers.startApp(arguments);

  /// 停止应用。参数：`{installId: int}`
  static Future<Map<String, dynamic>> stopApp(dynamic arguments) =>
      NativeChannelAppWriteHandlers.stopApp(arguments);

  /// 重启应用。参数：`{installId: int}`
  static Future<Map<String, dynamic>> restartApp(dynamic arguments) =>
      NativeChannelAppWriteHandlers.restartApp(arguments);

  /// 更新应用。参数：`{installId: String}`
  static Future<Map<String, dynamic>> updateApp(dynamic arguments) =>
      NativeChannelAppWriteHandlers.updateApp(arguments);

  /// 卸载应用。参数：`{installId: String}`
  static Future<Map<String, dynamic>> uninstallApp(dynamic arguments) =>
      NativeChannelAppWriteHandlers.uninstallApp(arguments);

  /// 安装应用商店应用。
  static Future<Map<String, dynamic>> installApp(dynamic arguments) =>
      NativeChannelAppWriteHandlers.installApp(arguments);

  /// 运行环境启停重启。参数：`{id: int, operation}`
  static Future<Map<String, dynamic>> operateRuntime(dynamic arguments) =>
      NativeChannelAppWriteHandlers.operateRuntime(arguments);

  // ── 文件 ────────────────────────────────────────────────────────────────

  /// 删除文件或目录。参数：`{path: String, isDir: bool?}`
  static Future<Map<String, dynamic>> deleteFile(dynamic arguments) =>
      NativeChannelFileWriteHandlers.deleteFile(arguments);

  /// 创建目录。参数：`{path: String}`
  static Future<Map<String, dynamic>> createFolder(dynamic arguments) =>
      NativeChannelFileWriteHandlers.createFolder(arguments);

  /// 重命名文件或目录。参数：`{oldPath: String, newPath: String}`
  static Future<Map<String, dynamic>> renameFile(dynamic arguments) =>
      NativeChannelFileWriteHandlers.renameFile(arguments);

  /// 从设备选择文件并上传到服务器目录。
  static Future<Map<String, dynamic>> uploadFilesFromDevice(
          dynamic arguments) =>
      NativeChannelFileWriteHandlers.uploadFilesFromDevice(arguments);

  /// 从设备选择文件并上传到容器内目录。
  static Future<Map<String, dynamic>> uploadFilesToContainer(
          dynamic arguments) =>
      NativeChannelFileWriteHandlers.uploadFilesToContainer(arguments);

  /// 删除容器内文件。参数：`{containerId: String, paths: [String]}`
  static Future<Map<String, dynamic>> deleteContainerFiles(
          dynamic arguments) =>
      NativeChannelFileWriteHandlers.deleteContainerFiles(arguments);

  /// 下载服务器文件到设备。
  static Future<Map<String, dynamic>> downloadFileToDevice(
          dynamic arguments) =>
      NativeChannelFileWriteHandlers.downloadFileToDevice(arguments);

  /// 创建空文件。
  static Future<Map<String, dynamic>> createFileHandler(dynamic arguments) =>
      NativeChannelFileWriteHandlers.createFileHandler(arguments);

  /// 重命名文件/目录。
  static Future<Map<String, dynamic>> renameFileHandler(dynamic arguments) =>
      NativeChannelFileWriteHandlers.renameFileHandler(arguments);

  /// 移动/复制文件。
  static Future<Map<String, dynamic>> moveFilesHandler(dynamic arguments) =>
      NativeChannelFileWriteHandlers.moveFilesHandler(arguments);

  /// 压缩文件。
  static Future<Map<String, dynamic>> compressFilesHandler(
          dynamic arguments) =>
      NativeChannelFileWriteHandlers.compressFilesHandler(arguments);

  /// 解压文件。
  static Future<Map<String, dynamic>> decompressFileHandler(
          dynamic arguments) =>
      NativeChannelFileWriteHandlers.decompressFileHandler(arguments);

  /// 修改文件权限。
  static Future<Map<String, dynamic>> changeFileModeHandler(
          dynamic arguments) =>
      NativeChannelFileWriteHandlers.changeFileModeHandler(arguments);

  /// 修改文件所有者。
  static Future<Map<String, dynamic>> changeFileOwnerHandler(
          dynamic arguments) =>
      NativeChannelFileWriteHandlers.changeFileOwnerHandler(arguments);

  /// 保存文件内容。
  static Future<Map<String, dynamic>> saveFileContentHandler(
          dynamic arguments) =>
      NativeChannelFileWriteHandlers.saveFileContentHandler(arguments);

  /// 收藏文件/目录。参数：`{path: String 必填}`。
  static Future<Map<String, dynamic>> addFavoriteHandler(dynamic arguments) =>
      NativeChannelFileWriteHandlers.addFavoriteHandler(arguments);

  /// 取消收藏。参数：`{id: int 必填}`。
  static Future<Map<String, dynamic>> removeFavoriteHandler(
          dynamic arguments) =>
      NativeChannelFileWriteHandlers.removeFavoriteHandler(arguments);

  /// Wget 远程下载。
  static Future<Map<String, dynamic>> wgetDownloadHandler(dynamic arguments) =>
      NativeChannelFileWriteHandlers.wgetDownloadHandler(arguments);

  // ── 定时任务、命令库与脚本库 ────────────────────────────────────────────

  /// 切换定时任务启停。参数：`{id: int, currentStatus: String}`
  static Future<Map<String, dynamic>> toggleCronJobStatus(
          dynamic arguments) =>
      NativeChannelCronjobWriteHandlers.toggleCronJobStatus(arguments);

  /// 删除定时任务。参数：`{id: int}`
  static Future<Map<String, dynamic>> deleteCronJob(dynamic arguments) =>
      NativeChannelCronjobWriteHandlers.deleteCronJob(arguments);

  /// 新建 shell 定时任务。
  static Future<Map<String, dynamic>> createCronJob(dynamic arguments) =>
      NativeChannelCronjobWriteHandlers.createCronJob(arguments);

  /// 编辑 shell 定时任务。参数：`{id: int} + 同 createCronJob`
  static Future<Map<String, dynamic>> updateCronJob(dynamic arguments) =>
      NativeChannelCronjobWriteHandlers.updateCronJob(arguments);

  /// 立即执行一次。参数：`{id: int}`
  static Future<Map<String, dynamic>> handleCronJobOnce(dynamic arguments) =>
      NativeChannelCronjobWriteHandlers.handleCronJobOnce(arguments);

  /// 命令库列表。参数：`{type?: String 默认 'command'}`
  static Future<dynamic> getCommands(dynamic arguments) =>
      NativeChannelCronjobWriteHandlers.getCommands(arguments);

  /// 新建命令。
  static Future<Map<String, dynamic>> createCommand(dynamic arguments) =>
      NativeChannelCronjobWriteHandlers.createCommand(arguments);

  /// 删除命令。参数：`{id: int}`
  static Future<Map<String, dynamic>> deleteCommand(dynamic arguments) =>
      NativeChannelCronjobWriteHandlers.deleteCommand(arguments);

  /// 分组列表（命令库下拉数据源）。
  static Future<dynamic> getGroups(dynamic arguments) =>
      NativeChannelCronjobWriteHandlers.getGroups(arguments);

  /// 批量删除脚本。参数：`{ids: [int,...]}`
  static Future<Map<String, dynamic>> deleteScripts(dynamic arguments) =>
      NativeChannelCronjobWriteHandlers.deleteScripts(arguments);

  // ── AI 与模型下载器 ─────────────────────────────────────────────────────

  /// 创建（拉取）Ollama 模型。参数：`{name: String}`
  static Future<Map<String, dynamic>> createAIModel(dynamic arguments) =>
      NativeChannelAIWriteHandlers.createAIModel(arguments);

  /// 重建 Ollama 模型。参数：`{name: String}`
  static Future<Map<String, dynamic>> recreateAIModel(dynamic arguments) =>
      NativeChannelAIWriteHandlers.recreateAIModel(arguments);

  /// 删除 Ollama 模型。参数：`{id: int}`
  static Future<Map<String, dynamic>> deleteAIModel(dynamic arguments) =>
      NativeChannelAIWriteHandlers.deleteAIModel(arguments);

  /// 发现 Ollama 安装实例。
  static Future<dynamic> getOllamaContext(dynamic arguments) =>
      NativeChannelAIWriteHandlers.getOllamaContext(arguments);

  /// 绑定 AI 服务域名。
  static Future<Map<String, dynamic>> bindAIDomain(dynamic arguments) =>
      NativeChannelAIWriteHandlers.bindAIDomain(arguments);

  /// 创建智能体渠道账号。
  static Future<Map<String, dynamic>> createAgentAccountNative(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.createAgentAccountNative(arguments);

  /// 更新智能体渠道账号。
  static Future<Map<String, dynamic>> updateAgentAccountNative(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.updateAgentAccountNative(arguments);

  /// 删除智能体渠道账号。参数：`{id: int}`
  static Future<Map<String, dynamic>> deleteAgentAccountNative(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.deleteAgentAccountNative(arguments);

  /// 从渠道供应商发现可用模型。
  static Future<Map<String, dynamic>> discoverAgentModels(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.discoverAgentModels(arguments);

  /// 创建 MCP 服务器。
  static Future<Map<String, dynamic>> createMcpServerNative(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.createMcpServerNative(arguments);

  /// 删除 MCP 服务器。参数：`{id: int}`。
  static Future<Map<String, dynamic>> deleteMcpServerNative(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.deleteMcpServerNative(arguments);

  /// MCP 服务器操作。
  static Future<Map<String, dynamic>> operateMcpServerNative(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.operateMcpServerNative(arguments);

  /// 测试 MCP 服务器连通性。参数：`{id: int}`。
  static Future<Map<String, dynamic>> testMcpConnection(dynamic arguments) =>
      NativeChannelAIWriteHandlers.testMcpConnection(arguments);

  /// 批量同步 MCP 服务器状态。参数：`{ids: int[]}`。
  static Future<Map<String, dynamic>> syncMcpStatus(dynamic arguments) =>
      NativeChannelAIWriteHandlers.syncMcpStatus(arguments);

  /// 创建智能体实例。
  static Future<Map<String, dynamic>> createAgentNative(dynamic arguments) =>
      NativeChannelAIWriteHandlers.createAgentNative(arguments);

  /// 删除智能体实例。参数：`{id: int, forceDelete?: bool}`。
  static Future<Map<String, dynamic>> deleteAgentNative(dynamic arguments) =>
      NativeChannelAIWriteHandlers.deleteAgentNative(arguments);

  /// 加载 Ollama 模型。参数：`{name: String}`。
  static Future<Map<String, dynamic>> loadOllamaModelNative(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.loadOllamaModelNative(arguments);

  /// 关闭 Ollama 模型连接。参数：`{name: String}`。
  static Future<Map<String, dynamic>> closeOllamaModelNative(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.closeOllamaModelNative(arguments);

  /// 同步 Ollama 模型列表。
  static Future<Map<String, dynamic>> syncOllamaModelsNative(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.syncOllamaModelsNative(arguments);

  /// 同步推荐模型目录。
  static Future<Map<String, dynamic>> syncModelDownloaderFeatured(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.syncModelDownloaderFeatured(arguments);

  /// 切换推荐模型自动同步。参数：`{enabled: bool}`。
  static Future<Map<String, dynamic>> setModelDownloaderFeaturedSync(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.setModelDownloaderFeaturedSync(arguments);

  /// 提交模型下载。
  static Future<Map<String, dynamic>> downloadModel(dynamic arguments) =>
      NativeChannelAIWriteHandlers.downloadModel(arguments);

  /// 取消下载任务。参数：`{id: int, withFile?: bool}`
  static Future<Map<String, dynamic>> cancelModelTask(dynamic arguments) =>
      NativeChannelAIWriteHandlers.cancelModelTask(arguments);

  /// 重试下载任务。参数：`{id: int}`
  static Future<Map<String, dynamic>> retryModelTask(dynamic arguments) =>
      NativeChannelAIWriteHandlers.retryModelTask(arguments);

  /// 移除下载任务记录。参数：`{id: int, withFile?: bool}`
  static Future<Map<String, dynamic>> removeModelTask(dynamic arguments) =>
      NativeChannelAIWriteHandlers.removeModelTask(arguments);

  /// 删除本地模型。
  static Future<Map<String, dynamic>> deleteLocalModel(dynamic arguments) =>
      NativeChannelAIWriteHandlers.deleteLocalModel(arguments);

  /// 保存下载设置。
  static Future<Map<String, dynamic>> updateModelDownloaderSettings(
          dynamic arguments) =>
      NativeChannelAIWriteHandlers.updateModelDownloaderSettings(arguments);

  // ── 数据库与备份 ────────────────────────────────────────────────────────

  /// 检测或解绑远程数据库。
  static Future<Map<String, dynamic>> remoteDatabaseUnbind(
    dynamic arguments, {
    required bool confirm,
  }) =>
      NativeChannelDatabaseWriteHandlers.remoteDatabaseUnbind(
        arguments,
        confirm: confirm,
      );

  /// 新建数据库。
  static Future<Map<String, dynamic>> createDatabase(dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.createDatabase(arguments);

  /// 删除数据库。参数：`{scope, lookupName?|name, engine?, source?, id?}`
  static Future<Map<String, dynamic>> deleteDatabase(dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.deleteDatabase(arguments);

  /// 修改数据库描述。
  static Future<Map<String, dynamic>> updateDatabaseDescription(
          dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.updateDatabaseDescription(arguments);

  /// 修改数据库密码。
  static Future<Map<String, dynamic>> changeDatabasePassword(
          dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.changeDatabasePassword(arguments);

  /// 恢复备份记录。
  static Future<Map<String, dynamic>> restoreBackup(dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.restoreBackup(arguments);

  /// 删除备份记录。
  static Future<Map<String, dynamic>> deleteBackup(dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.deleteBackup(arguments);

  /// 新建备份账户。
  static Future<Map<String, dynamic>> createBackupAccount(
          dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.createBackupAccount(arguments);

  /// 修改备份账户。参数：`{id: int 必填} + 同 createBackupAccount`
  static Future<Map<String, dynamic>> updateBackupAccount(
          dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.updateBackupAccount(arguments);

  /// 删除备份账户。参数：`{id: int 必填}`
  static Future<Map<String, dynamic>> deleteBackupAccount(
          dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.deleteBackupAccount(arguments);

  /// 检测备份账户连通性。参数同 createBackupAccount。
  static Future<Map<String, dynamic>> checkBackupAccount(
          dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.checkBackupAccount(arguments);

  /// 下载备份记录到设备。
  static Future<Map<String, dynamic>> downloadBackupRecord(
          dynamic arguments) =>
      NativeChannelDatabaseWriteHandlers.downloadBackupRecord(arguments);

  // ── 防火墙 ────────────────────────────────────────────────────────────────

  /// 添加防火墙端口规则。
  static Future<Map<String, dynamic>> addFirewallRule(dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.addFirewallRule(arguments);

  /// 使用列表标识或旧版规则字段删除防火墙规则。
  static Future<Map<String, dynamic>> deleteFirewallRule(dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.deleteFirewallRule(arguments);

  /// 防火墙启停重启。
  static Future<Map<String, dynamic>> operateFirewall(dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.operateFirewall(arguments);

  /// 更新端口规则。参数：`{oldRule: Map, newRule: Map}`。
  static Future<Map<String, dynamic>> updateFirewallPortRule(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.updateFirewallPortRule(arguments);

  /// 更新 IP 规则。参数：`{oldRule: Map, newRule: Map}`。
  static Future<Map<String, dynamic>> updateFirewallIpRule(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.updateFirewallIpRule(arguments);

  /// 更新规则描述。
  static Future<Map<String, dynamic>> updateFirewallRuleDescription(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.updateFirewallRuleDescription(
          arguments);

  /// 启用转发。参数：`{taskID?, backupFile?}`
  static Future<Map<String, dynamic>> enableFirewallForward(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.enableFirewallForward(arguments);

  /// 转发规则操作。参数：`{rules: [Map], import?: bool}`
  static Future<Map<String, dynamic>> operateFirewallForwardRules(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.operateFirewallForwardRules(arguments);

  /// Docker 端口守卫操作。
  static Future<Map<String, dynamic>> operateFirewallDockerGuard(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.operateFirewallDockerGuard(arguments);

  /// Docker 端口策略批量写入。
  static Future<Map<String, dynamic>> upsertFirewallDockerPolicies(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.upsertFirewallDockerPolicies(
          arguments);

  /// Docker 端口策略批量删除。参数：`{uuids: [String]}`
  static Future<Map<String, dynamic>> deleteFirewallDockerPolicies(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.deleteFirewallDockerPolicies(
          arguments);

  /// IPv6 防火墙开关。参数：`{enabled: bool}`
  static Future<Map<String, dynamic>> updateFirewallIPv6(dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.updateFirewallIPv6(arguments);

  /// 防火墙后端操作。参数：`{backend, operation, subsystem}`
  static Future<Map<String, dynamic>> operateFirewallBackend(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.operateFirewallBackend(arguments);

  /// 创建端口白名单。参数：`{rule: Map}`
  static Future<Map<String, dynamic>> createFirewallWhitelist(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.createFirewallWhitelist(arguments);

  /// 更新端口白名单。参数：`{oldRule: Map, rule: Map}`
  static Future<Map<String, dynamic>> updateFirewallWhitelist(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.updateFirewallWhitelist(arguments);

  /// 删除端口白名单。参数：`{rule: Map}`
  static Future<Map<String, dynamic>> deleteFirewallWhitelist(
          dynamic arguments) =>
      NativeChannelFirewallWriteHandlers.deleteFirewallWhitelist(arguments);

  // ── 主机（SSH、工具箱、虚拟机）──────────────────────────────────────────

  /// SSH 服务操作。参数：`{operation: 'start'|'stop'|'restart'}`
  static Future<Map<String, dynamic>> operateSsh(dynamic arguments) =>
      NativeChannelHostWriteHandlers.operateSsh(arguments);

  /// 保存 SSH 原始配置。参数：`{value: String}`
  static Future<Map<String, dynamic>> saveSshConfig(dynamic arguments) =>
      NativeChannelHostWriteHandlers.saveSshConfig(arguments);

  /// DNS 连通性校验（非破坏）。参数：`{dns: String}`
  static Future<Map<String, dynamic>> verifyToolboxDns(dynamic arguments) =>
      NativeChannelHostWriteHandlers.verifyToolboxDns(arguments);

  /// 启用虚拟机运行环境。
  static Future<Map<String, dynamic>> enableVmEnvironment(
          dynamic arguments) =>
      NativeChannelHostWriteHandlers.enableVmEnvironment(arguments);

  /// 同步虚拟机列表。
  static Future<Map<String, dynamic>> syncVms(dynamic arguments) =>
      NativeChannelHostWriteHandlers.syncVms(arguments);

  /// 虚拟机电源操作。
  static Future<Map<String, dynamic>> operateVm(dynamic arguments) =>
      NativeChannelHostWriteHandlers.operateVm(arguments);

  /// 创建虚拟机快照。
  static Future<Map<String, dynamic>> createVmSnapshot(dynamic arguments) =>
      NativeChannelHostWriteHandlers.createVmSnapshot(arguments);

  /// 恢复虚拟机快照。
  static Future<Map<String, dynamic>> recoverVmSnapshot(dynamic arguments) =>
      NativeChannelHostWriteHandlers.recoverVmSnapshot(arguments);

  /// 删除虚拟机快照。
  static Future<Map<String, dynamic>> deleteVmSnapshot(dynamic arguments) =>
      NativeChannelHostWriteHandlers.deleteVmSnapshot(arguments);

  // ── 网关与证书 ──────────────────────────────────────────────────────────

  /// 保存 OpenResty 配置源文本。参数：`{content: String 非空}`
  static Future<Map<String, dynamic>> updateOpenrestyConfig(
          dynamic arguments) =>
      NativeChannelGatewayWriteHandlers.updateOpenrestyConfig(arguments);

  /// 面板 SSL 信息。
  static Future<dynamic> getPanelSslInfo(dynamic arguments) =>
      NativeChannelGatewayWriteHandlers.getPanelSslInfo(arguments);

  /// 网站证书列表（核心字段）。
  static Future<dynamic> getWebsiteCertificates(dynamic arguments) =>
      NativeChannelGatewayWriteHandlers.getWebsiteCertificates(arguments);

  /// OpenResty 默认 HTTPS 跳转开关。
  static Future<Map<String, dynamic>> updateOpenrestyHttps(
          dynamic arguments) =>
      NativeChannelGatewayWriteHandlers.updateOpenrestyHttps(arguments);

  /// 上传证书（粘贴形态）。
  static Future<Map<String, dynamic>> uploadCertificate(dynamic arguments) =>
      NativeChannelGatewayWriteHandlers.uploadCertificate(arguments);

  /// 应用（申请/续签）证书。参数：`{id: int 必填}`
  static Future<Map<String, dynamic>> applyCertificate(dynamic arguments) =>
      NativeChannelGatewayWriteHandlers.applyCertificate(arguments);

  /// 删除证书。参数：`{id: int 必填}`
  static Future<Map<String, dynamic>> deleteWebsiteCertificate(
          dynamic arguments) =>
      NativeChannelGatewayWriteHandlers.deleteWebsiteCertificate(arguments);

  // ── 告警与监控 ──────────────────────────────────────────────────────────

  /// 创建告警任务。
  static Future<Map<String, dynamic>> createAlertRule(dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.createAlertRule(arguments);

  /// 更新告警任务。
  static Future<Map<String, dynamic>> updateAlertRule(dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.updateAlertRule(arguments);

  /// 删除告警任务。参数：`{id: int}`。
  static Future<Map<String, dynamic>> deleteAlertRule(dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.deleteAlertRule(arguments);

  /// 启用或停用告警任务。参数：`{id: int, enable: bool}`。
  static Future<Map<String, dynamic>> toggleAlertRule(dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.toggleAlertRule(arguments);

  /// 清空告警日志。参数：`{}`。
  static Future<Map<String, dynamic>> cleanAlertLogs(dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.cleanAlertLogs(arguments);

  /// 保存通知渠道。
  static Future<Map<String, dynamic>> saveAlertChannel(dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.saveAlertChannel(arguments);

  /// 删除通知渠道。参数：`{id: int}`。
  static Future<Map<String, dynamic>> deleteAlertChannel(dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.deleteAlertChannel(arguments);

  /// 启用或停用通知渠道。参数：`{id: int, enable: bool}`。
  static Future<Map<String, dynamic>> toggleAlertChannel(dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.toggleAlertChannel(arguments);

  /// 测试通知渠道。参数与保存渠道相同。
  static Future<Map<String, dynamic>> testAlertChannel(dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.testAlertChannel(arguments);

  /// 保存监控设置。
  static Future<Map<String, dynamic>> updateMonitoringSettings(
          dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.updateMonitoringSettings(
          arguments);

  /// 清理监控历史数据。参数：`{}`。
  static Future<Map<String, dynamic>> cleanMonitoringData(
          dynamic arguments) =>
      NativeChannelObservabilityWriteHandlers.cleanMonitoringData(arguments);

  // ── 设置与缓存 ──────────────────────────────────────────────────────────

  /// 清除文件预览的内存和磁盘缓存。无参数。
  static Future<Map<String, dynamic>> clearCache(dynamic arguments) =>
      NativeChannelServerWriteHandlers.clearCache(arguments);

  /// 写客户端偏好（供 WinUI3 原生宿主切换渲染模式/语言）。
  static Future<Map<String, dynamic>> updateSetting(dynamic arguments) =>
      NativeChannelServerWriteHandlers.updateSetting(arguments);
}
