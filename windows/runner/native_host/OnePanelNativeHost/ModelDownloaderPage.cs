using System;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 模型下载器原生页面：推荐模型、HuggingFace/ModelScope 搜索、下载任务、本地模型与下载设置。
/// </summary>
public sealed class ModelDownloaderPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;
    private string _activeTab = "featured";
    private string _searchQuery = "";
    private string _searchSource = "hf";

    public ModelDownloaderPage()
    {
        PageTitle = L10n.T("modelDownloaderTitle", "Model Downloader");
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
            var featuredTask = WindowsBridge.GetModelDownloaderFeaturedAsync();
            var tasksTask = WindowsBridge.GetModelDownloaderTasksAsync();
            var localTask = WindowsBridge.GetModelDownloaderLocalAsync();
            var settingsTask = WindowsBridge.GetModelDownloaderSettingsAsync();
            var searchTask = string.IsNullOrWhiteSpace(_searchQuery)
                ? Task.FromResult<JsonElement?>(null)
                : WindowsBridge.GetModelDownloaderSearchAsync(_searchSource, _searchQuery);
            await Task.WhenAll(featuredTask, tasksTask, localTask, settingsTask, searchTask);

            if (featuredTask.Result == null && tasksTask.Result == null && localTask.Result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("modelDownloaderLoadFailed", "Failed to load model downloader."));
                return;
            }

            BuildContent(featuredTask.Result, searchTask.Result, tasksTask.Result, localTask.Result, settingsTask.Result);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent(
        JsonElement? featured,
        JsonElement? searchResults,
        JsonElement? tasks,
        JsonElement? local,
        JsonElement? settings)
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
        var syncBtn = new AppBarButton { Label = L10n.T("commonSync", "Sync featured"), Icon = new FontIcon { Glyph = "\uE895" } };
        syncBtn.Click += async (_, _) =>
        {
            if (!await WindowsBridge.SyncModelDownloaderFeaturedAsync())
                _errorToast.Show(L10n.T("modelDownloaderSyncFailed", "Failed to sync featured models."));
            else await LoadAsync(showLoading: false);
        };
        var refreshBtn = new AppBarButton { Label = L10n.T("commonRefresh", "Refresh"), Icon = new FontIcon { Glyph = "\uE72C" } };
        refreshBtn.Click += async (_, _) => await LoadAsync(showLoading: true);
        bar.PrimaryCommands.Add(syncBtn);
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
        pivot.Items.Add(new PivotItem { Header = L10n.T("modelDownloaderFeatured", "Featured"), Tag = "featured", Content = BuildFeaturedPanel(featured) });
        pivot.Items.Add(new PivotItem { Header = L10n.T("modelDownloaderMarket", "Search"), Tag = "search", Content = BuildSearchPanel(searchResults) });
        pivot.Items.Add(new PivotItem { Header = L10n.T("modelDownloaderTasks", "Tasks"), Tag = "tasks", Content = BuildTasksPanel(tasks) });
        pivot.Items.Add(new PivotItem { Header = L10n.T("modelDownloaderLocal", "Local"), Tag = "local", Content = BuildLocalPanel(local) });
        pivot.Items.Add(new PivotItem { Header = L10n.T("navSettings", "Settings"), Tag = "settings", Content = BuildSettingsPanel(settings) });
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

    private FrameworkElement BuildFeaturedPanel(JsonElement? res)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!TryGetItems(res, out var items) || items.GetArrayLength() == 0)
        {
            panel.Children.Add(SecondaryText(L10n.T("commonEmpty", "No data available")));
            return panel;
        }
        foreach (var model in items.EnumerateArray())
        {
            var repoId = TryGetString(model, "preferredRepoID");
            var source = TryGetString(model, "preferredSource");
            var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            var head = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            head.Children.Add(new TextBlock { Text = repoId, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            head.Children.Add(DesignTokensHelper.CreateStatusBadge(TryGetString(model, "family"), "info", showDot: false));
            info.Children.Add(head);
            info.Children.Add(SecondaryText($"{TryGetString(model, "architecture")} · {TryGetString(model, "weightGB")} GB · {TryGetString(model, "description")}"));
            Grid.SetColumn(info, 0);
            row.Children.Add(info);

            var downloadBtn = new Button { Content = L10n.T("commonDownload", "Download"), VerticalAlignment = VerticalAlignment.Center };
            downloadBtn.Click += async (_, _) =>
            {
                var err = await WindowsBridge.DownloadModelAsync(repoId, string.IsNullOrEmpty(source) ? "hf" : source);
                if (err != null) _errorToast.Show(err);
                else { _activeTab = "tasks"; await LoadAsync(showLoading: false); }
            };
            Grid.SetColumn(downloadBtn, 1);
            row.Children.Add(downloadBtn);
            panel.Children.Add(WrapRow(row));
        }
        return panel;
    }

    private FrameworkElement BuildSearchPanel(JsonElement? searchResults)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        var bar = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        bar.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        bar.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        bar.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

        var sourceCombo = new ComboBox { ItemsSource = new[] { "hf", "modelScope" }, SelectedItem = _searchSource };
        var queryBox = new TextBox { PlaceholderText = L10n.T("modelDownloaderSearchHint", "Search models..."), Text = _searchQuery };
        var searchBtn = new Button { Content = L10n.T("commonSearch", "Search") };
        searchBtn.Click += async (_, _) =>
        {
            _searchSource = sourceCombo.SelectedItem as string ?? "hf";
            _searchQuery = queryBox.Text.Trim();
            _activeTab = "search";
            await LoadAsync(showLoading: false);
        };
        Grid.SetColumn(sourceCombo, 0);
        Grid.SetColumn(queryBox, 1);
        Grid.SetColumn(searchBtn, 2);
        bar.Children.Add(sourceCombo);
        bar.Children.Add(queryBox);
        bar.Children.Add(searchBtn);
        panel.Children.Add(bar);

        if (TryGetItems(searchResults, out var items) && items.GetArrayLength() > 0)
        {
            foreach (var item in items.EnumerateArray())
            {
                var repoId = TryGetString(item, "repoID");
                var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
                info.Children.Add(new TextBlock { Text = repoId, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
                info.Children.Add(SecondaryText($"{TryGetString(item, "sizeFormatted")} · ↓ {TryGetLong(item, "downloads")} · ♥ {TryGetLong(item, "likes")}"));
                Grid.SetColumn(info, 0);
                row.Children.Add(info);
                var dlBtn = new Button { Content = L10n.T("commonDownload", "Download"), VerticalAlignment = VerticalAlignment.Center };
                dlBtn.Click += async (_, _) =>
                {
                    var err = await WindowsBridge.DownloadModelAsync(repoId, _searchSource);
                    if (err != null) _errorToast.Show(err);
                    else { _activeTab = "tasks"; await LoadAsync(showLoading: false); }
                };
                Grid.SetColumn(dlBtn, 1);
                row.Children.Add(dlBtn);
                panel.Children.Add(WrapRow(row));
            }
        }
        return panel;
    }

    private FrameworkElement BuildTasksPanel(JsonElement? res)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!TryGetItems(res, out var items) || items.GetArrayLength() == 0)
        {
            panel.Children.Add(SecondaryText(L10n.T("modelDownloaderNoTasks", "No download tasks.")));
            return panel;
        }
        foreach (var task in items.EnumerateArray())
        {
            var id = TryGetLong(task, "id");
            var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            var head = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            head.Children.Add(new TextBlock { Text = TryGetString(task, "modelName"), FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            head.Children.Add(DesignTokensHelper.CreateStatusBadge(TryGetString(task, "status"), TryGetString(task, "statusTone")));
            info.Children.Add(head);
            var ratio = task.TryGetProperty("progressRatio", out var pr) && pr.ValueKind == JsonValueKind.Number ? pr.GetDouble() : 0;
            info.Children.Add(new ProgressBar { Minimum = 0, Maximum = 1, Value = ratio, Height = 6 });
            var errMsg = TryGetString(task, "errorMessage");
            if (!string.IsNullOrEmpty(errMsg)) info.Children.Add(DesignTokensHelper.CreateInlineErrorText(errMsg));
            Grid.SetColumn(info, 0);
            row.Children.Add(info);

            var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs, VerticalAlignment = VerticalAlignment.Center };
            if (TryGetBool(task, "canCancel"))
            {
                var cancelBtn = new Button { Content = L10n.T("commonCancel", "Cancel") };
                cancelBtn.Click += async (_, _) => { await WindowsBridge.CancelModelTaskAsync(id); await LoadAsync(showLoading: false); };
                actions.Children.Add(cancelBtn);
            }
            if (TryGetBool(task, "canRetry"))
            {
                var retryBtn = new Button { Content = L10n.T("commonRetry", "Retry") };
                retryBtn.Click += async (_, _) => { await WindowsBridge.RetryModelTaskAsync(id); await LoadAsync(showLoading: false); };
                actions.Children.Add(retryBtn);
            }
            if (TryGetBool(task, "canRemoveRecord"))
            {
                var removeBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Remove"));
                removeBtn.Click += async (_, _) => { await WindowsBridge.RemoveModelTaskAsync(id); await LoadAsync(showLoading: false); };
                actions.Children.Add(removeBtn);
            }
            Grid.SetColumn(actions, 1);
            row.Children.Add(actions);
            panel.Children.Add(WrapRow(row));
        }
        return panel;
    }

    private FrameworkElement BuildLocalPanel(JsonElement? res)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!TryGetItems(res, out var items) || items.GetArrayLength() == 0)
        {
            panel.Children.Add(SecondaryText(L10n.T("modelDownloaderNoLocal", "No local models.")));
            return panel;
        }
        foreach (var model in items.EnumerateArray())
        {
            var name = TryGetString(model, "name");
            var downloadType = TryGetString(model, "downloadType");
            var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            info.Children.Add(new TextBlock { Text = name, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            info.Children.Add(SecondaryText($"{TryGetString(model, "sizeFormatted")} · {TryGetString(model, "path")}"));
            Grid.SetColumn(info, 0);
            row.Children.Add(info);
            var delBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
            delBtn.Click += async (_, _) =>
            {
                if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("commonDelete", "Delete"),
                    $"{L10n.T("commonDelete", "Delete")}: {name}?",
                    L10n.T("commonDelete", "Delete"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
                    return;
                if (!await WindowsBridge.DeleteLocalModelAsync(name, downloadType, withFile: true))
                    _errorToast.Show(L10n.T("modelDownloaderDeleteFailed", "Failed to delete local model."));
                else await LoadAsync(showLoading: false);
            };
            Grid.SetColumn(delBtn, 1);
            row.Children.Add(delBtn);
            panel.Children.Add(WrapRow(row));
        }
        return panel;
    }

    private FrameworkElement BuildSettingsPanel(JsonElement? settings)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        var modelDirBox = new TextBox { Header = "Model directory", Text = settings.HasValue ? TryGetString(settings.Value, "modelDir") : "" };
        var hfEndpointBox = new TextBox { Header = "HuggingFace endpoint", Text = settings.HasValue ? TryGetString(settings.Value, "hfEndpoint") : "" };
        var msEndpointBox = new TextBox { Header = "ModelScope endpoint", Text = settings.HasValue ? TryGetString(settings.Value, "modelScopeEndpoint") : "" };
        var syncToggle = new ToggleSwitch
        {
            Header = "Auto sync featured models",
            IsOn = settings.HasValue && TryGetBool(settings.Value, "featuredSyncEnabled"),
        };
        var saveBtn = new Button
        {
            Content = L10n.T("commonSave", "Save"),
            Style = (Style)Application.Current.Resources["AccentButtonStyle"],
        };
        saveBtn.Click += async (_, _) =>
        {
            var err = await WindowsBridge.UpdateModelDownloaderSettingsAsync(
                modelDirBox.Text.Trim(), syncToggle.IsOn, hfEndpointBox.Text.Trim(),
                settings.HasValue ? TryGetString(settings.Value, "hfToken") : "",
                msEndpointBox.Text.Trim(),
                settings.HasValue ? TryGetString(settings.Value, "modelScopeToken") : "");
            if (err != null) _errorToast.Show(err);
        };
        panel.Children.Add(modelDirBox);
        panel.Children.Add(hfEndpointBox);
        panel.Children.Add(msEndpointBox);
        panel.Children.Add(syncToggle);
        panel.Children.Add(saveBtn);
        return panel;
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

    private static TextBlock SecondaryText(string text) => new()
    {
        Text = text,
        FontSize = DesignTokensHelper.FontCaption,
        Foreground = DesignTokensHelper.SecondaryTextBrush,
        TextWrapping = TextWrapping.Wrap,
    };

    private static bool TryGetItems(JsonElement? el, out JsonElement items)
    {
        if (el.HasValue && el.Value.ValueKind == JsonValueKind.Object &&
            el.Value.TryGetProperty("items", out items) && items.ValueKind == JsonValueKind.Array)
            return true;
        items = default;
        return false;
    }

    private static string TryGetString(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p)
            ? p.ValueKind == JsonValueKind.String ? (p.GetString() ?? "") : p.GetRawText()
            : "";

    private static bool TryGetBool(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.True;

    private static long TryGetLong(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.Number && p.TryGetInt64(out var v) ? v : 0;
}
