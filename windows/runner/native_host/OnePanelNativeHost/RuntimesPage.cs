using System;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 运行环境管理原生页面：PHP/Node/Java/Go/Python/.NET 环境列表、同步状态、启停重启、备注与依赖检查后删除。
/// </summary>
public sealed class RuntimesPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;

    public RuntimesPage()
    {
        PageTitle = L10n.T("runtimesTitle", "Runtimes");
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
            var result = await WindowsBridge.GetRuntimesAsync();
            if (result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("runtimesLoadFailed", "Failed to load runtimes."));
                return;
            }
            if (result.Value.ValueKind != JsonValueKind.Array || result.Value.GetArrayLength() == 0)
            {
                SetState(PageState.Empty);
                return;
            }
            BuildContent(result.Value);
            SetState(PageState.Content);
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

        var bar = new CommandBar
        {
            HorizontalAlignment = HorizontalAlignment.Left,
            DefaultLabelPosition = CommandBarDefaultLabelPosition.Right,
            Background = null,
        };
        var syncBtn = new AppBarButton { Label = L10n.T("commonSync", "Sync"), Icon = new FontIcon { Glyph = "\uE895" } };
        syncBtn.Click += async (_, _) => { await WindowsBridge.SyncNativeRuntimesAsync(); await LoadAsync(showLoading: false); };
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
        var list = new StackPanel { Spacing = DesignTokensHelper.SpacingSm };

        foreach (var rt in items.EnumerateArray())
        {
            var id = TryGetLong(rt, "id");
            var name = TryGetString(rt, "name");
            var type = TryGetString(rt, "type");
            var version = TryGetString(rt, "version");
            var status = TryGetString(rt, "status");
            var tone = status.Equals("normal", StringComparison.OrdinalIgnoreCase) ||
                       status.Equals("running", StringComparison.OrdinalIgnoreCase)
                ? "positive"
                : status.Equals("error", StringComparison.OrdinalIgnoreCase) ? "danger" : "warning";

            var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            var head = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            head.Children.Add(new TextBlock { Text = name, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            head.Children.Add(DesignTokensHelper.CreateStatusBadge($"{type} {version}".Trim(), "info", showDot: false));
            head.Children.Add(DesignTokensHelper.CreateStatusBadge(status, tone));
            info.Children.Add(head);
            info.Children.Add(new TextBlock
            {
                Text = $"{TryGetString(rt, "image")} · {TryGetString(rt, "containerStatus")} · {TryGetString(rt, "remark")}",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                TextTrimming = TextTrimming.CharacterEllipsis,
            });
            Grid.SetColumn(info, 0);
            row.Children.Add(info);

            var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs, VerticalAlignment = VerticalAlignment.Center };
            AddOperateBtn(actions, id, "start", L10n.T("commonStart", "Start"));
            AddOperateBtn(actions, id, "stop", L10n.T("commonStop", "Stop"));
            AddOperateBtn(actions, id, "restart", L10n.T("commonRestart", "Restart"));
            var delBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
            delBtn.Click += async (_, _) => await ConfirmDeleteAsync(id, name);
            actions.Children.Add(delBtn);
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

    private void AddOperateBtn(StackPanel panel, long id, string op, string label)
    {
        var btn = new Button { Content = label };
        btn.Click += async (_, _) =>
        {
            if (!await WindowsBridge.OperateRuntimeAsync(id, op))
                _errorToast.Show(L10n.T("runtimeOperateFailed", "Runtime operation failed."));
            else await LoadAsync(showLoading: false);
        };
        panel.Children.Add(btn);
    }

    private async Task ConfirmDeleteAsync(long id, string name)
    {
        var deps = await WindowsBridge.CheckNativeRuntimeDeleteAsync(id);
        if (deps.HasValue && deps.Value.ValueKind == JsonValueKind.Array && deps.Value.GetArrayLength() > 0)
        {
            var names = string.Join(", ", EnumerateStrings(deps.Value));
            _errorToast.Show($"{name}: {L10n.T("runtimeDeleteBlocked", "Used by")}: {names}");
            return;
        }
        if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("commonDelete", "Delete"),
            $"{L10n.T("commonDelete", "Delete")}: {name}?",
            L10n.T("commonDelete", "Delete"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
            return;
        var res = await WindowsBridge.DeleteNativeRuntimeAsync(id);
        if (res == null) _errorToast.Show(L10n.T("runtimeDeleteFailed", "Failed to delete runtime."));
        else await LoadAsync(showLoading: false);
    }

    private static System.Collections.Generic.List<string> EnumerateStrings(JsonElement array)
    {
        var list = new System.Collections.Generic.List<string>();
        foreach (var item in array.EnumerateArray())
        {
            if (item.ValueKind == JsonValueKind.String && item.GetString() is { } s) list.Add(s);
        }
        return list;
    }

    private static string TryGetString(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p)
            ? p.ValueKind == JsonValueKind.String ? (p.GetString() ?? "") : p.GetRawText()
            : "";

    private static long TryGetLong(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.Number && p.TryGetInt64(out var v) ? v : 0;
}
