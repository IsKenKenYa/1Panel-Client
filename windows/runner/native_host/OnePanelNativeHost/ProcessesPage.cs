using System;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 进程管理原生页面：查看主机进程列表、监听端口、进程详情与终止进程（二次破坏性确认）。
/// </summary>
public sealed class ProcessesPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;
    private string _filterName = "";

    public ProcessesPage()
    {
        PageTitle = L10n.T("processesTitle", "Processes");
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
            var result = await WindowsBridge.GetNativeProcessesAsync(name: _filterName);
            if (result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("processesLoadFailed", "Failed to load processes."));
                return;
            }
            if (result.Value.ValueKind != JsonValueKind.Array)
            {
                SetState(PageState.Error);
                return;
            }
            BuildContent(result.Value);
            SetState(result.Value.GetArrayLength() == 0 ? PageState.Empty : PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent(JsonElement items)
    {
        var root = new Grid();
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });

        var header = new Grid
        {
            ColumnSpacing = DesignTokensHelper.SpacingSm,
            Padding = new Thickness(DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm,
                DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm),
        };
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        var filterBox = new TextBox { PlaceholderText = L10n.T("processesFilterHint", "Filter by process name..."), Text = _filterName };
        var filterBtn = new Button { Content = L10n.T("commonSearch", "Filter") };
        filterBtn.Click += async (_, _) => { _filterName = filterBox.Text.Trim(); await LoadAsync(showLoading: false); };
        var refreshBtn = new Button { Content = L10n.T("commonRefresh", "Refresh") };
        refreshBtn.Click += async (_, _) => await LoadAsync(showLoading: true);
        Grid.SetColumn(filterBox, 0);
        Grid.SetColumn(filterBtn, 1);
        Grid.SetColumn(refreshBtn, 2);
        header.Children.Add(filterBox);
        header.Children.Add(filterBtn);
        header.Children.Add(refreshBtn);
        Grid.SetRow(header, 0);
        root.Children.Add(header);

        var scroll = new ScrollViewer
        {
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled,
            Padding = new Thickness(DesignTokensHelper.SpacingMd, 0,
                DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingMd),
        };
        var list = new StackPanel { Spacing = DesignTokensHelper.SpacingSm };

        foreach (var proc in items.EnumerateArray())
        {
            var pid = TryGetLong(proc, "pid");
            var name = TryGetString(proc, "name");
            var user = TryGetString(proc, "username");
            var status = TryGetString(proc, "status");
            var mem = TryGetString(proc, "memory");
            var cpu = proc.TryGetProperty("cpuPercent", out var cpuProp) && cpuProp.ValueKind == JsonValueKind.Number
                ? cpuProp.GetDouble().ToString("0.0") + "%"
                : "--";

            var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            var head = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            head.Children.Add(new TextBlock { Text = $"{name} (PID {pid})", FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            head.Children.Add(DesignTokensHelper.CreateStatusBadge(status, status.Equals("running", StringComparison.OrdinalIgnoreCase) ? "positive" : "neutral"));
            info.Children.Add(head);
            info.Children.Add(new TextBlock
            {
                Text = $"User: {user} · CPU: {cpu} · Memory: {mem}",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            Grid.SetColumn(info, 0);
            row.Children.Add(info);

            var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs, VerticalAlignment = VerticalAlignment.Center };
            var detailBtn = new Button { Content = L10n.T("commonDetail", "Detail") };
            detailBtn.Click += async (_, _) => await ShowDetailDialogAsync(pid, name);
            var stopBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonStop", "Stop"));
            stopBtn.Click += async (_, _) => await StopProcessAsync(pid, name);
            actions.Children.Add(detailBtn);
            actions.Children.Add(stopBtn);
            Grid.SetColumn(actions, 1);
            row.Children.Add(actions);

            list.Children.Add(new Border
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

        scroll.Content = list;
        Grid.SetRow(scroll, 1);
        root.Children.Add(scroll);
        Grid.SetRow(_errorToast, 1);
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private async Task ShowDetailDialogAsync(long pid, string name)
    {
        var detail = await WindowsBridge.GetNativeProcessDetailAsync(pid);
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingXs, MinWidth = 420 };
        if (detail.HasValue && detail.Value.ValueKind == JsonValueKind.Object)
        {
            var d = detail.Value;
            panel.Children.Add(new TextBlock { Text = $"CMD: {TryGetString(d, "cmdLine")}", FontFamily = DesignTokensHelper.MonospaceFontFamily, FontSize = DesignTokensHelper.FontMono, TextWrapping = TextWrapping.Wrap });
            panel.Children.Add(new TextBlock { Text = $"Threads: {TryGetLong(d, "numThreads")} · Connections: {TryGetLong(d, "numConnections")}", FontSize = DesignTokensHelper.FontCaption });
            panel.Children.Add(new TextBlock { Text = $"RSS: {TryGetLong(d, "rss")} · Start: {TryGetString(d, "startTime")}", FontSize = DesignTokensHelper.FontCaption });
        }
        else
        {
            panel.Children.Add(DesignTokensHelper.CreateInlineErrorText(L10n.T("processesDetailFailed", "Failed to load process detail.")));
        }
        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = $"{name} (PID {pid})",
            Content = new ScrollViewer { Content = panel, MaxHeight = 400 },
            CloseButtonText = L10n.T("commonClose", "Close"),
        };
        await dialog.ShowAsync();
    }

    private async Task StopProcessAsync(long pid, string name)
    {
        if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("commonStop", "Stop"),
            $"Stop process {name} (PID {pid})?",
            L10n.T("commonStop", "Stop"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
            return;
        var res = await WindowsBridge.StopNativeProcessAsync(pid);
        if (res == null) _errorToast.Show(L10n.T("processesStopFailed", "Failed to stop process."));
        else await LoadAsync(showLoading: false);
    }

    private static string TryGetString(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p)
            ? p.ValueKind == JsonValueKind.String ? (p.GetString() ?? "") : p.GetRawText()
            : "";

    private static long TryGetLong(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.Number && p.TryGetInt64(out var v) ? v : 0;
}
