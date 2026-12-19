using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 统一运维中心聚合导航页：集中跳转主机资产、主机网络、主机诊断、进程、
/// 运行环境、工具箱、快捷命令、脚本库、分组、终端与安全网关。
/// </summary>
public sealed class OperationsCenterPage : ModulePageBase
{
    private sealed record OperationTile(
        string Tag,
        string Title,
        string Glyph,
        string ModuleBrushKey);

    private static readonly OperationTile[] Tiles =
    {
        new("HostAssets", "Host Assets", "\uE770", "KenPanelModuleOperationsBrush"),
        new("HostNetwork", "Host Network", "\uE839", "KenPanelModuleOperationsBrush"),
        new("HostDiagnostics", "Host Diagnostics", "\uE9D9", "KenPanelModuleOperationsBrush"),
        new("Processes", "Processes", "\uEA37", "KenPanelModuleMonitoringBrush"),
        new("Runtimes", "Runtimes", "\uE950", "KenPanelModuleAppsBrush"),
        new("Toolbox", "Toolbox", "\uE90F", "KenPanelModuleOperationsBrush"),
        new("Commands", "Commands", "\uE945", "KenPanelModuleAiBrush"),
        new("ScriptLibrary", "Script Library", "\uE943", "KenPanelModuleAiBrush"),
        new("Groups", "Groups", "\uE902", "KenPanelModuleSettingsBrush"),
        new("Terminal", "Terminal", "\uE756", "KenPanelModuleTerminalBrush"),
        new("Gateway", "Security Gateway", "\uEA18", "KenPanelModuleFirewallBrush"),
    };

    public OperationsCenterPage()
    {
        PageTitle = L10n.T("operationsCenterTitle", "Operations Center");
    }

    protected override void OnPageShown()
    {
        BuildContent();
        SetState(PageState.Content);
    }

    private void BuildContent()
    {
        var stack = new StackPanel
        {
            Spacing = DesignTokensHelper.SpacingLg,
            Padding = new Thickness(DesignTokensHelper.SpacingLg),
        };

        var card = DesignTokensHelper.CreateSectionCard(
            L10n.T("operationsCenterTitle", "Operations Center"),
            out var body,
            moduleBrushKey: "KenPanelModuleOperationsBrush");

        var grid = new Grid
        {
            ColumnSpacing = DesignTokensHelper.SpacingMd,
            RowSpacing = DesignTokensHelper.SpacingMd,
        };
        const int columnCount = 3;
        for (int c = 0; c < columnCount; c++)
        {
            grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        }

        var rowCount = (Tiles.Length + columnCount - 1) / columnCount;
        for (int r = 0; r < rowCount; r++)
        {
            grid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        }

        for (int i = 0; i < Tiles.Length; i++)
        {
            var tile = Tiles[i];
            var button = CreateTileButton(tile);
            Grid.SetRow(button, i / columnCount);
            Grid.SetColumn(button, i % columnCount);
            grid.Children.Add(button);
        }

        body.Children.Add(grid);
        stack.Children.Add(card);

        ModuleContentPresenter.Content = new ScrollViewer { Content = stack };
    }

    private static Button CreateTileButton(OperationTile tile)
    {
        var row = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingMd,
            VerticalAlignment = VerticalAlignment.Center,
        };

        var iconBadge = new Border
        {
            Width = 36,
            Height = 36,
            CornerRadius = new CornerRadius(DesignTokensHelper.InputCornerRadius),
            Background = DesignTokensHelper.GetModuleBrush(tile.ModuleBrushKey),
            Child = new FontIcon
            {
                Glyph = tile.Glyph,
                FontSize = 16,
                Foreground = new Microsoft.UI.Xaml.Media.SolidColorBrush(Microsoft.UI.Colors.White),
                HorizontalAlignment = HorizontalAlignment.Center,
                VerticalAlignment = VerticalAlignment.Center,
            },
        };

        var labelText = new TextBlock
        {
            Text = tile.Title,
            FontSize = DesignTokensHelper.FontBody,
            FontWeight = FontWeights.SemiBold,
            VerticalAlignment = VerticalAlignment.Center,
            TextTrimming = TextTrimming.CharacterEllipsis,
        };

        row.Children.Add(iconBadge);
        row.Children.Add(labelText);

        var button = new Button
        {
            HorizontalAlignment = HorizontalAlignment.Stretch,
            HorizontalContentAlignment = HorizontalAlignment.Left,
            Padding = new Thickness(DesignTokensHelper.SpacingMd),
            CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
            Content = row,
        };
        button.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateToModule(tile.Tag);
        return button;
    }
}
