using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Automation;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Imaging;
using Windows.Storage.Streams;

namespace OnePanelNativeHost;

/// <summary>
/// 应用锁、Passkey 与面板会话及 MFA 安全原生页面：
/// 接入 getAppLockState / updateAppLockSettings / getMfaStatus / NativePasskeyHandlers，
/// 并保留面板安全入口跳转能力（零占位数据）。
/// </summary>
public sealed class AppLockMfaPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;
    private bool _suppressToggleWrite;

    private ContentPresenter? _mfaCardHost;
    private ContentPresenter? _passkeyCardHost;
    private NativePasskeyStateDto? _passkeyState;
    private string? _passkeyLoadError;
    private string? _passkeyNoticeMessage;
    private readonly List<Control> _passkeyInteractiveControls = new();
    private ProgressRing? _passkeyBusyRing;
    private Action? _syncPasskeyButtonsEnabled;
    private int _captchaLoadVersion;

    private string? _passkeyServerId;
    private string _entranceCode = string.Empty;
    private bool _entranceEditedByUser;
    private bool _confirmUntrusted;
    private string _username = string.Empty;
    private string _captchaCode = string.Empty;
    private string _mfaCode = string.Empty;
    private string _newPasskeyName = string.Empty;

    public AppLockMfaPage()
    {
        PageTitle = L10n.T("appLockTitle", "App Lock & MFA");
    }

    protected override async void OnPageShown() => await LoadAsync(showLoading: true);
    protected override async void OnRefreshClicked() => await LoadAsync(showLoading: true);

    private async Task LoadAsync(bool showLoading)
    {
        if (_isBusy) return;
        _isBusy = true;
        try
        {
            if (showLoading)
            {
                _passkeyNoticeMessage = null;
                SetState(PageState.Loading);
            }

            var lockTask = WindowsBridge.GetAppLockStateAsync();
            var mfaTask = WindowsBridge.GetMfaStatusAsync();
            var entranceTask = WindowsBridge.GetPanelEntranceAsync();
            var passkeyTask = WindowsBridge.GetNativePasskeyStateAsync();
            await Task.WhenAll(lockTask, mfaTask, entranceTask, passkeyTask);

            if (lockTask.Result == null && mfaTask.Result == null &&
                entranceTask.Result == null && passkeyTask.Result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("appLockLoadFailed", "Failed to load security settings."));
                return;
            }

            var appLockState = lockTask.Result.HasValue
                ? WindowsBridge.ParseAppLockState(lockTask.Result.Value)
                : null;
            var mfaStatus = mfaTask.Result.HasValue
                ? WindowsBridge.ParseMfaStatus(mfaTask.Result.Value)
                : null;

            if (TryParsePasskeyResponse(passkeyTask.Result, out var passkeyState, out var passkeyError) &&
                passkeyState != null)
            {
                ApplyPasskeyState(passkeyState);
                if (passkeyState.SessionActive)
                {
                    mfaStatus = BuildMfaStatusFromSession(passkeyState);
                }
            }
            else
            {
                _passkeyState = null;
                _passkeyLoadError = string.IsNullOrEmpty(passkeyError)
                    ? L10n.T("panelSessionLoadFailed", "Failed to load Passkey and panel session state.")
                    : passkeyError;
                if (!showLoading)
                {
                    _errorToast.Show(_passkeyLoadError);
                }
            }

            BuildContent(appLockState, mfaStatus, entranceTask.Result);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
            _syncPasskeyButtonsEnabled?.Invoke();
        }
    }

    private void BuildContent(AppLockStateDto? state, MfaStatusDto? mfaStatus, JsonElement? entrance)
    {
        var root = new Grid();
        var scroll = new ScrollViewer
        {
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled,
            Padding = new Thickness(DesignTokensHelper.SpacingMd),
        };
        var stack = new StackPanel { Spacing = DesignTokensHelper.SpacingMd };

        if (state != null)
        {
            stack.Children.Add(BuildAppLockCard(state));
        }

        _mfaCardHost = new ContentPresenter
        {
            HorizontalAlignment = HorizontalAlignment.Stretch,
        };
        RenderMfaCard(mfaStatus);
        stack.Children.Add(_mfaCardHost);

        _passkeyCardHost = new ContentPresenter
        {
            HorizontalAlignment = HorizontalAlignment.Stretch,
        };
        RenderPasskeyCard();
        stack.Children.Add(_passkeyCardHost);

        if (entrance.HasValue && entrance.Value.ValueKind == JsonValueKind.Object)
        {
            stack.Children.Add(BuildEntranceCard(entrance.Value));
        }

        scroll.Content = stack;
        root.Children.Add(scroll);
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private Border BuildAppLockCard(AppLockStateDto state)
    {
        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("appLockTitle", "App Lock"),
            out var body,
            moduleBrushKey: "KenPanelModuleVerificationBrush");

        var badges = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            state.Supported
                ? L10n.T("appLockSupported", "Local auth available")
                : L10n.T("appLockUnsupported", "Local auth unavailable"),
            state.Supported ? "positive" : "warning"));
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            state.Unlocked
                ? L10n.T("appLockUnlocked", "Unlocked")
                : L10n.T("appLockLocked", "Locked"),
            state.Unlocked ? "info" : "warning"));
        body.Children.Add(badges);

        if (!string.IsNullOrEmpty(state.Reason))
        {
            body.Children.Add(new TextBlock
            {
                Text = state.Reason,
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                TextWrapping = TextWrapping.Wrap,
            });
        }

        _suppressToggleWrite = true;
        var enableToggle = new ToggleSwitch
        {
            Header = L10n.T("appLockEnable", "Enable app lock"),
            IsOn = state.Enabled,
            IsEnabled = state.Supported,
        };
        var onOpenToggle = new ToggleSwitch
        {
            Header = L10n.T("appLockOnOpen", "Lock on app open"),
            IsOn = state.LockOnAppOpen,
        };
        var onModuleToggle = new ToggleSwitch
        {
            Header = L10n.T("appLockOnModule", "Lock protected modules"),
            IsOn = state.LockOnProtectedModule,
        };
        _suppressToggleWrite = false;

        enableToggle.Toggled += async (_, _) =>
        {
            if (_suppressToggleWrite) return;
            await UpdateSettingAsync(new Dictionary<string, object?>
            {
                ["enabled"] = enableToggle.IsOn,
                ["reason"] = L10n.T("appLockAuthReason", "Verify identity to update app lock"),
                ["failureMessage"] = L10n.T("appLockAuthFailed", "Authentication failed"),
            });
        };
        onOpenToggle.Toggled += async (_, _) =>
        {
            if (_suppressToggleWrite) return;
            await UpdateSettingAsync(new Dictionary<string, object?>
            {
                ["lockOnAppOpen"] = onOpenToggle.IsOn,
            });
        };
        onModuleToggle.Toggled += async (_, _) =>
        {
            if (_suppressToggleWrite) return;
            await UpdateSettingAsync(new Dictionary<string, object?>
            {
                ["lockOnProtectedModule"] = onModuleToggle.IsOn,
            });
        };

        body.Children.Add(enableToggle);
        body.Children.Add(onOpenToggle);
        body.Children.Add(onModuleToggle);

        var relockBox = new TextBox
        {
            Header = L10n.T("appLockRelockMinutes", "Relock timeout (minutes)"),
            Text = state.RelockAfterMinutes.ToString(),
            MaxWidth = 220,
        };
        var saveRelock = new Button
        {
            Content = L10n.T("commonSave", "Save"),
            VerticalAlignment = VerticalAlignment.Bottom,
        };
        saveRelock.Click += async (_, _) =>
        {
            if (!int.TryParse(relockBox.Text.Trim(), out var minutes) || minutes <= 0)
            {
                _errorToast.Show("Enter a positive integer number of minutes.");
                return;
            }
            await UpdateSettingAsync(new Dictionary<string, object?>
            {
                ["relockAfterMinutes"] = minutes,
            });
        };
        var relockRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        relockRow.Children.Add(relockBox);
        relockRow.Children.Add(saveRelock);
        body.Children.Add(relockRow);

        var modulesBox = new TextBox
        {
            Header = L10n.T("appLockProtectedModules", "Protected module IDs (comma-separated)"),
            Text = string.Join(", ", state.ProtectedModuleIds),
        };
        var saveModules = new Button { Content = L10n.T("commonSave", "Save modules") };
        saveModules.Click += async (_, _) =>
        {
            var ids = new List<string>();
            foreach (var part in modulesBox.Text.Split(','))
            {
                var trimmed = part.Trim();
                if (!string.IsNullOrEmpty(trimmed) && !ids.Contains(trimmed))
                {
                    ids.Add(trimmed);
                }
            }
            await UpdateSettingAsync(new Dictionary<string, object?>
            {
                ["protectedModuleIds"] = ids,
            });
        };
        body.Children.Add(modulesBox);
        body.Children.Add(saveModules);

        if (!state.Unlocked && state.Supported)
        {
            var unlockBtn = new Button
            {
                Content = L10n.T("appLockUnlockNow", "Unlock session"),
                Style = (Style)Application.Current.Resources["AccentButtonStyle"],
            };
            unlockBtn.Click += async (_, _) =>
            {
                await UpdateSettingAsync(new Dictionary<string, object?>
                {
                    ["unlock"] = true,
                    ["reason"] = L10n.T("appLockAuthReason", "Verify identity to unlock"),
                    ["failureMessage"] = L10n.T("appLockAuthFailed", "Authentication failed"),
                });
            };
            body.Children.Add(unlockBtn);
        }

        return card;
    }

    private Border BuildMfaStatusCard(MfaStatusDto mfa)
    {
        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("mfaStatusTitle", "Panel MFA Status"),
            out var body,
            moduleBrushKey: "KenPanelModuleFirewallBrush");

        var badges = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        if (!mfa.Success)
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge("Unavailable", "danger"));
        }
        else if (mfa.RequiresSessionLogin)
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge("Session login required", "warning"));
        }
        else if (mfa.MfaEnabled == true)
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge("MFA Enabled", "positive"));
        }
        else if (mfa.MfaEnabled == false)
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge("MFA Disabled", "warning"));
        }
        else
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge("MFA Unknown", "neutral"));
        }
        body.Children.Add(badges);

        if (!string.IsNullOrEmpty(mfa.ServerId))
        {
            body.Children.Add(new TextBlock
            {
                Text = $"Server ID: {mfa.ServerId}",
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
        }
        if (!string.IsNullOrEmpty(mfa.UserName))
        {
            body.Children.Add(new TextBlock
            {
                Text = $"Panel user: {mfa.UserName}",
                FontSize = DesignTokensHelper.FontBody,
            });
        }
        if (mfa.MfaInterval.HasValue)
        {
            body.Children.Add(new TextBlock
            {
                Text = $"MFA interval: {mfa.MfaInterval.Value}s",
                FontSize = DesignTokensHelper.FontBody,
            });
        }
        if (!string.IsNullOrEmpty(mfa.Error))
        {
            body.Children.Add(new TextBlock
            {
                Text = mfa.Error,
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                TextWrapping = TextWrapping.Wrap,
            });
        }

        return card;
    }

    private Border BuildEntranceCard(JsonElement entrance)
    {
        var serverUrl = TryGetString(entrance, "serverUrl");
        var securityEntrance = TryGetString(entrance, "securityEntrance");
        var mfaCard = DesignTokensHelper.CreateSectionCard(
            L10n.T("mfaPanelEntranceTitle", "Panel Security Entrance"),
            out var mfaBody,
            moduleBrushKey: "KenPanelModuleFirewallBrush");
        mfaBody.Children.Add(new TextBlock
        {
            Text = $"{L10n.T("commonUrl", "URL")}: {serverUrl}",
            FontFamily = DesignTokensHelper.MonospaceFontFamily,
            FontSize = DesignTokensHelper.FontMono,
            TextWrapping = TextWrapping.Wrap,
        });
        mfaBody.Children.Add(new TextBlock
        {
            Text = $"{L10n.T("securityEntranceLabel", "Entrance")}: {(string.IsNullOrEmpty(securityEntrance) ? "--" : securityEntrance)}",
            FontFamily = DesignTokensHelper.MonospaceFontFamily,
            FontSize = DesignTokensHelper.FontMono,
        });
        var openBtn = new Button
        {
            Content = L10n.T("mfaOpenPanelSecurity", "Open panel security page"),
            Style = (Style)Application.Current.Resources["AccentButtonStyle"],
        };
        openBtn.Click += async (_, _) =>
        {
            var res = await WindowsBridge.OpenPanelEntranceAsync(serverUrl, securityEntrance);
            if (res == null) _errorToast.Show(L10n.T("mfaOpenFailed", "Failed to open panel security entrance."));
        };
        mfaBody.Children.Add(openBtn);
        return mfaCard;
    }

    private async Task UpdateSettingAsync(Dictionary<string, object?> args)
    {
        var raw = await WindowsBridge.UpdateAppLockSettingsAsync(args);
        if (raw == null)
        {
            _errorToast.Show(L10n.T("appLockUpdateFailed", "Failed to update app lock settings."));
            await LoadAsync(showLoading: false);
            return;
        }
        var res = WindowsBridge.ParseAppLockUpdateResult(raw.Value);
        if (!res.Success)
        {
            _errorToast.Show(string.IsNullOrEmpty(res.Error)
                ? L10n.T("appLockUpdateFailed", "Failed to update app lock settings.")
                : res.Error);
        }
        await LoadAsync(showLoading: false);
    }

    // ── Passkey 与面板账号会话卡片 ──────────────────────────────────────────

    private void RenderMfaCard(MfaStatusDto? mfaStatus)
    {
        if (_mfaCardHost == null)
        {
            return;
        }
        if (mfaStatus == null)
        {
            _mfaCardHost.Content = null;
            _mfaCardHost.Visibility = Visibility.Collapsed;
            return;
        }
        _mfaCardHost.Content = BuildMfaStatusCard(mfaStatus);
        _mfaCardHost.Visibility = Visibility.Visible;
    }

    private static MfaStatusDto BuildMfaStatusFromSession(NativePasskeyStateDto state)
        => new()
        {
            Success = true,
            ServerId = state.ServerId,
            RequiresSessionLogin = false,
            MfaEnabled = state.MfaEnabled,
            MfaInterval = state.MfaInterval > 0 ? state.MfaInterval : null,
            UserName = string.IsNullOrWhiteSpace(state.UserName) ? null : state.UserName,
        };

    private async Task RefreshMfaCardAsync()
    {
        // 已登录面板会话时直接同步已认证的会话 MFA 状态，避免 getMfaStatus 重建无 Cookie 客户端误报需登录。
        if (_passkeyState != null && _passkeyState.SessionActive)
        {
            RenderMfaCard(BuildMfaStatusFromSession(_passkeyState));
            return;
        }
        var raw = await WindowsBridge.GetMfaStatusAsync();
        if (!raw.HasValue)
        {
            return;
        }
        RenderMfaCard(WindowsBridge.ParseMfaStatus(raw.Value));
    }

    private void RenderPasskeyCard()
    {
        if (_passkeyCardHost == null)
        {
            return;
        }
        _passkeyCardHost.Content = BuildPasskeySessionCard();
    }

    private Border BuildPasskeySessionCard()
    {
        _passkeyInteractiveControls.Clear();
        _syncPasskeyButtonsEnabled = null;
        var captchaLoadVersion = ++_captchaLoadVersion;

        _passkeyBusyRing = new ProgressRing
        {
            Width = 18,
            Height = 18,
            IsActive = _isBusy,
            Visibility = _isBusy ? Visibility.Visible : Visibility.Collapsed,
            VerticalAlignment = VerticalAlignment.Center,
        };
        var refreshBtn = new Button
        {
            Content = L10n.T("commonRefresh", "Refresh"),
            VerticalAlignment = VerticalAlignment.Center,
        };
        refreshBtn.Click += async (_, _) => await RefreshPasskeyStateAsync();
        _passkeyInteractiveControls.Add(refreshBtn);

        var headerActions = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
            VerticalAlignment = VerticalAlignment.Center,
        };
        headerActions.Children.Add(_passkeyBusyRing);
        headerActions.Children.Add(refreshBtn);

        var card = DesignTokensHelper.CreateSectionCard(
            $"{L10n.T("securitySettingsPasskeySection", "Passkey")} · {L10n.T("panelSessionSectionTitle", "Panel account session")}",
            out var body,
            headerAction: headerActions,
            moduleBrushKey: "KenPanelModuleVerificationBrush");

        if (!string.IsNullOrEmpty(_passkeyNoticeMessage))
        {
            var noticeBar = new InfoBar
            {
                Severity = InfoBarSeverity.Success,
                Message = _passkeyNoticeMessage,
                IsClosable = true,
                IsOpen = true,
            };
            noticeBar.CloseButtonClick += (_, _) => _passkeyNoticeMessage = null;
            body.Children.Add(noticeBar);
        }

        if (_passkeyState == null)
        {
            body.Children.Add(CreatePasskeyInfoBar(
                InfoBarSeverity.Error,
                string.IsNullOrEmpty(_passkeyLoadError)
                    ? L10n.T("panelSessionLoadFailed", "Failed to load Passkey and panel session state.")
                    : _passkeyLoadError,
                L10n.T("panelSessionSectionTitle", "Panel account session")));
            var retryBtn = new Button
            {
                Content = L10n.T("commonRetry", "Retry"),
            };
            retryBtn.Click += async (_, _) => await RefreshPasskeyStateAsync();
            _passkeyInteractiveControls.Add(retryBtn);
            body.Children.Add(retryBtn);

            _syncPasskeyButtonsEnabled = () => SetInteractiveControlsEnabled(!_isBusy);
            _syncPasskeyButtonsEnabled();
            return card;
        }

        var state = _passkeyState;

        var badges = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
        };
        if (!state.SessionSupported)
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                L10n.T("securitySettingsPasskeyUnsupported", "Passkey not supported"),
                "neutral"));
        }
        else if (state.SessionActive)
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                L10n.T("serverOnline", "Online"),
                "positive"));
        }
        else if (state.MfaRequired || !string.IsNullOrEmpty(state.MfaPendingSessionId))
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                L10n.T("panelSessionMfaTitle", "Verify 2FA code"),
                "warning"));
        }
        else
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                L10n.T("panelSessionSignInAction", "Sign in"),
                "info"));
        }

        if (state.SessionSupported)
        {
            if (state.CanRegisterPasskey || state.PasskeyLoginAvailable)
            {
                badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                    $"Passkey: {L10n.T("systemSettingsEnabled", "Enabled")}",
                    "positive"));
            }
            else if (state.PasskeySupported && state.IsHttps)
            {
                badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                    $"Passkey: {L10n.T("securitySettingsPasskeyLimited", "Limited")}",
                    "warning"));
            }
            else
            {
                badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                    L10n.T("securitySettingsPasskeyUnsupported", "Passkey not supported"),
                    "warning"));
            }
        }
        body.Children.Add(badges);

        if (!string.IsNullOrWhiteSpace(state.ServerName) || !string.IsNullOrWhiteSpace(state.ServerUrl))
        {
            var serverMeta = !string.IsNullOrWhiteSpace(state.ServerName) && !string.IsNullOrWhiteSpace(state.ServerUrl)
                ? $"{state.ServerName} ({state.ServerUrl})"
                : (!string.IsNullOrWhiteSpace(state.ServerName) ? state.ServerName : state.ServerUrl);
            body.Children.Add(new TextBlock
            {
                Text = serverMeta,
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                TextWrapping = TextWrapping.Wrap,
            });
        }

        if (!state.SessionSupported)
        {
            body.Children.Add(CreatePasskeyInfoBar(
                InfoBarSeverity.Informational,
                L10n.T(
                    "panelSessionRequiresOnePanel",
                    "Panel session login and Passkey management require a 1Panel server connection."),
                L10n.T("panelSessionSectionTitle", "Panel account session")));
            _syncPasskeyButtonsEnabled = () => SetInteractiveControlsEnabled(!_isBusy);
            _syncPasskeyButtonsEnabled();
            return card;
        }

        if (state.SessionActive)
        {
            BuildSignedInPasskeySection(body, state);
        }
        else if (state.MfaRequired || !string.IsNullOrEmpty(state.MfaPendingSessionId))
        {
            BuildMfaPendingPasskeySection(body, state);
        }
        else
        {
            BuildSignedOutPasskeySection(body, state, captchaLoadVersion);
        }

        _syncPasskeyButtonsEnabled?.Invoke();
        return card;
    }

    private void BuildSignedOutPasskeySection(
        StackPanel body,
        NativePasskeyStateDto state,
        int captchaLoadVersion)
    {
        body.Children.Add(new TextBlock
        {
            Text = L10n.T(
                "panelSessionSignedOutDesc",
                "Sign in with your 1Panel account password to manage MFA and Passkeys. Session credentials remain in memory only."),
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            TextWrapping = TextWrapping.Wrap,
        });

        if (!state.IsTrustedHttps)
        {
            body.Children.Add(CreatePasskeyInfoBar(
                InfoBarSeverity.Warning,
                L10n.T(
                    "panelSessionUntrustedTransportConfirm",
                    "This server uses HTTP or allows untrusted TLS certificates. Signing in sends your panel password and session cookie without verified transport protection."),
                L10n.T("panelSessionUntrustedTransportTitle", "Unverified connection risk")));

            var confirmCheck = new CheckBox
            {
                Content = L10n.T("panelSessionUntrustedTransportTitle", "Confirm unverified connection risk"),
                IsChecked = _confirmUntrusted,
            };
            confirmCheck.Checked += (_, _) =>
            {
                _confirmUntrusted = true;
                _syncPasskeyButtonsEnabled?.Invoke();
            };
            confirmCheck.Unchecked += (_, _) =>
            {
                _confirmUntrusted = false;
                _syncPasskeyButtonsEnabled?.Invoke();
            };
            _passkeyInteractiveControls.Add(confirmCheck);
            body.Children.Add(confirmCheck);
        }

        var entranceBox = new TextBox
        {
            Header = L10n.T("panelSessionEntranceLabel", "Security entrance (optional)"),
            Text = _entranceCode,
        };
        entranceBox.TextChanged += (_, _) =>
        {
            if (string.Equals(entranceBox.Text, _entranceCode, StringComparison.Ordinal))
            {
                return;
            }
            _entranceCode = entranceBox.Text;
            _entranceEditedByUser = true;
        };
        _passkeyInteractiveControls.Add(entranceBox);
        body.Children.Add(entranceBox);

        Button? passkeyLoginBtn = null;
        if (state.PasskeyLoginAvailable)
        {
            passkeyLoginBtn = new Button
            {
                Content = L10n.T("panelSessionPasskeyLogin", "Sign in with passkey"),
                Style = (Style)Application.Current.Resources["AccentButtonStyle"],
            };
            passkeyLoginBtn.Click += async (_, _) =>
                await SignInWithPasskeyAsync(_confirmUntrusted);
            body.Children.Add(passkeyLoginBtn);
        }

        if (!state.PasskeySupported || !state.PasskeyLoginAvailable)
        {
            var reason = ResolveAvailabilityReason(state);
            if (!string.IsNullOrEmpty(reason))
            {
                body.Children.Add(CreatePasskeyInfoBar(InfoBarSeverity.Informational, reason));
            }
        }

        var usernameBox = new TextBox
        {
            Header = L10n.T("commonUsername", "Username"),
            Text = _username,
        };
        usernameBox.TextChanged += (_, _) =>
        {
            _username = usernameBox.Text;
            _syncPasskeyButtonsEnabled?.Invoke();
        };
        _passkeyInteractiveControls.Add(usernameBox);
        body.Children.Add(usernameBox);

        var passwordBox = new PasswordBox
        {
            Header = L10n.T("commonPassword", "Password"),
        };
        passwordBox.PasswordChanged += (_, _) => _syncPasskeyButtonsEnabled?.Invoke();
        _passkeyInteractiveControls.Add(passwordBox);
        body.Children.Add(passwordBox);

        TextBox? captchaBox = null;
        if (state.NeedsCaptcha || !string.IsNullOrWhiteSpace(state.CaptchaImage))
        {
            var captchaRow = new StackPanel
            {
                Orientation = Orientation.Horizontal,
                Spacing = DesignTokensHelper.SpacingSm,
                VerticalAlignment = VerticalAlignment.Center,
            };

            var captchaFallback = new TextBlock
            {
                Text = L10n.T("panelSessionCaptchaLabel", "Verification answer"),
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                HorizontalAlignment = HorizontalAlignment.Center,
                VerticalAlignment = VerticalAlignment.Center,
            };
            var captchaImage = new Image
            {
                MaxWidth = 160,
                MaxHeight = 48,
                Stretch = Stretch.Uniform,
                HorizontalAlignment = HorizontalAlignment.Center,
                VerticalAlignment = VerticalAlignment.Center,
            };
            AutomationProperties.SetName(
                captchaImage,
                L10n.T("panelSessionCaptchaLabel", "Verification answer"));

            var captchaImageGrid = new Grid();
            captchaImageGrid.Children.Add(captchaFallback);
            captchaImageGrid.Children.Add(captchaImage);

            var captchaBorder = new Border
            {
                Background = new SolidColorBrush(Microsoft.UI.Colors.White),
                BorderBrush = DesignTokensHelper.CardStrokeBrush,
                BorderThickness = new Thickness(1),
                CornerRadius = new CornerRadius(DesignTokensHelper.ControlCornerRadius),
                Padding = new Thickness(DesignTokensHelper.SpacingXs),
                MinWidth = 140,
                MinHeight = 44,
                Child = captchaImageGrid,
            };
            captchaRow.Children.Add(captchaBorder);

            var refreshCaptchaBtn = new Button
            {
                Content = L10n.T("panelSessionCaptchaRefresh", "Refresh captcha"),
                VerticalAlignment = VerticalAlignment.Center,
            };
            refreshCaptchaBtn.Click += async (_, _) => await RefreshPanelCaptchaAsync();
            _passkeyInteractiveControls.Add(refreshCaptchaBtn);
            captchaRow.Children.Add(refreshCaptchaBtn);
            body.Children.Add(captchaRow);

            _ = LoadCaptchaImageAsync(captchaImage, captchaFallback, state.CaptchaImage, captchaLoadVersion);

            captchaBox = new TextBox
            {
                Header = L10n.T("panelSessionCaptchaLabel", "Verification answer"),
                Text = _captchaCode,
            };
            captchaBox.TextChanged += (_, _) =>
            {
                _captchaCode = captchaBox.Text;
                _syncPasskeyButtonsEnabled?.Invoke();
            };
            _passkeyInteractiveControls.Add(captchaBox);
            body.Children.Add(captchaBox);
        }

        var passwordLoginBtn = new Button
        {
            Content = L10n.T("panelSessionSignInAction", "Sign in"),
        };
        if (!state.PasskeyLoginAvailable)
        {
            passwordLoginBtn.Style = (Style)Application.Current.Resources["AccentButtonStyle"];
        }
        passwordLoginBtn.Click += async (_, _) =>
        {
            if (_isBusy) return;
            var username = usernameBox.Text;
            var password = passwordBox.Password; // 不裁剪密码原文空白
            var captcha = captchaBox?.Text;
            passwordBox.Password = string.Empty;
            await SignInWithPasswordAsync(
                username,
                password,
                captcha,
                state.CaptchaId,
                _confirmUntrusted);
        };
        body.Children.Add(passwordLoginBtn);

        _syncPasskeyButtonsEnabled = () =>
        {
            var transportReady = state.IsTrustedHttps || _confirmUntrusted;
            SetInteractiveControlsEnabled(!_isBusy);
            if (passkeyLoginBtn != null)
            {
                passkeyLoginBtn.IsEnabled = !_isBusy && state.PasskeyLoginAvailable && transportReady;
            }
            var captchaReady = !state.NeedsCaptcha || !string.IsNullOrWhiteSpace(captchaBox?.Text);
            passwordLoginBtn.IsEnabled = !_isBusy
                && transportReady
                && !string.IsNullOrWhiteSpace(usernameBox.Text)
                && !string.IsNullOrEmpty(passwordBox.Password)
                && captchaReady;
        };
    }

    private void BuildMfaPendingPasskeySection(StackPanel body, NativePasskeyStateDto state)
    {
        body.Children.Add(CreatePasskeyInfoBar(
            InfoBarSeverity.Informational,
            L10n.T("securitySettingsMfaCodeHint", "Enter 6-digit code"),
            L10n.T("panelSessionMfaTitle", "Verify 2FA code")));

        var mfaCodeBox = new TextBox
        {
            Header = L10n.T("panelSessionMfaTitle", "Verify 2FA code"),
            PlaceholderText = L10n.T("securitySettingsMfaCodeHint", "Enter 6-digit code"),
            Text = _mfaCode,
            MaxWidth = 260,
            HorizontalAlignment = HorizontalAlignment.Left,
        };
        mfaCodeBox.TextChanged += (_, _) =>
        {
            _mfaCode = mfaCodeBox.Text;
            _syncPasskeyButtonsEnabled?.Invoke();
        };
        _passkeyInteractiveControls.Add(mfaCodeBox);
        body.Children.Add(mfaCodeBox);

        var verifyBtn = new Button
        {
            Content = L10n.T("authMfaVerify", "Verify"),
            Style = (Style)Application.Current.Resources["AccentButtonStyle"],
        };
        verifyBtn.Click += async (_, _) =>
            await VerifyPanelMfaAsync(mfaCodeBox.Text, state.MfaPendingSessionId);

        var cancelBtn = new Button
        {
            Content = L10n.T("commonCancel", "Cancel"),
        };
        cancelBtn.Click += async (_, _) =>
        {
            _mfaCode = string.Empty;
            await SignOutPasskeySessionAsync(showSuccessNotice: false);
        };
        _passkeyInteractiveControls.Add(cancelBtn);

        var actionRow = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
        };
        actionRow.Children.Add(verifyBtn);
        actionRow.Children.Add(cancelBtn);
        body.Children.Add(actionRow);

        _syncPasskeyButtonsEnabled = () =>
        {
            SetInteractiveControlsEnabled(!_isBusy);
            verifyBtn.IsEnabled = !_isBusy && mfaCodeBox.Text.Trim().Length >= 6;
        };
    }

    private void BuildSignedInPasskeySection(StackPanel body, NativePasskeyStateDto state)
    {
        var sessionGrid = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        sessionGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        sessionGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

        var userDisplay = string.IsNullOrWhiteSpace(state.UserName) ? "--" : state.UserName;
        var sessionInfo = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
        sessionInfo.Children.Add(new TextBlock
        {
            Text = L10n.T("panelSessionSignedInAs", "Signed in as {user}").Replace("{user}", userDisplay),
            FontSize = DesignTokensHelper.FontBody,
            FontWeight = FontWeights.SemiBold,
            TextWrapping = TextWrapping.Wrap,
        });

        var mfaRow = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
        };
        mfaRow.Children.Add(DesignTokensHelper.CreateStatusBadge(
            state.MfaEnabled
                ? $"{L10n.T("securityMfaEnabledLabel", "MFA")}: {L10n.T("systemSettingsEnabled", "Enabled")}"
                : $"{L10n.T("securityMfaEnabledLabel", "MFA")}: {L10n.T("systemSettingsDisabled", "Disabled")}",
            state.MfaEnabled ? "positive" : "warning"));
        if (state.MfaInterval > 0)
        {
            mfaRow.Children.Add(new TextBlock
            {
                Text = $"{L10n.T("securityMfaInterval", "Interval")}: {state.MfaInterval}s",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                VerticalAlignment = VerticalAlignment.Center,
            });
        }
        sessionInfo.Children.Add(mfaRow);
        Grid.SetColumn(sessionInfo, 0);
        sessionGrid.Children.Add(sessionInfo);

        var signOutBtn = DesignTokensHelper.CreateDestructiveButton(
            L10n.T("panelSessionSignOutAction", "End session"));
        signOutBtn.VerticalAlignment = VerticalAlignment.Center;
        signOutBtn.Click += async (_, _) => await SignOutPasskeySessionAsync(showSuccessNotice: true);
        _passkeyInteractiveControls.Add(signOutBtn);
        Grid.SetColumn(signOutBtn, 1);
        sessionGrid.Children.Add(signOutBtn);

        body.Children.Add(CreatePasskeyRowBorder(sessionGrid));

        body.Children.Add(new TextBlock
        {
            Text = L10n.T("securitySettingsPasskeySection", "Passkey"),
            FontSize = DesignTokensHelper.FontBody,
            FontWeight = FontWeights.SemiBold,
            Margin = new Thickness(0, DesignTokensHelper.SpacingXs, 0, 0),
        });

        var deleteButtons = new List<(Button Button, bool HasId)>();
        if (!state.PasskeysSupported)
        {
            body.Children.Add(CreatePasskeyInfoBar(
                InfoBarSeverity.Informational,
                L10n.T(
                    "panelSessionPasskeyUnsupportedVersion",
                    "The connected panel version does not provide Passkey management endpoints.")));
        }
        else
        {
            if (!string.IsNullOrWhiteSpace(state.PasskeyLoadError))
            {
                body.Children.Add(CreatePasskeyInfoBar(
                    InfoBarSeverity.Error,
                    state.PasskeyLoadError,
                    L10n.T("securitySettingsPasskeySection", "Passkey")));
                var retryPasskeysBtn = new Button
                {
                    Content = L10n.T("commonRetry", "Retry"),
                };
                retryPasskeysBtn.Click += async (_, _) => await RefreshPasskeyStateAsync();
                _passkeyInteractiveControls.Add(retryPasskeysBtn);
                body.Children.Add(retryPasskeysBtn);
            }

            if (state.Passkeys.Count == 0 && string.IsNullOrWhiteSpace(state.PasskeyLoadError))
            {
                body.Children.Add(new TextBlock
                {
                    Text = L10n.T("securitySettingsPasskeyEmpty", "No passkeys yet"),
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                });
            }
            else if (state.Passkeys.Count > 0)
            {
                // 无论当前桌面环境是否支持原生 Passkey 注册，都展示已有条目以支持查看与删除。
                foreach (var item in state.Passkeys)
                {
                    var rowGrid = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
                    rowGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                    rowGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                    var itemInfo = new StackPanel { Spacing = 2 };
                    itemInfo.Children.Add(new TextBlock
                    {
                        Text = string.IsNullOrWhiteSpace(item.Name) ? "Passkey" : item.Name,
                        FontSize = DesignTokensHelper.FontBody,
                        FontWeight = FontWeights.Medium,
                        TextWrapping = TextWrapping.Wrap,
                    });
                    if (!string.IsNullOrWhiteSpace(item.CreatedAt))
                    {
                        itemInfo.Children.Add(new TextBlock
                        {
                            Text = $"{L10n.T("securitySettingsPasskeyCreatedAt", "Created")}: {item.CreatedAt}",
                            FontSize = DesignTokensHelper.FontCaption,
                            Foreground = DesignTokensHelper.SecondaryTextBrush,
                        });
                    }
                    if (!string.IsNullOrWhiteSpace(item.LastUsedAt))
                    {
                        itemInfo.Children.Add(new TextBlock
                        {
                            Text = $"{L10n.T("securitySettingsPasskeyLastUsedAt", "Last used")}: {item.LastUsedAt}",
                            FontSize = DesignTokensHelper.FontCaption,
                            Foreground = DesignTokensHelper.SecondaryTextBrush,
                        });
                    }
                    Grid.SetColumn(itemInfo, 0);
                    rowGrid.Children.Add(itemInfo);

                    var capturedItem = item;
                    var hasId = !string.IsNullOrWhiteSpace(capturedItem.Id);
                    var deleteBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
                    deleteBtn.VerticalAlignment = VerticalAlignment.Center;
                    deleteBtn.Click += async (_, _) => await DeletePasskeyAsync(capturedItem);
                    deleteButtons.Add((deleteBtn, hasId));
                    Grid.SetColumn(deleteBtn, 1);
                    rowGrid.Children.Add(deleteBtn);

                    body.Children.Add(CreatePasskeyRowBorder(rowGrid));
                }
            }
        }

        TextBox? nameBox = null;
        Button? registerBtn = null;
        if (state.CanRegisterPasskey)
        {
            body.Children.Add(new TextBlock
            {
                Text = L10n.T("securitySettingsPasskeyRegister", "Register Passkey"),
                FontSize = DesignTokensHelper.FontBody,
                FontWeight = FontWeights.SemiBold,
                Margin = new Thickness(0, DesignTokensHelper.SpacingXs, 0, 0),
            });

            var registerGrid = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
            registerGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            registerGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            nameBox = new TextBox
            {
                Header = L10n.T("securitySettingsPasskeyName", "Passkey name"),
                PlaceholderText = L10n.T("securitySettingsPasskeyNameHint", "e.g. My iPhone or Work Laptop"),
                Text = _newPasskeyName,
            };
            nameBox.TextChanged += (_, _) =>
            {
                _newPasskeyName = nameBox.Text;
                _syncPasskeyButtonsEnabled?.Invoke();
            };
            _passkeyInteractiveControls.Add(nameBox);
            Grid.SetColumn(nameBox, 0);
            registerGrid.Children.Add(nameBox);

            registerBtn = new Button
            {
                Content = L10n.T("securitySettingsPasskeyRegister", "Register Passkey"),
                Style = (Style)Application.Current.Resources["AccentButtonStyle"],
                VerticalAlignment = VerticalAlignment.Bottom,
            };
            registerBtn.Click += async (_, _) => await RegisterPasskeyAsync(nameBox.Text);
            Grid.SetColumn(registerBtn, 1);
            registerGrid.Children.Add(registerBtn);

            body.Children.Add(registerGrid);
        }
        else
        {
            var reason = ResolveAvailabilityReason(state);
            if (!string.IsNullOrEmpty(reason))
            {
                body.Children.Add(CreatePasskeyInfoBar(InfoBarSeverity.Informational, reason));
            }
        }

        _syncPasskeyButtonsEnabled = () =>
        {
            SetInteractiveControlsEnabled(!_isBusy);
            foreach (var (btn, hasId) in deleteButtons)
            {
                btn.IsEnabled = !_isBusy && hasId;
            }
            if (registerBtn != null && nameBox != null)
            {
                registerBtn.IsEnabled = !_isBusy && !string.IsNullOrWhiteSpace(nameBox.Text);
            }
        };
    }

    private void SetInteractiveControlsEnabled(bool enabled)
    {
        foreach (var ctrl in _passkeyInteractiveControls)
        {
            ctrl.IsEnabled = enabled;
        }
    }

    private static InfoBar CreatePasskeyInfoBar(
        InfoBarSeverity severity,
        string message,
        string? title = null)
    {
        var bar = new InfoBar
        {
            Severity = severity,
            Message = message,
            IsClosable = false,
            IsOpen = true,
        };
        if (!string.IsNullOrEmpty(title))
        {
            bar.Title = title;
        }
        return bar;
    }

    private static Border CreatePasskeyRowBorder(UIElement child)
        => new()
        {
            BorderBrush = DesignTokensHelper.CardStrokeBrush,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(DesignTokensHelper.InputCornerRadius),
            Padding = new Thickness(
                DesignTokensHelper.SpacingMd,
                DesignTokensHelper.SpacingSm,
                DesignTokensHelper.SpacingMd,
                DesignTokensHelper.SpacingSm),
            Child = child,
        };

    private async Task RunPasskeyActionAsync(Func<Task> action)
    {
        if (_isBusy) return;
        _isBusy = true;
        SetPasskeyBusyVisual(true);
        try
        {
            await action();
        }
        finally
        {
            _isBusy = false;
            RenderPasskeyCard();
        }
    }

    private void SetPasskeyBusyVisual(bool busy)
    {
        if (_passkeyBusyRing != null)
        {
            _passkeyBusyRing.IsActive = busy;
            _passkeyBusyRing.Visibility = busy ? Visibility.Visible : Visibility.Collapsed;
        }
        _syncPasskeyButtonsEnabled?.Invoke();
    }

    private Task RefreshPasskeyStateAsync() => RunPasskeyActionAsync(async () =>
    {
        var raw = await WindowsBridge.GetNativePasskeyStateAsync();
        if (TryParsePasskeyResponse(raw, out var nextState, out var error) && nextState != null)
        {
            ApplyPasskeyState(nextState);
            await RefreshMfaCardAsync();
        }
        else
        {
            var errMsg = string.IsNullOrEmpty(error)
                ? L10n.T("panelSessionLoadFailed", "Failed to load Passkey and panel session state.")
                : error;
            if (_passkeyState == null)
            {
                _passkeyLoadError = errMsg;
            }
            _errorToast.Show(errMsg);
        }
    });

    private Task RefreshPanelCaptchaAsync() => RunPasskeyActionAsync(async () =>
    {
        var raw = await WindowsBridge.RefreshNativePanelCaptchaAsync();
        if (TryParsePasskeyResponse(raw, out var nextState, out var error) && nextState != null)
        {
            ApplyPasskeyState(nextState);
            _captchaCode = string.Empty;
        }
        else
        {
            _errorToast.Show(string.IsNullOrEmpty(error)
                ? L10n.T("panelSessionCaptchaRefreshFailed", "Failed to refresh captcha.")
                : error);
        }
    });

    private Task SignInWithPasskeyAsync(bool confirmUntrusted) => RunPasskeyActionAsync(async () =>
    {
        var raw = await WindowsBridge.SignInNativeWithPasskeyAsync(confirmUntrusted, _entranceCode);
        if (TryParsePasskeyResponse(raw, out var nextState, out var error) && nextState != null)
        {
            ApplyPasskeyState(nextState);
            if (nextState.SessionActive)
            {
                _mfaCode = string.Empty;
                _passkeyNoticeMessage = L10n.T("commonOperationSuccess", "Operation succeeded");
                await RefreshMfaCardAsync();
            }
            else if (nextState.MfaRequired || !string.IsNullOrEmpty(nextState.MfaPendingSessionId))
            {
                _mfaCode = string.Empty;
                _passkeyNoticeMessage = null;
            }
        }
        else
        {
            _passkeyNoticeMessage = null;
            _errorToast.Show(string.IsNullOrEmpty(error)
                ? L10n.T("panelSessionErrLoginFailed", "Sign-in failed")
                : error);
            await ReloadPasskeyStateSilentlyAsync();
        }
    });

    private Task SignInWithPasswordAsync(
        string username,
        string password,
        string? captcha,
        string captchaId,
        bool confirmUntrusted) => RunPasskeyActionAsync(async () =>
    {
        var raw = await WindowsBridge.SignInNativePanelPasswordAsync(
            username: username,
            password: password,
            captcha: captcha,
            captchaId: captchaId,
            entranceCode: _entranceCode,
            confirmUntrusted: confirmUntrusted);
        if (TryParsePasskeyResponse(raw, out var nextState, out var error) && nextState != null)
        {
            ApplyPasskeyState(nextState);
            _captchaCode = string.Empty;
            if (nextState.SessionActive)
            {
                _mfaCode = string.Empty;
                _passkeyNoticeMessage = L10n.T("commonOperationSuccess", "Operation succeeded");
                await RefreshMfaCardAsync();
            }
            else if (nextState.MfaRequired || !string.IsNullOrEmpty(nextState.MfaPendingSessionId))
            {
                _mfaCode = string.Empty;
                _passkeyNoticeMessage = null;
            }
        }
        else
        {
            _captchaCode = string.Empty;
            _passkeyNoticeMessage = null;
            _errorToast.Show(string.IsNullOrEmpty(error)
                ? L10n.T("panelSessionErrLoginFailed", "Sign-in failed")
                : error);
            // 登录失败时后端可能已刷新验证码，重新拉取状态以展示最新验证码图片。
            await ReloadPasskeyStateSilentlyAsync();
        }
    });

    private Task VerifyPanelMfaAsync(string code, string pendingSessionId)
    {
        var trimmedCode = code.Trim();
        if (trimmedCode.Length < 6)
        {
            return Task.CompletedTask;
        }
        return RunPasskeyActionAsync(async () =>
        {
            var raw = await WindowsBridge.VerifyNativePanelMfaAsync(
                trimmedCode,
                pendingSessionId,
                _entranceCode);
            if (TryParsePasskeyResponse(raw, out var nextState, out var error) && nextState != null)
            {
                ApplyPasskeyState(nextState);
                _mfaCode = string.Empty;
                if (nextState.SessionActive)
                {
                    _passkeyNoticeMessage = L10n.T("commonOperationSuccess", "Operation succeeded");
                    await RefreshMfaCardAsync();
                }
            }
            else
            {
                _passkeyNoticeMessage = null;
                _errorToast.Show(string.IsNullOrEmpty(error)
                    ? L10n.T("panelSessionErrMfaVerifyFailed", "2FA verification failed")
                    : error);
                await ReloadPasskeyStateSilentlyAsync();
            }
        });
    }

    private Task RegisterPasskeyAsync(string name)
    {
        var trimmedName = name.Trim();
        if (string.IsNullOrEmpty(trimmedName))
        {
            return Task.CompletedTask;
        }
        return RunPasskeyActionAsync(async () =>
        {
            var raw = await WindowsBridge.RegisterNativePasskeyAsync(trimmedName);
            if (TryParsePasskeyResponse(raw, out var nextState, out var error) && nextState != null)
            {
                ApplyPasskeyState(nextState);
                _newPasskeyName = string.Empty;
                _passkeyNoticeMessage = L10n.T("panelSessionPasskeyRegistered", "Passkey registered");
                if (!nextState.SessionActive)
                {
                    await RefreshMfaCardAsync();
                }
            }
            else
            {
                _passkeyNoticeMessage = null;
                _errorToast.Show(string.IsNullOrEmpty(error)
                    ? L10n.T("securitySettingsPasskeyRegisterFailed", "Failed to register passkey.")
                    : error);
                await ReloadPasskeyStateSilentlyAsync();
                if (_passkeyState != null && !_passkeyState.SessionActive)
                {
                    await RefreshMfaCardAsync();
                }
            }
        });
    }

    private async Task DeletePasskeyAsync(NativePasskeyItemDto item)
    {
        if (_isBusy || XamlRoot == null || string.IsNullOrWhiteSpace(item.Id)) return;
        _isBusy = true;
        SetPasskeyBusyVisual(true);
        var shouldRender = false;
        try
        {
            var displayName = string.IsNullOrWhiteSpace(item.Name) ? "Passkey" : item.Name;
            var message = L10n.T(
                "securitySettingsPasskeyDeleteMessage",
                "Delete passkey \"{name}\"? This action cannot be undone.")
                .Replace("{name}", displayName);

            var confirmed = await ConfirmDialog.ShowAsync(
                XamlRoot,
                L10n.T("securitySettingsPasskeyDeleteTitle", "Delete Passkey"),
                message,
                primaryText: L10n.T("commonDelete", "Delete"),
                isDestructive: true);
            if (!confirmed)
            {
                return;
            }

            shouldRender = true;
            var raw = await WindowsBridge.DeleteNativePasskeyAsync(item.Id);
            if (TryParsePasskeyResponse(raw, out var nextState, out var error) && nextState != null)
            {
                ApplyPasskeyState(nextState);
                _passkeyNoticeMessage = L10n.T("panelSessionPasskeyDeleted", "Passkey deleted");
                if (!nextState.SessionActive)
                {
                    await RefreshMfaCardAsync();
                }
            }
            else
            {
                _passkeyNoticeMessage = null;
                _errorToast.Show(string.IsNullOrEmpty(error)
                    ? L10n.T("commonDeleteFailed", "Delete failed")
                    : error);
                await ReloadPasskeyStateSilentlyAsync();
                if (_passkeyState != null && !_passkeyState.SessionActive)
                {
                    await RefreshMfaCardAsync();
                }
            }
        }
        finally
        {
            _isBusy = false;
            if (shouldRender)
            {
                RenderPasskeyCard();
            }
            else
            {
                SetPasskeyBusyVisual(false);
            }
        }
    }

    private Task SignOutPasskeySessionAsync(bool showSuccessNotice) => RunPasskeyActionAsync(async () =>
    {
        var raw = await WindowsBridge.SignOutNativePanelSessionAsync();
        if (TryParsePasskeyResponse(raw, out var nextState, out var error) && nextState != null)
        {
            ApplyPasskeyState(nextState);
            _captchaCode = string.Empty;
            _mfaCode = string.Empty;
            _newPasskeyName = string.Empty;
            _confirmUntrusted = false;
            _passkeyNoticeMessage = showSuccessNotice
                ? L10n.T("commonOperationSuccess", "Operation succeeded")
                : null;
            await RefreshMfaCardAsync();
        }
        else
        {
            _passkeyNoticeMessage = null;
            _errorToast.Show(string.IsNullOrEmpty(error)
                ? L10n.T("panelSessionSignOutFailed", "Failed to sign out of panel session.")
                : error);
            await ReloadPasskeyStateSilentlyAsync();
            await RefreshMfaCardAsync();
        }
    });

    private async Task ReloadPasskeyStateSilentlyAsync()
    {
        var raw = await WindowsBridge.GetNativePasskeyStateAsync();
        if (TryParsePasskeyResponse(raw, out var nextState, out _) && nextState != null)
        {
            ApplyPasskeyState(nextState);
        }
    }

    private async Task LoadCaptchaImageAsync(
        Image target,
        TextBlock fallbackText,
        string rawBase64,
        int loadVersion)
    {
        if (string.IsNullOrWhiteSpace(rawBase64))
        {
            return;
        }

        byte[] bytes;
        try
        {
            var payload = rawBase64.Trim();
            var commaIndex = payload.IndexOf(',');
            if (commaIndex >= 0)
            {
                payload = payload[(commaIndex + 1)..];
            }
            if (string.IsNullOrWhiteSpace(payload))
            {
                return;
            }
            bytes = Convert.FromBase64String(payload);
        }
        catch (FormatException ex)
        {
            System.Diagnostics.Debug.WriteLine($"[AppLockMfaPage] Invalid captcha base64: {ex.Message}");
            return;
        }

        if (bytes.Length == 0 || loadVersion != _captchaLoadVersion)
        {
            return;
        }

        try
        {
            using var stream = new InMemoryRandomAccessStream();
            using (var writer = new DataWriter(stream))
            {
                writer.WriteBytes(bytes);
                await writer.StoreAsync();
                await writer.FlushAsync();
                writer.DetachStream();
            }

            stream.Seek(0);
            var bitmap = new BitmapImage();
            await bitmap.SetSourceAsync(stream);
            if (loadVersion != _captchaLoadVersion)
            {
                return;
            }
            target.Source = bitmap;
            fallbackText.Visibility = Visibility.Collapsed;
        }
        catch (Exception ex)
        {
            System.Diagnostics.Debug.WriteLine($"[AppLockMfaPage] Captcha image decode failed: {ex.Message}");
        }
    }

    private void ApplyPasskeyState(NativePasskeyStateDto state)
    {
        if (!string.Equals(_passkeyServerId, state.ServerId, StringComparison.Ordinal))
        {
            _passkeyServerId = state.ServerId;
            _entranceCode = state.SecurityEntrance;
            _entranceEditedByUser = false;
            _confirmUntrusted = false;
            _username = string.Empty;
            _captchaCode = string.Empty;
            _mfaCode = string.Empty;
            _newPasskeyName = string.Empty;
        }
        else if (!_entranceEditedByUser)
        {
            _entranceCode = state.SecurityEntrance;
        }

        _passkeyState = state;
        _passkeyLoadError = null;
    }

    private static bool TryParsePasskeyResponse(
        JsonElement? raw,
        out NativePasskeyStateDto? state,
        out string? error)
    {
        state = null;
        error = null;
        if (!raw.HasValue || raw.Value.ValueKind != JsonValueKind.Object)
        {
            return false;
        }

        var el = raw.Value;
        var hasExplicitFailure = el.TryGetProperty("success", out var successProp) &&
            successProp.ValueKind == JsonValueKind.False;
        var errText = TryGetString(el, "error").Trim();
        if (string.IsNullOrEmpty(errText) && hasExplicitFailure)
        {
            errText = TryGetString(el, "message").Trim();
        }
        if (!string.IsNullOrEmpty(errText) || hasExplicitFailure)
        {
            error = string.IsNullOrEmpty(errText) ? null : errText;
            return false;
        }

        var stateEl = el;
        if (el.TryGetProperty("state", out var nested) && nested.ValueKind == JsonValueKind.Object)
        {
            stateEl = nested;
        }

        if (!HasPasskeyStateShape(stateEl))
        {
            return false;
        }

        state = WindowsBridge.ParseNativePasskeyState(stateEl);
        return true;
    }

    private static bool HasPasskeyStateShape(JsonElement el)
        => el.ValueKind == JsonValueKind.Object &&
           (el.TryGetProperty("sessionSupported", out _) ||
            el.TryGetProperty("sessionActive", out _) ||
            el.TryGetProperty("serverUrl", out _) ||
            el.TryGetProperty("isOnePanel", out _));

    private static string ResolveAvailabilityReason(NativePasskeyStateDto state)
    {
        if (state.IssueCode == "windowsCustomPort")
        {
            return state.IsHttps
                ? L10n.T(
                    "panelSessionPasskeyWindowsPort",
                    "Windows native Passkey registration supports standard HTTPS port 443 domains only. For custom ports, register Passkeys via the panel web entry below.")
                : L10n.T(
                    "panelSessionPasskeyHttpsRequired",
                    "Passkey registration requires an HTTPS panel address matching BindDomain.");
        }

        return state.IssueCode switch
        {
            "appleAssociatedDomain" => L10n.T(
                "panelSessionPasskeyAppleDomain",
                "This Apple build does not declare Associated Domains for self-hosted panel domains. Register Passkeys via the panel web entry below."),
            "androidOrigin" => L10n.T(
                "panelSessionPasskeyAndroidOrigin",
                "Android native Passkey credentials use an app-signing origin that does not match 1Panel web origin checks. Register Passkeys via the panel web entry below."),
            _ => !string.IsNullOrWhiteSpace(state.AvailabilityReason)
                ? state.AvailabilityReason.Trim()
                : (!state.IsHttps && !string.IsNullOrEmpty(state.ServerUrl)
                    ? L10n.T(
                        "panelSessionPasskeyHttpsRequired",
                        "Passkey registration requires an HTTPS panel address matching BindDomain.")
                    : (!state.PasskeySupported
                        ? L10n.T(
                            "panelSessionPasskeyUnsupportedVersion",
                            "The connected panel version does not provide Passkey management endpoints.")
                        : string.Empty)),
        };
    }

    private static string TryGetString(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.String
            ? (p.GetString() ?? "")
            : "";
}
