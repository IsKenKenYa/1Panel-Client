import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:onepanel_client/shared/widgets/forms/app_form_panel.dart';

enum AiChannelFieldKind { text, password, multiline, toggle, select, list }

class AiChannelFieldSpec {
  const AiChannelFieldSpec({
    required this.key,
    required this.label,
    this.kind = AiChannelFieldKind.text,
    this.initial = '',
    this.options = const <String>[],
    this.required = false,
    this.visibleWhenKey,
    this.visibleWhenValues = const <String>[],
  });

  final String key;
  final String label;
  final AiChannelFieldKind kind;
  final Object initial;
  final List<String> options;
  final bool required;
  final String? visibleWhenKey;
  final List<String> visibleWhenValues;
}

class AiChannelBotSpec {
  const AiChannelBotSpec({
    required this.fields,
    this.showName = true,
    this.nameFromAccountId = false,
  });

  final List<AiChannelFieldSpec> fields;
  final bool showName;
  final bool nameFromAccountId;
}

bool _isFieldVisible(Map<String, Object?> values, AiChannelFieldSpec spec) {
  final key = spec.visibleWhenKey;
  if (key == null) return true;
  return spec.visibleWhenValues.contains('${values[key] ?? ''}');
}

String _optionLabel(AppLocalizations l10n, String value) {
  return switch (value) {
    'pairing' => l10n.aiAgentChannelsPolicyPairing,
    'open' => l10n.aiAgentChannelsPolicyOpen,
    'allowlist' => l10n.aiAgentChannelsPolicyAllowlist,
    'disabled' => l10n.aiAgentChannelsPolicyDisabled,
    'true' => l10n.aiAgentChannelsMentionTrue,
    'false' => l10n.aiAgentChannelsMentionFalse,
    'group' => l10n.aiAgentChannelsScopeGroup,
    'group_sender' => l10n.aiAgentChannelsScopeGroupSender,
    'group_topic' => l10n.aiAgentChannelsScopeGroupTopic,
    'group_topic_sender' => l10n.aiAgentChannelsScopeGroupTopicSender,
    'off' => l10n.aiAgentChannelsStreamOff,
    'partial' => l10n.aiAgentChannelsStreamPartial,
    'block' => l10n.aiAgentChannelsStreamBlock,
    'progress' => l10n.aiAgentChannelsStreamProgress,
    _ => value,
  };
}

class AiChannelConfigResult {
  const AiChannelConfigResult({
    required this.enabled,
    required this.values,
    required this.bots,
  });

  final bool enabled;
  final Map<String, Object?> values;
  final List<Map<String, Object?>> bots;

  String text(String key) => values[key] is String ? values[key]! as String : '';

  bool flag(String key) => values[key] == true;

  List<String> list(String key) {
    final value = values[key];
    return value is List<String> ? value : const <String>[];
  }
}

Future<AiChannelConfigResult?> showAiChannelConfigDialog(
  BuildContext context, {
  required String title,
  required bool enabled,
  required List<AiChannelFieldSpec> fields,
  required List<Map<String, Object?>> bots,
  AiChannelBotSpec? botSpec,
  required String botCountLabel,
}) {
  return showAdaptiveFormPanel<AiChannelConfigResult>(
    context,
    builder: (dialogContext) => _ChannelConfigPanel(
      title: title,
      enabled: enabled,
      fields: fields,
      bots: bots,
      botSpec: botSpec,
      botCountLabel: botCountLabel,
    ),
  );
}

class _ChannelConfigPanel extends StatefulWidget {
  const _ChannelConfigPanel({
    required this.title,
    required this.enabled,
    required this.fields,
    required this.bots,
    required this.botSpec,
    required this.botCountLabel,
  });

  final String title;
  final bool enabled;
  final List<AiChannelFieldSpec> fields;
  final List<Map<String, Object?>> bots;
  final AiChannelBotSpec? botSpec;
  final String botCountLabel;

  @override
  State<_ChannelConfigPanel> createState() => _ChannelConfigPanelState();
}

class _ChannelConfigPanelState extends State<_ChannelConfigPanel> {
  final _formKey = GlobalKey<FormState>();
  late bool _enabled;
  late final Map<String, Object?> _values;
  late final List<Map<String, Object?>> _bots;

  @override
  void initState() {
    super.initState();
    _enabled = widget.enabled;
    _values = <String, Object?>{
      for (final spec in widget.fields) spec.key: spec.initial,
    };
    _bots = List<Map<String, Object?>>.from(widget.bots);
    if (widget.botSpec != null && _bots.isEmpty) {
      _bots.add(_defaultBot());
    }
  }

  Map<String, Object?> _defaultBot() {
    final spec = widget.botSpec!;
    return <String, Object?>{
      'accountId': 'default',
      'name': spec.nameFromAccountId ? 'default' : 'Default',
      'enabled': true,
      'isDefault': true,
      for (final field in spec.fields) field.key: field.initial,
    };
  }

  bool _visible(AiChannelFieldSpec spec) {
    return _isFieldVisible(_values, spec);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    for (final spec in widget.fields) {
      if (!_visible(spec)) continue;
      if (spec.kind == AiChannelFieldKind.list) {
        _values[spec.key] = _parseList(_values[spec.key]);
      }
    }
    Navigator.of(context).pop(
      AiChannelConfigResult(enabled: _enabled, values: _values, bots: _bots),
    );
  }

  List<String> _parseList(Object? value) {
    final raw = value is String ? value : '';
    return raw
        .split(RegExp(r'[,\n]'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> _editBot(int index) async {
    final spec = widget.botSpec!;
    final result = await showAdaptiveFormPanel<Map<String, Object?>>(
      context,
      builder: (dialogContext) => _BotEditorPanel(
        title: index >= 0
            ? dialogContext.l10n.aiAgentChannelsEditBot
            : dialogContext.l10n.aiAgentChannelsAddBot,
        spec: spec,
        initial: index >= 0 ? _bots[index] : _defaultBot(),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (index >= 0) {
        _bots[index] = result;
      } else {
        _bots.add(result);
      }
    });
  }

  void _removeBot(int index) {
    setState(() => _bots.removeAt(index));
  }

  Widget _field(AiChannelFieldSpec spec) {
    switch (spec.kind) {
      case AiChannelFieldKind.toggle:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(child: Text(spec.label)),
              Switch(
                value: _values[spec.key] == true,
                onChanged: (value) => setState(() => _values[spec.key] = value),
              ),
            ],
          ),
        );
      case AiChannelFieldKind.select:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: DropdownButtonFormField<String>(
            initialValue: '${_values[spec.key] ?? spec.options.first}',
            decoration: InputDecoration(labelText: spec.label),
            items: [
              for (final option in spec.options)
                DropdownMenuItem(
                  value: option,
                  child: Text(_optionLabel(context.l10n, option)),
                ),
            ],
            onChanged: (value) => setState(() => _values[spec.key] = value),
            validator: (value) {
              if (!spec.required) return null;
              return value == null || value.isEmpty
                  ? context.l10n.aiAccountModelFieldRequired
                  : null;
            },
          ),
        );
      case AiChannelFieldKind.list:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: TextFormField(
            initialValue: _initialListText(spec),
            maxLines: 3,
            decoration: InputDecoration(
              labelText: spec.label,
              helperText: context.l10n.aiAgentChannelsListHelper,
            ),
            onChanged: (value) => _values[spec.key] = value,
            validator: (value) {
              if (!spec.required) return null;
              return _parseList(value).isEmpty
                  ? context.l10n.aiAccountModelFieldRequired
                  : null;
            },
          ),
        );
      case AiChannelFieldKind.password:
      case AiChannelFieldKind.multiline:
      case AiChannelFieldKind.text:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: TextFormField(
            initialValue: '${_values[spec.key] ?? ''}',
            obscureText: spec.kind == AiChannelFieldKind.password,
            maxLines: spec.kind == AiChannelFieldKind.multiline ? 3 : 1,
            decoration: InputDecoration(labelText: spec.label),
            onChanged: (value) => _values[spec.key] = value.trim(),
            validator: (value) {
              if (!spec.required) return null;
              return value == null || value.trim().isEmpty
                  ? context.l10n.aiAccountModelFieldRequired
                  : null;
            },
          ),
        );
    }
  }

  String _initialListText(AiChannelFieldSpec spec) {
    final value = _values[spec.key];
    if (value is List) return value.map((item) => '$item').join('\n');
    return '${value ?? ''}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: widget.title,
      confirmLabel: l10n.commonSave,
      onConfirm: _save,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(l10n.aiAgentChannelsEnabled)),
                Switch(
                  value: _enabled,
                  onChanged: (value) => setState(() => _enabled = value),
                ),
              ],
            ),
            for (final spec in widget.fields)
              if (_visible(spec)) _field(spec),
            if (widget.botSpec != null) ...[
              const SizedBox(height: AppDesignTokens.spacingMd),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${widget.botCountLabel} · ${_bots.length}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _editBot(-1),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.commonAdd),
                  ),
                ],
              ),
              for (var index = 0; index < _bots.length; index++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_bots[index]['name'] ?? _bots[index]['accountId'] ?? ''}',
                            ),
                            Text(
                              '${_bots[index]['accountId'] ?? ''}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.commonEdit,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _editBot(index),
                      ),
                      IconButton(
                        tooltip: l10n.commonDelete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _removeBot(index),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BotEditorPanel extends StatefulWidget {
  const _BotEditorPanel({
    required this.title,
    required this.spec,
    required this.initial,
  });

  final String title;
  final AiChannelBotSpec spec;
  final Map<String, Object?> initial;

  @override
  State<_BotEditorPanel> createState() => _BotEditorPanelState();
}

class _BotEditorPanelState extends State<_BotEditorPanel> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, Object?> _values;

  @override
  void initState() {
    super.initState();
    _values = <String, Object?>{
      for (final field in widget.spec.fields) field.key: field.initial,
      ...widget.initial,
    };
  }

  bool _visible(AiChannelFieldSpec spec) {
    return _isFieldVisible(_values, spec);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final accountId = '${_values['accountId'] ?? ''}'.trim();
    final result = <String, Object?>{
      ..._values,
      'accountId': accountId,
      'name': widget.spec.nameFromAccountId
          ? accountId
          : '${_values['name'] ?? ''}'.trim(),
      'enabled': _values['enabled'] != false,
      'isDefault': _values['isDefault'] == true,
    };
    for (final field in widget.spec.fields) {
      if (field.kind == AiChannelFieldKind.list) {
        result[field.key] = _parseList(result[field.key]);
      }
    }
    Navigator.of(context).pop(result);
  }

  List<String> _parseList(Object? value) {
    final raw = value is String ? value : '';
    return raw
        .split(RegExp(r'[,\n]'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  Widget _control(AiChannelFieldSpec spec) {
    switch (spec.kind) {
      case AiChannelFieldKind.toggle:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(child: Text(spec.label)),
              Switch(
                value: _values[spec.key] == true,
                onChanged: (value) => setState(() => _values[spec.key] = value),
              ),
            ],
          ),
        );
      case AiChannelFieldKind.select:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: DropdownButtonFormField<String>(
            initialValue: '${_values[spec.key] ?? spec.options.first}',
            decoration: InputDecoration(labelText: spec.label),
            items: [
              for (final option in spec.options)
                DropdownMenuItem(
                  value: option,
                  child: Text(_optionLabel(context.l10n, option)),
                ),
            ],
            onChanged: (value) => setState(() => _values[spec.key] = value),
            validator: (value) {
              if (!spec.required) return null;
              return value == null || value.isEmpty
                  ? context.l10n.aiAccountModelFieldRequired
                  : null;
            },
          ),
        );
      case AiChannelFieldKind.list:
        final value = _values[spec.key];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: TextFormField(
            initialValue: value is List ? value.map((item) => '$item').join('\n') : '${value ?? ''}',
            maxLines: 3,
            decoration: InputDecoration(
              labelText: spec.label,
              helperText: context.l10n.aiAgentChannelsListHelper,
            ),
            onChanged: (value) => _values[spec.key] = value,
            validator: (value) {
              if (!spec.required) return null;
              return _parseList(value).isEmpty
                  ? context.l10n.aiAccountModelFieldRequired
                  : null;
            },
          ),
        );
      case AiChannelFieldKind.password:
      case AiChannelFieldKind.multiline:
      case AiChannelFieldKind.text:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: TextFormField(
            initialValue: '${_values[spec.key] ?? ''}',
            obscureText: spec.kind == AiChannelFieldKind.password,
            maxLines: spec.kind == AiChannelFieldKind.multiline ? 3 : 1,
            decoration: InputDecoration(labelText: spec.label),
            onChanged: (value) => _values[spec.key] = value.trim(),
            validator: (value) {
              if (!spec.required) return null;
              return value == null || value.trim().isEmpty
                  ? context.l10n.aiAccountModelFieldRequired
                  : null;
            },
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = widget.spec;
    return AppFormPanel(
      title: widget.title,
      confirmLabel: l10n.commonSave,
      onConfirm: _save,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              initialValue: '${_values['accountId'] ?? ''}',
              decoration: InputDecoration(labelText: l10n.aiAgentChannelsAccountId),
              onChanged: (value) => _values['accountId'] = value.trim(),
              validator: (value) {
                return value == null || value.trim().isEmpty
                    ? l10n.aiAccountModelFieldRequired
                    : null;
              },
            ),
            if (spec.showName)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: TextFormField(
                  initialValue: '${_values['name'] ?? ''}',
                  decoration: InputDecoration(labelText: l10n.aiAgentChannelsBotName),
                  onChanged: (value) => _values['name'] = value.trim(),
                ),
              ),
            for (final field in spec.fields)
              if (_visible(field)) _control(field),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(child: Text(l10n.aiAgentChannelsEnabled)),
                  Switch(
                    value: _values['enabled'] != false,
                    onChanged: (value) => setState(() => _values['enabled'] = value),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(child: Text(l10n.aiAgentChannelsDefaultAccount)),
                  Switch(
                    value: _values['isDefault'] == true,
                    onChanged: (value) => setState(() => _values['isDefault'] = value),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
