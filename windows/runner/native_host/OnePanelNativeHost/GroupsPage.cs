using System;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 通用分组管理原生页面：支持按类型（command、website、host、cronjob、script）查看、创建、重命名与删除分组。
/// </summary>
public sealed class GroupsPage : ModulePageBase
{
    private static readonly string[] GroupTypes = { "command", "website", "host", "cronjob", "script" };
    private readonly ErrorToast _errorToast = new();
    private string _selectedType = "command";
    private bool _isBusy;

    public GroupsPage()
    {
        PageTitle = L10n.T("groupsTitle", "Groups");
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
            var scope = _selectedType is "website" or "cronjob" or "script" ? "agent" : "core";
            var result = await WindowsBridge.ListNativeGroupsAsync(_selectedType, scope);
            if (result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("groupsLoadFailed", "Failed to load groups."));
                return;
            }
            BuildContent(result.Value, scope);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent(JsonElement items, string scope)
    {
        var root = new Grid();
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });

        var header = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
            Padding = new Thickness(DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm,
                DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm),
        };
        var typeCombo = new ComboBox { ItemsSource = GroupTypes, SelectedItem = _selectedType, MinWidth = 160 };
        typeCombo.SelectionChanged += async (_, _) =>
        {
            if (typeCombo.SelectedItem is string t && t != _selectedType)
            {
                _selectedType = t;
                await LoadAsync(showLoading: false);
            }
        };
        var addBtn = new Button
        {
            Content = L10n.T("groupsAdd", "New group"),
            Style = (Style)Application.Current.Resources["AccentButtonStyle"],
        };
        addBtn.Click += async (_, _) => await ShowGroupDialogAsync(null, "", false, scope);
        var refreshBtn = new Button { Content = L10n.T("commonRefresh", "Refresh") };
        refreshBtn.Click += async (_, _) => await LoadAsync(showLoading: true);
        header.Children.Add(typeCombo);
        header.Children.Add(addBtn);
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

        if (items.ValueKind != JsonValueKind.Array || items.GetArrayLength() == 0)
        {
            list.Children.Add(new TextBlock
            {
                Text = L10n.T("groupsEmpty", "No groups found."),
                FontSize = DesignTokensHelper.FontBody,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
        }
        else
        {
            foreach (var group in items.EnumerateArray())
            {
                var id = TryGetLong(group, "id");
                var name = TryGetString(group, "name");
                var isDefault = TryGetBool(group, "isDefault");

                var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                var titleStack = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm, VerticalAlignment = VerticalAlignment.Center };
                titleStack.Children.Add(new TextBlock { Text = name, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
                if (isDefault) titleStack.Children.Add(DesignTokensHelper.CreateStatusBadge(L10n.T("commonDefault", "Default"), "info", showDot: false));
                Grid.SetColumn(titleStack, 0);
                row.Children.Add(titleStack);

                var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs };
                var editBtn = new Button { Content = L10n.T("commonEdit", "Edit") };
                editBtn.Click += async (_, _) => await ShowGroupDialogAsync(id, name, isDefault, scope);
                actions.Children.Add(editBtn);
                if (!isDefault)
                {
                    var delBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
                    delBtn.Click += async (_, _) =>
                    {
                        if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("commonDelete", "Delete"),
                            $"{L10n.T("commonDelete", "Delete")}: {name}?",
                            L10n.T("commonDelete", "Delete"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
                            return;
                        if (!await WindowsBridge.DeleteNativeGroupAsync(id, _selectedType, scope))
                            _errorToast.Show(L10n.T("groupsDeleteFailed", "Failed to delete group."));
                        else await LoadAsync(showLoading: false);
                    };
                    actions.Children.Add(delBtn);
                }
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

    private async Task ShowGroupDialogAsync(long? id, string currentName, bool isDefault, string scope)
    {
        var nameBox = new TextBox { Header = L10n.T("commonName", "Group name"), Text = currentName };
        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = id.HasValue ? L10n.T("commonEdit", "Edit group") : L10n.T("groupsAdd", "New group"),
            Content = nameBox,
            PrimaryButtonText = L10n.T("commonSave", "Save"),
            CloseButtonText = L10n.T("commonCancel", "Cancel"),
        };
        if (await dialog.ShowAsync() != ContentDialogResult.Primary) return;
        var nextName = nameBox.Text.Trim();
        if (string.IsNullOrEmpty(nextName)) return;
        if (!await WindowsBridge.SaveNativeGroupAsync(id, _selectedType, nextName, isDefault, scope))
            _errorToast.Show(L10n.T("groupsSaveFailed", "Failed to save group."));
        else await LoadAsync(showLoading: false);
    }

    private static string TryGetString(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.String ? (p.GetString() ?? "") : "";

    private static bool TryGetBool(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.True;

    private static long TryGetLong(JsonElement el, string prop)
        => el.ValueKind == JsonValueKind.Object && el.TryGetProperty(prop, out var p) && p.ValueKind == JsonValueKind.Number && p.TryGetInt64(out var v) ? v : 0;
}
