import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';

import '../../../data/models/runtime_models.dart';
import '../../../data/models/website_group_models.dart';
import '../../../data/models/website_models.dart';
import '../../../data/repositories/website_repository.dart';

class WebsiteStats {
  final int total;
  final int running;
  final int stopped;

  const WebsiteStats({
    this.total = 0,
    this.running = 0,
    this.stopped = 0,
  });
}

class WebsitesData {
  // Sentinel object to distinguish "not provided" from explicit null in copyWith.
  static const _unset = Object();

  final List<WebsiteInfo> websites;
  final WebsiteStats stats;
  final List<WebsiteGroup> groups;
  final bool isLoading;
  final String? error;
  final DateTime? lastUpdated;
  final String query;
  final String? typeFilter;
  final int? groupFilterId;
  final String orderBy;
  final String order;

  const WebsitesData({
    this.websites = const [],
    this.stats = const WebsiteStats(),
    this.groups = const [],
    this.isLoading = false,
    this.error,
    this.lastUpdated,
    this.query = '',
    this.typeFilter,
    this.groupFilterId,
    this.orderBy = 'createdAt',
    this.order = 'descending',
  });

  WebsitesData copyWith({
    List<WebsiteInfo>? websites,
    WebsiteStats? stats,
    List<WebsiteGroup>? groups,
    bool? isLoading,
    Object? error = _unset,
    DateTime? lastUpdated,
    String? query,
    Object? typeFilter = _unset,
    Object? groupFilterId = _unset,
    String? orderBy,
    String? order,
  }) {
    return WebsitesData(
      websites: websites ?? this.websites,
      stats: stats ?? this.stats,
      groups: groups ?? this.groups,
      isLoading: isLoading ?? this.isLoading,
      error: identical(error, _unset) ? this.error : error as String?,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      query: query ?? this.query,
      typeFilter: identical(typeFilter, _unset)
          ? this.typeFilter
          : typeFilter as String?,
      groupFilterId: identical(groupFilterId, _unset)
          ? this.groupFilterId
          : groupFilterId as int?,
      orderBy: orderBy ?? this.orderBy,
      order: order ?? this.order,
    );
  }
}

class WebsitesProvider extends ChangeNotifier with SafeChangeNotifier {
  WebsitesProvider({
    WebsiteRepository? repository,
  }) : _repository = repository ?? WebsiteRepository();

  final WebsiteRepository _repository;

  WebsitesData _data = const WebsitesData();
  WebsitesData get data => _data;

  Future<void> onServerChanged() async {
    _data = const WebsitesData();
    notifyListeners();
    await loadWebsites(forceRefresh: true);
  }

  Future<void> loadWebsites({
    String? query,
    String? type,
    int? websiteGroupId,
    String? orderBy,
    String? order,
    bool forceRefresh = false,
  }) async {
    _data = _data.copyWith(
      isLoading: true,
      error: null,
      query: query ?? _data.query,
      typeFilter: type ?? _data.typeFilter,
      groupFilterId: websiteGroupId ?? _data.groupFilterId,
      orderBy: orderBy ?? _data.orderBy,
      order: order ?? _data.order,
    );
    notifyListeners();

    try {
      final page = await _repository.searchWebsites(
        name: _data.query.isEmpty ? null : _data.query,
        type: _data.typeFilter,
        page: 1,
        pageSize: 100,
        orderBy: _data.orderBy,
        order: _data.order,
        forceRefresh: forceRefresh,
      );
      final groups =
          await _repository.listWebsiteGroups(forceRefresh: forceRefresh);
      final websites = _data.groupFilterId == null
          ? page.items
          : page.items
              .where((item) => item.webSiteGroupId == _data.groupFilterId)
              .toList(growable: false);
      var running = 0;
      var stopped = 0;
      for (final website in websites) {
        if (website.status?.toLowerCase() == 'running') {
          running++;
        } else {
          stopped++;
        }
      }

      _data = _data.copyWith(
        websites: websites,
        groups: groups,
        stats: WebsiteStats(
          total: websites.length,
          running: running,
          stopped: stopped,
        ),
        isLoading: false,
        error: null,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      _data = _data.copyWith(
        isLoading: false,
        error: ErrorMessageUtils.userFacingMessage(e),
      );
    }
    notifyListeners();
  }

  Future<bool> startWebsite(int websiteId) async {
    return _operate(() => _repository.startWebsite(websiteId));
  }

  Future<bool> stopWebsite(int websiteId) async {
    return _operate(() => _repository.stopWebsite(websiteId));
  }

  Future<bool> restartWebsite(int websiteId) async {
    return _operate(() => _repository.restartWebsite(websiteId));
  }

  Future<bool> deleteWebsite(int websiteId) async {
    return _operate(() => _repository.deleteWebsite(websiteId));
  }

  Future<bool> batchOperate({
    required List<int> ids,
    required String action,
  }) {
    return _operate(() => _repository.batchOperate(ids: ids, operate: action));
  }

  Future<bool> batchDelete(List<int> ids) {
    return _operate(() => _repository.batchDelete(ids));
  }

  Future<bool> batchSetGroup({
    required List<int> ids,
    required int groupId,
  }) {
    return _operate(() => _repository.batchSetGroup(ids: ids, groupId: groupId));
  }

  Future<bool> batchSetHttps({
    required List<int> ids,
    int? sslId,
    bool enable = true,
    String httpConfig = 'HTTPToHTTPS',
  }) {
    return _operate(
      () => _repository.batchSetHttps(
        ids: ids,
        sslId: sslId,
        enable: enable,
        httpConfig: httpConfig,
      ),
    );
  }

  Future<bool> toggleFavorite({
    required int id,
    required bool favorite,
  }) {
    return _operate(
      () => _repository.updateWebsiteFavorite(id: id, favorite: favorite),
    );
  }

  Future<bool> updateSort(List<int> ids) {
    return _operate(() => _repository.updateWebsiteSort(ids));
  }

  Future<List<RuntimeInfo>> listPhpRuntimes() {
    return _repository.listPhpRuntimes();
  }

  Future<List<WebsiteBatchPhpVersionResult>?> batchChangePhpVersion({
    required List<int> ids,
    required int runtimeId,
    bool createIndexFile = false,
  }) async {
    try {
      final results = await _repository.batchChangePhpVersion(
        ids: ids,
        runtimeId: runtimeId,
        createIndexFile: createIndexFile,
      );
      await loadWebsites(forceRefresh: true);
      return results;
    } catch (e) {
      _data = _data.copyWith(error: ErrorMessageUtils.userFacingMessage(e));
      notifyListeners();
      return null;
    }
  }

  Future<void> refresh() => loadWebsites(
        query: _data.query,
        type: _data.typeFilter,
        websiteGroupId: _data.groupFilterId,
        orderBy: _data.orderBy,
        order: _data.order,
        forceRefresh: true,
      );

  void clearError() {
    _data = _data.copyWith(error: null);
    notifyListeners();
  }

  Future<bool> _operate(Future<void> Function() action) async {
    try {
      await action();
      await loadWebsites();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: ErrorMessageUtils.userFacingMessage(e));
      notifyListeners();
      return false;
    }
  }
}
