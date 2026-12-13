import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/website_template_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';
import 'package:onepanel_client/data/repositories/website_repository.dart';

class WebsiteTemplateProvider extends ChangeNotifier with SafeChangeNotifier {
  WebsiteTemplateProvider({WebsiteRepository? repository})
      : _repository = repository;

  WebsiteRepository? _repository;

  bool isLoading = false;
  bool isSaving = false;
  String? error;
  String? operationError;

  PageResult<WebsiteTemplateDto> templates = emptyPageResult<WebsiteTemplateDto>();
  PageResult<WebsiteTemplateOutputDto> outputs =
      emptyPageResult<WebsiteTemplateOutputDto>();
  WebsiteTemplateDto? editingTemplate;
  String previewHtml = '';

  Future<void> _ensureRepository() async {
    _repository ??= WebsiteRepository();
  }

  Future<void> loadTemplates({String? name, String? type}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await _ensureRepository();
      templates = await _repository!.searchTemplates(name: name, type: type);
    } catch (e) {
      error = ErrorMessageUtils.userFacingMessage(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadOutputs({int? templateID}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await _ensureRepository();
      outputs = await _repository!.searchOutputs(templateID: templateID);
    } catch (e) {
      error = ErrorMessageUtils.userFacingMessage(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<WebsiteTemplateDto?> loadTemplate(int id) async {
    await _ensureRepository();
    editingTemplate = await _repository!.getTemplate(id);
    notifyListeners();
    return editingTemplate;
  }

  void clearEditing() {
    editingTemplate = null;
    previewHtml = '';
  }

  Future<bool> saveTemplate({
    required String name,
    required String type,
    String? content,
    String? remark,
    String? variables,
    String? filePath,
  }) async {
    isSaving = true;
    operationError = null;
    notifyListeners();
    try {
      await _ensureRepository();
      final existing = editingTemplate;
      if (existing == null) {
        await _repository!.createTemplate(
          WebsiteTemplateCreate(
            name: name,
            type: type,
            content: content,
            remark: remark,
            variables: variables,
            filePath: filePath,
          ),
        );
      } else {
        await _repository!.updateTemplate(
          WebsiteTemplateUpdate(
            id: existing.id,
            name: name,
            type: type,
            content: content,
            remark: remark,
            variables: variables,
            filePath: filePath,
          ),
        );
      }
      await loadTemplates();
      return true;
    } catch (e) {
      operationError = ErrorMessageUtils.userFacingMessage(e);
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteTemplate(int id) async {
    try {
      await _ensureRepository();
      await _repository!.deleteTemplate(id);
      await loadTemplates();
      return true;
    } catch (e) {
      operationError = ErrorMessageUtils.userFacingMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteOutput(int id, {int? templateID}) async {
    try {
      await _ensureRepository();
      await _repository!.deleteOutput(id);
      await loadOutputs(templateID: templateID);
      return true;
    } catch (e) {
      operationError = ErrorMessageUtils.userFacingMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<String> preview({
    required int templateID,
    Map<String, String>? variableValues,
  }) async {
    await _ensureRepository();
    previewHtml = await _repository!.previewTemplate(
      WebsitePreviewReq(
        templateID: templateID,
        variableValues: variableValues,
      ),
    );
    notifyListeners();
    return previewHtml;
  }

  Future<bool> createOutput({
    required String name,
    required int templateID,
    Map<String, String>? variableValues,
  }) async {
    isSaving = true;
    operationError = null;
    notifyListeners();
    try {
      await _ensureRepository();
      await _repository!.createOutput(
        WebsiteTemplateOutputCreate(
          name: name,
          templateID: templateID,
          variableValues: variableValues,
        ),
      );
      await loadOutputs(templateID: templateID);
      return true;
    } catch (e) {
      operationError = ErrorMessageUtils.userFacingMessage(e);
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }
}
