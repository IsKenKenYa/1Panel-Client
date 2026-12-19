using System;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Shapes;
using Windows.UI;

namespace OnePanelNativeHost;

/// <summary>
/// 统一读取 Theme/DesignTokens.xaml 中的颜色画刷、间距与字号令牌，
/// 为原生列表、状态徽标、破坏性操作按钮与表单卡片提供一致的 Fluent 2 外观。
/// </summary>
internal static class DesignTokensHelper
{
    public const double DefaultSpacingXs = 4;
    public const double DefaultSpacingSm = 8;
    public const double DefaultSpacingMd = 12;
    public const double DefaultSpacingLg = 16;
    public const double DefaultSpacingXl = 24;
    public const double DefaultSpacing2xl = 32;

    public const double DefaultFontDisplay = 28;
    public const double DefaultFontHeadline = 22;
    public const double DefaultFontTitle = 16;
    public const double DefaultFontBody = 14;
    public const double DefaultFontCaption = 12;
    public const double DefaultFontMono = 13;

    public const double ControlCornerRadius = 4;
    public const double InputCornerRadius = 6;
    public const double CardCornerRadius = 8;

    public static double SpacingXs => GetDouble("SpacingXs", DefaultSpacingXs);
    public static double SpacingSm => GetDouble("SpacingSm", DefaultSpacingSm);
    public static double SpacingMd => GetDouble("SpacingMd", DefaultSpacingMd);
    public static double SpacingLg => GetDouble("SpacingLg", DefaultSpacingLg);
    public static double SpacingXl => GetDouble("SpacingXl", DefaultSpacingXl);
    public static double Spacing2xl => GetDouble("Spacing2xl", DefaultSpacing2xl);

    public static double FontDisplay => GetDouble("FontDisplay", DefaultFontDisplay);
    public static double FontHeadline => GetDouble("FontHeadline", DefaultFontHeadline);
    public static double FontTitle => GetDouble("FontTitle", DefaultFontTitle);
    public static double FontBody => GetDouble("FontBody", DefaultFontBody);
    public static double FontCaption => GetDouble("FontCaption", DefaultFontCaption);
    public static double FontMono => GetDouble("FontMono", DefaultFontMono);

    public static Brush SuccessBrush => GetBrush("KenPanelSemanticSuccessBrush", Microsoft.UI.Colors.Green);
    public static Brush WarningBrush => GetBrush("KenPanelSemanticWarningBrush", Microsoft.UI.Colors.Orange);
    public static Brush DangerBrush => GetBrush("KenPanelSemanticDangerBrush", Microsoft.UI.Colors.Red);
    public static Brush InfoBrush => GetBrush("KenPanelSemanticInfoBrush", Microsoft.UI.Colors.SteelBlue);
    public static Brush NeutralBrush => GetThemeBrush("SystemFillColorNeutralBrush", Microsoft.UI.Colors.Gray);

    public static Brush PrimaryTextBrush => GetThemeBrush("TextFillColorPrimaryBrush", Microsoft.UI.Colors.Black);
    public static Brush SecondaryTextBrush => GetThemeBrush("TextFillColorSecondaryBrush", Microsoft.UI.Colors.Gray);
    public static Brush CardStrokeBrush => GetThemeBrush("CardStrokeColorDefaultBrush", Microsoft.UI.Colors.LightGray);
    public static Brush CardBackgroundBrush => GetThemeBrush("CardBackgroundFillColorDefaultBrush", Microsoft.UI.Colors.Transparent);

    public static Brush GetSemanticTextBrush(string tone)
    {
        var isDark = Application.Current?.RequestedTheme == ApplicationTheme.Dark;
        return tone.ToLowerInvariant() switch
        {
            "positive" or "success" => GetBrush(
                isDark ? "KenPanelSemanticSuccessTextDarkBrush" : "KenPanelSemanticSuccessTextLightBrush",
                Microsoft.UI.Colors.Green),
            "warning" or "warn" => GetBrush(
                isDark ? "KenPanelSemanticWarningTextDarkBrush" : "KenPanelSemanticWarningTextLightBrush",
                Microsoft.UI.Colors.DarkOrange),
            "negative" or "danger" or "error" or "fail" => GetBrush(
                isDark ? "KenPanelSemanticDangerTextDarkBrush" : "KenPanelSemanticDangerTextLightBrush",
                Microsoft.UI.Colors.DarkRed),
            "info" => GetBrush(
                isDark ? "KenPanelSemanticInfoTextDarkBrush" : "KenPanelSemanticInfoTextLightBrush",
                Microsoft.UI.Colors.RoyalBlue),
            _ => SecondaryTextBrush,
        };
    }

    public static Brush GetSemanticToneBrush(string tone)
    {
        return tone.ToLowerInvariant() switch
        {
            "positive" or "success" => SuccessBrush,
            "warning" or "warn" => WarningBrush,
            "negative" or "danger" or "error" or "fail" => DangerBrush,
            "info" => InfoBrush,
            _ => NeutralBrush,
        };
    }

    public static Brush GetModuleBrush(string resourceKey)
        => GetBrush(resourceKey, Microsoft.UI.Colors.SlateGray);

    public static Brush GetBrush(string key, Color fallback)
    {
        if (Application.Current?.Resources != null &&
            Application.Current.Resources.TryGetValue(key, out var value) &&
            value is Brush brush)
        {
            return brush;
        }
        return new SolidColorBrush(fallback);
    }

    public static Brush GetThemeBrush(string key, Color fallback) => GetBrush(key, fallback);

    public static double GetDouble(string key, double fallback)
    {
        if (Application.Current?.Resources != null &&
            Application.Current.Resources.TryGetValue(key, out var value) &&
            value is double number)
        {
            return number;
        }
        return fallback;
    }

    /// <summary>生成带圆点指示与语义文字对比度的状态徽标（避免只依赖颜色表达状态）。</summary>
    public static Border CreateStatusBadge(string text, string tone, bool showDot = true)
    {
        var accentBrush = GetSemanticToneBrush(tone);
        var accentColor = accentBrush is SolidColorBrush solid ? solid.Color : Microsoft.UI.Colors.Gray;
        var isDark = Application.Current?.RequestedTheme == ApplicationTheme.Dark;
        var bgAlpha = (byte)(isDark ? 46 : 30);

        var row = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = SpacingXs,
            VerticalAlignment = VerticalAlignment.Center,
        };

        if (showDot)
        {
            row.Children.Add(new Ellipse
            {
                Width = 6,
                Height = 6,
                Fill = accentBrush,
                VerticalAlignment = VerticalAlignment.Center,
            });
        }

        row.Children.Add(new TextBlock
        {
            Text = text,
            FontSize = FontCaption,
            FontWeight = FontWeights.Medium,
            Foreground = GetSemanticTextBrush(tone),
            VerticalAlignment = VerticalAlignment.Center,
            TextTrimming = TextTrimming.CharacterEllipsis,
        });

        return new Border
        {
            Background = new SolidColorBrush(Microsoft.UI.ColorHelper.FromArgb(
                bgAlpha, accentColor.R, accentColor.G, accentColor.B)),
            BorderBrush = new SolidColorBrush(Microsoft.UI.ColorHelper.FromArgb(
                (byte)(isDark ? 80 : 60), accentColor.R, accentColor.G, accentColor.B)),
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(ControlCornerRadius),
            Padding = new Thickness(SpacingSm, 2, SpacingSm, 2),
            VerticalAlignment = VerticalAlignment.Center,
            Child = row,
        };
    }

    /// <summary>生成 Fluent 2 分组卡片容器（实体卡片表面，遵循 DesignTokens 间距与圆角）。</summary>
    public static Border CreateSectionCard(
        string title,
        out StackPanel bodyPanel,
        FrameworkElement? headerAction = null,
        string? moduleBrushKey = null)
    {
        bodyPanel = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = SpacingSm,
        };

        var header = new Grid { ColumnSpacing = SpacingSm };
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        header.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

        var titleStack = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = SpacingSm,
            VerticalAlignment = VerticalAlignment.Center,
        };

        if (!string.IsNullOrEmpty(moduleBrushKey))
        {
            titleStack.Children.Add(new Border
            {
                Width = 3,
                Height = 16,
                CornerRadius = new CornerRadius(1.5),
                Background = GetModuleBrush(moduleBrushKey),
                VerticalAlignment = VerticalAlignment.Center,
            });
        }

        titleStack.Children.Add(new TextBlock
        {
            Text = title,
            FontSize = FontTitle,
            FontWeight = FontWeights.SemiBold,
            TextWrapping = TextWrapping.Wrap,
            VerticalAlignment = VerticalAlignment.Center,
        });

        Grid.SetColumn(titleStack, 0);
        header.Children.Add(titleStack);

        if (headerAction != null)
        {
            Grid.SetColumn(headerAction, 1);
            header.Children.Add(headerAction);
        }

        var container = new StackPanel
        {
            Orientation = Orientation.Vertical,
            Spacing = SpacingMd,
        };
        container.Children.Add(header);
        container.Children.Add(bodyPanel);

        return new Border
        {
            Background = CardBackgroundBrush,
            BorderBrush = CardStrokeBrush,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(CardCornerRadius),
            Padding = new Thickness(SpacingLg),
            Child = container,
        };
    }

    /// <summary>应用破坏性操作按钮语义样式（SemanticDanger 前景/背景提示）。</summary>
    public static Button CreateDestructiveButton(string label)
    {
        return new Button
        {
            Content = label,
            Foreground = GetSemanticTextBrush("danger"),
            CornerRadius = new CornerRadius(ControlCornerRadius),
            Padding = new Thickness(SpacingMd, SpacingXs, SpacingMd, SpacingXs),
        };
    }

    /// <summary>生成统一的弹窗内嵌提示条或表单错误信息文本。</summary>
    public static TextBlock CreateInlineErrorText(string text = "")
    {
        return new TextBlock
        {
            Text = text,
            FontSize = FontCaption,
            Foreground = GetSemanticTextBrush("danger"),
            TextWrapping = TextWrapping.Wrap,
            Visibility = string.IsNullOrEmpty(text) ? Visibility.Collapsed : Visibility.Visible,
        };
    }

    /// <summary>生成等宽字体族（优先 Cascadia Code，回落 Consolas）。</summary>
    public static FontFamily MonospaceFontFamily => new("Cascadia Code, Consolas, Courier New");
}
