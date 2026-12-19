using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 告警中心原生页面：告警规则、告警日志与通知渠道管理（含启停、删除、清空日志与渠道测试）。
/// </summary>
public sealed class AlertsPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;
    private string _activeTab = "rules";

    public AlertsPage()
    {
        PageTitle = L10n.T("serverModuleAlert", "Alerts");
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
            var rulesTask = WindowsBridge.GetAlertRulesAsync();
            var logsTask = WindowsBridge.GetAlertLogsAsync();
            var channelsTask = WindowsBridge.GetAlertChannelsAsync();
            await Task.WhenAll(rulesTask, logsTask, channelsTask);

            if (rulesTask.Result == null && logsTask.Result == null && channelsTask.Result == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("alertLoadFailed", "Failed to load alerts."));
                return;
            }

            BuildContent(rulesTask.Result, logsTask.Result, channelsTask.Result);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent(JsonElement? rulesRes, JsonElement? logsRes, JsonElement? channelsRes)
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
        var addRuleBtn = new AppBarButton
        {
            Label = L10n.T("alertCreateRule", "New rule"),
            Icon = new FontIcon { Glyph = "\uE710" },
        };
        addRuleBtn.Click += async (_, _) => await ShowCreateRuleDialogAsync();
        var cleanLogsBtn = new AppBarButton
        {
            Label = L10n.T("alertCleanLogs", "Clear logs"),
            Icon = new FontIcon { Glyph = "\uE74D" },
        };
        cleanLogsBtn.Click += async (_, _) => await CleanLogsAsync();
        var refreshBtn = new AppBarButton
        {
            Label = L10n.T("commonRefresh", "Refresh"),
            Icon = new FontIcon { Glyph = "\uE72C" },
        };
        refreshBtn.Click += async (_, _) => await LoadAsync(showLoading: true);
        bar.PrimaryCommands.Add(addRuleBtn);
        bar.PrimaryCommands.Add(cleanLogsBtn);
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
        pivot.Items.Add(new PivotItem { Header = L10n.T("alertTabRules", "Rules"), Tag = "rules", Content = BuildRulesList(rulesRes) });
        pivot.Items.Add(new PivotItem { Header = L10n.T("alertTabLogs", "Logs"), Tag = "logs", Content = BuildLogsList(logsRes) });
        pivot.Items.Add(new PivotItem { Header = L10n.T("alertTabChannels", "Channels"), Tag = "channels", Content = BuildChannelsList(channelsRes) });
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

    private FrameworkElement BuildRulesList(JsonElement? res)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!TryGetItems(res, out var items) || items.GetArrayLength() == 0)
        {
            panel.Children.Add(EmptyText(L10n.T("alertRulesEmpty", "No alert rules configured.")));
            return panel;
        }
        foreach (var rule in items.EnumerateArray())
        {
            var id = TryGetLong(rule, "id");
            var title = TryGetString(rule, "title");
            var type = TryGetString(rule, "type");
            var enabled = TryGetBool(rule, "enabled");
            var tone = TryGetString(rule, "statusTone");

            var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            var head = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            head.Children.Add(new TextBlock { Text = title, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            head.Children.Add(DesignTokensHelper.CreateStatusBadge(type, "info", showDot: false));
            head.Children.Add(DesignTokensHelper.CreateStatusBadge(enabled ? L10n.T("commonEnable", "Enabled") : L10n.T("commonDisabled", "Disabled"), tone));
            info.Children.Add(head);
            info.Children.Add(new TextBlock
            {
                Text = $"{TryGetString(rule, "method")} · {TryGetString(rule, "createdAt")}",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            Grid.SetColumn(info, 0);
            row.Children.Add(info);

            var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs, VerticalAlignment = VerticalAlignment.Center };
            var toggleBtn = new Button { Content = enabled ? L10n.T("commonDisable", "Disable") : L10n.T("commonEnable", "Enable") };
            toggleBtn.Click += async (_, _) =>
            {
                if (!await WindowsBridge.ToggleAlertRuleAsync(id, !enabled))
                    _errorToast.Show(L10n.T("alertToggleFailed", "Failed to toggle alert rule."));
                else await LoadAsync(showLoading: false);
            };
            var delBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
            delBtn.Click += async (_, _) =>
            {
                if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("commonDelete", "Delete"),
                    $"{L10n.T("commonDelete", "Delete")}: {title}?",
                    L10n.T("commonDelete", "Delete"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
                    return;
                if (!await WindowsBridge.DeleteAlertRuleAsync(id))
                    _errorToast.Show(L10n.T("alertDeleteFailed", "Failed to delete alert rule."));
                else await LoadAsync(showLoading: false);
            };
            actions.Children.Add(toggleBtn);
            actions.Children.Add(delBtn);
            Grid.SetColumn(actions, 1);
            row.Children.Add(actions);

            panel.Children.Add(WrapRow(row));
        }
        return panel;
    }

    private FrameworkElement BuildLogsList(JsonElement? res)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!TryGetItems(res, out var items) || items.GetArrayLength() == 0)
        {
            panel.Children.Add(EmptyText(L10n.T("alertLogsEmpty", "No alert logs.")));
            return panel;
        }
        foreach (var log in items.EnumerateArray())
        {
            var stack = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            var head = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            head.Children.Add(new TextBlock { Text = TryGetString(log, "title"), FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            head.Children.Add(DesignTokensHelper.CreateStatusBadge(TryGetString(log, "status"), TryGetString(log, "statusTone")));
            stack.Children.Add(head);
            stack.Children.Add(new TextBlock
            {
                Text = TryGetString(log, "message"),
                FontSize = DesignTokensHelper.FontCaption,
                TextWrapping = TextWrapping.Wrap,
            });
            stack.Children.Add(new TextBlock
            {
                Text = $"{TryGetString(log, "method")} · {TryGetString(log, "createdAt")}",
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
            panel.Children.Add(WrapRow(stack));
        }
        return panel;
    }

    private FrameworkElement BuildChannelsList(JsonElement? res)
    {
        var panel = new StackPanel { Spacing = DesignTokensHelper.SpacingSm, Margin = new Thickness(0, DesignTokensHelper.SpacingSm, 0, 0) };
        if (!res.HasValue || res.Value.ValueKind != JsonValueKind.Array || res.Value.GetArrayLength() == 0)
        {
            panel.Children.Add(EmptyText(L10n.T("alertChannelsEmpty", "No notification channels configured.")));
            return panel;
        }
        foreach (var channel in res.Value.EnumerateArray())
        {
            var id = TryGetLong(channel, "id");
            var title = TryGetString(channel, "title");
            var type = TryGetString(channel, "type");
            var enabled = TryGetBool(channel, "enabled");

            var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

            var info = new StackPanel { Spacing = DesignTokensHelper.SpacingXs };
            var head = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingSm };
            head.Children.Add(new TextBlock { Text = title, FontSize = DesignTokensHelper.FontBody, FontWeight = FontWeights.SemiBold });
            head.Children.Add(DesignTokensHelper.CreateStatusBadge(type, "info", showDot: false));
            head.Children.Add(DesignTokensHelper.CreateStatusBadge(enabled ? L10n.T("commonEnable", "Enabled") : L10n.T("commonDisabled", "Disabled"), enabled ? "positive" : "neutral"));
            info.Children.Add(head);
            info.Children.Add(new TextBlock
            {
                Text = TryGetString(channel, "configSummary"),
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                TextTrimming = TextTrimming.CharacterEllipsis,
            });
            Grid.SetColumn(info, 0);
            row.Children.Add(info);

            var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = DesignTokensHelper.SpacingXs, VerticalAlignment = VerticalAlignment.Center };
            if (TryGetBool(channel, "supportsTest"))
            {
                var testBtn = new Button { Content = L10n.T("commonTest", "Test") };
                testBtn.Click += async (_, _) =>
                {
                    var result = await WindowsBridge.TestAlertChannelAsync(new Dictionary<string, object?>
                    {
                        ["id"] = id,
                        ["type"] = type,
                        ["title"] = title,
                    });
                    if (result == null || !TryGetBool(result.Value, "success"))
                    {
                        _errorToast.Show(result.HasValue ? TryGetString(result.Value, "message") : L10n.T("alertTestFailed", "Channel test failed."));
                    }
                };
                actions.Children.Add(testBtn);
            }
            var toggleBtn = new Button { Content = enabled ? L10n.T("commonDisable", "Disable") : L10n.T("commonEnable", "Enable") };
            toggleBtn.Click += async (_, _) =>
            {
                if (!await WindowsBridge.ToggleAlertChannelAsync(id, !enabled))
                    _errorToast.Show(L10n.T("alertToggleFailed", "Failed to toggle channel."));
                else await LoadAsync(showLoading: false);
            };
            var delBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("commonDelete", "Delete"));
            delBtn.Click += async (_, _) =>
            {
                if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("commonDelete", "Delete"),
                    $"{L10n.T("commonDelete", "Delete")}: {title}?",
                    L10n.T("commonDelete", "Delete"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
                    return;
                if (!await WindowsBridge.DeleteAlertChannelAsync(id))
                    _errorToast.Show(L10n.T("alertDeleteFailed", "Failed to delete channel."));
                else await LoadAsync(showLoading: false);
            };
            actions.Children.Add(toggleBtn);
            actions.Children.Add(delBtn);
            Grid.SetColumn(actions, 1);
            row.Children.Add(actions);

            panel.Children.Add(WrapRow(row));
        }
        return panel;
    }

    private async Task ShowCreateRuleDialogAsync()
    {
        var titleBox = new TextBox { Header = L10n.T("commonTitle", "Title"), PlaceholderText = "High CPU" };
        var typeBox = new TextBox { Header = L10n.T("commonType", "Type"), Text = "cpu" };
        var methodsBox = new TextBox { Header = L10n.T("alertMethods", "Methods (comma separated)"), Text = "email" };
        var countBox = new TextBox { Header = L10n.T("alertThreshold", "Threshold"), Text = "85" };
        var intervalBox = new TextBox { Header = L10n.T("alertInterval", "Interval (minutes)"), Text = "10" };
        var errorText = DesignTokensHelper.CreateInlineErrorText();

        var form = new StackPanel { Spacing = DesignTokensHelper.SpacingSm };
        form.Children.Add(titleBox);
        form.Children.Add(typeBox);
        form.Children.Add(methodsBox);
        form.Children.Add(countBox);
        form.Children.Add(intervalBox);
        form.Children.Add(errorText);

        var dialog = new ContentDialog
        {
            XamlRoot = XamlRoot,
            Title = L10n.T("alertCreateRule", "New alert rule"),
            Content = form,
            PrimaryButtonText = L10n.T("commonCreate", "Create"),
            CloseButtonText = L10n.T("commonCancel", "Cancel"),
        };
        if (await dialog.ShowAsync() != ContentDialogResult.Primary) return;

        var methods = new List<object>();
        foreach (var m in methodsBox.Text.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries))
            methods.Add(m);

        var err = await WindowsBridge.CreateAlertRuleAsync(new Dictionary<string, object?>
        {
            ["type"] = typeBox.Text.Trim(),
            ["title"] = titleBox.Text.Trim(),
            ["methods"] = methods,
            ["count"] = int.TryParse(countBox.Text.Trim(), out var c) ? c : 85,
            ["interval"] = int.TryParse(intervalBox.Text.Trim(), out var iv) ? iv : 10,
            ["sendCount"] = 1,
        });
        if (err != null) _errorToast.Show(err);
        else await LoadAsync(showLoading: false);
    }

    private async Task CleanLogsAsync()
    {
        if (!await ConfirmDialog.ShowAsync(XamlRoot, L10n.T("alertCleanLogs", "Clear logs"),
            L10n.T("alertCleanLogsConfirm", "Delete all alert logs?"),
            L10n.T("commonConfirm", "Confirm"), L10n.T("commonCancel", "Cancel"), isDestructive: true))
            return;
        if (!await WindowsBridge.CleanAlertLogsAsync())
            _errorToast.Show(L10n.T("alertCleanLogsFailed", "Failed to clear alert logs."));
        else await LoadAsync(showLoading: false);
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

    private static TextBlock EmptyText(string text) => new()
    {
        Text = text,
        FontSize = DesignTokensHelper.FontBody,
        Foreground = DesignTokensHelper.SecondaryTextBrush,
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
