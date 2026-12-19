using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 应用锁与 MFA 安全原生页面：接入 getAppLockState / updateAppLockSettings / getMfaStatus，
/// 并保留面板安全入口跳转能力（零占位数据）。
/// </summary>
public sealed class AppLockMfaPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;
    private bool _suppressToggleWrite;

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
            if (showLoading) SetState(PageState.Loading);
            var lockTask = WindowsBridge.GetAppLockStateAsync();
            var mfaTask = WindowsBridge.GetMfaStatusAsync();
            var entranceTask = WindowsBridge.GetPanelEntranceAsync();
            await Task.WhenAll(lockTask, mfaTask, entranceTask);

            if (lockTask.Result == null && mfaTask.Result == null && entranceTask.Result == null)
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

            BuildContent(appLockState, mfaStatus, entranceTask.Result);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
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

        if (mfaStatus != null)
        {
            stack.Children.Add(BuildMfaStatusCard(mfaStatus));
        }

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
                Text = $"MFA interval: {mfa.MfaInterval.Value} min",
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

    private static string TryGetString(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.String
            ? (p.GetString() ?? "")
            : "";
}
