import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/shared/widgets/operations/async_state_page_body_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

/// 网站开关类配置页面。
///
/// 防盗链与 CORS 两个页面原来各写一份完全相同的实现：加载配置、渲染一个开关、
/// 保存后重新加载。差异只有标题、图标与仓库方法，这些由构造参数传入。两个命名
/// 构造方法保留原来的入口名字，路由表不需要知道内部细节。
class WebsiteToggleConfigPage extends StatefulWidget {
  const WebsiteToggleConfigPage({
    super.key,
    required this.websiteId,
    required this.displayName,
    required this.titleOf,
    required this.switchTitleOf,
    required this.switchIcon,
    required this.loadConfig,
    required this.updateConfig,
    this.repository,
  });

  /// 防盗链配置页。
  factory WebsiteToggleConfigPage.leech({
    required int websiteId,
    required String displayName,
    WebsiteConfigRepository? repository,
  }) {
    return WebsiteToggleConfigPage(
      websiteId: websiteId,
      displayName: displayName,
      titleOf: (context) => context.l10n.websiteLeechTitle,
      switchTitleOf: (context) => context.l10n.websiteLeechProtection,
      switchIcon: Icons.link_off_outlined,
      loadConfig: (repository, id) => repository.getLeechConfig(id),
      updateConfig: (repository, request) => repository.updateLeechConfig(request),
      repository: repository,
    );
  }

  /// CORS 配置页。
  factory WebsiteToggleConfigPage.cors({
    required int websiteId,
    required String displayName,
    WebsiteConfigRepository? repository,
  }) {
    return WebsiteToggleConfigPage(
      websiteId: websiteId,
      displayName: displayName,
      titleOf: (context) => 'CORS',
      switchTitleOf: (context) => context.l10n.websiteCorsTitle,
      switchIcon: Icons.shield_outlined,
      loadConfig: (repository, id) => repository.getCorsConfig(id),
      updateConfig: (repository, request) => repository.updateCorsConfig(request),
      repository: repository,
    );
  }

  final int websiteId;
  final String displayName;
  final String Function(BuildContext context) titleOf;
  final String Function(BuildContext context) switchTitleOf;
  final IconData switchIcon;
  final Future<Map<String, dynamic>> Function(
    WebsiteConfigRepository repository,
    int websiteId,
  ) loadConfig;
  final Future<void> Function(
    WebsiteConfigRepository repository,
    Map<String, dynamic> request,
  ) updateConfig;

  /// 供测试注入；生产使用默认仓库。
  final WebsiteConfigRepository? repository;

  @override
  State<WebsiteToggleConfigPage> createState() =>
      _WebsiteToggleConfigPageState();
}

class _WebsiteToggleConfigPageState extends State<WebsiteToggleConfigPage> {
  late final WebsiteConfigRepository _repository =
      widget.repository ?? WebsiteConfigRepository();
  Map<String, dynamic>? _config;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await widget.loadConfig(_repository, widget.websiteId);
      if (!mounted) return;
      setState(() {
        _config = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ErrorMessageUtils.userFacingMessage(e);
        _isLoading = false;
      });
    }
  }

  Future<void> _update(bool enable) async {
    final request = <String, dynamic>{
      ...?_config,
      'websiteId': widget.websiteId,
      'enable': enable,
    };
    try {
      await widget.updateConfig(_repository, request);
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, context.l10n.commonUpdated);
      _load();
    } catch (e) {
      if (!mounted) return;
      SnackBarUtils.showError(context, context.l10n.commonUpdateFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _config?['enable'] == true;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text('${widget.displayName} - ${widget.titleOf(context)}'),
      ),
      body: AsyncStatePageBodyWidget(
        isLoading: _isLoading,
        errorMessage: _error,
        onRetry: _load,
        child: _config == null
            ? Center(child: Text(context.l10n.commonEmpty))
            : ListView(
                padding: AppDesignTokens.scrollPagePadding(context),
                children: [
                  SectionCard(
                    padding: EdgeInsets.zero,
                    child: SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppDesignTokens.spacingLg,
                      ),
                      secondary: Icon(widget.switchIcon),
                      title: Text(widget.switchTitleOf(context)),
                      subtitle: Text(
                        enabled
                            ? context.l10n.systemSettingsEnabled
                            : context.l10n.systemSettingsDisabled,
                      ),
                      value: enabled,
                      onChanged: _update,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
