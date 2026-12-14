import '../../services/apps/app_service.dart';
import '../../services/containers/container_service.dart';

/// 写通道共享的服务入口。
///
/// 应用服务被应用域、AI 发现流与建站预处理共同使用；容器服务同时服务容器域
/// 与容器内文件写操作。集中在此声明后，各业务域通过这里的入口取服务。
AppService writeAppService() => AppService();

ContainerService writeContainerService() => ContainerService();
