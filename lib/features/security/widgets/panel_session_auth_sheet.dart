import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/features/security/panel_account_security_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

String localizePanelSessionError(
  AppLocalizations l10n, {
  String? serverKey,
  String? fallback,
}) {
  switch (serverKey) {
    case 'ErrAuth':
      return l10n.panelSessionErrAuth;
    case 'ErrEntrance':
      return l10n.panelSessionErrEntrance;
    case 'ErrCaptchaCode':
      return l10n.panelSessionErrCaptcha;
    case 'ErrMFA':
      return l10n.panelSessionErrMfa;
    case 'ErrLoginLocked':
      return l10n.panelSessionErrLocked;
    case 'ErrPasskeyDisabled':
      return l10n.panelSessionErrPasskeyDisabled;
    case 'ErrPasskeyNotConfigured':
      return l10n.panelSessionErrPasskeyNotConfigured;
    case 'ErrPasskeyLimit':
      return l10n.panelSessionErrPasskeyLimit;
    case 'ErrPasskeyDuplicate':
      return l10n.panelSessionErrPasskeyDuplicate;
    case 'ErrSessionRemoteLogout':
      return l10n.panelSessionErrRemoteLogout;
    case 'ErrSessionBrowserUnsupported':
      return l10n.panelSessionWebUnsupportedDesc;
    case 'ErrSessionInvalidUrl':
      return l10n.webConnectionAddressInvalid;
    case 'ErrSessionPublicKey':
      return l10n.panelSessionErrPublicKeyMissing;
    case 'ErrSessionRedirect':
      return l10n.panelSessionErrRedirectBlocked;
    case 'ErrSessionHtmlFallback':
      return l10n.panelSessionErrHtmlFallback;
    case 'ErrSessionUntrustedTransport':
      return l10n.panelSessionErrUntrustedTransport;
    case 'ErrSessionLoginFailed':
      return l10n.panelSessionErrLoginFailed;
    case 'ErrSessionMfaMissing':
      return l10n.panelSessionErrMfaSessionMissing;
    case 'ErrSessionMfaVerifyFailed':
      return l10n.panelSessionErrMfaVerifyFailed;
    default:
      final trimmed = fallback?.trim() ?? '';
      return trimmed.isEmpty ? l10n.commonOperationFailed : trimmed;
  }
}

/// 引导用户输入 1Panel 面板账号密码以建立临时内存会话。
class PanelSessionAuthSheet {
  const PanelSessionAuthSheet._();

  static Future<bool> show(
    BuildContext context, {
    required PanelAccountSecurityProvider provider,
    String? initialEntrance,
    ValueListenable<bool>? activeListenable,
  }) async {
    await provider.prepareLogin();
    if (!context.mounted) return false;
    if (activeListenable != null && !activeListenable.value) {
      provider.cancelMfaStep();
      return false;
    }
    return showPrepared(
      context,
      provider: provider,
      initialEntrance: initialEntrance,
      activeListenable: activeListenable,
    );
  }

  static Future<bool> showPrepared(
    BuildContext context, {
    required PanelAccountSecurityProvider provider,
    String? initialEntrance,
    ValueListenable<bool>? activeListenable,
  }) async {
    final authenticated = await showAppDialog<bool>(
      context,
      barrierDismissible: false,
      builder: (_) => ChangeNotifierProvider<PanelAccountSecurityProvider>.value(
        value: provider,
        child: _PanelSessionAuthDialog(
          initialEntrance: initialEntrance,
          activeListenable: activeListenable,
        ),
      ),
    );
    return authenticated == true;
  }
}

class _PanelSessionAuthDialog extends StatefulWidget {
  const _PanelSessionAuthDialog({
    this.initialEntrance,
    this.activeListenable,
  });

  final String? initialEntrance;
  final ValueListenable<bool>? activeListenable;

  @override
  State<_PanelSessionAuthDialog> createState() =>
      _PanelSessionAuthDialogState();
}

class _PanelSessionAuthDialogState extends State<_PanelSessionAuthDialog> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _captchaController = TextEditingController();
  late final _entranceController = TextEditingController(
    text: widget.initialEntrance ?? '',
  );
  final _mfaCodeController = TextEditingController();
  bool _obscurePassword = true;
  bool _closedByInactivity = false;

  @override
  void initState() {
    super.initState();
    widget.activeListenable?.addListener(_onHostActivityChanged);
  }

  void _onHostActivityChanged() {
    if (_closedByInactivity || !mounted) return;
    if (widget.activeListenable?.value == false) {
      _closedByInactivity = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.activeListenable?.value != false) return;
        Navigator.of(context).pop(false);
      });
    }
  }

  @override
  void dispose() {
    widget.activeListenable?.removeListener(_onHostActivityChanged);
    _usernameController.dispose();
    _passwordController.dispose();
    _captchaController.dispose();
    _entranceController.dispose();
    _mfaCodeController.dispose();
    super.dispose();
  }

  Uint8List? _decodeCaptchaBytes(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final comma = raw.indexOf(',');
    final b64 = comma >= 0 ? raw.substring(comma + 1) : raw;
    try {
      return base64.decode(b64.trim());
    } on FormatException {
      return null;
    }
  }

  Future<void> _submit(PanelAccountSecurityProvider provider) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final localeCode = Localizations.localeOf(context).languageCode == 'zh'
        ? 'zh'
        : 'en';
    if (provider.isAwaitingMfaStep) {
      final ok = await provider.submitMfaLogin(
        _mfaCodeController.text,
        entranceCode: _entranceController.text,
      );
      if (ok && mounted) Navigator.of(context).pop(true);
      return;
    }
    final ok = await provider.signInWithPassword(
      username: _usernameController.text,
      password: _passwordController.text,
      language: localeCode,
      captchaCode: _captchaController.text,
      entranceCode: _entranceController.text,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else if (provider.isAwaitingMfaStep) {
      _mfaCodeController.clear();
    } else {
      _captchaController.clear();
    }
  }

  Future<void> _signInWithPasskey(
    PanelAccountSecurityProvider provider,
  ) async {
    final ok = await provider.signInWithPasskey();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<PanelAccountSecurityProvider>();
    final captchaRaw =
        provider.captcha?.base64 ?? provider.captcha?.imagePath;
    final captchaBytes = _decodeCaptchaBytes(captchaRaw);
    final isMfaStep = provider.isAwaitingMfaStep;

    return AppFormDialog(
      title: isMfaStep ? l10n.panelSessionMfaTitle : l10n.panelSessionAuthTitle,
      isSaving: provider.isAuthenticating,
      confirmLabel: isMfaStep ? l10n.authMfaVerify : l10n.panelSessionSignInAction,
      onCancel: () {
        if (isMfaStep) {
          provider.cancelMfaStep();
          return;
        }
        Navigator.of(context).pop(false);
      },
      onConfirm: () => _submit(provider),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (provider.loginError != null) ...[
                ExpressiveHint(
                  message: localizePanelSessionError(
                    l10n,
                    serverKey: provider.loginErrorKey,
                    fallback: provider.loginError,
                  ),
                  icon: Icons.error_outline,
                  isError: true,
                ),
                const SizedBox(height: AppDesignTokens.spacingSm),
              ],
              if (isMfaStep) ...[
                Text(
                  l10n.authMfaDesc,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingMd),
                TextFormField(
                  controller: _mfaCodeController,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: InputDecoration(
                    labelText: l10n.securitySettingsMfaCode,
                    hintText: l10n.securitySettingsMfaCodeHint,
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().length < 6) {
                      return l10n.securitySettingsMfaCodeHint;
                    }
                    return null;
                  },
                ),
              ] else ...[
                TextFormField(
                  controller: _usernameController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l10n.commonUsername),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? l10n.serverFormRequired
                      : null,
                ),
                const SizedBox(height: AppDesignTokens.spacingMd),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.commonPassword,
                    suffixIcon: IconButton(
                      tooltip: l10n.commonPassword,
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) => (value ?? '').isEmpty
                      ? l10n.serverFormRequired
                      : null,
                ),
                const SizedBox(height: AppDesignTokens.spacingMd),
                TextFormField(
                  controller: _entranceController,
                  textInputAction: provider.needsCaptcha
                      ? TextInputAction.next
                      : TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: l10n.panelSessionEntranceLabel,
                  ),
                ),
                if (provider.needsCaptcha) ...[
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (captchaBytes != null)
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusSm),
                          child: Image.memory(
                            captchaBytes,
                            width: 140,
                            height: 44,
                            fit: BoxFit.contain,
                          ),
                        ),
                      IconButton(
                        tooltip: l10n.panelSessionCaptchaRefresh,
                        onPressed: provider.isAuthenticating
                            ? null
                            : provider.refreshCaptcha,
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDesignTokens.spacingSm),
                  TextFormField(
                    controller: _captchaController,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.panelSessionCaptchaLabel,
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? l10n.serverFormRequired
                        : null,
                  ),
                ],
                if (provider.passkeyLoginAvailable) ...[
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  OutlinedButton.icon(
                    onPressed: provider.isAuthenticating
                        ? null
                        : () => _signInWithPasskey(provider),
                    icon: const Icon(Icons.fingerprint),
                    label: Text(l10n.panelSessionPasskeyLogin),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
