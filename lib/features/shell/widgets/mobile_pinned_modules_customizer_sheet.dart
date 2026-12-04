import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/features/shell/controllers/pinned_modules_controller.dart';
import 'package:onepanel_client/features/shell/models/client_module.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

Future<void> showMobilePinnedModulesCustomizerSheet(
  BuildContext context,
) async {
  final controller = context.read<PinnedModulesController>();
  final options = controller.options;
  final l10n = context.l10n;
  var primary = controller.primaryPin;
  var secondary = controller.secondaryPin;
  var activeSlot = 0;

  await showAppFormSheet<void>(
    context,
    title: l10n.shellPinnedModulesTitle,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;

          void assignModule(ClientModule module) {
            setModalState(() {
              if (activeSlot == 0) {
                if (secondary == module) {
                  secondary = primary;
                }
                primary = module;
              } else {
                if (primary == module) {
                  primary = secondary;
                }
                secondary = module;
              }
            });
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.spacingLg,
              AppDesignTokens.spacingSm,
              AppDesignTokens.spacingLg,
              AppDesignTokens.spacingLg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.shellPinnedModulesDescription,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingMd),
                SectionCard(
                  padding: const EdgeInsets.all(AppDesignTokens.spacingSm),
                  child: Row(
                    children: [
                      _PreviewNavSlot(
                        icon: ClientModule.servers.icon,
                        label: ClientModule.servers.label(l10n),
                        color: ClientModule.servers.accentColor,
                        pinned: false,
                        active: false,
                      ),
                      const SizedBox(width: 4),
                      _PreviewNavSlot(
                        icon: primary.icon,
                        label: primary.label(l10n),
                        color: primary.accentColor,
                        pinned: true,
                        active: activeSlot == 0,
                        onTap: () => setModalState(() => activeSlot = 0),
                      ),
                      const SizedBox(width: 4),
                      _PreviewNavSlot(
                        icon: secondary.icon,
                        label: secondary.label(l10n),
                        color: secondary.accentColor,
                        pinned: true,
                        active: activeSlot == 1,
                        onTap: () => setModalState(() => activeSlot = 1),
                      ),
                      const SizedBox(width: 4),
                      _PreviewNavSlot(
                        icon: ClientModule.settings.icon,
                        label: ClientModule.settings.label(l10n),
                        color: ClientModule.settings.accentColor,
                        pinned: false,
                        active: false,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingMd),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment<int>(
                      value: 0,
                      icon: Icon(primary.icon, size: 18),
                      label: Text(
                        '${l10n.shellPinnedModulesPrimary}: ${primary.label(l10n)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<int>(
                      value: 1,
                      icon: Icon(secondary.icon, size: 18),
                      label: Text(
                        '${l10n.shellPinnedModulesSecondary}: ${secondary.label(l10n)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: <int>{activeSlot},
                  onSelectionChanged: (selected) {
                    setModalState(() => activeSlot = selected.first);
                  },
                ),
                const SizedBox(height: AppDesignTokens.spacingMd),
                SectionEntryList(
                  items: [
                    for (final module in options)
                      SectionEntryItem(
                        title: module.label(l10n),
                        icon: module.icon,
                        iconColor: module.accentColor,
                        trailing: _slotTrailing(
                          context,
                          module: module,
                          primary: primary,
                          secondary: secondary,
                          activeSlot: activeSlot,
                        ),
                        onTap: () => assignModule(module),
                      ),
                  ],
                ),
                const SizedBox(height: AppDesignTokens.spacingLg),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: AppDesignTokens.spacingSm,
                  children: [
                    TextButton(
                      onPressed: () async {
                        await controller.reset();
                        if (context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                      child: Text(l10n.commonReset),
                    ),
                    FilledButton(
                      onPressed: primary == secondary
                          ? null
                          : () async {
                              await controller.setPin(0, primary);
                              await controller.setPin(1, secondary);
                              if (context.mounted) {
                                Navigator.pop(context);
                              }
                            },
                      child: Text(l10n.commonSave),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Widget _slotTrailing(
  BuildContext context, {
  required ClientModule module,
  required ClientModule primary,
  required ClientModule secondary,
  required int activeSlot,
}) {
  final l10n = context.l10n;
  final scheme = Theme.of(context).colorScheme;
  final isPrimary = module == primary;
  final isSecondary = module == secondary;

  if (!isPrimary && !isSecondary) {
    return Icon(
      Icons.radio_button_unchecked_rounded,
      size: 20,
      color: scheme.onSurfaceVariant,
    );
  }

  final isTargetSlot =
      (activeSlot == 0 && isPrimary) || (activeSlot == 1 && isSecondary);
  final slotLabel = isPrimary
      ? l10n.shellPinnedModulesPrimary
      : l10n.shellPinnedModulesSecondary;

  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      StatusLabelWidget(
        label: slotLabel,
        color: isTargetSlot ? scheme.primary : scheme.onSurfaceVariant,
        backgroundColor: isTargetSlot
            ? scheme.primaryContainer.withValues(alpha: 0.72)
            : scheme.surfaceContainerHigh,
        radius: 999,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      const SizedBox(width: AppDesignTokens.spacingXs),
      Icon(
        isTargetSlot ? Icons.check_circle_rounded : Icons.swap_horiz_rounded,
        size: 18,
        color: isTargetSlot ? scheme.primary : scheme.onSurfaceVariant,
      ),
    ],
  );
}

class _PreviewNavSlot extends StatelessWidget {
  const _PreviewNavSlot({
    required this.icon,
    required this.label,
    required this.color,
    required this.pinned,
    required this.active,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool pinned;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = pinned
        ? (active ? scheme.primary : color)
        : scheme.onSurfaceVariant.withValues(alpha: 0.72);

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: foreground),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? scheme.onSecondaryContainer : foreground,
              ),
            ),
          ],
        ),
      ),
    );

    if (!pinned || onTap == null) {
      return Expanded(child: content);
    }

    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: Material(
          color: active
              ? scheme.secondaryContainer.withValues(alpha: 0.78)
              : scheme.surfaceContainerLow,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSm),
            side: BorderSide(
              color: active
                  ? scheme.primary.withValues(alpha: 0.65)
                  : scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: InkWell(onTap: onTap, child: content),
        ),
      ),
    );
  }
}
