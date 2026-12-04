import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/data/models/website_log_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/features/websites/services/websites_service.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/async_state_page_body_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

/// Website log viewer tab for the logs center.
/// Mirrors frontend's `log/website` page: website selector + log list.
class WebsiteLogTabWidget extends StatefulWidget {
  const WebsiteLogTabWidget({super.key, this.websiteId});

  /// When provided (e.g. embedded inside a website detail), the selector is
  /// skipped and logs load directly for this website.
  final int? websiteId;

  @override
  State<WebsiteLogTabWidget> createState() => _WebsiteLogTabWidgetState();
}

class _WebsiteLogTabWidgetState extends State<WebsiteLogTabWidget> {
  final WebsiteConfigRepository _repo = WebsiteConfigRepository();
  final WebsitesService _websiteService = WebsitesService();
  WebsiteLogContent _logContent = const WebsiteLogContent();
  List<WebsiteInfo> _websites = [];
  int? _selectedWebsiteId;
  String _logType = 'access.log';
  bool _isLoading = true;
  bool _isLoadingWebsites = false;
  String? _error;

  bool get _standalone => widget.websiteId == null;

  @override
  void initState() {
    super.initState();
    _selectedWebsiteId = widget.websiteId;
    if (_standalone) {
      _loadWebsites();
    } else {
      _load();
    }
  }

  Future<void> _loadWebsites() async {
    setState(() {
      _isLoadingWebsites = true;
      _error = null;
    });
    try {
      final websites = await _websiteService.fetchWebsites();
      if (!mounted) return;
      setState(() {
        _websites = websites;
        _isLoadingWebsites = false;
        _selectedWebsiteId ??= websites.isNotEmpty ? websites.first.id : null;
      });
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ErrorMessageUtils.userFacingMessage(e);
          _isLoadingWebsites = false;
        });
      }
    }
  }

  Future<void> _load() async {
    final websiteId = _selectedWebsiteId;
    if (websiteId == null) {
      if (mounted) {
        setState(() {
          _logContent = const WebsiteLogContent();
          _isLoading = false;
        });
      }
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final content = await _repo.loadWebsiteLog(
        websiteId: websiteId,
        logType: _logType,
      );
      if (mounted) {
        setState(() {
          _logContent = content;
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    if (_isLoadingWebsites) {
      return AdaptiveWidthContainer(
        maxWidth: spec.contentMaxWidth,
        child: const AppSkeletonList(),
      );
    }
    final isEmpty = !_logContent.enable || _logContent.lines.isEmpty;
    return Column(
      children: [
        AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          padding: const EdgeInsets.fromLTRB(
            AppDesignTokens.spacingLg,
            AppDesignTokens.spacingMd,
            AppDesignTokens.spacingLg,
            AppDesignTokens.spacingSm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_standalone) ...[
                DropdownButtonFormField<int>(
                  initialValue: _selectedWebsiteId,
                  decoration: InputDecoration(
                    labelText: l10n.logsWebsiteSelectorLabel,
                    isDense: true,
                  ),
                  items: _websites
                      .where((w) => w.id != null)
                      .map(
                        (w) => DropdownMenuItem<int>(
                          value: w.id,
                          child: Text(
                            w.alias ?? w.primaryDomain ?? w.id.toString(),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null || value == _selectedWebsiteId) return;
                    setState(() => _selectedWebsiteId = value);
                    _load();
                  },
                ),
                const SizedBox(height: AppDesignTokens.spacingSm),
              ],
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'access.log',
                    label: Text('access.log'),
                  ),
                  ButtonSegment(
                    value: 'error.log',
                    label: Text('error.log'),
                  ),
                ],
                selected: {_logType},
                onSelectionChanged: (selection) {
                  final type = selection.first;
                  if (type == _logType) return;
                  setState(() => _logType = type);
                  _load();
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncStatePageBodyWidget(
            isLoading: _isLoading,
            isEmpty: isEmpty,
            errorMessage: _error,
            onRetry: _load,
            emptyIcon: Icons.article_outlined,
            emptyTitle: l10n.websiteLogEmpty,
            child: RefreshIndicator(
              onRefresh: _load,
              child: AdaptiveWidthContainer(
                maxWidth: spec.contentMaxWidth,
                child: ListView(
                  padding: AppDesignTokens.scrollPagePadding(context),
                  children: [
                    SectionCard(
                      padding: AppDesignTokens.cardPadding,
                      child: SelectableText(
                        _logContent.lines.join('\n'),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
