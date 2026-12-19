import { LengthMetrics } from '@kit.ArkUI';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge } from '../HarmonyNativeBridge';
import {
  HARMONY_RADIUS_MD,
  HarmonyStatusBadge,
  resolveHarmonyDarkMode,
  semanticToneTextColor,
} from '../HarmonyThemeHelpers';

@Component
export struct HarmonyAppUpdatePage {
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private checking: boolean = false;
  @State private hasChecked: boolean = false;
  @State private currentVersion: string = '';
  @State private buildNumber: string = '';
  @State private channel: string = '';
  @State private updateAvailable: boolean = false;
  @State private latestVersion: string = '';
  @State private tagName: string = '';
  @State private releaseUrl: string = '';
  @State private usedStableFallback: boolean = false;
  @State private errorKind: string = '';
  @State private errorMessage: string = '';
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;

  aboutToAppear(): void {
    this.checkForUpdate();
  }

  private text(key: string): string {
    return this.bridge.text(key);
  }

  private str(map: Map<string, Object | null>, key: string): string {
    const value = map.get(key);
    return value === null || value === undefined ? '' : `${value}`;
  }

  private async checkForUpdate(): Promise<void> {
    if (this.checking) {
      return;
    }
    this.checking = true;
    this.errorKind = '';
    this.errorMessage = '';
    try {
      const result = await this.bridge.invoke<Map<string, Object | null>>('checkAppUpdate');
      this.currentVersion = this.str(result, 'currentVersion');
      this.buildNumber = this.str(result, 'buildNumber');
      this.channel = this.str(result, 'channel');
      this.updateAvailable = result.get('updateAvailable') === true;
      this.latestVersion = this.str(result, 'latestVersion');
      this.tagName = this.str(result, 'tagName');
      this.releaseUrl = this.str(result, 'releaseUrl');
      this.usedStableFallback = result.get('usedStableFallback') === true;
      this.errorKind = this.str(result, 'errorKind');
      this.errorMessage = this.str(result, 'error');
      this.hasChecked = true;
    } catch (error) {
      this.errorMessage = (error as Error).message;
      this.hasChecked = true;
    } finally {
      this.checking = false;
    }
  }

  private async openReleases(): Promise<void> {
    const args = new Map<string, Object | null>();
    args.set('id', 'releases');
    try {
      await this.bridge.invoke<Object | null>('openHarmonyAboutLink', args);
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    }
  }

  private statusTone(): string {
    if (this.checking) {
      return 'info';
    }
    if (this.errorMessage.length > 0) {
      return 'negative';
    }
    if (this.updateAvailable) {
      return 'warning';
    }
    if (this.hasChecked) {
      return 'positive';
    }
    return 'neutral';
  }

  private statusLabel(): string {
    if (this.checking) {
      return this.text('aboutUpdateChecking');
    }
    if (this.errorMessage.length > 0) {
      return this.text('aboutUpdateError');
    }
    if (this.updateAvailable) {
      const target = this.latestVersion.length > 0 ? this.latestVersion : this.tagName;
      return this.text('aboutUpdateAvailable').replace('{version}', target);
    }
    if (this.hasChecked) {
      return this.text('aboutUpdateLatest');
    }
    return this.text('settingsUpdateSubtitleIdle');
  }

  @Builder
  private infoRow(label: string, content: string) {
    Row({ space: DesignTokens.spacingMd }) {
      Text(label)
        .fontSize(DesignTokens.fontBody)
        .fontColor($r('sys.color.font_secondary'))
        .layoutWeight(1)
      Text(content.length > 0 ? content : '—')
        .fontSize(DesignTokens.fontTitle)
        .fontColor($r('sys.color.font_primary'))
        .copyOption(CopyOptions.LocalDevice)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .constraintSize({ minHeight: 52 })
    .padding({
      left: DesignTokens.spacingLg,
      right: DesignTokens.spacingLg,
      top: DesignTokens.spacingSm,
      bottom: DesignTokens.spacingSm,
    })
  }

  build() {
    NavDestination() {
      Scroll() {
        Column({ space: DesignTokens.spacingLg }) {
          Column({ space: DesignTokens.spacingMd }) {
            Row({ space: DesignTokens.spacingMd }) {
              SymbolGlyph($r('sys.symbol.arrow_up_circle'))
                .fontSize(32)
                .fontColor([DesignTokens.moduleSettings])
                .accessibilityLevel('no')
              Column({ space: DesignTokens.spacingXs }) {
                Text(this.text('settingsUpdateTitle'))
                  .fontSize(DesignTokens.fontHeadline)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('sys.color.font_primary'))
                HarmonyStatusBadge({ label: this.statusLabel(), tone: this.statusTone() })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')

            if (this.checking) {
              Row({ space: DesignTokens.spacingSm }) {
                LoadingProgress().width(24).height(24)
                Text(this.text('settingsUpdateSubtitleChecking'))
                  .fontSize(DesignTokens.fontBody)
                  .fontColor($r('sys.color.font_secondary'))
              }
              .width('100%')
            }

            if (this.errorMessage.length > 0) {
              Text(this.errorKind.length > 0 ? `${this.errorKind}: ${this.errorMessage}` : this.errorMessage)
                .fontSize(DesignTokens.fontBody)
                .fontColor(semanticToneTextColor('negative', resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
                .copyOption(CopyOptions.LocalDevice)
                .width('100%')
            }

            if (this.usedStableFallback) {
              Text(this.text('releaseChannelRelease'))
                .fontSize(DesignTokens.fontCaption)
                .fontColor(semanticToneTextColor('warning', resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
                .width('100%')
            }
          }
          .width('100%')
          .padding(DesignTokens.spacingLg)
          .backgroundColor($r('sys.color.comp_background_primary'))
          .borderRadius(HARMONY_RADIUS_MD)

          Column() {
            this.infoRow(this.text('aboutVersionLabel'), this.currentVersion)
            Divider().color($r('sys.color.comp_divider')).margin({ left: DesignTokens.spacingLg })
            this.infoRow(this.text('aboutBuildLabel'), this.buildNumber)
            Divider().color($r('sys.color.comp_divider')).margin({ left: DesignTokens.spacingLg })
            this.infoRow(this.text('aboutChannelLabel'), this.channel)
            if (this.latestVersion.length > 0 || this.tagName.length > 0) {
              Divider().color($r('sys.color.comp_divider')).margin({ left: DesignTokens.spacingLg })
              this.infoRow(this.text('aboutReleaseNotesSectionTitle'),
                this.tagName.length > 0 ? this.tagName : this.latestVersion)
            }
            if (this.releaseUrl.length > 0) {
              Divider().color($r('sys.color.comp_divider')).margin({ left: DesignTokens.spacingLg })
              this.infoRow(this.text('aboutRepositoryHttpsLabel'), this.releaseUrl)
            }
          }
          .width('100%')
          .backgroundColor($r('sys.color.comp_background_primary'))
          .borderRadius(HARMONY_RADIUS_MD)

          Column({ space: DesignTokens.spacingSm }) {
            Button(this.text('aboutUpdateCheckAction'))
              .width('100%')
              .height(48)
              .enabled(!this.checking)
              .focusBox({ margin: LengthMetrics.vp(2) })
              .accessibilityText(this.text('aboutUpdateCheckAction'))
              .onClick((): void => { this.checkForUpdate(); })

            Button(this.text('aboutReleaseAction'), { buttonStyle: ButtonStyleMode.TEXTUAL })
              .width('100%')
              .height(48)
              .focusBox({ margin: LengthMetrics.vp(2) })
              .accessibilityText(this.text('aboutReleaseAction'))
              .onClick((): void => { this.openReleases(); })
          }
          .width('100%')
        }
        .width('100%')
        .constraintSize({ maxWidth: 720 })
        .padding(DesignTokens.spacingLg)
      }
      .width('100%')
      .height('100%')
      .align(Alignment.Top)
    }
    .title(this.text('settingsUpdateTitle'), { barStyle: BarStyle.STANDARD })
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
