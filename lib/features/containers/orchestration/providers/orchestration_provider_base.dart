import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';

/// 编排模块 Provider 的共同骨架。
///
/// 五个 Provider（镜像、网络、卷、Compose 项目、套用模板）原来各自复制同一段
/// 状态流转：进入时置加载中并清空错误，成功时刷新列表，失败时把异常转成用户
/// 可见文案。这段流程写在这里，各 Provider 只负责「取什么数据」与「执行什么
/// 动作」。
abstract class OrchestrationProviderBase extends ChangeNotifier
    with SafeChangeNotifier {
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// 进入一次加载：置加载中并清空错误。
  @protected
  void beginLoad() {
    _isLoading = true;
    _error = null;
    notifyListeners();
  }

  /// 结束一次加载：清掉加载中并通知界面。
  @protected
  void finishLoad() {
    _isLoading = false;
    notifyListeners();
  }

  /// 记录一次失败文案，不改变加载状态。
  @protected
  void setLoadError(Object error) {
    _error = ErrorMessageUtils.userFacingMessage(error);
  }

  /// 执行一次列表加载：进入时置加载中，结束时无论成败都清掉加载中。
  @protected
  Future<void> runLoad(Future<void> Function() action) async {
    beginLoad();
    try {
      await action();
    } catch (error) {
      setLoadError(error);
    } finally {
      finishLoad();
    }
  }

  /// 执行一次写操作，可选在成功后刷新列表。
  ///
  /// [showLoading] 为 false 时不改加载中状态，对应原实现里那些只做校验或只写
  /// 一次就返回的方法。
  @protected
  Future<bool> runMutation({
    required Future<void> Function() action,
    Future<void> Function()? reload,
    bool showLoading = true,
  }) async {
    if (showLoading) {
      beginLoad();
    }
    try {
      await action();
      if (reload != null) {
        await reload();
      }
      return true;
    } catch (error) {
      setLoadError(error);
      if (showLoading) {
        _isLoading = false;
      }
      notifyListeners();
      return false;
    }
  }

  /// 记录一次失败并通知界面，用于不经过加载态的查询类动作。
  @protected
  void recordError(Object error) {
    setLoadError(error);
    notifyListeners();
  }

  /// 切换服务器时把加载中与错误清空，由各 Provider 先清掉自己的数据。
  @protected
  void resetStateForServer() {
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}
