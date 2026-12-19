import 'dart:convert';

import 'package:onepanel_client/api/v2/cronjob_v2.dart';
import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/cronjob_form_request_models.dart';
import 'package:onepanel_client/data/models/cronjob_form_response_models.dart';
import 'package:onepanel_client/data/models/cronjob_list_models.dart';
import 'package:onepanel_client/data/models/cronjob_record_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';
import 'package:onepanel_client/data/models/system_group_models.dart';
import 'package:onepanel_client/core/services/group_service.dart';

class CronjobRepository {
  CronjobRepository({
    ApiClientManager? clientManager,
    CronjobV2Api? api,
    GroupService? groupService,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _groupService = groupService ?? GroupService(),
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  CronjobV2Api? _api;
  final GroupService _groupService;
  final ReadQueryCache _cache;

  Future<CronjobV2Api> _ensureApi() async {
    return _api ??= await _clientManager.getCronjobApi();
  }

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'cronjobs', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<List<GroupInfo>> loadGroups({bool forceRefresh = false}) {
    return _groupService.listGroups('cronjob', forceRefresh: forceRefresh);
  }

  Future<PageResult<CronjobSummary>> searchCronjobs(
    CronjobListQuery request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<CronjobSummary>>(
      key: _key(serverKey, 'search|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureApi();
        final response = await api.searchCronjobs(request);
        return response.data ?? emptyPageResult<CronjobSummary>();
      },
    );
  }

  /// Searches cronjobs and enriches each item with a [nextHandlePreview]
  /// when its spec is non-empty. This absorbs the orchestration that
  /// previously lived in `CronjobService` so the service layer is no longer
  /// a shallow pass-through.
  Future<PageResult<CronjobSummary>> searchCronjobsWithPreview(
    CronjobListQuery request, {
    bool forceRefresh = false,
  }) async {
    final result = await searchCronjobs(request, forceRefresh: forceRefresh);
    if (result.items.isEmpty) return result;
    final items =
        await Future.wait(result.items.map((CronjobSummary item) async {
      if (item.spec.isEmpty) return item;
      final nextHandles = await loadNextHandle(item.spec);
      return item.copyWith(
        nextHandlePreview: nextHandles.isEmpty ? null : nextHandles.first,
      );
    }));
    return PageResult<CronjobSummary>(
      items: items,
      total: result.total,
      page: result.page,
      pageSize: result.pageSize,
      totalPages: result.totalPages,
    );
  }

  Future<List<String>> loadNextHandle(String spec) async {
    final api = await _ensureApi();
    final response =
        await api.loadNextHandle(CronjobNextPreviewRequest(spec: spec));
    return response.data ?? const <String>[];
  }

  Future<void> updateStatus(CronjobStatusUpdate request) async {
    final api = await _ensureApi();
    await api.updateCronjobStatus(request);
    await _invalidate();
  }

  Future<void> updateGroup({required int id, required int groupId}) async {
    final api = await _ensureApi();
    await api.updateCronjobGroup(id: id, groupId: groupId);
    await _invalidate();
  }

  Future<void> handleOnce(int id) async {
    final api = await _ensureApi();
    await api.handleCronjobOnce(CronjobHandleRequest(id: id));
    await _invalidate();
  }

  Future<void> stop(int id) async {
    final api = await _ensureApi();
    await api.stopCronjob(id);
    await _invalidate();
  }

  Future<void> delete(CronjobBatchDeleteRequest request) async {
    final api = await _ensureApi();
    await api.deleteCronjob(request);
    await _invalidate();
  }

  /// Convenience wrapper for single-cronjob deletion, preserving the
  /// `cleanData` / `cleanRemoteData` flags previously exposed by
  /// `CronjobService.delete`.
  Future<void> deleteById(
    int id, {
    bool cleanData = false,
    bool cleanRemoteData = false,
  }) {
    return delete(CronjobBatchDeleteRequest(
      ids: <int>[id],
      cleanData: cleanData,
      cleanRemoteData: cleanRemoteData,
    ));
  }

  Future<PageResult<CronjobRecordInfo>> searchRecords(
    CronjobRecordQuery request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<CronjobRecordInfo>>(
      key: _key(serverKey, 'records|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureApi();
        final response = await api.searchCronjobRecords(request);
        return response.data ?? emptyPageResult<CronjobRecordInfo>();
      },
    );
  }

  Future<String> loadRecordLog(int id) async {
    final api = await _ensureApi();
    final response = await api.getRecordLog(id);
    return response.data ?? '';
  }

  Future<void> cleanRecords(CronjobRecordCleanRequest request) async {
    final api = await _ensureApi();
    await api.cleanRecords(request);
    await _invalidate();
  }

  Future<List<CronjobScriptOption>> loadScriptOptions({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<CronjobScriptOption>>(
      key: _key(serverKey, 'scriptOptions'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getScriptOptions();
        return response.data ?? const <CronjobScriptOption>[];
      },
    );
  }

  /// 计划任务详情（编辑表单回写用）。
  Future<CronjobOperateResponse?> loadCronjobInfo(int id) async {
    final api = await _ensureApi();
    return (await api.loadCronjobInfo(id)).data;
  }

  /// 获取服务端计划任务能力探测信息（GET /cronjobs/capabilities）。
  Future<CronjobCapabilities> getCapabilities() async {
    final api = await _ensureApi();
    final response = await api.getCapabilities();
    return response.data ?? const CronjobCapabilities();
  }
}
