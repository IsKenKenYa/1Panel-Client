using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 主机资产管理原生页面：SSH 主机列表、新增编辑、连接测试、删除与打开远程终端。
/// </summary>
public sealed class HostAssetsPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;

    public HostAssetsPage()
    {
        PageTitle = L10n.T("hostAssetsTitle", "Host Assets");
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
            var result = await WindowsBridge.GetNativeHostAssetsAsync();
            if (result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("hostAssetsLoadFailed", "Failed to load host assets."));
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

    private void BuildContent(JsonElement response)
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
        var addBtn = new AppBarButton { Label = L10n.T("commonAdd", "Add host"), Icon = new FontIcon { Glyph = "\uE710" } };
        addBtn.Click += async (_, _) => await ShowHostFormDialogAsync();
        var networkBtn = new AppBarButton { Label = L10n.T("hostNetworkTitle", "Host Network"), Icon = new FontIcon { Glyph = "\uE839" } };
        networkBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.OpenHostNetwork();
        var usersBtn = new AppBarButton { Label = L10n.T("hostUsersTitle", "Host Users"), Icon = new FontIcon { Glyph = "\uE716" } };
        usersBtn.Click += async (_, _) => await ShowHostUsersDialogAsync();
        var refreshBtn = new AppBarButton { Label = L10n.T("commonRefresh", "Refresh"), Icon = new FontIcon { Glyph = "\uE72C" } };
        refreshBtn.Click += async (_, _) => await LoadAsync(showLoading: true);
        bar.PrimaryCommands.Add(addBtn);
        bar.PrimaryCommands.Add(networkBtn);
        bar.PrimaryCommands.Add(usersBtn);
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

        if (!response.TryGetProperty("items", out var items) ||
            items.ValueKind != JsonValueKind.Array ||
            items.GetArrayLength() == 0)
        {
            list.Children.Add(new TextBlock
            {
                Text = L10n.T("hostAssetsEmpty", "No SSH host assets configured."),
                FontSize = DesignTokensHelper.FontBody,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
        }
        else
        {
            foreach (var host in items.EnumerateArray())
            {
                var id = TryGetLong(host, "id");
                var name = TryGetString(host, "name");
                var addr = TryGetString(host, "addr");
                var port = TryGetLong(host, "port");
                var user = TryGetString(host, "user");
                var desc = TryGetString(host, "description");

                var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
                info.Children.Add(new TextBlock { Text = name, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
                info.Children.Add(new TextBlock
                {
                    Text = string.IsNullOrEmpty(desc) ? $"{user}@{addr}:{port}" : $"{user}@{addr}:{port} · {desc}",
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                    FontFamily = DesignTokensHelper.MonospaceFontFamily,
                });
                Grid.SetColumn(info, 0);
                row.Children.Add(info);

                var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs, VerticalAlignment = VerticalAlignment.Center };
                var termBtn = new Button { Content = L10n.T("serverModuleTerminal", "Terminal") };
                termBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.OpenTerminal(id, name);
                var testBtn = new Button { Content = L10n.T("commonTest", "Test") };
                testBtn.Click += async (_, _) =>
                {
                    var res = await WindowsBridge.TestNativeHostAssetAsync(new Dictionary<string, object?> { ["id"] = id });
                    if (res == null || res.Value.ValueKind == JsonValueKind.False)
                        _errorToast.Show(L10n.T("hostAssetsTestFailed", "Connection test failed."));
                };
                var delBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
                delBtn.Click += async (_, _) =>
                {
                    if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("commonDelete", "Delete"),
                        $"{L10n.T("commonDelete", "Delete")}: {name}?",
                        L10n.T("commonDelete", "Delete"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
                        return;
                    var res = await WindowsBridge.DeleteNativeHostAssetsAsync(new List<long> { id });
                    if (res == null) _errorToast.Show(L10n.T("hostAssetsDeleteFailed", "Failed to delete host."));
                    else await LoadAsync(showLoading: false);
                };
                actions.Children.Add(termBtn);
                actions.Children.Add(testBtn);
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
        }

        scroll.Content = list;
        Grid.SetRow(scroll, 1);
        root.Children.Add(scroll);
        Grid.SetRow(_errorToast, 1);
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private async Task ShowHostUsersDialogAsync()
    {
        if (XamlRoot == null) return;
        var res = await WindowsBridge.GetHostUsersAsync();
        if (res == null)
        {
            _errorToast.Show(L10n.T("hostUsersLoadFailed", "Failed to load host users."));
            return;
        }
        var users = WindowsBridge.ParseHostUsers(res.Value);
        var list = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
        if (users.Count == 0)
        {
            list.Children.Add(new TextBlock
            {
                Text = L10n.T("hostUsersEmpty", "No host users returned."),
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
        }
        else
        {
            foreach (var u in users)
            {
                list.Children.Add(new TextBlock
                {
                    Text = u,
                    FontFamily = DesignTokensHelper.MonospaceFontFamily,
                    FontSize = DesignTokensHelper.FontBody,
                });
            }
        }
        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = $"{L10n.T("hostUsersTitle", "Host Users")} ({users.Count})",
            Content = new ScrollViewer { Content = list, MaxHeight = 360 },
            CloseButtonText = L10n.T("commonClose", "Close"),
        };
        await dialog.ShowAsync();
    }

    private async Task ShowHostFormDialogAsync()
    {
        var nameBox = new TextBox { Header = L10n.T("commonName", "Name"), PlaceholderText = "prod-node-1" };
        var addrBox = new TextBox { Header = L10n.T("hostAddress", "Address"), PlaceholderText = "127.0.0.1" };
        var portBox = new TextBox { Header = L10n.T("commonPort", "Port"), Text = "22" };
        var userBox = new TextBox { Header = L10n.T("commonUser", "User"), Text = "root" };
        var passwordBox = new PasswordBox { Header = L10n.T("commonPassword", "Password") };
        var descBox = new TextBox { Header = L10n.T("commonDescription", "Description") };
        var form = new StackPanel { Spacing = DesignTokensHelper.SpacingSm };
        form.Children.Add(nameBox);
        form.Children.Add(addrBox);
        form.Children.Add(portBox);
        form.Children.Add(userBox);
        form.Children.Add(passwordBox);
        form.Children.Add(descBox);

        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = L10n.T("hostAssetsAdd", "Add SSH Host"),
            Content = form,
            PrimaryButtonText = L10n.T("commonSave", "Save"),
            CloseButtonText = L10n.T("commonCancel", "Cancel"),
        };
        if (await dialog.ShowAsync() != ContentDialogResult.Primary) return;
        if (!int.TryParse(portBox.Text.Trim(), out var port)) port = 22;

        var res = await WindowsBridge.SaveNativeHostAssetAsync(new Dictionary<string, object?>
        {
            ["name"] = nameBox.Text.Trim(),
            ["addr"] = addrBox.Text.Trim(),
            ["port"] = port,
            ["user"] = userBox.Text.Trim(),
            ["authMode"] = "password",
            ["password"] = passwordBox.Password,
            ["rememberPassword"] = true,
            ["description"] = descBox.Text.Trim(),
        });
        if (res == null) _errorToast.Show(L10n.T("hostAssetsSaveFailed", "Failed to save host asset."));
        else await LoadAsync(showLoading: false);
    }

    private static string TryGetString(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p)
            ? p.ValueKind == JsonValueKind.String ? (p.GetString() ?? "") : p.GetRawText()
            : "";

    private static long TryGetLong(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.Number && p.TryGetInt64(out var v) ? v : 0;
}
