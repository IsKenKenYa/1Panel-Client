part of 'website_ssl_accounts_page.dart';

class _DnsAccountForm extends StatefulWidget {
  const _DnsAccountForm({required this.provider, this.existing});

  final WebsiteSslAccountsProvider provider;
  final Map<String, dynamic>? existing;

  @override
  State<_DnsAccountForm> createState() => _DnsAccountFormState();
}

class _DnsAccountFormState extends State<_DnsAccountForm> {
  late final initialAuthorization = _normalizeAuthorizationMap(
    widget.existing?['authorization'],
  );
  late final authorizationController = TextEditingController(
    text: jsonEncode(initialAuthorization),
  );
  late final TextEditingController nameController;
  late String selectedType;
  late Map<String, TextEditingController> templateControllers;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing ?? const <String, dynamic>{};
    final name = _readString(existing, const ['name']);
    nameController = TextEditingController(text: name == '-' ? '' : name);
    final existingType = _readString(existing, const ['type']);
    selectedType = existingType == '-'
        ? kDnsProviderTemplates.first.type
        : existingType;
    templateControllers = buildTemplateControllers(
      findDnsTemplate(selectedType),
    );
  }

  Map<String, TextEditingController> buildTemplateControllers(
    DnsProviderTemplate? template,
  ) {
    return {
      if (template != null)
        for (final field in template.fields)
          field.key: TextEditingController(
            text: initialAuthorization[field.key]?.toString() ?? '',
          ),
    };
  }

  @override
  void dispose() {
    nameController.dispose();
    authorizationController.dispose();
    for (final controller in templateControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = widget.provider;
    final existing = widget.existing;
    final isEdit = existing != null;
    final id = isEdit ? provider.resolveAccountId(existing) : null;
    final template = findDnsTemplate(selectedType);
    return AppFormPanel(
      title: isEdit
          ? l10n.websitesSslAccountsEditDnsAction
          : l10n.websitesSslAccountsCreateDnsAction,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameController,
            decoration: InputDecoration(labelText: l10n.commonName),
          ),
          const SizedBox(height: 12),
          if (!isEdit)
            DropdownButtonFormField<String>(
              initialValue: selectedType,
              decoration: InputDecoration(
                labelText: l10n.websitesSslAccountsTypeLabel,
              ),
              items: [
                for (final t in kDnsProviderTemplates)
                  DropdownMenuItem(value: t.type, child: Text(t.type)),
                const DropdownMenuItem(value: 'custom', child: Text('custom')),
              ],
              onChanged: (value) {
                if (value == null) return;
                final previousControllers = templateControllers;
                setState(() {
                  selectedType = value;
                  templateControllers = buildTemplateControllers(
                    findDnsTemplate(value),
                  );
                });
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  for (final controller in previousControllers.values) {
                    controller.dispose();
                  }
                });
              },
            )
          else
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.websitesSslAccountsTypeLabel),
              subtitle: Text(selectedType),
            ),
          const SizedBox(height: 12),
          if (template != null)
            DnsDynamicAuthFields(
              key: ValueKey(template.type),
              template: template,
              controllers: templateControllers,
            )
          else
            TextField(
              controller: authorizationController,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: l10n.websitesSslAccountsAuthorizationLabel,
              ),
            ),
        ],
      ),
      confirmLabel: l10n.commonSave,
      onConfirm: () async {
        final name = nameController.text.trim();
        final type = selectedType;
        if (name.isEmpty) {
          SnackBarUtils.showError(
            context,
            l10n.websitesSslAccountsValidationNameRequired,
          );
          return;
        }

        late final Map<String, dynamic>? authorization;
        if (template != null) {
          final auth = <String, dynamic>{};
          for (final field in template.fields) {
            final value = templateControllers[field.key]?.text.trim() ?? '';
            auth[field.key] = value;
          }
          if (auth.values.every((v) => (v as String).isEmpty)) {
            SnackBarUtils.showError(
              context,
              l10n.websitesSslAccountsValidationAuthorizationRequired,
            );
            return;
          }
          authorization = auth;
        } else {
          authorization = _parseAuthorization(authorizationController.text);
          if (authorization == null) {
            SnackBarUtils.showError(
              context,
              l10n.websitesSslAccountsValidationAuthorizationInvalid,
            );
            return;
          }
          if (authorization.isEmpty) {
            SnackBarUtils.showError(
              context,
              l10n.websitesSslAccountsValidationAuthorizationRequired,
            );
            return;
          }
        }

        late final bool ok;
        if (isEdit) {
          if (id == null) {
            SnackBarUtils.showError(context, l10n.websitesSslAccountsMissingId);
            return;
          }
          ok = await provider.updateDnsAccount(
            id: id,
            name: name,
            type: type,
            authorization: authorization,
          );
        } else {
          ok = await provider.createDnsAccount(
            name: name,
            type: type,
            authorization: authorization,
          );
        }

        if (!context.mounted) {
          return;
        }
        if (ok) {
          Navigator.of(context).pop();
          SnackBarUtils.showSuccess(context, l10n.websitesOperateSuccess);
          return;
        }
        SnackBarUtils.showError(
          context,
          provider.operationError ?? l10n.websitesOperateFailed,
        );
      },
    );
  }
}

class _AcmeAccountForm extends StatefulWidget {
  const _AcmeAccountForm({required this.provider, this.existing});

  final WebsiteSslAccountsProvider provider;
  final Map<String, dynamic>? existing;

  @override
  State<_AcmeAccountForm> createState() => _AcmeAccountFormState();
}

class _AcmeAccountFormState extends State<_AcmeAccountForm> {
  late final TextEditingController emailController;
  late String type;
  late bool useProxy;
  var keyType = '2048';

  @override
  void initState() {
    super.initState();
    final existing = widget.existing ?? const <String, dynamic>{};
    final email = _readString(existing, const ['email']);
    emailController = TextEditingController(text: email == '-' ? '' : email);
    final existingType = _readString(existing, const ['type']);
    type = existingType == '-' ? 'letsencrypt' : existingType;
    useProxy = _readBool(existing, const ['useProxy']);
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = widget.provider;
    final existing = widget.existing;
    final isEdit = existing != null;
    final id = isEdit ? provider.resolveAccountId(existing) : null;

    return AppFormPanel(
      title: isEdit
          ? l10n.websitesSslAccountsEditAcmeAction
          : l10n.websitesSslAccountsCreateAcmeAction,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: emailController,
            enabled: !isEdit,
            decoration: InputDecoration(
              labelText: l10n.websitesSslAccountsEmailLabel,
            ),
          ),
          const SizedBox(height: 12),
          if (!isEdit)
            DropdownButtonFormField<String>(
              initialValue: type,
              decoration: InputDecoration(
                labelText: l10n.websitesSslAccountsTypeLabel,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'letsencrypt',
                  child: Text('letsencrypt'),
                ),
                DropdownMenuItem(value: 'zerossl', child: Text('zerossl')),
                DropdownMenuItem(value: 'buypass', child: Text('buypass')),
                DropdownMenuItem(value: 'google', child: Text('google')),
                DropdownMenuItem(value: 'custom', child: Text('custom')),
              ],
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                setState(() => type = value);
              },
            )
          else
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.websitesSslAccountsTypeLabel),
              subtitle: Text(type),
            ),
          const SizedBox(height: 12),
          if (!isEdit)
            DropdownButtonFormField<String>(
              initialValue: keyType,
              decoration: InputDecoration(
                labelText: l10n.websitesSslAccountsKeyTypeLabel,
              ),
              items: const [
                DropdownMenuItem(value: '2048', child: Text('2048')),
                DropdownMenuItem(value: '3072', child: Text('3072')),
                DropdownMenuItem(value: '4096', child: Text('4096')),
                DropdownMenuItem(value: '8192', child: Text('8192')),
                DropdownMenuItem(value: 'P256', child: Text('P256')),
                DropdownMenuItem(value: 'P384', child: Text('P384')),
              ],
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                setState(() => keyType = value);
              },
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: useProxy,
            onChanged: (value) => setState(() => useProxy = value),
            title: Text(l10n.websitesSslAccountsUseProxyLabel),
          ),
        ],
      ),
      confirmLabel: l10n.commonSave,
      onConfirm: () async {
        final email = emailController.text.trim();
        if (!isEdit && email.isEmpty) {
          SnackBarUtils.showError(
            context,
            l10n.websitesSslAccountsValidationEmailRequired,
          );
          return;
        }

        late final bool ok;
        if (isEdit) {
          if (id == null) {
            SnackBarUtils.showError(context, l10n.websitesSslAccountsMissingId);
            return;
          }
          ok = await provider.updateAcmeAccount(id: id, useProxy: useProxy);
        } else {
          ok = await provider.createAcmeAccount(
            email: email,
            type: type,
            keyType: keyType,
            useProxy: useProxy,
          );
        }

        if (!context.mounted) {
          return;
        }
        if (ok) {
          Navigator.of(context).pop();
          SnackBarUtils.showSuccess(context, l10n.websitesOperateSuccess);
          return;
        }
        SnackBarUtils.showError(
          context,
          provider.operationError ?? l10n.websitesOperateFailed,
        );
      },
    );
  }
}

Map<String, dynamic>? _parseAuthorization(String value) {
  final text = value.trim();
  if (text.isEmpty) {
    return <String, dynamic>{};
  }
  try {
    final decoded = jsonDecode(text);
    if (decoded is! Map) {
      return null;
    }
    return decoded.map(
      (key, dynamic value) => MapEntry(key.toString(), value.toString()),
    );
  } catch (_) {
    return null;
  }
}

Map<String, dynamic> _normalizeAuthorizationMap(dynamic value) {
  if (value is! Map) {
    return <String, dynamic>{};
  }
  return value.map(
    (dynamic key, dynamic value) => MapEntry(key.toString(), value.toString()),
  );
}
