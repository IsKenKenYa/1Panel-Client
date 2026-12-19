using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;

namespace OnePanelNativeHost;

/// <summary>
/// 主机诊断原生页面：调用 getHostDiagnostics 展示服务端系统诊断摘要，
/// 并支持按需展开 goroutines 堆栈转储。
/// </summary>
public sealed class HostDiagnosticsPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private bool _isBusy;
    private bool _includeGoroutines;

    public HostDiagnosticsPage()
    {
        PageTitle = L10n.T("hostDiagnosticsTitle", "Host Diagnostics");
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
            var raw = await WindowsBridge.GetHostDiagnosticsAsync(_includeGoroutines);
            if (raw == null)
            {
                if (showLoading) SetState(PageState.Error);
                else _errorToast.Show(L10n.T("hostDiagnosticsLoadFailed", "Failed to load host diagnostics."));
                return;
            }

            var dto = WindowsBridge.ParseHostDiagnostics(raw.Value);
            if (!dto.Success)
            {
                if (showLoading)
                {
                    SetState(PageState.Error);
                }
                else
                {
                    _errorToast.Show(string.IsNullOrEmpty(dto.Error)
                        ? L10n.T("hostDiagnosticsLoadFailed", "Failed to load host diagnostics.")
                        : dto.Error);
                }
                return;
            }

            BuildContent(dto);
            SetState(PageState.Content);
        }
        finally
        {
            _isBusy = false;
        }
    }

    private void BuildContent(HostDiagnosticsDto dto)
    {
        var root = new Grid();
        var stack = new StackPanel
        {
            Spacing = DesignTokensHelper.SpacingMd,
            Padding = new Thickness(DesignTokensHelper.SpacingLg),
        };

        var topBar = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
        };
        var backBtn = new Button { Content = L10n.T("operationsCenterTitle", "Operations Center") };
        backBtn.Click += (_, _) => (App.MainWindow as MainWindow)?.NavigateToModule("OperationsCenter");
        topBar.Children.Add(backBtn);

        var goroutineToggle = new ToggleSwitch
        {
            Header = null,
            OnContent = L10n.T("hostDiagnosticsIncludeGoroutines", "Include goroutines"),
            OffContent = L10n.T("hostDiagnosticsIncludeGoroutines", "Include goroutines"),
            IsOn = _includeGoroutines,
            VerticalAlignment = VerticalAlignment.Center,
        };
        goroutineToggle.Toggled += async (_, _) =>
        {
            if (goroutineToggle.IsOn == _includeGoroutines) return;
            _includeGoroutines = goroutineToggle.IsOn;
            await LoadAsync(showLoading: false);
        };
        topBar.Children.Add(goroutineToggle);

        var refreshBtn = new Button
        {
            Content = L10n.T("commonRefresh", "Refresh"),
            VerticalAlignment = VerticalAlignment.Center,
        };
        refreshBtn.Click += async (_, _) => await LoadAsync(showLoading: true);
        topBar.Children.Add(refreshBtn);
        stack.Children.Add(topBar);

        var summaryCard = DesignTokensHelper.CreateSectionCard(
            L10n.T("hostDiagnosticsSummary", "Diagnostics Summary"),
            out var summaryBody,
            moduleBrushKey: "KenPanelModuleOperationsBrush");

        if (dto.SummaryFields.Count > 0)
        {
            foreach (var (key, value) in dto.SummaryFields)
            {
                var row = new Grid { ColumnSpacing = DesignTokensHelper.SpacingMd };
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(220) });
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });

                var keyText = new TextBlock
                {
                    Text = key,
                    FontSize = DesignTokensHelper.FontBody,
                    FontWeight = FontWeights.Medium,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                    TextWrapping = TextWrapping.Wrap,
                };
                var valueText = new TextBlock
                {
                    Text = value,
                    FontFamily = DesignTokensHelper.MonospaceFontFamily,
                    FontSize = DesignTokensHelper.FontMono,
                    TextWrapping = TextWrapping.Wrap,
                    IsTextSelectionEnabled = true,
                };
                Grid.SetColumn(keyText, 0);
                Grid.SetColumn(valueText, 1);
                row.Children.Add(keyText);
                row.Children.Add(valueText);
                summaryBody.Children.Add(row);
            }
        }
        else if (!string.IsNullOrEmpty(dto.SummaryText))
        {
            summaryBody.Children.Add(new TextBox
            {
                IsReadOnly = true,
                AcceptsReturn = true,
                TextWrapping = TextWrapping.Wrap,
                FontFamily = DesignTokensHelper.MonospaceFontFamily,
                FontSize = DesignTokensHelper.FontMono,
                Text = dto.SummaryText,
                MinHeight = 160,
                MaxHeight = 420,
            });
        }
        else
        {
            summaryBody.Children.Add(new TextBlock
            {
                Text = L10n.T("commonEmpty", "No diagnostic summary data available."),
                FontSize = DesignTokensHelper.FontBody,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
            });
        }
        stack.Children.Add(summaryCard);

        if (_includeGoroutines)
        {
            var expander = new Expander
            {
                Header = L10n.T("hostDiagnosticsGoroutines", "Goroutines Dump"),
                HorizontalAlignment = HorizontalAlignment.Stretch,
                HorizontalContentAlignment = HorizontalAlignment.Stretch,
                IsExpanded = true,
                Content = new TextBox
                {
                    IsReadOnly = true,
                    AcceptsReturn = true,
                    Height = 360,
                    FontFamily = DesignTokensHelper.MonospaceFontFamily,
                    FontSize = DesignTokensHelper.FontMono,
                    TextWrapping = TextWrapping.NoWrap,
                    Text = dto.Goroutines ?? "",
                },
            };
            stack.Children.Add(expander);
        }

        root.Children.Add(new ScrollViewer { Content = stack });
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }
}
