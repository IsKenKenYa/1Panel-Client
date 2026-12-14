import SwiftUI

/// 浮层与工具栏专用的系统玻璃背景。
///
/// 设计总纲约定：Liquid Glass 只用于浮动导航、底栏胶囊、工具栏、Sheet 与 Dialog，
/// 滚动内容卡与列表使用 `solid` 实体表面。iOS 26 与 macOS 26 起使用
/// `.glassEffect(.regular, in:)`，更早的系统版本回退到 `.regularMaterial`。
///
/// `.glassEffect(...)` 是布局修饰符之后的绘制层，调用方需把它放在 padding
/// 等布局修饰符之后，避免玻璃尺寸与内容错位。
public extension View {
    /// 在给定形状内应用玻璃背景。
    @ViewBuilder
    func chromeGlass<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            glassEffect(.regular, in: shape)
        } else {
            background(.regularMaterial, in: shape)
        }
    }
}

/// 多个玻璃元素共处一屏时的容器。
///
/// iOS 26 与 macOS 26 起用 `GlassEffectContainer` 让同屏玻璃元素共享采样并
/// 正确融合；更早的系统版本直接透传内容。
public struct ChromeGlassGroup<Content: View>: View {
    public let spacing: CGFloat?
    private let content: Content

    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    @ViewBuilder
    public var body: some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content
            }
        } else {
            content
        }
    }
}
