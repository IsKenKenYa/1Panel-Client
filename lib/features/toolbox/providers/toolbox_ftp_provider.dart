import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/features/toolbox/services/toolbox_ftp_service.dart';

import 'toolbox_snapshot_provider.dart';

class ToolboxFtpProvider extends ToolboxSnapshotProvider {
  ToolboxFtpProvider({ToolboxFtpService? service})
      : _service = service ?? ToolboxFtpService();

  final ToolboxFtpService _service;

  static const int _pageSize = PagedQuery.mediumPageSize;

  bool _isSyncing = false;
  String _keyword = '';
  int _page = 1;
  bool _hasMoreUsers = false;
  FtpBaseInfo _baseInfo = const FtpBaseInfo();
  List<FtpInfo> _users = const <FtpInfo>[];

  bool get isSyncing => _isSyncing;
  bool get isBusy => _isSyncing || isMutating;
  String get keyword => _keyword;
  int get page => _page;
  bool get hasMoreUsers => _hasMoreUsers;
  FtpBaseInfo get baseInfo => _baseInfo;
  List<FtpInfo> get users => _users;
  PageResult<Map<String, dynamic>>? _ftpLogs;
  PageResult<Map<String, dynamic>>? get ftpLogs => _ftpLogs;

  Future<void> load({bool silent = false}) {
    clearFailure();
    return loadSnapshot(
      fetch: () => _service.loadSnapshot(
        page: _page,
        pageSize: _pageSize,
        keyword: _keyword.isEmpty ? null : _keyword,
      ),
      apply: (snapshot) {
        _baseInfo = snapshot.baseInfo;
        _users = snapshot.users;
        _hasMoreUsers = snapshot.users.length >= _pageSize;
      },
      logPackage: 'features.toolbox.providers.toolbox_ftp',
      logMessage: 'load ftp failed',
      silent: silent,
    );
  }

  void setKeyword(String keyword) {
    _keyword = keyword.trim();
    _page = 1;
    notifyListeners();
  }

  Future<void> nextPage() async {
    if (!_hasMoreUsers) {
      return;
    }
    _page += 1;
    await load();
  }

  Future<void> previousPage() async {
    if (_page <= 1) {
      return;
    }
    _page -= 1;
    await load();
  }

  Future<bool> syncUsers() async {
    if (isDisposed) return false;
    _isSyncing = true;
    clearFailure();
    notifyListeners();
    try {
      await _service.syncUsers();
      await load(silent: true);
      return true;
    } catch (error, stackTrace) {
      recordFailure(
        error,
        logPackage: 'features.toolbox.providers.toolbox_ftp',
        logMessage: 'sync ftp users failed',
        stackTrace: stackTrace,
      );
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<bool> createUser(FtpCreate request) {
    return _mutate(() => _service.createUser(request));
  }

  Future<bool> updateUser(FtpUpdate request) {
    return _mutate(() => _service.updateUser(request));
  }

  Future<bool> deleteUser(int id) {
    return _mutate(() => _service.deleteUsers(<int>[id]));
  }

  Future<bool> operateService(String operation) {
    return _mutate(() => _service.operateService(operation));
  }

  /// 读取某个 FTP 账户的日志。
  Future<bool> loadLogs(int ftpId) async {
    clearFailure();
    try {
      _ftpLogs = await _service.loadLogs(ftpId: ftpId);
      notifyListeners();
      return true;
    } catch (error, stackTrace) {
      recordFailure(
        error,
        logPackage: 'features.toolbox.providers.toolbox_ftp',
        logMessage: 'load ftp logs failed',
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<void> reloadAfterMutation() => load(silent: true);

  Future<bool> _mutate(Future<void> Function() action) {
    return runMutation(
      action: action,
      logPackage: 'features.toolbox.providers.toolbox_ftp',
      logMessage: 'ftp mutation failed',
    );
  }
}
