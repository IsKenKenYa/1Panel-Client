import 'package:dio/dio.dart';
import '../../api/v2/ai_v2.dart';
import '../../core/utils/error_message_utils.dart';
import '../../data/models/ai_models.dart';
import '../../data/models/common_models.dart';

/// AI 服务类。
class AIService {
  final AIV2Api _api;

  AIService(this._api);

  Future<T> _run<T>(String action, Future<T> Function() operation) async {
    try {
      return await operation();
    } catch (e) {
      final normalized = ErrorMessageUtils.normalize(e);
      throw Exception(normalized.isNotEmpty ? normalized : '$action失败: $e');
    }
  }

  Future<Response> bindDomain(OllamaBindDomain request) =>
      _run('绑定域名', () => _api.bindDomain(request));

  Future<Response> updateBindDomain(OllamaBindDomain request) =>
      _run('更新绑定域名', () => _api.updateBindDomain(request));

  Future<OllamaBindDomainRes> getBindDomain(OllamaBindDomainReq request) =>
      _run('获取绑定域名', () async => (await _api.getBindDomain(request)).data!);

  Future<List<GpuInfo>> loadGpuInfo() =>
      _run('加载GPU信息', () async => (await _api.loadGpuInfo()).data!);

  Future<Response> createOllamaModel(OllamaModelName request) =>
      _run('创建Ollama模型', () => _api.createOllamaModel(request));

  Future<Response> closeOllamaModel(OllamaModelName request) =>
      _run('关闭Ollama模型', () => _api.closeOllamaModel(request));

  Future<Response> deleteOllamaModel(ForceDelete request) =>
      _run('删除Ollama模型', () => _api.deleteOllamaModel(request));

  Future<String> loadOllamaModel(OllamaModelName request) =>
      _run('加载Ollama模型', () async => (await _api.loadOllamaModel(request)).data!);

  Future<Response> recreateOllamaModel(OllamaModelName request) =>
      _run('重新创建Ollama模型', () => _api.recreateOllamaModel(request));

  Future<PageResult<OllamaModel>> searchOllamaModels(SearchWithPage request) =>
      _run(
        '搜索Ollama模型',
        () async => (await _api.searchOllamaModels(request)).data!,
      );

  Future<List<OllamaModelDropList>> syncOllamaModels() =>
      _run('同步Ollama模型', () async => (await _api.syncOllamaModels()).data!);
}
