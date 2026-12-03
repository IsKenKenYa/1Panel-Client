import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/features/orchestration/services/orchestration_service.dart';
import 'orchestration_provider_base.dart';

/// 编排模版状态管理。
/// 对齐 1Panel 前端 `container/template/index.vue`：列表、创建、编辑、删除。
class ComposeTemplateProvider extends OrchestrationProviderBase {
  ComposeTemplateProvider({OrchestrationService? service})
      : _service = service ?? OrchestrationService();

  final OrchestrationService _service;

  List<ContainerTemplate> _templates = [];

  List<ContainerTemplate> get templates => _templates;

  Future<void> loadTemplates() {
    return runLoad(() async {
      _templates = await _service.loadTemplates();
    });
  }

  Future<bool> createTemplate(ContainerTemplateOperate request) {
    return runMutation(
      action: () => _service.createTemplate(request),
      reload: loadTemplates,
      showLoading: false,
    );
  }

  Future<bool> updateTemplate(ContainerTemplateOperate request) {
    return runMutation(
      action: () => _service.updateTemplate(request),
      reload: loadTemplates,
      showLoading: false,
    );
  }

  Future<bool> deleteTemplates(List<int> ids) {
    return runMutation(
      action: () => _service.deleteTemplates(ids),
      reload: loadTemplates,
      showLoading: false,
    );
  }
}
