using System;
using System.Diagnostics;
using System.IO;
using System.Text;
using System.Text.Json;
using System.Threading.Tasks;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Controls.Primitives;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Imaging;
using Windows.Foundation;
using Windows.Media.Core;
using Windows.Media.Playback;
using Windows.Storage.Streams;

namespace OnePanelNativeHost;

/// <summary>
/// 文件预览与文本编辑子页（独立 Page，由 MainWindow.OpenFileEditor 持有并跨文件复用）。
/// 经由 <see cref="WindowsBridge.GetNativeFilePreviewAsync"/> 按文件类型分发：
/// image（内存解码与缩放预览）、audio/video（MediaPlayerElement 播放）、pdf（WebView2 预览与外部打开）、
/// markdown/text（等宽文本编辑、未保存提示与确认保存）、binary（不可预览提示）。
/// 切换文件、返回文件列表或页面卸载时先释放媒体与 WebView2 句柄，再释放受管临时预览文件。
/// </summary>
public sealed partial class FileEditorPage : Page
{
    private const float ImageMinZoomFactor = 0.5f;
    private const float ImageMaxZoomFactor = 5.0f;
    private const float ImageZoomStep = 0.25f;

    private string _filePath;
    private string _fileName;
    private string _previewSession = Guid.NewGuid().ToString("N");
    private bool _hasActivePreviewSession;
    private int _loadGeneration;
    private bool _isLoaded;

    private bool _isLoading;
    private bool _isSaving;
    private bool _isDialogOpen;
    private bool _isTextMode;
    private bool _isMarkdownMode;
    private bool _isPdfMode;
    private bool _isDirty;
    private bool _wordWrapEnabled;
    private bool _suppressTextChanged;
    private string _savedTextContent = string.Empty;
    private string? _activeLocalPath;

    private TextBlock? _titleText;
    private StackPanel? _headerMetaPanel;
    private Border? _markdownBadge;
    private Border? _unsavedBadge;
    private TextBlock? _metaText;
    private ToggleButton? _wordWrapButton;
    private Button? _openExternalButton;
    private Button? _refreshButton;
    private Button? _saveButton;
    private InfoBar? _statusBar;
    private ContentPresenter? _contentHost;
    private TextBox? _contentBox;

    private MediaPlayerElement? _mediaPlayerElement;
    private MediaPlayer? _activeMediaPlayer;
    private MediaSource? _activeMediaSource;
    private TypedEventHandler<MediaPlayer, MediaPlayerFailedEventArgs>? _activeMediaFailedHandler;
    private WebView2? _pdfWebView;

    public FileEditorPage(string filePath, string fileName)
    {
        _filePath = filePath;
        _fileName = fileName;
        BuildLayout();
        Loaded += OnLoaded;
        Unloaded += OnUnloaded;
    }

    /// <summary>重绑目标文件：先释放上一个会话的媒体句柄与临时文件，再重置界面状态。</summary>
    public void Initialize(string filePath, string fileName)
    {
        ++_loadGeneration;
        DisposeMediaResources();
        ReleaseCurrentPreviewSession();

        _previewSession = Guid.NewGuid().ToString("N");
        _filePath = filePath;
        _fileName = fileName;
        ResetViewerStateForNewFile(fileName);

        if (_isLoaded)
        {
            _ = LoadContentAsync();
        }
    }

    private void BuildLayout()
    {
        var root = new Grid { RowSpacing = DesignTokensHelper.SpacingSm };
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto }); // 顶部标题与操作栏
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto }); // 状态 InfoBar
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) }); // 预览/编辑主区域

        // ── 顶部栏：返回按钮、文件名与元数据徽标、右侧操作按钮 ──
        var topRow = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        topRow.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        topRow.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

        var leftPanel = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
            VerticalAlignment = VerticalAlignment.Center,
        };

        var backButton = new Button
        {
            HorizontalAlignment = HorizontalAlignment.Left,
            Padding = new Thickness(8, 5, 12, 5),
            Background = null,
            BorderThickness = new Thickness(0),
        };
        var backContent = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
            VerticalAlignment = VerticalAlignment.Center,
        };
        backContent.Children.Add(new FontIcon { Glyph = "\uE72B", FontSize = 14 });
        _titleText = new TextBlock
        {
            Text = _fileName,
            FontSize = 18,
            FontWeight = FontWeights.SemiBold,
            VerticalAlignment = VerticalAlignment.Center,
            TextTrimming = TextTrimming.CharacterEllipsis,
            MaxWidth = 520,
        };
        backContent.Children.Add(_titleText);
        backButton.Content = backContent;
        ToolTipService.SetToolTip(backButton, L10n.T("hostFilesEditorBack", "Back to files"));
        backButton.Click += (_, _) => _ = OnBackClickedAsync();
        leftPanel.Children.Add(backButton);

        _headerMetaPanel = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
            VerticalAlignment = VerticalAlignment.Center,
        };
        _markdownBadge = DesignTokensHelper.CreateStatusBadge("Markdown", "info", showDot: false);
        _markdownBadge.Visibility = Visibility.Collapsed;
        _unsavedBadge = DesignTokensHelper.CreateStatusBadge(
            L10n.T("filesEditorUnsaved", "Unsaved"), "warning");
        _unsavedBadge.Visibility = Visibility.Collapsed;
        _metaText = new TextBlock
        {
            FontSize = DesignTokensHelper.FontCaption,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            VerticalAlignment = VerticalAlignment.Center,
            TextTrimming = TextTrimming.CharacterEllipsis,
        };
        _headerMetaPanel.Children.Add(_markdownBadge);
        _headerMetaPanel.Children.Add(_unsavedBadge);
        _headerMetaPanel.Children.Add(_metaText);
        leftPanel.Children.Add(_headerMetaPanel);

        Grid.SetColumn(leftPanel, 0);
        topRow.Children.Add(leftPanel);

        var actionsPanel = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
            VerticalAlignment = VerticalAlignment.Center,
        };

        _wordWrapButton = new ToggleButton
        {
            Content = L10n.T("filesEditorWordWrap", "Word Wrap"),
            IsChecked = false,
            Visibility = Visibility.Collapsed,
            VerticalAlignment = VerticalAlignment.Center,
        };
        _wordWrapButton.Click += (_, _) => ApplyWordWrap(_wordWrapButton.IsChecked == true);
        actionsPanel.Children.Add(_wordWrapButton);

        _openExternalButton = new Button
        {
            Content = BuildIconLabel("\uE8A7", L10n.T("filePreviewOpenExternal", "Open externally")),
            Visibility = Visibility.Collapsed,
            VerticalAlignment = VerticalAlignment.Center,
        };
        _openExternalButton.Click += (_, _) => OpenExternally(_activeLocalPath);
        actionsPanel.Children.Add(_openExternalButton);

        _refreshButton = new Button
        {
            Content = new FontIcon { Glyph = "\uE72C", FontSize = 14 },
            VerticalAlignment = VerticalAlignment.Center,
        };
        ToolTipService.SetToolTip(_refreshButton, L10n.T("commonRefresh", "Refresh"));
        _refreshButton.Click += (_, _) => _ = OnRefreshClickedAsync();
        actionsPanel.Children.Add(_refreshButton);

        _saveButton = new Button
        {
            Content = L10n.T("filesEditorSave", "Save"),
            Visibility = Visibility.Collapsed,
            VerticalAlignment = VerticalAlignment.Center,
        };
        if (TryGetAccentButtonStyle() is Style accentStyle)
        {
            _saveButton.Style = accentStyle;
        }
        _saveButton.Click += (_, _) => _ = SaveAsync();
        actionsPanel.Children.Add(_saveButton);

        Grid.SetColumn(actionsPanel, 1);
        topRow.Children.Add(actionsPanel);

        Grid.SetRow(topRow, 0);
        root.Children.Add(topRow);

        // ── 状态条：保存结果、加载失败或外部打开错误 ──
        _statusBar = new InfoBar
        {
            IsOpen = false,
            IsClosable = true,
            HorizontalAlignment = HorizontalAlignment.Stretch,
        };
        Grid.SetRow(_statusBar, 1);
        root.Children.Add(_statusBar);

        // ── 主内容区：按载荷类型动态切换预览控件或文本编辑器 ──
        _contentHost = new ContentPresenter
        {
            HorizontalAlignment = HorizontalAlignment.Stretch,
            VerticalAlignment = VerticalAlignment.Stretch,
            Content = new LoadingStateControl(),
        };
        Grid.SetRow(_contentHost, 2);
        root.Children.Add(_contentHost);

        Content = root;
    }

    private async void OnLoaded(object sender, RoutedEventArgs e)
    {
        _isLoaded = true;
        await LoadContentAsync();
    }

    private void OnUnloaded(object sender, RoutedEventArgs e)
    {
        _isLoaded = false;
        ++_loadGeneration;
        DisposeMediaResources();
        if (_contentHost != null)
        {
            _contentHost.Content = null;
        }
        ReleaseCurrentPreviewSession();
    }

    /// <summary>当前编辑器是否存在尚未保存的文本改动。</summary>
    public bool HasUnsavedChanges => _isTextMode && _isDirty;

    /// <summary>
    /// 离开编辑器前的统一确认与清理入口（供返回按钮、侧边栏切换与导航返回键共用）。
    /// 返回 true 表示已确认离开并清理当前会话资源；返回 false 表示用户取消离开。
    /// </summary>
    public async Task<bool> ConfirmLeaveAsync()
    {
        if (_isTextMode && _isDirty)
        {
            var discard = await ConfirmActionAsync(
                L10n.T("filesEditorUnsaved", "Unsaved"),
                L10n.T("filesEditorDiscardChanges", "Discard Changes"),
                L10n.T("filesEditorDiscardChanges", "Discard Changes"),
                L10n.T("commonCancel", "Cancel"),
                isDestructive: true);
            if (!discard)
            {
                return false;
            }
        }

        ++_loadGeneration;
        _isDirty = false;
        DisposeMediaResources();
        ReleaseCurrentPreviewSession();
        return true;
    }

    private async Task OnBackClickedAsync()
    {
        if (!await ConfirmLeaveAsync())
        {
            return;
        }
        (App.MainWindow as MainWindow)?.NavigateBackToFiles();
    }

    private async Task OnRefreshClickedAsync()
    {
        if (_isLoading || _isSaving)
        {
            return;
        }
        if (_isTextMode && _isDirty)
        {
            var discard = await ConfirmActionAsync(
                L10n.T("filesEditorUnsaved", "Unsaved"),
                L10n.T("filesEditorDiscardChanges", "Discard Changes"),
                L10n.T("filesEditorDiscardChanges", "Discard Changes"),
                L10n.T("commonCancel", "Cancel"),
                isDestructive: true);
            if (!discard)
            {
                return;
            }
        }

        await LoadContentAsync();
    }

    private async Task<bool> ConfirmActionAsync(
        string title,
        string message,
        string primaryText,
        string secondaryText,
        bool isDestructive = false)
    {
        if (_isDialogOpen || XamlRoot == null)
        {
            return false;
        }
        _isDialogOpen = true;
        try
        {
            return await ConfirmDialog.ShowAsync(
                XamlRoot, title, message, primaryText, secondaryText, isDestructive);
        }
        finally
        {
            _isDialogOpen = false;
        }
    }

    /// <summary>
    /// 释放媒体播放器与 WebView2 资源，确保先解除 Windows 文件句柄占用，
    /// 再由调用方触发 <see cref="WindowsBridge.ReleaseNativeFilePreviewAsync"/> 删除临时文件。
    /// </summary>
    private void DisposeMediaResources()
    {
        if (_activeMediaPlayer != null)
        {
            try
            {
                if (_activeMediaFailedHandler != null)
                {
                    _activeMediaPlayer.MediaFailed -= _activeMediaFailedHandler;
                    _activeMediaFailedHandler = null;
                }
                _activeMediaPlayer.Pause();
                _activeMediaPlayer.Source = null!;
            }
            catch (Exception ex)
            {
                Debug.WriteLine($"[FileEditorPage] Failed to detach MediaPlayer source: {ex.Message}");
            }
        }

        if (_mediaPlayerElement != null)
        {
            try
            {
                _mediaPlayerElement.SetMediaPlayer(null!);
            }
            catch (Exception ex)
            {
                Debug.WriteLine($"[FileEditorPage] Failed to detach MediaPlayerElement: {ex.Message}");
            }
            _mediaPlayerElement = null;
        }

        if (_activeMediaPlayer != null)
        {
            try
            {
                _activeMediaPlayer.Dispose();
            }
            catch (Exception ex)
            {
                Debug.WriteLine($"[FileEditorPage] Failed to dispose MediaPlayer: {ex.Message}");
            }
            _activeMediaPlayer = null;
        }

        if (_activeMediaSource != null)
        {
            try
            {
                _activeMediaSource.Dispose();
            }
            catch (Exception ex)
            {
                Debug.WriteLine($"[FileEditorPage] Failed to dispose MediaSource: {ex.Message}");
            }
            _activeMediaSource = null;
        }

        if (_pdfWebView != null)
        {
            var webView = _pdfWebView;
            _pdfWebView = null;
            try
            {
                if (webView.CoreWebView2 != null)
                {
                    webView.CoreWebView2.Navigate("about:blank");
                }
                webView.Close();
            }
            catch (Exception ex)
            {
                Debug.WriteLine($"[FileEditorPage] Failed to close WebView2: {ex.Message}");
            }
        }
    }

    private void ReleaseCurrentPreviewSession()
    {
        if (!_hasActivePreviewSession || string.IsNullOrEmpty(_previewSession))
        {
            return;
        }
        var sessionToRelease = _previewSession;
        _hasActivePreviewSession = false;
        _ = ReleasePreviewSessionSafeAsync(sessionToRelease);
    }

    private static async Task ReleasePreviewSessionSafeAsync(string session)
    {
        try
        {
            await WindowsBridge.ReleaseNativeFilePreviewAsync(session);
        }
        catch (Exception ex)
        {
            Debug.WriteLine($"[FileEditorPage] Failed to release preview session {session}: {ex.Message}");
        }
    }

    private void ResetViewerStateForNewFile(string fileName)
    {
        _isLoading = false;
        _isSaving = false;
        _isTextMode = false;
        _isMarkdownMode = false;
        _isPdfMode = false;
        _isDirty = false;
        _savedTextContent = string.Empty;
        _activeLocalPath = null;
        _contentBox = null;

        if (_titleText != null) _titleText.Text = fileName;
        if (_metaText != null) _metaText.Text = string.Empty;
        if (_statusBar != null) _statusBar.IsOpen = false;
        if (_contentHost != null) _contentHost.Content = new LoadingStateControl();
        UpdateHeaderActions();
    }

    /// <summary>经 getNativeFilePreview 获取载荷并按 kind 分发渲染。</summary>
    private async Task LoadContentAsync()
    {
        var generation = ++_loadGeneration;

        // 刷新或重载前先解除本地媒体句柄，避免 Dart 清理同会话旧临时文件时出现句柄占用。
        DisposeMediaResources();
        ReleaseCurrentPreviewSession();
        _previewSession = Guid.NewGuid().ToString("N");

        _isLoading = true;
        _isTextMode = false;
        _isMarkdownMode = false;
        _isPdfMode = false;
        _isDirty = false;
        _savedTextContent = string.Empty;
        _activeLocalPath = null;
        _contentBox = null;

        if (_statusBar != null) _statusBar.IsOpen = false;
        if (_metaText != null) _metaText.Text = string.Empty;
        if (_contentHost != null) _contentHost.Content = new LoadingStateControl();
        UpdateHeaderActions();

        var session = _previewSession;
        _hasActivePreviewSession = true;

        JsonElement? raw;
        try
        {
            raw = await WindowsBridge.GetNativeFilePreviewAsync(_filePath, _fileName, session);
        }
        catch (Exception ex)
        {
            Debug.WriteLine($"[FileEditorPage] GetNativeFilePreviewAsync failed: {ex.Message}");
            if (generation != _loadGeneration) return;
            ReleaseCurrentPreviewSession();
            _isLoading = false;
            ShowLoadError(ex.Message);
            UpdateHeaderActions();
            return;
        }

        if (generation != _loadGeneration)
        {
            return;
        }

        if (raw == null)
        {
            // 桥接超时或返回空值时主动释放会话，促使 Dart 侧取消仍在进行的后台下载。
            ReleaseCurrentPreviewSession();
            _isLoading = false;
            ShowLoadError(L10n.T("hostFilesEditorLoadFailed", "Failed to load file content."));
            UpdateHeaderActions();
            return;
        }

        if (HasExplicitFailure(raw.Value, out var bridgeError))
        {
            ReleaseCurrentPreviewSession();
            _isLoading = false;
            ShowLoadError(string.IsNullOrWhiteSpace(bridgeError)
                ? L10n.T("hostFilesEditorLoadFailed", "Failed to load file content.")
                : bridgeError);
            UpdateHeaderActions();
            return;
        }

        var dto = WindowsBridge.ParseNativeFilePreview(raw.Value);
        var kind = dto.Kind.Trim().ToLowerInvariant();
        if (string.IsNullOrEmpty(kind))
        {
            ReleaseCurrentPreviewSession();
            _isLoading = false;
            ShowLoadError(L10n.T("hostFilesEditorLoadFailed", "Failed to load file content."));
            UpdateHeaderActions();
            return;
        }

        var resolvedName = string.IsNullOrWhiteSpace(dto.FileName) ? _fileName : dto.FileName;
        if (_titleText != null)
        {
            _titleText.Text = resolvedName;
        }

        switch (kind)
        {
            case "image":
                await RenderImagePreviewAsync(dto, resolvedName, generation);
                break;
            case "audio":
                RenderMediaPreview(dto, resolvedName, isAudio: true, generation);
                break;
            case "video":
                RenderMediaPreview(dto, resolvedName, isAudio: false, generation);
                break;
            case "pdf":
                RenderPdfPreview(dto, resolvedName, generation);
                break;
            case "markdown":
                RenderTextEditor(dto, isMarkdown: true);
                break;
            case "text":
                RenderTextEditor(dto, isMarkdown: false);
                break;
            default:
                RenderBinaryPlaceholder(resolvedName, dto.Size);
                break;
        }

        if (generation != _loadGeneration)
        {
            return;
        }

        _isLoading = false;
        UpdateHeaderActions();
    }

    // ── 图片预览（内存流解码，避免 WIC 占用临时文件句柄） ───────────────────

    private async Task RenderImagePreviewAsync(
        NativeFilePreviewDto dto,
        string resolvedName,
        int generation)
    {
        if (string.IsNullOrWhiteSpace(dto.LocalPath) || !File.Exists(dto.LocalPath))
        {
            RenderBinaryPlaceholder(resolvedName, dto.Size);
            return;
        }

        var localPath = dto.LocalPath;
        _activeLocalPath = localPath;
        if (_metaText != null && dto.Size > 0)
        {
            _metaText.Text = FormatFileSize(dto.Size);
        }

        ImageSource imageSource;
        var pixelWidth = 0;
        var pixelHeight = 0;
        var isSvg = Path.GetExtension(resolvedName).Equals(".svg", StringComparison.OrdinalIgnoreCase);

        try
        {
            // 先完整读入内存再解码，确保磁盘临时文件不被 WIC 占用。
            var bytes = await File.ReadAllBytesAsync(localPath);
            if (generation != _loadGeneration)
            {
                return;
            }

            using var stream = new InMemoryRandomAccessStream();
            using (var writer = new DataWriter(stream.GetOutputStreamAt(0)))
            {
                writer.WriteBytes(bytes);
                await writer.StoreAsync();
                await writer.FlushAsync();
                writer.DetachStream();
            }
            stream.Seek(0);

            if (isSvg)
            {
                var svgSource = new SvgImageSource();
                var loadStatus = await svgSource.SetSourceAsync(stream);
                if (generation != _loadGeneration)
                {
                    return;
                }
                if (loadStatus != SvgImageSourceLoadStatus.Success)
                {
                    throw new InvalidOperationException($"SVG decode failed: {loadStatus}");
                }
                imageSource = svgSource;
            }
            else
            {
                var bitmap = new BitmapImage();
                await bitmap.SetSourceAsync(stream);
                if (generation != _loadGeneration)
                {
                    return;
                }
                pixelWidth = bitmap.PixelWidth;
                pixelHeight = bitmap.PixelHeight;
                imageSource = bitmap;
            }
        }
        catch (Exception ex)
        {
            Debug.WriteLine($"[FileEditorPage] Image decode failed for {resolvedName}: {ex.Message}");
            if (generation != _loadGeneration)
            {
                return;
            }
            ShowMediaUnavailableFallback(
                "\uEB9F",
                L10n.T("filePreviewLoadImageFailed", "Failed to load image"),
                resolvedName,
                dto.Size,
                localPath,
                L10n.T("filePreviewOpenExternal", "Open externally"));
            return;
        }

        if (generation != _loadGeneration)
        {
            return;
        }

        var sizeText = dto.Size > 0 ? FormatFileSize(dto.Size) : string.Empty;
        var dimensionText = pixelWidth > 0 && pixelHeight > 0
            ? $"{pixelWidth} × {pixelHeight}"
            : (isSvg ? "SVG" : string.Empty);

        if (_metaText != null)
        {
            _metaText.Text = JoinMetaParts(dimensionText, sizeText);
        }

        var container = new Grid { RowSpacing = DesignTokensHelper.SpacingSm };
        container.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        container.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });

        var scrollViewer = new ScrollViewer
        {
            ZoomMode = ZoomMode.Enabled,
            MinZoomFactor = ImageMinZoomFactor,
            MaxZoomFactor = ImageMaxZoomFactor,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Auto,
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            HorizontalScrollMode = ScrollMode.Auto,
            VerticalScrollMode = ScrollMode.Auto,
            HorizontalAlignment = HorizontalAlignment.Stretch,
            VerticalAlignment = VerticalAlignment.Stretch,
            Content = new Image
            {
                Source = imageSource,
                Stretch = Stretch.Uniform,
                HorizontalAlignment = HorizontalAlignment.Center,
                VerticalAlignment = VerticalAlignment.Center,
                Margin = new Thickness(DesignTokensHelper.SpacingLg),
            },
        };

        var toolbarGrid = new Grid { ColumnSpacing = DesignTokensHelper.SpacingSm };
        toolbarGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        toolbarGrid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

        var badgeRow = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingSm,
            VerticalAlignment = VerticalAlignment.Center,
        };
        if (!string.IsNullOrEmpty(dimensionText))
        {
            badgeRow.Children.Add(DesignTokensHelper.CreateStatusBadge(dimensionText, "info", showDot: false));
        }
        if (!string.IsNullOrEmpty(sizeText))
        {
            badgeRow.Children.Add(DesignTokensHelper.CreateStatusBadge(sizeText, "neutral", showDot: false));
        }
        Grid.SetColumn(badgeRow, 0);
        toolbarGrid.Children.Add(badgeRow);

        var zoomRow = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = DesignTokensHelper.SpacingXs,
            VerticalAlignment = VerticalAlignment.Center,
        };
        var zoomLabel = new TextBlock
        {
            Text = "100%",
            FontSize = DesignTokensHelper.FontCaption,
            VerticalAlignment = VerticalAlignment.Center,
            MinWidth = 44,
            TextAlignment = TextAlignment.Center,
        };
        var zoomOutButton = new Button
        {
            Content = new FontIcon { Glyph = "\uE71F", FontSize = 12 },
            Padding = new Thickness(8, 4, 8, 4),
        };
        ToolTipService.SetToolTip(zoomOutButton, L10n.T("filePreviewZoomOut", "Zoom Out"));
        zoomOutButton.Click += (_, _) =>
        {
            var next = Math.Max(ImageMinZoomFactor, scrollViewer.ZoomFactor - ImageZoomStep);
            scrollViewer.ChangeView(null, null, next);
        };

        var zoomResetButton = new Button
        {
            Content = zoomLabel,
            Padding = new Thickness(6, 4, 6, 4),
        };
        ToolTipService.SetToolTip(zoomResetButton, L10n.T("filePreviewZoomReset", "Reset Zoom to 100%"));
        zoomResetButton.Click += (_, _) => scrollViewer.ChangeView(null, null, 1.0f);

        var zoomInButton = new Button
        {
            Content = new FontIcon { Glyph = "\uE8A3", FontSize = 12 },
            Padding = new Thickness(8, 4, 8, 4),
        };
        ToolTipService.SetToolTip(zoomInButton, L10n.T("filePreviewZoomIn", "Zoom In"));
        zoomInButton.Click += (_, _) =>
        {
            var next = Math.Min(ImageMaxZoomFactor, scrollViewer.ZoomFactor + ImageZoomStep);
            scrollViewer.ChangeView(null, null, next);
        };

        scrollViewer.ViewChanged += (_, _) =>
        {
            zoomLabel.Text = $"{(int)Math.Round(scrollViewer.ZoomFactor * 100)}%";
        };

        zoomRow.Children.Add(zoomOutButton);
        zoomRow.Children.Add(zoomResetButton);
        zoomRow.Children.Add(zoomInButton);
        Grid.SetColumn(zoomRow, 1);
        toolbarGrid.Children.Add(zoomRow);

        var toolbarBorder = new Border
        {
            Background = DesignTokensHelper.CardBackgroundBrush,
            BorderBrush = DesignTokensHelper.CardStrokeBrush,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
            Padding = new Thickness(DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm,
                DesignTokensHelper.SpacingMd, DesignTokensHelper.SpacingSm),
            Child = toolbarGrid,
        };
        Grid.SetRow(toolbarBorder, 0);
        container.Children.Add(toolbarBorder);

        var canvasBorder = new Border
        {
            Background = DesignTokensHelper.CardBackgroundBrush,
            BorderBrush = DesignTokensHelper.CardStrokeBrush,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
            Child = scrollViewer,
        };
        Grid.SetRow(canvasBorder, 1);
        container.Children.Add(canvasBorder);

        if (_contentHost != null)
        {
            _contentHost.Content = container;
        }
    }

    // ── 音频与视频预览（MediaPlayerElement + 显式 MediaPlayer 生命周期） ──────

    private void RenderMediaPreview(
        NativeFilePreviewDto dto,
        string resolvedName,
        bool isAudio,
        int generation)
    {
        if (string.IsNullOrWhiteSpace(dto.LocalPath) || !File.Exists(dto.LocalPath))
        {
            RenderBinaryPlaceholder(resolvedName, dto.Size);
            return;
        }

        var localPath = dto.LocalPath;
        _activeLocalPath = localPath;
        var sizeText = dto.Size > 0 ? FormatFileSize(dto.Size) : string.Empty;
        if (_metaText != null)
        {
            _metaText.Text = sizeText;
        }

        MediaSource mediaSource;
        MediaPlayer mediaPlayer;
        try
        {
            mediaSource = MediaSource.CreateFromUri(new Uri(localPath));
            mediaPlayer = new MediaPlayer
            {
                AutoPlay = false,
                Source = mediaSource,
            };
        }
        catch (Exception ex)
        {
            Debug.WriteLine($"[FileEditorPage] Failed to initialize MediaPlayer for {resolvedName}: {ex.Message}");
            ShowMediaUnavailableFallback(
                isAudio ? "\uE8D6" : "\uE714",
                isAudio
                    ? L10n.T("filePreviewAudioLoadFailed", "Unable to play audio file.")
                    : L10n.T("filePreviewVideoLoadFailed", "Unable to play video file."),
                resolvedName,
                dto.Size,
                localPath,
                L10n.T("filePreviewOpenExternal", "Open externally"));
            return;
        }

        _activeMediaSource = mediaSource;
        _activeMediaPlayer = mediaPlayer;

        TypedEventHandler<MediaPlayer, MediaPlayerFailedEventArgs> onMediaFailed = (_, args) =>
        {
            var reason = string.IsNullOrWhiteSpace(args.ErrorMessage)
                ? args.Error.ToString()
                : args.ErrorMessage;
            DispatcherQueue?.TryEnqueue(() =>
            {
                if (generation != _loadGeneration) return;
                var prefix = isAudio
                    ? L10n.T("filePreviewAudioLoadFailed", "Unable to play audio file.")
                    : L10n.T("filePreviewVideoLoadFailed", "Unable to play video file.");
                ShowStatus(InfoBarSeverity.Error, $"{prefix} ({reason})");
            });
        };
        _activeMediaFailedHandler = onMediaFailed;
        mediaPlayer.MediaFailed += onMediaFailed;

        var mediaElement = new MediaPlayerElement
        {
            AreTransportControlsEnabled = true,
            AutoPlay = false,
            Stretch = Stretch.Uniform,
            HorizontalAlignment = HorizontalAlignment.Stretch,
            VerticalAlignment = isAudio ? VerticalAlignment.Center : VerticalAlignment.Stretch,
        };
        if (isAudio)
        {
            mediaElement.Height = 96;
            mediaElement.TransportControls = new MediaTransportControls
            {
                IsCompact = true,
                IsFullWindowButtonVisible = false,
                IsZoomButtonVisible = false,
            };
        }
        mediaElement.SetMediaPlayer(mediaPlayer);
        _mediaPlayerElement = mediaElement;

        if (isAudio)
        {
            var cardStack = new StackPanel
            {
                Orientation = Orientation.Vertical,
                Spacing = DesignTokensHelper.SpacingMd,
                HorizontalAlignment = HorizontalAlignment.Stretch,
            };
            cardStack.Children.Add(new FontIcon
            {
                Glyph = "\uE8D6",
                FontSize = 42,
                Foreground = DesignTokensHelper.InfoBrush,
                HorizontalAlignment = HorizontalAlignment.Center,
            });
            cardStack.Children.Add(new TextBlock
            {
                Text = resolvedName,
                FontSize = DesignTokensHelper.FontTitle,
                FontWeight = FontWeights.SemiBold,
                TextWrapping = TextWrapping.Wrap,
                HorizontalAlignment = HorizontalAlignment.Center,
                TextAlignment = TextAlignment.Center,
            });
            if (!string.IsNullOrEmpty(sizeText))
            {
                cardStack.Children.Add(new TextBlock
                {
                    Text = sizeText,
                    FontSize = DesignTokensHelper.FontCaption,
                    Foreground = DesignTokensHelper.SecondaryTextBrush,
                    HorizontalAlignment = HorizontalAlignment.Center,
                });
            }
            cardStack.Children.Add(mediaElement);

            var audioCard = new Border
            {
                Background = DesignTokensHelper.CardBackgroundBrush,
                BorderBrush = DesignTokensHelper.CardStrokeBrush,
                BorderThickness = new Thickness(1),
                CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
                Padding = new Thickness(DesignTokensHelper.SpacingXl),
                MaxWidth = 560,
                HorizontalAlignment = HorizontalAlignment.Stretch,
                VerticalAlignment = VerticalAlignment.Center,
                Child = cardStack,
            };

            var audioRoot = new Grid
            {
                Padding = new Thickness(DesignTokensHelper.SpacingLg),
            };
            audioRoot.Children.Add(audioCard);
            if (_contentHost != null)
            {
                _contentHost.Content = audioRoot;
            }
            return;
        }

        // 视频布局：MediaPlayerElement 占满主内容区，文件名、大小与外部打开位于顶部栏。
        var videoSurface = new Border
        {
            Background = new SolidColorBrush(Microsoft.UI.Colors.Black),
            BorderBrush = DesignTokensHelper.CardStrokeBrush,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
            Child = mediaElement,
        };
        if (_contentHost != null)
        {
            _contentHost.Content = videoSurface;
        }
    }

    // ── PDF 预览（WebView2 + 运行时缺失降级提示与外部查看按钮） ──────────────

    private void RenderPdfPreview(
        NativeFilePreviewDto dto,
        string resolvedName,
        int generation)
    {
        if (string.IsNullOrWhiteSpace(dto.LocalPath) || !File.Exists(dto.LocalPath))
        {
            RenderBinaryPlaceholder(resolvedName, dto.Size);
            return;
        }

        var localPath = dto.LocalPath;
        _isPdfMode = true;
        _activeLocalPath = localPath;
        var sizeText = dto.Size > 0 ? FormatFileSize(dto.Size) : string.Empty;
        if (_metaText != null)
        {
            _metaText.Text = JoinMetaParts("PDF", sizeText);
        }

        var openExternalLabel = L10n.T("filePreviewOpenExternalPdf", "Open in external viewer");

        var hostGrid = new Grid();
        var webView = new WebView2
        {
            HorizontalAlignment = HorizontalAlignment.Stretch,
            VerticalAlignment = VerticalAlignment.Stretch,
        };
        _pdfWebView = webView;

        var loadingOverlay = new LoadingStateControl
        {
            HorizontalAlignment = HorizontalAlignment.Center,
            VerticalAlignment = VerticalAlignment.Center,
        };

        hostGrid.Children.Add(webView);
        hostGrid.Children.Add(loadingOverlay);

        RoutedEventHandler? onWebViewLoaded = null;
        onWebViewLoaded = async (_, _) =>
        {
            webView.Loaded -= onWebViewLoaded;
            if (generation != _loadGeneration || !ReferenceEquals(_pdfWebView, webView))
            {
                return;
            }

            try
            {
                EnsureWebViewUserDataFolder();
                await webView.EnsureCoreWebView2Async();
                if (generation != _loadGeneration || !ReferenceEquals(_pdfWebView, webView))
                {
                    if (webView.CoreWebView2 != null)
                    {
                        webView.CoreWebView2.Navigate("about:blank");
                    }
                    webView.Close();
                    return;
                }

                webView.Source = new Uri(localPath);
                loadingOverlay.Visibility = Visibility.Collapsed;
            }
            catch (Exception ex)
            {
                Debug.WriteLine($"[FileEditorPage] WebView2 PDF preview failed: {ex.Message}");
                if (generation != _loadGeneration)
                {
                    return;
                }
                if (ReferenceEquals(_pdfWebView, webView))
                {
                    _pdfWebView = null;
                }
                try
                {
                    webView.Close();
                }
                catch (Exception closeEx)
                {
                    Debug.WriteLine($"[FileEditorPage] WebView2 cleanup after init failure: {closeEx.Message}");
                }

                hostGrid.Children.Clear();
                hostGrid.Children.Add(BuildCenteredMessageCard(
                    "\uEA90",
                    L10n.T("filePreviewLoadPdfFailed", "Failed to load PDF"),
                    resolvedName,
                    dto.Size,
                    localPath,
                    openExternalLabel,
                    ex.Message));
            }
        };
        webView.Loaded += onWebViewLoaded;

        var pdfSurface = new Border
        {
            Background = DesignTokensHelper.CardBackgroundBrush,
            BorderBrush = DesignTokensHelper.CardStrokeBrush,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
            Child = hostGrid,
        };
        if (_contentHost != null)
        {
            _contentHost.Content = pdfSurface;
        }
    }

    /// <summary>
    /// 非打包应用（WindowsPackageType=None）在 Program Files 等只读目录运行时，
    /// 将 WebView2 用户数据目录指向可写的 LocalApplicationData。
    /// </summary>
    private static void EnsureWebViewUserDataFolder()
    {
        if (!string.IsNullOrWhiteSpace(Environment.GetEnvironmentVariable("WEBVIEW2_USER_DATA_FOLDER")))
        {
            return;
        }
        var folder = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "IsKenKenYa",
            "KenPanel",
            "WebView2");
        Directory.CreateDirectory(folder);
        Environment.SetEnvironmentVariable("WEBVIEW2_USER_DATA_FOLDER", folder);
    }

    // ── 文本与 Markdown 编辑模式（保留完整编辑、脏状态、换行与确认保存） ─────

    private void RenderTextEditor(NativeFilePreviewDto dto, bool isMarkdown)
    {
        _isTextMode = true;
        _isMarkdownMode = isMarkdown;
        _activeLocalPath = null;

        var editor = new TextBox
        {
            AcceptsReturn = true,
            TextWrapping = _wordWrapEnabled ? TextWrapping.Wrap : TextWrapping.NoWrap,
            IsReadOnly = false,
            IsSpellCheckEnabled = false,
            FontFamily = DesignTokensHelper.MonospaceFontFamily,
            FontSize = DesignTokensHelper.FontMono,
            HorizontalAlignment = HorizontalAlignment.Stretch,
            VerticalAlignment = VerticalAlignment.Stretch,
            VerticalContentAlignment = VerticalAlignment.Top,
            PlaceholderText = L10n.T("commonLoading", "Loading..."),
        };
        ScrollViewer.SetVerticalScrollBarVisibility(editor, ScrollBarVisibility.Auto);
        ScrollViewer.SetHorizontalScrollBarVisibility(editor, ScrollBarVisibility.Auto);

        _suppressTextChanged = true;
        editor.Text = dto.Content;
        _suppressTextChanged = false;

        // 以 TextBox 内部规范化后的文本作为基准，避免换行符差异引起误报未保存。
        _savedTextContent = editor.Text ?? string.Empty;
        _isDirty = false;

        editor.TextChanged += OnEditorTextChanged;
        _contentBox = editor;

        if (_contentHost != null)
        {
            _contentHost.Content = editor;
        }

        UpdateTextEditorMeta(_savedTextContent, dto.Size);
    }

    private void OnEditorTextChanged(object sender, TextChangedEventArgs e)
    {
        if (_suppressTextChanged || !_isTextMode || _contentBox == null)
        {
            return;
        }
        var currentText = _contentBox.Text ?? string.Empty;
        _isDirty = !string.Equals(currentText, _savedTextContent, StringComparison.Ordinal);
        UpdateTextEditorMeta(currentText);
        UpdateHeaderActions();
    }

    private void ApplyWordWrap(bool enabled)
    {
        _wordWrapEnabled = enabled;
        if (_contentBox != null)
        {
            _contentBox.TextWrapping = enabled ? TextWrapping.Wrap : TextWrapping.NoWrap;
            ScrollViewer.SetHorizontalScrollBarVisibility(
                _contentBox,
                enabled ? ScrollBarVisibility.Disabled : ScrollBarVisibility.Auto);
        }
    }

    private void UpdateTextEditorMeta(string text, long? reportedBytes = null)
    {
        if (_metaText == null)
        {
            return;
        }
        var lineCount = CountLines(text);
        var bytes = reportedBytes is > 0
            ? reportedBytes.Value
            : Encoding.UTF8.GetByteCount(text);
        var linesLabel = $"{lineCount} {L10n.T("filesEditorLinesUnit", "lines")}";
        _metaText.Text = JoinMetaParts(linesLabel, FormatFileSize(bytes));
    }

    /// <summary>确认对话框 → saveFileContentHandler → 结果 InfoBar。</summary>
    private async Task SaveAsync()
    {
        if (_isSaving || _isLoading || !_isTextMode || _contentBox == null)
        {
            return;
        }

        var confirmed = await ConfirmActionAsync(
            L10n.T("filesEditorSave", "Save"),
            string.Format(L10n.T("hostFilesEditorSaveConfirm", "Save changes to \"{0}\"?"), _fileName),
            L10n.T("commonSave", "Save"),
            L10n.T("commonCancel", "Cancel"));
        if (!confirmed)
        {
            return;
        }

        var generation = _loadGeneration;
        var textToSave = _contentBox.Text ?? string.Empty;
        _isSaving = true;
        UpdateHeaderActions();

        try
        {
            var success = await WindowsBridge.SaveFileContentAsync(_filePath, textToSave);
            if (generation != _loadGeneration)
            {
                return;
            }
            if (success)
            {
                _savedTextContent = textToSave;
                var currentText = _contentBox?.Text ?? string.Empty;
                // 若保存请求在途期间用户继续输入，保留未保存状态与保存按钮可用性。
                _isDirty = !string.Equals(currentText, _savedTextContent, StringComparison.Ordinal);
                UpdateTextEditorMeta(currentText);
            }
            ShowStatus(
                success ? InfoBarSeverity.Success : InfoBarSeverity.Error,
                success
                    ? L10n.T("filesEditorSaved", "Saved")
                    : L10n.T("commonSaveFailed", "Failed to save"));
        }
        finally
        {
            if (generation == _loadGeneration)
            {
                _isSaving = false;
                UpdateHeaderActions();
            }
        }
    }

    // ── 二进制不可预览态与加载失败态 ─────────────────────────────────────────

    private void RenderBinaryPlaceholder(string resolvedName, long size)
    {
        _activeLocalPath = null;
        if (_metaText != null)
        {
            _metaText.Text = size > 0 ? FormatFileSize(size) : string.Empty;
        }
        if (_contentHost != null)
        {
            _contentHost.Content = BuildCenteredMessageCard(
                "\uE7C3",
                L10n.T("filePreviewUnsupported", "This file type cannot be previewed."),
                resolvedName,
                size,
                localPath: null,
                externalButtonLabel: null);
        }
    }

    private void ShowLoadError(string message)
    {
        ShowStatus(InfoBarSeverity.Error, message);

        var errorControl = new ErrorStateControl();
        errorControl.RetryClicked += (_, _) => _ = LoadContentAsync();
        if (_contentHost != null)
        {
            _contentHost.Content = errorControl;
        }
    }

    private void ShowMediaUnavailableFallback(
        string glyph,
        string headline,
        string resolvedName,
        long size,
        string localPath,
        string externalButtonLabel,
        string? detail = null)
    {
        if (_contentHost != null)
        {
            _contentHost.Content = BuildCenteredMessageCard(
                glyph, headline, resolvedName, size, localPath, externalButtonLabel, detail);
        }
    }

    private FrameworkElement BuildCenteredMessageCard(
        string glyph,
        string headline,
        string resolvedName,
        long size,
        string? localPath,
        string? externalButtonLabel,
        string? detail = null)
    {
        var sizeText = size > 0 ? FormatFileSize(size) : string.Empty;
        var stack = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = DesignTokensHelper.SpacingMd,
            HorizontalAlignment = HorizontalAlignment.Center,
            VerticalAlignment = VerticalAlignment.Center,
            MaxWidth = 460,
        };
        stack.Children.Add(new FontIcon
        {
            Glyph = glyph,
            FontSize = 40,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            HorizontalAlignment = HorizontalAlignment.Center,
        });
        stack.Children.Add(new TextBlock
        {
            Text = headline,
            FontSize = DesignTokensHelper.FontTitle,
            FontWeight = FontWeights.SemiBold,
            TextWrapping = TextWrapping.Wrap,
            TextAlignment = TextAlignment.Center,
            HorizontalAlignment = HorizontalAlignment.Center,
        });
        stack.Children.Add(new TextBlock
        {
            Text = JoinMetaParts(resolvedName, sizeText),
            FontSize = DesignTokensHelper.FontBody,
            Foreground = DesignTokensHelper.SecondaryTextBrush,
            TextWrapping = TextWrapping.Wrap,
            TextAlignment = TextAlignment.Center,
            HorizontalAlignment = HorizontalAlignment.Center,
        });
        if (!string.IsNullOrWhiteSpace(detail))
        {
            stack.Children.Add(new TextBlock
            {
                Text = detail,
                FontSize = DesignTokensHelper.FontCaption,
                Foreground = DesignTokensHelper.SecondaryTextBrush,
                TextWrapping = TextWrapping.Wrap,
                TextAlignment = TextAlignment.Center,
                HorizontalAlignment = HorizontalAlignment.Center,
            });
        }
        if (!string.IsNullOrWhiteSpace(localPath) && !string.IsNullOrWhiteSpace(externalButtonLabel))
        {
            var openButton = new Button
            {
                Content = BuildIconLabel("\uE8A7", externalButtonLabel),
                HorizontalAlignment = HorizontalAlignment.Center,
            };
            if (TryGetAccentButtonStyle() is Style accentStyle)
            {
                openButton.Style = accentStyle;
            }
            openButton.Click += (_, _) => OpenExternally(localPath);
            stack.Children.Add(openButton);
        }

        var card = new Border
        {
            Background = DesignTokensHelper.CardBackgroundBrush,
            BorderBrush = DesignTokensHelper.CardStrokeBrush,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(DesignTokensHelper.CardCornerRadius),
            Padding = new Thickness(DesignTokensHelper.SpacingXl),
            HorizontalAlignment = HorizontalAlignment.Center,
            VerticalAlignment = VerticalAlignment.Center,
            Child = stack,
        };

        var root = new Grid();
        root.Children.Add(card);
        return root;
    }

    private void OpenExternally(string? localPath)
    {
        if (string.IsNullOrWhiteSpace(localPath) || !File.Exists(localPath))
        {
            ShowStatus(InfoBarSeverity.Error,
                L10n.T("filePreviewLoadFailed", "Failed to load file"));
            return;
        }

        try
        {
            Process.Start(new ProcessStartInfo(localPath)
            {
                UseShellExecute = true,
            });
        }
        catch (Exception ex)
        {
            Debug.WriteLine($"[FileEditorPage] Process.Start failed for {localPath}: {ex.Message}");
            ShowStatus(InfoBarSeverity.Error, ex.Message);
        }
    }

    private void UpdateHeaderActions()
    {
        if (_markdownBadge != null)
        {
            _markdownBadge.Visibility = _isTextMode && _isMarkdownMode
                ? Visibility.Visible
                : Visibility.Collapsed;
        }
        if (_unsavedBadge != null)
        {
            _unsavedBadge.Visibility = _isTextMode && _isDirty
                ? Visibility.Visible
                : Visibility.Collapsed;
        }
        if (_wordWrapButton != null)
        {
            _wordWrapButton.Visibility = _isTextMode ? Visibility.Visible : Visibility.Collapsed;
            _wordWrapButton.IsEnabled = !_isLoading && !_isSaving;
        }
        if (_openExternalButton != null)
        {
            var canOpenExternal = !_isTextMode
                && !_isLoading
                && !string.IsNullOrWhiteSpace(_activeLocalPath);
            if (canOpenExternal)
            {
                var label = _isPdfMode
                    ? L10n.T("filePreviewOpenExternalPdf", "Open in external viewer")
                    : L10n.T("filePreviewOpenExternal", "Open externally");
                _openExternalButton.Content = BuildIconLabel("\uE8A7", label);
            }
            _openExternalButton.Visibility = canOpenExternal ? Visibility.Visible : Visibility.Collapsed;
        }
        if (_refreshButton != null)
        {
            _refreshButton.IsEnabled = !_isLoading && !_isSaving;
        }
        if (_saveButton != null)
        {
            _saveButton.Visibility = _isTextMode ? Visibility.Visible : Visibility.Collapsed;
            _saveButton.IsEnabled = _isTextMode && _isDirty && !_isLoading && !_isSaving;
        }
    }

    private void ShowStatus(InfoBarSeverity severity, string message)
    {
        if (_statusBar == null) return;
        _statusBar.Severity = severity;
        _statusBar.Message = message;
        _statusBar.IsOpen = true;
    }

    private static StackPanel BuildIconLabel(string glyph, string label)
    {
        var row = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = 6,
            VerticalAlignment = VerticalAlignment.Center,
        };
        row.Children.Add(new FontIcon { Glyph = glyph, FontSize = 13 });
        row.Children.Add(new TextBlock
        {
            Text = label,
            VerticalAlignment = VerticalAlignment.Center,
        });
        return row;
    }

    private static Style? TryGetAccentButtonStyle()
    {
        if (Application.Current?.Resources != null &&
            Application.Current.Resources.TryGetValue("AccentButtonStyle", out var value) &&
            value is Style resolved)
        {
            return resolved;
        }
        return null;
    }

    private static bool HasExplicitFailure(JsonElement element, out string? error)
    {
        error = null;
        if (element.ValueKind != JsonValueKind.Object)
        {
            return false;
        }
        if (element.TryGetProperty("success", out var okProp) &&
            okProp.ValueKind == JsonValueKind.False)
        {
            if (element.TryGetProperty("error", out var errProp) &&
                errProp.ValueKind == JsonValueKind.String)
            {
                error = errProp.GetString();
            }
            return true;
        }
        return false;
    }

    private static int CountLines(string text)
    {
        if (string.IsNullOrEmpty(text))
        {
            return 0;
        }
        var lines = 1;
        for (var i = 0; i < text.Length; i++)
        {
            var c = text[i];
            if (c == '\r')
            {
                lines++;
                if (i + 1 < text.Length && text[i + 1] == '\n')
                {
                    i++;
                }
            }
            else if (c == '\n')
            {
                lines++;
            }
        }
        return lines;
    }

    private static string JoinMetaParts(string first, string second)
    {
        if (string.IsNullOrEmpty(first)) return second;
        if (string.IsNullOrEmpty(second)) return first;
        return $"{first} · {second}";
    }

    private static string FormatFileSize(long bytes)
    {
        if (bytes < 0)
        {
            return string.Empty;
        }
        string[] units = { "B", "KB", "MB", "GB", "TB" };
        var size = (double)bytes;
        var unitIndex = 0;

        while (size >= 1024 && unitIndex < units.Length - 1)
        {
            size /= 1024;
            unitIndex++;
        }

        return unitIndex == 0 ? $"{bytes} B" : $"{size:F1} {units[unitIndex]}";
    }
}
