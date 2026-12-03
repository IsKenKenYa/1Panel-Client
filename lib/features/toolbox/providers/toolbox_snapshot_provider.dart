import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';

/// 工具箱面板类 Provider 的统一骨架：读取数据、执行变更、记录失败原因。
///
/// 每个面板（设备、FTP、病毒扫描、防火墙等）的读取与变更流程高度一致：进入请求
/// 时置忙、成功后把数据交给界面、失败时记日志并翻译成用户可读文案。骨架集中在这里
/// 之后，各面板只管「从哪里取数据」「取了之后写进哪个字段」。
abstract class ToolboxSnapshotProvider extends ChangeNotifier
    with SafeChangeNotifier {
  int _generation = 0;
  bool _isLoading = false;
  bool _hasSnapshot = false;
  bool _isMutating = false;
  String? _loadError;
  String? _mutationError;

  bool get isLoading => _isLoading;
  bool get hasSnapshot => _hasSnapshot;

  /// 最近一次失败的用户可读文案，变更失败优先于读取失败。
  String? get error => _mutationError ?? _loadError;

  /// 最近一次读取失败的用户可读文案。
  String? get loadError => _loadError;

  bool get isMutating => _isMutating;

  @protected
  Future<void> loadSnapshot<T>({
    required Future<T> Function() fetch,
    required void Function(T) apply,
    required String logPackage,
    String logMessage = '读取工具数据失败',
    bool silent = false,
  }) async {
    if (isDisposed) return;
    final generation = ++_generation;
    _isLoading = !silent;
    _loadError = null;
    _mutationError = null;
    notifyListeners();
    try {
      final snapshot = await fetch();
      if (isDisposed || generation != _generation) return;
      apply(snapshot);
      _hasSnapshot = true;
    } catch (error, stackTrace) {
      if (isDisposed || generation != _generation) return;
      appLogger.eWithPackage(
        logPackage,
        logMessage,
        error: error,
        stackTrace: stackTrace,
      );
      _loadError = ErrorMessageUtils.userFacingMessage(error);
    } finally {
      if (!isDisposed && generation == _generation) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// 变更成功后重新读取数据。默认不重新读取。
  @protected
  Future<void> reloadAfterMutation() async {}

  /// 执行一次变更：置忙、执行、可选重新读取、失败时记录原因。
  ///
  /// 返回是否成功，界面据此选择成功提示还是失败提示。
  @protected
  Future<bool> runMutation({
    required Future<void> Function() action,
    required String logPackage,
    String logMessage = '写入工具数据失败',
    bool reload = true,
  }) async {
    if (isDisposed) return false;
    _isMutating = true;
    _mutationError = null;
    notifyListeners();
    try {
      await action();
      if (reload) {
        await reloadAfterMutation();
      }
      return true;
    } catch (error, stackTrace) {
      recordFailure(
        error,
        logPackage: logPackage,
        logMessage: logMessage,
        stackTrace: stackTrace,
      );
      return false;
    } finally {
      if (!isDisposed) {
        _isMutating = false;
        notifyListeners();
      }
    }
  }

  /// 记录一次失败：写日志并把异常翻译成用户可读文案。
  @protected
  void recordFailure(
    Object error, {
    required String logPackage,
    required String logMessage,
    StackTrace? stackTrace,
  }) {
    appLogger.eWithPackage(
      logPackage,
      logMessage,
      error: error,
      stackTrace: stackTrace,
    );
    _mutationError = ErrorMessageUtils.userFacingMessage(error);
  }

  /// 清除上一次的失败文案。
  @protected
  void clearFailure() {
    _mutationError = null;
  }
}
