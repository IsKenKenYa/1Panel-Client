part of 'website_ssl_accounts_page.dart';

class _CertificateAuthorityForm extends StatefulWidget {
  const _CertificateAuthorityForm({required this.provider});

  final WebsiteSslAccountsProvider provider;

  @override
  State<_CertificateAuthorityForm> createState() =>
      _CertificateAuthorityFormState();
}

class _CertificateAuthorityFormState extends State<_CertificateAuthorityForm> {
  final nameController = TextEditingController();
  final commonNameController = TextEditingController();
  final countryController = TextEditingController();
  final organizationController = TextEditingController();
  final organizationUintController = TextEditingController();
  final provinceController = TextEditingController();
  final cityController = TextEditingController();
  var keyType = '2048';

  @override
  void dispose() {
    nameController.dispose();
    commonNameController.dispose();
    countryController.dispose();
    organizationController.dispose();
    organizationUintController.dispose();
    provinceController.dispose();
    cityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = widget.provider;
    return AppFormPanel(
      title: l10n.websitesSslAccountsCreateCaAction,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameController,
            decoration: InputDecoration(labelText: l10n.commonName),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: commonNameController,
            decoration: InputDecoration(
              labelText: l10n.websitesSslAccountsCommonNameLabel,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: countryController,
            decoration: InputDecoration(
              labelText: l10n.websitesSslAccountsCountryLabel,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: organizationController,
            decoration: InputDecoration(
              labelText: l10n.websitesSslAccountsOrganizationLabel,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: organizationUintController,
            decoration: InputDecoration(
              labelText: l10n.websitesSslAccountsOrganizationUnitLabel,
            ),
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 12),
          TextField(
            controller: provinceController,
            decoration: InputDecoration(
              labelText: l10n.websitesSslAccountsProvinceLabel,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: cityController,
            decoration: InputDecoration(
              labelText: l10n.websitesSslAccountsCityLabel,
            ),
          ),
        ],
      ),
      confirmLabel: l10n.commonSave,
      onConfirm: () async {
        final name = nameController.text.trim();
        final commonName = commonNameController.text.trim();
        final country = countryController.text.trim();
        final organization = organizationController.text.trim();
        if (name.isEmpty) {
          SnackBarUtils.showError(
            context,
            l10n.websitesSslAccountsValidationNameRequired,
          );
          return;
        }
        if (commonName.isEmpty || country.isEmpty || organization.isEmpty) {
          SnackBarUtils.showError(
            context,
            l10n.websitesSslAccountsValidationRequiredFields,
          );
          return;
        }

        final ok = await provider.createCertificateAuthority(
          name: name,
          commonName: commonName,
          country: country,
          organization: organization,
          keyType: keyType,
          organizationUint: organizationUintController.text.trim(),
          province: provinceController.text.trim(),
          city: cityController.text.trim(),
        );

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

class _ObtainCertificateForm extends StatefulWidget {
  const _ObtainCertificateForm({required this.provider, required this.id});

  final WebsiteSslAccountsProvider provider;
  final int id;

  @override
  State<_ObtainCertificateForm> createState() => _ObtainCertificateFormState();
}

class _ObtainCertificateFormState extends State<_ObtainCertificateForm> {
  final domainsController = TextEditingController();
  final timeController = TextEditingController(text: '1');
  var unit = 'year';
  var keyType = '2048';

  @override
  void dispose() {
    domainsController.dispose();
    timeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = widget.provider;
    return AppFormPanel(
      title: l10n.websitesSslAccountsObtainAction,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: domainsController,
            decoration: InputDecoration(
              labelText: l10n.websitesSslAccountsDomainsLabel,
            ),
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 12),
          TextField(
            controller: timeController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l10n.websitesSslAccountsTimeLabel,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: unit,
            decoration: InputDecoration(
              labelText: l10n.websitesSslAccountsUnitLabel,
            ),
            items: const [
              DropdownMenuItem(value: 'day', child: Text('day')),
              DropdownMenuItem(value: 'month', child: Text('month')),
              DropdownMenuItem(value: 'year', child: Text('year')),
            ],
            onChanged: (value) {
              if (value == null) {
                return;
              }
              setState(() => unit = value);
            },
          ),
        ],
      ),
      onConfirm: () async {
        final domains = domainsController.text.trim();
        final time = int.tryParse(timeController.text.trim());
        if (domains.isEmpty) {
          SnackBarUtils.showError(
            context,
            l10n.websitesSslAccountsValidationDomainsRequired,
          );
          return;
        }
        if (time == null || time <= 0) {
          SnackBarUtils.showError(
            context,
            l10n.websitesSslAccountsValidationTimeInvalid,
          );
          return;
        }
        final ok = await provider.obtainCertificateByAuthority(
          id: widget.id,
          domains: domains,
          keyType: keyType,
          time: time,
          unit: unit,
        );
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
