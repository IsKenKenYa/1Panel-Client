import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import '../../../data/models/app_models.dart';
import 'package:onepanel_client/core/services/apps/app_service.dart';

class AppStoreProvider extends ChangeNotifier with SafeChangeNotifier {
  final AppService _appService;

  AppStoreProvider({AppService? appService})
      : _appService = appService ?? AppService();

  List<AppItem> _apps = [];
  List<TagDTO> _tags = const [];
  bool _isLoading = false;
  String? _error;
  int _page = 1;
  int _pageSize = PagedQuery.searchPageSize;
  int _total = 0;
  bool _hasMore = true;

  List<AppItem> get apps => _apps;
  List<TagDTO> get tags => _tags;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasMore => _hasMore;

  Future<void> onServerChanged() async {
    if (isDisposed) return;
    _appService.resetForServerChange();
    _apps = [];
    _tags = const [];
    _page = 1;
    _total = 0;
    _hasMore = true;
    _isLoading = false;
    _error = null;
    notifyListeners();
    await Future.wait([loadTags(), loadApps(refresh: true)]);
  }

  Future<void> loadTags() async {
    if (isDisposed) return;
    try {
      final fetched = await _appService.getAppTags();
      if (!isDisposed) {
        _tags = fetched;
        notifyListeners();
      }
    } catch (_) {
      // 标签读取失败时保留内置常用分类兜底，不阻断商店主列表。
    }
  }

  Future<void> loadApps({
    bool refresh = false,
    bool forceRefresh = false,
    int pageSize = PagedQuery.searchPageSize,
    String? name,
    String? type,
    String? resource,
    bool? recommend,
    List<String>? tags,
  }) async {
    if (_isLoading || isDisposed) return;
    if (!refresh && !_hasMore) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (refresh) {
        _page = 1;
        _apps = [];
      } else {
        _page++;
      }
      _pageSize = pageSize;

      final request = AppSearchRequest(
        page: _page,
        pageSize: _pageSize,
        name: name,
        type: type,
        resource: resource,
        recommend: recommend,
        tags: tags,
      );
      final response = await _appService.searchApps(
        request,
        forceRefresh: forceRefresh,
      );
      
      if (isDisposed) return;

      if (refresh) {
        _apps = response.items;
      } else {
        _apps.addAll(response.items);
      }
      _total = response.total;
      _hasMore = _apps.length < _total;
    } catch (e) {
      if (!isDisposed) {
        _error = ErrorMessageUtils.userFacingMessage(e);
        if (!refresh && _page > 1) {
          _page--; // Revert page increment on failure
        }
      }
    } finally {
      if (!isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> installApp(AppInstallCreateRequest request) async {
    if (isDisposed) return;
    
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _appService.installApp(request);
    } catch (e) {
      if (!isDisposed) {
        _error = 'Installation failed: ${ErrorMessageUtils.userFacingMessage(e)}';
      }
      rethrow;
    } finally {
      if (!isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> syncApps() async {
    if (isDisposed) return;
    
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _appService.syncRemoteApps();
    } catch (e) {
      if (!isDisposed) {
        _error = ErrorMessageUtils.userFacingMessage(e);
      }
      rethrow;
    } finally {
      if (!isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> syncLocalApps() async {
    if (isDisposed) return;
    
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _appService.syncLocalApps();
    } catch (e) {
      if (!isDisposed) {
        _error = ErrorMessageUtils.userFacingMessage(e);
      }
      rethrow;
    } finally {
      if (!isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<List<AppInstallInfo>> loadIgnoredUpdates() async {
    return _appService.getIgnoredAppDetails();
  }

  Future<void> cancelIgnoreUpdate(int appInstallId) async {
    await _appService.cancelIgnoreAppUpdate(
      AppInstalledIgnoreUpgradeRequest(
        appInstallId: appInstallId,
        reason: '',
      ),
    );
  }
}
