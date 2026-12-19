using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 虚拟机管理原生页面：环境探测与启用、实例列表与电源操作、快照、健康检查、统计、ISO、模板、网络与存储池。
/// 所有数据经 WindowsBridge 调用 Dart 业务核心通道，不直接发起 HTTP 请求。
/// </summary>
public sealed class VirtualMachinesPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;
    private string _activeTab = "instances";

    public VirtualMachinesPage()
    {
        PageTitle = L10n.T("serverModuleVm", "Virtual Machines");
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
            var envTask = WindowsBridge.GetVmEnvironmentAsync();
            var vmsTask = WindowsBridge.GetVmsAsync();
            var isosTask = WindowsBridge.GetVmIsosAsync();
            var templatesTask = WindowsBridge.GetVmTemplatesAsync();
            var networksTask = WindowsBridge.GetVmNetworksAsync();
            var storagesTask = WindowsBridge.GetVmStoragesAsync();
            await Task.WhenAll(envTask, vmsTask, isosTask, templatesTask, networksTask, storagesTask);

            if (envTask.Result == null && vmsTask.Result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("vmLoadFailed", "Failed to load virtual machines."));
                return;
            }

            BuildContent(envTask.Result, vmsTask.Result, isosTask.Result,
                templatesTask.Result, networksTask.Result, storagesTask.Result);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent(
        JsonElement? env,
        JsonElement? vmsResponse,
        JsonElement? isos,
        JsonElement? templates,
        JsonElement? networks,
        JsonElement? storages)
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
        var syncBtn = new AppBarButton
        {
            Label = L10n.T("commonSync", "Sync"),
            Icon = new FontIcon { Glyph = "\uE895" },
        };
        syncBtn.Click += async (_, _) =>
        {
            var ok = await WindowsBridge.SyncVmsAsync();
            if (!ok) _errorToast.Show(L10n.T("vmSyncFailed", "Failed to sync virtual machines."));
            else await LoadAsync(showLoading: false);
        };
        var refreshBtn = new AppBarButton
        {
            Label = L10n.T("commonRefresh", "Refresh"),
            Icon = new FontIcon { Glyph = "\uE72C" },
        };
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
        var stack = new StackPanel { Spacing = DesignTokensHelper.SpacingMd };

        if (env.HasValue && env.Value.ValueKind == JsonValueKind.Object)
        {
            stack.Children.Add(BuildEnvironmentCard(env.Value));
        }

        var pivot = new Pivot();
        pivot.Items.Add(BuildTab(L10n.T("vmTabInstances", "Instances"), "instances", BuildInstancesPanel(vmsResponse)));
        pivot.Items.Add(BuildTab(L10n.T("vmTabIsos", "ISOs"), "isos", BuildArrayList(isos, "name", "path", "status")));
        pivot.Items.Add(BuildTab(L10n.T("vmTabTemplates", "Templates"), "templates", BuildArrayList(templates, "name", "sourceVM", "storagePool")));
        pivot.Items.Add(BuildTab(L10n.T("vmTabNetworks", "Networks"), "networks", BuildArrayList(networks, "name", "bridgeName", "cidr", "status")));
        pivot.Items.Add(BuildTab(L10n.T("vmTabStorages", "Storages"), "storages", BuildArrayList(storages, "name", "path", "status")));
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
            if (pivot.SelectedItem is PivotItem item && item.Tag is string tag)
                _activeTab = tag;
        };
        stack.Children.Add(pivot);

        scroll.Content = stack;
        Grid.SetRow(scroll, 1);
        root.Children.Add(scroll);
        Grid.SetRow(_errorToast, 1);
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private static PivotItem BuildTab(string header, string tag, UIElement content)
        => new() { Header = header, Tag = tag, Content = content };

    private FrameworkElement BuildEnvironmentCard(JsonElement env)
    {
        var ready = TryGetBool(env, "ready");
        FrameworkElement? action = null;
        if (!ready)
        {
            var enableBtn = new Button
            {
                Content = L10n.T("vmEnableEnvironment", "Enable environment"),
                Style = (Style)Application.Current.Resources["AccentButtonStyle"],
            };
            enableBtn.Click += async (_, _) =>
            {
                var ok = await WindowsBridge.EnableVmEnvironmentAsync();
                if (!ok) _errorToast.Show(L10n.T("vmEnableFailed", "Failed to enable VM environment."));
                else await LoadAsync(showLoading: false);
            };
            action = enableBtn;
        }

        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("vmEnvironmentSection", "Host Environment"),
            out var panel,
            action,
            "KenPanelModuleVmBrush");

        var badges = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            ready ? L10n.T("vmEnvReady", "Ready") : L10n.T("vmEnvNotReady", "Not ready"),
            ready ? "positive" : "warning"));
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            $"Arch: {TryGetString(env, "arch")}",
            TryGetBool(env, "archSupported") ? "info" : "danger", showDot: false));
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            "KVM", TryGetBool(env, "kvmExist") ? "positive" : "danger"));
        badges.Children.Add(DesignTokensHelper.CreateStatusBadge(
            "libvirt", TryGetBool(env, "libvirtActive") ? "positive" : "warning"));
        panel.Children.Add(badges);
        return card;
    }

    private FrameworkElement BuildInstancesPanel(JsonElement? response)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!response.HasValue ||
            !response.Value.TryGetProperty("items", out var items) ||
            items.ValueKind != JsonValueKind.Array ||
            items.GetArrayLength() == 0)
        {
            panel.Children.Add(new TextBlock
            {
                Text = L10n.T("vmEmptyList", "No virtual machines found."),
                FontSize = DesignTokensHelper.FontBody,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            return panel;
        }

        foreach (var vm in items.EnumerateArray())
        {
            var name = TryGetString(vm, "name");
            var status = TryGetString(vm, "status");
            var tone = TryGetString(vm, "statusTone");
            var cpu = TryGetLong(vm, "cpu");
            var memMiB = TryGetLong(vm, "memoryMiB");
            var diskSize = TryGetLong(vm, "diskSize");
            var caps = vm.TryGetProperty("capabilities", out var capProp) && capProp.ValueKind == JsonValueKind.Object
                ? capProp : default;

            var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            var titleRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            titleRow.Children.Add(new TextBlock { Text = name, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            titleRow.Children.Add(DesignTokensHelper.CreateStatusBadge(status, string.IsNullOrEmpty(tone) ? "neutral" : tone));
            info.Children.Add(titleRow);
            info.Children.Add(new TextBlock
            {
                Text = $"{cpu} vCPU · {memMiB} MiB · {diskSize} GiB · {TryGetString(vm, "network")}",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            Grid.SetColumn(info, 0);
            row.Children.Add(info);

            var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs, VerticalAlignment = VerticalAlignment.Center };
            if (TryGetBool(caps, "canStart")) AddPowerButton(actions, name, "start", L10n.T("commonStart", "Start"));
            if (TryGetBool(caps, "canShutdown")) AddPowerButton(actions, name, "shutdown", L10n.T("commonStop", "Shutdown"));
            if (TryGetBool(caps, "canReboot")) AddPowerButton(actions, name, "reboot", L10n.T("commonRestart", "Reboot"));
            if (TryGetBool(caps, "canDestroy")) AddPowerButton(actions, name, "destroy", L10n.T("vmDestroy", "Force stop"), destructive: true);

            var snapshotBtn = new Button { Content = L10n.T("vmSnapshots", "Snapshots") };
            snapshotBtn.Click += async (_, _) => await ShowSnapshotsDialogAsync(name);
            actions.Children.Add(snapshotBtn);

            var healthBtn = new Button { Content = L10n.T("vmHealthCheck", "Health") };
            healthBtn.Click += async (_, _) => await ShowHealthDialogAsync(name);
            actions.Children.Add(healthBtn);

            Grid.SetColumn(actions, 1);
            row.Children.Add(actions);

            panel.Children.Add(new Border
            {
                Background = DesignTokensHelper.CardBackgroundBrush,
                BorderBrush = DesignTokensHelper.CardStrokeBrush,
                BorderThickness = new Thickness(1),
                CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
                Padding = new Thickness(DesignTokensHelper.SpacingLg, DesignTokensHelper.SpacingMd,
                    DesignTokensHelper.SpacingLg, DesignTokensHelper.SpacingMd),
                Child = row,
            });
        }
        return panel;
    }

    private void AddPowerButton(StackPanel panel, string vmName, string operate, string label, bool destructive = false)
    {
        var btn = destructive ? DesignTokensHelper.CreateDestructiveButton(label) : new Button { Content = label };
        btn.Click += async (_, _) =>
        {
            if (destructive)
            {
                var confirmed = await ConfirmDialog.ShowAsync(
                    XamlRoot, label, $"{label}: {vmName}?", label, L10n.T("commonCancel", "Cancel"), isDestructive: true);
                if (!confirmed) return;
            }
            var ok = await WindowsBridge.OperateVmAsync(vmName, operate);
            if (!ok) _errorToast.Show(L10n.T("vmOperateFailed", "VM operation failed."));
            else await LoadAsync(showLoading: false);
        };
        panel.Children.Add(btn);
    }

    private async Task ShowSnapshotsDialogAsync(string vmName)
    {
        var result = await WindowsBridge.GetVmSnapshotsAsync(vmName);
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, MinWidth = 420 };
        var createRow = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        createRow.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        createRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        var snapNameBox = new TextBox { PlaceholderText = L10n.T("vmSnapshotNamePlaceholder", "Snapshot name") };
        var createBtn = new Button { Content = L10n.T("commonCreate", "Create") };
        createBtn.Click += async (_, _) =>
        {
            var snapName = snapNameBox.Text.Trim();
            if (string.IsNullOrEmpty(snapName)) return;
            if (!await WindowsBridge.CreateVmSnapshotAsync(vmName, snapName))
                _errorToast.Show(L10n.T("vmSnapshotCreateFailed", "Failed to create snapshot."));
        };
        Grid.SetColumn(snapNameBox, 0);
        Grid.SetColumn(createBtn, 1);
        createRow.Children.Add(snapNameBox);
        createRow.Children.Add(createBtn);
        panel.Children.Add(createRow);

        if (result.HasValue && result.Value.TryGetProperty("items", out var items) && items.ValueKind == JsonValueKind.Array)
        {
            foreach (var snap in items.EnumerateArray())
            {
                var snapName = TryGetString(snap, "name");
                var canRecover = TryGetBool(snap, "canRecover");
                var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                row.Children.Add(new TextBlock { Text = $"{snapName} ({TryGetString(snap, "state")})", VerticalAlignment = VerticalAlignment.Center });
                var recoverBtn = new Button { Content = L10n.T("commonRestore", "Restore"), IsEnabled = canRecover };
                recoverBtn.Click += async (_, _) =>
                {
                    if (!await WindowsBridge.RecoverVmSnapshotAsync(vmName, snapName))
                        _errorToast.Show(L10n.T("vmSnapshotRecoverFailed", "Failed to recover snapshot."));
                };
                var delBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
                delBtn.Click += async (_, _) =>
                {
                    if (!await WindowsBridge.DeleteVmSnapshotAsync(vmName, snapName))
                        _errorToast.Show(L10n.T("vmSnapshotDeleteFailed", "Failed to delete snapshot."));
                };
                Grid.SetColumn(recoverBtn, 1);
                Grid.SetColumn(delBtn, 2);
                row.Children.Add(recoverBtn);
                row.Children.Add(delBtn);
                panel.Children.Add(row);
            }
        }

        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = $"{L10n.T("vmSnapshots", "Snapshots")} — {vmName}",
            Content = new ScrollViewer { Content = panel, MaxHeight = 420 },
            CloseButtonText = L10n.T("commonClose", "Close"),
        };
        await dialog.ShowAsync();
    }

    private async Task ShowHealthDialogAsync(string vmName)
    {
        var result = await WindowsBridge.GetVmHealthAsync(vmName);
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, MinWidth = 420 };
        if (result.HasValue && result.Value.ValueKind == JsonValueKind.Object)
        {
            var summary = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            summary.Children.Add(DesignTokensHelper.CreateStatusBadge($"Pass: {TryGetLong(result.Value, "pass")}", "positive"));
            summary.Children.Add(DesignTokensHelper.CreateStatusBadge($"Warn: {TryGetLong(result.Value, "warn")}", "warning"));
            summary.Children.Add(DesignTokensHelper.CreateStatusBadge($"Fail: {TryGetLong(result.Value, "fail")}", "danger"));
            panel.Children.Add(summary);

            if (result.Value.TryGetProperty("items", out var items) && items.ValueKind == JsonValueKind.Array)
            {
                foreach (var item in items.EnumerateArray())
                {
                    var level = TryGetString(item, "level");
                    var tone = level.ToLowerInvariant() switch { "pass" => "positive", "warn" => "warning", "fail" => "danger", _ => "neutral" };
                    var row = new StackPanel { Spacing = 2 };
                    row.Children.Add(DesignTokensHelper.CreateStatusBadge($"{level}: {TryGetString(item, "check")}", tone));
                    var reason = TryGetString(item, "reason");
                    if (!string.IsNullOrEmpty(reason))
                        row.Children.Add(new TextBlock { Text = reason, FontSize = DesignTokensHelper.FontCaption, TextWrapping = TextWrapping.Wrap });
                    panel.Children.Add(row);
                }
            }
        }
        else
        {
            panel.Children.Add(DesignTokensHelper.CreateInlineErrorText(L10n.T("vmHealthFailed", "Health check unavailable.")));
        }

        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = $"{L10n.T("vmHealthCheck", "Health")} — {vmName}",
            Content = new ScrollViewer { Content = panel, MaxHeight = 420 },
            CloseButtonText = L10n.T("commonClose", "Close"),
        };
        await dialog.ShowAsync();
    }

    private static FrameworkElement BuildArrayList(JsonElement? element, params string[] fields)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!element.HasValue || element.Value.ValueKind != JsonValueKind.Array || element.Value.GetArrayLength() == 0)
        {
            panel.Children.Add(new TextBlock
            {
                Text = L10n.T("commonEmpty", "No data available"),
                FontSize = DesignTokensHelper.FontBody,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            return panel;
        }
        foreach (var item in element.Value.EnumerateArray())
        {
            var title = fields.Length > 0 ? TryGetString(item, fields[0]) : "";
            var parts = new List<string>();
            for (int i = 1; i < fields.Length; i++)
            {
                var value = TryGetString(item, fields[i]);
                if (!string.IsNullOrWhiteSpace(value)) parts.Add(value);
            }
            var cardPanel = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            cardPanel.Children.Add(new TextBlock { Text = title, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            if (parts.Count > 0)
            {
                cardPanel.Children.Add(new TextBlock
                {
                    Text = string.Join(" · ", parts),
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                    TextWrapping = TextWrapping.Wrap,
                });
            }
            panel.Children.Add(new Border
            {
                Background = DesignTokensHelper.CardBackgroundBrush,
                BorderBrush = DesignTokensHelper.CardStrokeBrush,
                BorderThickness = new Thickness(1),
                CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
                Padding = new Thickness(DesignTokensHelper.SpacingLg, DesignTokensHelper.SpacingMd,
                    DesignTokensHelper.SpacingLg, DesignTokensHelper.SpacingMd),
                Child = cardPanel,
            });
        }
        return panel;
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
