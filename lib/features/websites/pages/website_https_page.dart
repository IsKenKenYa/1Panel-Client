import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/website_ssl_crud_models.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/shared/widgets/operations/async_state_page_body_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

/// Website HTTPS configuration page.
///
/// Mirrors the frontend's website HTTPS tab: view/update HTTPS settings
/// including certificate selection, HSTS, and HTTP-to-HTTPS redirect.
class WebsiteHttpsPage extends StatefulWidget {
  const WebsiteHttpsPage({
    super.key,
    required this.websiteId,
    required this.displayName,
  });

  final int websiteId;
  final String displayName;

  @override
  State<WebsiteHttpsPage> createState() => _WebsiteHttpsPageState();
}

class _WebsiteHttpsPageState extends State<WebsiteHttpsPage> {
  final WebsiteConfigRepository _repo = WebsiteConfigRepository();
  WebsiteHttpsConfig? _config;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await _repo.getHttpsConfig(widget.websiteId);
      if (mounted) {
        setState(() {
          _config = result;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ErrorMessageUtils.userFacingMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _updateConfig({
    bool? enable,
    bool? hsts,
    String? httpConfig,
  }) async {
    setState(() => _isSaving = true);
    try {
      final request = WebsiteHttpsUpdateRequest(
        websiteId: widget.websiteId,
        enable: enable ?? _config?.enable ?? false,
        hsts: hsts ?? _config?.hsts ?? false,
        httpConfig: httpConfig ?? _config?.httpConfig ?? '',
      );
      final result = await _repo.updateHttpsConfig(
        websiteId: widget.websiteId,
        request: request,
      );
      if (mounted) {
        setState(() => _config = result);
        SnackBarUtils.showSuccess(context, context.l10n.commonUpdated);
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.websiteHttpsUpdateFailed);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(title: Text('${widget.displayName} - HTTPS')),
      body: AsyncStatePageBodyWidget(
        isLoading: _isLoading,
        errorMessage: _error,
        onRetry: _loadConfig,
        child: _config == null
            ?  Center(child: Text(context.l10n.commonEmpty))
            : ListView(
                padding: AppDesignTokens.scrollPagePadding(context),
                children: [
                  SectionCard(
                    title: context.l10n.commonHttps,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppDesignTokens.spacingLg,
                          ),
                          secondary: const Icon(Icons.https_outlined),
                          title: Text(context.l10n.commonHttps),
                          subtitle: Text(
                            _config?.enable == true
                                ? context.l10n.systemSettingsEnabled
                                : context.l10n.systemSettingsDisabled,
                          ),
                          value: _config?.enable ?? false,
                          onChanged: _isSaving
                              ? null
                              : (v) => _updateConfig(enable: v),
                        ),
                        if (_config?.enable == true) ...[
                          Divider(
                            height: 1,
                            thickness: 1,
                            indent: AppDesignTokens.spacingLg,
                            endIndent: AppDesignTokens.spacingLg,
                            color: Theme.of(context)
                                .colorScheme
                                .outlineVariant
                                .withValues(alpha: 0.5),
                          ),
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppDesignTokens.spacingLg,
                            ),
                            secondary: const Icon(Icons.security_outlined),
                            title: Text(context.l10n.websiteHttpsHsts),
                            subtitle: const Text(
                                'HTTP Strict Transport Security'),
                            value: _config?.hsts ?? false,
                            onChanged: _isSaving
                                ? null
                                : (v) => _updateConfig(hsts: v),
                          ),
                          if (_config?.ssl != null) ...[
                            Divider(
                              height: 1,
                              thickness: 1,
                              indent: AppDesignTokens.spacingLg,
                              endIndent: AppDesignTokens.spacingLg,
                              color: Theme.of(context)
                                  .colorScheme
                                  .outlineVariant
                                  .withValues(alpha: 0.5),
                            ),
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppDesignTokens.spacingLg,
                              ),
                              leading: const Icon(Icons.verified_user_outlined),
                              title: Text(
                                context.l10n.websiteHttpsSslCertificate,
                              ),
                              subtitle: Text(
                                _config?.ssl?.primaryDomain ?? 'N/A',
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
