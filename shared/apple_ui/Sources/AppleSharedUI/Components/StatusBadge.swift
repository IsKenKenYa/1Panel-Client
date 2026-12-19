import SwiftUI

/// 状态胶囊徽章：统一各模块列表的状态展示（Capsule 形状 + 语义色）。
public struct StatusBadge: View {
    public let text: String
    public let color: Color

    public init(text: String, color: Color) {
        self.text = text
        self.color = color
    }

    public var body: some View {
        Text(text)
            .font(.caption.weight(.medium))
            .padding(.horizontal, SemanticColors.spacingSm + 2)
            .padding(.vertical, SemanticColors.spacingXs)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

/// 状态 → 语义色映射，供容器 / 应用 / 网站 / 计划任务等模块共用。
public enum StatusPalette {
    public static func containerState(_ state: String) -> Color {
        switch state.lowercased() {
        case "running": return SemanticColors.success
        case "exited", "stopped", "dead": return SemanticColors.danger
        case "paused": return SemanticColors.warning
        case "created", "restarting": return SemanticColors.info
        default: return SemanticColors.neutral
        }
    }

    public static func appStatus(_ status: String) -> Color {
        switch status.lowercased() {
        case "running", "installed", "active": return SemanticColors.success
        case "error", "failed": return SemanticColors.danger
        case "stopped", "uninstalled": return SemanticColors.neutral
        default: return SemanticColors.neutral
        }
    }

    public static func websiteStatus(_ status: String) -> Color {
        switch status.lowercased() {
        case "running", "active": return SemanticColors.success
        case "stopped": return SemanticColors.danger
        default: return SemanticColors.neutral
        }
    }

    /// 计划任务与任务日志状态：成功绿、失败红、执行中橙。
    public static func cronjobStatus(_ status: String) -> Color {
        switch status.lowercased() {
        case "success", "succeeded": return SemanticColors.success
        case "failed", "error": return SemanticColors.danger
        case "running", "executing", "pending": return SemanticColors.warning
        default: return SemanticColors.neutral
        }
    }

    /// 主机、运行环境、网关等通用在线状态。
    public static func serviceStatus(_ status: String) -> Color {
        let lower = status.lowercased()
        if lower.contains("running") || lower.contains("online") || lower.contains("active") || lower == "ok" || lower == "enabled" {
            return SemanticColors.success
        }
        if lower.contains("error") || lower.contains("fail") || lower.contains("critical") || lower.contains("danger") {
            return SemanticColors.danger
        }
        if lower.contains("warn") || lower.contains("pending") || lower.contains("restarting") {
            return SemanticColors.warning
        }
        return SemanticColors.neutral
    }
}
