using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 文件二级视图原生页面：收藏、分享、历史版本、回收站、挂载点与传输任务/wget 进度。
/// 全部调用 Dart 现有 getHarmonyFileSecondary / operateHarmonyFileSecondary / 传输通道。
/// </summary>
public sealed class FileSecondaryPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;
    private string _activeTab = "favorites";

    public FileSecondaryPage()
    {
        PageTitle = L10n.T("filesSecondaryTitle", "File Views & Transfers");
    }

    public void SelectTab(string tab) => _activeTab = tab;

    protected override async void OnPageShown() => await LoadAsync(showLoading: true);
    protected override async void OnRefreshClicked() => await LoadAsync(showLoading: true);

    private async Task LoadAsync(bool showLoading)
    {
        if (_isBusy) return;
        _isBusy = true;
        try
        {
            if (showLoading) SetState(PageState.Loading);
            var favTask = WindowsBridge.GetFileSecondaryAsync("/files/favorites");
            var shareTask = WindowsBridge.GetFileSecondaryAsync("/files/share");
            var historyTask = WindowsBridge.GetFileSecondaryAsync("/files/history");
            var recycleTask = WindowsBridge.GetFileSecondaryAsync("/files/recycle");
            var mountsTask = WindowsBridge.GetFileSecondaryAsync("/files/mounts");
            var wgetTask = WindowsBridge.GetFileSecondaryAsync("/files/wget");
            var transfersTask = WindowsBridge.GetFileTransfersAsync();
            await Task.WhenAll(favTask, shareTask, historyTask, recycleTask, mountsTask, wgetTask, transfersTask);

            BuildContent(favTask.Result, shareTask.Result, historyTask.Result,
                recycleTask.Result, mountsTask.Result, wgetTask.Result, transfersTask.Result);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent(
        JsonElement? favorites,
        JsonElement? shares,
        JsonElement? history,
        JsonElement? recycle,
        JsonElement? mounts,
        JsonElement? wget,
        JsonElement? transfers)
    {
        var root = new Grid();
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });

        var bar = new CommandBar
        {
            HorizontalAlignment = HorizontalAlignment.Left,
            DefaultLabelPosition = CommandBarDefaultLabelPosition.Right,
            Background = null,
        };
        var backBtn = new AppBarButton { Label = L10n.T("navFiles", "Files"), Icon = new FontIcon { Glyph = "\uE72B" } };
        backBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateBackToFiles();
        var refreshBtn = new AppBarButton { Label = L10n.T("commonRefresh", "Refresh"), Icon = new FontIcon { Glyph = "\uE72C" } };
        refreshBtn.Click += async (_, _) => await LoadAsync(showLoading: true);
        bar.PrimaryCommands.Add(backBtn);
        bar.PrimaryCommands.Add(refreshBtn);
        Grid.SetRow(bar, 0);
        root.Children.Add(bar);

        var scroll = new ScrollViewer
        {
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled,
            Padding = new Thickness(DesignTokensHelper.SpacingMd, 0,
                DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingMd),
        };
        var pivot = new Pivot();
        pivot.Items.Add(new PivotItem { Header = L10n.T("filesFavorites", "Favorites"), Tag = "favorites", Content = BuildFavorites(favorites) });
        pivot.Items.Add(new PivotItem { Header = L10n.T("filesShares", "Shares"), Tag = "shares", Content = BuildShares(shares) });
        pivot.Items.Add(new PivotItem { Header = L10n.T("filesHistory", "History"), Tag = "history", Content = BuildHistory(history) });
        pivot.Items.Add(new PivotItem { Header = L10n.T("filesRecycle", "Recycle"), Tag = "recycle", Content = BuildRecycle(recycle) });
        pivot.Items.Add(new PivotItem { Header = L10n.T("filesMounts", "Mounts"), Tag = "mounts", Content = BuildSimpleArray(mounts, "path", "device", "fstype") });
        pivot.Items.Add(new PivotItem { Header = L10n.T("filesTransfers", "Transfers"), Tag = "transfers", Content = BuildTransfers(transfers, wget) });

        for (int i = 0; i < pivot.Items.Count; i++)
        {
            if (pivot.Items[i] is PivotItem item && (string?)item.Tag == _activeTab)
            {
                pivot.SelectedIndex = i;
                break;
            }
        }
        pivot.SelectionChanged += (_, _) =>
        {
            if (pivot.SelectedItem is PivotItem item && item.Tag is string tag) _activeTab = tag;
        };

        scroll.Content = pivot;
        Grid.SetRow(scroll, 1);
        root.Children.Add(scroll);
        Grid.SetRow(_errorToast, 1);
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private FrameworkElement BuildFavorites(JsonElement? data)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!data.HasValue || data.Value.ValueKind != JsonValueKind.Array || data.Value.GetArrayLength() == 0)
        {
            panel.Children.Add(EmptyHint(L10n.T("filesFavoritesEmpty", "No favorite files.")));
            return panel;
        }
        foreach (var item in data.Value.EnumerateArray())
        {
            var id = TryGetLong(item, "favoriteID");
            if (id <= 0) id = TryGetLong(item, "id");
            var path = TryGetString(item, "path");
            var row = CreateActionRow(path, TryGetString(item, "name"), L10n.T("commonRemove", "Unfavorite"), destructive: false, async () =>
            {
                await WindowsBridge.OperateFileSecondaryAsync(new Dictionary<string, object?>
                {
                    ["action"] = "unfavorite",
                    ["item"] = new Dictionary<string, object?> { ["id"] = id, ["favoriteID"] = id },
                });
                await LoadAsync(showLoading: false);
            });
            panel.Children.Add(row);
        }
        return panel;
    }

    private FrameworkElement BuildShares(JsonElement? data)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        var createRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs };
        var pathBox = new TextBox { PlaceholderText = "/path/to/file-or-symlink", MinWidth = 280 };
        var previewText = new TextBlock
        {
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            FontFamily = DesignTokensHelper.MonospaceFontFamily,
            TextWrapping = TextWrapping.Wrap,
            Visibility = Visibility.Collapsed,
        };
        var previewBtn = new Button { Content = L10n.T("filesShareResolvePreview", "Resolve target") };
        previewBtn.Click += async (_, _) =>
        {
            var raw = pathBox.Text.Trim();
            if (string.IsNullOrEmpty(raw))
            {
                _errorToast.Show(L10n.T("filesPathRequired", "Please enter a file path."));
                return;
            }
            var res = await WindowsBridge.ResolveFileShareTargetAsync(raw);
            var err = WindowsBridge.ErrorTextOf(res);
            if (err != null)
            {
                _errorToast.Show(err);
                return;
            }
            var target = res != null ? WindowsBridge.ParseResolvedFileShareTarget(res.Value) : "";
            previewText.Text = string.Equals(target, raw, StringComparison.Ordinal) || string.IsNullOrEmpty(target)
                ? $"Direct target: {raw}"
                : $"Symlink target: {raw} -> {target}";
            previewText.Visibility = Visibility.Visible;
        };
        createRow.Children.Add(pathBox);
        createRow.Children.Add(previewBtn);
        panel.Children.Add(createRow);
        panel.Children.Add(previewText);

        if (!data.HasValue || data.Value.ValueKind != JsonValueKind.Array || data.Value.GetArrayLength() == 0)
        {
            panel.Children.Add(EmptyHint(L10n.T("filesSharesEmpty", "No shared links.")));
            return panel;
        }
        foreach (var item in data.Value.EnumerateArray())
        {
            var path = TryGetString(item, "path");
            var code = TryGetString(item, "code");
            panel.Children.Add(CreateActionRow(path, $"code: {code}", L10n.T("commonDelete", "Delete"), destructive: true, async () =>
            {
                await WindowsBridge.OperateFileSecondaryAsync(new Dictionary<string, object?>
                {
                    ["action"] = "delete-share",
                    ["item"] = new Dictionary<string, object?> { ["path"] = path },
                });
                await LoadAsync(showLoading: false);
            }));
        }
        return panel;
    }

    private FrameworkElement BuildHistory(JsonElement? data)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!data.HasValue || data.Value.ValueKind != JsonValueKind.Array || data.Value.GetArrayLength() == 0)
        {
            panel.Children.Add(EmptyHint(L10n.T("filesHistoryEmpty", "No history snapshots.")));
            return panel;
        }
        foreach (var item in data.Value.EnumerateArray())
        {
            var id = TryGetLong(item, "id");
            var path = TryGetString(item, "path");
            panel.Children.Add(CreateActionRow(path, TryGetString(item, "createdAt"), L10n.T("commonRestore", "Restore"), destructive: false, async () =>
            {
                await WindowsBridge.OperateFileSecondaryAsync(new Dictionary<string, object?>
                {
                    ["action"] = "restore-history",
                    ["item"] = new Dictionary<string, object?> { ["id"] = id },
                });
                await LoadAsync(showLoading: false);
            }));
        }
        return panel;
    }

    private FrameworkElement BuildRecycle(JsonElement? data)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        var clearBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("filesRecycleClear", "Clear recycle bin"));
        clearBtn.Click += async (_, _) =>
        {
            if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("filesRecycleClear", "Clear recycle bin"),
                L10n.T("filesRecycleClearConfirm", "Permanently delete all items in the recycle bin?"),
                L10n.T("commonDelete", "Clear"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
                return;
            await WindowsBridge.OperateFileSecondaryAsync(new Dictionary<string, object?> { ["action"] = "clear-recycle" });
            await LoadAsync(showLoading: false);
        };
        panel.Children.Add(clearBtn);

        if (!data.HasValue || data.Value.ValueKind != JsonValueKind.Array || data.Value.GetArrayLength() == 0)
        {
            panel.Children.Add(EmptyHint(L10n.T("filesRecycleEmpty", "Recycle bin is empty.")));
            return panel;
        }
        foreach (var item in data.Value.EnumerateArray())
        {
            var name = TryGetString(item, "name");
            var rName = TryGetString(item, "rName");
            var from = TryGetString(item, "from");
            panel.Children.Add(CreateActionRow(name, from, L10n.T("commonRestore", "Restore"), destructive: false, async () =>
            {
                await WindowsBridge.OperateFileSecondaryAsync(new Dictionary<string, object?>
                {
                    ["action"] = "restore-recycle",
                    ["item"] = new Dictionary<string, object?> { ["rName"] = rName, ["from"] = from, ["name"] = name },
                });
                await LoadAsync(showLoading: false);
            }));
        }
        return panel;
    }

    private FrameworkElement BuildTransfers(JsonElement? transfers, JsonElement? wget)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        var clearBtn = new Button { Content = L10n.T("filesTransfersClear", "Clear completed") };
        clearBtn.Click += async (_, _) =>
        {
            await WindowsBridge.OperateFileTransferAsync("clear");
            await LoadAsync(showLoading: false);
        };
        panel.Children.Add(clearBtn);

        if (transfers.HasValue && transfers.Value.ValueKind == JsonValueKind.Object)
        {
            AddTransferGroup(panel, L10n.T("filesDownloads", "Downloads"), transfers.Value, "downloads", upload: false);
            AddTransferGroup(panel, L10n.T("filesUploads", "Uploads"), transfers.Value, "uploads", upload: true);
        }

        if (wget.HasValue && wget.Value.ValueKind == JsonValueKind.Array && wget.Value.GetArrayLength() > 0)
        {
            panel.Children.Add(new TextBlock { Text = "Wget Tasks", FontSize = DesignTokensHelper.FontTitle, FontWeight = FontWeights.SemiBold });
            foreach (var item in wget.Value.EnumerateArray())
            {
                var key = TryGetString(item, "key");
                panel.Children.Add(CreateActionRow(TryGetString(item, "name"), TryGetString(item, "percent"), L10n.T("commonStop", "Stop"), destructive: true, async () =>
                {
                    await WindowsBridge.OperateFileSecondaryAsync(new Dictionary<string, object?>
                    {
                        ["action"] = "stop-wget",
                        ["item"] = new Dictionary<string, object?> { ["key"] = key },
                    });
                    await LoadAsync(showLoading: false);
                }));
            }
        }
        return panel;
    }

    private void AddTransferGroup(StackPanel panel, string header, JsonElement root, string prop, bool upload)
    {
        if (!root.TryGetProperty(prop, out var list) || list.ValueKind != JsonValueKind.Array || list.GetArrayLength() == 0)
            return;
        panel.Children.Add(new TextBlock { Text = header, FontSize = DesignTokensHelper.FontTitle, FontWeight = FontWeights.SemiBold });
        foreach (var task in list.EnumerateArray())
        {
            var id = TryGetString(task, "id");
            var name = TryGetString(task, "name");
            var status = TryGetString(task, "status");
            var progress = TryGetLong(task, "progress");
            panel.Children.Add(CreateActionRow($"{name} ({progress}%)", status, L10n.T("commonCancel", "Cancel"), destructive: true, async () =>
            {
                await WindowsBridge.OperateFileTransferAsync("cancel", id, upload);
                await LoadAsync(showLoading: false);
            }));
        }
    }

    private static FrameworkElement BuildSimpleArray(JsonElement? data, params string[] keys)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!data.HasValue || data.Value.ValueKind != JsonValueKind.Array || data.Value.GetArrayLength() == 0)
        {
            panel.Children.Add(EmptyHint(L10n.T("commonEmpty", "No data available")));
            return panel;
        }
        foreach (var item in data.Value.EnumerateArray())
        {
            var parts = new List<string>();
            for (int i = 1; i < keys.Length; i++)
            {
                var v = TryGetString(item, keys[i]);
                if (!string.IsNullOrEmpty(v)) parts.Add(v);
            }
            var body = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            body.Children.Add(new TextBlock { Text = TryGetString(item, keys[0]), FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            if (parts.Count > 0) body.Children.Add(EmptyHint(string.Join(" · ", parts)));
            panel.Children.Add(WrapRow(body));
        }
        return panel;
    }

    private static Border CreateActionRow(string title, string subtitle, string actionLabel, bool destructive, Func<Task> onClick)
    {
        var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
        info.Children.Add(new TextBlock { Text = title, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold, TextTrimming = TextTrimming.CharacterEllipsis });
        if (!string.IsNullOrEmpty(subtitle)) info.Children.Add(EmptyHint(subtitle));
        Grid.SetColumn(info, 0);
        row.Children.Add(info);
        var btn = destructive ? DesignTokensHelper.CreateDestructiveButton(actionLabel) : new Button { Content = actionLabel };
        btn.Click += async (_, _) => await onClick();
        Grid.SetColumn(btn, 1);
        row.Children.Add(btn);
        return WrapRow(row);
    }

    private static Border WrapRow(UIElement child) => new()
    {
        Background = DesignTokensHelper.CardBackgroundBrush,
        BorderBrush = DesignTokensHelper.CardStrokeBrush,
        BorderThickness = new Thickness(1),
        CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
        Padding = new Thickness(DesignTokensHelper.SpacingLg, DesignTokensHelper.SpacingMd,
            DesignTokensHelper.SpacingLg, DesignTokensHelper.SpacingMd),
        Child = child,
    };

    private static TextBlock EmptyHint(string text) => new()
    {
        Text = text,
        FontSize = DesignTokensHelper.FontCaption,
        Foreground = DesignTokensHelper.SecondaryTextBrush,
        TextWrapping = TextWrapping.Wrap,
    };

    private static string TryGetString(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p)
            ? p.ValueKind == JsonValueKind.String ? (p.GetString() ?? "") : p.GetRawText()
            : "";

    private static long TryGetLong(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.Number && p.TryGetInt64(out var v) ? v : 0;
}
