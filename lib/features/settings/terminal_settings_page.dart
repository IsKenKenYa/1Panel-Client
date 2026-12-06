import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/setting_models.dart';
import 'package:onepanel_client/data/models/ssh_settings_models.dart';
import 'package:onepanel_client/features/settings/providers/settings_provider.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/terminal/services/terminal_appearance.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

class TerminalSettingsPage extends StatefulWidget {
  const TerminalSettingsPage({super.key, this.provider});

  final SettingsProvider? provider;

  @override
  State<TerminalSettingsPage> createState() => _TerminalSettingsPageState();
}

class _TerminalSettingsPageState extends State<TerminalSettingsPage> {
  late final SettingsProvider _provider;
  late Future<bool> _initialLoad;

  static const List<String> _fontFamilyOptions = <String>[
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

  @override
  void initState() {
    super.initState();
    _provider = widget.provider ?? _buildStandaloneProvider();
    _initialLoad = _load();
  }

  /// 单独打开终端设置时自行装配；没有当前服务器就退回通用服务。
  SettingsProvider _buildStandaloneProvider() {
    final server = context.read<CurrentServerController?>()?.currentServer;
    return server == null
        ? SettingsProvider()
        : SettingsProvider.forServer(server);
  }

  Future<bool> _load() async {
    if (!await _provider.loadTerminalSettings() || !mounted) return false;
    await _provider.loadTerminalAiSetting();
    return _provider.loadSSHConnection();
  }

  @override
  void dispose() {
    if (widget.provider == null) {
      _provider.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _initialLoad,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.data == true) {
          return _buildSettings(context);
        }
        return Scaffold(
          appBar: AppBar(title: Text(context.l10n.terminalSettingsTitle)),
          body: snapshot.connectionState == ConnectionState.done
              ? ModuleErrorStateWidget(
                  message: _provider.data.error,
                  onRetry: () => setState(() => _initialLoad = _load()),
                )
              : const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }

  Widget _buildSettings(BuildContext context) {
    return ChangeNotifierProvider<SettingsProvider>.value(
      value: _provider,
      child: Consumer<SettingsProvider>(
        builder: (context, provider, _) {
          final l10n = context.l10n;
          final terminal = provider.data.terminalSettings!;
          final connection = provider.data.sshConnection;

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

          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            appBar: AppBar(title: Text(l10n.terminalSettingsTitle)),
            body: ListView(
              padding: AppDesignTokens.pagePadding,
              children: [
                SectionTitle(l10n.terminalSettingsPreview),
                _PreviewCard(settings: terminal),
                const SizedBox(height: AppDesignTokens.spacingMd),
                SectionEntryList(
                  title: l10n.terminalSettingsDisplay,
                  items: [
                    SectionEntryItem(
                      icon: Icons.arrow_right_alt_outlined,
                      title: l10n.terminalSettingsCursorStyle,
                      subtitle: _cursorStyleLabel(
                        context,
                        terminal.cursorStyle,
                      ),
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
                      subtitle:
                          terminal.fontFamily ?? 'Monaco, Menlo, Consolas',
                      onTap: () => _showFontFamilySheet(provider, terminal),
                    ),
                    SectionEntryItem(
                      icon: Icons.format_color_fill_outlined,
                      title: l10n.terminalSettingsBackgroundColor,
                      subtitle: terminal.backgroundColor ?? '#000000',
                      trailing: colorSwatchTrailing(
                        _parseColor(
                          terminal.backgroundColor,
                          const Color(0xFF000000),
                        ),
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
                        _parseColor(
                          terminal.foregroundColor,
                          const Color(0xFFF5F5F5),
                        ),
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
                            SnackBarUtils.showSuccess(
                              context,
                              l10n.commonSaveSuccess,
                            );
                          } else {
                            SnackBarUtils.showError(
                              context,
                              l10n.commonSaveFailed,
                            );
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
                SectionCard(
                  padding: EdgeInsets.zero,
                  child: SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppDesignTokens.spacingLg,
                    ),
                    secondary: const Icon(Icons.flash_on_outlined),
                    title: Text(l10n.terminalSettingsCursorBlink),
                    value:
                        (terminal.cursorBlink ?? 'Enable').toLowerCase() ==
                        'enable',
                    onChanged: (value) async {
                      final success = await provider.updateTerminalSettings(
                        cursorBlink: value ? 'Enable' : 'Disable',
                      );
                      if (context.mounted) {
                        if (success) {
                          SnackBarUtils.showSuccess(
                            context,
                            l10n.commonSaveSuccess,
                          );
                        } else {
                          SnackBarUtils.showError(
                            context,
                            l10n.commonSaveFailed,
                          );
                        }
                      }
                    },
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingMd),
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
                        initial:
                            double.tryParse(terminal.scrollback ?? '') ?? 1000,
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
                        initial:
                            double.tryParse(terminal.scrollSensitivity ?? '') ??
                            6,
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
                        initial:
                            double.tryParse(terminal.lineHeight ?? '') ?? 1.2,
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
                        initial:
                            double.tryParse(terminal.letterSpacing ?? '') ?? 0,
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
                              .updateDefaultSSHConnectionVisibility(
                                visible: value,
                              );
                          if (context.mounted) {
                            if (success) {
                              SnackBarUtils.showSuccess(
                                context,
                                l10n.commonSaveSuccess,
                              );
                            } else {
                              SnackBarUtils.showError(
                                context,
                                l10n.commonSaveFailed,
                              );
                            }
                          }
                        },
                      ),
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
              ],
            ),
          );
        },
      ),
    );
  }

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

enum _TerminalAiField { account, prefix, riskCommands }

Future<void> showTerminalConnectionDialog(
  BuildContext context,
  SettingsProvider provider,
) async {
  final l10n = context.l10n;
  final loaded = await provider.loadSSHConnection();
  if (!context.mounted) return;
  if (!loaded) {
    SnackBarUtils.showError(
      context,
      provider.data.error ?? l10n.systemSettingsLoadFailed,
    );
    return;
  }
  final current = provider.data.sshConnection;
  await showAdaptiveFormPanel<void>(
    context,
    builder: (_) =>
        _TerminalConnectionForm(provider: provider, current: current),
  );
}

class _TerminalConnectionForm extends StatefulWidget {
  const _TerminalConnectionForm({
    required this.provider,
    required this.current,
  });

  final SettingsProvider provider;
  final SshLocalConnectionInfo? current;

  @override
  State<_TerminalConnectionForm> createState() =>
      _TerminalConnectionFormState();
}

class _TerminalConnectionFormState extends State<_TerminalConnectionForm> {
  late final hostController = TextEditingController(
    text: widget.current?.addr ?? '',
  );
  late final portController = TextEditingController(
    text: (widget.current?.port ?? 22).toString(),
  );
  late final userController = TextEditingController(
    text: widget.current?.user ?? '',
  );
  late final passwordController = TextEditingController(
    text: widget.current?.password ?? '',
  );
  late final privateKeyController = TextEditingController(
    text: widget.current?.privateKey ?? '',
  );
  late final passPhraseController = TextEditingController(
    text: widget.current?.passPhrase ?? '',
  );
  late var authMode = widget.current?.authMode ?? 'password';
  final form = GlobalKey<FormState>();

  @override
  void dispose() {
    hostController.dispose();
    portController.dispose();
    userController.dispose();
    passwordController.dispose();
    privateKeyController.dispose();
    passPhraseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = widget.provider;
    return AppFormPanel(
      title: l10n.terminalSettingsConnectionSetup,
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: hostController,
              decoration: InputDecoration(labelText: l10n.sshSessionsHostLabel),
              validator: (value) => value == null || value.trim().isEmpty
                  ? l10n.serverFormRequired
                  : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: portController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.sshPortLabel),
              validator: (value) {
                final port = int.tryParse(value?.trim() ?? '');
                return port == null || port < 1 || port > 65535
                    ? l10n.websitesDomainValidationPort
                    : null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: userController,
              decoration: InputDecoration(
                labelText: l10n.sshSessionsLoginUserLabel,
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? l10n.serverFormRequired
                  : null,
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(l10n.terminalSettingsConnectionAuthMode),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: <ButtonSegment<String>>[
                ButtonSegment<String>(
                  value: 'password',
                  label: Text(l10n.terminalSettingsConnectionPassword),
                ),
                ButtonSegment<String>(
                  value: 'key',
                  label: Text(l10n.terminalSettingsConnectionPrivateKey),
                ),
              ],
              selected: <String>{authMode},
              onSelectionChanged: (selection) {
                setState(() {
                  authMode = selection.first;
                });
              },
            ),
            const SizedBox(height: 8),
            if (authMode == 'password')
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: l10n.terminalSettingsConnectionPassword,
                ),
              )
            else ...[
              TextFormField(
                controller: privateKeyController,
                minLines: 3,
                maxLines: 6,
                validator: (value) => value == null || value.trim().isEmpty
                    ? l10n.panelTlsValidationPrivateKeyRequired
                    : null,
                decoration: InputDecoration(
                  labelText: l10n.terminalSettingsConnectionPrivateKey,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: passPhraseController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: l10n.terminalSettingsConnectionPassPhrase,
                ),
              ),
            ],
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  final ok = await provider.checkSSHConnection(
                    host: hostController.text.trim(),
                    port: int.tryParse(portController.text.trim()),
                    user: userController.text.trim(),
                    authMode: authMode,
                    password: passwordController.text,
                    privateKey: privateKeyController.text.trim().isEmpty
                        ? null
                        : privateKeyController.text.trim(),
                    passPhrase: passPhraseController.text.trim().isEmpty
                        ? null
                        : passPhraseController.text.trim(),
                  );
                  if (context.mounted) {
                    if (ok) {
                      SnackBarUtils.showSuccess(
                        context,
                        l10n.commonSaveSuccess,
                      );
                    } else {
                      SnackBarUtils.showError(context, l10n.commonSaveFailed);
                    }
                  }
                },
                child: Text(l10n.terminalSettingsTestConnection),
              ),
            ),
          ],
        ),
      ),
      confirmLabel: l10n.commonSave,
      onConfirm: () async {
        if (!form.currentState!.validate()) return;
        final ok = await provider.saveSSHConnection(
          host: hostController.text.trim().isEmpty
              ? null
              : hostController.text.trim(),
          port: int.tryParse(portController.text.trim()),
          user: userController.text.trim().isEmpty
              ? null
              : userController.text.trim(),
          password: authMode == 'password' ? passwordController.text : null,
          privateKey:
              authMode == 'key' && privateKeyController.text.trim().isNotEmpty
              ? privateKeyController.text.trim()
              : null,
          passPhrase:
              authMode == 'key' && passPhraseController.text.trim().isNotEmpty
              ? passPhraseController.text.trim()
              : null,
        );
        if (!context.mounted) {
          return;
        }
        if (ok) {
          SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
        } else {
          SnackBarUtils.showError(context, l10n.commonSaveFailed);
        }
        if (ok) {
          Navigator.pop(context);
        }
      },
    );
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

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.settings});

  final TerminalInfo settings;

  @override
  Widget build(BuildContext context) {
    final terminalTheme = TerminalAppearance.buildTheme(settings);
    final style = TerminalAppearance.buildTextStyle(settings);
    final textStyle = style.toTextStyle(color: terminalTheme.foreground);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        padding: AppDesignTokens.cardPadding,
        color: terminalTheme.background,
        child: DefaultTextStyle(
          style: textStyle,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('root@server:~# ls -la'),
              SizedBox(height: 6),
              Text('drwxr-xr-x  2 root root 4096 Apr 28 00:00 .'),
              SizedBox(height: 6),
              Text('中文宽字符 ABC 你好 world'),
            ],
          ),
        ),
      ),
    );
  }
}
