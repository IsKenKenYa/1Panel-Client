using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Automation;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// AI 智能体二级管理对话框集合：渠道配置与配对审批、插件与技能管理（含市场检索）、
/// 以及 Hermes 会话管理（内联重命名与内联删除确认）。
///
/// WinUI 3 同一时刻仅允许打开一个 ContentDialog，因此所有重命名输入、删除/卸载确认与
/// 状态提示均以对话内嵌面板与 InfoBar 呈现，不在打开中的对话框内嵌套第二个 ContentDialog。
/// </summary>
public static class AiAgentSubpagesDialog
{
    private const double DialogContentMinWidth = 500;
    private const double DialogScrollMaxHeight = 460;
    private const double DialogMaxWidth = 760;

    private static readonly string[] DefaultPairingChannelTypes =
    {
        "feishu",
        "telegram",
        "discord",
        "wecom",
        "dingtalk",
        "qqbot",
    };

    // ── 渠道配置与配对审批 ──────────────────────────────────────────────────

    /// <summary>展示智能体渠道状态与内联配对码审批对话框。</summary>
    public static async Task ShowChannelsAsync(
        XamlRoot xamlRoot,
        int agentId,
        string agentName,
        string agentType = "")
    {
        if (xamlRoot == null) return;

        var busy = false;
        var isClosed = false;
        IReadOnlyList<NativeAgentChannelDto> channels = Array.Empty<NativeAgentChannelDto>();

        var statusBar = CreateDialogInfoBar();
        var loadingRing = CreateLoadingRing();
        var refreshButton = CreateCompactButton(L10n.T("commonRefresh", "Refresh"), "\uE72C");

        var listHeader = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        listHeader.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        listHeader.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        listHeader.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        var listTitle = new TextBlock
        {
            Text = L10n.T("aiAgentChannelsTitle", "Agent channels"),
            FontSize = DesignTokensHelper.FontTitle,
            FontWeight = FontWeights.SemiBold,
            VerticalAlignment = VerticalAlignment.Center,
        };
        Grid.SetColumn(listTitle, 0);
        Grid.SetColumn(loadingRing, 1);
        Grid.SetColumn(refreshButton, 2);
        listHeader.Children.Add(listTitle);
        listHeader.Children.Add(loadingRing);
        listHeader.Children.Add(refreshButton);

        var channelsListPanel = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingSm,
        };

        // 内联配对码审批表单：渠道选择、配对码与可选 Account ID。
        var channelTypeCombo = new ComboBox
        {
            Header = L10n.T("aiAgentsChannels", "Channels"),
            HorizontalAlignment = HorizontalAlignment.Stretch,
        };
        PopulateChannelTypes(channelTypeCombo, channels);

        var pairingCodeBox = new TextBox
        {
            Header = L10n.T("aiAgentChannelsPairingCode", "Pairing code"),
            PlaceholderText = L10n.T("aiAgentChannelsPairingCode", "Pairing code"),
            HorizontalAlignment = HorizontalAlignment.Stretch,
        };
        var accountIdBox = new TextBox
        {
            Header = L10n.T("aiAgentChannelsAccountId", "Account ID"),
            PlaceholderText = L10n.T("aiAgentChannelsDefaultAccount", "Default account"),
            HorizontalAlignment = HorizontalAlignment.Stretch,
        };
        var approveButton = CreateCompactButton(
            L10n.T("aiAgentChannelsApprovePairing", "Approve pairing code"),
            "\uE73E");
        approveButton.HorizontalAlignment = HorizontalAlignment.Right;

        var pairingBody = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingSm,
        };
        pairingBody.Children.Add(new TextBlock
        {
            Text = L10n.T("aiAgentChannelsApprovePairing", "Approve pairing code"),
            FontSize = DesignTokensHelper.FontBody,
            FontWeight = FontWeights.SemiBold,
        });
        pairingBody.Children.Add(channelTypeCombo);
        pairingBody.Children.Add(pairingCodeBox);
        pairingBody.Children.Add(accountIdBox);
        pairingBody.Children.Add(approveButton);

        var pairingCard = CreateItemCard(pairingBody);

        var bodyStack = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingMd,
            MinWidth = DialogContentMinWidth,
        };
        bodyStack.Children.Add(statusBar);
        bodyStack.Children.Add(listHeader);
        bodyStack.Children.Add(channelsListPanel);
        bodyStack.Children.Add(pairingCard);

        var scroll = new ScrollViewer
        {
            Content = bodyStack,
            MaxHeight = DialogScrollMaxHeight,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled,
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
        };

        var dialog = CreateModalDialog(
            xamlRoot,
            FormatDialogTitle(L10n.T("aiAgentChannelsTitle", "Agent channels"), agentName),
            scroll);

        void SetBusy(bool value)
        {
            busy = value;
            loadingRing.Visibility = value ? Visibility.Visible : Visibility.Collapsed;
            refreshButton.IsEnabled = !value;
            approveButton.IsEnabled = !value;
        }

        void RenderChannels()
        {
            channelsListPanel.Children.Clear();
            if (channels.Count == 0)
            {
                channelsListPanel.Children.Add(CreateMutedText(L10n.T("commonEmpty", "No data")));
                return;
            }

            foreach (var channel in channels)
            {
                var captured = channel;
                var info = new StackPanel
                {
                    Orientation = Orientation.Vertical,
                    Spacing = DesignTokensHelper.SpacingXs,
                };

                var titleRow = new StackPanel
                {
                    Orientation = Orientation.Horizontal,
                    Spacing = DesignTokensHelper.SpacingSm,
                };
                titleRow.Children.Add(new TextBlock
                {
                    Text = ChannelDisplayName(captured.Type),
                    FontSize = DesignTokensHelper.FontBody,
                    FontWeight = FontWeights.SemiBold,
                    VerticalAlignment = VerticalAlignment.Center,
                });
                titleRow.Children.Add(DesignTokensHelper.CreateStatusBadge(
                    captured.Unavailable
                        ? L10n.T("commonLoadFailedTitle", "Failed to load")
                        : (captured.Enabled
                            ? L10n.T("aiAgentChannelsEnabled", "Enabled")
                            : L10n.T("aiAgentChannelsDisabled", "Disabled")),
                    captured.Unavailable ? "warning" : (captured.Enabled ? "positive" : "neutral")));
                info.Children.Add(titleRow);

                var metaParts = new List<string> { captured.Type };
                if (!string.IsNullOrWhiteSpace(captured.DmPolicy))
                {
                    metaParts.Add($"{L10n.T("aiAgentChannelsDmPolicy", "DM policy")}: {captured.DmPolicy}");
                }
                if (!string.IsNullOrWhiteSpace(captured.AccountId))
                {
                    metaParts.Add($"{L10n.T("aiAgentChannelsAccountId", "Account ID")}: {captured.AccountId}");
                }
                info.Children.Add(CreateMutedText(string.Join(" \u00B7 ", metaParts)));

                if (captured.Unavailable && !string.IsNullOrWhiteSpace(captured.Error))
                {
                    info.Children.Add(new TextBlock
                    {
                        Text = captured.Error,
                        FontSize = DesignTokensHelper.FontCaption,
                        Foreground = DesignTokensHelper.GetSemanticTextBrush("danger"),
                        TextWrapping = TextWrapping.Wrap,
                    });
                }

                var rowGrid = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
                rowGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                rowGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                Grid.SetColumn(info, 0);
                rowGrid.Children.Add(info);

                // 1Panel 上游仅支持非微信渠道的配对码审批。
                if (!captured.Type.Equals("weixin", StringComparison.OrdinalIgnoreCase))
                {
                    var useForPairingButton = CreateCompactButton(
                        L10n.T("aiAgentsApprovePairing", "Approve pairing"),
                        null);
                    useForPairingButton.Click += (_, _) =>
                    {
                        SelectComboTag(channelTypeCombo, captured.Type);
                        accountIdBox.Text = captured.AccountId;
                        pairingCodeBox.Focus(FocusState.Programmatic);
                    };
                    Grid.SetColumn(useForPairingButton, 1);
                    rowGrid.Children.Add(useForPairingButton);
                }

                channelsListPanel.Children.Add(CreateItemCard(rowGrid));
            }
        }

        async Task LoadAsync(bool clearStatus = true)
        {
            if (busy || isClosed) return;
            if (agentId <= 0)
            {
                ShowInfo(statusBar, InfoBarSeverity.Error, L10n.T("commonErrorBadRequest", "Invalid agent ID."));
                return;
            }

            SetBusy(true);
            if (clearStatus) statusBar.IsOpen = false;
            try
            {
                var raw = await WindowsBridge.GetNativeAgentChannelsAsync(agentId, agentType);
                if (isClosed) return;

                var readError = TryExtractReadError(raw, out var payload);
                if (readError != null)
                {
                    channels = Array.Empty<NativeAgentChannelDto>();
                    RenderChannels();
                    ShowInfo(statusBar, InfoBarSeverity.Error, readError);
                    return;
                }

                channels = WindowsBridge.ParseNativeAgentChannels(payload);
                PopulateChannelTypes(channelTypeCombo, channels);
                RenderChannels();
            }
            finally
            {
                if (!isClosed) SetBusy(false);
            }
        }

        async Task ApproveAsync()
        {
            if (busy || isClosed) return;
            var channelType = SelectedComboTag(channelTypeCombo);
            var code = pairingCodeBox.Text.Trim();
            var accountId = accountIdBox.Text.Trim();

            if (string.IsNullOrWhiteSpace(channelType))
            {
                ShowInfo(statusBar, InfoBarSeverity.Warning, L10n.T("commonErrorBadRequest", "Select a channel type."));
                return;
            }
            if (string.IsNullOrWhiteSpace(code))
            {
                ShowInfo(statusBar, InfoBarSeverity.Warning, L10n.T("aiAgentsPairingCodeRequired", "Pairing code is required"));
                return;
            }

            SetBusy(true);
            statusBar.IsOpen = false;
            try
            {
                var res = await WindowsBridge.ApproveNativeAgentChannelPairingAsync(
                    agentId,
                    channelType,
                    code,
                    string.IsNullOrWhiteSpace(accountId) ? null : accountId);
                if (isClosed) return;

                var err = WindowsBridge.ErrorTextOf(res);
                if (err != null)
                {
                    ShowInfo(statusBar, InfoBarSeverity.Error, err);
                    return;
                }

                pairingCodeBox.Text = string.Empty;
                ShowInfo(
                    statusBar,
                    InfoBarSeverity.Success,
                    L10n.T("aiAgentsPairingApproveSuccess", "Pairing approved"));
            }
            finally
            {
                if (!isClosed) SetBusy(false);
            }

            await LoadAsync(clearStatus: false);
        }

        refreshButton.Click += (_, _) => _ = LoadAsync();
        approveButton.Click += (_, _) => _ = ApproveAsync();
        dialog.Opened += (_, _) => _ = LoadAsync();
        dialog.Closed += (_, _) => isClosed = true;

        await dialog.ShowAsync();
    }

    // ── 插件与技能管理（已安装 + 市场检索） ────────────────────────────────

    /// <summary>展示智能体已安装插件或技能列表，以及市场检索与安装面板。</summary>
    public static async Task ShowExtensionsAsync(
        XamlRoot xamlRoot,
        int agentId,
        string agentName,
        string agentType,
        bool pluginsMode)
    {
        if (xamlRoot == null) return;

        var busy = false;
        var isClosed = false;
        var isHermes = agentType.Contains("hermes", StringComparison.OrdinalIgnoreCase);
        string? pendingUninstallKey = null;
        string? activeTaskId = null;
        CancellationTokenSource? taskPollCts = null;
        IReadOnlyList<NativeAgentExtensionDto> installed = Array.Empty<NativeAgentExtensionDto>();
        IReadOnlyList<NativeAgentExtensionDto> market = Array.Empty<NativeAgentExtensionDto>();
        var skillSources = ResolveSkillSources(agentType);

        var statusBar = CreateDialogInfoBar();
        var loadingRing = CreateLoadingRing();
        var refreshButton = CreateCompactButton(L10n.T("commonRefresh", "Refresh"), "\uE72C");

        // 内联后台任务日志面板：插件安装/操作与技能安装提交 taskID 后追踪真实终态，不提前提示成功。
        var taskTitleBlock = new TextBlock
        {
            Text = L10n.T("operationsTaskLogDetailTitle", "Task log"),
            FontSize = DesignTokensHelper.FontBody,
            FontWeight = FontWeights.SemiBold,
            VerticalAlignment = VerticalAlignment.Center,
            TextTrimming = TextTrimming.CharacterEllipsis,
        };
        var taskStatusHost = new ContentControl { VerticalAlignment = VerticalAlignment.Center };
        var taskRefreshButton = CreateCompactButton(L10n.T("commonRefresh", "Refresh"), "\uE72C");
        var taskHeader = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        taskHeader.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        taskHeader.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        taskHeader.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        Grid.SetColumn(taskTitleBlock, 0);
        Grid.SetColumn(taskStatusHost, 1);
        Grid.SetColumn(taskRefreshButton, 2);
        taskHeader.Children.Add(taskTitleBlock);
        taskHeader.Children.Add(taskStatusHost);
        taskHeader.Children.Add(taskRefreshButton);

        var taskLogOutputBox = new TextBox
        {
            IsReadOnly = true,
            AcceptsReturn = true,
            TextWrapping = TextWrapping.Wrap,
            FontFamily = DesignTokensHelper.MonospaceFontFamily,
            FontSize = DesignTokensHelper.FontCaption,
            MaxHeight = 160,
            PlaceholderText = L10n.T("commonLoading", "Waiting for task output..."),
        };
        ScrollViewer.SetVerticalScrollBarVisibility(taskLogOutputBox, ScrollBarVisibility.Auto);

        var taskLogBody = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingXs,
        };
        taskLogBody.Children.Add(taskHeader);
        taskLogBody.Children.Add(taskLogOutputBox);
        var taskLogCard = CreateItemCard(taskLogBody);
        taskLogCard.Visibility = Visibility.Collapsed;

        var installedHeader = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        installedHeader.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        installedHeader.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        installedHeader.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        var installedTitle = new TextBlock
        {
            Text = pluginsMode
                ? L10n.T("aiAgentInstalledPlugins", "Installed Plugins")
                : L10n.T("aiAgentSkillsTitle", "Installed skills"),
            FontSize = DesignTokensHelper.FontTitle,
            FontWeight = FontWeights.SemiBold,
            VerticalAlignment = VerticalAlignment.Center,
        };
        Grid.SetColumn(installedTitle, 0);
        Grid.SetColumn(loadingRing, 1);
        Grid.SetColumn(refreshButton, 2);
        installedHeader.Children.Add(installedTitle);
        installedHeader.Children.Add(loadingRing);
        installedHeader.Children.Add(refreshButton);

        var installedPanel = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingSm,
        };

        // 市场检索区域：插件模式直接按关键词检索，技能模式附带来源 ComboBox。
        var marketTitle = new TextBlock
        {
            Text = pluginsMode
                ? L10n.T("aiAgentPluginMarket", "Plugin Market")
                : L10n.T("aiAgentsSkillSearchHint", "Search skills"),
            FontSize = DesignTokensHelper.FontTitle,
            FontWeight = FontWeights.SemiBold,
        };

        ComboBox? sourceCombo = null;
        if (!pluginsMode)
        {
            sourceCombo = new ComboBox
            {
                MinWidth = 150,
                VerticalAlignment = VerticalAlignment.Center,
            };
            foreach (var source in skillSources)
            {
                sourceCombo.Items.Add(new ComboBoxItem { Content = source, Tag = source });
            }
            sourceCombo.SelectedIndex = 0;
        }

        var searchBox = new TextBox
        {
            PlaceholderText = pluginsMode
                ? L10n.T("aiAgentPluginSearchHint", "Search market plugins")
                : L10n.T("aiAgentsSkillSearchHint", "Search skills"),
            HorizontalAlignment = HorizontalAlignment.Stretch,
            VerticalAlignment = VerticalAlignment.Center,
        };
        var searchButton = CreateCompactButton(L10n.T("commonSearch", "Search"), "\uE721");

        var searchRow = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        var searchCol = 0;
        if (sourceCombo != null)
        {
            searchRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            Grid.SetColumn(sourceCombo, searchCol++);
            searchRow.Children.Add(sourceCombo);
        }
        searchRow.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        Grid.SetColumn(searchBox, searchCol++);
        searchRow.Children.Add(searchBox);
        searchRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        Grid.SetColumn(searchButton, searchCol);
        searchRow.Children.Add(searchButton);

        var marketPanel = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingSm,
        };

        var bodyStack = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingMd,
            MinWidth = DialogContentMinWidth,
        };
        bodyStack.Children.Add(statusBar);
        bodyStack.Children.Add(taskLogCard);
        bodyStack.Children.Add(installedHeader);
        bodyStack.Children.Add(installedPanel);
        bodyStack.Children.Add(marketTitle);
        bodyStack.Children.Add(searchRow);
        bodyStack.Children.Add(marketPanel);

        var scroll = new ScrollViewer
        {
            Content = bodyStack,
            MaxHeight = DialogScrollMaxHeight,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled,
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
        };

        var dialogTitle = pluginsMode
            ? L10n.T("aiAgentPluginsTitle", "Agent Plugins")
            : L10n.T("aiAgentsSkills", "Skills");
        var dialog = CreateModalDialog(
            xamlRoot,
            FormatDialogTitle(dialogTitle, agentName),
            scroll);

        string SelectedSkillSource()
        {
            var tag = sourceCombo != null ? SelectedComboTag(sourceCombo) : "";
            return !string.IsNullOrWhiteSpace(tag)
                ? tag
                : (skillSources.Length > 0 ? skillSources[0] : "official");
        }

        void SetBusy(bool value)
        {
            busy = value;
            loadingRing.Visibility = value ? Visibility.Visible : Visibility.Collapsed;
            refreshButton.IsEnabled = !value;
            searchButton.IsEnabled = !value;
            if (sourceCombo != null) sourceCombo.IsEnabled = !value;
        }

        void RenderInstalled()
        {
            installedPanel.Children.Clear();
            if (installed.Count == 0)
            {
                installedPanel.Children.Add(CreateMutedText(pluginsMode
                    ? L10n.T("commonEmpty", "No data")
                    : L10n.T("aiAgentSkillsEmpty", "No installed skills")));
                return;
            }

            foreach (var item in installed)
            {
                var captured = item;
                var itemKey = pluginsMode ? captured.Id : captured.Name;
                var isConfirmingUninstall = pendingUninstallKey != null
                    && string.Equals(pendingUninstallKey, itemKey, StringComparison.Ordinal);

                var showStatusBadge = pluginsMode || !isHermes;
                var info = BuildExtensionInfo(captured, showStatusBadge: showStatusBadge);
                var actions = new StackPanel
                {
                    Orientation = Orientation.Horizontal,
                    Spacing = DesignTokensHelper.SpacingXs,
                    VerticalAlignment = VerticalAlignment.Center,
                };

                if (pluginsMode)
                {
                    var toggleButton = CreateCompactButton(
                        captured.Enabled
                            ? L10n.T("cronjobsDisableAction", "Disable")
                            : L10n.T("commonEnable", "Enable"),
                        null);
                    toggleButton.IsEnabled = !busy;
                    toggleButton.Click += (_, _) =>
                        _ = OperatePluginAsync(captured, captured.Enabled ? "disable" : "enable");
                    actions.Children.Add(toggleButton);

                    // 内置插件（bundled）仅支持启停，非内置插件开放升级与卸载。
                    if (!captured.Source.Equals("bundled", StringComparison.OrdinalIgnoreCase))
                    {
                        var upgradeButton = CreateCompactButton(
                            L10n.T("aiAgentPluginUpgrade", "Upgrade"),
                            null);
                        upgradeButton.IsEnabled = !busy;
                        upgradeButton.Click += (_, _) => _ = OperatePluginAsync(captured, "update");
                        actions.Children.Add(upgradeButton);

                        var uninstallButton = DesignTokensHelper.CreateDestructiveButton(
                            L10n.T("aiAgentPluginUninstall", "Uninstall"));
                        uninstallButton.IsEnabled = !busy;
                        uninstallButton.Click += (_, _) =>
                        {
                            pendingUninstallKey = isConfirmingUninstall ? null : itemKey;
                            RenderInstalled();
                        };
                        actions.Children.Add(uninstallButton);
                    }
                }
                else if (!isHermes)
                {
                    // OpenClaw 技能仅支持启停，不支持卸载。
                    var toggle = new ToggleSwitch
                    {
                        OnContent = "",
                        OffContent = "",
                        MinWidth = 0,
                        IsOn = captured.Enabled,
                        IsEnabled = !busy,
                        VerticalAlignment = VerticalAlignment.Center,
                    };
                    AutomationProperties.SetName(toggle, captured.Name);
                    var suppressing = false;
                    toggle.Toggled += async (_, _) =>
                    {
                        if (suppressing) return;
                        var targetState = toggle.IsOn;
                        toggle.IsEnabled = false;
                        var ok = await ToggleSkillAsync(captured, targetState);
                        if (!ok && !isClosed)
                        {
                            suppressing = true;
                            toggle.IsOn = !targetState;
                            suppressing = false;
                            toggle.IsEnabled = !busy;
                        }
                    };
                    actions.Children.Add(toggle);
                }
                else if (captured.Uninstallable)
                {
                    // Hermes 技能仅对 uninstallable 条目提供卸载，不支持启停开关。
                    var uninstallButton = DesignTokensHelper.CreateDestructiveButton(
                        L10n.T("aiAgentPluginUninstall", "Uninstall"));
                    uninstallButton.IsEnabled = !busy;
                    uninstallButton.Click += (_, _) =>
                    {
                        pendingUninstallKey = isConfirmingUninstall ? null : itemKey;
                        RenderInstalled();
                    };
                    actions.Children.Add(uninstallButton);
                }

                var topRow = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
                topRow.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                topRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                Grid.SetColumn(info, 0);
                Grid.SetColumn(actions, 1);
                topRow.Children.Add(info);
                topRow.Children.Add(actions);

                var cardContent = new StackPanel
                {
                    Orientation = Orientation.Vertical,
                    Spacing = DesignTokensHelper.SpacingSm,
                };
                cardContent.Children.Add(topRow);

                if (isConfirmingUninstall)
                {
                    var confirmPrompt = pluginsMode
                        ? $"{L10n.T("aiAgentPluginUninstall", "Uninstall")} \"{captured.Name}\"?"
                        : L10n.T("aiAgentSkillsUninstallConfirm", "Uninstall this skill from the agent?");
                    cardContent.Children.Add(BuildInlineConfirmBar(
                        confirmPrompt,
                        L10n.T("aiAgentPluginUninstall", "Uninstall"),
                        isBusy: busy,
                        onConfirm: () =>
                        {
                            if (pluginsMode)
                            {
                                _ = OperatePluginAsync(captured, "uninstall");
                            }
                            else
                            {
                                _ = UninstallSkillAsync(captured);
                            }
                        },
                        onCancel: () =>
                        {
                            pendingUninstallKey = null;
                            RenderInstalled();
                        }));
                }

                installedPanel.Children.Add(CreateItemCard(cardContent));
            }
        }

        void RenderMarket()
        {
            marketPanel.Children.Clear();
            if (market.Count == 0)
            {
                marketPanel.Children.Add(CreateMutedText(pluginsMode
                    ? L10n.T("aiAgentPluginMarketEmpty", "Search the market to find plugins")
                    : L10n.T("commonEmpty", "No data")));
                return;
            }

            foreach (var item in market)
            {
                var captured = item;
                var info = BuildExtensionInfo(captured, showStatusBadge: false);
                var installButton = CreateCompactButton(L10n.T("aiAgentsInstall", "Install"), "\uE896");
                installButton.IsEnabled = !busy;
                installButton.Click += (_, _) => _ = InstallMarketItemAsync(captured);

                var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                Grid.SetColumn(info, 0);
                Grid.SetColumn(installButton, 1);
                row.Children.Add(info);
                row.Children.Add(installButton);

                marketPanel.Children.Add(CreateItemCard(row));
            }
        }

        async Task LoadInstalledAsync(bool clearStatus = true)
        {
            if (busy || isClosed) return;
            if (agentId <= 0)
            {
                ShowInfo(statusBar, InfoBarSeverity.Error, L10n.T("commonErrorBadRequest", "Invalid agent ID."));
                return;
            }

            SetBusy(true);
            if (clearStatus) statusBar.IsOpen = false;
            try
            {
                var raw = pluginsMode
                    ? await WindowsBridge.GetNativeAgentPluginsAsync(agentId)
                    : await WindowsBridge.GetNativeAgentSkillsAsync(agentId);
                if (isClosed) return;

                var readError = TryExtractReadError(raw, out var payload);
                if (readError != null)
                {
                    installed = Array.Empty<NativeAgentExtensionDto>();
                    pendingUninstallKey = null;
                    ShowInfo(statusBar, InfoBarSeverity.Error, readError);
                    return;
                }

                installed = WindowsBridge.ParseNativeAgentExtensions(payload, pluginsMode);
                pendingUninstallKey = null;
            }
            finally
            {
                if (!isClosed)
                {
                    SetBusy(false);
                    RenderInstalled();
                    RenderMarket();
                }
            }
        }

        async Task SearchMarketAsync()
        {
            if (busy || isClosed) return;
            var keyword = searchBox.Text.Trim();
            if (string.IsNullOrWhiteSpace(keyword))
            {
                market = Array.Empty<NativeAgentExtensionDto>();
                RenderMarket();
                return;
            }

            SetBusy(true);
            statusBar.IsOpen = false;
            try
            {
                var raw = pluginsMode
                    ? await WindowsBridge.SearchNativeAgentPluginsAsync(agentId, keyword, 20)
                    : await WindowsBridge.SearchNativeAgentSkillsAsync(agentId, SelectedSkillSource(), keyword);
                if (isClosed) return;

                var readError = TryExtractReadError(raw, out var payload);
                if (readError != null)
                {
                    market = Array.Empty<NativeAgentExtensionDto>();
                    ShowInfo(statusBar, InfoBarSeverity.Error, readError);
                    return;
                }

                market = WindowsBridge.ParseNativeAgentExtensions(payload, pluginsMode);
            }
            finally
            {
                if (!isClosed)
                {
                    SetBusy(false);
                    RenderInstalled();
                    RenderMarket();
                }
            }
        }

        static bool IsTerminalTaskStatus(string status)
        {
            var normalized = status.Trim().ToLowerInvariant();
            return normalized is "success" or "failed" or "canceled" or "cancelled";
        }

        void UpdateTaskStatusBadge(string status)
        {
            var normalized = status.Trim().ToLowerInvariant();
            var tone = normalized switch
            {
                "success" => "positive",
                "failed" or "canceled" or "cancelled" => "danger",
                _ => "info",
            };
            taskStatusHost.Content = DesignTokensHelper.CreateStatusBadge(
                string.IsNullOrWhiteSpace(status) ? "Executing" : status,
                tone);
        }

        async Task<(string Status, string? ReadError)> PollTaskOnceAsync(string taskId)
        {
            var raw = await WindowsBridge.GetTaskLogContentAsync(taskId);
            if (isClosed || !string.Equals(activeTaskId, taskId, StringComparison.Ordinal))
            {
                return ("", null);
            }
            if (raw is not JsonElement el)
            {
                var err = L10n.T("logsTaskDetailLoadFailed", "Failed to load task log content.");
                taskStatusHost.Content = DesignTokensHelper.CreateStatusBadge(
                    L10n.T("commonLoadFailedTitle", "Failed to load"),
                    "warning");
                return ("", err);
            }
            var dto = WindowsBridge.ParseTaskLogContent(el);
            if (!string.IsNullOrWhiteSpace(dto.LoadError))
            {
                taskStatusHost.Content = DesignTokensHelper.CreateStatusBadge(
                    L10n.T("commonLoadFailedTitle", "Failed to load"),
                    "warning");
                return ("", dto.LoadError);
            }
            var status = string.IsNullOrWhiteSpace(dto.TaskStatus) ? "Executing" : dto.TaskStatus;
            UpdateTaskStatusBadge(status);
            taskLogOutputBox.Text = dto.Lines.Count > 0
                ? string.Join(Environment.NewLine, dto.Lines)
                : L10n.T("commonLoading", "Waiting for task output...");
            return (status, null);
        }

        async Task PollTaskLoopAsync(string taskId, string label, CancellationToken ct)
        {
            var consecutiveReadErrors = 0;
            try
            {
                while (!isClosed && !ct.IsCancellationRequested)
                {
                    var (status, readError) = await PollTaskOnceAsync(taskId);
                    if (isClosed || ct.IsCancellationRequested) return;
                    if (!string.IsNullOrWhiteSpace(readError))
                    {
                        consecutiveReadErrors++;
                        ShowInfo(statusBar, InfoBarSeverity.Warning, readError);
                        if (consecutiveReadErrors >= 3)
                        {
                            return;
                        }
                    }
                    else
                    {
                        consecutiveReadErrors = 0;
                        if (IsTerminalTaskStatus(status))
                        {
                            var succeededTask = status.Equals("Success", StringComparison.OrdinalIgnoreCase);
                            ShowInfo(
                                statusBar,
                                succeededTask ? InfoBarSeverity.Success : InfoBarSeverity.Error,
                                succeededTask
                                    ? L10n.T("commonOperationSuccess", "Operation succeeded")
                                    : $"{label}: {status}");
                            if (succeededTask)
                            {
                                await LoadInstalledAsync(clearStatus: false);
                            }
                            return;
                        }
                    }
                    await Task.Delay(1500, ct);
                }
            }
            catch (OperationCanceledException)
            {
                // 对话框关闭或新任务替代时停止轮询。
            }
        }

        void StartTrackingBackgroundTask(string taskId, string label)
        {
            taskPollCts?.Cancel();
            taskPollCts?.Dispose();
            var cts = new CancellationTokenSource();
            taskPollCts = cts;
            activeTaskId = taskId;

            taskTitleBlock.Text = $"{label} ({taskId})";
            UpdateTaskStatusBadge("Executing");
            taskLogOutputBox.Text = L10n.T("commonLoading", "Waiting for task output...");
            taskLogCard.Visibility = Visibility.Visible;
            ShowInfo(
                statusBar,
                InfoBarSeverity.Informational,
                L10n.T("operationsTaskLogDetailTitle", "Background task submitted; tracking execution log..."));

            _ = PollTaskLoopAsync(taskId, label, cts.Token);
        }

        async Task<bool> RunExtensionMutationAsync(
            Func<Task<JsonElement?>> invoke,
            bool clearPendingUninstall = false,
            string? asyncTaskId = null,
            string? asyncTaskLabel = null)
        {
            if (busy || isClosed) return false;
            SetBusy(true);
            statusBar.IsOpen = false;
            var succeeded = false;
            try
            {
                var res = await invoke();
                if (isClosed) return false;

                var err = WindowsBridge.ErrorTextOf(res);
                if (err != null)
                {
                    ShowInfo(statusBar, InfoBarSeverity.Error, err);
                    return false;
                }

                succeeded = true;
                if (clearPendingUninstall) pendingUninstallKey = null;
                if (string.IsNullOrEmpty(asyncTaskId))
                {
                    ShowInfo(statusBar, InfoBarSeverity.Success, L10n.T("commonOperationSuccess", "Operation succeeded"));
                }
            }
            finally
            {
                if (!isClosed) SetBusy(false);
            }

            if (succeeded)
            {
                if (!string.IsNullOrEmpty(asyncTaskId))
                {
                    StartTrackingBackgroundTask(asyncTaskId, asyncTaskLabel ?? L10n.T("operationsTaskLogDetailTitle", "Task"));
                }
                else
                {
                    await LoadInstalledAsync(clearStatus: false);
                }
            }
            else if (!isClosed)
            {
                RenderInstalled();
                RenderMarket();
            }
            return succeeded;
        }

        Task OperatePluginAsync(NativeAgentExtensionDto item, string operate)
        {
            var taskId = Guid.NewGuid().ToString("N");
            return RunExtensionMutationAsync(
                () => WindowsBridge.OperateNativeAgentPluginAsync(
                    agentId, item.Id, operate, taskId),
                clearPendingUninstall: true,
                asyncTaskId: taskId,
                asyncTaskLabel: $"{item.Name} ({operate})");
        }

        Task<bool> ToggleSkillAsync(NativeAgentExtensionDto item, bool enabled)
            => RunExtensionMutationAsync(
                () => WindowsBridge.ToggleNativeAgentSkillAsync(agentId, item.Name, enabled));

        Task UninstallSkillAsync(NativeAgentExtensionDto item)
            => RunExtensionMutationAsync(
                () => WindowsBridge.UninstallNativeAgentSkillAsync(agentId, item.Name),
                clearPendingUninstall: true);

        Task InstallMarketItemAsync(NativeAgentExtensionDto item)
        {
            var taskId = Guid.NewGuid().ToString("N");
            return RunExtensionMutationAsync(() =>
            {
                if (pluginsMode)
                {
                    var packageName = FirstNonEmpty(item.Package, item.Name, item.Id);
                    return WindowsBridge.InstallNativeAgentPluginAsync(agentId, packageName, item.Version, taskId);
                }
                var source = FirstNonEmpty(item.Source, SelectedSkillSource());
                var slug = FirstNonEmpty(item.Slug, item.Name, item.Id);
                return WindowsBridge.InstallNativeAgentSkillAsync(agentId, source, slug, taskId);
            },
            asyncTaskId: taskId,
            asyncTaskLabel: $"{L10n.T("aiAgentsInstall", "Install")} · {FirstNonEmpty(item.Name, item.Id)}");
        }

        if (sourceCombo != null)
        {
            sourceCombo.SelectionChanged += (_, _) =>
            {
                market = Array.Empty<NativeAgentExtensionDto>();
                RenderMarket();
            };
        }

        refreshButton.Click += (_, _) => _ = LoadInstalledAsync();
        searchButton.Click += (_, _) => _ = SearchMarketAsync();
        taskRefreshButton.Click += (_, _) =>
        {
            if (!string.IsNullOrEmpty(activeTaskId))
            {
                _ = PollTaskOnceAsync(activeTaskId);
            }
        };
        dialog.Opened += (_, _) =>
        {
            RenderMarket();
            _ = LoadInstalledAsync();
        };
        dialog.Closed += (_, _) =>
        {
            isClosed = true;
            taskPollCts?.Cancel();
            taskPollCts?.Dispose();
            taskPollCts = null;
        };

        await dialog.ShowAsync();
    }

    // ── Hermes 聊天会话管理 ─────────────────────────────────────────────────

    /// <summary>展示 Hermes 智能体会话列表，提供内联重命名与内联删除确认。</summary>
    public static async Task ShowHermesSessionsAsync(XamlRoot xamlRoot, int agentId, string agentName)
    {
        if (xamlRoot == null) return;

        var busy = false;
        var isClosed = false;
        string? editingSessionId = null;
        string? deletingSessionId = null;
        IReadOnlyList<NativeHermesSessionDto> sessions = Array.Empty<NativeHermesSessionDto>();

        var statusBar = CreateDialogInfoBar();
        var loadingRing = CreateLoadingRing();
        var refreshButton = CreateCompactButton(L10n.T("commonRefresh", "Refresh"), "\uE72C");

        var header = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        var titleBlock = new TextBlock
        {
            Text = L10n.T("aiHermesSessionsTitle", "Chat sessions"),
            FontSize = DesignTokensHelper.FontTitle,
            FontWeight = FontWeights.SemiBold,
            VerticalAlignment = VerticalAlignment.Center,
        };
        Grid.SetColumn(titleBlock, 0);
        Grid.SetColumn(loadingRing, 1);
        Grid.SetColumn(refreshButton, 2);
        header.Children.Add(titleBlock);
        header.Children.Add(loadingRing);
        header.Children.Add(refreshButton);

        var sessionsPanel = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingSm,
        };

        var bodyStack = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingMd,
            MinWidth = DialogContentMinWidth,
        };
        bodyStack.Children.Add(statusBar);
        bodyStack.Children.Add(header);
        bodyStack.Children.Add(sessionsPanel);

        var scroll = new ScrollViewer
        {
            Content = bodyStack,
            MaxHeight = DialogScrollMaxHeight,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled,
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
        };

        var dialog = CreateModalDialog(
            xamlRoot,
            FormatDialogTitle(L10n.T("aiHermesSessionsTitle", "Chat sessions"), agentName),
            scroll);

        void SetBusy(bool value)
        {
            busy = value;
            loadingRing.Visibility = value ? Visibility.Visible : Visibility.Collapsed;
            refreshButton.IsEnabled = !value;
        }

        void RenderSessions()
        {
            sessionsPanel.Children.Clear();
            if (sessions.Count == 0)
            {
                sessionsPanel.Children.Add(CreateMutedText(
                    L10n.T("aiHermesSessionsEmpty", "No chat sessions")));
                return;
            }

            foreach (var session in sessions)
            {
                var captured = session;
                var isEditing = editingSessionId != null
                    && string.Equals(editingSessionId, captured.Id, StringComparison.Ordinal);
                var isDeleting = deletingSessionId != null
                    && string.Equals(deletingSessionId, captured.Id, StringComparison.Ordinal);

                var info = new StackPanel
                {
                    Orientation = Orientation.Vertical,
                    Spacing = DesignTokensHelper.SpacingXs,
                };
                var primaryTitle = FirstNonEmpty(captured.Title, captured.Id);
                var nameBlock = new TextBlock
                {
                    Text = primaryTitle,
                    FontSize = DesignTokensHelper.FontBody,
                    FontWeight = FontWeights.SemiBold,
                    TextTrimming = TextTrimming.CharacterEllipsis,
                    TextWrapping = TextWrapping.NoWrap,
                };
                ToolTipService.SetToolTip(nameBlock, primaryTitle);
                info.Children.Add(nameBlock);

                var metaParts = new List<string>();
                if (!string.IsNullOrWhiteSpace(captured.Model))
                {
                    metaParts.Add(captured.Model);
                }
                if (!string.IsNullOrWhiteSpace(captured.Source))
                {
                    metaParts.Add(captured.Source);
                }
                metaParts.Add($"{captured.MessageCount} {L10n.T("hostAiHermesMessages", "messages")}");
                var activeTime = FormatTimestamp(FirstNonEmpty(captured.LastActive, captured.UpdatedAt));
                if (!string.IsNullOrWhiteSpace(activeTime))
                {
                    metaParts.Add(activeTime);
                }
                info.Children.Add(CreateMutedText(string.Join(" \u00B7 ", metaParts)));

                var actions = new StackPanel
                {
                    Orientation = Orientation.Horizontal,
                    Spacing = DesignTokensHelper.SpacingXs,
                    VerticalAlignment = VerticalAlignment.Center,
                };
                var renameButton = CreateCompactButton(
                    L10n.T("aiHermesSessionsRename", "Rename session"),
                    "\uE8AC");
                renameButton.IsEnabled = !busy;
                renameButton.Click += (_, _) =>
                {
                    deletingSessionId = null;
                    editingSessionId = isEditing ? null : captured.Id;
                    RenderSessions();
                };
                actions.Children.Add(renameButton);

                var deleteButton = DesignTokensHelper.CreateDestructiveButton(
                    L10n.T("commonDelete", "Delete"));
                deleteButton.IsEnabled = !busy;
                deleteButton.Click += (_, _) =>
                {
                    editingSessionId = null;
                    deletingSessionId = isDeleting ? null : captured.Id;
                    RenderSessions();
                };
                actions.Children.Add(deleteButton);

                var topRow = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
                topRow.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                topRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                Grid.SetColumn(info, 0);
                Grid.SetColumn(actions, 1);
                topRow.Children.Add(info);
                topRow.Children.Add(actions);

                var cardContent = new StackPanel
                {
                    Orientation = Orientation.Vertical,
                    Spacing = DesignTokensHelper.SpacingSm,
                };
                cardContent.Children.Add(topRow);

                if (isEditing)
                {
                    var titleInput = new TextBox
                    {
                        Text = captured.Title,
                        PlaceholderText = L10n.T("aiHermesSessionsTitleField", "Session title"),
                        HorizontalAlignment = HorizontalAlignment.Stretch,
                    };
                    var saveButton = CreateCompactButton(L10n.T("commonSave", "Save"), "\uE74E");
                    saveButton.IsEnabled = !busy;
                    saveButton.Click += (_, _) => _ = RenameSessionAsync(captured.Id, titleInput.Text);

                    var cancelEditButton = CreateCompactButton(L10n.T("commonCancel", "Cancel"), null);
                    cancelEditButton.IsEnabled = !busy;
                    cancelEditButton.Click += (_, _) =>
                    {
                        editingSessionId = null;
                        RenderSessions();
                    };

                    var editRow = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
                    editRow.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                    editRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                    editRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                    Grid.SetColumn(titleInput, 0);
                    Grid.SetColumn(saveButton, 1);
                    Grid.SetColumn(cancelEditButton, 2);
                    editRow.Children.Add(titleInput);
                    editRow.Children.Add(saveButton);
                    editRow.Children.Add(cancelEditButton);

                    cardContent.Children.Add(editRow);
                }

                if (isDeleting)
                {
                    cardContent.Children.Add(BuildInlineConfirmBar(
                        L10n.T("aiHermesSessionsDeleteConfirm", "Delete this chat session?"),
                        L10n.T("commonDelete", "Delete"),
                        isBusy: busy,
                        onConfirm: () => _ = DeleteSessionAsync(captured.Id),
                        onCancel: () =>
                        {
                            deletingSessionId = null;
                            RenderSessions();
                        }));
                }

                sessionsPanel.Children.Add(CreateItemCard(cardContent));
            }
        }

        async Task LoadAsync(bool clearStatus = true)
        {
            if (busy || isClosed) return;
            if (agentId <= 0)
            {
                ShowInfo(statusBar, InfoBarSeverity.Error, L10n.T("commonErrorBadRequest", "Invalid agent ID."));
                return;
            }

            SetBusy(true);
            if (clearStatus) statusBar.IsOpen = false;
            try
            {
                var raw = await WindowsBridge.GetNativeHermesSessionsAsync(agentId);
                if (isClosed) return;

                var readError = TryExtractReadError(raw, out var payload);
                if (readError != null)
                {
                    sessions = Array.Empty<NativeHermesSessionDto>();
                    editingSessionId = null;
                    deletingSessionId = null;
                    ShowInfo(statusBar, InfoBarSeverity.Error, readError);
                    return;
                }

                sessions = WindowsBridge.ParseNativeHermesSessions(payload);
                editingSessionId = null;
                deletingSessionId = null;
            }
            finally
            {
                if (!isClosed)
                {
                    SetBusy(false);
                    RenderSessions();
                }
            }
        }

        async Task RunSessionMutationAsync(Func<Task<JsonElement?>> invoke, Action onSuccess)
        {
            if (busy || isClosed) return;
            SetBusy(true);
            statusBar.IsOpen = false;
            var succeeded = false;
            try
            {
                var res = await invoke();
                if (isClosed) return;

                var err = WindowsBridge.ErrorTextOf(res);
                if (err != null)
                {
                    ShowInfo(statusBar, InfoBarSeverity.Error, err);
                    return;
                }

                succeeded = true;
                onSuccess();
                ShowInfo(statusBar, InfoBarSeverity.Success, L10n.T("commonOperationSuccess", "Operation succeeded"));
            }
            finally
            {
                if (!isClosed) SetBusy(false);
            }

            if (succeeded)
            {
                await LoadAsync(clearStatus: false);
            }
            else if (!isClosed)
            {
                RenderSessions();
            }
        }

        Task RenameSessionAsync(string sessionId, string rawTitle)
        {
            var trimmed = rawTitle.Trim();
            if (string.IsNullOrWhiteSpace(trimmed))
            {
                ShowInfo(
                    statusBar,
                    InfoBarSeverity.Warning,
                    L10n.T("aiAgentsNameRequired", "Name is required"));
                return Task.CompletedTask;
            }

            return RunSessionMutationAsync(
                () => WindowsBridge.RenameNativeHermesSessionAsync(agentId, sessionId, trimmed),
                () => editingSessionId = null);
        }

        Task DeleteSessionAsync(string sessionId)
            => RunSessionMutationAsync(
                () => WindowsBridge.DeleteNativeHermesSessionAsync(agentId, sessionId),
                () => deletingSessionId = null);

        refreshButton.Click += (_, _) => _ = LoadAsync();
        dialog.Opened += (_, _) => _ = LoadAsync();
        dialog.Closed += (_, _) => isClosed = true;

        await dialog.ShowAsync();
    }

    // ── 对话框与列表共享视觉辅助 ────────────────────────────────────────────

    private static ContentDialog CreateModalDialog(XamlRoot xamlRoot, string title, FrameworkElement content)
    {
        var dialog = new ContentDialog
        {
            XamlRoot = xamlRoot,
            Title = title,
            Content = content,
            CloseButtonText = L10n.T("commonClose", "Close"),
            DefaultButton = ContentDialogButton.Close,
        };
        dialog.Resources["ContentDialogMaxWidth"] = DialogMaxWidth;
        return dialog;
    }

    private static string FormatDialogTitle(string baseTitle, string agentName)
    {
        return string.IsNullOrWhiteSpace(agentName)
            ? baseTitle
            : $"{baseTitle} \u00B7 {agentName}";
    }

    private static InfoBar CreateDialogInfoBar()
    {
        return new InfoBar
        {
            Severity = InfoBarSeverity.Informational,
            IsClosable = true,
            IsOpen = false,
        };
    }

    private static void ShowInfo(InfoBar bar, InfoBarSeverity severity, string message)
    {
        bar.Severity = severity;
        bar.Message = message;
        bar.IsOpen = true;
    }

    private static ProgressRing CreateLoadingRing()
    {
        return new ProgressRing
        {
            IsActive = true,
            Width = 20,
            Height = 20,
            VerticalAlignment = VerticalAlignment.Center,
            Visibility = Visibility.Collapsed,
        };
    }

    private static Border CreateItemCard(FrameworkElement child)
    {
        return new Border
        {
            Background = DesignTokensHelper.CardBackgroundBrush,
            BorderBrush = DesignTokensHelper.CardStrokeBrush,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
            Padding = new Thickness(DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm,
                DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm),
            Child = child,
        };
    }

    private static Button CreateCompactButton(string label, string? glyph)
    {
        var button = new Button
        {
            Padding = new Thickness(10, 4, 10, 4),
            CornerRadius = new CornerRadius(DesignTokensHelper.ControlCornerRadius),
            VerticalAlignment = VerticalAlignment.Center,
        };
        if (string.IsNullOrEmpty(glyph))
        {
            button.Content = new TextBlock
            {
                Text = label,
                FontSize = DesignTokensHelper.FontCaption,
            };
        }
        else
        {
            button.Content = new StackPanel
            {
                Orientation = Orientation.Horizontal,
                Spacing = 6,
                Children =
                {
                    new FontIcon { Glyph = glyph, FontSize = 13 },
                    new TextBlock
                    {
                        Text = label,
                        FontSize = DesignTokensHelper.FontCaption,
                        VerticalAlignment = VerticalAlignment.Center,
                    },
                },
            };
        }
        return button;
    }

    private static TextBlock CreateMutedText(string text)
    {
        return new TextBlock
        {
            Text = text,
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            TextWrapping = TextWrapping.Wrap,
        };
    }

    private static FrameworkElement BuildExtensionInfo(NativeAgentExtensionDto item, bool showStatusBadge)
    {
        var info = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingXs,
        };

        var titleRow = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
        };
        var nameBlock = new TextBlock
        {
            Text = FirstNonEmpty(item.Name, item.Id),
            FontSize = DesignTokensHelper.FontBody,
            FontWeight = FontWeights.SemiBold,
            TextTrimming = TextTrimming.CharacterEllipsis,
            VerticalAlignment = VerticalAlignment.Center,
        };
        ToolTipService.SetToolTip(nameBlock, nameBlock.Text);
        titleRow.Children.Add(nameBlock);

        if (showStatusBadge)
        {
            titleRow.Children.Add(DesignTokensHelper.CreateStatusBadge(
                item.Enabled
                    ? L10n.T("aiAgentChannelsEnabled", "Enabled")
                    : L10n.T("aiAgentChannelsDisabled", "Disabled"),
                item.Enabled ? "positive" : "neutral"));
        }
        info.Children.Add(titleRow);

        var metaParts = new List<string>();
        if (!string.IsNullOrWhiteSpace(item.Version))
        {
            metaParts.Add($"v{item.Version}");
        }
        if (!string.IsNullOrWhiteSpace(item.Source))
        {
            metaParts.Add(item.Source);
        }
        if (!string.IsNullOrWhiteSpace(item.Package) &&
            !string.Equals(item.Package, item.Name, StringComparison.OrdinalIgnoreCase))
        {
            metaParts.Add(item.Package);
        }
        if (metaParts.Count > 0)
        {
            info.Children.Add(CreateMutedText(string.Join(" \u00B7 ", metaParts)));
        }
        if (!string.IsNullOrWhiteSpace(item.Description))
        {
            info.Children.Add(CreateMutedText(item.Description));
        }

        return info;
    }

    private static Border BuildInlineConfirmBar(
        string message,
        string confirmLabel,
        bool isBusy,
        Action onConfirm,
        Action onCancel)
    {
        var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

        var prompt = new TextBlock
        {
            Text = message,
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.GetSemanticTextBrush("danger"),
            TextWrapping = TextWrapping.Wrap,
            VerticalAlignment = VerticalAlignment.Center,
        };
        var confirmButton = DesignTokensHelper.CreateDestructiveButton(confirmLabel);
        confirmButton.IsEnabled = !isBusy;
        confirmButton.Click += (_, _) => onConfirm();

        var cancelButton = CreateCompactButton(L10n.T("commonCancel", "Cancel"), null);
        cancelButton.IsEnabled = !isBusy;
        cancelButton.Click += (_, _) => onCancel();

        Grid.SetColumn(prompt, 0);
        Grid.SetColumn(confirmButton, 1);
        Grid.SetColumn(cancelButton, 2);
        row.Children.Add(prompt);
        row.Children.Add(confirmButton);
        row.Children.Add(cancelButton);

        return new Border
        {
            Padding = new Thickness(DesignTokensHelper.SpacingSm),
            CornerRadius = new CornerRadius(DesignTokensHelper.ControlCornerRadius),
            BorderBrush = DesignTokensHelper.GetSemanticToneBrush("danger"),
            BorderThickness = new Thickness(1),
            Child = row,
        };
    }

    private static void PopulateChannelTypes(
        ComboBox combo,
        IReadOnlyList<NativeAgentChannelDto> channels)
    {
        var previousTag = SelectedComboTag(combo);
        var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        var orderedTypes = new List<string>();

        foreach (var channel in channels)
        {
            if (!string.IsNullOrWhiteSpace(channel.Type)
                && !channel.Type.Equals("weixin", StringComparison.OrdinalIgnoreCase)
                && seen.Add(channel.Type))
            {
                orderedTypes.Add(channel.Type);
            }
        }
        foreach (var fallback in DefaultPairingChannelTypes)
        {
            if (seen.Add(fallback))
            {
                orderedTypes.Add(fallback);
            }
        }

        combo.Items.Clear();
        var selectedIndex = 0;
        for (var i = 0; i < orderedTypes.Count; i++)
        {
            var type = orderedTypes[i];
            combo.Items.Add(new ComboBoxItem
            {
                Content = $"{ChannelDisplayName(type)} ({type})",
                Tag = type,
            });
            if (!string.IsNullOrEmpty(previousTag) &&
                string.Equals(previousTag, type, StringComparison.OrdinalIgnoreCase))
            {
                selectedIndex = i;
            }
        }

        if (combo.Items.Count > 0)
        {
            combo.SelectedIndex = selectedIndex;
        }
    }

    private static void SelectComboTag(ComboBox combo, string tag)
    {
        for (var i = 0; i < combo.Items.Count; i++)
        {
            if (combo.Items[i] is ComboBoxItem item &&
                item.Tag is string itemTag &&
                string.Equals(itemTag, tag, StringComparison.OrdinalIgnoreCase))
            {
                combo.SelectedIndex = i;
                return;
            }
        }
    }

    private static string SelectedComboTag(ComboBox combo)
    {
        return (combo.SelectedItem as ComboBoxItem)?.Tag as string ?? string.Empty;
    }

    private static string[] ResolveSkillSources(string agentType)
    {
        return agentType.Contains("hermes", StringComparison.OrdinalIgnoreCase)
            ? new[] { "official", "skills-sh" }
            : new[] { "clawhub-global", "clawhub-cn", "skillhub" };
    }

    private static string ChannelDisplayName(string type)
    {
        return type.ToLowerInvariant() switch
        {
            "feishu" => L10n.T("aiAgentChannelsFeishu", "Feishu"),
            "telegram" => L10n.T("aiAgentChannelsTelegram", "Telegram"),
            "discord" => L10n.T("aiAgentChannelsDiscord", "Discord"),
            "wecom" => L10n.T("aiAgentChannelsWecom", "WeCom"),
            "dingtalk" => L10n.T("aiAgentChannelsDingTalk", "DingTalk"),
            "qqbot" => L10n.T("aiAgentChannelsQQBot", "QQ bot"),
            "weixin" => L10n.T("aiAgentChannelsWeixin", "WeChat"),
            _ => type,
        };
    }

    /// <summary>识别通道读调用返回空值或 {success: false, error: ...} 信封。</summary>
    private static string? TryExtractReadError(JsonElement? raw, out JsonElement element)
    {
        if (raw is not JsonElement el)
        {
            element = default;
            return L10n.T("commonLoadFailedTitle", "Failed to load");
        }
        if (el.ValueKind == JsonValueKind.Object &&
            el.TryGetProperty("success", out var okProp) &&
            okProp.ValueKind == JsonValueKind.False)
        {
            element = default;
            return WindowsBridge.ErrorTextOf(raw)
                ?? L10n.T("commonLoadFailedTitle", "Failed to load");
        }
        element = el;
        return null;
    }

    private static string FirstNonEmpty(params string[] values)
    {
        foreach (var value in values)
        {
            if (!string.IsNullOrWhiteSpace(value))
            {
                return value;
            }
        }
        return string.Empty;
    }

    private static string FormatTimestamp(string raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return string.Empty;
        if (DateTimeOffset.TryParse(raw, CultureInfo.InvariantCulture, DateTimeStyles.None, out var parsed))
        {
            return parsed.ToLocalTime().ToString("yyyy-MM-dd HH:mm", CultureInfo.InvariantCulture);
        }

        // 处理 Go 侧 9 位纳秒小数精度时间戳。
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
}
