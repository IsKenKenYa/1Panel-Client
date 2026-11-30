import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/shared/widgets/operations/async_state_page_body_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

/// Website CORS configuration page.
class WebsiteCorsPage extends StatefulWidget {
  const WebsiteCorsPage({
    super.key,
    required this.websiteId,
    required this.displayName,
  });

  final int websiteId;
  final String displayName;

  @override
  State<WebsiteCorsPage> createState() => _WebsiteCorsPageState();
}

class _WebsiteCorsPageState extends State<WebsiteCorsPage> {
  final WebsiteConfigRepository _repo = WebsiteConfigRepository();
  Map<String, dynamic>? _config;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final result = await _repo.getCorsConfig(widget.websiteId);
      if (mounted) setState(() { _config = result; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  Future<void> _update(bool enable) async {
    try {
      await _repo.updateCorsConfig({
        'websiteId': widget.websiteId,
        'enable': enable,
        ...?_config,
      });
      if (mounted) SnackBarUtils.showSuccess(context, context.l10n.commonUpdated);
      _load();
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, context.l10n.commonUpdateFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(title: Text('${widget.displayName} - CORS')),
      body: AsyncStatePageBodyWidget(
        isLoading: _isLoading,
        errorMessage: _error,
        onRetry: _load,
        child: _config == null
            ?  Center(child: Text(context.l10n.commonEmpty))
            : ListView(
                padding: AppDesignTokens.scrollPagePadding(context),
                children: [
                  SectionCard(
                    padding: EdgeInsets.zero,
                    child: SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppDesignTokens.spacingLg,
                      ),
                      secondary: const Icon(Icons.shield_outlined),
                      title: Text(context.l10n.websiteCorsTitle),
                      subtitle: Text(
                        _config?['enable'] == true
                            ? context.l10n.systemSettingsEnabled
                            : context.l10n.systemSettingsDisabled,
                      ),
                      value: _config?['enable'] == true,
                      onChanged: _update,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
