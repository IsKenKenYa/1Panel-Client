using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;

namespace OnePanelNativeHost;

/// <summary>
/// 1Panel v2.6.1 主机网络拓扑与配置原生页面：
/// 顶部展示 网卡 → 地址 → 网关/路由 分层连线拓扑与语义徽标
/// （editable / managed / applied / readOnly），下方提供网卡地址 CRUD、
/// 路由 CRUD、单条/批量路由可达性检测（1..16 条）与输入网卡名确认的安全变更弹窗。
/// </summary>
public sealed class HostNetworkPage : ModulePageBase
{
    private const int MaxBatchRouteChecks = 16;

    private readonly ErrorToast _errorToast = new();
    private HostNetworkOverviewDto _overview = new();
    private readonly Dictionary<string, HostNetworkRouteCheckDto> _routeChecks = new();
    private readonly HashSet<string> _selectedRouteKeys = new();
    private string? _selectedInterfaceFilter;
    private bool _isBusy;

    public HostNetworkPage()
    {
        PageTitle = L10n.T("hostNetworkTitle", "Host Network");
    }

    protected override async void OnPageShown() => await LoadOverviewAsync(showLoading: true);
    protected override async void OnRefreshClicked() => await LoadOverviewAsync(showLoading: true);

    private async Task LoadOverviewAsync(bool showLoading)
    {
        if (_isBusy) return;
        _isBusy = true;
        try
        {
            if (showLoading) SetState(PageState.Loading);
            var result = await WindowsBridge.GetHostNetworkOverviewAsync();
            if (result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("hostNetworkLoadFailed", "Failed to load host network overview."));
                return;
            }
            _overview = WindowsBridge.ParseHostNetworkOverview(result.Value);
            PruneSelectedRoutes();
            BuildContent();
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void PruneSelectedRoutes()
    {
        var validKeys = new HashSet<string>(_overview.Routes.Select(RouteKey));
        _selectedRouteKeys.RemoveWhere(key => !validKeys.Contains(key));
    }

    private static string RouteKey(HostNetworkRouteDto route)
        => $"{route.Family}|{route.Table}|{route.Destination}|{route.Gateway ?? ""}|{route.Interface ?? ""}|{route.Metric}";

    private void BuildContent()
    {
        var root = new Grid();
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });

        var bar = BuildCommandBar();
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

        var stack = new StackPanel { Spacing = DesignTokensHelper.SpacingLg };
        stack.Children.Add(BuildPersistenceBanner());
        stack.Children.Add(BuildTopologyCard());
        stack.Children.Add(BuildInterfacesCard());
        stack.Children.Add(BuildRoutesCard());

        scroll.Content = stack;
        Grid.SetRow(scroll, 1);
        root.Children.Add(scroll);

        _errorToast.VerticalAlignment = VerticalAlignment.Bottom;
        Grid.SetRow(_errorToast, 1);
        AttachToast(root, _errorToast);

        ModuleContentPresenter.Content = root;
    }

    private CommandBar BuildCommandBar()
    {
        var bar = new CommandBar
        {
            HorizontalAlignment = HorizontalAlignment.Left,
            DefaultLabelPosition = CommandBarDefaultLabelPosition.Right,
            Background = null,
        };

        var addAddrBtn = new AppBarButton
        {
            Label = L10n.T("hostNetworkAddAddress", "Add address"),
            Icon = new FontIcon { Glyph = "\uE710" },
        };
        addAddrBtn.Click += async (_, _) => await ShowAddressDialogAsync(defaultInterface: _selectedInterfaceFilter);

        var addRouteBtn = new AppBarButton
        {
            Label = L10n.T("hostNetworkAddRoute", "Add route"),
            Icon = new FontIcon { Glyph = "\uE8AB" },
        };
        addRouteBtn.Click += async (_, _) => await ShowRouteDialogAsync(existing: null);

        var batchCheckBtn = new AppBarButton
        {
            Label = _selectedRouteKeys.Count > 0
                ? $"{L10n.T("hostNetworkBatchCheck", "Batch check")} ({_selectedRouteKeys.Count})"
                : L10n.T("hostNetworkBatchCheck", "Batch check"),
            Icon = new FontIcon { Glyph = "\uE9D9" },
            IsEnabled = _selectedRouteKeys.Count > 0,
        };
        batchCheckBtn.Click += async (_, _) => await RunBatchCheckSelectedRoutesAsync();

        var clearFilterBtn = new AppBarButton
        {
            Label = L10n.T("hostNetworkClearFilter", "Show all interfaces"),
            Icon = new FontIcon { Glyph = "\uE894" },
            Visibility = string.IsNullOrEmpty(_selectedInterfaceFilter) ? Visibility.Collapsed : Visibility.Visible,
        };
        clearFilterBtn.Click += (_, _) =>
        {
            _selectedInterfaceFilter = null;
            BuildContent();
        };

        var refreshBtn = new AppBarButton
        {
            Label = L10n.T("commonRefresh", "Refresh"),
            Icon = new FontIcon { Glyph = "\uE72C" },
        };
        refreshBtn.Click += async (_, _) => await LoadOverviewAsync(showLoading: true);

        bar.PrimaryCommands.Add(addAddrBtn);
        bar.PrimaryCommands.Add(addRouteBtn);
        bar.PrimaryCommands.Add(batchCheckBtn);
        bar.PrimaryCommands.Add(clearFilterBtn);
        bar.PrimaryCommands.Add(refreshBtn);
        return bar;
    }

    private InfoBar BuildPersistenceBanner()
    {
        var p = _overview.Persistence;
        var title = p.Supported
            ? L10n.T("hostNetworkPersistenceSupported", "Persistent network configuration supported")
            : L10n.T("hostNetworkPersistenceUnsupported", "Runtime-only or unsupported persistence");
        var details = string.IsNullOrWhiteSpace(p.Os)
            ? p.Reason
            : string.IsNullOrWhiteSpace(p.Reason)
                ? $"OS: {p.Os}"
                : $"OS: {p.Os} · {p.Reason}";

        return new InfoBar
        {
            IsOpen = true,
            IsClosable = false,
            Severity = p.Supported ? InfoBarSeverity.Informational : InfoBarSeverity.Warning,
            Title = title,
            Message = string.IsNullOrWhiteSpace(details)
                ? L10n.T("hostNetworkPersistenceDefaultHint", "Changes affect live networking immediately. Verify interface names before applying.")
                : details,
        };
    }

    private Border BuildTopologyCard()
    {
        var filterHint = string.IsNullOrEmpty(_selectedInterfaceFilter)
            ? L10n.T("hostNetworkTopologyHint", "Select an interface to filter linked addresses and routes")
            : $"{L10n.T("hostNetworkFilteredBy", "Filtered by")}: {_selectedInterfaceFilter}";
        var headerBadge = DesignTokensHelper.CreateStatusBadge(filterHint, "info", showDot: false);

        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("hostNetworkTopologyTitle", "Network Topology"),
            out var body,
            headerAction: headerBadge,
            moduleBrushKey: "KenPanelModuleMonitoringBrush");

        var filteredIfaces = string.IsNullOrEmpty(_selectedInterfaceFilter)
            ? _overview.Interfaces
            : _overview.Interfaces.Where(i => string.Equals(i.Name, _selectedInterfaceFilter, StringComparison.Ordinal)).ToList();

        var filteredRoutes = string.IsNullOrEmpty(_selectedInterfaceFilter)
            ? _overview.Routes
            : _overview.Routes.Where(r => string.Equals(r.Interface, _selectedInterfaceFilter, StringComparison.Ordinal)).ToList();

        if (filteredIfaces.Count == 0 && filteredRoutes.Count == 0)
        {
            body.Children.Add(new TextBlock
            {
                Text = L10n.T("hostNetworkEmpty", "No network interfaces or routes returned."),
                FontSize = DesignTokensHelper.FontBody,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            return card;
        }

        // 三层连线拓扑：网卡 → 地址 → 网关/路由
        var grid = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1.2, GridUnitType.Star) });

        var ifaceCol = BuildTopologyColumn(L10n.T("hostNetworkLayerInterfaces", "Interfaces"));
        foreach (var iface in _overview.Interfaces)
        {
            var isSelected = string.Equals(_selectedInterfaceFilter, iface.Name, StringComparison.Ordinal);
            var node = new Button
            {
                HorizontalAlignment = HorizontalAlignment.Stretch,
                HorizontalContentAlignment = HorizontalAlignment.Stretch,
                Padding = new Thickness(DesignTokensHelper.SpacingSm),
                CornerRadius = new CornerRadius(DesignTokensHelper.InputCornerRadius),
                BorderThickness = new Thickness(isSelected ? 2 : 1),
                BorderBrush = isSelected ? DesignTokensHelper.InfoBrush : DesignTokensHelper.CardStrokeBrush,
            };
            var content = new StackPanel { Spacing = 4 };
            var topRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs };
            topRow.Children.Add(new TextBlock
            {
                Text = iface.Name,
                FontWeight = FontWeights.SemiBold,
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontSize = DesignTokensHelper.FontBody,
            });
            var isUp = iface.State.Equals("up", StringComparison.OrdinalIgnoreCase) ||
                       iface.LinkState.Equals("up", StringComparison.OrdinalIgnoreCase);
            topRow.Children.Add(DesignTokensHelper.CreateStatusBadge(
                string.IsNullOrEmpty(iface.State) ? (isUp ? "up" : "unknown") : iface.State,
                isUp ? "success" : "warning"));
            content.Children.Add(topRow);
            content.Children.Add(new TextBlock
            {
                Text = $"MAC: {(string.IsNullOrEmpty(iface.Mac) ? "--" : iface.Mac)} · MTU {iface.Mtu}",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            node.Content = content;
            var name = iface.Name;
            node.Click += (_, _) =>
            {
                _selectedInterfaceFilter = string.Equals(_selectedInterfaceFilter, name, StringComparison.Ordinal) ? null : name;
                BuildContent();
            };
            ifaceCol.Children.Add(node);
        }

        var addrCol = BuildTopologyColumn(L10n.T("hostNetworkLayerAddresses", "Addresses"));
        foreach (var iface in filteredIfaces)
        {
            foreach (var addr in iface.Addresses)
            {
                var nodeBody = new StackPanel { Spacing = 4 };
                nodeBody.Children.Add(new TextBlock
                {
                    Text = $"{addr.Address}",
                    FontFamily = DesignTokensHelper.MonospaceFontFamily,
                    FontWeight = FontWeights.Medium,
                    FontSize = DesignTokensHelper.FontCaption,
                    TextWrapping = TextWrapping.Wrap,
                });
                var badges = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 4 };
                badges.Children.Add(DesignTokensHelper.CreateStatusBadge(addr.Family, "info", showDot: false));
                if (addr.Managed) badges.Children.Add(DesignTokensHelper.CreateStatusBadge("managed", "success", showDot: false));
                if (addr.Applied) badges.Children.Add(DesignTokensHelper.CreateStatusBadge("applied", "info", showDot: false));
                badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                    addr.Editable ? "editable" : "readOnly",
                    addr.Editable ? "success" : "neutral",
                    showDot: false));
                nodeBody.Children.Add(badges);
                addrCol.Children.Add(CreateTopologyNodeBorder(nodeBody));
            }
        }

        var routeCol = BuildTopologyColumn(L10n.T("hostNetworkLayerRoutes", "Gateways & Routes"));
        foreach (var route in filteredRoutes.Take(12))
        {
            var gw = !string.IsNullOrWhiteSpace(route.Gateway)
                ? route.Gateway
                : (route.NextHops.Count > 0 ? string.Join(", ", route.NextHops.Select(h => $"{h.Gateway}@{h.Interface}")) : "direct");
            var nodeBody = new StackPanel { Spacing = 4 };
            nodeBody.Children.Add(new TextBlock
            {
                Text = $"{route.Destination} → {gw}",
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontWeight = FontWeights.Medium,
                FontSize = DesignTokensHelper.FontCaption,
                TextWrapping = TextWrapping.Wrap,
            });
            var badges = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 4 };
            if (!string.IsNullOrEmpty(route.Interface))
            {
                badges.Children.Add(DesignTokensHelper.CreateStatusBadge(route.Interface, "neutral", showDot: false));
            }
            if (route.Managed) badges.Children.Add(DesignTokensHelper.CreateStatusBadge("managed", "success", showDot: false));
            if (route.Applied) badges.Children.Add(DesignTokensHelper.CreateStatusBadge("applied", "info", showDot: false));
            badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
                route.ReadOnly || !route.Editable ? "readOnly" : "editable",
                route.ReadOnly || !route.Editable ? "neutral" : "success",
                showDot: false));
            nodeBody.Children.Add(badges);
            routeCol.Children.Add(CreateTopologyNodeBorder(nodeBody));
        }
        if (filteredRoutes.Count > 12)
        {
            routeCol.Children.Add(new TextBlock
            {
                Text = $"+ {filteredRoutes.Count - 12} more routes below",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
        }

        var arrow1 = CreateTopologyArrow();
        var arrow2 = CreateTopologyArrow();
        Grid.SetColumn(ifaceCol, 0);
        Grid.SetColumn(arrow1, 1);
        Grid.SetColumn(addrCol, 2);
        Grid.SetColumn(arrow2, 3);
        Grid.SetColumn(routeCol, 4);
        grid.Children.Add(ifaceCol);
        grid.Children.Add(arrow1);
        grid.Children.Add(addrCol);
        grid.Children.Add(arrow2);
        grid.Children.Add(routeCol);

        body.Children.Add(grid);
        return card;
    }

    private static StackPanel BuildTopologyColumn(string title)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
        panel.Children.Add(new TextBlock
        {
            Text = title,
            FontSize = DesignTokensHelper.FontCaption,
            FontWeight = FontWeights.SemiBold,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            Margin = new Thickness(0, 0, 0, DesignTokensHelper.SpacingXs),
        });
        return panel;
    }

    private static Border CreateTopologyNodeBorder(UIElement child)
        => new()
        {
            Background = DesignTokensHelper.CardBackgroundBrush,
            BorderBrush = DesignTokensHelper.CardStrokeBrush,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(DesignTokensHelper.InputCornerRadius),
            Padding = new Thickness(DesignTokensHelper.SpacingSm),
            Child = child,
        };

    private static FrameworkElement CreateTopologyArrow()
        => new FontIcon
        {
            Glyph = "\uE72A",
            FontSize = 14,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            VerticalAlignment = VerticalAlignment.Center,
            Margin = new Thickness(2, 16, 2, 0),
        };

    private Border BuildInterfacesCard()
    {
        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("hostNetworkInterfacesTitle", "Interfaces & Addresses"),
            out var body,
            moduleBrushKey: "KenPanelModuleServersBrush");

        var list = string.IsNullOrEmpty(_selectedInterfaceFilter)
            ? _overview.Interfaces
            : _overview.Interfaces.Where(i => string.Equals(i.Name, _selectedInterfaceFilter, StringComparison.Ordinal)).ToList();

        if (list.Count == 0)
        {
            body.Children.Add(new TextBlock
            {
                Text = L10n.T("hostNetworkNoInterfaces", "No matching network interfaces."),
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            return card;
        }

        foreach (var iface in list)
        {
            var ifacePanel = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            var header = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
            header.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            header.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            var titleRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            titleRow.Children.Add(new TextBlock
            {
                Text = iface.Name,
                FontSize = DesignTokensHelper.FontBody,
                FontWeight = FontWeights.SemiBold,
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
            });
            if (!string.IsNullOrEmpty(iface.Backend))
            {
                titleRow.Children.Add(DesignTokensHelper.CreateStatusBadge(iface.Backend, "info", showDot: false));
            }
            titleRow.Children.Add(new TextBlock
            {
                Text = $"#{iface.Index} · {iface.State}/{iface.LinkState} · MTU {iface.Mtu}",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                VerticalAlignment = VerticalAlignment.Center,
            });
            Grid.SetColumn(titleRow, 0);
            header.Children.Add(titleRow);

            var addBtn = new Button { Content = L10n.T("hostNetworkAddAddress", "Add address") };
            var ifaceName = iface.Name;
            addBtn.Click += async (_, _) => await ShowAddressDialogAsync(defaultInterface: ifaceName);
            Grid.SetColumn(addBtn, 1);
            header.Children.Add(addBtn);

            ifacePanel.Children.Add(header);

            if (!string.IsNullOrWhiteSpace(iface.Reason))
            {
                ifacePanel.Children.Add(new TextBlock
                {
                    Text = iface.Reason,
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.GetSemanticTextBrush("warning"),
                    TextWrapping = TextWrapping.Wrap,
                });
            }

            foreach (var addr in iface.Addresses)
            {
                var addrRow = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
                addrRow.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                addrRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                var left = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs, VerticalAlignment = VerticalAlignment.Center };
                left.Children.Add(new TextBlock
                {
                    Text = addr.Address,
                    FontFamily = DesignTokensHelper.MonospaceFontFamily,
                    FontSize = DesignTokensHelper.FontBody,
                });
                left.Children.Add(DesignTokensHelper.CreateStatusBadge(addr.Family, "info", showDot: false));
                if (!string.IsNullOrEmpty(addr.Scope))
                {
                    left.Children.Add(DesignTokensHelper.CreateStatusBadge(addr.Scope, "neutral", showDot: false));
                }
                if (addr.Managed) left.Children.Add(DesignTokensHelper.CreateStatusBadge("managed", "success", showDot: false));
                if (addr.Applied) left.Children.Add(DesignTokensHelper.CreateStatusBadge("applied", "info", showDot: false));
                if (!addr.Editable) left.Children.Add(DesignTokensHelper.CreateStatusBadge("readOnly", "neutral", showDot: false));
                Grid.SetColumn(left, 0);
                addrRow.Children.Add(left);

                var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs };
                var editBtn = new Button
                {
                    Content = L10n.T("commonEdit", "Edit"),
                    IsEnabled = addr.Editable,
                };
                var capturedAddr = addr;
                editBtn.Click += async (_, _) => await ShowAddressDialogAsync(ifaceName, capturedAddr.Address);
                var delBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
                delBtn.IsEnabled = addr.Editable;
                delBtn.Click += async (_, _) => await ConfirmDeleteAddressAsync(ifaceName, capturedAddr.Address);
                actions.Children.Add(editBtn);
                actions.Children.Add(delBtn);
                Grid.SetColumn(actions, 1);
                addrRow.Children.Add(actions);

                ifacePanel.Children.Add(addrRow);
            }

            body.Children.Add(CreateTopologyNodeBorder(ifacePanel));
        }

        return card;
    }

    private Border BuildRoutesCard()
    {
        var countBadge = DesignTokensHelper.CreateStatusBadge(
            $"{_overview.Routes.Count} routes · {_selectedRouteKeys.Count}/{MaxBatchRouteChecks} selected",
            "info",
            showDot: false);
        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("hostNetworkRoutesTitle", "Routes & Reachability"),
            out var body,
            headerAction: countBadge,
            moduleBrushKey: "KenPanelModuleOpenrestyBrush");

        var list = string.IsNullOrEmpty(_selectedInterfaceFilter)
            ? _overview.Routes
            : _overview.Routes.Where(r => string.Equals(r.Interface, _selectedInterfaceFilter, StringComparison.Ordinal)).ToList();

        if (list.Count == 0)
        {
            body.Children.Add(new TextBlock
            {
                Text = L10n.T("hostNetworkNoRoutes", "No matching routes found."),
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            return card;
        }

        foreach (var route in list)
        {
            var key = RouteKey(route);
            var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            var checkbox = new CheckBox
            {
                IsChecked = _selectedRouteKeys.Contains(key),
                VerticalAlignment = VerticalAlignment.Center,
            };
            checkbox.Checked += (_, _) =>
            {
                if (_selectedRouteKeys.Count >= MaxBatchRouteChecks)
                {
                    checkbox.IsChecked = false;
                    _errorToast.Show(L10n.T("hostNetworkBatchLimit", "At most 16 routes can be checked in one batch."));
                    return;
                }
                _selectedRouteKeys.Add(key);
                BuildContent();
            };
            checkbox.Unchecked += (_, _) =>
            {
                _selectedRouteKeys.Remove(key);
                BuildContent();
            };
            Grid.SetColumn(checkbox, 0);
            row.Children.Add(checkbox);

            var info = new StackPanel { Spacing = 4 };
            var headline = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs };
            headline.Children.Add(new TextBlock
            {
                Text = $"{route.Destination} via {(string.IsNullOrWhiteSpace(route.Gateway) ? "direct" : route.Gateway)}",
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontWeight = FontWeights.SemiBold,
                FontSize = DesignTokensHelper.FontBody,
            });
            headline.Children.Add(DesignTokensHelper.CreateStatusBadge(route.Family, "info", showDot: false));
            if (route.Managed) headline.Children.Add(DesignTokensHelper.CreateStatusBadge("managed", "success", showDot: false));
            if (route.Applied) headline.Children.Add(DesignTokensHelper.CreateStatusBadge("applied", "info", showDot: false));
            if (route.ReadOnly || !route.Editable) headline.Children.Add(DesignTokensHelper.CreateStatusBadge("readOnly", "neutral", showDot: false));
            else headline.Children.Add(DesignTokensHelper.CreateStatusBadge("editable", "success", showDot: false));
            info.Children.Add(headline);

            info.Children.Add(new TextBlock
            {
                Text = $"dev {(route.Interface ?? "--")} · metric {route.Metric} · table {route.Table} · proto {route.Protocol} · scope {route.Scope}",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
            });

            if (_routeChecks.TryGetValue(key, out var check))
            {
                var tone = check.Failed ? "danger" : (check.Skipped ? "warning" : (check.Reachable ? "success" : "danger"));
                var label = check.Failed ? "Failed" : (check.Skipped ? "Skipped" : (check.Reachable ? "Reachable" : "Unreachable"));
                var checkRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs };
                checkRow.Children.Add(DesignTokensHelper.CreateStatusBadge(label, tone));
                if (!string.IsNullOrWhiteSpace(check.Message))
                {
                    checkRow.Children.Add(new TextBlock
                    {
                        Text = check.Message,
                        FontSize = DesignTokensHelper.FontCaption,
                        Foreground = DesignTokensHelper.SecondaryTextBrush,
                        VerticalAlignment = VerticalAlignment.Center,
                        TextWrapping = TextWrapping.Wrap,
                    });
                }
                info.Children.Add(checkRow);
            }
            Grid.SetColumn(info, 1);
            row.Children.Add(info);

            var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs, VerticalAlignment = VerticalAlignment.Center };
            var captured = route;
            var checkBtn = new Button { Content = L10n.T("hostNetworkCheckRoute", "Check") };
            checkBtn.Click += async (_, _) => await RunCheckRouteAsync(captured);
            var editBtn = new Button
            {
                Content = L10n.T("commonEdit", "Edit"),
                IsEnabled = !route.ReadOnly && route.Editable,
            };
            editBtn.Click += async (_, _) => await ShowRouteDialogAsync(captured);
            var delBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
            delBtn.IsEnabled = !route.ReadOnly && route.Editable;
            delBtn.Click += async (_, _) => await ConfirmDeleteRouteAsync(captured);
            actions.Children.Add(checkBtn);
            actions.Children.Add(editBtn);
            actions.Children.Add(delBtn);
            Grid.SetColumn(actions, 2);
            row.Children.Add(actions);

            body.Children.Add(CreateTopologyNodeBorder(row));
        }

        return card;
    }

    private async Task ShowAddressDialogAsync(string? defaultInterface = null, string? previousAddress = null)
    {
        if (XamlRoot == null) return;
        var ifaceBox = new ComboBox
        {
            Header = L10n.T("hostNetworkInterface", "Interface"),
            HorizontalAlignment = HorizontalAlignment.Stretch,
            IsEditable = true,
        };
        foreach (var item in _overview.Interfaces)
        {
            ifaceBox.Items.Add(item.Name);
        }
        ifaceBox.Text = defaultInterface ?? _overview.Interfaces.FirstOrDefault()?.Name ?? "";

        var addressBox = new TextBox
        {
            Header = L10n.T("hostNetworkAddressCidr", "Address (CIDR)"),
            PlaceholderText = "192.168.1.20/24",
            Text = previousAddress ?? "",
        };
        var confirmBox = new TextBox
        {
            Header = L10n.T("hostNetworkConfirmInterface", "Type interface name to confirm"),
            PlaceholderText = ifaceBox.Text,
        };
        var warnText = new TextBlock
        {
            Text = _overview.Persistence.Supported
                ? $"OS persistence ({_overview.Persistence.Os}): this change will be persisted and applied immediately."
                : "OS persistence is not supported; changes may only remain active for the current session.",
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.GetSemanticTextBrush("warning"),
            TextWrapping = TextWrapping.Wrap,
        };
        var errText = DesignTokensHelper.CreateInlineErrorText();

        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm };
        panel.Children.Add(warnText);
        panel.Children.Add(ifaceBox);
        panel.Children.Add(addressBox);
        panel.Children.Add(confirmBox);
        panel.Children.Add(errText);

        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = string.IsNullOrEmpty(previousAddress)
                ? L10n.T("hostNetworkAddAddress", "Add address")
                : L10n.T("hostNetworkEditAddress", "Edit address"),
            Content = panel,
            PrimaryButtonText = L10n.T("commonSave", "Save"),
            CloseButtonText = L10n.T("commonCancel", "Cancel"),
            DefaultButton = ContentDialogButton.Close,
        };

        dialog.PrimaryButtonClick += async (s, args) =>
        {
            var deferral = args.GetDeferral();
            try
            {
                var iface = ifaceBox.Text.Trim();
                var addr = addressBox.Text.Trim();
                var confirm = confirmBox.Text.Trim();
                if (string.IsNullOrEmpty(iface) || string.IsNullOrEmpty(addr))
                {
                    errText.Text = L10n.T("hostNetworkAddressRequired", "Interface and CIDR address are required.");
                    errText.Visibility = Visibility.Visible;
                    args.Cancel = true;
                    return;
                }
                if (!string.Equals(confirm, iface, StringComparison.Ordinal))
                {
                    errText.Text = L10n.T("hostNetworkConfirmMismatch", "Confirmation text must match the interface name.");
                    errText.Visibility = Visibility.Visible;
                    args.Cancel = true;
                    return;
                }

                var result = await WindowsBridge.AddHostNetworkAddressAsync(iface, addr, confirm, previousAddress);
                var err = WindowsBridge.ErrorTextOf(result);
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
            await LoadOverviewAsync(showLoading: false);
        }
    }

    private async Task ConfirmDeleteAddressAsync(string iface, string address)
    {
        if (XamlRoot == null) return;
        var confirmBox = new TextBox
        {
            Header = $"Type '{iface}' to confirm removing {address}",
            PlaceholderText = iface,
        };
        var errText = DesignTokensHelper.CreateInlineErrorText();
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm };
        panel.Children.Add(new TextBlock
        {
            Text = "Removing a live IP address can disconnect active SSH or panel sessions.",
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.GetSemanticTextBrush("danger"),
            TextWrapping = TextWrapping.Wrap,
        });
        panel.Children.Add(confirmBox);
        panel.Children.Add(errText);

        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = L10n.T("hostNetworkDeleteAddress", "Delete address"),
            Content = panel,
            PrimaryButtonText = L10n.T("commonDelete", "Delete"),
            CloseButtonText = L10n.T("commonCancel", "Cancel"),
            DefaultButton = ContentDialogButton.Close,
        };

        dialog.PrimaryButtonClick += async (_, args) =>
        {
            var deferral = args.GetDeferral();
            try
            {
                var confirm = confirmBox.Text.Trim();
                if (!string.Equals(confirm, iface, StringComparison.Ordinal))
                {
                    errText.Text = L10n.T("hostNetworkConfirmMismatch", "Confirmation text must match the interface name.");
                    errText.Visibility = Visibility.Visible;
                    args.Cancel = true;
                    return;
                }
                var result = await WindowsBridge.DeleteHostNetworkAddressAsync(iface, address, confirm, address);
                var err = WindowsBridge.ErrorTextOf(result);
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
            await LoadOverviewAsync(showLoading: false);
        }
    }

    private async Task ShowRouteDialogAsync(HostNetworkRouteDto? existing)
    {
        if (XamlRoot == null) return;
        var destBox = new TextBox
        {
            Header = L10n.T("hostNetworkDestination", "Destination (CIDR)"),
            PlaceholderText = "10.0.0.0/24",
            Text = existing?.Destination ?? "",
        };
        var familyBox = new ComboBox { Header = L10n.T("hostNetworkFamily", "Family"), HorizontalAlignment = HorizontalAlignment.Stretch };
        familyBox.Items.Add("IPv4");
        familyBox.Items.Add("IPv6");
        familyBox.SelectedItem = existing?.Family == "IPv6" ? "IPv6" : "IPv4";
        var gwBox = new TextBox { Header = L10n.T("hostNetworkGateway", "Gateway"), Text = existing?.Gateway ?? "" };
        var ifaceBox = new TextBox { Header = L10n.T("hostNetworkInterface", "Interface"), Text = existing?.Interface ?? _selectedInterfaceFilter ?? "" };
        var metricBox = new TextBox { Header = "Metric", Text = (existing?.Metric ?? 0).ToString() };
        var tableBox = new TextBox { Header = "Table", Text = (existing?.Table ?? 0).ToString() };
        var confirmBox = new TextBox
        {
            Header = L10n.T("hostNetworkConfirmRoute", "Type interface name (or destination) to confirm"),
            PlaceholderText = string.IsNullOrWhiteSpace(ifaceBox.Text) ? destBox.Text : ifaceBox.Text,
        };
        var errText = DesignTokensHelper.CreateInlineErrorText();

        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm };
        panel.Children.Add(new TextBlock
        {
            Text = _overview.Persistence.Supported
                ? $"OS persistence ({_overview.Persistence.Os}): route changes take effect immediately."
                : "OS persistence is not supported on this host; route changes are runtime-only.",
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.GetSemanticTextBrush("warning"),
            TextWrapping = TextWrapping.Wrap,
        });
        panel.Children.Add(destBox);
        panel.Children.Add(familyBox);
        panel.Children.Add(gwBox);
        panel.Children.Add(ifaceBox);
        panel.Children.Add(metricBox);
        panel.Children.Add(tableBox);
        panel.Children.Add(confirmBox);
        panel.Children.Add(errText);

        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = existing == null
                ? L10n.T("hostNetworkAddRoute", "Add route")
                : L10n.T("hostNetworkEditRoute", "Edit route"),
            Content = panel,
            PrimaryButtonText = L10n.T("commonSave", "Save"),
            CloseButtonText = L10n.T("commonCancel", "Cancel"),
            DefaultButton = ContentDialogButton.Close,
        };

        dialog.PrimaryButtonClick += async (_, args) =>
        {
            var deferral = args.GetDeferral();
            try
            {
                var dest = destBox.Text.Trim();
                var iface = ifaceBox.Text.Trim();
                var gw = gwBox.Text.Trim();
                var confirm = confirmBox.Text.Trim();
                if (string.IsNullOrEmpty(dest))
                {
                    errText.Text = L10n.T("hostNetworkDestinationRequired", "Destination is required.");
                    errText.Visibility = Visibility.Visible;
                    args.Cancel = true;
                    return;
                }
                var expected = string.IsNullOrEmpty(iface) ? dest : iface;
                if (!string.Equals(confirm, expected, StringComparison.Ordinal))
                {
                    errText.Text = $"Confirmation must equal '{expected}'.";
                    errText.Visibility = Visibility.Visible;
                    args.Cancel = true;
                    return;
                }
                int.TryParse(metricBox.Text.Trim(), out var metric);
                int.TryParse(tableBox.Text.Trim(), out var table);
                var payload = WindowsBridge.BuildHostNetworkRoutePayload(
                    dest,
                    familyBox.SelectedItem?.ToString() ?? "IPv4",
                    gw,
                    iface,
                    metric,
                    table,
                    existing?.Protocol ?? "",
                    existing?.Scope ?? "");
                var result = await WindowsBridge.AddHostNetworkRouteAsync(
                    payload, confirm, existing?.ToPayload());
                var err = WindowsBridge.ErrorTextOf(result);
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
            await LoadOverviewAsync(showLoading: false);
        }
    }

    private async Task ConfirmDeleteRouteAsync(HostNetworkRouteDto route)
    {
        if (XamlRoot == null) return;
        var expected = !string.IsNullOrWhiteSpace(route.Interface) ? route.Interface! : route.Destination;
        var confirmBox = new TextBox
        {
            Header = $"Type '{expected}' to confirm deleting {route.Destination}",
            PlaceholderText = expected,
        };
        var errText = DesignTokensHelper.CreateInlineErrorText();
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm };
        panel.Children.Add(confirmBox);
        panel.Children.Add(errText);

        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = L10n.T("hostNetworkDeleteRoute", "Delete route"),
            Content = panel,
            PrimaryButtonText = L10n.T("commonDelete", "Delete"),
            CloseButtonText = L10n.T("commonCancel", "Cancel"),
            DefaultButton = ContentDialogButton.Close,
        };
        dialog.PrimaryButtonClick += async (_, args) =>
        {
            var deferral = args.GetDeferral();
            try
            {
                var confirm = confirmBox.Text.Trim();
                if (!string.Equals(confirm, expected, StringComparison.Ordinal))
                {
                    errText.Text = $"Confirmation must equal '{expected}'.";
                    errText.Visibility = Visibility.Visible;
                    args.Cancel = true;
                    return;
                }
                var payload = route.ToPayload();
                var result = await WindowsBridge.DeleteHostNetworkRouteAsync(payload, confirm, payload);
                var err = WindowsBridge.ErrorTextOf(result);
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
            await LoadOverviewAsync(showLoading: false);
        }
    }

    private async Task RunCheckRouteAsync(HostNetworkRouteDto route)
    {
        var result = await WindowsBridge.CheckHostNetworkRouteAsync(route.ToPayload());
        if (result == null)
        {
            _errorToast.Show(L10n.T("hostNetworkCheckFailed", "Route reachability check failed."));
            return;
        }
        var err = WindowsBridge.ErrorTextOf(result);
        if (err != null)
        {
            _errorToast.Show(err);
            return;
        }
        _routeChecks[RouteKey(route)] = WindowsBridge.ParseHostNetworkRouteCheck(result.Value);
        BuildContent();
    }

    private async Task RunBatchCheckSelectedRoutesAsync()
    {
        var targets = _overview.Routes
            .Where(r => _selectedRouteKeys.Contains(RouteKey(r)))
            .Take(MaxBatchRouteChecks)
            .ToList();
        if (targets.Count == 0) return;

        var payloads = targets.Select(r => r.ToPayload()).ToList();
        var result = await WindowsBridge.BatchCheckHostNetworkRoutesAsync(payloads);
        if (result == null)
        {
            _errorToast.Show(L10n.T("hostNetworkBatchCheckFailed", "Batch route check failed."));
            return;
        }
        var err = WindowsBridge.ErrorTextOf(result);
        if (err != null)
        {
            _errorToast.Show(err);
            return;
        }
        var items = WindowsBridge.ParseHostNetworkBatchRouteChecks(result.Value);
        for (int i = 0; i < targets.Count && i < items.Count; i++)
        {
            _routeChecks[RouteKey(targets[i])] = items[i];
        }
        BuildContent();
    }
}
