import SwiftUI

/// 资源占用阈值配色。
///
/// 阈值与 Dart 侧资源卡保持一致：低于 70% 用页面给定的语义主色，
/// 70% 起提示，90% 起进入危险区间。缺少数值时保留主色，
/// 由调用方显示不可用文案。
public enum GaugePalette {
    /// 提示阈值。
    public static let warningThreshold: Double = 60
    /// 危险阈值。
    public static let dangerThreshold: Double = 85

    /// 按占用百分比给出进度条与图标的颜色。
    ///
    /// 与 `design/kenpanel-design-system/MASTER.md` 健康度阈值一致：
    /// `< 60%` 使用传入主色或健康色，`60% - 84%` 警示，`>= 85%` 危险。
    public static func color(for percent: Double?, base: Color) -> Color {
        guard let percent else { return base }
        if percent >= dangerThreshold { return SemanticColors.danger }
        if percent >= warningThreshold { return SemanticColors.warning }
        return base
    }
}
