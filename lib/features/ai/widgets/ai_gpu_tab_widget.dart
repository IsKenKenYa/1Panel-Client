import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/ai_models.dart';
import 'package:onepanel_client/features/ai/providers/ai_provider.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

class AIGpuTabWidget extends StatefulWidget {
  const AIGpuTabWidget({super.key});

  @override
  State<AIGpuTabWidget> createState() => _AIGpuTabWidgetState();
}

class _AIGpuTabWidgetState extends State<AIGpuTabWidget> {
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AIProvider>().loadGpuInfo();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final bottomPad = shellListBottomPadding(context);

    return Selector<AIProvider, (List<GpuInfo>, bool, String?)>(
      selector: (_, p) => (
        p.gpuInfoList,
        p.isLoading && p.gpuInfoList.isEmpty,
        p.errorMessage,
      ),
      builder: (context, slice, _) {
        final provider = context.read<AIProvider>();
        final (gpus, isInitialLoading, errorMessage) = slice;
        if (isInitialLoading) {
          return AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: AppSkeletonList(
              itemCount: 3,
              linesPerCard: 3,
              padding: spec.pagePadding + bottomPad,
            ),
          );
        }

        if (errorMessage != null && gpus.isEmpty) {
          return ModuleErrorStateWidget(
            message: errorMessage,
            onRetry: provider.loadGpuInfo,
          );
        }

        return PartialErrorToastListener(
          errorMessage: errorMessage,
          hasCachedData: gpus.isNotEmpty,
          onRetry: provider.loadGpuInfo,
          child: RefreshIndicator(
            onRefresh: provider.loadGpuInfo,
            child: AdaptiveWidthContainer(
              maxWidth: spec.contentMaxWidth,
              child: gpus.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: spec.pagePadding + bottomPad,
                      children: [
                        const SizedBox(height: AppDesignTokens.spacingLg),
                        ModuleEmptyStateWidget(
                          title: l10n.aiNoGpuData,
                          description: l10n.aiNoGpuDataDesc,
                          icon: Icons.memory_outlined,
                          actions: [
                            FilledButton.tonalIcon(
                              onPressed: provider.loadGpuInfo,
                              icon: const Icon(Icons.refresh_outlined),
                              label: Text(l10n.commonRefresh),
                            ),
                          ],
                        ),
                      ],
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 720 ? 2 : 1;
                        final rowCount = (gpus.length + columns - 1) ~/ columns;
                        const gap = AppDesignTokens.spacingMd;

                        return ListView.builder(
                          scrollCacheExtent: const ScrollCacheExtent.pixels(600),
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            spec.pagePadding.left,
                            AppDesignTokens.spacingMd,
                            spec.pagePadding.right,
                            AppDesignTokens.spacingXl + bottomPad.bottom,
                          ),
                          itemCount: rowCount,
                          itemBuilder: (context, rowIndex) {
                            final start = rowIndex * columns;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: gap),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var col = 0; col < columns; col++) ...[
                                    if (col > 0) const SizedBox(width: gap),
                                    Expanded(
                                      child: start + col < gpus.length
                                          ? _buildGpuCard(
                                              context,
                                              gpus[start + col],
                                              l10n,
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGpuCard(
    BuildContext context,
    dynamic gpu,
    AppLocalizations l10n,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final title = 'GPU ${gpu.index ?? '-'}  ${gpu.productName ?? ''}'.trim();
    return RepaintBoundary(
      child: SectionCard(
        padding: AppDesignTokens.cardPadding,
        title: title,
      action: StatusLabelWidget(
        label: gpu.temperature ?? '-',
        color: AppDesignTokens.accentOrange,
        backgroundColor: AppDesignTokens.accentOrange.withValues(alpha: 0.12),
        radius: 999,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      child: Column(
        children: [
          _MetricLine(
            label: l10n.monitorGPUUtilization,
            value: gpu.gpuUtil ?? '-',
            valueColor: scheme.primary,
          ),
          _MetricLine(
            label: l10n.monitorGPUMemory,
            value: '${gpu.memUsed ?? '-'} / ${gpu.memTotal ?? '-'}',
          ),
          _MetricLine(
            label: l10n.aiFanSpeed,
            value: gpu.fanSpeed ?? '-',
          ),
          _MetricLine(
            label: l10n.aiPowerUsage,
            value: '${gpu.powerDraw ?? '-'} / ${gpu.maxPowerLimit ?? '-'}',
          ),
          _MetricLine(
            label: l10n.aiPerformanceState,
            value: gpu.performanceState ?? '-',
            isLast: gpu.sharedMemory != true &&
                gpu.roceAddresses.isEmpty &&
                gpu.vendorWarnings.isEmpty,
          ),
          if (gpu.sharedMemory == true)
            _MetricLine(
              label: l10n.aiGpuSharedMemory,
              value: l10n.commonYes,
              isLast:
                  gpu.roceAddresses.isEmpty && gpu.vendorWarnings.isEmpty,
            ),
          if (gpu.roceAddresses.isNotEmpty)
            _MetricLine(
              label: l10n.aiGpuRoceAddresses,
              value: gpu.roceAddresses
                  .map(
                    (addr) => addr.interfaceName.isNotEmpty
                        ? '${addr.interfaceName}: ${addr.ip}'
                        : addr.ip,
                  )
                  .join(', '),
              isLast: gpu.vendorWarnings.isEmpty,
            ),
          if (gpu.vendorWarnings.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppDesignTokens.spacingSm),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppDesignTokens.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppDesignTokens.radiusSm),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppDesignTokens.spacingXs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.aiGpuVendorWarnings,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppDesignTokens.warning,
                            ),
                      ),
                      for (final entry in gpu.vendorWarnings.entries)
                        Text(
                          '${entry.key}: ${entry.value.join('; ')}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

class _MetricLine extends StatelessWidget {
  const _MetricLine({
    required this.label,
    required this.value,
    this.valueColor,
    this.isLast = false,
  });

  final String label;
  final String? value;
  final Color? valueColor;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppDesignTokens.spacingSm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(width: AppDesignTokens.spacingSm),
          Text(
            value ?? '-',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? scheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}
