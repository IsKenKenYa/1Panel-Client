import '../network/api_client_manager.dart';

/// 权限解析入口。当前没有服务传入实现，等 `app_service.dart` 的在途改动提交后
/// 与本参数一起删除。
typedef PermissionResolver = Future<bool> Function(String permission);

/// 业务服务的公共入口：持有当前连接的 API 客户端管理器，并给所有对外方法
/// 一个统一的调用位置。
///
/// 历史版本还提供内存缓存、权限校验与生命周期钩子。核查后发现三者都没有
/// 调用方：缓存只在它自己的测试里被使用，权限解析没有任何服务传入实现，
/// `init`、`dispose` 也没有服务实现或调用。这些能力已删除，避免后续开发
/// 误以为存在统一的缓存与权限机制。
class BaseComponent {
  BaseComponent({
    ApiClientManager? clientManager,
    PermissionResolver? permissionResolver,
  }) : clientManager = clientManager ?? ApiClientManager.instance;

  final ApiClientManager clientManager;

  /// 统一的调用外壳。当前只负责执行动作，保留这一层是为了让七个服务共用
  /// 同一个进入点；等这些服务的调用点迁移完成后，这一层会一起删除。
  Future<T> runGuarded<T>(Future<T> Function() action) => action();
}
