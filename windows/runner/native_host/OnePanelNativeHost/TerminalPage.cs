using System;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Input;
using Windows.System;

namespace OnePanelNativeHost;

/// <summary>
/// 宿主与 SSH 终端原生页面：经 Dart openNativeHostTerminal/read/write/resize/close 通道
/// 连接当前主机或指定主机资产，使用 Cascadia Code 等宽字体显示输出。
/// </summary>
public sealed class TerminalPage : ModulePageBase
{
    private readonly ErrorToast _errorToast = new();
    private DispatcherTimer? _pollTimer;
    private string? _sessionId;
    private long? _hostId;
    private string _hostLabel = "Local Host";
    private TextBox? _outputBox;
    private TextBox? _inputBox;
    private TextBlock? _statusText;
    private bool _isConnecting;

    public TerminalPage()
    {
        PageTitle = L10n.T("serverModuleTerminal", "Terminal");
        Unloaded += (_, _) => _ = CloseSessionAsync();
    }

    public void BindHost(long? hostId, string label)
    {
        _hostId = hostId;
        _hostLabel = string.IsNullOrWhiteSpace(label) ? "Local Host" : label;
    }

    protected override void OnPageShown()
    {
        BuildUI();
        SetState(PageState.Content);
    }

    protected override async void OnRefreshClicked()
    {
        await CloseSessionAsync();
        await ConnectAsync();
    }

    private void BuildUI()
    {
        var root = new Grid();
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

        var toolbar = new Grid
        {
            ColumnSpacing = DesignTokensHelper.SpacingSm,
            Padding = new Thickness(DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm,
                DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm),
        };
        toolbar.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        toolbar.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        toolbar.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

        _statusText = new TextBlock
        {
            Text = $"{_hostLabel} — {L10n.T("terminalDisconnected", "Disconnected")}",
            FontSize = DesignTokensHelper.FontBody,
            VerticalAlignment = VerticalAlignment.Center,
        };
        var connectBtn = new Button
        {
            Content = L10n.T("terminalConnect", "Connect"),
            Style = (Style)Application.Current.Resources["AccentButtonStyle"],
        };
        connectBtn.Click += async (_, _) => await ConnectAsync();
        var disconnectBtn = DesignTokensHelper.CreateDestructiveButton(L10n.T("terminalDisconnect", "Disconnect"));
        disconnectBtn.Click += async (_, _) => await CloseSessionAsync();
        Grid.SetColumn(_statusText, 0);
        Grid.SetColumn(connectBtn, 1);
        Grid.SetColumn(disconnectBtn, 2);
        toolbar.Children.Add(_statusText);
        toolbar.Children.Add(connectBtn);
        toolbar.Children.Add(disconnectBtn);
        Grid.SetRow(toolbar, 0);
        root.Children.Add(toolbar);

        _outputBox = new TextBox
        {
            IsReadOnly = true,
            AcceptsReturn = true,
            FontFamily = DesignTokensHelper.MonospaceFontFamily,
            FontSize = DesignTokensHelper.FontMono,
            TextWrapping = TextWrapping.NoWrap,
            Margin = new Thickness(DesignTokensHelper.SpacingMd, 0,
                DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm),
        };
        ScrollViewer.SetVerticalScrollBarVisibility(_outputBox, ScrollBarVisibility.Auto);
        ScrollViewer.SetHorizontalScrollBarVisibility(_outputBox, ScrollBarVisibility.Auto);
        Grid.SetRow(_outputBox, 1);
        root.Children.Add(_outputBox);

        var inputBar = new Grid
        {
            ColumnSpacing = DesignTokensHelper.SpacingSm,
            Padding = new Thickness(DesignTokensHelper.SpacingMd, 0,
                DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingMd),
        };
        inputBar.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        inputBar.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

        _inputBox = new TextBox
        {
            PlaceholderText = L10n.T("terminalInputHint", "Enter command and press Enter"),
            FontFamily = DesignTokensHelper.MonospaceFontFamily,
            FontSize = DesignTokensHelper.FontMono,
        };
        _inputBox.KeyDown += async (_, e) =>
        {
            if (e.Key == VirtualKey.Enter)
            {
                e.Handled = true;
                await SendInputAsync();
            }
        };
        var sendBtn = new Button { Content = L10n.T("commonSend", "Send") };
        sendBtn.Click += async (_, _) => await SendInputAsync();
        Grid.SetColumn(_inputBox, 0);
        Grid.SetColumn(sendBtn, 1);
        inputBar.Children.Add(_inputBox);
        inputBar.Children.Add(sendBtn);
        Grid.SetRow(inputBar, 2);
        root.Children.Add(inputBar);

        Grid.SetRow(_errorToast, 1);
        AttachToast(root, _errorToast);
        ModuleContentPresenter.Content = root;
    }

    private async Task ConnectAsync()
    {
        if (_isConnecting) return;
        _isConnecting = true;
        try
        {
            await CloseSessionAsync();
            var res = await WindowsBridge.OpenNativeHostTerminalAsync(_hostId);
            var id = res.HasValue && res.Value.ValueKind == JsonValueKind.String ? res.Value.GetString() : null;
            if (string.IsNullOrEmpty(id))
            {
                _errorToast.Show(L10n.T("terminalConnectFailed", "Failed to open terminal session."));
                return;
            }
            _sessionId = id;
            if (_statusText != null) _statusText.Text = $"{_hostLabel} — {L10n.T("terminalConnected", "Connected")}";
            await WindowsBridge.ResizeNativeHostTerminalAsync(id, 100, 30);

            _pollTimer = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(350) };
            _pollTimer.Tick += async (_, _) => await PollOutputAsync();
            _pollTimer.Start();
        }
        finally
        {
            _isConnecting = false;
        }
    }

    private async Task PollOutputAsync()
    {
        if (_sessionId == null) return;
        var res = await WindowsBridge.ReadNativeHostTerminalAsync(_sessionId);
        if (!res.HasValue || res.Value.ValueKind != JsonValueKind.Object) return;
        if (_outputBox != null && res.Value.TryGetProperty("text", out var textProp) && textProp.ValueKind == JsonValueKind.String)
        {
            _outputBox.Text = textProp.GetString() ?? "";
        }
        if (res.Value.TryGetProperty("closed", out var closedProp) && closedProp.ValueKind == JsonValueKind.True)
        {
            var status = res.Value.TryGetProperty("status", out var s) && s.ValueKind == JsonValueKind.String ? s.GetString() : "Closed";
            if (_statusText != null) _statusText.Text = $"{_hostLabel} — {status}";
            _pollTimer?.Stop();
        }
    }

    private async Task SendInputAsync()
    {
        if (_sessionId == null || _inputBox == null) return;
        var text = _inputBox.Text;
        _inputBox.Text = "";
        await WindowsBridge.WriteNativeHostTerminalAsync(_sessionId, text + "\r");
    }

    private async Task CloseSessionAsync()
    {
        _pollTimer?.Stop();
        _pollTimer = null;
        var id = _sessionId;
        _sessionId = null;
        if (id != null)
        {
            await WindowsBridge.CloseNativeHostTerminalAsync(id);
        }
        if (_statusText != null) _statusText.Text = $"{_hostLabel} — {L10n.T("terminalDisconnected", "Disconnected")}";
    }
}
