import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/features/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

typedef OrchestrationResourceLoader = Future<void> Function();

/// Resolves a stable list key for compose/docker list items.
String orchestrationListItemKey(Object item) {
  if (item is ComposeProject) {
    final id = item.id.trim();
    if (id.isNotEmpty) {
      return 'compose:$id';
    }
    final path = item.path?.trim();
    if (path != null && path.isNotEmpty) {
      return 'compose:$path';
    }
    final name = item.name.trim();
    if (name.isNotEmpty) {
      return 'compose:$name';
    }
  }
  return 'orchestration:${item.hashCode}';
}

class OrchestrationResourcePageBody<T> extends StatelessWidget {
  const OrchestrationResourcePageBody({
    super.key,
    required this.items,
    required this.error,
    required this.isLoading,
    required this.onRefresh,
    required this.itemBuilder,
    this.emptyMessage,
    this.itemKey,
  });

  final List<T> items;
  final String? error;
  final bool isLoading;
  final OrchestrationResourceLoader onRefresh;
  final Widget Function(T item) itemBuilder;
  final String? emptyMessage;
  final String Function(T item)? itemKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final bottomPad = shellListBottomPadding(context);

    if (isLoading && items.isEmpty) {
      return AdaptiveWidthContainer(
        maxWidth: spec.contentMaxWidth,
        child: AppSkeletonList(
          itemCount: 4,
          linesPerCard: 3,
          padding: spec.pagePadding + bottomPad,
        ),
      );
    }

    if (error != null && items.isEmpty) {
      return ModuleErrorStateWidget(
        message: error,
        onRetry: () => onRefresh(),
      );
    }

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: spec.pagePadding + bottomPad,
          children: [
            const SizedBox(height: AppDesignTokens.spacingXl),
            ModuleEmptyStateWidget(
              icon: Icons.inbox_outlined,
              title: emptyMessage ?? l10n.commonEmpty,
            ),
          ],
        ),
      );
    }

    final resolveKey =
        itemKey ?? (T item) => orchestrationListItemKey(item as Object);
    final displayItems = _dedupeByKey(items, resolveKey);

    return PartialErrorToastListener(
      errorMessage: error,
      hasCachedData: displayItems.isNotEmpty,
      onRetry: () => onRefresh(),
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 760 ? 2 : 1;
              final rowCount = (displayItems.length + columns - 1) ~/ columns;
              final headerCount = isLoading ? 1 : 0;
              const gap = AppDesignTokens.spacingMd;

              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: spec.pagePadding + bottomPad,
                itemCount: rowCount + headerCount,
                itemBuilder: (context, index) {
                  if (isLoading && index == 0) {
                    return const Padding(
                      padding: EdgeInsets.only(bottom: AppDesignTokens.spacingMd),
                      child: LinearProgressIndicator(minHeight: 2),
                    );
                  }
                  final rowIndex = index - headerCount;
                  final start = rowIndex * columns;
                  if (columns == 1) {
                    final item = displayItems[start];
                    return KeyedSubtree(
                      key: ValueKey(resolveKey(item)),
                      child: itemBuilder(item),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: gap),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var col = 0; col < columns; col++) ...[
                          if (col > 0) const SizedBox(width: gap),
                          Expanded(
                            child: start + col < displayItems.length
                                ? KeyedSubtree(
                                    key: ValueKey(
                                      resolveKey(displayItems[start + col]),
                                    ),
                                    child: itemBuilder(displayItems[start + col]),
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
  }
}

List<T> _dedupeByKey<T>(List<T> items, String Function(T item) resolveKey) {
  final seen = <String>{};
  final unique = <T>[];
  for (final item in items) {
    if (seen.add(resolveKey(item))) {
      unique.add(item);
    }
  }
  return unique;
}
