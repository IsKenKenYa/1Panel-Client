import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge, sheetMaterial } from '../HarmonyNativeBridge';
import {
  HARMONY_RADIUS_MD,
  HarmonyStatusBadge,
  destructiveActionColor,
  resolveHarmonyDarkMode,
} from '../HarmonyThemeHelpers';

@Component
export struct HarmonyAgentChannelsPage {
  @Prop agentId: number = 0;
  @Prop agentName: string = '';
  @Prop agentType: string = '';
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private channels: Map<string, Object | null>[] = [];
  @State private loading: boolean = false;
  @State private errorMessage: string = '';
  @State private pairingSheetVisible: boolean = false;
  @State private pairingChannelType: string = '';
  @State private pairingCodeDraft: string = '';
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;

  aboutToAppear(): void {
    this.loadChannels();
  }

  private text(key: string): string {
    return this.bridge.text(key);
  }

  private str(record: Map<string, Object | null>, key: string): string {
    const value = record.get(key);
    return value === undefined || value === null ? '' : `${value}`;
  }

  private channelTitle(type: string): string {
    switch (type) {
      case 'feishu': return this.text('aiAgentChannelsFeishu');
      case 'telegram': return this.text('aiAgentChannelsTelegram');
      case 'discord': return this.text('aiAgentChannelsDiscord');
      case 'wecom': return this.text('aiAgentChannelsWecom');
      case 'dingtalk': return this.text('aiAgentChannelsDingTalk');
      case 'qqbot': return this.text('aiAgentChannelsQQBot');
      case 'weixin': return this.text('aiAgentChannelsWeixin');
      default: return type;
    }
  }

  /**
   * 调用 Dart 通道读取智能体渠道配置；若通道未实现或请求失败，原样呈现错误。
   */
  private async loadChannels(): Promise<void> {
    if (this.agentId <= 0) {
      this.errorMessage = this.text('commonErrorBadRequest');
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = new Map<string, Object | null>([['agentId', this.agentId]]);
      if (this.agentType.trim().length > 0) {
        args.set('agentType', this.agentType.trim());
      }
      const result = await this.bridge.invoke<Map<string, Object | null>[]>(
        'harmonyCompute/getNativeAgentChannels',
        args,
      );
      this.channels = result;
    } catch (error) {
      this.channels = [];
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private openPairingSheet(item: Map<string, Object | null>): void {
    this.pairingChannelType = this.str(item, 'type');
    this.pairingCodeDraft = this.str(item, 'pairingCode');
    this.pairingSheetVisible = true;
  }

  private async approvePairing(channelType: string, code: string): Promise<void> {
    const trimmed = code.trim();
    if (trimmed.length === 0) {
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = new Map<string, Object | null>([
        ['agentId', this.agentId],
        ['channelType', channelType],
        ['code', trimmed],
      ]);
      await this.bridge.invoke<Object | null>('harmonyCompute/approveNativeAgentChannelPairing', args);
      this.pairingSheetVisible = false;
      this.pairingCodeDraft = '';
      this.getUIContext().getPromptAction().showToast({ message: this.text('commonOperationSuccess') });
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  @Builder
  private pairingSheet() {
    Column({ space: DesignTokens.spacingLg }) {
      Text(this.text('aiAgentChannelsApprovePairing'))
        .fontSize(DesignTokens.fontTitle)
        .fontWeight(FontWeight.Medium)
        .width('100%')
      TextInput({ text: this.pairingCodeDraft, placeholder: this.text('aiAgentChannelsPairingCode') })
        .height(48)
        .width('100%')
        .accessibilityText(this.text('aiAgentChannelsPairingCode'))
        .onChange((content: string): void => { this.pairingCodeDraft = content; })
      Row({ space: DesignTokens.spacingMd }) {
        Button(this.text('commonCancel'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .height(48)
          .onClick((): void => { this.pairingSheetVisible = false; })
        Button(this.text('commonConfirm'))
          .height(48)
          .enabled(!this.loading && this.pairingCodeDraft.trim().length > 0)
          .onClick((): void => { this.approvePairing(this.pairingChannelType, this.pairingCodeDraft); })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
    }
    .padding(DesignTokens.spacingXl)
    .width('100%')
  }

  @Builder
  private channelCard(item: Map<string, Object | null>) {
    Column({ space: DesignTokens.spacingSm }) {
      Row({ space: DesignTokens.spacingMd }) {
        Column({ space: DesignTokens.spacingXs }) {
          Text(this.channelTitle(this.str(item, 'type')))
            .fontSize(DesignTokens.fontTitle)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
          if (this.str(item, 'dmPolicy').length > 0) {
            Text(`${this.text('aiAgentChannelsDmPolicy')}: ${this.str(item, 'dmPolicy')}`)
              .fontSize(DesignTokens.fontCaption)
              .fontColor($r('sys.color.font_secondary'))
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        HarmonyStatusBadge({
          label: item.get('unavailable') === true
            ? this.text('commonLoadFailedTitle')
            : this.text(item.get('enabled') === true ? 'aiAgentChannelsEnabled' : 'aiAgentChannelsDisabled'),
          tone: item.get('unavailable') === true
            ? 'warning'
            : (item.get('enabled') === true ? 'positive' : 'neutral'),
        })
      }
      .width('100%')

      if (item.get('unavailable') === true && this.str(item, 'error').length > 0) {
        Text(this.str(item, 'error'))
          .fontSize(DesignTokens.fontCaption)
          .fontColor(destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
          .width('100%')
      }

      if (this.str(item, 'accountId').length > 0) {
        Text(`${this.text('aiAgentChannelsAccountId')}: ${this.str(item, 'accountId')}`)
          .fontSize(DesignTokens.fontCaption)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
      }

      if (this.str(item, 'type') !== 'weixin'
        && item.get('unavailable') !== true
        && item.get('enabled') === true
        && item.get('dmPolicy') === 'pairing') {
        Button(this.text('aiAgentChannelsApprovePairing'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .height(48)
          .onClick((): void => {
            this.openPairingSheet(item);
          })
      }
    }
    .width('100%')
    .padding(DesignTokens.spacingLg)
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(HARMONY_RADIUS_MD)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    NavDestination() {
      Column({ space: DesignTokens.spacingMd }) {
        if (this.loading) {
          Column() { LoadingProgress().width(40).height(40) }
            .width('100%')
            .layoutWeight(1)
            .justifyContent(FlexAlign.Center)
        } else if (this.errorMessage.length > 0) {
          Column({ space: DesignTokens.spacingMd }) {
            SymbolGlyph($r('sys.symbol.exclamationmark_circle'))
              .fontSize(40)
              .fontColor([destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext()))])
            Text(this.errorMessage)
              .fontSize(DesignTokens.fontBody)
              .fontColor($r('sys.color.font_primary'))
              .textAlign(TextAlign.Center)
              .copyOption(CopyOptions.LocalDevice)
            Button(this.text('commonRetry'))
              .height(48)
              .onClick((): void => { this.loadChannels(); })
          }
          .padding(DesignTokens.spacingXl)
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.channels.length === 0) {
          Column({ space: DesignTokens.spacingMd }) {
            Text(this.text('commonEmpty'))
              .fontSize(DesignTokens.fontBody)
              .fontColor($r('sys.color.font_secondary'))
            Button(this.text('commonRefresh'))
              .height(48)
              .onClick((): void => { this.loadChannels(); })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: DesignTokens.spacingMd }) {
            ForEach(this.channels, (item: Map<string, Object | null>): void => {
              ListItem() { this.channelCard(item) }
            }, (item: Map<string, Object | null>): string => `${this.str(item, 'type')}:${this.str(item, 'accountId')}`)
          }
          .layoutWeight(1)
          .width('100%')
          .padding(DesignTokens.spacingLg)
        }
      }
      .width('100%')
      .height('100%')
      .bindSheet($$this.pairingSheetVisible, this.pairingSheet, {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        systemMaterial: sheetMaterial,
      })
    }
    .title(
      this.agentName.length > 0
        ? `${this.agentName} · ${this.text('aiAgentChannelsTitle')}`
        : this.text('aiAgentChannelsTitle'),
      { barStyle: BarStyle.STANDARD },
    )
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
