using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Windows.ApplicationModel.DataTransfer;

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

        var docsCard = DesignTokensHelper.CreateSectionCard(
            L10n.T("settingsLegalDocuments", "Legal Documents"), out var body, moduleBrushKey: "KenPanelModuleSettingsBrush");
        if (docsTask.Result.HasValue && docsTask.Result.Value.ValueKind == JsonValueKind.Array)
        {
            foreach (var doc in docsTask.Result.Value.EnumerateArray())
            {
                var id = SettingsJson.GetString(doc, "id");
                var titleKey = SettingsJson.GetString(doc, "titleKey");
                var btn = new Button { Content = L10n.T(titleKey, id), HorizontalAlignment = HorizontalAlignment.Left };
                btn.Click += async (_, _) => await WindowsBridge.OpenLegalDocumentAsync(id);
                body.Children.Add(btn);
            }
        }

        var sdkBtn = new Button
        {
            Content = L10n.T("settingsMainlandSdkDisclosureTitle", "Mainland China SDK Disclosure"),
            HorizontalAlignment = HorizontalAlignment.Left,
        };
        sdkBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.OpenSettingsSubview("sdkDisclosure");
        body.Children.Add(sdkBtn);
        stack.Children.Add(docsCard);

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

/// <summary>设置子视图 — 透明存储/缓存中心与本地存储策略。</summary>
public sealed class SettingsStoragePage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;

    public SettingsStoragePage()
    {
        PageTitle = L10n.T("settingsStorage", "Storage & Cache");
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
            var summaryTask = WindowsBridge.GetStorageTransparencySummaryAsync();
            var settingsTask = WindowsBridge.GetStorageSettingsAsync();
            await Task.WhenAll(summaryTask, settingsTask);

            if (summaryTask.Result == null && settingsTask.Result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("storageLoadFailed", "Failed to load storage summary."));
                return;
            }

            var summary = summaryTask.Result.HasValue
                ? WindowsBridge.ParseStorageTransparencySummary(summaryTask.Result.Value)
                : new StorageTransparencySummaryDto();

            BuildContent(summary, settingsTask.Result);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent(StorageTransparencySummaryDto summary, JsonElement? storageSettings)
    {
        var root = new Grid();
        var stack = new StackPanel
        {
            Spacing = DesignTokensHelper.SpacingMd,
            Padding = new Thickness(DesignTokensHelper.SpacingLg),
        };

        var headerRow = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
        };
        var backBtn = new Button { Content = L10n.T("navSettings", "Back to Settings") };
        backBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateBackToSettings();
        headerRow.Children.Add(backBtn);
        headerRow.Children.Add(DesignTokensHelper.CreateStatusBadge(
            $"Total tracked: {WindowsBridge.FormatByteSize(summary.TotalBytes)}",
            "info"));
        if (!string.IsNullOrEmpty(summary.GeneratedAt))
        {
            headerRow.Children.Add(new TextBlock
            {
                Text = summary.GeneratedAt,
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                VerticalAlignment = VerticalAlignment.Center,
            });
        }
        stack.Children.Add(headerRow);

        foreach (var partition in summary.Partitions)
        {
            stack.Children.Add(BuildPartitionCard(partition));
        }

        if (storageSettings.HasValue && storageSettings.Value.ValueKind == JsonValueKind.Object)
        {
            stack.Children.Add(BuildPolicyCard(storageSettings.Value));
        }

        root.Children.Add(new ScrollViewer { Content = stack });
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private Border BuildPartitionCard(StoragePartitionDto partition)
    {
        var (title, tone) = partition.Id switch
        {
            "credentialVault" => ("Credential Vault (Isolated)", "positive"),
            "memoryQueryCache" => ("Memory Query Cache", "info"),
            "diagnosticLogs" => ("Diagnostic Logs", "warning"),
            "tempAndExportCache" => ("Temporary & Export Cache", "info"),
            "localPreferencesAndDirectory" => ("Local Preferences & Server Directory", "neutral"),
            _ => (string.IsNullOrEmpty(partition.Id) ? "Storage Partition" : partition.Id, "neutral"),
        };

        var actionPanel = BuildPartitionAction(partition);
        var card = DesignTokensHelper.CreateSectionCard(
            title, out var body, headerAction: actionPanel, moduleBrushKey: "KenPanelModuleSettingsBrush");

        var badges = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingXs,
        };
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            WindowsBridge.FormatByteSize(partition.TotalBytes), tone, showDot: false));
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            partition.Id == "memoryQueryCache" ? $"Entries: {partition.FileCount}"
            : partition.Id == "credentialVault" ? $"Servers: {partition.FileCount}"
            : partition.Id == "localPreferencesAndDirectory" ? $"Keys: {partition.FileCount}"
            : $"Files: {partition.FileCount}",
            "neutral", showDot: false));
        if (partition.Encrypted)
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge("Encrypted", "positive"));
        }
        if (partition.IncludedInDiagnosticBundle)
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge("In Diagnostic Bundle", "warning"));
        }
        else if (partition.Id == "credentialVault")
        {
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge("Never Exported", "positive"));
        }
        body.Children.Add(badges);

        if (!string.IsNullOrEmpty(partition.Path))
        {
            body.Children.Add(new TextBlock
            {
                Text = $"Location: {partition.Path}",
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                TextWrapping = TextWrapping.Wrap,
            });
        }

        switch (partition.Id)
        {
            case "credentialVault":
                body.Children.Add(new TextBlock
                {
                    Text = "Stored exclusively in the platform secure vault. Excluded from cache clears and diagnostic exports.",
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                    TextWrapping = TextWrapping.Wrap,
                });
                break;
            case "memoryQueryCache":
                var hitRateText = double.TryParse(
                    partition.GetDetail("hitRate"),
                    NumberStyles.Float,
                    CultureInfo.InvariantCulture,
                    out var hitRate)
                    ? $"{hitRate * 100:F1}%"
                    : "--";
                body.Children.Add(new TextBlock
                {
                    Text = $"Hit rate: {hitRateText} · Hits: {OrDash(partition.GetDetail("hits"))} · Misses: {OrDash(partition.GetDetail("misses"))} · Coalesced: {OrDash(partition.GetDetail("coalesced"))}",
                    FontSize = DesignTokensHelper.FontBody,
                    TextWrapping = TextWrapping.Wrap,
                });
                body.Children.Add(new TextBlock
                {
                    Text = $"Entries: {OrDash(partition.GetDetail("entries"))} / {OrDash(partition.GetDetail("maxEntries"))} · Evictions: {OrDash(partition.GetDetail("evictions"))} · In-flight: {OrDash(partition.GetDetail("inflight"))}",
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                    TextWrapping = TextWrapping.Wrap,
                });
                break;
            case "diagnosticLogs":
                body.Children.Add(new TextBlock
                {
                    Text = $"Retention: {OrDash(partition.GetDetail("retentionDays"))} days · Max files: {OrDash(partition.GetDetail("maxFiles"))} · Memory errors: {OrDash(partition.GetDetail("errorCount"))} · Breadcrumbs: {OrDash(partition.GetDetail("breadcrumbCount"))}",
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                    TextWrapping = TextWrapping.Wrap,
                });
                break;
            case "tempAndExportCache":
                if (partition.Includes.Count > 0)
                {
                    body.Children.Add(new TextBlock
                    {
                        Text = $"Subdirectories: {string.Join(", ", partition.Includes)}",
                        FontFamily = DesignTokensHelper.MonospaceFontFamily,
                        FontSize = DesignTokensHelper.FontCaption,
                        Foreground = DesignTokensHelper.SecondaryTextBrush,
                        TextWrapping = TextWrapping.Wrap,
                    });
                }
                break;
            case "localPreferencesAndDirectory":
                body.Children.Add(new TextBlock
                {
                    Text = $"Preference keys: {OrDash(partition.GetDetail("preferenceKeyCount"))} · Server directory entries: {OrDash(partition.GetDetail("serverDirectoryCount"))}",
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                    TextWrapping = TextWrapping.Wrap,
                });
                break;
        }

        return card;
    }

    private FrameworkElement? BuildPartitionAction(StoragePartitionDto partition)
    {
        if (!partition.Clearable) return null;

        var clearBtn = DesignTokensHelper.CreateDestructiveButton(partition.Id switch
        {
            "memoryQueryCache" => "Clear cache",
            "diagnosticLogs" => "Clear logs",
            "tempAndExportCache" => "Clear temp",
            _ => "Clear",
        });
        clearBtn.Click += async (_, _) => await ClearPartitionAsync(partition.Id);
        return clearBtn;
    }

    private async Task ClearPartitionAsync(string partitionId)
    {
        if (_isBusy) return;
        _isBusy = true;
        try
        {
            var title = partitionId switch
            {
                "memoryQueryCache" => "Clear Memory Query Cache",
                "diagnosticLogs" => "Clear Diagnostic Logs",
                "tempAndExportCache" => "Clear Temporary Cache",
                _ => "Clear Storage",
            };
            var message = partitionId switch
            {
                "memoryQueryCache" => "Clear cached in-memory API query results and reset stats?",
                "diagnosticLogs" => "Delete all diagnostic log files and clear the in-memory diagnostic ring?",
                "tempAndExportCache" => "Delete temporary preview, icon, and update cache files?",
                _ => "Clear this storage partition?",
            };

            var confirmed = await ConfirmDialog.ShowAsync(
                XamlRoot,
                title,
                message,
                L10n.T("commonConfirm", "Clear"),
                L10n.T("commonCancel", "Cancel"),
                isDestructive: true);
            if (!confirmed) return;

            JsonElement? res = partitionId switch
            {
                "memoryQueryCache" => await WindowsBridge.ClearMemoryQueryCacheAsync(resetStats: true),
                "diagnosticLogs" => await WindowsBridge.ClearDiagnosticLogsAsync(clearMemoryRing: true),
                "tempAndExportCache" => await WindowsBridge.ClearTempCacheAsync(),
                _ => null,
            };

            var err = WindowsBridge.ErrorTextOf(res);
            if (err != null)
            {
                _errorToast.Show(err);
                return;
            }
        }
        finally
        {
            _isBusy = false;
        }
        await LoadAsync(showLoading: false);
    }

    private Border BuildPolicyCard(JsonElement d)
    {
        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("settingsStoragePolicy", "Local Cache Policy"), out var body, moduleBrushKey: "KenPanelModuleSettingsBrush");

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
            await LoadAsync(showLoading: false);
        };

        body.Children.Add(new TextBlock { Text = $"Strategy: {SettingsJson.GetString(d, "strategy")}", FontSize = DesignTokensHelper.FontBody });
        body.Children.Add(maxSizeBox);
        body.Children.Add(folderBox);
        body.Children.Add(pickerToggle);
        body.Children.Add(saveBtn);
        return card;
    }

    private static string OrDash(string value) => string.IsNullOrEmpty(value) ? "--" : value;
}

/// <summary>设置子视图 — 脱敏故障诊断与反馈中心。</summary>
public sealed class SettingsFeedbackPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;
    private string _selectedFormat = "aiAgent";
    private string? _statusBanner;

    public SettingsFeedbackPage()
    {
        PageTitle = L10n.T("settingsFeedback", "Feedback & Diagnostics");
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
            var summaryTask = WindowsBridge.GetDiagnosticSummaryAsync();
            var previewTask = WindowsBridge.PreviewSanitizedDiagnosticBundleAsync(format: _selectedFormat);
            await Task.WhenAll(summaryTask, previewTask);

            if (summaryTask.Result == null && previewTask.Result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("diagnosticsLoadFailed", "Failed to load diagnostic summary."));
                return;
            }

            var summary = summaryTask.Result.HasValue
                ? WindowsBridge.ParseDiagnosticSummary(summaryTask.Result.Value)
                : new DiagnosticSummaryDto();
            var preview = previewTask.Result.HasValue
                ? WindowsBridge.ParseDiagnosticBundlePreview(previewTask.Result.Value)
                : new DiagnosticBundlePreviewDto();

            BuildContent(summary, preview);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent(DiagnosticSummaryDto summary, DiagnosticBundlePreviewDto preview)
    {
        var root = new Grid();
        var stack = new StackPanel
        {
            Spacing = DesignTokensHelper.SpacingMd,
            Padding = new Thickness(DesignTokensHelper.SpacingLg),
        };

        var backBtn = new Button { Content = L10n.T("navSettings", "Back to Settings") };
        backBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateBackToSettings();
        stack.Children.Add(backBtn);

        var overviewCard = DesignTokensHelper.CreateSectionCard(
            L10n.T("settingsFeedback", "Sanitized Diagnostics & Feedback"),
            out var overviewBody,
            moduleBrushKey: "KenPanelModuleSettingsBrush");

        var badges = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            $"Log level: {(string.IsNullOrEmpty(summary.LogLevel) ? "unknown" : summary.LogLevel)}{(summary.LevelLocked ? " (locked)" : "")}",
            "info"));
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            $"Errors: {summary.ErrorCount}/{summary.MaxErrors}",
            summary.ErrorCount > 0 ? "warning" : "positive"));
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            $"Breadcrumbs: {summary.BreadcrumbCount}/{summary.MaxBreadcrumbs}",
            "neutral"));
        overviewBody.Children.Add(badges);

        var latestErrorId = !string.IsNullOrEmpty(summary.LatestErrorId)
            ? summary.LatestErrorId
            : preview.LatestErrorId;
        if (!string.IsNullOrEmpty(latestErrorId))
        {
            var errorIdToCopy = latestErrorId;
            var errIdRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            errIdRow.Children.Add(new TextBlock
            {
                Text = $"Latest error ID: {errorIdToCopy}",
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontSize = DesignTokensHelper.FontMono,
                VerticalAlignment = VerticalAlignment.Center,
            });
            var copyIdBtn = new Button { Content = L10n.T("commonCopy", "Copy ID") };
            copyIdBtn.Click += (_, _) =>
            {
                var package = new DataPackage();
                package.SetText(errorIdToCopy);
                Clipboard.SetContent(package);
                _statusBanner = $"Copied error ID {errorIdToCopy}";
                BuildContent(summary, preview);
            };
            errIdRow.Children.Add(copyIdBtn);
            overviewBody.Children.Add(errIdRow);
        }

        if (!string.IsNullOrEmpty(preview.PrivacyNotice))
        {
            overviewBody.Children.Add(new TextBlock
            {
                Text = preview.PrivacyNotice,
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                TextWrapping = TextWrapping.Wrap,
            });
        }

        var banner = _statusBanner;
        if (!string.IsNullOrEmpty(banner))
        {
            overviewBody.Children.Add(DesignTokensHelper.CreateStatusBadge(banner, "info"));
        }

        var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        var formatCombo = new ComboBox
        {
            MinWidth = 170,
            ItemsSource = new[] { "aiAgent", "humanReadable" },
            SelectedItem = _selectedFormat,
        };
        formatCombo.SelectionChanged += async (_, _) =>
        {
            if (formatCombo.SelectedItem is string next && next != _selectedFormat)
            {
                _selectedFormat = next;
                await LoadAsync(showLoading: false);
            }
        };

        var exportBtn = new Button
        {
            Content = L10n.T("settingsExportLogs", "Export sanitized bundle"),
            Style = (Style)Application.Current.Resources["AccentButtonStyle"],
        };
        exportBtn.Click += async (_, _) => await ExportBundleAsync();

        var copyPreviewBtn = new Button { Content = L10n.T("settingsCopyTemplate", "Copy preview") };
        copyPreviewBtn.Click += (_, _) =>
        {
            var package = new DataPackage();
            package.SetText(preview.Text);
            Clipboard.SetContent(package);
            _statusBanner = "Copied sanitized diagnostic preview to clipboard.";
            BuildContent(summary, preview);
        };

        var clearBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("settingsClearLogs", "Clear logs"));
        clearBtn.Click += async (_, _) => await ClearLogsAsync();

        actions.Children.Add(formatCombo);
        actions.Children.Add(exportBtn);
        actions.Children.Add(copyPreviewBtn);
        actions.Children.Add(clearBtn);
        overviewBody.Children.Add(actions);
        stack.Children.Add(overviewCard);

        if (summary.Errors.Count > 0)
        {
            var errorsCard = DesignTokensHelper.CreateSectionCard(
                $"Recent Sanitized Errors ({summary.Errors.Count})",
                out var errorsBody,
                moduleBrushKey: "KenPanelModuleAlertBrush");
            foreach (var err in summary.Errors)
            {
                var row = new StackPanel { Spacing = 2 };
                row.Children.Add(new TextBlock
                {
                    Text = $"{err.Id} · {err.PackageName} · {err.Timestamp}",
                    FontFamily = DesignTokensHelper.MonospaceFontFamily,
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                });
                row.Children.Add(new TextBlock
                {
                    Text = err.Summary,
                    FontSize = DesignTokensHelper.FontBody,
                    TextWrapping = TextWrapping.Wrap,
                });
                errorsBody.Children.Add(row);
            }
            stack.Children.Add(errorsCard);
        }

        if (summary.Breadcrumbs.Count > 0)
        {
            var crumbCard = DesignTokensHelper.CreateSectionCard(
                $"Recent Operation Breadcrumbs ({summary.Breadcrumbs.Count})",
                out var crumbBody,
                moduleBrushKey: "KenPanelModuleSettingsBrush");
            foreach (var crumb in summary.Breadcrumbs)
            {
                var detail = string.IsNullOrEmpty(crumb.Detail) ? "" : $" — {crumb.Detail}";
                crumbBody.Children.Add(new TextBlock
                {
                    Text = $"[{crumb.Timestamp}] {crumb.Category}: {crumb.Action}{detail}",
                    FontFamily = DesignTokensHelper.MonospaceFontFamily,
                    FontSize = DesignTokensHelper.FontCaption,
                    TextWrapping = TextWrapping.Wrap,
                });
            }
            stack.Children.Add(crumbCard);
        }

        var previewCard = DesignTokensHelper.CreateSectionCard(
            "Sanitized Diagnostic Bundle Preview",
            out var previewBody,
            moduleBrushKey: "KenPanelModuleSettingsBrush");
        previewBody.Children.Add(new TextBox
        {
            IsReadOnly = true,
            AcceptsReturn = true,
            Height = 320,
            FontFamily = DesignTokensHelper.MonospaceFontFamily,
            FontSize = DesignTokensHelper.FontMono,
            TextWrapping = TextWrapping.NoWrap,
            Text = preview.Text,
        });
        stack.Children.Add(previewCard);

        root.Children.Add(new ScrollViewer { Content = stack });
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private async Task ExportBundleAsync()
    {
        if (_isBusy) return;
        _isBusy = true;
        try
        {
            var raw = await WindowsBridge.ExportSanitizedDiagnosticBundleAsync(format: _selectedFormat);
            if (raw == null)
            {
                _errorToast.Show("Export failed: method channel returned no response.");
                return;
            }
            var res = WindowsBridge.ParseDiagnosticBundleExport(raw.Value);
            if (res.WasCancelled)
            {
                _statusBanner = "Export cancelled.";
            }
            else if (!res.Success)
            {
                _errorToast.Show(string.IsNullOrEmpty(res.ErrorMessage) ? "Failed to export diagnostic bundle." : res.ErrorMessage);
                return;
            }
            else
            {
                var target = !string.IsNullOrEmpty(res.FilePath) ? res.FilePath : res.DisplayName ?? "diagnostic bundle";
                _statusBanner = res.PrivateFallbackUsed
                    ? $"Exported to app-private directory: {target}"
                    : $"Exported: {target}";
            }
        }
        finally
        {
            _isBusy = false;
        }
        await LoadAsync(showLoading: false);
    }

    private async Task ClearLogsAsync()
    {
        if (_isBusy) return;
        _isBusy = true;
        try
        {
            if (!await ConfirmDialog.ShowAsync(
                XamlRoot,
                L10n.T("settingsClearLogs", "Clear diagnostic logs"),
                L10n.T("settingsClearLogsConfirm", "Delete all diagnostic logs and clear the in-memory ring?"),
                L10n.T("commonDelete", "Clear"),
                L10n.T("commonCancel", "Cancel"),
                isDestructive: true))
            {
                return;
            }
            var res = await WindowsBridge.ClearDiagnosticLogsAsync(clearMemoryRing: true);
            var err = WindowsBridge.ErrorTextOf(res);
            if (err != null)
            {
                _errorToast.Show(err);
                return;
            }
            _statusBanner = "Diagnostic logs cleared.";
        }
        finally
        {
            _isBusy = false;
        }
        await LoadAsync(showLoading: false);
    }
}

/// <summary>设置子视图 — API 连通性探测（当前已连服务器或自定义地址/密钥）。</summary>
public sealed class SettingsApiProbePage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;
    private TextBox? _urlBox;
    private PasswordBox? _apiKeyBox;
    private ComboBox? _panelTypeCombo;
    private ToggleSwitch? _insecureToggle;
    private StackPanel? _resultPanel;

    public SettingsApiProbePage()
    {
        PageTitle = L10n.T("settingsApiProbe", "API Connectivity Probe");
    }

    protected override void OnPageShown()
    {
        BuildLayout();
        SetState(PageState.Content);
    }

    private void BuildLayout()
    {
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
            L10n.T("settingsApiProbe", "API Connectivity Probe"),
            out var body,
            moduleBrushKey: "KenPanelModuleSettingsBrush");

        body.Children.Add(new TextBlock
        {
            Text = "Leave URL and API Key empty to probe the currently connected panel server.",
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            TextWrapping = TextWrapping.Wrap,
        });

        _urlBox = new TextBox
        {
            Header = "Custom Panel URL (optional)",
            PlaceholderText = "https://panel.example.test:20443",
        };
        _apiKeyBox = new PasswordBox
        {
            Header = "API Key (required when URL is provided)",
        };
        _panelTypeCombo = new ComboBox
        {
            Header = "Panel Type",
            MinWidth = 180,
            ItemsSource = new[] { "1panel", "baota" },
            SelectedIndex = 0,
        };
        _insecureToggle = new ToggleSwitch
        {
            Header = "Allow self-signed TLS certificate",
            IsOn = false,
        };

        var probeRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        var probeBtn = new Button
        {
            Content = "Run Probe",
            Style = (Style)Application.Current.Resources["AccentButtonStyle"],
        };
        probeBtn.Click += async (_, _) => await RunProbeAsync();
        probeRow.Children.Add(probeBtn);

        var clearBtn = new Button { Content = "Clear Fields" };
        clearBtn.Click += (_, _) =>
        {
            if (_urlBox != null) _urlBox.Text = "";
            if (_apiKeyBox != null) _apiKeyBox.Password = "";
            if (_insecureToggle != null) _insecureToggle.IsOn = false;
            _resultPanel?.Children.Clear();
        };
        probeRow.Children.Add(clearBtn);

        body.Children.Add(_urlBox);
        body.Children.Add(_apiKeyBox);
        body.Children.Add(_panelTypeCombo);
        body.Children.Add(_insecureToggle);
        body.Children.Add(probeRow);
        stack.Children.Add(card);

        var resultCard = DesignTokensHelper.CreateSectionCard(
            "Probe Result", out var resultPanel, moduleBrushKey: "KenPanelModuleSettingsBrush");
        _resultPanel = resultPanel;
        resultPanel.Children.Add(new TextBlock
        {
            Text = "No probe executed yet.",
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
        });
        stack.Children.Add(resultCard);

        root.Children.Add(new ScrollViewer { Content = stack });
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private async Task RunProbeAsync()
    {
        var resultPanel = _resultPanel;
        if (_isBusy || resultPanel == null) return;
        _isBusy = true;
        try
        {
            var url = _urlBox?.Text.Trim();
            var apiKey = _apiKeyBox?.Password.Trim();
            var panelType = _panelTypeCombo?.SelectedItem as string;
            var allowInsecure = _insecureToggle?.IsOn ?? false;

            if (!string.IsNullOrEmpty(url) && string.IsNullOrEmpty(apiKey))
            {
                _errorToast.Show("API Key is required when probing a custom URL.");
                return;
            }

            resultPanel.Children.Clear();
            resultPanel.Children.Add(new TextBlock
            {
                Text = "Probing...",
                FontSize = DesignTokensHelper.FontBody,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });

            var raw = await WindowsBridge.ProbePanelApiAsync(
                url: string.IsNullOrEmpty(url) ? null : url,
                apiKey: string.IsNullOrEmpty(apiKey) ? null : apiKey,
                panelType: string.IsNullOrEmpty(url) ? null : panelType,
                allowInsecureTls: string.IsNullOrEmpty(url) ? null : allowInsecure);

            resultPanel.Children.Clear();
            if (raw == null)
            {
                resultPanel.Children.Add(DesignTokensHelper.CreateStatusBadge("Failed: no response from bridge", "danger"));
                return;
            }

            var res = WindowsBridge.ParsePanelApiProbeResult(raw.Value);
            resultPanel.Children.Add(DesignTokensHelper.CreateStatusBadge(
                res.Success ? "Connected" : "Connection Failed",
                res.Success ? "positive" : "danger"));

            if (res.ResponseTimeMs.HasValue)
            {
                resultPanel.Children.Add(new TextBlock
                {
                    Text = $"Response time: {res.ResponseTimeMs.Value} ms",
                    FontFamily = DesignTokensHelper.MonospaceFontFamily,
                    FontSize = DesignTokensHelper.FontBody,
                });
            }
            if (!string.IsNullOrEmpty(res.OperatingSystem))
            {
                resultPanel.Children.Add(new TextBlock
                {
                    Text = $"Operating system: {res.OperatingSystem}",
                    FontSize = DesignTokensHelper.FontBody,
                });
            }
            if (!string.IsNullOrEmpty(res.Error))
            {
                resultPanel.Children.Add(DesignTokensHelper.CreateInlineErrorText(res.Error));
            }
        }
        finally
        {
            _isBusy = false;
        }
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
