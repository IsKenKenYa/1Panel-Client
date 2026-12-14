import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/repositories/alert_repository.dart';
import '../../../data/models/alert_models.dart';

/// 告警中心状态。
///
/// 三块（任务、日志、渠道）各自持有分页数据与筛选条件；写操作统一经
/// [_mutate] 标记变更中状态，错误向上抛出供界面展示。
class AlertProvider extends ChangeNotifier with SafeChangeNotifier {
  AlertProvider({AlertRepository? repository})
      : _repository = repository ?? AlertRepository();

  final AlertRepository _repository;

  // ==================== 任务 ====================

  List<AlertInfo> _rules = const <AlertInfo>[];
  int _ruleTotal = 0;
  int _rulePage = 1;
  String? _ruleType;
  String? _ruleStatus;
  bool _ruleLoading = false;
  String? _ruleError;

  // ==================== 日志 ====================

  List<AlertLog> _logs = const <AlertLog>[];
  int _logTotal = 0;
  int _logPage = 1;
  String? _logStatus;
  bool _logLoading = false;
  String? _logError;

  // ==================== 渠道 ====================

  List<AlertConfigInfo> _channels = const <AlertConfigInfo>[];
  List<AlertConfigInfo> _channelPageItems = const <AlertConfigInfo>[];
  int _channelPage = 1;
  int _channelTotal = 0;
  bool _channelLoading = false;
  String? _channelError;

  List<AlertConfigInfo> get channelPageItems => _channelPageItems;
  int get channelPage => _channelPage;
  int get channelTotal => _channelTotal;

  // ==================== 目标选项 ====================

  List<AlertDisk> _disks = const <AlertDisk>[];
  List<AlertClam> _clams = const <AlertClam>[];
  List<AlertCronJob> _cronJobs = const <AlertCronJob>[];

  bool _isMutating = false;

  List<AlertInfo> get rules => _rules;
  int get ruleTotal => _ruleTotal;
  int get rulePage => _rulePage;
  String? get ruleType => _ruleType;
  String? get ruleStatus => _ruleStatus;
  bool get ruleLoading => _ruleLoading;
  String? get ruleError => _ruleError;

  List<AlertLog> get logs => _logs;
  int get logTotal => _logTotal;
  int get logPage => _logPage;
  String? get logStatus => _logStatus;
  bool get logLoading => _logLoading;
  String? get logError => _logError;

  List<AlertConfigInfo> get channels => _channels;
  bool get channelLoading => _channelLoading;
  String? get channelError => _channelError;

  List<AlertDisk> get disks => _disks;
  List<AlertClam> get clams => _clams;
  List<AlertCronJob> get cronJobs => _cronJobs;

  bool get isMutating => _isMutating;

  /// 渠道配置按类型分组；告警任务的告警方式下拉直接使用该集合。
  List<AlertConfigInfo> get enabledChannels =>
      _channels.where((channel) => channel.status != 'Disable').toList();

  Future<void> onServerChanged() async {
    _repository.resetForServerChange();
    _rules = const <AlertInfo>[];
    _logs = const <AlertLog>[];
    _channels = const <AlertConfigInfo>[];
    _disks = const <AlertDisk>[];
    _clams = const <AlertClam>[];
    _cronJobs = const <AlertCronJob>[];
    _ruleError = null;
    _logError = null;
    _channelError = null;
    notifyListeners();
    await loadAll();
  }

  Future<void> loadAll({bool forceRefresh = false}) async {
    await Future.wait(<Future<void>>[
      loadRules(forceRefresh: forceRefresh),
      loadLogs(forceRefresh: forceRefresh),
      loadChannels(forceRefresh: forceRefresh),
      loadChannelPage(reset: true, forceRefresh: forceRefresh),
    ]);
  }

  // ==================== 任务 ====================

  Future<void> loadRules({int page = 1, bool forceRefresh = false}) async {
    if (isDisposed) return;
    _ruleLoading = true;
    _ruleError = null;
    _rulePage = page;
    notifyListeners();
    try {
      final result = await _repository.searchAlerts(
        page: page,
        type: _ruleType,
        status: _ruleStatus,
        forceRefresh: forceRefresh,
      );
      _rules = result.items;
      _ruleTotal = result.total;
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'features.alert.provider',
        'loadRules failed',
        error: error,
        stackTrace: stackTrace,
      );
      _rules = const <AlertInfo>[];
      _ruleError = ErrorMessageUtils.userFacingMessage(error);
    } finally {
      if (!isDisposed) {
        _ruleLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> setRuleType(String? type) async {
    _ruleType = type;
    await loadRules();
  }

  Future<void> setRuleStatus(String? status) async {
    _ruleStatus = status;
    await loadRules();
  }

  Future<void> createRule(AlertCreate request) async {
    await _mutate(() async {
      await _repository.createAlert(request);
      await loadRules();
    });
  }

  Future<void> updateRule(AlertUpdate request) async {
    await _mutate(() async {
      await _repository.updateAlert(request);
      await loadRules();
    });
  }

  Future<void> deleteRule(int id) async {
    await _mutate(() async {
      await _repository.deleteAlert(id);
      await loadRules();
    });
  }

  Future<void> toggleRule(int id, bool enable) async {
    await _mutate(() async {
      await _repository.updateAlertStatus(id, enable ? 'Enable' : 'Disable');
      await loadRules();
    });
  }

  // ==================== 目标选项 ====================

  Future<void> loadTargetOptions() async {
    try {
      final results = await Future.wait(<Future<Object>>[
        _repository.listDisks(),
        _repository.listClams(),
        _repository.listCronJobs(),
      ]);
      if (isDisposed) return;
      _disks = results[0] as List<AlertDisk>;
      _clams = results[1] as List<AlertClam>;
      _cronJobs = results[2] as List<AlertCronJob>;
      notifyListeners();
    } catch (error, stackTrace) {
      appLogger.wWithPackage(
        'features.alert.provider',
        'loadTargetOptions failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  // ==================== 日志 ====================

  Future<void> loadLogs({int page = 1, bool forceRefresh = false}) async {
    if (isDisposed) return;
    _logLoading = true;
    _logError = null;
    _logPage = page;
    notifyListeners();
    try {
      final result = await _repository.searchLogs(
        page: page,
        status: _logStatus,
        forceRefresh: forceRefresh,
      );
      _logs = result.items;
      _logTotal = result.total;
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'features.alert.provider',
        'loadLogs failed',
        error: error,
        stackTrace: stackTrace,
      );
      _logs = const <AlertLog>[];
      _logError = ErrorMessageUtils.userFacingMessage(error);
    } finally {
      if (!isDisposed) {
        _logLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> setLogStatus(String? status) async {
    _logStatus = status;
    await loadLogs();
  }

  Future<void> cleanLogs() async {
    await _mutate(() async {
      await _repository.cleanLogs();
      await loadLogs();
    });
  }

  // ==================== 渠道 ====================

  Future<void> loadChannels({bool forceRefresh = false}) async {
    if (isDisposed) return;
    _channelLoading = true;
    _channelError = null;
    notifyListeners();
    try {
      _channels = await _repository.listConfigs(forceRefresh: forceRefresh);
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'features.alert.provider',
        'loadChannels failed',
        error: error,
        stackTrace: stackTrace,
      );
      _channels = const <AlertConfigInfo>[];
      _channelError = ErrorMessageUtils.userFacingMessage(error);
    } finally {
      if (!isDisposed) {
        _channelLoading = false;
        notifyListeners();
      }
    }
  }

  /// 分页读取通知渠道列表；[reset] 为真时从第一页重新读取。
  Future<void> loadChannelPage({
    bool reset = false,
    bool forceRefresh = false,
  }) async {
    if (isDisposed) return;
    final page = reset ? 1 : _channelPage + 1;
    if (!reset && _channelPageItems.length >= _channelTotal) return;
    _channelLoading = true;
    _channelError = null;
    notifyListeners();
    try {
      final result = await _repository.searchConfigs(
        page: page,
        forceRefresh: forceRefresh,
      );
      _channelPage = page;
      _channelTotal = result.total;
      _channelPageItems =
          reset ? result.items : <AlertConfigInfo>[..._channelPageItems, ...result.items];
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'features.alert.provider',
        'loadChannelPage failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (reset) {
        _channelPageItems = const <AlertConfigInfo>[];
      }
      _channelError = ErrorMessageUtils.userFacingMessage(error);
    } finally {
      if (!isDisposed) {
        _channelLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> saveChannel(AlertConfigUpdate request) async {
    await _mutate(() async {
      await _repository.saveConfig(request);
      await loadChannels();
      await loadChannelPage(reset: true);
    });
  }

  Future<void> deleteChannel(int id) async {
    await _mutate(() async {
      await _repository.deleteConfig(id);
      await loadChannels();
      await loadChannelPage(reset: true);
    });
  }

  Future<void> toggleChannel(int id, bool enable) async {
    await _mutate(() async {
      await _repository.updateConfigStatus(id, enable ? 'Enable' : 'Disable');
      await loadChannels();
    });
  }

  Future<AlertConfigTestResult> testChannel(AlertConfigTest request) async {
    return _repository.testConfig(request);
  }

  Future<T> _mutate<T>(Future<T> Function() action) async {
    if (isDisposed) throw StateError('Provider 已释放');
    _isMutating = true;
    notifyListeners();
    try {
      return await action();
    } finally {
      if (!isDisposed) {
        _isMutating = false;
        notifyListeners();
      }
    }
  }
}
