using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 应用锁与面板安全入口（MFA）原生页面：管理本地应用锁策略并打开面板安全入口完成 MFA 验证。
/// </summary>
public sealed class AppLockMfaPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;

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
            var lockTask = WindowsBridge.GetAppLockAsync();
            var entranceTask = WindowsBridge.GetPanelEntranceAsync();
            await Task.WhenAll(lockTask, entranceTask);

            if (lockTask.Result == null && entranceTask.Result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("appLockLoadFailed", "Failed to load security settings."));
                return;
            }
            BuildContent(lockTask.Result, entranceTask.Result);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent(JsonElement? appLock, JsonElement? entrance)
    {
        var root = new Grid();
        var scroll = new ScrollViewer
        {
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled,
            Padding = new Thickness(DesignTokensHelper.SpacingMd),
        };
        var stack = new StackPanel { Spacing = DesignTokensHelper.SpacingMd };

        if (appLock.HasValue && appLock.Value.ValueKind == JsonValueKind.Object)
        {
            var data = appLock.Value;
            var card = DesignTokensHelper.CreateSectionCard(
                L10n.T("appLockTitle", "App Lock"),
                out var body,
                moduleBrushKey: "KenPanelModuleVerificationBrush");

            var supported = TryGetBool(data, "supported");
            var unlocked = TryGetBool(data, "unlocked");
            var enabled = TryGetBool(data, "enabled");

            var badges = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                supported ? L10n.T("appLockSupported", "Biometrics available") : L10n.T("appLockUnsupported", "Unavailable"),
                supported ? "positive" : "warning"));
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                unlocked ? L10n.T("appLockUnlocked", "Unlocked") : L10n.T("appLockLocked", "Locked"),
                unlocked ? "info" : "warning"));
            body.Children.Add(badges);

            var enableToggle = new ToggleSwitch { Header = L10n.T("appLockEnable", "Enable app lock"), IsOn = enabled, IsEnabled = supported };
            enableToggle.Toggled += async (_, _) =>
            {
                await WindowsBridge.UpdateAppLockAsync(new Dictionary<string, object?>
                {
                    ["key"] = "enabled",
                    ["value"] = enableToggle.IsOn,
                    ["reason"] = L10n.T("appLockAuthReason", "Verify identity to update app lock"),
                    ["failureMessage"] = L10n.T("appLockAuthFailed", "Authentication failed"),
                });
                await LoadAsync(showLoading: false);
            };
            body.Children.Add(enableToggle);

            var onOpenToggle = new ToggleSwitch { Header = L10n.T("appLockOnOpen", "Lock on app open"), IsOn = TryGetBool(data, "lockOnAppOpen") };
            onOpenToggle.Toggled += async (_, _) =>
                await WindowsBridge.UpdateAppLockAsync(new Dictionary<string, object?> { ["key"] = "lockOnAppOpen", ["value"] = onOpenToggle.IsOn });
            body.Children.Add(onOpenToggle);

            var onModuleToggle = new ToggleSwitch { Header = L10n.T("appLockOnModule", "Lock protected modules"), IsOn = TryGetBool(data, "lockOnProtectedModule") };
            onModuleToggle.Toggled += async (_, _) =>
                await WindowsBridge.UpdateAppLockAsync(new Dictionary<string, object?> { ["key"] = "lockOnProtectedModule", ["value"] = onModuleToggle.IsOn });
            body.Children.Add(onModuleToggle);

            var relockBox = new TextBox
            {
                Header = L10n.T("appLockRelockMinutes", "Relock timeout (minutes)"),
                Text = TryGetLong(data, "relockAfterMinutes").ToString(),
                MaxWidth = 220,
            };
            var saveRelock = new Button { Content = L10n.T("commonSave", "Save") };
            saveRelock.Click += async (_, _) =>
            {
                if (int.TryParse(relockBox.Text.Trim(), out var minutes) && minutes >= 0)
                {
                    await WindowsBridge.UpdateAppLockAsync(new Dictionary<string, object?> { ["key"] = "relockAfterMinutes", ["value"] = minutes });
                    await LoadAsync(showLoading: false);
                }
            };
            var relockRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            relockRow.Children.Add(relockBox);
            relockRow.Children.Add(saveRelock);
            body.Children.Add(relockRow);

            if (!unlocked && supported)
            {
                var unlockBtn = new Button
                {
                    Content = L10n.T("appLockUnlockNow", "Unlock session"),
                    Style = (Style)Application.Current.Resources["AccentButtonStyle"],
                };
                unlockBtn.Click += async (_, _) =>
                {
                    await WindowsBridge.UpdateAppLockAsync(new Dictionary<string, object?>
                    {
                        ["key"] = "unlock",
                        ["reason"] = L10n.T("appLockAuthReason", "Verify identity to unlock"),
                        ["failureMessage"] = L10n.T("appLockAuthFailed", "Authentication failed"),
                    });
                    await LoadAsync(showLoading: false);
                };
                body.Children.Add(unlockBtn);
            }

            stack.Children.Add(card);
        }

        if (entrance.HasValue && entrance.Value.ValueKind == JsonValueKind.Object)
        {
            var serverUrl = TryGetString(entrance.Value, "serverUrl");
            var securityEntrance = TryGetString(entrance.Value, "securityEntrance");
            var mfaCard = DesignTokensHelper.CreateSectionCard(
                L10n.T("mfaPanelEntranceTitle", "Panel Security Entrance & MFA"),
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
            stack.Children.Add(mfaCard);
        }

        scroll.Content = stack;
        root.Children.Add(scroll);
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private static string TryGetString(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.String ? (p.GetString() ?? "") : "";

    private static bool TryGetBool(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.True;

    private static long TryGetLong(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.Number && p.TryGetInt64(out var v) ? v : 0;
}
