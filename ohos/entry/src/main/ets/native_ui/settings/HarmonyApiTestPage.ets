import { LengthMetrics, SymbolGlyphModifier } from '@kit.ArkUI';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge } from '../HarmonyNativeBridge';
import {
  HARMONY_RADIUS_MD,
  HarmonyStatusBadge,
  resolveHarmonyDarkMode,
  semanticToneTextColor,
} from '../HarmonyThemeHelpers';

function readStringValue(map: Map<string, Object | null>, key: string): string {
  const value = map.get(key);
  if (value === null || value === undefined) {
    return '';
  }
  return `${value}`;
}

@Component
export struct HarmonyApiTestPage {
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private useCustomTarget: boolean = false;
  @State private loadingServer: boolean = true;
  @State private currentServerId: string = '';
  @State private currentServerName: string = '';
  @State private currentServerUrl: string = '';
  @State private currentPanelType: string = '1panel';
  @State private customUrl: string = '';
  @State private customApiKey: string = '';
  @State private customPanelType: string = '1panel';
  @State private allowInsecureTls: boolean = false;
  @State private probing: boolean = false;
  @State private hasProbed: boolean = false;
  @State private probeSuccess: boolean = false;
  @State private probeError: string = '';
  @State private operatingSystem: string = '';
  @State private responseTimeMs: number = -1;
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;
  private readonly panelTypes: string[] = ['1panel'];

  aboutToAppear(): void {
    this.loadCurrentServer();
  }

  private text(key: string): string {
    return this.bridge.text(key);
  }

  private async loadCurrentServer(): Promise<void> {
    this.loadingServer = true;
    try {
      const server = await this.bridge.invoke<Map<string, Object | null> | null>('getCurrentServer');
      if (server === null || server === undefined) {
        this.currentServerId = '';
        this.currentServerName = '';
        this.currentServerUrl = '';
        this.currentPanelType = '1panel';
        this.useCustomTarget = true;
      } else {
        this.currentServerId = readStringValue(server, 'id');
        this.currentServerName = readStringValue(server, 'name');
        this.currentServerUrl = readStringValue(server, 'url');
        const panelType = readStringValue(server, 'panelType');
        this.currentPanelType = panelType.length > 0 ? panelType : '1panel';
        if (this.customUrl.length === 0 && this.currentServerUrl.length > 0) {
          this.customUrl = this.currentServerUrl;
        }
      }
    } catch (error) {
      this.probeError = (error as Error).message;
    } finally {
      this.loadingServer = false;
    }
  }

  private canProbe(): boolean {
    if (this.probing) {
      return false;
    }
    if (this.useCustomTarget) {
      return this.customUrl.trim().length > 0 && this.customApiKey.trim().length > 0;
    }
    return this.currentServerId.length > 0 || this.currentServerUrl.length > 0;
  }

  private async runProbe(): Promise<void> {
    if (!this.canProbe()) {
      return;
    }
    this.probing = true;
    this.hasProbed = false;
    this.probeSuccess = false;
    this.probeError = '';
    this.operatingSystem = '';
    this.responseTimeMs = -1;
    try {
      const args = new Map<string, Object | null>();
      if (this.useCustomTarget) {
        args.set('url', this.customUrl.trim());
        args.set('apiKey', this.customApiKey.trim());
        args.set('panelType', this.customPanelType);
        args.set('allowInsecureTls', this.allowInsecureTls);
      } else if (this.currentServerId.length > 0) {
        args.set('serverId', this.currentServerId);
      }
      const result = await this.bridge.invoke<Map<string, Object | null>>('probePanelApi', args);
      this.probeSuccess = result.get('success') === true;
      this.probeError = readStringValue(result, 'error');
      this.operatingSystem = readStringValue(result, 'operatingSystem');
      const rawMs = result.get('responseTimeMs');
      if (typeof rawMs === 'number' && Number.isFinite(rawMs)) {
        this.responseTimeMs = Math.round(rawMs);
      }
      this.hasProbed = true;
    } catch (error) {
      this.probeSuccess = false;
      this.probeError = (error as Error).message;
      this.hasProbed = true;
    } finally {
      this.probing = false;
    }
  }

  private statusTone(): string {
    if (this.probing) {
      return 'info';
    }
    if (!this.hasProbed) {
      return 'neutral';
    }
    return this.probeSuccess ? 'positive' : 'negative';
  }

  private statusLabel(): string {
    if (this.probing) {
      return this.text('serverTestTesting');
    }
    if (!this.hasProbed) {
      return '待探测';
    }
    return this.probeSuccess ? this.text('serverTestSuccess') : this.text('serverTestFailed');
  }

  private menus(): NavigationMenuItem[] {
    return [{
      value: this.text('commonRefresh'),
      symbolIcon: new SymbolGlyphModifier($r('sys.symbol.arrow_clockwise')),
      action: (): void => { this.loadCurrentServer(); },
      isEnabled: !this.loadingServer && !this.probing,
    }];
  }

  @Builder
  private infoRow(label: string, content: string) {
    Row({ space: DesignTokens.spacingMd }) {
      Text(label)
        .fontSize(DesignTokens.fontBody)
        .fontColor($r('sys.color.font_secondary'))
      Text(content.length > 0 ? content : '—')
        .fontSize(DesignTokens.fontTitle)
        .fontColor($r('sys.color.font_primary'))
        .textAlign(TextAlign.End)
        .copyOption(CopyOptions.LocalDevice)
        .layoutWeight(1)
    }
    .width('100%')
    .constraintSize({ minHeight: 48 })
    .padding({
      left: DesignTokens.spacingLg,
      right: DesignTokens.spacingLg,
      top: DesignTokens.spacingSm,
      bottom: DesignTokens.spacingSm,
    })
  }

  @Builder
  private targetSwitcher() {
    Row({ space: DesignTokens.spacingSm }) {
      Button('当前已连服务器')
        .layoutWeight(1)
        .height(48)
        .buttonStyle(this.useCustomTarget ? ButtonStyleMode.NORMAL : ButtonStyleMode.EMPHASIZED)
        .enabled(!this.probing)
        .accessibilityText('探测当前已连服务器')
        .onClick((): void => { this.useCustomTarget = false; })
      Button('自定义探测')
        .layoutWeight(1)
        .height(48)
        .buttonStyle(this.useCustomTarget ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL)
        .enabled(!this.probing)
        .accessibilityText('探测自定义地址与密钥')
        .onClick((): void => { this.useCustomTarget = true; })
    }
    .width('100%')
  }

  @Builder
  private currentServerCard() {
    Column() {
      if (this.loadingServer) {
        Row({ space: DesignTokens.spacingSm }) {
          LoadingProgress().width(24).height(24)
          Text('正在读取当前服务器...').fontSize(DesignTokens.fontBody)
            .fontColor($r('sys.color.font_secondary'))
        }
        .width('100%')
        .padding(DesignTokens.spacingLg)
      } else if (this.currentServerId.length === 0) {
        Column({ space: DesignTokens.spacingXs }) {
          Text('当前未连接服务器')
            .fontSize(DesignTokens.fontTitle)
            .fontColor($r('sys.color.font_primary'))
          Text('可切换至自定义探测，或先在服务器管理中添加连接。')
            .fontSize(DesignTokens.fontBody)
            .fontColor($r('sys.color.font_secondary'))
        }
        .width('100%')
        .padding(DesignTokens.spacingLg)
        .alignItems(HorizontalAlign.Start)
      } else {
        this.infoRow(this.text('serverFormName'), this.currentServerName)
        Divider().color($r('sys.color.comp_divider')).margin({ left: DesignTokens.spacingLg })
        this.infoRow(this.text('serverFormUrl'), this.currentServerUrl)
        Divider().color($r('sys.color.comp_divider')).margin({ left: DesignTokens.spacingLg })
        this.infoRow(this.text('serverPanelType'), this.currentPanelType)
      }
    }
    .width('100%')
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(HARMONY_RADIUS_MD)
  }

  @Builder
  private customTargetCard() {
    Column({ space: DesignTokens.spacingMd }) {
      Column({ space: DesignTokens.spacingXs }) {
        Text(this.text('serverFormUrl'))
          .fontSize(DesignTokens.fontBody)
          .fontColor($r('sys.color.font_secondary'))
        TextInput({ text: this.customUrl, placeholder: this.text('serverFormUrlHint') })
          .height(48)
          .enabled(!this.probing)
          .accessibilityText(this.text('serverFormUrl'))
          .onChange((value: string): void => { this.customUrl = value; })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: DesignTokens.spacingXs }) {
        Text(this.text('serverFormApiKey'))
          .fontSize(DesignTokens.fontBody)
          .fontColor($r('sys.color.font_secondary'))
        TextInput({ text: this.customApiKey, placeholder: this.text('serverFormApiKeyHint') })
          .type(InputType.Password)
          .height(48)
          .enabled(!this.probing)
          .accessibilityText(this.text('serverFormApiKey'))
          .onChange((value: string): void => { this.customApiKey = value; })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Row({ space: DesignTokens.spacingMd }) {
        Text(this.text('serverPanelType'))
          .fontSize(DesignTokens.fontTitle)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        Select(this.panelTypes.map((panelType: string): SelectOption => ({ value: panelType })))
          .selected(this.panelTypes.indexOf(this.customPanelType) >= 0 ? this.panelTypes.indexOf(this.customPanelType) : 0)
          .value(this.customPanelType)
          .height(48)
          .enabled(!this.probing)
          .accessibilityText(this.text('serverPanelType'))
          .onSelect((index: number): void => { this.customPanelType = this.panelTypes[index]; })
      }
      .width('100%')

      Row({ space: DesignTokens.spacingMd }) {
        Column({ space: DesignTokens.spacingXs }) {
          Text(this.text('serverFormAllowInsecureTls'))
            .fontSize(DesignTokens.fontTitle)
            .fontColor($r('sys.color.font_primary'))
          Text(this.text('serverFormAllowInsecureTlsHint'))
            .fontSize(DesignTokens.fontCaption)
            .fontColor($r('sys.color.font_secondary'))
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        Toggle({ type: ToggleType.Switch, isOn: this.allowInsecureTls })
          .enabled(!this.probing)
          .responseRegion({ x: -6, y: -14, width: 48, height: 48 })
          .accessibilityText(this.text('serverFormAllowInsecureTls'))
          .onChange((checked: boolean): void => { this.allowInsecureTls = checked; })
      }
      .width('100%')
      .constraintSize({ minHeight: 56 })
    }
    .width('100%')
    .padding(DesignTokens.spacingLg)
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(HARMONY_RADIUS_MD)
  }

  @Builder
  private resultCard() {
    Column({ space: DesignTokens.spacingMd }) {
      Row({ space: DesignTokens.spacingMd }) {
        SymbolGlyph(this.probeSuccess ? $r('sys.symbol.checkmark_circle') :
          this.hasProbed ? $r('sys.symbol.exclamationmark_circle') : $r('sys.symbol.link'))
          .fontSize(28)
          .fontColor([this.hasProbed ?
            semanticToneTextColor(this.statusTone(), resolveHarmonyDarkMode(this.themeMode, this.getUIContext())) :
            $r('sys.color.icon_primary')])
          .accessibilityLevel('no')
        Column({ space: DesignTokens.spacingXs }) {
          Text('探测结果')
            .fontSize(DesignTokens.fontTitle)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
          HarmonyStatusBadge({ label: this.statusLabel(), tone: this.statusTone() })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')

      if (this.hasProbed || this.probing) {
        Column() {
          this.infoRow('响应耗时', this.responseTimeMs >= 0 ? `${this.responseTimeMs} ms` : '—')
          Divider().color($r('sys.color.comp_divider')).margin({ left: DesignTokens.spacingLg })
          this.infoRow('操作系统', this.operatingSystem)
        }
        .width('100%')
        .backgroundColor($r('sys.color.background_secondary'))
        .borderRadius(HARMONY_RADIUS_MD)
      }

      if (this.probeError.length > 0) {
        Column({ space: DesignTokens.spacingXs }) {
          Text('脱敏错误提示')
            .fontSize(DesignTokens.fontCaption)
            .fontColor($r('sys.color.font_secondary'))
          Text(this.probeError)
            .fontSize(DesignTokens.fontBody)
            .fontFamily('monospace')
            .fontColor(semanticToneTextColor('negative', resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
            .copyOption(CopyOptions.LocalDevice)
            .width('100%')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .padding(DesignTokens.spacingLg)
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(HARMONY_RADIUS_MD)
  }

  build() {
    NavDestination() {
      Scroll() {
        Column({ space: DesignTokens.spacingLg }) {
          this.targetSwitcher()
          if (this.useCustomTarget) {
            this.customTargetCard()
          } else {
            this.currentServerCard()
          }
          Button(this.probing ? this.text('serverTestTesting') : this.text('serverFormTest'))
            .width('100%')
            .height(48)
            .enabled(this.canProbe())
            .focusBox({ margin: LengthMetrics.vp(2) })
            .accessibilityText(this.text('serverFormTest'))
            .onClick((): void => { this.runProbe(); })
          this.resultCard()
          Row({ space: DesignTokens.spacingSm }) {
            SymbolGlyph($r('sys.symbol.checkmark_shield'))
              .fontSize(16)
              .fontColor([$r('sys.color.icon_secondary')])
              .accessibilityLevel('no')
            Text('API 密钥仅用于本次连通性探测，不会写入本地日志；错误提示已自动脱敏。')
              .fontSize(DesignTokens.fontCaption)
              .fontColor($r('sys.color.font_secondary'))
              .layoutWeight(1)
          }
          .width('100%')
          .padding({ left: DesignTokens.spacingSm, right: DesignTokens.spacingSm })
        }
        .width('100%')
        .constraintSize({ maxWidth: 720 })
        .padding(DesignTokens.spacingLg)
      }
      .width('100%')
      .height('100%')
      .align(Alignment.Top)
    }
    .title('API 连通性探测', { barStyle: BarStyle.STANDARD })
    .menus(this.menus())
    .backgroundColor($r('sys.color.background_secondary'))
    .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.BOTTOM])
  }
}
