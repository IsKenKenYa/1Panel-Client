import { LengthMetrics, SymbolGlyphModifier } from '@kit.ArkUI';
import { pasteboard } from '@kit.BasicServicesKit';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge } from '../HarmonyNativeBridge';
import { HARMONY_RADIUS_MD } from '../HarmonyThemeHelpers';

function readPreviewString(map: Map<string, Object | null>, key: string): string {
  const value = map.get(key);
  if (value === null || value === undefined) {
    return '';
  }
  return `${value}`;
}

@Component
export struct HarmonyLogPreviewPage {
  @State private isLoading: boolean = true;
  @State private isSaving: boolean = false;
  @State private loadError: string = '';
  @State private aiPreview: string = '';
  @State private humanPreview: string = '';
  @State private latestErrorId: string = '';
  @State private privacyNotice: string = '';
  @State private generatedAt: string = '';
  @State private selectedTab: number = 0;
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;

  private text(key: string): string { return this.bridge.text(key); }

  private async load(): Promise<void> {
    this.isLoading = true;
    this.loadError = '';
    try {
      const aiArgs = new Map<string, Object | null>();
      aiArgs.set('format', 'aiAgent');
      aiArgs.set('maxLogLines', 200);
      const aiBundle = await this.bridge.invoke<Map<string, Object | null>>(
        'previewSanitizedDiagnosticBundle', aiArgs);
      this.aiPreview = readPreviewString(aiBundle, 'text');
      this.latestErrorId = readPreviewString(aiBundle, 'latestErrorId');
      this.privacyNotice = readPreviewString(aiBundle, 'privacyNotice');
      this.generatedAt = readPreviewString(aiBundle, 'generatedAt');

      const humanArgs = new Map<string, Object | null>();
      humanArgs.set('format', 'humanReadable');
      humanArgs.set('maxLogLines', 200);
      const humanBundle = await this.bridge.invoke<Map<string, Object | null>>(
        'previewSanitizedDiagnosticBundle', humanArgs);
      this.humanPreview = readPreviewString(humanBundle, 'text');
    } catch (error) {
      this.loadError = (error as Error).message;
    } finally {
      this.isLoading = false;
    }
  }

  private async copyLatestErrorId(): Promise<void> {
    if (this.latestErrorId.length === 0) {
      return;
    }
    try {
      await pasteboard.getSystemPasteboard().setData(
        pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.latestErrorId),
      );
      this.getUIContext().getPromptAction().showToast({ message: this.text('commonCopied') });
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    }
  }

  private confirmExport(): void {
    this.getUIContext().showAlertDialog({
      title: this.text('diagnosticBundleExportTitle'),
      message: `${this.text('diagnosticBundleExportSubtitle')}\n\n${this.text('settingsFeedbackLogExportWarningMessage')}`,
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: this.text('settingsFeedbackLogExportConfirm'),
        action: (): void => { this.exportBundle(); },
      },
    });
  }

  private async exportBundle(): Promise<void> {
    this.isSaving = true;
    try {
      const args = new Map<string, Object | null>();
      args.set('format', this.selectedTab === 0 ? 'aiAgent' : 'humanReadable');
      args.set('maxLogLines', 200);
      const result = await this.bridge.invoke<Map<string, Object | null>>(
        'exportSanitizedDiagnosticBundle', args);
      if (result.get('wasCancelled') === true) return;
      if (result.get('success') !== true) throw new Error(readPreviewString(result, 'errorMessage'));
      const displayName = result.get('displayName') as string | null;
      const message = result.get('privateFallbackUsed') === true ? this.text('fileSavePrivateFallback') :
        displayName === null || displayName.length === 0 ? this.text('fileSaveSuccessDownloads') :
          this.text('fileSaveSuccessPicker').replace('{displayName}', displayName);
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    } finally {
      this.isSaving = false;
    }
  }

  private menus(): NavigationMenuItem[] {
    return [{
      value: this.text('commonRefresh'),
      symbolIcon: new SymbolGlyphModifier($r('sys.symbol.arrow_clockwise')),
      action: (): void => { this.load(); },
      isEnabled: !this.isLoading && !this.isSaving,
    }];
  }

  @Builder
  private preview(content: string) {
    Scroll() {
      Text(content.trim().length > 0 ? content : this.text('systemSettingsAppLogsPreviewEmpty'))
        .fontSize(DesignTokens.fontMono)
        .fontFamily('monospace')
        .fontColor($r('sys.color.font_primary'))
        .copyOption(CopyOptions.LocalDevice)
        .width('100%')
        .padding(DesignTokens.spacingLg)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.TopStart)
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(HARMONY_RADIUS_MD)
  }

  build() {
    NavDestination() {
      Column({ space: DesignTokens.spacingMd }) {
        if (this.isLoading) {
          LoadingProgress().width(48).height(48).layoutWeight(1)
        } else if (this.loadError.length > 0) {
          Column({ space: 16 }) {
            Text(this.loadError).fontSize(16).fontColor($r('sys.color.font_primary'))
            Button(this.text('commonRetry')).height(48).onClick((): void => { this.load(); })
          }.padding(24).layoutWeight(1)
        } else {
          Column({ space: DesignTokens.spacingXs }) {
            Row({ space: DesignTokens.spacingSm }) {
              SymbolGlyph($r('sys.symbol.checkmark_shield'))
                .fontSize(18)
                .fontColor([DesignTokens.semanticSuccess])
                .accessibilityLevel('no')
              Text(this.text('diagnosticBundlePrivacyBadge'))
                .fontSize(DesignTokens.fontCaption)
                .fontColor($r('sys.color.font_primary'))
                .layoutWeight(1)
            }
            .width('100%')
            if (this.latestErrorId.length > 0) {
              Row({ space: DesignTokens.spacingSm }) {
                Text(`${this.text('diagnosticLatestErrorTitle')}：${this.latestErrorId}`)
                  .fontSize(DesignTokens.fontCaption)
                  .fontFamily('monospace')
                  .fontColor($r('sys.color.font_secondary'))
                  .layoutWeight(1)
                Button(this.text('commonCopy'), { buttonStyle: ButtonStyleMode.TEXTUAL })
                  .height(36)
                  .accessibilityText(this.text('diagnosticCopyErrorId'))
                  .onClick((): void => { this.copyLatestErrorId(); })
              }
              .width('100%')
            }
            if (this.generatedAt.length > 0) {
              Text(`${this.bridge.isEnglishLocale() ? 'Generated at: ' : '生成时间：'}${this.generatedAt}`)
                .fontSize(DesignTokens.fontCaption)
                .fontColor($r('sys.color.font_secondary'))
            }
          }
          .width('100%')
          .padding(DesignTokens.spacingMd)
          .backgroundColor($r('sys.color.comp_background_primary'))
          .borderRadius(HARMONY_RADIUS_MD)
          .alignItems(HorizontalAlign.Start)

          Tabs({ index: this.selectedTab }) {
            TabContent() { this.preview(this.aiPreview) }
              .tabBar(this.text('systemSettingsAppLogsPreviewTabAi'))
            TabContent() { this.preview(this.humanPreview) }
              .tabBar(this.text('systemSettingsAppLogsPreviewTabHuman'))
          }.layoutWeight(1).width('100%')
            .onChange((index: number): void => { this.selectedTab = index; })
        }
        Button(this.text('diagnosticBundleExportTitle'))
          .height(48)
          .width('100%')
          .enabled(!this.isLoading && !this.isSaving && this.loadError.length === 0)
          .focusBox({ margin: LengthMetrics.vp(2) })
          .accessibilityText(this.text('diagnosticBundleExportTitle'))
          .onClick((): void => { this.confirmExport(); })
      }.padding({ left: 16, right: 16, top: 8, bottom: 24 }).width('100%').height('100%')
    }
    .title(this.text('diagnosticBundlePreviewTitle'), { barStyle: BarStyle.STANDARD })
    .menus(this.menus())
    .backgroundColor($r('sys.color.background_secondary'))
    .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.BOTTOM])
    .onShown((): void => { this.load(); })
  }
}
