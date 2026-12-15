part of 'terminal_settings_page.dart';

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
