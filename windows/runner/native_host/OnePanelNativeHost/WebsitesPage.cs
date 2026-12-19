using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text.Json;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Windows.UI;

namespace OnePanelNativeHost;

/// <summary>
/// Native Websites module page.
/// Mirrors upstream 1Panel website list semantics (create with deployment
/// defaults, domain, status toggle, delete with confirmation).
/// </summary>
public sealed class WebsitesPage : ModulePageBase
{
    private readonly List<WebsiteEntry> _websites = new();
    private readonly HashSet<int> _selectedIds = new();
    private bool _favoritesOnly;
    private bool _sortDirty;
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;

    public WebsitesPage()
    {
        PageTitle = "Websites";
    }

    protected override async void OnPageShown()
    {
        await RefreshAsync();
    }

    protected override async void OnRefreshClicked()
    {
        await RefreshAsync();
    }

    private async System.Threading.Tasks.Task RefreshAsync()
    {
        await LoadWebsitesAsync(showLoadingState: true);
    }

    /// <summary>
    /// Loads the website list through the Dart business core.
    /// With <paramref name="showLoadingState"/> the page swaps to the loading
    /// spinner; otherwise the current content stays visible (silent refresh
    /// after row operations) and failures surface via the error toast.
    /// </summary>
    private async System.Threading.Tasks.Task LoadWebsitesAsync(bool showLoadingState)
    {
        if (_isBusy) return;
        _isBusy = true;

        try
        {
            if (showLoadingState) SetState(PageState.Loading);

            var result = await WindowsBridge.GetWebsitesAsync();
            if (result == null)
            {
                // Bridge failure: full error state on initial load, toast on refresh.
                if (showLoadingState)
                {
                    SetState(PageState.Error);
                }
                else
                {
                    _errorToast.Show(L10n.T("hostWebsitesRefreshFailed", "Failed to refresh websites."));
                }
                return;
            }

            var websites = ParseWebsites(result.Value);
            if (websites.Count == 0)
            {
                // Empty server: expose the create entry on the Empty panel.
                // SetState(PageState.Content) below collapses the whole Empty
                // panel when data exists, so the action never shows alongside
                // the list and needs no explicit teardown.
                SetEmptyPrimaryAction(L10n.T("websitesLifecycleCreateTitle", "Add website"), OnEmptyAddWebsiteClicked);
                SetState(PageState.Empty);
                return;
            }

            _websites.Clear();
            _websites.AddRange(websites);
            _sortDirty = false;
            _selectedIds.RemoveWhere(id => !_websites.Any(w => (int)w.Id == id));
            BuildContent(_websites);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private List<WebsiteEntry> ParseWebsites(JsonElement json)
    {
        var websites = new List<WebsiteEntry>();

        if (json.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in json.EnumerateArray())
            {
                websites.Add(new WebsiteEntry
                {
                    Id = TryGetInt64(item, "id"),
                    Domain = TryGetString(item, "primaryDomain") ?? L10n.T("systemSettingsUnknown", "Unknown"),
                    Status = TryGetString(item, "status") ?? "",
                    Remark = TryGetString(item, "remark") ?? "",
                    CreatedAt = TryGetString(item, "createdAt") ?? "",
                    Favorite = item.TryGetProperty("favorite", out var fav) && fav.ValueKind == JsonValueKind.True,
                    Type = TryGetString(item, "type") ?? "",
                });
            }
        }

        return websites;
    }

    private void BuildContent(List<WebsiteEntry> websites)
    {
        // Root layout: CommandBar on top, scrollable list below (relative rows).
        var root = new Grid();
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });

        var addButton = new AppBarButton
        {
            Icon = new FontIcon { Glyph = "\uE710" },
            Label = L10n.T("websitesLifecycleCreateTitle", "Add website"),
        };
        addButton.Click += (s, e) => _ = ShowAddWebsiteDialogAsync();

        var refreshButton = new AppBarButton
        {
            Icon = new FontIcon { Glyph = "\uE72C" },
            Label = L10n.T("commonRefresh", "Refresh"),
        };
        refreshButton.Click += async (s, e) => await LoadWebsitesAsync(showLoadingState: true);

        var favFilterButton = new AppBarToggleButton
        {
            Icon = new FontIcon { Glyph = _favoritesOnly ? "\uE735" : "\uE734" },
            Label = L10n.T("websitesFavoritesOnly", "Favorites"),
            IsChecked = _favoritesOnly,
        };
        favFilterButton.Click += (_, _) =>
        {
            _favoritesOnly = favFilterButton.IsChecked == true;
            BuildContent(_websites);
        };

        var saveSortButton = new AppBarButton
        {
            Icon = new FontIcon { Glyph = "\uE74E" },
            Label = L10n.T("websitesSaveSort", "Save order"),
            IsEnabled = _sortDirty && _websites.Count > 1,
        };
        saveSortButton.Click += async (_, _) => await SaveWebsiteSortAsync();

        var batchPhpButton = new AppBarButton
        {
            Icon = new FontIcon { Glyph = "\uE943" },
            Label = _selectedIds.Count > 0
                ? $"{L10n.T("websitesBatchPhp", "Batch PHP")} ({_selectedIds.Count})"
                : L10n.T("websitesBatchPhp", "Batch PHP"),
            IsEnabled = _selectedIds.Count > 0,
        };
        batchPhpButton.Click += async (_, _) => await ShowBatchPhpDialogAsync();

        var dnsButton = new AppBarButton
        {
            Icon = new FontIcon { Glyph = "\uE968" },
            Label = L10n.T("websiteDnsRecordsTitle", "DNS Records"),
        };
        dnsButton.Click += (_, _) => (App.MainWindow as MainWindow)?.OpenWebsiteDnsRecords();

        var commandBar = new CommandBar
        {
            DefaultLabelPosition = CommandBarDefaultLabelPosition.Right,
            Margin = new Thickness(4, 0, 4, 0),
        };
        commandBar.PrimaryCommands.Add(addButton);
        commandBar.PrimaryCommands.Add(favFilterButton);
        commandBar.PrimaryCommands.Add(saveSortButton);
        commandBar.PrimaryCommands.Add(batchPhpButton);
        commandBar.PrimaryCommands.Add(dnsButton);
        commandBar.PrimaryCommands.Add(refreshButton);
        Grid.SetRow(commandBar, 0);
        root.Children.Add(commandBar);

        var scrollViewer = new ScrollViewer
        {
            HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled,
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            Padding = new Thickness(0, 0, 0, 8),
        };
        Grid.SetRow(scrollViewer, 1);

        var list = new ListView
        {
            SelectionMode = ListViewSelectionMode.None,
            Margin = new Thickness(8, 0, 8, 0),
            IsItemClickEnabled = false,
        };

        var visible = _favoritesOnly ? websites.Where(w => w.Favorite).ToList() : websites;
        foreach (var website in visible)
        {
            list.Items.Add(CreateWebsiteItem(website));
        }

        scrollViewer.Content = list;
        root.Children.Add(scrollViewer);

        // Failure toast floats above the list, bottom-aligned (kept in the
        // visual tree so Show() actually renders).
        _errorToast.VerticalAlignment = VerticalAlignment.Bottom;
        Grid.SetRow(_errorToast, 1);
        AttachToast(root, _errorToast);

        ModuleContentPresenter.Content = root;
    }

    private FrameworkElement CreateWebsiteItem(WebsiteEntry website)
    {
        var grid = new Grid
        {
            Padding = new Thickness(16, 10, 16, 10),
            Tag = website,
        };

        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

        var selectBox = new CheckBox
        {
            MinWidth = 28,
            IsChecked = _selectedIds.Contains((int)website.Id),
            VerticalAlignment = VerticalAlignment.Center,
            Margin = new Thickness(0, 0, 4, 0),
        };
        selectBox.Checked += (_, _) =>
        {
            _selectedIds.Add((int)website.Id);
            BuildContent(_websites);
        };
        selectBox.Unchecked += (_, _) =>
        {
            _selectedIds.Remove((int)website.Id);
            BuildContent(_websites);
        };
        Grid.SetColumn(selectBox, 0);
        grid.Children.Add(selectBox);

        var favButton = new Button
        {
            Content = new FontIcon
            {
                Glyph = website.Favorite ? "\uE735" : "\uE734",
                FontSize = 14,
                Foreground = website.Favorite
                    ? DesignTokensHelper.WarningBrush
                    : DesignTokensHelper.SecondaryTextBrush,
            },
            Padding = new Thickness(6, 4, 6, 4),
            VerticalAlignment = VerticalAlignment.Center,
            Margin = new Thickness(0, 0, 6, 0),
        };
        ToolTipService.SetToolTip(favButton, website.Favorite
            ? L10n.T("websitesUnfavorite", "Remove favorite")
            : L10n.T("websitesFavorite", "Add to favorites"));
        favButton.Click += async (_, _) => await ToggleFavoriteAsync(website);
        Grid.SetColumn(favButton, 1);
        grid.Children.Add(favButton);

        // Status badge: Running = success green, Stopped = neutral, others = caution.
        var badge = CreateStatusBadge(website.Status);
        Grid.SetColumn(badge, 2);
        grid.Children.Add(badge);

        // Domain (primary) + optional remark (secondary, omitted when empty).
        var infoPanel = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = 2,
            VerticalAlignment = VerticalAlignment.Center,
            Margin = new Thickness(12, 0, 0, 0),
        };
        infoPanel.Children.Add(new TextBlock
        {
            Text = website.Domain,
            FontSize = 14,
            FontWeight = Microsoft.UI.Text.FontWeights.SemiBold,
            TextTrimming = TextTrimming.CharacterEllipsis,
            TextWrapping = TextWrapping.NoWrap,
        });
        if (!string.IsNullOrWhiteSpace(website.Remark))
        {
            infoPanel.Children.Add(new TextBlock
            {
                Text = website.Remark,
                FontSize = 12,
                Foreground = TryGetThemeBrush("TextFillColorSecondaryBrush", Microsoft.UI.Colors.Gray),
                TextTrimming = TextTrimming.CharacterEllipsis,
                TextWrapping = TextWrapping.NoWrap,
            });
        }
        Grid.SetColumn(infoPanel, 3);
        grid.Children.Add(infoPanel);

        // Creation date-time (right aligned, secondary color).
        var createdText = FormatDateString(website.CreatedAt);
        if (!string.IsNullOrEmpty(createdText))
        {
            var createdBlock = new TextBlock
            {
                Text = createdText,
                FontSize = 12,
                VerticalAlignment = VerticalAlignment.Center,
                HorizontalAlignment = HorizontalAlignment.Right,
                Foreground = TryGetThemeBrush("TextFillColorSecondaryBrush", Microsoft.UI.Colors.Gray),
                Margin = new Thickness(16, 0, 0, 0),
                MinWidth = 120,
            };
            Grid.SetColumn(createdBlock, 4);
            grid.Children.Add(createdBlock);
        }

        // Row actions: sort up/down + config entry + start/stop toggle + delete.
        var actions = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = 6,
            VerticalAlignment = VerticalAlignment.Center,
            Margin = new Thickness(16, 0, 0, 0),
        };

        var idx = _websites.IndexOf(website);
        var upButton = new Button
        {
            Content = new FontIcon { Glyph = "\uE70E", FontSize = 12 },
            Padding = new Thickness(6, 4, 6, 4),
            IsEnabled = !_favoritesOnly && idx > 0,
        };
        ToolTipService.SetToolTip(upButton, L10n.T("commonMoveUp", "Move up"));
        upButton.Click += (_, _) => MoveWebsite(website, -1);
        actions.Children.Add(upButton);

        var downButton = new Button
        {
            Content = new FontIcon { Glyph = "\uE70D", FontSize = 12 },
            Padding = new Thickness(6, 4, 6, 4),
            IsEnabled = !_favoritesOnly && idx >= 0 && idx < _websites.Count - 1,
        };
        ToolTipService.SetToolTip(downButton, L10n.T("commonMoveDown", "Move down"));
        downButton.Click += (_, _) => MoveWebsite(website, 1);
        actions.Children.Add(downButton);

        // B1 网站配置中心入口：打开该网站的配置子页面（HTTPS/域名等 Tab）。
        var configContent = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = 6,
        };
        configContent.Children.Add(new FontIcon { Glyph = "\uE713", FontSize = 14 });
        configContent.Children.Add(new TextBlock
        {
            Text = L10n.T("hostWebsitesConfig", "Config"),
            FontSize = 13,
            VerticalAlignment = VerticalAlignment.Center,
        });
        var configButton = new Button
        {
            Content = configContent,
            Padding = new Thickness(10, 4, 10, 4),
            VerticalAlignment = VerticalAlignment.Center,
        };
        ToolTipService.SetToolTip(configButton, L10n.T("hostWebsitesConfigHint", "Website configuration"));
        configButton.Click += (s, e) =>
            (App.MainWindow as MainWindow)?.OpenWebsiteConfig((int)website.Id, website.Domain);
        actions.Children.Add(configButton);

        var isRunning = IsRunning(website.Status);
        var toggleButton = new Button
        {
            Content = isRunning ? L10n.T("websitesActionStop", "Stop") : L10n.T("websitesActionStart", "Start"),
            MinWidth = 68,
            VerticalAlignment = VerticalAlignment.Center,
        };
        ToolTipService.SetToolTip(toggleButton, isRunning ? L10n.T("hostWebsitesStopWebsite", "Stop website") : L10n.T("hostWebsitesStartWebsite", "Start website"));
        toggleButton.Click += async (s, e) => await ToggleWebsiteAsync(website);
        actions.Children.Add(toggleButton);

        var deleteButton = new Button
        {
            Content = new FontIcon { Glyph = "\uE74D", FontSize = 14 },
            Padding = new Thickness(8, 4, 8, 4),
            VerticalAlignment = VerticalAlignment.Center,
        };
        ToolTipService.SetToolTip(deleteButton, L10n.T("websitesDeleteTitle", "Delete website"));
        deleteButton.Click += async (s, e) => await DeleteWebsiteAsync(website);
        actions.Children.Add(deleteButton);

        Grid.SetColumn(actions, 5);
        grid.Children.Add(actions);

        return grid;
    }

    private Border CreateStatusBadge(string status)
    {
        bool running = IsRunning(status);
        bool stopped = string.Equals(status, "Stopped", StringComparison.OrdinalIgnoreCase);

        // Theme-aware accents with hardcoded fallbacks for missing resources.
        var accentBrush = running
            ? TryGetThemeBrush("SystemFillColorSuccessBrush", Microsoft.UI.Colors.Green)
            : stopped
                ? TryGetThemeBrush("SystemFillColorNeutralBrush", Microsoft.UI.Colors.Gray)
                : TryGetThemeBrush("SystemFillColorCautionBrush", Microsoft.UI.Colors.DarkOrange);
        var accentColor = GetBrushColor(accentBrush, Microsoft.UI.Colors.Gray);

        var badgeText = new TextBlock
        {
            Text = string.IsNullOrEmpty(status) ? L10n.T("systemSettingsUnknown", "Unknown") : status,
            FontSize = 12,
            Foreground = accentBrush,
            VerticalAlignment = VerticalAlignment.Center,
        };

        var dot = new Microsoft.UI.Xaml.Shapes.Ellipse
        {
            Width = 8,
            Height = 8,
            Fill = accentBrush,
            VerticalAlignment = VerticalAlignment.Center,
        };

        var badgeContent = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = 6,
        };
        badgeContent.Children.Add(dot);
        badgeContent.Children.Add(badgeText);

        // Translucent tint keeps the pill readable over Mica/LayerFill.
        return new Border
        {
            CornerRadius = new CornerRadius(10),
            Padding = new Thickness(10, 3, 10, 3),
            Background = new SolidColorBrush(Microsoft.UI.ColorHelper.FromArgb(26, accentColor.R, accentColor.G, accentColor.B)),
            VerticalAlignment = VerticalAlignment.Center,
            Child = badgeContent,
        };
    }

    private async System.Threading.Tasks.Task ToggleWebsiteAsync(WebsiteEntry website)
    {
        if (_isBusy) return;
        _isBusy = true;

        try
        {
            var running = IsRunning(website.Status);
            // Bridge semantics: Running -> stop, anything else -> start.
            var success = await WindowsBridge.ToggleWebsiteStatusAsync(website.Id, website.Status);
            if (success)
            {
                await LoadWebsitesAsync(showLoadingState: false);
            }
            else
            {
                _errorToast.Show($"Failed to {(running ? "stop" : "start")} \"{website.Domain}\".");
            }
        }
        finally
        {
            _isBusy = false;
        }
    }

    private async System.Threading.Tasks.Task DeleteWebsiteAsync(WebsiteEntry website)
    {
        if (_isBusy) return;

        // Destructive confirmation; the message carries the domain, matching
        // the upstream delete dialog that names the primary domain.
        var confirmed = await ConfirmDialog.ShowAsync(
            XamlRoot,
            L10n.T("websitesDeleteTitle", "Delete Website"),
            $"Are you sure you want to delete website \"{website.Domain}\"?\nThis action cannot be undone.",
            L10n.T("commonDelete", "Delete"),
            L10n.T("commonCancel", "Cancel"),
            isDestructive: true);

        if (!confirmed) return;

        _isBusy = true;
        try
        {
            var success = await WindowsBridge.DeleteWebsiteAsync(website.Id);
            if (success)
            {
                await LoadWebsitesAsync(showLoadingState: false);
            }
            else
            {
                _errorToast.Show($"Failed to delete \"{website.Domain}\".");
            }
        }
        finally
        {
            _isBusy = false;
        }
    }

    /// <summary>
    /// Guarded create entry for the CommandBar button: ignored while a
    /// refresh or row operation is already in flight.
    /// </summary>
    private async System.Threading.Tasks.Task ShowAddWebsiteDialogAsync()
    {
        if (_isBusy) return;
        await ShowAddWebsiteDialogCoreAsync();
    }

    /// <summary>
    /// Empty-state primary action ("Add website" on the Empty panel).
    /// Deliberately a named method rather than a lambda: ModulePageBase
    /// removes and re-adds the handler on every SetEmptyPrimaryAction call,
    /// and method-group delegate equality keeps that idempotent instead of
    /// stacking subscriptions.
    /// </summary>
    private void OnEmptyAddWebsiteClicked(object sender, RoutedEventArgs e)
    {
        // ModulePageBase wires its own default refresh Click on the empty
        // primary button; that refresh flips _isBusy to true before this
        // handler runs, so route around the guarded entry or the dialog
        // would never open. The stray reload settles back into the Empty
        // state behind the modal dialog and is harmless.
        _ = ShowAddWebsiteDialogCoreAsync();
    }

    /// <summary>
    /// Add-website form dialog with inline validation, matching the upstream
    /// create-site form (primary domain required, port defaults to 80, alias
    /// auto-derived Dart-side when empty, deployment type fixed).
    /// _isBusy is held across the whole dialog lifetime so the CommandBar
    /// button cannot open a second dialog and row operations stay blocked.
    /// The dialog stays open while the bridge call runs and only closes on
    /// success; on failure the toast shows and the form stays editable.
    /// </summary>
    private async System.Threading.Tasks.Task ShowAddWebsiteDialogCoreAsync()
    {
        _isBusy = true;

        try
        {
            var domainBox = new TextBox { Header = L10n.T("websitesPrimaryDomainLabel", "Primary domain"), PlaceholderText = L10n.T("hostWebsitesPrimaryDomainHint", "e.g. example.com") };
            var aliasBox = new TextBox { Header = L10n.T("websitesAliasLabel", "Alias"), PlaceholderText = L10n.T("hostWebsitesAliasHint", "Auto-derived from domain if empty") };
            var portBox = new TextBox { Header = L10n.T("websitesDomainPortLabel", "Port"), Text = "80" };
            var remarkBox = new TextBox { Header = L10n.T("websitesRemarkLabel", "Remark"), PlaceholderText = L10n.T("hostCommonOptional", "Optional") };

            var errorText = new TextBlock
            {
                FontSize = 12,
                TextWrapping = TextWrapping.Wrap,
                Foreground = TryGetThemeBrush("SystemFillColorCriticalBrush", Microsoft.UI.Colors.Red),
                Visibility = Visibility.Collapsed,
            };

            // Any edit clears the pending inline validation error.
            void ClearError() => SetFormError(errorText, null);
            domainBox.TextChanged += (s, e) => ClearError();
            aliasBox.TextChanged += (s, e) => ClearError();
            portBox.TextChanged += (s, e) => ClearError();
            remarkBox.TextChanged += (s, e) => ClearError();

            var form = new StackPanel { Orientation = Orientation.Vertical, Spacing = 12 };
            form.Children.Add(domainBox);
            form.Children.Add(aliasBox);
            form.Children.Add(portBox);
            form.Children.Add(remarkBox);
            form.Children.Add(errorText);

            var dialog = new ContentDialog
            {
                Title = L10n.T("websitesLifecycleCreateTitle", "Add website"),
                Content = form,
                PrimaryButtonText = L10n.T("commonAdd", "Add"),
                CloseButtonText = L10n.T("commonCancel", "Cancel"),
                DefaultButton = ContentDialogButton.Primary,
                XamlRoot = XamlRoot,
            };

            bool submitting = false;
            bool createSucceeded = false;

            async System.Threading.Tasks.Task SubmitCreateAsync()
            {
                // Validation already guaranteed a numeric 1-65535 port.
                var failure = await WindowsBridge.CreateWebsiteAsync(
                    domainBox.Text.Trim(),
                    aliasBox.Text.Trim(),
                    long.Parse(portBox.Text.Trim(), CultureInfo.InvariantCulture),
                    string.IsNullOrWhiteSpace(remarkBox.Text) ? null : remarkBox.Text.Trim());
                if (failure == null)
                {
                    createSucceeded = true;
                    dialog.Hide(); // Closing lets this programmatic close pass.
                }
                else
                {
                    submitting = false;
                    _errorToast.Show(L10n.T("hostWebsitesAddFailed", "Failed to add website."));
                    // Surface the real server error (e.g. OpenResty not installed)
                    // instead of a generic message.
                    SetFormError(errorText, failure);
                }
            }

            dialog.Closing += (s, args) =>
            {
                // Programmatic close after a successful create passes through.
                if (createSucceeded) return;

                // Swallow every close attempt while the bridge call is in
                // flight so the dialog cannot outlive the submit result.
                if (submitting)
                {
                    args.Cancel = true;
                    return;
                }

                if (args.Result != ContentDialogResult.Primary) return;

                // Inline validation: on invalid input cancel the close so the
                // dialog stays open and the error shows next to the fields.
                var error = ValidateCreateWebsiteInput(domainBox.Text, portBox.Text);
                if (error != null)
                {
                    args.Cancel = true;
                    SetFormError(errorText, error);
                    return;
                }

                // Keep the dialog open during submission; close only on success.
                args.Cancel = true;
                submitting = true;
                _ = SubmitCreateAsync();
            };

            await dialog.ShowAsync();
            if (!createSucceeded) return;

            // The dialog is closed; release the dialog-lifetime guard so the
            // _isBusy-guarded silent refresh below can actually run.
            _isBusy = false;
            await LoadWebsitesAsync(showLoadingState: false);
        }
        finally
        {
            _isBusy = false;
        }
    }

    /// <summary>Returns the first create-website validation error, or null when the input is valid.</summary>
    private static string? ValidateCreateWebsiteInput(string domain, string port)
    {
        if (string.IsNullOrWhiteSpace(domain)) return L10n.T("websitesValidationPrimaryDomainRequired", "Primary domain is required.");

        var trimmedPort = port.Trim();
        if (trimmedPort.Length == 0) return L10n.T("firewallPortRequired", "Port is required.");
        foreach (var ch in trimmedPort)
        {
            if (!char.IsDigit(ch)) return L10n.T("hostCommonPortNumeric", "Port must be a number.");
        }
        if (!long.TryParse(trimmedPort, out var value) || value < 1 || value > 65535)
        {
            return L10n.T("websitesDomainValidationPort", "Port must be between 1 and 65535.");
        }
        return null;
    }

    private static void SetFormError(TextBlock target, string? message)
    {
        if (string.IsNullOrEmpty(message))
        {
            target.Text = string.Empty;
            target.Visibility = Visibility.Collapsed;
        }
        else
        {
            target.Text = message;
            target.Visibility = Visibility.Visible;
        }
    }

    private static bool IsRunning(string status)
        => string.Equals(status, "Running", StringComparison.OrdinalIgnoreCase);

    private static Brush TryGetThemeBrush(string key, Color fallback)
    {
        if (Application.Current.Resources.TryGetValue(key, out var value) && value is Brush brush)
        {
            return brush;
        }
        return new SolidColorBrush(fallback);
    }

    private static Color GetBrushColor(Brush brush, Color fallback)
        => brush is SolidColorBrush solid ? solid.Color : fallback;

    /// <summary>
    /// Formats an ISO-style date string for display; falls back to the raw
    /// value when unparsable (handles Go-style 9-digit fractional seconds).
    /// </summary>
    private static string FormatDateString(string raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return "";

        if (DateTimeOffset.TryParse(raw, CultureInfo.InvariantCulture, DateTimeStyles.None, out var parsed))
        {
            return parsed.ToLocalTime().ToString("yyyy-MM-dd HH:mm", CultureInfo.InvariantCulture);
        }

        // Normalize ".123456789Z" fractional precision before retrying.
        var dotIndex = raw.IndexOf('.');
        if (dotIndex > 0)
        {
            var end = dotIndex + 1;
            while (end < raw.Length && char.IsDigit(raw[end])) end++;
            var normalized = raw[..dotIndex] + raw[end..];
            if (DateTimeOffset.TryParse(normalized, CultureInfo.InvariantCulture, DateTimeStyles.None, out parsed))
            {
                return parsed.ToLocalTime().ToString("yyyy-MM-dd HH:mm", CultureInfo.InvariantCulture);
            }
        }

        return raw;
    }

    private static string? TryGetString(JsonElement element, string property)
    {
        if (element.ValueKind == JsonValueKind.Object &&
            element.TryGetProperty(property, out var prop) &&
            prop.ValueKind == JsonValueKind.String)
        {
            return prop.GetString();
        }
        return null;
    }

    private static long TryGetInt64(JsonElement element, string property)
    {
        if (element.ValueKind == JsonValueKind.Object &&
            element.TryGetProperty(property, out var prop) &&
            prop.ValueKind == JsonValueKind.Number)
        {
            return prop.TryGetInt64(out var value) ? value : (long)prop.GetDouble();
        }
        return 0;
    }

    private async System.Threading.Tasks.Task ToggleFavoriteAsync(WebsiteEntry website)
    {
        var next = !website.Favorite;
        var result = await WindowsBridge.ToggleWebsiteFavoriteAsync((int)website.Id, next);
        var err = WindowsBridge.ErrorTextOf(result);
        if (err != null)
        {
            _errorToast.Show(err);
            return;
        }
        website.Favorite = next;
        BuildContent(_websites);
    }

    private void MoveWebsite(WebsiteEntry website, int delta)
    {
        var index = _websites.IndexOf(website);
        var target = index + delta;
        if (index < 0 || target < 0 || target >= _websites.Count) return;
        _websites.RemoveAt(index);
        _websites.Insert(target, website);
        _sortDirty = true;
        BuildContent(_websites);
    }

    private async System.Threading.Tasks.Task SaveWebsiteSortAsync()
    {
        var ids = _websites.Select(w => (int)w.Id).Where(id => id > 0).ToArray();
        if (ids.Length == 0) return;
        var result = await WindowsBridge.UpdateWebsiteSortAsync(ids);
        var err = WindowsBridge.ErrorTextOf(result);
        if (err != null)
        {
            _errorToast.Show(err);
            return;
        }
        _sortDirty = false;
        BuildContent(_websites);
    }

    private async System.Threading.Tasks.Task ShowBatchPhpDialogAsync()
    {
        if (XamlRoot == null || _selectedIds.Count == 0) return;
        var runtimeOptions = new List<(int Id, string Label)> { (0, "Static / No PHP (runtimeID 0)") };
        var runtimesJson = await WindowsBridge.GetRuntimesAsync();
        if (runtimesJson?.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in runtimesJson.Value.EnumerateArray())
            {
                var type = TryGetString(item, "type") ?? "";
                if (!string.IsNullOrEmpty(type) && !type.Equals("php", StringComparison.OrdinalIgnoreCase)) continue;
                var id = (int)TryGetInt64(item, "id");
                var name = TryGetString(item, "name") ?? $"PHP #{id}";
                var ver = TryGetString(item, "version") ?? "";
                if (id > 0) runtimeOptions.Add((id, string.IsNullOrEmpty(ver) ? name : $"{name} ({ver})"));
            }
        }

        var runtimeCombo = new ComboBox
        {
            Header = L10n.T("websitesSelectPhpRuntime", "Target PHP runtime"),
            HorizontalAlignment = HorizontalAlignment.Stretch,
        };
        foreach (var opt in runtimeOptions) runtimeCombo.Items.Add(opt.Label);
        runtimeCombo.SelectedIndex = 0;

        var createIndexCheck = new CheckBox
        {
            Content = L10n.T("websitesCreateIndexFile", "Create default index file if missing"),
            IsChecked = false,
        };
        var errText = DesignTokensHelper.CreateInlineErrorText();
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm };
        panel.Children.Add(new TextBlock
        {
            Text = $"Selected websites: {_selectedIds.Count}",
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
        });
        panel.Children.Add(runtimeCombo);
        panel.Children.Add(createIndexCheck);
        panel.Children.Add(errText);

        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = L10n.T("websitesBatchPhpTitle", "Batch Switch PHP Version"),
            Content = panel,
            PrimaryButtonText = L10n.T("commonApply", "Apply"),
            CloseButtonText = L10n.T("commonCancel", "Cancel"),
            DefaultButton = ContentDialogButton.Close,
        };

        List<WebsiteBatchPhpResultDto>? batchResults = null;
        dialog.PrimaryButtonClick += async (_, args) =>
        {
            var deferral = args.GetDeferral();
            try
            {
                var idx = runtimeCombo.SelectedIndex;
                var runtimeId = idx >= 0 && idx < runtimeOptions.Count ? runtimeOptions[idx].Id : 0;
                var ids = _selectedIds.ToArray();
                var res = await WindowsBridge.BatchUpdateWebsitePhpVersionAsync(
                    ids, runtimeId, createIndexCheck.IsChecked == true);
                var err = WindowsBridge.ErrorTextOf(res);
                if (err != null)
                {
                    errText.Text = err;
                    errText.Visibility = Visibility.Visible;
                    args.Cancel = true;
                    return;
                }
                if (res != null)
                {
                    batchResults = WindowsBridge.ParseWebsiteBatchPhpResults(res.Value);
                }
            }
            finally
            {
                deferral.Complete();
            }
        };

        if (await dialog.ShowAsync() == ContentDialogResult.Primary)
        {
            if (batchResults != null && batchResults.Any(r => !r.Status.Equals("success", StringComparison.OrdinalIgnoreCase)))
            {
                var failedSummary = string.Join("\n", batchResults
                    .Where(r => !r.Status.Equals("success", StringComparison.OrdinalIgnoreCase))
                    .Select(r => $"{r.Domain}: {r.Message}"));
                _errorToast.Show(failedSummary);
            }
            _selectedIds.Clear();
            await LoadWebsitesAsync(showLoadingState: false);
        }
    }

    private sealed class WebsiteEntry
    {
        public long Id { get; set; }
        public string Domain { get; set; } = "";
        public string Status { get; set; } = "";
        public string Remark { get; set; } = "";
        public string CreatedAt { get; set; } = "";
        public bool Favorite { get; set; }
        public string Type { get; set; } = "";
    }
}
