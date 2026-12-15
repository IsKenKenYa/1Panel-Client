part of 'terminal_settings_page.dart';

extension _TerminalSettingsPageSectionsPart on _TerminalSettingsPageState {
  Widget _buildSettings(BuildContext context) {
    return ChangeNotifierProvider<SettingsProvider>.value(
      value: _provider,
      child: Consumer<SettingsProvider>(
        builder: (context, provider, _) {
          final l10n = context.l10n;
          final terminal = provider.data.terminalSettings!;
          final connection = provider.data.sshConnection;

          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            appBar: AppBar(title: Text(l10n.terminalSettingsTitle)),
            body: ListView(
              padding: AppDesignTokens.pagePadding,
              children: [
                ..._buildPreviewSection(context, terminal),
                ..._buildDisplaySection(context, provider, terminal),
                ..._buildAiSection(context, provider),
                ..._buildCursorBlinkSection(context, provider, terminal),
                ..._buildScrollSection(context, provider, terminal),
                ..._buildStyleSection(context, provider, terminal),
                ..._buildConnectionSection(context, provider, connection),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildPreviewSection(
    BuildContext context,
    TerminalInfo terminal,
  ) {
    final l10n = context.l10n;
    return [
      SectionTitle(l10n.terminalSettingsPreview),
      _PreviewCard(settings: terminal),
      const SizedBox(height: AppDesignTokens.spacingMd),
    ];
  }

  List<Widget> _buildDisplaySection(
    BuildContext context,
    SettingsProvider provider,
    TerminalInfo terminal,
  ) {
    final l10n = context.l10n;

    Widget? colorSwatchTrailing(Color? swatch) => swatch == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18,
                height: 18,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: swatch,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.black12),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          );

    return [
      SectionEntryList(
        title: l10n.terminalSettingsDisplay,
        items: [
          SectionEntryItem(
            icon: Icons.arrow_right_alt_outlined,
            title: l10n.terminalSettingsCursorStyle,
            subtitle: _cursorStyleLabel(context, terminal.cursorStyle),
            onTap: () => _showCursorStyleSheet(provider, terminal),
          ),
          SectionEntryItem(
            icon: Icons.format_size_outlined,
            title: l10n.terminalSettingsFontSize,
            subtitle: terminal.fontSize ?? '14',
            onTap: () => _showNumericSettingSheet(
              context,
              title: l10n.terminalSettingsFontSize,
              initial: double.tryParse(terminal.fontSize ?? '') ?? 14,
              min: 12,
              max: 24,
              step: 1,
              display: (value) => value.toStringAsFixed(0),
              onSave: (value) => provider.updateTerminalSettings(
                fontSize: value.toStringAsFixed(0),
              ),
            ),
          ),
          SectionEntryItem(
            icon: Icons.font_download_outlined,
            title: l10n.terminalSettingsFontFamily,
            subtitle: terminal.fontFamily ?? 'Monaco, Menlo, Consolas',
            onTap: () => _showFontFamilySheet(provider, terminal),
          ),
          SectionEntryItem(
            icon: Icons.format_color_fill_outlined,
            title: l10n.terminalSettingsBackgroundColor,
            subtitle: terminal.backgroundColor ?? '#000000',
            trailing: colorSwatchTrailing(
              _parseColor(terminal.backgroundColor, const Color(0xFF000000)),
            ),
            onTap: () => _showColorPickerDialog(
              context,
              title: l10n.terminalSettingsBackgroundColor,
              initialColor: _parseColor(
                terminal.backgroundColor,
                const Color(0xFF000000),
              ),
              onSave: (color) => provider.updateTerminalSettings(
                backgroundColor: _toHex(color),
              ),
            ),
          ),
          SectionEntryItem(
            icon: Icons.format_color_text_outlined,
            title: l10n.terminalSettingsForegroundColor,
            subtitle: terminal.foregroundColor ?? '#f5f5f5',
            trailing: colorSwatchTrailing(
              _parseColor(terminal.foregroundColor, const Color(0xFFF5F5F5)),
            ),
            onTap: () => _showColorPickerDialog(
              context,
              title: l10n.terminalSettingsForegroundColor,
              initialColor: _parseColor(
                terminal.foregroundColor,
                const Color(0xFFF5F5F5),
              ),
              onSave: (color) => provider.updateTerminalSettings(
                foregroundColor: _toHex(color),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppDesignTokens.spacingMd),
    ];
  }

  List<Widget> _buildAiSection(
    BuildContext context,
    SettingsProvider provider,
  ) {
    final l10n = context.l10n;
    return [
      SectionCard(
        title: l10n.terminalSettingsAiTitle,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDesignTokens.spacingLg,
              ),
              secondary: const Icon(Icons.auto_awesome_outlined),
              title: Text(l10n.terminalSettingsAiEnable),
              value: provider.terminalAiEnabled,
              onChanged: (value) async {
                final success = await provider.updateTerminalAiSetting(
                  enable: value,
                  accountId: provider.terminalAiAccountId,
                  prefix: provider.terminalAiPrefix,
                  riskCommands: provider.terminalAiRiskCommands,
                );
                if (!context.mounted) return;
                if (success) {
                  SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
                } else {
                  SnackBarUtils.showError(context, l10n.commonSaveFailed);
                }
              },
            ),
          ],
        ),
      ),
      SectionEntryList(
        items: [
          SectionEntryItem(
            icon: Icons.account_circle_outlined,
            title: l10n.terminalSettingsAiAccount,
            subtitle: provider.terminalAiAccountId ?? '-',
            onTap: () => _editTerminalAiField(
              context,
              provider,
              field: _TerminalAiField.account,
            ),
          ),
          SectionEntryItem(
            icon: Icons.text_fields_outlined,
            title: l10n.terminalSettingsAiPrefix,
            subtitle: provider.terminalAiPrefix ?? '-',
            onTap: () => _editTerminalAiField(
              context,
              provider,
              field: _TerminalAiField.prefix,
            ),
          ),
          SectionEntryItem(
            icon: Icons.warning_amber_outlined,
            title: l10n.terminalSettingsAiRiskCommands,
            subtitle: provider.terminalAiRiskCommands ?? '-',
            onTap: () => _editTerminalAiField(
              context,
              provider,
              field: _TerminalAiField.riskCommands,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppDesignTokens.spacingMd),
    ];
  }

  List<Widget> _buildCursorBlinkSection(
    BuildContext context,
    SettingsProvider provider,
    TerminalInfo terminal,
  ) {
    final l10n = context.l10n;
    return [
      SectionCard(
        padding: EdgeInsets.zero,
        child: SwitchListTile.adaptive(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppDesignTokens.spacingLg,
          ),
          secondary: const Icon(Icons.flash_on_outlined),
          title: Text(l10n.terminalSettingsCursorBlink),
          value: (terminal.cursorBlink ?? 'Enable').toLowerCase() == 'enable',
          onChanged: (value) async {
            final success = await provider.updateTerminalSettings(
              cursorBlink: value ? 'Enable' : 'Disable',
            );
            if (context.mounted) {
              if (success) {
                SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
              } else {
                SnackBarUtils.showError(context, l10n.commonSaveFailed);
              }
            }
          },
        ),
      ),
      const SizedBox(height: AppDesignTokens.spacingMd),
    ];
  }

  List<Widget> _buildScrollSection(
    BuildContext context,
    SettingsProvider provider,
    TerminalInfo terminal,
  ) {
    final l10n = context.l10n;
    return [
      SectionEntryList(
        title: l10n.terminalSettingsScroll,
        items: [
          SectionEntryItem(
            icon: Icons.history_outlined,
            title: l10n.terminalSettingsScrollback,
            subtitle: terminal.scrollback ?? '1000',
            onTap: () => _showNumericSettingSheet(
              context,
              title: l10n.terminalSettingsScrollback,
              initial: double.tryParse(terminal.scrollback ?? '') ?? 1000,
              min: 100,
              max: 10000,
              step: 100,
              display: (value) => value.toStringAsFixed(0),
              onSave: (value) => provider.updateTerminalSettings(
                scrollback: value.toStringAsFixed(0),
              ),
            ),
          ),
          SectionEntryItem(
            icon: Icons.swipe_outlined,
            title: l10n.terminalSettingsScrollSensitivity,
            subtitle: terminal.scrollSensitivity ?? '6',
            onTap: () => _showNumericSettingSheet(
              context,
              title: l10n.terminalSettingsScrollSensitivity,
              initial: double.tryParse(terminal.scrollSensitivity ?? '') ?? 6,
              min: 0,
              max: 16,
              step: 1,
              display: (value) => value.toStringAsFixed(0),
              onSave: (value) => provider.updateTerminalSettings(
                scrollSensitivity: value.toStringAsFixed(0),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppDesignTokens.spacingMd),
    ];
  }

  List<Widget> _buildStyleSection(
    BuildContext context,
    SettingsProvider provider,
    TerminalInfo terminal,
  ) {
    final l10n = context.l10n;
    return [
      SectionEntryList(
        title: l10n.terminalSettingsStyle,
        items: [
          SectionEntryItem(
            icon: Icons.format_line_spacing_outlined,
            title: l10n.terminalSettingsLineHeight,
            subtitle: terminal.lineHeight ?? '1.2',
            onTap: () => _showNumericSettingSheet(
              context,
              title: l10n.terminalSettingsLineHeight,
              initial: double.tryParse(terminal.lineHeight ?? '') ?? 1.2,
              min: 1.0,
              max: 2.0,
              step: 0.1,
              display: (value) => value.toStringAsFixed(1),
              onSave: (value) => provider.updateTerminalSettings(
                lineHeight: value.toStringAsFixed(1),
              ),
            ),
          ),
          SectionEntryItem(
            icon: Icons.space_bar_outlined,
            title: l10n.terminalSettingsLetterSpacing,
            subtitle: terminal.letterSpacing ?? '0',
            onTap: () => _showNumericSettingSheet(
              context,
              title: l10n.terminalSettingsLetterSpacing,
              initial: double.tryParse(terminal.letterSpacing ?? '') ?? 0,
              min: 0,
              max: 3.5,
              step: 0.5,
              display: (value) => value.toStringAsFixed(1),
              onSave: (value) => provider.updateTerminalSettings(
                letterSpacing: value.toStringAsFixed(1),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppDesignTokens.spacingMd),
    ];
  }

  List<Widget> _buildConnectionSection(
    BuildContext context,
    SettingsProvider provider,
    SshLocalConnectionInfo? connection,
  ) {
    final l10n = context.l10n;
    return [
      SectionCard(
        title: l10n.terminalSettingsDefaultLocalConnection,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDesignTokens.spacingLg,
              ),
              secondary: const Icon(Icons.computer_outlined),
              title: Text(l10n.terminalSettingsShowLocalByDefault),
              subtitle: Text(connection?.summary ?? '-'),
              value: connection?.isVisibleByDefault ?? false,
              onChanged: (value) async {
                final success = await provider
                    .updateDefaultSSHConnectionVisibility(visible: value);
                if (context.mounted) {
                  if (success) {
                    SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
                  } else {
                    SnackBarUtils.showError(context, l10n.commonSaveFailed);
                  }
                }
              },
            ),
            Divider(
              height: 1,
              thickness: 1,
              indent: AppDesignTokens.spacingLg,
              endIndent: AppDesignTokens.spacingLg,
              color: Theme.of(
                context,
              ).colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDesignTokens.spacingLg,
              ),
              leading: const Icon(Icons.settings_ethernet_outlined),
              title: Text(l10n.terminalSettingsCurrentConnection),
              subtitle: Text(connection?.summary ?? '-'),
              trailing: FilledButton.tonal(
                onPressed: () =>
                    showTerminalConnectionDialog(context, provider),
                child: Text(l10n.commonSave),
              ),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDesignTokens.spacingLg,
              ),
              leading: const Icon(Icons.network_check_outlined),
              title: Text(l10n.terminalSettingsTestSavedConnection),
              onTap: () async {
                final ok = await provider.checkLocalSshConnection();
                if (!context.mounted) return;
                if (ok) {
                  SnackBarUtils.showSuccess(
                    context,
                    l10n.terminalSettingsConnectionOk,
                  );
                } else {
                  SnackBarUtils.showError(
                    context,
                    l10n.terminalSettingsConnectionFailed,
                  );
                }
              },
            ),
          ],
        ),
      ),
    ];
  }
}

// Server stores RGB hex (6 chars), but Color() needs ARGB (8 chars).
Color _parseColor(String? raw, Color fallback) {
  if (raw == null || raw.trim().isEmpty) {
    return fallback;
  }
  final normalized = raw.trim().replaceFirst('#', '');
  final full = normalized.length == 6 ? 'FF$normalized' : normalized;
  final value = int.tryParse(full, radix: 16);
  if (value == null) {
    return fallback;
  }
  return Color(value);
}

// Strip alpha prefix -- server expects RGB hex, not ARGB.
String _toHex(Color color) {
  return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
}
