using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>设置子视图 — 关于页面（版本、提交、官方域名、仓库与问题反馈链接）。</summary>
public sealed class SettingsAboutPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();

    public SettingsAboutPage()
    {
        PageTitle = L10n.T("settingsAbout", "About");
    }

    protected override async void OnPageShown() => await LoadAsync();
    protected override async void OnRefreshClicked() => await LoadAsync();

    private async Task LoadAsync()
    {
        SetState(PageState.Loading);
        var info = await WindowsBridge.GetAboutInfoAsync();
        if (info == null || info.Value.ValueKind != JsonValueKind.Object)
        {
            SetState(PageState.Error);
            return;
        }
        var d = info.Value;
        var root = new Grid();
        var stack = new StackPanel
        {
            Spacing = DesignTokensHelper.SpacingMd,
            Padding = new Thickness(DesignTokensHelper.SpacingLg),
        };
        var backBtn = new Button { Content = L10n.T("navSettings", "Back to Settings") };
        backBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateBackToSettings();
        stack.Children.Add(backBtn);

        var card = DesignTokensHelper.CreateSectionCard(
            SettingsJson.GetString(d, "appName"), out var body, moduleBrushKey: "KenPanelModuleSettingsBrush");
        body.Children.Add(new TextBlock { Text = $"Version: {SettingsJson.GetString(d, "version")} ({SettingsJson.GetString(d, "buildNumber")})", FontSize = DesignTokensHelper.FontBody });
        body.Children.Add(new TextBlock { Text = $"Branch: {SettingsJson.GetString(d, "branch")} · Commit: {SettingsJson.GetString(d, "shortCommit")}", FontFamily = DesignTokensHelper.MonospaceFontFamily, FontSize = DesignTokensHelper.FontMono });
        body.Children.Add(new TextBlock { Text = $"Build Date: {SettingsJson.GetString(d, "buildDate")}", FontSize = DesignTokensHelper.FontCaption, Foreground = DesignTokensHelper.SecondaryTextBrush });

        var links = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        AddLinkButton(links, "Official site", "official");
        AddLinkButton(links, "Releases", "releases");
        AddLinkButton(links, "Issues", "issues");
        AddLinkButton(links, "Repository", "repository");
        body.Children.Add(links);
        stack.Children.Add(card);

        root.Children.Add(new ScrollViewer { Content = stack });
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
        SetState(PageState.Content);
    }

    private void AddLinkButton(StackPanel panel, string label, string id)
    {
        var btn = new Button { Content = label };
        btn.Click += async (_, _) =>
        {
            if (await WindowsBridge.OpenAboutLinkAsync(id) == null)
                _errorToast.Show($"Failed to open link: {label}");
        };
        panel.Children.Add(btn);
    }
}

/// <summary>设置子视图 — 法律文档与开源许可清单。</summary>
public sealed class SettingsLegalPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();

    public SettingsLegalPage()
    {
        PageTitle = L10n.T("settingsLegal", "Legal & Licenses");
    }

    protected override async void OnPageShown() => await LoadAsync();
    protected override async void OnRefreshClicked() => await LoadAsync();

    private async Task LoadAsync()
    {
        SetState(PageState.Loading);
        var docsTask = WindowsBridge.GetLegalDocumentsAsync();
        var pkgsTask = WindowsBridge.GetLicensePackagesAsync();
        await Task.WhenAll(docsTask, pkgsTask);

        if (docsTask.Result == null && pkgsTask.Result == null)
        {
            SetState(PageState.Error);
            return;
        }
        var root = new Grid();
        var stack = new StackPanel
        {
            Spacing = DesignTokensHelper.SpacingMd,
            Padding = new Thickness(DesignTokensHelper.SpacingLg),
        };
        var backBtn = new Button { Content = L10n.T("navSettings", "Back to Settings") };
        backBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateBackToSettings();
        stack.Children.Add(backBtn);

        if (docsTask.Result.HasValue && docsTask.Result.Value.ValueKind == JsonValueKind.Array)
        {
            var docsCard = DesignTokensHelper.CreateSectionCard(
                L10n.T("settingsLegalDocuments", "Legal Documents"), out var body, moduleBrushKey: "KenPanelModuleSettingsBrush");
            foreach (var doc in docsTask.Result.Value.EnumerateArray())
            {
                var id = SettingsJson.GetString(doc, "id");
                var titleKey = SettingsJson.GetString(doc, "titleKey");
                var btn = new Button { Content = L10n.T(titleKey, id), HorizontalAlignment = HorizontalAlignment.Left };
                btn.Click += async (_, _) => await WindowsBridge.OpenLegalDocumentAsync(id);
                body.Children.Add(btn);
            }
            stack.Children.Add(docsCard);
        }

        if (pkgsTask.Result.HasValue && pkgsTask.Result.Value.ValueKind == JsonValueKind.Array)
        {
            var pkgCard = DesignTokensHelper.CreateSectionCard(
                L10n.T("settingsOpenSourceLicenses", "Open Source Packages"), out var pkgBody, moduleBrushKey: "KenPanelModuleSettingsBrush");
            foreach (var pkg in pkgsTask.Result.Value.EnumerateArray())
            {
                if (pkg.ValueKind != JsonValueKind.String || pkg.GetString() is not { } name) continue;
                var btn = new Button { Content = name, HorizontalAlignment = HorizontalAlignment.Left };
                btn.Click += async (_, _) =>
                {
                    var text = await WindowsBridge.GetPackageLicensesAsync(name);
                    var content = text.HasValue && text.Value.ValueKind == JsonValueKind.Array
                        ? string.Join("\n\n---\n\n", SettingsJson.EnumerateStrings(text.Value))
                        : "";
                    await new ContentDialog
                    {
                        XamlRoot = XamlRoot,
                        Title = name,
                        Content = new ScrollViewer
                        {
                            MaxHeight = 460,
                            Content = new TextBlock { Text = content, FontFamily = DesignTokensHelper.MonospaceFontFamily, FontSize = DesignTokensHelper.FontMono, TextWrapping = TextWrapping.Wrap },
                        },
                        CloseButtonText = L10n.T("commonClose", "Close"),
                    }.ShowAsync();
                };
                pkgBody.Children.Add(btn);
            }
            stack.Children.Add(pkgCard);
        }

        root.Children.Add(new ScrollViewer { Content = stack });
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
        SetState(PageState.Content);
    }
}

/// <summary>设置子视图 — 存储与缓存策略。</summary>
public sealed class SettingsStoragePage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();

    public SettingsStoragePage()
    {
        PageTitle = L10n.T("settingsStorage", "Storage & Cache");
    }

    protected override async void OnPageShown() => await LoadAsync();
    protected override async void OnRefreshClicked() => await LoadAsync();

    private async Task LoadAsync()
    {
        SetState(PageState.Loading);
        var res = await WindowsBridge.GetStorageSettingsAsync();
        if (res == null || res.Value.ValueKind != JsonValueKind.Object)
        {
            SetState(PageState.Error);
            return;
        }
        var d = res.Value;
        var root = new Grid();
        var stack = new StackPanel
        {
            Spacing = DesignTokensHelper.SpacingMd,
            Padding = new Thickness(DesignTokensHelper.SpacingLg),
        };
        var backBtn = new Button { Content = L10n.T("navSettings", "Back to Settings") };
        backBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateBackToSettings();
        stack.Children.Add(backBtn);

        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("settingsStorage", "Storage & Cache"), out var body, moduleBrushKey: "KenPanelModuleSettingsBrush");

        var maxSizeBox = new TextBox
        {
            Header = L10n.T("settingsCacheMaxSize", "Max cache size (MB)"),
            Text = SettingsJson.GetLong(d, "maxSizeMB").ToString(),
            MaxWidth = 220,
        };
        var folderBox = new TextBox
        {
            Header = L10n.T("settingsExportFolder", "Export subfolder"),
            Text = SettingsJson.GetString(d, "folder"),
            MaxWidth = 320,
        };
        var pickerToggle = new ToggleSwitch
        {
            Header = L10n.T("settingsUseFilePicker", "Use system file picker"),
            IsOn = SettingsJson.GetBool(d, "usePicker"),
        };
        pickerToggle.Toggled += async (_, _) =>
            await WindowsBridge.UpdateStorageSettingsAsync(new Dictionary<string, object?> { ["key"] = "usePicker", ["value"] = pickerToggle.IsOn });

        var saveBtn = new Button
        {
            Content = L10n.T("commonSave", "Save"),
            Style = (Style)Application.Current.Resources["AccentButtonStyle"],
        };
        saveBtn.Click += async (_, _) =>
        {
            if (int.TryParse(maxSizeBox.Text.Trim(), out var mb) && mb > 0)
                await WindowsBridge.UpdateStorageSettingsAsync(new Dictionary<string, object?> { ["key"] = "maxSizeMB", ["value"] = mb });
            var folder = folderBox.Text.Trim();
            if (!string.IsNullOrEmpty(folder))
                await WindowsBridge.UpdateStorageSettingsAsync(new Dictionary<string, object?> { ["key"] = "folder", ["value"] = folder, ["failureMessage"] = "Invalid folder name" });
            await LoadAsync();
        };

        var clearBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("settingsClearCache", "Clear cache"));
        clearBtn.Click += async (_, _) =>
        {
            if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("settingsClearCache", "Clear cache"),
                L10n.T("settingsClearCacheConfirm", "Clear cached file previews and app icons?"),
                L10n.T("commonConfirm", "Clear"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
                return;
            await WindowsBridge.UpdateStorageSettingsAsync(new Dictionary<string, object?> { ["key"] = "clear" });
            await LoadAsync();
        };

        body.Children.Add(new TextBlock { Text = $"Strategy: {SettingsJson.GetString(d, "strategy")}", FontSize = DesignTokensHelper.FontBody });
        body.Children.Add(maxSizeBox);
        body.Children.Add(folderBox);
        body.Children.Add(pickerToggle);
        var btnRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        btnRow.Children.Add(saveBtn);
        btnRow.Children.Add(clearBtn);
        body.Children.Add(btnRow);
        stack.Children.Add(card);

        root.Children.Add(new ScrollViewer { Content = stack });
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
        SetState(PageState.Content);
    }
}

/// <summary>设置子视图 — 反馈与诊断日志。</summary>
public sealed class SettingsFeedbackPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();

    public SettingsFeedbackPage()
    {
        PageTitle = L10n.T("settingsFeedback", "Feedback & Diagnostics");
    }

    protected override async void OnPageShown() => await LoadAsync();
    protected override async void OnRefreshClicked() => await LoadAsync();

    private async Task LoadAsync()
    {
        SetState(PageState.Loading);
        var infoTask = WindowsBridge.GetFeedbackInfoAsync();
        var previewTask = WindowsBridge.GetLogPreviewAsync("humanReadable");
        await Task.WhenAll(infoTask, previewTask);

        if (infoTask.Result == null)
        {
            SetState(PageState.Error);
            return;
        }
        var root = new Grid();
        var stack = new StackPanel
        {
            Spacing = DesignTokensHelper.SpacingMd,
            Padding = new Thickness(DesignTokensHelper.SpacingLg),
        };
        var backBtn = new Button { Content = L10n.T("navSettings", "Back to Settings") };
        backBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateBackToSettings();
        stack.Children.Add(backBtn);

        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("settingsFeedback", "Diagnostics & Logs"), out var body, moduleBrushKey: "KenPanelModuleSettingsBrush");
        var level = SettingsJson.GetString(infoTask.Result.Value, "logLevel");
        body.Children.Add(DesignTokensHelper.CreateStatusBadge($"Log level: {level}", "info"));

        var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        var exportBtn = new Button { Content = L10n.T("settingsExportLogs", "Export logs") };
        exportBtn.Click += async (_, _) => await WindowsBridge.ExportLogsAsync("humanReadable");
        var copyBtn = new Button { Content = L10n.T("settingsCopyTemplate", "Copy diagnostics") };
        copyBtn.Click += async (_, _) => await WindowsBridge.CopyFeedbackTemplateAsync("KenPanel feedback");
        var clearBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("settingsClearLogs", "Clear logs"));
        clearBtn.Click += async (_, _) =>
        {
            if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("settingsClearLogs", "Clear logs"),
                L10n.T("settingsClearLogsConfirm", "Delete all diagnostic logs?"),
                L10n.T("commonDelete", "Clear"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
                return;
            await WindowsBridge.ClearLogsAsync();
            await LoadAsync();
        };
        actions.Children.Add(exportBtn);
        actions.Children.Add(copyBtn);
        actions.Children.Add(clearBtn);
        body.Children.Add(actions);

        var preview = previewTask.Result.HasValue && previewTask.Result.Value.ValueKind == JsonValueKind.String
            ? previewTask.Result.Value.GetString() ?? ""
            : "";
        body.Children.Add(new TextBox
        {
            IsReadOnly = true,
            AcceptsReturn = true,
            Height = 320,
            FontFamily = DesignTokensHelper.MonospaceFontFamily,
            FontSize = DesignTokensHelper.FontMono,
            Text = preview,
        });
        stack.Children.Add(card);

        root.Children.Add(new ScrollViewer { Content = stack });
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
        SetState(PageState.Content);
    }
}

internal static class SettingsJson
{
    public static string GetString(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p)
            ? p.ValueKind == JsonValueKind.String ? (p.GetString() ?? "") : p.GetRawText()
            : "";

    public static bool GetBool(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.True;

    public static long GetLong(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.Number && p.TryGetInt64(out var v) ? v : 0;

    public static List<string> EnumerateStrings(JsonElement array)
    {
        var list = new List<string>();
        foreach (var item in array.EnumerateArray())
        {
            if (item.ValueKind == JsonValueKind.String && item.GetString() is { } s) list.Add(s);
        }
        return list;
    }
}
