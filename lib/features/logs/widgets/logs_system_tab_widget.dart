import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/features/logs/models/system_log_viewer_args.dart';
import 'package:onepanel_client/features/logs/providers/system_logs_provider.dart';
import 'package:onepanel_client/features/logs/utils/logs_l10n_helper.dart';
import 'package:onepanel_client/features/logs/widgets/system_log_file_card_widget.dart';
import 'package:onepanel_client/features/logs/widgets/system_log_source_filter.dart';
import 'package:onepanel_client/shared/widgets/operations/async_state_page_body_widget.dart';

class LogsSystemTabWidget extends StatelessWidget {
  const LogsSystemTabWidget({
    super.key,
    required this.provider,
  });

  final SystemLogsProvider provider;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    return Column(
      children: <Widget>[
        AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          padding: AppDesignTokens.cardPadding,
          child: Row(
            children: <Widget>[
              Expanded(
                child: SystemLogSourceFilter(
                  value: provider.source,
                  onChanged: provider.updateSource,
                ),
              ),
              const SizedBox(width: AppDesignTokens.spacingSm),
              TextButton.icon(
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.systemLogEntries),
                icon: const Icon(Icons.search, size: 18),
                label: Text(l10n.logsSystemFilterAction),
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncStatePageBodyWidget(
            isLoading: provider.filesLoading,
            isEmpty: provider.filesEmpty,
            errorMessage: localizeLogsError(l10n, provider.filesError),
            onRetry: provider.loadFiles,
            emptyTitle: l10n.logsSystemEmptyTitle,
            emptyDescription: l10n.logsSystemEmptyDescription,
            child: RefreshIndicator(
              onRefresh: provider.loadFiles,
              child: AdaptiveWidthContainer(
                maxWidth: spec.contentMaxWidth,
                child: ListView.separated(
                  scrollCacheExtent: const ScrollCacheExtent.pixels(600),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: provider.files.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final file = provider.files[index];
                    return RepaintBoundary(
                      child: SystemLogFileCardWidget(
                        fileName: file,
                        onOpen: () => Navigator.pushNamed(
                          context,
                          AppRoutes.systemLogViewer,
                          arguments: SystemLogViewerArgs(
                            initialFileName: file,
                            useCoreLogs:
                                provider.source == SystemLogSource.core,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
