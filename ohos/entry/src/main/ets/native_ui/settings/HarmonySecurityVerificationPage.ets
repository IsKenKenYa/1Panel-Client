import { LengthMetrics, SymbolGlyphModifier } from '@kit.ArkUI';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge } from '../HarmonyNativeBridge';
import { handleActivationKey } from '../HarmonyInteractionUtils';
import {
  HARMONY_RADIUS_MD,
  HarmonyStatusBadge,
  resolveHarmonyDarkMode,
  semanticToneTextColor,
} from '../HarmonyThemeHelpers';

function readSecString(map: Map<string, Object | null>, key: string): string {
  const value = map.get(key);
  if (value === null || value === undefined) {
    return '';
  }
  return `${value}`;
}

@Component
export struct HarmonySecurityVerificationPage {
  @Prop inTab: boolean = false;
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private isLoading: boolean = true;
  @State private isOpening: boolean = false;
  @State private loadError: string = '';
  @State private serverUrl: string = '';
  @State private securityEntrance: string | null = null;
  @State private mfaLoaded: boolean = false;
  @State private mfaSuccess: boolean = false;
  @State private mfaRequiresLogin: boolean = false;
  @State private mfaEnabled: boolean | null = null;
  @State private mfaInterval: string = '';
  @State private mfaUserName: string = '';
  @State private mfaError: string = '';
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;

  private text(key: string): string { return this.bridge.text(key); }

  private async load(): Promise<void> {
    this.isLoading = true;
    this.loadError = '';
    this.mfaLoaded = false;
    this.mfaSuccess = false;
    this.mfaRequiresLogin = false;
    this.mfaEnabled = null;
    this.mfaInterval = '';
    this.mfaUserName = '';
    this.mfaError = '';
    try {
      const result = await this.bridge.invoke<Map<string, string | null>>('getHarmonyPanelEntrance');
      this.serverUrl = result.get('serverUrl') as string;
      this.securityEntrance = result.get('securityEntrance') as string | null;
      try {
        const mfa = await this.bridge.invoke<Map<string, Object | null>>('getMfaStatus');
        this.mfaSuccess = mfa.get('success') === true;
        this.mfaRequiresLogin = mfa.get('requiresSessionLogin') === true;
        const rawEnabled = mfa.get('mfaEnabled');
        this.mfaEnabled = typeof rawEnabled === 'boolean' ? rawEnabled : null;
        this.mfaInterval = readSecString(mfa, 'mfaInterval');
        this.mfaUserName = readSecString(mfa, 'userName');
        this.mfaError = readSecString(mfa, 'error');
        this.mfaLoaded = true;
      } catch (mfaErr) {
        this.mfaSuccess = false;
        this.mfaError = (mfaErr as Error).message;
        this.mfaLoaded = true;
      }
    } catch (error) {
      this.loadError = (error as Error).message;
    } finally {
      this.isLoading = false;
    }
  }

  private async openEntrance(): Promise<void> {
    this.isOpening = true;
    try {
      const args = new Map<string, Object | null>();
      args.set('serverUrl', this.serverUrl);
      args.set('securityEntrance', this.securityEntrance);
      await this.bridge.invoke<Object | null>('openHarmonyPanelEntrance', args);
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({
        message: `${this.text('aboutLinkOpenFailed')} ${(error as Error).message.slice(0, 96)}`,
      });
    } finally {
      this.isOpening = false;
    }
  }

  private mfaTone(): string {
    if (!this.mfaLoaded) return 'neutral';
    if (!this.mfaSuccess) return 'negative';
    if (this.mfaRequiresLogin) return 'info';
    if (this.mfaEnabled === true) return 'positive';
    if (this.mfaEnabled === false) return 'warning';
    return 'neutral';
  }

  private mfaBadgeLabel(): string {
    if (!this.mfaLoaded) return '读取中';
    if (!this.mfaSuccess) return '查询失败';
    if (this.mfaRequiresLogin) return '需会话登录';
    if (this.mfaEnabled === true) return '已启用 MFA';
    if (this.mfaEnabled === false) return '未启用 MFA';
    return '状态未知';
  }

  private menus(): NavigationMenuItem[] {
    return [{
      value: this.text('commonRefresh'),
      symbolIcon: new SymbolGlyphModifier($r('sys.symbol.arrow_clockwise')),
      action: (): void => { this.load(); },
      isEnabled: !this.isLoading,
    }];
  }

  @Builder
  private mfaInfoRow(label: string, content: string) {
    Row({ space: DesignTokens.spacingMd }) {
      Text(label)
        .fontSize(DesignTokens.fontBody)
        .fontColor($r('sys.color.font_secondary'))
      Text(content.length > 0 ? content : '—')
        .fontSize(DesignTokens.fontBody)
        .fontColor($r('sys.color.font_primary'))
        .textAlign(TextAlign.End)
        .layoutWeight(1)
    }
    .width('100%')
    .constraintSize({ minHeight: 36 })
  }

  @Builder
  private content() {
      if (this.isLoading) {
        Column() { LoadingProgress().width(48).height(48) }
          .width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else if (this.loadError.length > 0) {
        Column({ space: 16 }) {
          Text(this.loadError).fontSize(16).fontColor($r('sys.color.font_primary'))
          Button(this.text('commonRetry')).height(48).onClick((): void => { this.load(); })
        }.padding(24).width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else {
        List({ space: 16 }) {
          ListItem() {
            Column({ space: DesignTokens.spacingMd }) {
              Row({ space: DesignTokens.spacingMd }) {
                SymbolGlyph($r('sys.symbol.key_shield'))
                  .fontSize(24)
                  .fontColor([$r('sys.color.icon_primary')])
                  .accessibilityLevel('no')
                Column({ space: 2 }) {
                  Text('MFA 多因素认证状态')
                    .fontSize(DesignTokens.fontTitle)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('sys.color.font_primary'))
                  HarmonyStatusBadge({ label: this.mfaBadgeLabel(), tone: this.mfaTone() })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')

              if (this.mfaSuccess && !this.mfaRequiresLogin) {
                Divider().color($r('sys.color.comp_divider'))
                this.mfaInfoRow('当前账户', this.mfaUserName)
                this.mfaInfoRow('验证周期', this.mfaInterval.length > 0 ? `${this.mfaInterval} 分钟` : '—')
              } else if (this.mfaRequiresLogin) {
                Text('当前服务器需先在网页安全入口登录会话后才可读取 MFA 状态。')
                  .fontSize(DesignTokens.fontBody)
                  .fontColor($r('sys.color.font_secondary'))
                  .width('100%')
              }

              if (this.mfaError.length > 0) {
                Text(this.mfaError)
                  .fontSize(DesignTokens.fontCaption)
                  .fontColor(semanticToneTextColor('negative', resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
                  .copyOption(CopyOptions.LocalDevice)
                  .width('100%')
              }
            }
            .width('100%')
            .padding(DesignTokens.spacingLg)
            .backgroundColor($r('sys.color.comp_background_primary'))
            .borderRadius(HARMONY_RADIUS_MD)
            .alignItems(HorizontalAlign.Start)
          }

          ListItemGroup() {
            ListItem() {
              Row({ space: 12 }) {
                SymbolGlyph($r('sys.symbol.person'))
                  .fontSize(24).fontColor([$r('sys.color.icon_primary')])
                Column({ space: 4 }) {
                  Text(this.text('settingsPanelAccountSecurity')).fontSize(16)
                    .fontColor($r('sys.color.font_primary'))
                  Text(this.text('settingsPanelAccountSecurityDescription')).fontSize(14)
                    .fontColor($r('sys.color.font_secondary')).maxLines(3)
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                SymbolGlyph($r('sys.symbol.link'))
                  .fontSize(18).fontColor([$r('sys.color.icon_secondary')])
              }.width('100%').padding(16).constraintSize({ minHeight: 72 })
            }.backgroundColor($r('sys.color.comp_background_primary'))
              .enabled(!this.isOpening)
              .accessibilityText(this.text('settingsPanelAccountSecurity'))
              .onClick((): void => { this.openEntrance(); })
              .onKeyEvent((event?: KeyEvent): boolean => handleActivationKey(
                event,
                (): void => { this.openEntrance(); },
              ))
              .focusable(true)
              .focusOnTouch(true)
              .focusBox({ margin: LengthMetrics.vp(2) })
              .hoverEffect(HoverEffect.Highlight)
          }.borderRadius(HARMONY_RADIUS_MD).clip(true)
        }.width('100%').height('100%').padding({ left: 16, right: 16, top: 16, bottom: 24 })
      }
  }

  build() {
    if (this.inTab) {
      Navigation() { this.content() }
        .title(this.text('securityPageTitle'), { barStyle: BarStyle.STANDARD })
        .titleMode(NavigationTitleMode.Mini).hideBackButton(true)
        .menus(this.menus())
        .mode(NavigationMode.Stack).width('100%').height('100%')
        .backgroundColor($r('sys.color.background_secondary'))
    } else {
      NavDestination() { this.content() }
        .title(this.text('securityPageTitle'), { barStyle: BarStyle.STANDARD })
        .menus(this.menus())
        .backgroundColor($r('sys.color.background_secondary'))
    }
  }

  aboutToAppear(): void { this.load(); }
}
