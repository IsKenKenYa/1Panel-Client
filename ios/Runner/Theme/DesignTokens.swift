// 本文件由 tool/generate_design_tokens.dart 从 design/kenpanel-design-system/tokens.json 生成，不要手改。
// 重新生成：dart run tool/generate_design_tokens.dart
// 一致性校验：dart run test/scripts/check_design_tokens.dart
// 令牌数量：颜色 49 条（强调 20 条、语义 12 条、模块徽标 17 条）、间距 6 条、字号 6 条，共 61 条。
import SwiftUI

/// KenPanel 设计令牌，iOS 与 macOS 共用。
enum DesignTokens {
    // 颜色
    // color.accent.*
    static let accentNeutralLight = Color(red: 0.2471, green: 0.2745, blue: 0.3137)
    static let accentNeutralDark = Color(red: 0.8157, green: 0.8431, blue: 0.8863)
    static let accentNeutralOnLight = Color(red: 1.0000, green: 1.0000, blue: 1.0000)
    static let accentNeutralOnDark = Color(red: 0.0667, green: 0.0745, blue: 0.0824)
    static let accentEmeraldLight = Color(red: 0.0392, green: 0.4980, blue: 0.2431)
    static let accentEmeraldDark = Color(red: 0.2902, green: 0.8706, blue: 0.5020)
    static let accentEmeraldOnLight = Color(red: 1.0000, green: 1.0000, blue: 1.0000)
    static let accentEmeraldOnDark = Color(red: 0.0196, green: 0.1804, blue: 0.0863)
    static let accentCobaltLight = Color(red: 0.1137, green: 0.3059, blue: 0.8471)
    static let accentCobaltDark = Color(red: 0.3765, green: 0.6471, blue: 0.9804)
    static let accentCobaltOnLight = Color(red: 1.0000, green: 1.0000, blue: 1.0000)
    static let accentCobaltOnDark = Color(red: 0.0392, green: 0.0980, blue: 0.1843)
    static let accentTealLight = Color(red: 0.0588, green: 0.4627, blue: 0.4314)
    static let accentTealDark = Color(red: 0.1765, green: 0.8314, blue: 0.7490)
    static let accentTealOnLight = Color(red: 1.0000, green: 1.0000, blue: 1.0000)
    static let accentTealOnDark = Color(red: 0.0157, green: 0.1843, blue: 0.1804)
    static let accentAmberLight = Color(red: 0.7059, green: 0.3255, blue: 0.0353)
    static let accentAmberDark = Color(red: 0.9843, green: 0.7490, blue: 0.1412)
    static let accentAmberOnLight = Color(red: 1.0000, green: 1.0000, blue: 1.0000)
    static let accentAmberOnDark = Color(red: 0.1608, green: 0.0941, blue: 0.0078)

    // color.semantic.*
    static let semanticSuccess = Color(red: 0.0863, green: 0.6392, blue: 0.2902)
    static let semanticSuccessTextLight = Color(red: 0.0863, green: 0.3961, blue: 0.2039)
    static let semanticSuccessTextDark = Color(red: 0.5255, green: 0.9373, blue: 0.6745)
    static let semanticWarning = Color(red: 0.9608, green: 0.6196, blue: 0.0431)
    static let semanticWarningTextLight = Color(red: 0.5725, green: 0.2510, blue: 0.0549)
    static let semanticWarningTextDark = Color(red: 0.9882, green: 0.8275, blue: 0.3020)
    static let semanticDanger = Color(red: 0.8627, green: 0.1490, blue: 0.1490)
    static let semanticDangerTextLight = Color(red: 0.6000, green: 0.1059, blue: 0.1059)
    static let semanticDangerTextDark = Color(red: 0.9882, green: 0.6471, blue: 0.6471)
    static let semanticInfo = Color(red: 0.0078, green: 0.5176, blue: 0.7804)
    static let semanticInfoTextLight = Color(red: 0.0275, green: 0.3490, blue: 0.5216)
    static let semanticInfoTextDark = Color(red: 0.4902, green: 0.8275, blue: 0.9882)

    // color.module.*
    static let moduleServers = Color(red: 0.1451, green: 0.3882, blue: 0.9216)
    static let moduleFiles = Color(red: 0.1451, green: 0.3882, blue: 0.9216)
    static let moduleContainers = Color(red: 0.0314, green: 0.5686, blue: 0.6980)
    static let moduleApps = Color(red: 0.3098, green: 0.2745, blue: 0.8980)
    static let moduleWebsites = Color(red: 0.0863, green: 0.6392, blue: 0.2902)
    static let moduleAi = Color(red: 0.4863, green: 0.2275, blue: 0.9294)
    static let moduleVm = Color(red: 0.0510, green: 0.5804, blue: 0.5333)
    static let moduleVerification = Color(red: 0.8627, green: 0.1490, blue: 0.1490)
    static let moduleSettings = Color(red: 0.2784, green: 0.3333, blue: 0.4118)
    static let moduleDashboard = Color(red: 0.0863, green: 0.6392, blue: 0.2902)
    static let moduleDatabases = Color(red: 0.9176, green: 0.3451, blue: 0.0471)
    static let moduleMonitoring = Color(red: 0.0510, green: 0.5804, blue: 0.5333)
    static let moduleFirewall = Color(red: 0.8627, green: 0.1490, blue: 0.1490)
    static let moduleTerminal = Color(red: 0.3922, green: 0.4549, blue: 0.5451)
    static let moduleOperations = Color(red: 0.0549, green: 0.6471, blue: 0.9137)
    static let moduleAlert = Color(red: 0.8510, green: 0.4667, blue: 0.0235)
    static let moduleOpenresty = Color(red: 0.0510, green: 0.5804, blue: 0.5333)

    // spacing.*
    static let spacingXs: CGFloat = 4
    static let spacingSm: CGFloat = 8
    static let spacingMd: CGFloat = 12
    static let spacingLg: CGFloat = 16
    static let spacingXl: CGFloat = 24
    static let spacing2xl: CGFloat = 32

    // typography.scale.*
    static let fontDisplay: CGFloat = 28
    static let fontHeadline: CGFloat = 22
    static let fontTitle: CGFloat = 16
    static let fontBody: CGFloat = 14
    static let fontCaption: CGFloat = 12
    static let fontMono: CGFloat = 13
}
