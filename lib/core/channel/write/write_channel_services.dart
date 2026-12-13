import '../../../features/apps/app_service.dart';
import '../../../features/containers/container_service.dart';

/// 写通道共享的功能层服务入口。
///
/// 应用服务被应用域、AI 发现流与建站预处理共同使用；容器服务同时服务容器域
/// 与容器内文件写操作。集中在此声明后，`core -> features` 的依赖面只保留一处，
/// 各业务域通过这里的入口取服务，避免同一依赖在多个域里重复声明。
AppService writeAppService() => AppService();

ContainerService writeContainerService() => ContainerService();
