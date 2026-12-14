import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/ai/providers/model_downloader_provider.dart';
import 'package:onepanel_client/features/ai/widgets/model_downloader_sections.dart';
import 'package:onepanel_client/features/ai/widgets/model_downloader_settings_sheet.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

/// AI 模块的模型下载分区：推荐、搜索、任务、本地四块。
class ModelDownloaderTabWidget extends StatefulWidget {
  const ModelDownloaderTabWidget({super.key});

  @override
  State<ModelDownloaderTabWidget> createState() =>
      _ModelDownloaderTabWidgetState();
}

class _ModelDownloaderTabWidgetState extends State<ModelDownloaderTabWidget> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadOnce());
  }

  void _loadOnce() {
    if (_initialized || !mounted) {
      return;
    }
    _initialized = true;
    context.read<ModelDownloaderProvider>().loadAll();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final provider = context.watch<ModelDownloaderProvider>();

    if (provider.featuredError != null &&
        provider.featured.items.isEmpty &&
        provider.taskError != null &&
        provider.tasks.isEmpty) {
      return ModuleErrorStateWidget(
        message: provider.featuredError,
        onRetry: () => provider.loadAll(forceRefresh: true),
      );
    }

    return PartialErrorToastListener(
      errorMessage:
          provider.featuredError ?? provider.searchError ?? provider.localError,
      hasCachedData:
          provider.featured.items.isNotEmpty || provider.localModels.isNotEmpty,
      onRetry: () => provider.loadAll(forceRefresh: true),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          spec.pagePadding.left,
          AppDesignTokens.spacingMd,
          spec.pagePadding.right,
          AppDesignTokens.spacingXl + MediaQuery.paddingOf(context).bottom,
        ),
        children: <Widget>[
          AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ModelFeaturedSection(provider: provider),
                const SizedBox(height: AppDesignTokens.spacingXl),
                ModelSearchSection(provider: provider),
                const SizedBox(height: AppDesignTokens.spacingXl),
                ModelTasksSection(provider: provider),
                const SizedBox(height: AppDesignTokens.spacingXl),
                ModelLocalSection(provider: provider),
                const SizedBox(height: AppDesignTokens.spacingLg),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => showModelDownloaderSettings(context),
                    icon: const Icon(Icons.settings_outlined),
                    label: Text(l10n.modelDownloaderSettingsAction),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 打开模型下载设置。
Future<void> showModelDownloaderSettings(BuildContext context) {
  final provider = context.read<ModelDownloaderProvider>();
  return showAdaptiveFormPanel<void>(
    context,
    contentBuilder: (panelContext) {
      final form = ChangeNotifierProvider.value(
        value: provider,
        child: const ModelDownloaderSettingsSheet(),
      );
      if (ModalRoute.of(panelContext) is DialogRoute<void>) {
        return form;
      }
      return MediaQuery.removeViewInsets(
        context: panelContext,
        removeBottom: true,
        child: form,
      );
    },
  );
}

/// 显示下载已启动的提示。
void notifyDownloadStarted(BuildContext context) {
  SnackBarUtils.showSuccess(
    context,
    context.l10n.modelDownloaderDownloadStarted,
  );
}
