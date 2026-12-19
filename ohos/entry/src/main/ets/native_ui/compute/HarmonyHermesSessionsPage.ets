import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge, menuMaterial, sheetMaterial } from '../HarmonyNativeBridge';
import {
  HARMONY_RADIUS_MD,
  destructiveActionColor,
  resolveHarmonyDarkMode,
} from '../HarmonyThemeHelpers';

@Component
export struct HarmonyHermesSessionsPage {
  @Prop agentId: number = 0;
  @Prop agentName: string = '';
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private sessions: Map<string, Object | null>[] = [];
  @State private loading: boolean = false;
  @State private errorMessage: string = '';
  @State private renameSheetVisible: boolean = false;
  @State private renameTargetId: string = '';
  @State private renameDraft: string = '';
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;

  aboutToAppear(): void {
    this.loadSessions();
  }

  private text(key: string): string {
    return this.bridge.text(key);
  }

  private str(record: Map<string, Object | null>, key: string): string {
    const value = record.get(key);
    return value === undefined || value === null ? '' : `${value}`;
  }

  /**
   * 调用 Dart 通道加载 Hermes 会话；未实现或调用失败时直接报错，不使用占位数据。
   */
  private async loadSessions(): Promise<void> {
    if (this.agentId <= 0) {
      this.errorMessage = this.text('commonErrorBadRequest');
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = new Map<string, Object | null>([['agentId', this.agentId]]);
      this.sessions = await this.bridge.invoke<Map<string, Object | null>[]>(
        'harmonyCompute/getNativeHermesSessions',
        args,
      );
    } catch (error) {
      this.sessions = [];
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private sessionSubtitle(session: Map<string, Object | null>): string {
    const time = this.str(session, 'lastActive').length > 0
      ? this.str(session, 'lastActive')
      : this.str(session, 'updatedAt');
    const detail = this.str(session, 'model').length > 0
      ? this.str(session, 'model')
      : this.str(session, 'source');
    if (time.length > 0 && detail.length > 0) {
      return `${time} · ${detail}`;
    }
    return time.length > 0 ? time : detail;
  }

  private openRename(session: Map<string, Object | null>): void {
    this.renameTargetId = this.str(session, 'id');
    this.renameDraft = this.str(session, 'title');
    this.renameSheetVisible = true;
  }

  private async submitRename(): Promise<void> {
    const title = this.renameDraft.trim();
    if (title.length === 0 || this.renameTargetId.length === 0) {
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = new Map<string, Object | null>([
        ['agentId', this.agentId],
        ['id', this.renameTargetId],
        ['title', title],
      ]);
      await this.bridge.invoke<Object | null>('harmonyCompute/renameNativeHermesSession', args);
      this.renameSheetVisible = false;
      this.getUIContext().getPromptAction().showToast({ message: this.text('commonOperationSuccess') });
      await this.loadSessions();
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private confirmDelete(session: Map<string, Object | null>): void {
    const dark = resolveHarmonyDarkMode(this.themeMode, this.getUIContext());
    this.getUIContext().showAlertDialog({
      title: this.text('commonDelete'),
      message: this.text('aiHermesSessionsDeleteConfirm'),
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: this.text('commonDelete'),
        fontColor: destructiveActionColor(dark),
        action: (): void => {
          this.deleteSession(this.str(session, 'id'));
        },
      },
    });
  }

  private async deleteSession(sessionId: string): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = new Map<string, Object | null>([
        ['agentId', this.agentId],
        ['id', sessionId],
      ]);
      await this.bridge.invoke<Object | null>('harmonyCompute/deleteNativeHermesSession', args);
      this.getUIContext().getPromptAction().showToast({ message: this.text('commonOperationSuccess') });
      await this.loadSessions();
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  @Builder
  private sessionMenu(session: Map<string, Object | null>) {
    Menu() {
      MenuItem({ content: this.text('aiHermesSessionsRename') })
        .onClick((): void => { this.openRename(session); })
      MenuItem({ content: this.text('commonDelete') })
        .onClick((): void => { this.confirmDelete(session); })
    }
  }

  @Builder
  private renameSheet() {
    Column({ space: DesignTokens.spacingLg }) {
      Text(this.text('aiHermesSessionsRename'))
        .fontSize(DesignTokens.fontTitle)
        .fontWeight(FontWeight.Medium)
        .width('100%')
      TextInput({ text: this.renameDraft, placeholder: this.text('aiHermesSessionsTitleField') })
        .height(48)
        .width('100%')
        .accessibilityText(this.text('aiHermesSessionsTitleField'))
        .onChange((content: string): void => { this.renameDraft = content; })
      Row({ space: DesignTokens.spacingMd }) {
        Button(this.text('commonCancel'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .height(48)
          .onClick((): void => { this.renameSheetVisible = false; })
        Button(this.text('commonSave'))
          .height(48)
          .enabled(!this.loading && this.renameDraft.trim().length > 0)
          .onClick((): void => { this.submitRename(); })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
    }
    .padding(DesignTokens.spacingXl)
    .width('100%')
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
              .onClick((): void => { this.loadSessions(); })
          }
          .padding(DesignTokens.spacingXl)
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.sessions.length === 0) {
          Column({ space: DesignTokens.spacingMd }) {
            Text(this.text('aiHermesSessionsEmpty'))
              .fontSize(DesignTokens.fontBody)
              .fontColor($r('sys.color.font_secondary'))
            Button(this.text('commonRefresh'))
              .height(48)
              .onClick((): void => { this.loadSessions(); })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: DesignTokens.spacingMd }) {
            ForEach(this.sessions, (session: Map<string, Object | null>): void => {
              ListItem() {
                Row({ space: DesignTokens.spacingMd }) {
                  Column({ space: DesignTokens.spacingXs }) {
                    Text(this.str(session, 'title').length > 0
                      ? this.str(session, 'title')
                      : this.str(session, 'id'))
                      .fontSize(DesignTokens.fontTitle)
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('sys.color.font_primary'))
                      .maxLines(2)
                    if (this.sessionSubtitle(session).length > 0) {
                      Text(this.sessionSubtitle(session))
                        .fontSize(DesignTokens.fontCaption)
                        .fontColor($r('sys.color.font_secondary'))
                    }
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                  Button() { SymbolGlyph($r('sys.symbol.more')).fontSize(22) }
                    .width(48)
                    .height(48)
                    .buttonStyle(ButtonStyleMode.TEXTUAL)
                    .accessibilityText(this.text('commonMore'))
                    .bindMenu(this.sessionMenu(session), { systemMaterial: menuMaterial })
                }
                .width('100%')
                .padding({
                  left: DesignTokens.spacingLg,
                  right: DesignTokens.spacingSm,
                  top: DesignTokens.spacingSm,
                  bottom: DesignTokens.spacingSm,
                })
                .constraintSize({ minHeight: 68 })
                .backgroundColor($r('sys.color.comp_background_primary'))
                .borderRadius(HARMONY_RADIUS_MD)
              }
            }, (session: Map<string, Object | null>): string => this.str(session, 'id'))
          }
          .layoutWeight(1)
          .width('100%')
          .padding(DesignTokens.spacingLg)
        }
      }
      .width('100%')
      .height('100%')
      .bindSheet($$this.renameSheetVisible, this.renameSheet, {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        systemMaterial: sheetMaterial,
      })
    }
    .title(
      this.agentName.length > 0
        ? `${this.agentName} · ${this.text('aiHermesSessionsTitle')}`
        : this.text('aiHermesSessionsTitle'),
      { barStyle: BarStyle.STANDARD },
    )
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
