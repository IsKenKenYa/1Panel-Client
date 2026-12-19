import { LengthMetrics, SymbolGlyphModifier } from '@kit.ArkUI';
import { pasteboard } from '@kit.BasicServicesKit';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge } from '../HarmonyNativeBridge';
import {
  HARMONY_RADIUS_MD,
  HarmonyStatusBadge,
  destructiveActionColor,
  resolveHarmonyDarkMode,
} from '../HarmonyThemeHelpers';

interface DiagnosticErrorItem {
  id: string;
  timestamp: string;
  packageName: string;
  summary: string;
  stackFrames: string[];
}

interface DiagnosticBreadcrumbItem {
  timestamp: string;
  category: string;
  action: string;
  detail: string;
}

function readDiagString(map: Map<string, Object | null>, key: string): string {
  const value = map.get(key);
  if (value === null || value === undefined) {
    return '';
  }
  return `${value}`;
}

function readDiagNumber(map: Map<string, Object | null>, key: string): number {
  const value = map.get(key);
  if (typeof value === 'number' && Number.isFinite(value)) {
    return value;
  }
  return 0;
}

function readDiagStringArray(map: Map<string, Object | null>, key: string): string[] {
  const value = map.get(key);
  if (!Array.isArray(value)) {
    return [];
  }
  const result: string[] = [];
  for (let i = 0; i < value.length; i++) {
    const item = value[i] as Object | null;
    if (item !== null && item !== undefined) {
      result.push(`${item}`);
    }
  }
  return result;
}

@Component
export struct HarmonyFeedbackPage {
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private isLoading: boolean = true;
  @State private isBusy: boolean = false;
  @State private loadError: string = '';
  @State private logLevel: string = '';
  @State private levelLocked: boolean = true;
  @State private levels: string[] = [];
  @State private channelTitleKey: string = '';
  @State private latestErrorId: string = '';
  @State private errorCount: number = 0;
  @State private maxErrors: number = 30;
  @State private breadcrumbCount: number = 0;
  @State private maxBreadcrumbs: number = 50;
  @State private recentErrors: DiagnosticErrorItem[] = [];
  @State private recentBreadcrumbs: DiagnosticBreadcrumbItem[] = [];
  @State private expandedErrorId: string = '';
  @State private showAllBreadcrumbs: boolean = false;
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;

  private text(key: string): string { return this.bridge.text(key); }

  private levelLabel(level: string): string {
    return this.text(`systemSettingsLogLevel${level.charAt(0).toUpperCase()}${level.slice(1)}`);
  }

  private async load(): Promise<void> {
    this.isLoading = true;
    this.loadError = '';
    try {
      const result = await this.bridge.invoke<Map<string, Object | null>>('getHarmonyFeedback');
      this.logLevel = result.get('logLevel') as string;
      this.levelLocked = result.get('levelLocked') as boolean;
      this.levels = result.get('levels') as string[];
      this.channelTitleKey = result.get('channelTitleKey') as string;

      const summary = await this.bridge.invoke<Map<string, Object | null>>('getDiagnosticSummary');
      this.latestErrorId = readDiagString(summary, 'latestErrorId');
      this.errorCount = readDiagNumber(summary, 'errorCount');
      this.maxErrors = readDiagNumber(summary, 'maxErrors');
      this.breadcrumbCount = readDiagNumber(summary, 'breadcrumbCount');
      this.maxBreadcrumbs = readDiagNumber(summary, 'maxBreadcrumbs');

      const parsedErrors: DiagnosticErrorItem[] = [];
      const rawErrors = summary.get('errors');
      if (Array.isArray(rawErrors)) {
        for (let i = 0; i < rawErrors.length; i++) {
          const item = rawErrors[i] as Map<string, Object | null>;
          parsedErrors.push({
            id: readDiagString(item, 'id'),
            timestamp: readDiagString(item, 'timestamp'),
            packageName: readDiagString(item, 'packageName'),
            summary: readDiagString(item, 'summary'),
            stackFrames: readDiagStringArray(item, 'stackFrames'),
          });
        }
      }
      this.recentErrors = parsedErrors;

      const parsedBreadcrumbs: DiagnosticBreadcrumbItem[] = [];
      const rawBreadcrumbs = summary.get('breadcrumbs');
      if (Array.isArray(rawBreadcrumbs)) {
        for (let i = rawBreadcrumbs.length - 1; i >= 0; i--) {
          const item = rawBreadcrumbs[i] as Map<string, Object | null>;
          parsedBreadcrumbs.push({
            timestamp: readDiagString(item, 'timestamp'),
            category: readDiagString(item, 'category'),
            action: readDiagString(item, 'action'),
            detail: readDiagString(item, 'detail'),
          });
        }
      }
      this.recentBreadcrumbs = parsedBreadcrumbs;
    } catch (error) {
      this.loadError = (error as Error).message;
    } finally {
      this.isLoading = false;
    }
  }

  private async copyPlainText(content: string, toastKey: string): Promise<void> {
    try {
      await pasteboard.getSystemPasteboard().setData(
        pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, content),
      );
      this.getUIContext().getPromptAction().showToast({ message: this.text(toastKey) });
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    }
  }

  private async perform(method: string, args?: Map<string, Object | null>, successKey?: string): Promise<void> {
    this.isBusy = true;
    try {
      await this.bridge.invoke<Object | null>(method, args);
      if (successKey !== undefined) this.getUIContext().getPromptAction().showToast({ message: this.text(successKey) });
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    } finally {
      this.isBusy = false;
    }
  }

  private openIssues(): void {
    const args = new Map<string, Object | null>();
    args.set('id', 'issues');
    this.perform('openHarmonyAboutLink', args);
  }

  private copyTemplate(): void {
    const errorLine = this.latestErrorId.length > 0 ? this.latestErrorId : '—';
    const template = `${this.text('settingsFeedbackTemplateTitle')}\n\n` +
      `${this.text('settingsFeedbackTemplateSummary')}\n- \n\n` +
      `${this.text('settingsFeedbackTemplateRepro')}\n1. \n2. \n3. \n\n` +
      `${this.text('settingsFeedbackTemplateExpected')}\n- \n\n` +
      `${this.text('settingsFeedbackTemplateActual')}\n- \n\n` +
      `${this.text('settingsFeedbackTemplateLogs')}\n- errorId: ${errorLine}\n\n` +
      `${this.text('settingsFeedbackTemplateEnvironment')}\n- channel: ${this.text(this.channelTitleKey)}\n- app: KenPanel`;
    const args = new Map<string, Object | null>();
    args.set('template', template);
    this.perform('copyHarmonyFeedbackTemplate', args, 'commonCopied');
  }

  private async setLevel(index: number): Promise<void> {
    const args = new Map<string, Object | null>();
    args.set('level', this.levels[index]);
    await this.perform('updateHarmonyLogLevel', args, 'commonSaveSuccess');
    await this.load();
  }

  private clearLogs(): void {
    this.getUIContext().showAlertDialog({
      title: this.text('systemSettingsAppLogsClearTitle'),
      message: `${this.text('systemSettingsAppLogsClearConfirm')}\n同时会清空当前会话的内存错误与操作面包屑记录。`,
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: this.text('commonConfirm'),
        fontColor: destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())),
        action: (): void => { this.clearLogsConfirmed(); },
      },
    });
  }

  private async clearLogsConfirmed(): Promise<void> {
    const args = new Map<string, Object | null>();
    args.set('clearMemoryRing', true);
    await this.perform('clearDiagnosticLogs', args, 'storageDiagnosticLogsCleared');
    this.expandedErrorId = '';
    await this.load();
  }

  private async openPreview(): Promise<void> {
    try {
      await this.bridge.openNativePage('/settings/feedback-center/logs');
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    }
  }

  private exportBundle(): void {
    this.getUIContext().showAlertDialog({
      title: this.text('diagnosticBundleExportTitle'),
      message: `${this.text('diagnosticBundleExportSubtitle')}\n\n${this.text('settingsFeedbackLogExportWarningMessage')}`,
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: this.text('settingsFeedbackLogExportConfirm'),
        action: (): void => { this.saveBundle(); },
      },
    });
  }

  private async saveBundle(): Promise<void> {
    this.isBusy = true;
    try {
      const args = new Map<string, Object | null>();
      args.set('format', 'aiAgent');
      args.set('maxLogLines', 200);
      const result = await this.bridge.invoke<Map<string, Object | null>>('exportSanitizedDiagnosticBundle', args);
      if (result.get('wasCancelled') === true) return;
      if (result.get('success') !== true) throw new Error(readDiagString(result, 'errorMessage'));
      const displayName = result.get('displayName') as string | null;
      const message = result.get('privateFallbackUsed') === true ? this.text('fileSavePrivateFallback') :
        displayName === null || displayName.length === 0 ? this.text('fileSaveSuccessDownloads') :
          this.text('fileSaveSuccessPicker').replace('{displayName}', displayName);
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    } finally {
      this.isBusy = false;
    }
  }

  private visibleBreadcrumbs(): DiagnosticBreadcrumbItem[] {
    if (this.showAllBreadcrumbs || this.recentBreadcrumbs.length <= 10) {
      return this.recentBreadcrumbs;
    }
    return this.recentBreadcrumbs.slice(0, 10);
  }

  private menus(): NavigationMenuItem[] {
    return [{
      value: this.text('commonRefresh'),
      symbolIcon: new SymbolGlyphModifier($r('sys.symbol.arrow_clockwise')),
      action: (): void => { this.load(); },
      isEnabled: !this.isLoading && !this.isBusy,
    }];
  }

  @Builder
  private heading(label: string) {
    Text(label).fontSize(DesignTokens.fontBody).fontColor($r('sys.color.font_secondary'))
      .padding({ left: DesignTokens.spacingLg, top: DesignTokens.spacingSm, bottom: DesignTokens.spacingSm })
  }

  @Builder
  private actionRow(titleKey: string, descriptionKey: string, icon: Resource, action: () => void) {
    ListItem() {
      Button({ type: ButtonType.Normal }) {
        Row({ space: 16 }) {
          SymbolGlyph(icon).fontSize(24).fontColor([$r('sys.color.icon_primary')])
          Column({ space: 4 }) {
            Text(this.text(titleKey)).fontSize(16).fontColor($r('sys.color.font_primary'))
            Text(this.text(descriptionKey)).fontSize(14).fontColor($r('sys.color.font_secondary'))
          }.alignItems(HorizontalAlign.Start).layoutWeight(1)
          SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16).fontColor([$r('sys.color.icon_tertiary')])
        }.padding(16).width('100%').constraintSize({ minHeight: 72 })
      }.width('100%').borderRadius(0).backgroundColor($r('sys.color.comp_background_primary'))
        .enabled(!this.isBusy).onClick(action).accessibilityText(this.text(titleKey))
    }
  }

  build() {
    NavDestination() {
      if (this.isLoading) {
        LoadingProgress().width(48).height(48)
      } else if (this.loadError.length > 0) {
        Column({ space: 16 }) {
          Text(this.loadError).fontSize(16).fontColor($r('sys.color.font_primary'))
          Button(this.text('commonRetry')).height(48).onClick((): void => { this.load(); })
        }.padding(24)
      } else {
        List({ space: 16 }) {
          ListItem() {
            Row({ space: DesignTokens.spacingMd }) {
              SymbolGlyph($r('sys.symbol.checkmark_shield'))
                .fontSize(24)
                .fontColor([DesignTokens.semanticSuccess])
                .accessibilityLevel('no')
              Column({ space: 4 }) {
                Text(this.text('diagnosticBundlePrivacyBadge'))
                  .fontSize(DesignTokens.fontTitle)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('sys.color.font_primary'))
                Text(this.text('diagnosticBundleExportSubtitle'))
                  .fontSize(DesignTokens.fontCaption)
                  .fontColor($r('sys.color.font_secondary'))
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .padding(DesignTokens.spacingLg)
            .backgroundColor($r('sys.color.comp_background_primary'))
            .borderRadius(HARMONY_RADIUS_MD)
          }

          ListItem() {
            Column({ space: DesignTokens.spacingMd }) {
              Row({ space: DesignTokens.spacingSm }) {
                Text(this.text('diagnosticLatestErrorTitle'))
                  .fontSize(DesignTokens.fontBody)
                  .fontColor($r('sys.color.font_secondary'))
                  .layoutWeight(1)
                HarmonyStatusBadge({
                  label: `错误 ${this.errorCount}/${this.maxErrors} · 面包屑 ${this.breadcrumbCount}/${this.maxBreadcrumbs}`,
                  tone: this.errorCount > 0 ? 'warning' : 'positive',
                })
              }
              .width('100%')

              if (this.latestErrorId.length > 0) {
                Column({ space: DesignTokens.spacingSm }) {
                  Text(this.latestErrorId)
                    .fontSize(DesignTokens.fontTitle)
                    .minFontSize(12)
                    .maxFontSize(DesignTokens.fontTitle)
                    .maxLines(1)
                    .fontFamily('monospace')
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('sys.color.font_primary'))
                    .copyOption(CopyOptions.LocalDevice)
                    .width('100%')
                  Button(this.text('diagnosticCopyErrorId'))
                    .height(48)
                    .buttonStyle(ButtonStyleMode.NORMAL)
                    .focusBox({ margin: LengthMetrics.vp(2) })
                    .accessibilityText(this.text('diagnosticCopyErrorId'))
                    .onClick((): void => { this.copyPlainText(this.latestErrorId, 'commonCopied'); })
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
              } else {
                Text(this.text('diagnosticNoRecentError'))
                  .fontSize(DesignTokens.fontBody)
                  .fontColor($r('sys.color.font_secondary'))
              }
            }
            .width('100%')
            .padding(DesignTokens.spacingLg)
            .backgroundColor($r('sys.color.comp_background_primary'))
            .borderRadius(HARMONY_RADIUS_MD)
            .alignItems(HorizontalAlign.Start)
          }

          ListItemGroup({ header: this.heading(this.text('diagnosticBundleExportTitle')) }) {
            this.actionRow('diagnosticBundlePreviewTitle', 'diagnosticBundlePreviewSubtitle',
              $r('sys.symbol.doc_text_badge_magnifyingglass'), (): void => { this.openPreview(); })
            this.actionRow('diagnosticBundleExportTitle', 'diagnosticBundleExportSubtitle',
              $r('sys.symbol.arrow_down_circle'), (): void => { this.exportBundle(); })
          }.borderRadius(HARMONY_RADIUS_MD).clip(true)

          ListItemGroup({ header: this.heading(`近期脱敏错误 (${this.errorCount}/${this.maxErrors})`) }) {
            if (this.recentErrors.length === 0) {
              ListItem() {
                Text(this.text('diagnosticNoRecentError'))
                  .fontSize(DesignTokens.fontBody)
                  .fontColor($r('sys.color.font_secondary'))
                  .padding(DesignTokens.spacingLg)
                  .width('100%')
              }.backgroundColor($r('sys.color.comp_background_primary'))
            } else {
              ForEach(this.recentErrors, (record: DiagnosticErrorItem): void => {
                ListItem() {
                  Column({ space: DesignTokens.spacingXs }) {
                    Row({ space: DesignTokens.spacingSm }) {
                      Text(record.id)
                        .fontSize(DesignTokens.fontCaption)
                        .fontFamily('monospace')
                        .fontWeight(FontWeight.Medium)
                        .fontColor($r('sys.color.font_primary'))
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .layoutWeight(1)
                      Button(this.text('commonCopy'), { buttonStyle: ButtonStyleMode.TEXTUAL })
                        .height(48)
                        .flexShrink(0)
                        .accessibilityText(`${this.text('diagnosticCopyErrorId')} ${record.id}`)
                        .onClick((): void => { this.copyPlainText(record.id, 'commonCopied'); })
                    }
                    .width('100%')
                    Text(`${record.timestamp} · ${record.packageName}`)
                      .fontSize(DesignTokens.fontCaption)
                      .fontColor($r('sys.color.font_secondary'))
                    Text(record.summary)
                      .fontSize(DesignTokens.fontBody)
                      .fontColor($r('sys.color.font_primary'))
                      .copyOption(CopyOptions.LocalDevice)
                    if (record.stackFrames.length > 0) {
                      Button(this.expandedErrorId === record.id ? '收起堆栈' : `展开堆栈 (${record.stackFrames.length})`,
                        { buttonStyle: ButtonStyleMode.TEXTUAL })
                        .height(40)
                        .onClick((): void => {
                          this.expandedErrorId = this.expandedErrorId === record.id ? '' : record.id;
                        })
                      if (this.expandedErrorId === record.id) {
                        Text(record.stackFrames.join('\n'))
                          .fontSize(DesignTokens.fontCaption)
                          .fontFamily('monospace')
                          .fontColor($r('sys.color.font_secondary'))
                          .copyOption(CopyOptions.LocalDevice)
                          .width('100%')
                      }
                    }
                  }
                  .width('100%')
                  .padding(DesignTokens.spacingLg)
                  .alignItems(HorizontalAlign.Start)
                }.backgroundColor($r('sys.color.comp_background_primary'))
              }, (record: DiagnosticErrorItem): string => record.id)
            }
          }.borderRadius(HARMONY_RADIUS_MD).clip(true)

          ListItemGroup({ header: this.heading(`近期操作面包屑 (${this.breadcrumbCount}/${this.maxBreadcrumbs})`) }) {
            if (this.recentBreadcrumbs.length === 0) {
              ListItem() {
                Text('当前会话暂无操作面包屑')
                  .fontSize(DesignTokens.fontBody)
                  .fontColor($r('sys.color.font_secondary'))
                  .padding(DesignTokens.spacingLg)
                  .width('100%')
              }.backgroundColor($r('sys.color.comp_background_primary'))
            } else {
              ForEach(this.visibleBreadcrumbs(), (crumb: DiagnosticBreadcrumbItem, index: number): void => {
                ListItem() {
                  Column({ space: 2 }) {
                    Text(`[${crumb.category}] ${crumb.action}`)
                      .fontSize(DesignTokens.fontBody)
                      .fontColor($r('sys.color.font_primary'))
                    Text(crumb.detail.length > 0 ? `${crumb.timestamp} · ${crumb.detail}` : crumb.timestamp)
                      .fontSize(DesignTokens.fontCaption)
                      .fontColor($r('sys.color.font_secondary'))
                  }
                  .width('100%')
                  .padding({
                    left: DesignTokens.spacingLg,
                    right: DesignTokens.spacingLg,
                    top: DesignTokens.spacingSm,
                    bottom: DesignTokens.spacingSm,
                  })
                  .alignItems(HorizontalAlign.Start)
                }.backgroundColor($r('sys.color.comp_background_primary'))
              }, (crumb: DiagnosticBreadcrumbItem, index: number): string => `${crumb.timestamp}-${index}`)
              if (this.recentBreadcrumbs.length > 10) {
                ListItem() {
                  Button(this.showAllBreadcrumbs ? '收起' : `查看全部 ${this.recentBreadcrumbs.length} 条`,
                    { buttonStyle: ButtonStyleMode.TEXTUAL })
                    .width('100%')
                    .height(48)
                    .onClick((): void => { this.showAllBreadcrumbs = !this.showAllBreadcrumbs; })
                }.backgroundColor($r('sys.color.comp_background_primary'))
              }
            }
          }.borderRadius(HARMONY_RADIUS_MD).clip(true)

          ListItemGroup({ header: this.heading(this.text('settingsFeedback')) }) {
            this.actionRow('aboutFeedbackAction', 'settingsFeedbackIssueSubtitle', $r('sys.symbol.message'), (): void => { this.openIssues(); })
            this.actionRow('settingsFeedbackCopyTemplate', 'settingsFeedbackTemplateHint', $r('sys.symbol.text_clipboard'), (): void => { this.copyTemplate(); })
          }.borderRadius(HARMONY_RADIUS_MD).clip(true)

          ListItemGroup({ header: this.heading(this.text('settingsFeedbackLogsTitle')) }) {
            ListItem() {
              Row({ space: 16 }) {
                SymbolGlyph($r('sys.symbol.slider_horizontal_2')).fontSize(24).fontColor([$r('sys.color.icon_primary')])
                Column({ space: 4 }) {
                  Text(this.text('systemSettingsAppLogsLevelTitle')).fontSize(16).fontColor($r('sys.color.font_primary'))
                  if (this.levelLocked) {
                    Text(this.text('systemSettingsAppLogsLevelLocked')).fontSize(14).fontColor($r('sys.color.font_secondary'))
                  }
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                Select(this.levels.map((level: string): SelectOption => ({ value: this.levelLabel(level) })))
                  .selected(this.levels.indexOf(this.logLevel)).value(this.levelLabel(this.logLevel)).height(48)
                  .enabled(!this.levelLocked && !this.isBusy)
                  .onSelect((index: number): void => { this.setLevel(index); })
              }.padding(16).width('100%').constraintSize({ minHeight: 72 })
            }.backgroundColor($r('sys.color.comp_background_primary'))
            this.actionRow('commonClear', 'systemSettingsAppLogsClearSubtitle', $r('sys.symbol.trash'), (): void => { this.clearLogs(); })
          }.borderRadius(HARMONY_RADIUS_MD).clip(true)
        }.padding({ left: 16, right: 16, top: 16, bottom: 24 }).width('100%').height('100%')
      }
    }
    .title(this.text('settingsFeedbackCenterTitle'), { barStyle: BarStyle.STANDARD })
    .menus(this.menus())
    .backgroundColor($r('sys.color.background_secondary'))
    .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.BOTTOM])
    .onShown((): void => { this.load(); })
  }
}
