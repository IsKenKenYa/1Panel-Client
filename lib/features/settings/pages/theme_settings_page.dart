import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/features/settings/widgets/settings_scaffold.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_text_scale.dart';
import 'package:onepanel_client/core/theme/theme_controller.dart';
import 'package:onepanel_client/features/settings/widgets/settings_save_action.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

class ThemeSettingsPage extends StatelessWidget {
  const ThemeSettingsPage({super.key});

  static const List<Color> _presetColors = [
    AppDesignTokens.seedColor,
    Colors.blue,
    Colors.lightBlue,
    Colors.cyan,
    Colors.teal,
    Colors.green,
    Colors.lightGreen,
    Colors.lime,
    Colors.yellow,
    Colors.amber,
    Colors.orange,
    Colors.deepOrange,
    Colors.red,
    Colors.pink,
    Colors.purple,
    Colors.deepPurple,
    Colors.indigo,
    Colors.brown,
    Colors.blueGrey,
    Colors.grey,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final themeController = context.watch<ThemeController>();
    final hasSystemPalette = context.watch<ColorScheme?>() != null;
    final rowPadding = const EdgeInsets.symmetric(
      horizontal: AppDesignTokens.spacingLg,
    );

    return SettingsScaffold(
      title: l10n.settingsThemeDisplay,
      body: ListView(
        padding: AppDesignTokens.scrollPagePadding(context),
        children: [
          SectionCard(
            title: l10n.settingsTheme,
            description: l10n.settingsThemeSubtitle,
            padding: EdgeInsets.zero,
            child: RadioGroup<ThemeMode>(
              groupValue: themeController.themeMode,
              onChanged: (value) {
                if (value != null) {
                  saveAppPreference(
                    context,
                    () => themeController.updateThemeMode(value),
                  );
                }
              },
              child: Column(
                children: [
                  RadioListTile(
                    contentPadding: rowPadding,
                    value: ThemeMode.system,
                    title: Text(l10n.themeSystem),
                  ),
                  const _RowDivider(),
                  RadioListTile(
                    contentPadding: rowPadding,
                    value: ThemeMode.light,
                    title: Text(l10n.themeLight),
                  ),
                  const _RowDivider(),
                  RadioListTile(
                    contentPadding: rowPadding,
                    value: ThemeMode.dark,
                    title: Text(l10n.themeDark),
                  ),
                ],
              ),
            ),
          ),
          if (hasSystemPalette) ...[
            const SizedBox(height: AppDesignTokens.spacingLg),
            SectionCard(
              padding: EdgeInsets.zero,
              child: SwitchListTile(
                contentPadding: rowPadding,
                secondary: const Icon(Icons.palette_outlined),
                title: Text(l10n.themeDynamicColor),
                subtitle: Text(l10n.themeDynamicColorDesc),
                value: themeController.useDynamicColor,
                onChanged: (value) => saveAppPreference(
                  context,
                  () => themeController.updateUseDynamicColor(value),
                ),
              ),
            ),
          ],
          if (!hasSystemPalette || !themeController.useDynamicColor) ...[
            const SizedBox(height: AppDesignTokens.spacingLg),
            SectionCard(
              title: l10n.themeSeedColor,
              description: l10n.themeSeedColorFallbackDesc,
              padding: AppDesignTokens.cardPadding,
              child: Wrap(
                spacing: AppDesignTokens.spacingSm,
                runSpacing: AppDesignTokens.spacingSm,
                children: [
                  for (final color in _presetColors)
                    _SeedColorButton(
                      color: color,
                      selected: themeController.seedColor.toARGB32() ==
                          color.toARGB32(),
                      onPressed: () => saveAppPreference(
                        context,
                        () => themeController.updateSeedColor(color),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppDesignTokens.spacingLg),
          SectionCard(
            title: l10n.settingsTextScale,
            description: l10n.settingsTextScaleDesc,
            padding: EdgeInsets.zero,
            child: RadioGroup<AppTextScale>(
              groupValue: themeController.textScale,
              onChanged: (value) {
                if (value != null) {
                  saveAppPreference(
                    context,
                    () => themeController.updateTextScale(value),
                  );
                }
              },
              child: Column(
                children: [
                  RadioListTile(
                    contentPadding: rowPadding,
                    value: AppTextScale.system,
                    title: Text(l10n.settingsTextScaleSystem),
                  ),
                  const _RowDivider(),
                  RadioListTile(
                    contentPadding: rowPadding,
                    value: AppTextScale.large,
                    title: Text(l10n.settingsTextScaleLarge),
                  ),
                  const _RowDivider(),
                  RadioListTile(
                    contentPadding: rowPadding,
                    value: AppTextScale.extraLarge,
                    title: Text(l10n.settingsTextScaleExtraLarge),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingLg),
          SectionCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              contentPadding: rowPadding,
              secondary: const Icon(Icons.motion_photos_off_outlined),
              title: Text(l10n.settingsReduceMotion),
              subtitle: Text(l10n.settingsReduceMotionDesc),
              value: themeController.reduceMotion,
              onChanged: (value) => saveAppPreference(
                context,
                () => themeController.updateReduceMotion(value),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: AppDesignTokens.spacingLg,
      endIndent: AppDesignTokens.spacingLg,
      color: Theme.of(context).colorScheme.outlineVariant.withValues(
            alpha: 0.5,
          ),
    );
  }
}

class _SeedColorButton extends StatelessWidget {
  const _SeedColorButton({
    required this.color,
    required this.selected,
    required this.onPressed,
  });

  final Color color;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final rgb = color.toARGB32() & 0xffffff;
    return Semantics(
      selected: selected,
      child: IconButton(
        tooltip: '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}',
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: color,
          foregroundColor:
              ThemeData.estimateBrightnessForColor(color) == Brightness.dark
                  ? Colors.white
                  : Colors.black,
          minimumSize: const Size.square(kMinInteractiveDimension),
        ),
        icon: selected ? const Icon(Icons.check) : const SizedBox.shrink(),
      ),
    );
  }
}