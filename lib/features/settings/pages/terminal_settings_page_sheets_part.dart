part of 'terminal_settings_page.dart';

const List<String> _fontFamilyOptions = <String>[
  'Monaco',
  'Menlo',
  'Consolas',
  'JetBrains Mono',
  'Fira Code',
  'Cascadia Code',
  'Source Code Pro',
  'Ubuntu Mono',
  'DejaVu Sans Mono',
  'Courier New',
  'Noto Sans Mono CJK SC',
  'Source Han Mono SC',
  'monospace',
];

extension _TerminalSettingsPageSheetsPart on _TerminalSettingsPageState {
  Future<void> _showCursorStyleSheet(
    SettingsProvider provider,
    TerminalInfo terminal,
  ) async {
    final currentStyle = terminal.cursorStyle ?? 'block';
    final l10n = context.l10n;
    final style = await showAppFormSheet<String>(
      context,
      title: l10n.terminalSettingsCursorStyle,
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        children: [
          for (final style in const ['block', 'underline', 'bar'])
            ListTile(
              title: Text(_cursorStyleLabel(sheetContext, style)),
              trailing: currentStyle == style ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(sheetContext, style),
            ),
        ],
      ),
    );
    if (style == null || !mounted) return;
    final success = await provider.updateTerminalSettings(cursorStyle: style);
    if (!mounted) return;
    if (success) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }

  Future<void> _showFontFamilySheet(
    SettingsProvider provider,
    TerminalInfo terminal,
  ) async {
    final l10n = context.l10n;
    final selected = <String>{
      ...((terminal.fontFamily ?? '')
          .split(',')
          .map((item) => item.trim().replaceAll("'", ''))
          .where((item) => item.isNotEmpty)),
    };

    await showAppFormSheet<void>(
      context,
      title: l10n.terminalSettingsFontFamily,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: AppDesignTokens.cardPadding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.terminalSettingsFontFamilyHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: _fontFamilyOptions
                          .map((option) {
                            return CheckboxListTile(
                              value: selected.contains(option),
                              title: Text(option),
                              onChanged: (checked) {
                                setSheetState(() {
                                  if (checked == true) {
                                    selected.add(option);
                                  } else {
                                    selected.remove(option);
                                  }
                                });
                              },
                            );
                          })
                          .toList(growable: false),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            selected
                              ..clear()
                              ..addAll(const <String>[
                                'Monaco',
                                'Menlo',
                                'Consolas',
                                'Courier New',
                                'monospace',
                              ]);
                          });
                        },
                        child: Text(context.l10n.commonReset),
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: () async {
                          final families = selected.isEmpty
                              ? "Monaco, Menlo, Consolas, 'Courier New', monospace"
                              : selected.join(', ');
                          Navigator.pop(sheetContext);
                          final success = await provider.updateTerminalSettings(
                            fontFamily: families,
                          );
                          if (!mounted) return;
                          if (success) {
                            SnackBarUtils.showSuccess(
                              this.context,
                              l10n.commonSaveSuccess,
                            );
                          } else {
                            SnackBarUtils.showError(
                              this.context,
                              l10n.commonSaveFailed,
                            );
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

  Future<void> _showNumericSettingSheet(
    BuildContext context, {
    required String title,
    required double initial,
    required double min,
    required double max,
    required double step,
    required String Function(double value) display,
    required Future<bool> Function(double value) onSave,
  }) async {
    final l10n = context.l10n;
    var value = initial.clamp(min, max);

    final selected = await showAppFormSheet<double>(
      context,
      title: title,
      showCloseButton: false,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final divisions = ((max - min) / step).round();
            return SingleChildScrollView(
              padding: AppDesignTokens.cardPadding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    display(value),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Slider(
                    value: value,
                    min: min,
                    max: max,
                    divisions: divisions <= 0 ? null : divisions,
                    label: display(value),
                    onChanged: (next) {
                      setSheetState(() {
                        value = ((next - min) / step).round() * step + min;
                        value = double.parse(value.toStringAsFixed(2));
                      });
                    },
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: context.l10n.commonDelete,
                        onPressed: value <= min
                            ? null
                            : () => setSheetState(() {
                                value = (value - step).clamp(min, max);
                                value = double.parse(value.toStringAsFixed(2));
                              }),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: context.l10n.commonCreate,
                        onPressed: value >= max
                            ? null
                            : () => setSheetState(() {
                                value = (value + step).clamp(min, max);
                                value = double.parse(value.toStringAsFixed(2));
                              }),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        child: Text(l10n.commonCancel),
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: () => Navigator.pop(sheetContext, value),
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
    if (selected == null || !context.mounted) return;
    final success = await onSave(selected);
    if (!context.mounted) return;
    if (success) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }

  Future<void> _showColorPickerDialog(
    BuildContext context, {
    required String title,
    required Color initialColor,
    required Future<bool> Function(Color color) onSave,
  }) async {
    final l10n = context.l10n;
    Color selected = initialColor;

    final confirmed = await showAppFormDialog(
      context,
      title: title,
      content: BlockPicker(
        pickerColor: initialColor,
        onColorChanged: (color) => selected = color,
      ),
      confirmLabel: l10n.commonSave,
      onConfirm: () async {},
    );
    if (!confirmed || !context.mounted) return;
    final success = await onSave(selected);
    if (!context.mounted) return;
    if (success) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }

  Future<void> _editTerminalAiField(
    BuildContext context,
    SettingsProvider provider, {
    required _TerminalAiField field,
  }) async {
    final l10n = context.l10n;
    switch (field) {
      case _TerminalAiField.account:
        final value = await showAppTextInputDialog(
          context,
          title: l10n.terminalSettingsAiAccount,
          labelText: l10n.terminalSettingsAiAccountField,
          initialValue: provider.terminalAiAccountId ?? '',
          allowEmpty: true,
          keyboardType: TextInputType.number,
        );
        if (value == null || !context.mounted) return;
        _applyTerminalAi(
          context,
          provider,
          accountId: value.trim().isEmpty ? null : value.trim(),
        );
      case _TerminalAiField.prefix:
        final value = await showAppTextInputDialog(
          context,
          title: l10n.terminalSettingsAiPrefix,
          labelText: l10n.terminalSettingsAiPrefixField,
          initialValue: provider.terminalAiPrefix ?? '',
          allowEmpty: true,
        );
        if (value == null || !context.mounted) return;
        _applyTerminalAi(context, provider, prefix: value.trim());
      case _TerminalAiField.riskCommands:
        final value = await showAppTextInputDialog(
          context,
          title: l10n.terminalSettingsAiRiskCommands,
          labelText: l10n.terminalSettingsAiRiskCommandsField,
          initialValue: provider.terminalAiRiskCommands ?? '',
          allowEmpty: true,
          maxLines: 4,
        );
        if (value == null || !context.mounted) return;
        _applyTerminalAi(context, provider, riskCommands: value.trim());
    }
  }

  Future<void> _applyTerminalAi(
    BuildContext context,
    SettingsProvider provider, {
    String? accountId,
    String? prefix,
    String? riskCommands,
  }) async {
    final l10n = context.l10n;
    final success = await provider.updateTerminalAiSetting(
      enable: provider.terminalAiEnabled,
      accountId: accountId ?? provider.terminalAiAccountId,
      prefix: prefix ?? provider.terminalAiPrefix,
      riskCommands: riskCommands ?? provider.terminalAiRiskCommands,
    );
    if (!context.mounted) return;
    if (success) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }
}

String _cursorStyleLabel(BuildContext context, String? value) {
  final l10n = context.l10n;
  switch ((value ?? 'block').toLowerCase()) {
    case 'underline':
      return l10n.terminalSettingsCursorUnderline;
    case 'bar':
      return l10n.terminalSettingsCursorBar;
    case 'block':
    default:
      return l10n.terminalSettingsCursorBlock;
  }
}
