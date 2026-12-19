import SwiftUI

#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// 语义色与平台基础度量：与 `design/kenpanel-design-system/tokens.json` 的 Apple 规范对齐。
public enum SemanticColors {
    /// 页面背景
    public static var background: Color {
        #if os(iOS)
        Color(UIColor.systemBackground)
        #elseif os(macOS)
        Color(NSColor.windowBackgroundColor)
        #else
        Color.white
        #endif
    }

    /// 卡片与分组实体表面（滚动内容卡使用实体表面）
    public static var surface: Color {
        #if os(iOS)
        Color(UIColor.secondarySystemBackground)
        #elseif os(macOS)
        Color(NSColor.controlBackgroundColor)
        #else
        Color.gray.opacity(0.1)
        #endif
    }

    /// 卡片低对比度边框色
    public static var border: Color {
        #if os(iOS)
        Color(UIColor.separator)
        #elseif os(macOS)
        Color(NSColor.separatorColor)
        #else
        Color.gray.opacity(0.25)
        #endif
    }

    // 语义状态色（与 tokens.json color.semantic.* 数值一致）
    public static let success = Color(red: 0.0863, green: 0.6392, blue: 0.2902)
    public static let danger = Color(red: 0.8627, green: 0.1490, blue: 0.1490)
    public static let warning = Color(red: 0.9608, green: 0.6196, blue: 0.0431)
    public static let info = Color(red: 0.0078, green: 0.5176, blue: 0.7804)
    public static let neutral: Color = .gray

    // 间距阶梯（与 tokens.json spacing.* 一致）
    public static let spacingXs: CGFloat = 4
    public static let spacingSm: CGFloat = 8
    public static let spacingMd: CGFloat = 12
    public static let spacingLg: CGFloat = 16
    public static let spacingXl: CGFloat = 24
    public static let spacing2xl: CGFloat = 32

    // Apple 圆角阶梯（与 tokens.json platforms.apple.radius.* 一致）
    public static let radiusSm: CGFloat = 10
    public static let radiusMd: CGFloat = 16
    public static let radiusLg: CGFloat = 22
    public static let radiusXl: CGFloat = 28
}
