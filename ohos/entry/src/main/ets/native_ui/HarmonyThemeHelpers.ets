import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { DesignTokens } from '../theme/DesignTokens';

/**
 * 判断当前上下文是否处于深色模式。
 */
export function resolveHarmonyDarkMode(themeMode: string, context: UIContext): boolean {
  if (themeMode === 'dark') {
    return true;
  }
  if (themeMode === 'light') {
    return false;
  }
  const hostContext = context.getHostContext();
  if (hostContext === undefined) {
    return false;
  }
  return (hostContext as common.UIAbilityContext).config.colorMode ===
    ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
}

/**
 * 按语义等级与明暗模式返回满足 WCAG 2.2 AA 的前景色。
 */
export function semanticToneTextColor(tone: string, dark: boolean): string {
  if (tone === 'positive' || tone === 'success' || tone === 'running' || tone === 'completed') {
    return dark ? DesignTokens.semanticSuccessTextDark : DesignTokens.semanticSuccessTextLight;
  }
  if (tone === 'warning' || tone === 'pending' || tone === 'paused') {
    return dark ? DesignTokens.semanticWarningTextDark : DesignTokens.semanticWarningTextLight;
  }
  if (tone === 'negative' || tone === 'danger' || tone === 'error' || tone === 'failed') {
    return dark ? DesignTokens.semanticDangerTextDark : DesignTokens.semanticDangerTextLight;
  }
  if (tone === 'info' || tone === 'waiting') {
    return dark ? DesignTokens.semanticInfoTextDark : DesignTokens.semanticInfoTextLight;
  }
  return dark ? DesignTokens.accentNeutralDark : DesignTokens.accentNeutralLight;
}

/**
 * 按语义等级返回徽标圆点颜色。
 */
export function semanticToneDotColor(tone: string): string {
  if (tone === 'positive' || tone === 'success' || tone === 'running' || tone === 'completed') {
    return DesignTokens.semanticSuccess;
  }
  if (tone === 'warning' || tone === 'pending' || tone === 'paused') {
    return DesignTokens.semanticWarning;
  }
  if (tone === 'negative' || tone === 'danger' || tone === 'error' || tone === 'failed') {
    return DesignTokens.semanticDanger;
  }
  if (tone === 'info' || tone === 'waiting') {
    return DesignTokens.semanticInfo;
  }
  return DesignTokens.moduleTerminal;
}

/**
 * 破坏性操作确认按钮颜色（来自 DesignTokens 语义令牌）。
 */
export function destructiveActionColor(dark: boolean): string {
  return dark ? DesignTokens.semanticDangerTextDark : DesignTokens.semanticDanger;
}

/**
 * 连续圆角常量，对应设计系统 HarmonyOS 连续曲率规范。
 */
export const HARMONY_RADIUS_SM: number = 10;
export const HARMONY_RADIUS_MD: number = 16;
export const HARMONY_RADIUS_LG: number = 22;
export const HARMONY_RADIUS_XL: number = 24;

/**
 * 统一语义状态徽标：圆点 + 文字，避免仅靠颜色传达状态。
 */
@Component
export struct HarmonyStatusBadge {
  @Prop label: string = '';
  @Prop tone: string = 'neutral';
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';

  build() {
    Row({ space: DesignTokens.spacingXs }) {
      Circle({ width: 6, height: 6 })
        .fill(semanticToneDotColor(this.tone))
        .accessibilityLevel('no')
      Text(this.label)
        .fontSize(DesignTokens.fontCaption)
        .fontWeight(FontWeight.Medium)
        .fontColor(semanticToneTextColor(this.tone, resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .padding({
      left: DesignTokens.spacingSm,
      right: DesignTokens.spacingSm,
      top: DesignTokens.spacingXs,
      bottom: DesignTokens.spacingXs,
    })
    .borderRadius(HARMONY_RADIUS_SM)
    .backgroundColor($r('sys.color.comp_background_tertiary'))
  }
}
