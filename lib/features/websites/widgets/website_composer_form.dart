import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// Composer 执行参数表单。
class WebsiteComposerForm extends StatefulWidget {
  const WebsiteComposerForm({super.key});

  @override
  State<WebsiteComposerForm> createState() => _WebsiteComposerFormState();
}

class _WebsiteComposerFormState extends State<WebsiteComposerForm> {
  static const List<String> _commands = <String>[
    'install',
    'update',
    'require',
    'create-project',
    'custom',
  ];
  static const List<String> _users = <String>['www-data', 'root'];

  String _command = 'install';
  String _user = 'www-data';
  final TextEditingController _extController = TextEditingController();
  final TextEditingController _dirController = TextEditingController();

  @override
  void dispose() {
    _extController.dispose();
    _dirController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: l10n.websitesComposerTitle,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          DropdownButtonFormField<String>(
            initialValue: _command,
            decoration: InputDecoration(labelText: l10n.websitesComposerCommand),
            items: <DropdownMenuItem<String>>[
              for (final command in _commands)
                DropdownMenuItem<String>(
                  value: command,
                  child: Text(command),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _command = value);
            },
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _extController,
            decoration: InputDecoration(
              labelText: l10n.websitesComposerExtCommand,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          DropdownButtonFormField<String>(
            initialValue: _user,
            decoration: InputDecoration(labelText: l10n.websitesComposerUser),
            items: <DropdownMenuItem<String>>[
              for (final user in _users)
                DropdownMenuItem<String>(
                  value: user,
                  child: Text(user),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _user = value);
            },
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _dirController,
            decoration: InputDecoration(
              labelText: l10n.websitesComposerDir,
            ),
          ),
        ],
      ),
      onConfirm: () async {
        final dir = _dirController.text.trim();
        Navigator.of(context).pop(
          (
            command: _command,
            dir: dir,
            user: _user,
            extCommand: _extController.text.trim(),
          ),
        );
      },
    );
  }
}
