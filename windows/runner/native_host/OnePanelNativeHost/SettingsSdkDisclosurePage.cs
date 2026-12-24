using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Windows.ApplicationModel.DataTransfer;

namespace OnePanelNativeHost;

/// <summary>设置子视图 — 中国大陆第三方 SDK 披露与自动扫描开源依赖清单。</summary>
public sealed class SettingsSdkDisclosurePage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private readonly List<(string Name, Border Row)> _packageRows = new();
    private List<string> _packages = new();
    private string _searchQuery = string.Empty;
    private bool _isBusy;
    private bool _hasLoaded;
    private Button? _refreshButton;
    private TextBlock? _countCaption;
    private TextBlock? _copyFeedbackText;
    private TextBlock? _emptyStateText;

    public SettingsSdkDisclosurePage()
    {
        PageTitle = L10n.T("settingsMainlandSdkDisclosureTitle", "Mainland China SDK Disclosure");
    }

    protected override async void OnPageShown() => await LoadAsync(refresh: false, showLoading: !_hasLoaded);
    protected override async void OnRefreshClicked() => await LoadAsync(refresh: true, showLoading: !_hasLoaded);

    private async Task LoadAsync(bool refresh, bool showLoading)
    {
        if (_isBusy) return;
        _isBusy = true;
        if (_refreshButton != null) _refreshButton.IsEnabled = false;
        try
        {
            if (showLoading) SetState(PageState.Loading);

            var raw = await WindowsBridge.GetLicensePackagesAsync(refresh);
            if (!raw.HasValue || raw.Value.ValueKind != JsonValueKind.Array)
            {
                if (!_hasLoaded || showLoading)
                {
                    SetState(PageState.Error);
                }
                else
                {
                    _errorToast.Show(L10n.T("commonLoadFailedTitle", "Failed to load"));
                }
                return;
            }

            _packages = ParsePackages(raw.Value);
            _hasLoaded = true;
            BuildContent();
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
            if (_refreshButton != null) _refreshButton.IsEnabled = true;
        }
    }

    private static List<string> ParsePackages(JsonElement array)
    {
        var seen = new HashSet<string>(StringComparer.Ordinal);
        var result = new List<string>();
        foreach (var item in array.EnumerateArray())
        {
            if (item.ValueKind != JsonValueKind.String) continue;
            var name = item.GetString()?.Trim();
            if (string.IsNullOrEmpty(name)) continue;
            if (seen.Add(name))
            {
                result.Add(name);
            }
        }
        result.Sort(StringComparer.OrdinalIgnoreCase);
        return result;
    }

    private void BuildContent()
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
        var backBtn = new Button
        {
            Content = L10n.T("navSettings", "Back to Settings"),
            CornerRadius = new CornerRadius(DesignTokensHelper.ControlCornerRadius),
        };
        backBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateBackToSettings();
        headerRow.Children.Add(backBtn);

        var refreshBtn = new Button
        {
            Content = L10n.T("commonRefresh", "Refresh"),
            CornerRadius = new CornerRadius(DesignTokensHelper.ControlCornerRadius),
        };
        refreshBtn.Click += async (_, _) => await LoadAsync(refresh: true, showLoading: false);
        _refreshButton = refreshBtn;
        headerRow.Children.Add(refreshBtn);
        stack.Children.Add(headerRow);

        var declarationCard = DesignTokensHelper.CreateSectionCard(
            L10n.T("settingsMainlandSdkDisclosureTitle", "Mainland China SDK Disclosure"),
            out var declarationBody,
            moduleBrushKey: "KenPanelModuleSettingsBrush");
        declarationBody.Children.Add(new TextBlock
        {
            Text = L10n.T(
                "settingsMainlandSdkNone",
                "No proprietary SDK dedicated to Mainland China is currently integrated. If introduced, it will be disclosed here."),
            FontSize = DesignTokensHelper.FontBody,
            TextWrapping = TextWrapping.Wrap,
            IsTextSelectionEnabled = true,
        });
        stack.Children.Add(declarationCard);

        _countCaption = new TextBlock
        {
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            VerticalAlignment = VerticalAlignment.Center,
        };

        var packagesCard = DesignTokensHelper.CreateSectionCard(
            L10n.T("settingsMainlandSdkAutoScanTitle", "Auto-scanned Dependency List"),
            out var packagesBody,
            headerAction: _countCaption,
            moduleBrushKey: "KenPanelModuleSettingsBrush");

        var searchBox = new TextBox
        {
            PlaceholderText = L10n.T("commonSearch", "Search"),
            Text = _searchQuery,
            HorizontalAlignment = HorizontalAlignment.Stretch,
        };
        searchBox.TextChanged += OnSearchTextChanged;
        packagesBody.Children.Add(searchBox);

        _copyFeedbackText = new TextBlock
        {
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.GetSemanticTextBrush("info"),
            TextWrapping = TextWrapping.Wrap,
            Visibility = Visibility.Collapsed,
        };
        packagesBody.Children.Add(_copyFeedbackText);

        _emptyStateText = new TextBlock
        {
            FontSize = DesignTokensHelper.FontBody,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            TextWrapping = TextWrapping.Wrap,
            Visibility = Visibility.Collapsed,
        };
        packagesBody.Children.Add(_emptyStateText);

        // 预建依赖行，搜索输入仅切换行可见性，避免每次按键重建可视树并保持输入框焦点。
        _packageRows.Clear();
        var listPanel = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = 0,
        };
        foreach (var packageName in _packages)
        {
            var row = CreatePackageRow(packageName);
            _packageRows.Add((packageName, row));
            listPanel.Children.Add(row);
        }
        packagesBody.Children.Add(listPanel);
        stack.Children.Add(packagesCard);

        ApplyFilter();

        var scrollViewer = new ScrollViewer
        {
            HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled,
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            Content = stack,
        };
        root.Children.Add(scrollViewer);
        _errorToast.VerticalAlignment = VerticalAlignment.Bottom;
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private Border CreatePackageRow(string packageName)
    {
        var rowGrid = new Grid
        {
            ColumnSpacing = DesignTokensHelper.SpacingSm,
        };
        rowGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        rowGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

        var nameText = new TextBlock
        {
            Text = packageName,
            FontFamily = DesignTokensHelper.MonospaceFontFamily,
            FontSize = DesignTokensHelper.FontMono,
            TextWrapping = TextWrapping.Wrap,
            IsTextSelectionEnabled = true,
            VerticalAlignment = VerticalAlignment.Center,
        };
        Grid.SetColumn(nameText, 0);
        rowGrid.Children.Add(nameText);

        var copyBtn = new Button
        {
            Content = L10n.T("commonCopy", "Copy"),
            CornerRadius = new CornerRadius(DesignTokensHelper.ControlCornerRadius),
            Padding = new Thickness(
                DesignTokensHelper.SpacingSm,
                DesignTokensHelper.SpacingXs,
                DesignTokensHelper.SpacingSm,
                DesignTokensHelper.SpacingXs),
            VerticalAlignment = VerticalAlignment.Center,
        };
        copyBtn.Click += (_, _) => CopyPackageName(packageName);
        Grid.SetColumn(copyBtn, 1);
        rowGrid.Children.Add(copyBtn);

        return new Border
        {
            BorderBrush = DesignTokensHelper.CardStrokeBrush,
            BorderThickness = new Thickness(0, 0, 0, 1),
            Padding = new Thickness(0, DesignTokensHelper.SpacingSm, 0, DesignTokensHelper.SpacingSm),
            Child = rowGrid,
        };
    }

    private void OnSearchTextChanged(object sender, TextChangedEventArgs e)
    {
        if (sender is not TextBox box) return;
        _searchQuery = box.Text ?? string.Empty;
        ApplyFilter();
    }

    private void ApplyFilter()
    {
        var query = _searchQuery.Trim();
        var hasQuery = !string.IsNullOrEmpty(query);
        var visibleCount = 0;

        foreach (var (name, row) in _packageRows)
        {
            var isMatch = !hasQuery || name.Contains(query, StringComparison.OrdinalIgnoreCase);
            row.Visibility = isMatch ? Visibility.Visible : Visibility.Collapsed;
            if (isMatch) visibleCount++;
        }

        if (_countCaption != null)
        {
            _countCaption.Text = hasQuery
                ? $"{visibleCount} / {_packages.Count} packages"
                : $"{_packages.Count} packages";
        }

        if (_emptyStateText != null)
        {
            if (_packages.Count == 0)
            {
                _emptyStateText.Text = L10n.T(
                    "settingsMainlandSdkAutoScanEmpty",
                    "No dependency data found. Tap refresh and try again.");
                _emptyStateText.Visibility = Visibility.Visible;
            }
            else if (visibleCount == 0)
            {
                _emptyStateText.Text = L10n.T("commonEmpty", "No data");
                _emptyStateText.Visibility = Visibility.Visible;
            }
            else
            {
                _emptyStateText.Visibility = Visibility.Collapsed;
            }
        }
    }

    private void CopyPackageName(string packageName)
    {
        try
        {
            var package = new DataPackage();
            package.SetText(packageName);
            Clipboard.SetContent(package);
            if (_copyFeedbackText != null)
            {
                _copyFeedbackText.Text = $"{L10n.T("commonCopied", "Copied to clipboard")}: {packageName}";
                _copyFeedbackText.Visibility = Visibility.Visible;
            }
        }
        catch (Exception ex)
        {
            _errorToast.Show(ex.Message);
        }
    }
}
