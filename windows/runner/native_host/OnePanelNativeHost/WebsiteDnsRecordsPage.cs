using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 1Panel v2.6.1 网站 DNS 记录管理原生页面：
/// 支持输入/选择 DNS 账户 ID、加载 Zone 列表、查看与筛选 A/AAAA/CNAME/MX/TXT/SRV/NS/CAA 记录，
/// 以及完整的创建、编辑（含 TTL / 优先级 / 代理 / 备注）、删除保护提示与确认。
/// </summary>
public sealed class WebsiteDnsRecordsPage : ModulePageBase
{
    private static readonly string[] RecordTypes =
    {
        "A", "AAAA", "CNAME", "MX", "TXT", "SRV", "NS", "CAA"
    };

    private readonly ErrorToast _errorToast = new();
    private int _accountId;
    private List<DnsZoneDto> _zones = new();
    private DnsZoneDto? _selectedZone;
    private List<DnsRecordDto> _records = new();
    private string _filterType = "ALL";
    private string _searchText = "";
    private bool _isBusy;

    public WebsiteDnsRecordsPage()
    {
        PageTitle = L10n.T("websiteDnsRecordsTitle", "DNS Records");
    }

    public void Initialize(int accountId)
    {
        if (accountId > 0) _accountId = accountId;
    }

    protected override async void OnPageShown()
    {
        BuildContent();
        SetState(PageState.Content);
        if (_accountId > 0)
        {
            await LoadZonesAsync();
        }
    }

    protected override async void OnRefreshClicked()
    {
        if (_accountId <= 0)
        {
            BuildContent();
            SetState(PageState.Content);
            return;
        }
        if (_selectedZone != null) await LoadRecordsAsync();
        else await LoadZonesAsync();
    }

    private async Task LoadZonesAsync()
    {
        if (_isBusy || _accountId <= 0) return;
        _isBusy = true;
        try
        {
            SetState(PageState.Loading);
            var result = await WindowsBridge.GetWebsiteDnsZonesAsync(_accountId);
            if (result == null)
            {
                _errorToast.Show(L10n.T("websiteDnsZonesLoadFailed", "Failed to load DNS zones for this account."));
                BuildContent();
                SetState(PageState.Content);
                return;
            }
            _zones = WindowsBridge.ParseDnsZones(result.Value);
            _selectedZone = _zones.FirstOrDefault();
            _records.Clear();
            if (_selectedZone != null)
            {
                var recResult = await WindowsBridge.GetWebsiteDnsRecordsAsync(
                    _accountId, _selectedZone.Id, _selectedZone.Name);
                if (recResult != null)
                {
                    _records = WindowsBridge.ParseDnsRecords(recResult.Value);
                }
            }
            BuildContent();
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private async Task LoadRecordsAsync()
    {
        if (_isBusy || _accountId <= 0 || _selectedZone == null) return;
        _isBusy = true;
        try
        {
            var recResult = await WindowsBridge.GetWebsiteDnsRecordsAsync(
                _accountId, _selectedZone.Id, _selectedZone.Name);
            if (recResult == null)
            {
                _errorToast.Show(L10n.T("websiteDnsRecordsLoadFailed", "Failed to load DNS records."));
                return;
            }
            _records = WindowsBridge.ParseDnsRecords(recResult.Value);
            BuildContent();
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent()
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
        var backBtn = new AppBarButton
        {
            Label = L10n.T("websitesPageTitle", "Websites"),
            Icon = new FontIcon { Glyph = "\uE72B" },
        };
        backBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateBackToWebsites();

        var addBtn = new AppBarButton
        {
            Label = L10n.T("websiteDnsAddRecord", "Add record"),
            Icon = new FontIcon { Glyph = "\uE710" },
            IsEnabled = _accountId > 0 && _selectedZone != null,
        };
        addBtn.Click += async (_, _) => await ShowRecordDialogAsync(existing: null);

        var refreshBtn = new AppBarButton
        {
            Label = L10n.T("commonRefresh", "Refresh"),
            Icon = new FontIcon { Glyph = "\uE72C" },
        };
        refreshBtn.Click += async (_, _) =>
        {
            if (_selectedZone != null) await LoadRecordsAsync();
            else if (_accountId > 0) await LoadZonesAsync();
        };

        bar.PrimaryCommands.Add(backBtn);
        bar.PrimaryCommands.Add(addBtn);
        bar.PrimaryCommands.Add(refreshBtn);
        Grid.SetRow(bar, 0);
        root.Children.Add(bar);

        var scroll = new ScrollViewer
        {
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled,
            Padding = new Thickness(
                DesignTokensHelper.SpacingMd,
                0,
                DesignTokensHelper.SpacingMd,
                DesignTokensHelper.SpacingLg),
        };

        var stack = new StackPanel { Spacing = DesignTokensHelper.SpacingMd };
        stack.Children.Add(BuildQueryCard());
        stack.Children.Add(BuildRecordsCard());
        scroll.Content = stack;
        Grid.SetRow(scroll, 1);
        root.Children.Add(scroll);

        _errorToast.VerticalAlignment = VerticalAlignment.Bottom;
        Grid.SetRow(_errorToast, 1);
        AttachToast(root, _errorToast);

        ModuleContentPresenter.Content = root;
    }

    private Border BuildQueryCard()
    {
        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("websiteDnsAccountZone", "DNS Account & Zone"),
            out var body,
            moduleBrushKey: "KenPanelModuleWebsitesBrush");

        var controls = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        var accountBox = new TextBox
        {
            Header = L10n.T("websiteDnsAccountId", "Account ID"),
            PlaceholderText = "e.g. 1",
            Width = 120,
            Text = _accountId > 0 ? _accountId.ToString() : "",
        };
        var loadZonesBtn = new Button
        {
            Content = L10n.T("websiteDnsLoadZones", "Load Zones"),
            VerticalAlignment = VerticalAlignment.Bottom,
        };
        loadZonesBtn.Click += async (_, _) =>
        {
            if (!int.TryParse(accountBox.Text.Trim(), out var parsed) || parsed <= 0)
            {
                _errorToast.Show(L10n.T("websiteDnsAccountIdInvalid", "Account ID must be a positive integer."));
                return;
            }
            _accountId = parsed;
            await LoadZonesAsync();
        };

        var zoneCombo = new ComboBox
        {
            Header = L10n.T("websiteDnsZone", "Zone"),
            MinWidth = 220,
            IsEnabled = _zones.Count > 0,
        };
        foreach (var zone in _zones)
        {
            zoneCombo.Items.Add(zone.Name);
        }
        if (_selectedZone != null)
        {
            zoneCombo.SelectedItem = _selectedZone.Name;
        }
        zoneCombo.SelectionChanged += async (_, _) =>
        {
            var idx = zoneCombo.SelectedIndex;
            if (idx >= 0 && idx < _zones.Count)
            {
                var next = _zones[idx];
                if (_selectedZone?.Id != next.Id)
                {
                    _selectedZone = next;
                    await LoadRecordsAsync();
                }
            }
        };

        var typeFilter = new ComboBox
        {
            Header = L10n.T("websiteDnsTypeFilter", "Type"),
            Width = 120,
        };
        typeFilter.Items.Add("ALL");
        foreach (var t in RecordTypes) typeFilter.Items.Add(t);
        typeFilter.SelectedItem = _filterType;
        typeFilter.SelectionChanged += (_, _) =>
        {
            _filterType = typeFilter.SelectedItem?.ToString() ?? "ALL";
            BuildContent();
        };

        var searchBox = new TextBox
        {
            Header = L10n.T("commonSearch", "Search"),
            PlaceholderText = "name / value / remark",
            Width = 200,
            Text = _searchText,
        };
        searchBox.TextChanged += (_, _) =>
        {
            _searchText = searchBox.Text;
            BuildContent();
        };

        controls.Children.Add(accountBox);
        controls.Children.Add(loadZonesBtn);
        controls.Children.Add(zoneCombo);
        controls.Children.Add(typeFilter);
        controls.Children.Add(searchBox);
        body.Children.Add(controls);

        if (_selectedZone?.CommentLimit is int limit && limit > 0)
        {
            body.Children.Add(new TextBlock
            {
                Text = $"Zone {_selectedZone.Name} comment limit: {limit} chars",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
        }
        return card;
    }

    private Border BuildRecordsCard()
    {
        var visible = _records.Where(r =>
        {
            if (_filterType != "ALL" && !string.Equals(r.Type, _filterType, StringComparison.OrdinalIgnoreCase))
                return false;
            if (!string.IsNullOrWhiteSpace(_searchText))
            {
                var q = _searchText.Trim();
                return r.Name.Contains(q, StringComparison.OrdinalIgnoreCase) ||
                       r.Value.Contains(q, StringComparison.OrdinalIgnoreCase) ||
                       r.Remark.Contains(q, StringComparison.OrdinalIgnoreCase);
            }
            return true;
        }).ToList();

        var badge = DesignTokensHelper.CreateStatusBadge($"{visible.Count} records", "info", showDot: false);
        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("websiteDnsRecordsList", "Records"),
            out var body,
            headerAction: badge,
            moduleBrushKey: "KenPanelModuleWebsitesBrush");

        if (_selectedZone == null)
        {
            body.Children.Add(new TextBlock
            {
                Text = L10n.T("websiteDnsSelectZoneHint", "Enter a DNS account ID and load zones to manage DNS records."),
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            return card;
        }
        if (visible.Count == 0)
        {
            body.Children.Add(new TextBlock
            {
                Text = L10n.T("websiteDnsNoRecords", "No DNS records match the current filter."),
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            return card;
        }

        foreach (var rec in visible)
        {
            var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            var info = new StackPanel { Spacing = 4 };
            var head = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs };
            head.Children.Add(DesignTokensHelper.CreateStatusBadge(rec.Type, "info", showDot: false));
            head.Children.Add(new TextBlock
            {
                Text = string.IsNullOrEmpty(rec.Name) ? "@" : rec.Name,
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontWeight = FontWeights.SemiBold,
                FontSize = DesignTokensHelper.FontBody,
            });
            if (rec.Proxied) head.Children.Add(DesignTokensHelper.CreateStatusBadge("Proxied", "warning", showDot: false));
            if (rec.ReadOnly) head.Children.Add(DesignTokensHelper.CreateStatusBadge("readOnly", "neutral", showDot: false));
            if (rec.DeleteProtected) head.Children.Add(DesignTokensHelper.CreateStatusBadge("protected", "danger", showDot: false));
            info.Children.Add(head);

            info.Children.Add(new TextBlock
            {
                Text = $"{rec.Value}",
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontSize = DesignTokensHelper.FontCaption,
                TextWrapping = TextWrapping.Wrap,
            });

            var metaParts = new List<string>();
            if (rec.Ttl.HasValue) metaParts.Add($"TTL {rec.Ttl.Value}");
            if (rec.Priority.HasValue) metaParts.Add($"Priority {rec.Priority.Value}");
            if (!string.IsNullOrEmpty(rec.Line)) metaParts.Add($"Line {rec.Line}");
            if (!string.IsNullOrEmpty(rec.Status)) metaParts.Add($"Status {rec.Status}");
            if (!string.IsNullOrEmpty(rec.Remark)) metaParts.Add(rec.Remark);
            if (metaParts.Count > 0)
            {
                info.Children.Add(new TextBlock
                {
                    Text = string.Join(" · ", metaParts),
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                });
            }
            Grid.SetColumn(info, 0);
            row.Children.Add(info);

            var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs, VerticalAlignment = VerticalAlignment.Center };
            var captured = rec;
            var editBtn = new Button { Content = L10n.T("commonEdit", "Edit"), IsEnabled = !rec.ReadOnly };
            editBtn.Click += async (_, _) => await ShowRecordDialogAsync(captured);
            var delBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
            delBtn.IsEnabled = !rec.ReadOnly && !rec.DeleteProtected;
            delBtn.Click += async (_, _) => await DeleteRecordAsync(captured);
            actions.Children.Add(editBtn);
            actions.Children.Add(delBtn);
            Grid.SetColumn(actions, 1);
            row.Children.Add(actions);

            body.Children.Add(new Border
            {
                Background = DesignTokensHelper.CardBackgroundBrush,
                BorderBrush = DesignTokensHelper.CardStrokeBrush,
                BorderThickness = new Thickness(1),
                CornerRadius = new CornerRadius(DesignTokensHelper.InputCornerRadius),
                Padding = new Thickness(DesignTokensHelper.SpacingSm),
                Child = row,
            });
        }
        return card;
    }

    private async Task ShowRecordDialogAsync(DnsRecordDto? existing)
    {
        if (XamlRoot == null || _selectedZone == null) return;
        var typeBox = new ComboBox { Header = L10n.T("websiteDnsType", "Type"), HorizontalAlignment = HorizontalAlignment.Stretch };
        foreach (var t in RecordTypes) typeBox.Items.Add(t);
        typeBox.SelectedItem = existing != null && RecordTypes.Contains(existing.Type) ? existing.Type : "A";
        var nameBox = new TextBox { Header = L10n.T("websiteDnsName", "Name (blank or @ for root)"), Text = existing?.Name ?? "" };
        var valueBox = new TextBox { Header = L10n.T("websiteDnsValue", "Value"), Text = existing?.Value ?? "" };
        var ttlBox = new TextBox { Header = "TTL", Text = existing?.Ttl?.ToString() ?? "600" };
        var priorityBox = new TextBox { Header = L10n.T("websiteDnsPriority", "Priority (MX/SRV)"), Text = existing?.Priority?.ToString() ?? "" };
        var proxiedToggle = new ToggleSwitch { Header = L10n.T("websiteDnsProxied", "Proxied"), IsOn = existing?.Proxied ?? false };
        var remarkBox = new TextBox { Header = L10n.T("commonRemark", "Remark"), Text = existing?.Remark ?? "" };
        var errText = DesignTokensHelper.CreateInlineErrorText();

        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm };
        panel.Children.Add(typeBox);
        panel.Children.Add(nameBox);
        panel.Children.Add(valueBox);
        panel.Children.Add(ttlBox);
        panel.Children.Add(priorityBox);
        panel.Children.Add(proxiedToggle);
        panel.Children.Add(remarkBox);
        panel.Children.Add(errText);

        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = existing == null
                ? L10n.T("websiteDnsAddRecord", "Add DNS Record")
                : L10n.T("websiteDnsEditRecord", "Edit DNS Record"),
            Content = new ScrollViewer { Content = panel, MaxHeight = 480 },
            PrimaryButtonText = L10n.T("commonSave", "Save"),
            CloseButtonText = L10n.T("commonCancel", "Cancel"),
            DefaultButton = ContentDialogButton.Close,
        };

        dialog.PrimaryButtonClick += async (_, args) =>
        {
            var deferral = args.GetDeferral();
            try
            {
                var type = typeBox.SelectedItem?.ToString() ?? "A";
                var value = valueBox.Text.Trim();
                if (string.IsNullOrEmpty(value))
                {
                    errText.Text = L10n.T("websiteDnsValueRequired", "Record value is required.");
                    errText.Visibility = Visibility.Visible;
                    args.Cancel = true;
                    return;
                }
                int? ttl = int.TryParse(ttlBox.Text.Trim(), out var t) ? t : null;
                int? priority = int.TryParse(priorityBox.Text.Trim(), out var p) ? p : null;
                JsonElement? res = existing == null
                    ? await WindowsBridge.CreateWebsiteDnsRecordAsync(
                        _accountId, _selectedZone.Id, _selectedZone.Name,
                        nameBox.Text.Trim(), type, value, ttl, priority, proxiedToggle.IsOn, remarkBox.Text.Trim())
                    : await WindowsBridge.UpdateWebsiteDnsRecordAsync(
                        _accountId, _selectedZone.Id, _selectedZone.Name, existing.Id,
                        nameBox.Text.Trim(), type, value, ttl, priority, proxiedToggle.IsOn, remarkBox.Text.Trim());
                var err = WindowsBridge.ErrorTextOf(res);
                if (err != null)
                {
                    errText.Text = err;
                    errText.Visibility = Visibility.Visible;
                    args.Cancel = true;
                }
            }
            finally
            {
                deferral.Complete();
            }
        };

        if (await dialog.ShowAsync() == ContentDialogResult.Primary)
        {
            await LoadRecordsAsync();
        }
    }

    private async Task DeleteRecordAsync(DnsRecordDto rec)
    {
        if (XamlRoot == null || _selectedZone == null) return;
        var confirmed = await ConfirmDialog.ShowAsync(
            XamlRoot,
            L10n.T("websiteDnsDeleteTitle", "Delete DNS Record"),
            $"Delete {rec.Type} record '{(string.IsNullOrEmpty(rec.Name) ? "@" : rec.Name)}' ({rec.Value})?",
            L10n.T("commonDelete", "Delete"),
            isDestructive: true);
        if (!confirmed) return;

        var res = await WindowsBridge.DeleteWebsiteDnsRecordAsync(
            _accountId, _selectedZone.Id, _selectedZone.Name, rec.Id, rec.Name, rec.Type);
        var err = WindowsBridge.ErrorTextOf(res);
        if (err != null)
        {
            _errorToast.Show(err);
            return;
        }
        await LoadRecordsAsync();
    }
}
