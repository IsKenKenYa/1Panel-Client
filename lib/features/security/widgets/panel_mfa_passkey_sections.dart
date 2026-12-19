import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/services/passkey_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/security/panel_account_security_provider.dart';
import 'package:onepanel_client/features/security/widgets/panel_session_auth_sheet.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:onepanel_client/ui/desktop/common/widgets/shell_content_host.dart';
import 'package:provider/provider.dart';

/// 1Panel 账号安全应用内管理分区：按需会话登录 + MFA（TOTP）管理 + Passkey 管理。
class PanelMfaPasskeySections extends StatefulWidget {
  const PanelMfaPasskeySections({
    super.key,
    this.securityEntrance,
  });

  final String? securityEntrance;

  @override
  State<PanelMfaPasskeySections> createState() =>
      _PanelMfaPasskeySectionsState();
}

class _PanelMfaPasskeySectionsState extends State<PanelMfaPasskeySections> {
  final TextEditingController _mfaTitleController = TextEditingController();
  final TextEditingController _mfaIntervalController = TextEditingController();
  final TextEditingController _bindCodeController = TextEditingController();
  final ValueNotifier<bool> _hostActive = ValueNotifier<bool>(true);
  bool _wasActive = true;
  bool _signOutScheduled = false;
  bool _isOpeningLoginSheet = false;
  bool _mfaDefaultsSeeded = false;
  bool _mfaSessionIntervalSeeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<PanelAccountSecurityProvider>();
    if (!_mfaDefaultsSeeded) {
      _mfaTitleController.text = provider.defaultMfaTitle;
      _mfaIntervalController.text = '${provider.defaultMfaInterval}';
      _mfaDefaultsSeeded = true;
    }
    if (!provider.sessionActive) {
      _mfaSessionIntervalSeeded = false;
    } else if (!_mfaSessionIntervalSeeded && provider.currentUser != null) {
      _mfaIntervalController.text = '${provider.defaultMfaInterval}';
      _mfaSessionIntervalSeeded = true;
    }
    final isActive = TickerMode.valuesOf(context).enabled &&
        ShellContentHost.isActiveOf(context);
    _hostActive.value = isActive;
    if (_wasActive && !isActive && !_signOutScheduled) {
      if (provider.sessionActive ||
          provider.isAwaitingMfaStep ||
          provider.isAuthenticating ||
          _isOpeningLoginSheet) {
        _signOutScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _signOutScheduled = false;
          if (!mounted || provider.isDisposed) return;
          if (!TickerMode.valuesOf(context).enabled ||
              !ShellContentHost.isActiveOf(context)) {
            unawaited(provider.signOut());
          }
        });
      }
    }
    _wasActive = isActive;
  }

  @override
  void dispose() {
    _hostActive.dispose();
    _mfaTitleController.dispose();
    _mfaIntervalController.dispose();
    _bindCodeController.dispose();
    super.dispose();
  }

  Uint8List? _decodeQrImage(String dataUri) {
    final comma = dataUri.indexOf(',');
    final b64 = comma >= 0 ? dataUri.substring(comma + 1) : dataUri;
    try {
      return base64.decode(b64.trim());
    } on FormatException {
      return null;
    }
  }

  void _showProviderError(
    AppLocalizations l10n,
    String? serverKey,
    String? fallback,
  ) {
    if (!mounted) return;
    SnackBarUtils.showError(
      context,
      localizePanelSessionError(l10n, serverKey: serverKey, fallback: fallback),
    );
  }

  Future<void> _openLoginSheet(PanelAccountSecurityProvider provider) async {
    if (_isOpeningLoginSheet || !provider.isSessionLoginSupported) return;
    setState(() => _isOpeningLoginSheet = true);
    try {
      if (!provider.isUntrustedTransportConfirmed) {
        final l10n = context.l10n;
        final confirmed = await ConfirmActionSheetWidget.show(
          context,
          title: l10n.panelSessionUntrustedTransportTitle,
          message: l10n.panelSessionUntrustedTransportConfirm,
          confirmIcon: Icons.warning_amber_rounded,
          isDestructive: true,
        );
        if (!confirmed ||
            !mounted ||
            !TickerMode.valuesOf(context).enabled ||
            !ShellContentHost.isActiveOf(context)) {
          return;
        }
        provider.confirmUntrustedTransport();
      }
      await PanelSessionAuthSheet.show(
        context,
        provider: provider,
        initialEntrance: widget.securityEntrance,
        activeListenable: _hostActive,
      );
    } finally {
      if (mounted) {
        setState(() => _isOpeningLoginSheet = false);
      }
    }
  }

  Future<void> _signOut(PanelAccountSecurityProvider provider) async {
    final l10n = context.l10n;
    final revoked = await provider.signOut();
    if (!mounted) return;
    if (!revoked && provider.actionError != null) {
      _showProviderError(l10n, provider.actionErrorKey, provider.actionError);
    }
  }

  Future<void> _loadMfaSetup(PanelAccountSecurityProvider provider) async {
    final l10n = context.l10n;
    final title = _mfaTitleController.text.trim();
    if (title.isEmpty) {
      SnackBarUtils.showError(context, l10n.serverFormRequired);
      return;
    }
    final interval = int.tryParse(_mfaIntervalController.text.trim());
    if (interval == null || interval < 15 || interval > 60) {
      SnackBarUtils.showError(context, l10n.panelSessionMfaIntervalRangeError);
      return;
    }
    final ok = await provider.loadMfaSetup(title: title, interval: interval);
    if (!mounted) return;
    if (!ok && provider.actionError != null) {
      _showProviderError(l10n, provider.actionErrorKey, provider.actionError);
    }
  }

  Future<void> _bindMfa(PanelAccountSecurityProvider provider) async {
    final l10n = context.l10n;
    final code = _bindCodeController.text.trim();
    if (code.length < 6) {
      SnackBarUtils.showError(context, l10n.securitySettingsMfaCodeHint);
      return;
    }
    final ok = await provider.bindMfa(code);
    if (!mounted) return;
    if (ok) {
      _bindCodeController.clear();
      SnackBarUtils.showSuccess(context, l10n.panelSessionMfaBindSuccess);
    } else if (provider.actionError != null) {
      _showProviderError(l10n, provider.actionErrorKey, provider.actionError);
    }
  }

  Future<void> _unbindMfa(PanelAccountSecurityProvider provider) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.securitySettingsMfaUnbind,
      message: l10n.securitySettingsMfaUnbindDesc,
      confirmIcon: Icons.link_off_rounded,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await provider.unbindMfa();
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.securitySettingsMfaUnbound);
    } else if (provider.actionError != null) {
      _showProviderError(l10n, provider.actionErrorKey, provider.actionError);
    }
  }

  Future<void> _registerPasskey(PanelAccountSecurityProvider provider) async {
    final l10n = context.l10n;
    final name = await showAppTextInputDialog(
      context,
      title: l10n.securitySettingsPasskeyRegister,
      labelText: l10n.securitySettingsPasskeyName,
      hintText: l10n.securitySettingsPasskeyNameHint,
      confirmLabel: l10n.commonConfirm,
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    final ok = await provider.registerPasskey(name);
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.panelSessionPasskeyRegistered);
    } else if (provider.actionError != null) {
      _showProviderError(l10n, provider.actionErrorKey, provider.actionError);
    }
  }

  Future<void> _deletePasskey(
    PanelAccountSecurityProvider provider, {
    required String id,
    required String name,
  }) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.securitySettingsPasskeyDeleteTitle,
      message: l10n.securitySettingsPasskeyDeleteMessage(name),
      confirmIcon: Icons.delete_outline,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await provider.deletePasskey(id);
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.panelSessionPasskeyDeleted);
    } else if (provider.actionError != null) {
      _showProviderError(l10n, provider.actionErrorKey, provider.actionError);
    }
  }

  String _localizedPasskeyUnavailableReason(
    AppLocalizations l10n,
    PasskeyAvailabilityResult availability,
  ) {
    switch (availability.issueCode) {
      case PasskeyIssueCode.appleAssociatedDomain:
        return l10n.panelSessionPasskeyAppleDomain;
      case PasskeyIssueCode.androidOrigin:
        return l10n.panelSessionPasskeyAndroidOrigin;
      case PasskeyIssueCode.windowsCustomPort:
        return l10n.panelSessionPasskeyWindowsPort;
      case null:
        final reason = availability.reason?.trim() ?? '';
        return reason.isEmpty
            ? l10n.securitySettingsPasskeyUnsupportedDesc
            : reason;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PanelAccountSecurityProvider>();
    if (!provider.isOnePanel) {
      return const SizedBox.shrink();
    }
    if (!provider.sessionActive) {
      _mfaSessionIntervalSeeded = false;
    } else if (!_mfaSessionIntervalSeeded && provider.currentUser != null) {
      _mfaIntervalController.text = '${provider.defaultMfaInterval}';
      _mfaSessionIntervalSeeded = true;
    }

    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final refreshMessage = provider.refreshError == null
        ? null
        : localizePanelSessionError(
            l10n,
            serverKey: provider.refreshErrorKey,
            fallback: provider.refreshError,
          );

    return PartialErrorToastListener(
      errorMessage: refreshMessage,
      hasCachedData: provider.sessionActive && provider.currentUser != null,
      onRetry: provider.refreshSessionData,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionCard(
            title: l10n.panelSessionSectionTitle,
            isBusy: provider.isBusy,
            action: !provider.isSessionLoginSupported
                ? null
                : provider.sessionActive
                    ? Wrap(
                        spacing: AppDesignTokens.spacingXs,
                        children: [
                          IconButton(
                            tooltip: l10n.commonRefresh,
                            onPressed: provider.isBusy
                                ? null
                                : provider.refreshSessionData,
                            icon: const Icon(Icons.refresh_outlined),
                          ),
                          TextButton(
                            onPressed: provider.isBusy
                                ? null
                                : () => _signOut(provider),
                            child: Text(l10n.panelSessionSignOutAction),
                          ),
                        ],
                      )
                    : FilledButton.tonalIcon(
                        onPressed:
                            _isOpeningLoginSheet || provider.isAuthenticating
                                ? null
                                : () => _openLoginSheet(provider),
                        icon: const Icon(Icons.login_rounded),
                        label: Text(l10n.panelSessionSignInAction),
                      ),
            child: provider.hasInitError
                ? ModuleErrorStateWidget(
                    message: localizePanelSessionError(
                      l10n,
                      serverKey: provider.initErrorKey,
                      fallback: provider.initError,
                    ),
                    onRetry: provider.retryInitialize,
                  )
                : !provider.isSessionLoginSupported
                    ? ExpressiveHint(
                        message: l10n.panelSessionWebUnsupportedDesc,
                        icon: Icons.open_in_browser_outlined,
                      )
                    : provider.sessionActive
                        ? ExpressiveRow(
                            leadingIcon: Icons.verified_user_outlined,
                            title: l10n.panelSessionSignedInAs(
                              provider.currentUser?.name ?? '-',
                            ),
                            subtitle: widget.securityEntrance?.isNotEmpty == true
                                ? l10n.securitySettingsSecurityEntrance
                                : null,
                            trailing: StatusLabelWidget(
                              label: l10n.serverOnline,
                              color: AppDesignTokens.success,
                            ),
                          )
                        : ExpressiveHint(
                            message: l10n.panelSessionSignedOutDesc,
                            icon: Icons.lock_person_outlined,
                          ),
          ),
          if (!provider.hasInitError &&
              !provider.sessionActive &&
              provider.actionError != null) ...[
            const SizedBox(height: AppDesignTokens.spacingMd),
            SectionCard(
              child: ExpressiveHint(
                message: localizePanelSessionError(
                  l10n,
                  serverKey: provider.actionErrorKey,
                  fallback: provider.actionError,
                ),
                icon: Icons.error_outline,
                isError: true,
              ),
            ),
          ],
          if (provider.sessionActive) ...[
            const SizedBox(height: AppDesignTokens.spacingLg),
            _buildMfaSection(context, provider, l10n, scheme),
            const SizedBox(height: AppDesignTokens.spacingLg),
            _buildPasskeySection(context, provider, l10n, scheme),
          ],
        ],
      ),
    );
  }

  Widget _buildMfaSection(
    BuildContext context,
    PanelAccountSecurityProvider provider,
    AppLocalizations l10n,
    ColorScheme scheme,
  ) {
    final setup = provider.mfaSetup;
    final qrBytes = setup == null ? null : _decodeQrImage(setup.qrImage);

    return SectionCard(
      title: l10n.securitySettingsMfaSection,
      isBusy: provider.isBusy,
      action: StatusLabelWidget(
        label: provider.mfaEnabled
            ? l10n.systemSettingsEnabled
            : l10n.systemSettingsDisabled,
        color: provider.mfaEnabled
            ? AppDesignTokens.success
            : scheme.onSurfaceVariant,
      ),
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (provider.mfaEnabled) ...[
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                foregroundColor: scheme.error,
              ),
              onPressed: provider.isBusy ? null : () => _unbindMfa(provider),
              icon: const Icon(Icons.link_off_rounded),
              label: Text(l10n.securitySettingsMfaUnbind),
            ),
          ] else ...[
            TextField(
              controller: _mfaTitleController,
              enabled: !provider.isBusy,
              onChanged: (_) => provider.clearMfaSetup(),
              decoration: InputDecoration(
                labelText: l10n.panelSessionMfaTitleLabel,
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingMd),
            TextField(
              controller: _mfaIntervalController,
              enabled: !provider.isBusy,
              keyboardType: TextInputType.number,
              onChanged: (_) => provider.clearMfaSetup(),
              decoration: InputDecoration(
                labelText: l10n.panelSessionMfaIntervalLabel,
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingMd),
            if (setup == null)
              FilledButton.icon(
                onPressed:
                    provider.isBusy ? null : () => _loadMfaSetup(provider),
                icon: const Icon(Icons.qr_code_2_rounded),
                label: Text(l10n.securityLoadInfo),
              )
            else
              OutlinedButton.icon(
                onPressed:
                    provider.isBusy ? null : () => _loadMfaSetup(provider),
                icon: const Icon(Icons.refresh_outlined),
                label: Text(l10n.securityLoadInfo),
              ),
            if (setup != null) ...[
              const SizedBox(height: AppDesignTokens.spacingMd),
              Text(
                l10n.securitySettingsMfaScanQr,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              if (qrBytes != null)
                Center(
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusMd),
                    child: Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(8),
                      child: Image.memory(qrBytes, width: 176, height: 176),
                    ),
                  ),
                ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      l10n.securitySettingsMfaSecret(setup.secret),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.panelSessionMfaCopySecret,
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: setup.secret),
                      );
                      if (context.mounted) {
                        SnackBarUtils.showSuccess(
                          context,
                          l10n.commonCopySuccess,
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_all_outlined),
                  ),
                ],
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextField(
                controller: _bindCodeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: l10n.securitySettingsMfaCode,
                  hintText: l10n.securitySettingsMfaCodeHint,
                ),
              ),
              const SizedBox(height: AppDesignTokens.spacingSm),
              FilledButton.icon(
                onPressed: provider.isBusy ? null : () => _bindMfa(provider),
                icon: const Icon(Icons.verified_outlined),
                label: Text(l10n.securitySettingsMfaBind),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildPasskeySection(
    BuildContext context,
    PanelAccountSecurityProvider provider,
    AppLocalizations l10n,
    ColorScheme scheme,
  ) {
    final passkeys = provider.passkeys;
    final deviceSupported = provider.passkeyAvailability.isSupported;
    final httpsReady = provider.isHttpsConnection;

    return SectionCard(
      title: l10n.securitySettingsPasskeySection,
      description: l10n.securitySettingsPasskeyRegisterDesc,
      isBusy: provider.isBusy,
      action: FilledButton.tonalIcon(
        onPressed: provider.canRegisterPasskey
            ? () => _registerPasskey(provider)
            : null,
        icon: const Icon(Icons.fingerprint_rounded),
        label: Text(l10n.securitySettingsPasskeyRegister),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!provider.passkeysSupported)
            ExpressiveHint(
              message: l10n.panelSessionPasskeyUnsupportedVersion,
              icon: Icons.info_outline,
            )
          else if (!httpsReady)
            ExpressiveHint(
              message: l10n.panelSessionPasskeyHttpsRequired,
              icon: Icons.https_outlined,
            )
          else if (!deviceSupported)
            ExpressiveHint(
              message: _localizedPasskeyUnavailableReason(
                l10n,
                provider.passkeyAvailability,
              ),
              icon: Icons.info_outline,
            ),
          if (provider.passkeyLoadError != null) ...[
            ExpressiveHint(
              message: localizePanelSessionError(
                l10n,
                serverKey: provider.passkeyLoadErrorKey,
                fallback: provider.passkeyLoadError,
              ),
              icon: Icons.error_outline,
              isError: true,
            ),
            const SizedBox(height: AppDesignTokens.spacingSm),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: provider.isBusy ? null : provider.retryPasskeys,
                icon: const Icon(Icons.refresh_outlined),
                label: Text(l10n.commonRetry),
              ),
            ),
          ] else if (!provider.passkeysSupported)
            const SizedBox.shrink()
          else if (passkeys.isEmpty)
            ExpressiveHint(
              message: l10n.securitySettingsPasskeyEmpty,
              icon: Icons.key_off_outlined,
            )
          else
            for (var i = 0; i < passkeys.length; i++) ...[
              ExpressiveRow(
                leadingIcon: Icons.key_outlined,
                title: (passkeys[i].name ?? '').isEmpty
                    ? 'Passkey'
                    : passkeys[i].name!,
                meta: [
                  if ((passkeys[i].createdAt ?? '').isNotEmpty)
                    '${l10n.securitySettingsPasskeyCreatedAt}: ${passkeys[i].createdAt}',
                  if ((passkeys[i].lastUsedAt ?? '').isNotEmpty)
                    '${l10n.securitySettingsPasskeyLastUsedAt}: ${passkeys[i].lastUsedAt}',
                ],
                trailing: IconButton(
                  tooltip: l10n.commonDelete,
                  onPressed: provider.isBusy || (passkeys[i].id ?? '').isEmpty
                      ? null
                      : () => _deletePasskey(
                            provider,
                            id: passkeys[i].id!,
                            name: passkeys[i].name ?? 'Passkey',
                          ),
                  icon: Icon(Icons.delete_outline, color: scheme.error),
                ),
              ),
              if (i < passkeys.length - 1)
                Divider(
                  height: 1,
                  indent: AppDesignTokens.spacingLg,
                  endIndent: AppDesignTokens.spacingLg,
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
            ],
        ],
      ),
    );
  }
}
