import { webview } from '@kit.ArkWeb';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { media } from '@kit.MediaKit';
import { Log } from '@ohos/flutter_ohos';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge, menuMaterial } from '../HarmonyNativeBridge';
import {
  HARMONY_RADIUS_MD,
  destructiveActionColor,
  resolveHarmonyDarkMode,
} from '../HarmonyThemeHelpers';

let nextFilePreviewSession: number = 0;

function formatAudioTime(milliseconds: number): string {
  const totalSeconds = Math.max(0, Math.floor(milliseconds / 1000));
  const minutes = Math.floor(totalSeconds / 60);
  const seconds = totalSeconds % 60;
  return `${minutes.toString().padStart(2, '0')}:${seconds.toString().padStart(2, '0')}`;
}

@Component
export struct HarmonyFileContentPage {
  editable: boolean = false;
  routeArguments: Map<string, Object | null> = new Map<string, Object | null>();
  onBack: () => void = (): void => {};
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private loading: boolean = true;
  @State private saving: boolean = false;
  @State private content: string = '';
  @State private originalContent: string = '';
  @State private errorMessage: string = '';
  @State private previewKind: string = '';
  @State private localPath: string = '';
  @State private canLoadMore: boolean = false;
  @State private encoding: string = 'utf-8';
  @State private audioState: string = 'idle';
  @State private audioPositionMs: number = 0;
  @State private audioDurationMs: number = 0;
  @State private audioError: string = '';
  @State private pdfError: string = '';
  private session: string = (++nextFilePreviewSession).toString();
  private webController: webview.WebviewController = new webview.WebviewController();
  private avPlayer: media.AVPlayer | null = null;
  private audioFile: fs.File | null = null;
  private active: boolean = false;

  aboutToAppear(): void {
    this.active = true;
    this.load(false);
  }

  aboutToDisappear(): void {
    this.active = false;
    this.releaseAudioPlayer();
    if (this.previewKind === 'pdf') {
      try {
        this.webController.stop();
      } catch (error) {
        Log.w('HarmonyFileContentPage', `Web stop skipped: ${(error as Error).message}`);
      }
    }
    if (this.editable) return;
    const args = new Map<string, Object | null>();
    args.set('session', this.session);
    HarmonyNativeBridge.instance.invoke<Object | null>('releaseHarmonyFilePreview', args);
  }

  private text(key: string): string {
    return HarmonyNativeBridge.instance.text(key);
  }

  private argumentsForFile(): Map<string, Object | null> {
    const args = new Map<string, Object | null>();
    args.set('path', this.routeArguments.get('path') as string);
    args.set('name', this.routeArguments.get('name') as string);
    args.set('size', (this.routeArguments.get('size') as number | null) ?? null);
    args.set('session', this.session);
    return args;
  }

  private async load(append: boolean): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = this.argumentsForFile();
      if (this.editable) {
        args.set('encoding', this.encoding);
        this.originalContent = await HarmonyNativeBridge.instance.invoke<string>('getHarmonyFileEditor', args);
        this.content = this.originalContent;
      } else {
        args.set('next', append);
        const preview = await HarmonyNativeBridge.instance.invoke<Map<string, Object | null>>(
          'getHarmonyFilePreview', args,
        );
        const content = (preview.get('content') as string | null) ?? '';
        if (append) {
          if (content.length > 0) this.content += '\n' + content;
        } else {
          this.content = content;
          this.previewKind = preview.get('kind') as string;
          this.localPath = (preview.get('localPath') as string | null) ?? '';
          this.pdfError = '';
          this.audioError = '';
          if (this.previewKind === 'audio' && this.localPath.length > 0) {
            await this.initAudioPlayer(this.localPath);
          }
        }
        this.canLoadMore = preview.get('hasMore') === true;
      }
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private async save(): Promise<void> {
    if (this.saving || this.loading) return;
    this.saving = true;
    try {
      const content = this.content;
      const args = this.argumentsForFile();
      args.set('content', content);
      args.set('encoding', this.encoding);
      await HarmonyNativeBridge.instance.invoke<Object | null>('saveHarmonyFileEditor', args);
      this.originalContent = content;
      this.getUIContext().getPromptAction().showToast({ message: this.text('filesEditorSaved') });
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    } finally {
      this.saving = false;
    }
  }

  private confirmDiscard(message: string, action: () => void): void {
    this.getUIContext().showAlertDialog({
      title: this.text('filesEditorUnsaved'),
      message: message,
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: { value: this.text('filesEditorDiscardChanges'), action: action },
    });
  }

  private requestBack(): boolean {
    if (this.saving) return true;
    if (!this.editable || this.content === this.originalContent) return false;
    this.confirmDiscard(this.text('filesEditorDiscardChanges'), this.onBack);
    return true;
  }

  private selectEncoding(encoding: string): void {
    if (encoding === this.encoding) return;
    const reload = (): void => {
      this.encoding = encoding;
      this.load(false);
    };
    if (this.content === this.originalContent) {
      reload();
    } else {
      this.confirmDiscard(this.text('filesEditorReloadConfirm'), reload);
    }
  }

  private encodingMenu(): MenuElement[] {
    const encodings = ['utf-8', 'gbk', 'gb2312', 'big5', 'iso-8859-1', 'ascii'];
    return encodings.map((encoding: string): MenuElement => {
      return { value: encoding.toUpperCase(), action: (): void => { this.selectEncoding(encoding); } };
    });
  }

  private async initAudioPlayer(path: string): Promise<void> {
    this.releaseAudioPlayer();
    this.audioState = 'initializing';
    this.audioError = '';
    this.audioPositionMs = 0;
    this.audioDurationMs = 0;
    try {
      const player = await media.createAVPlayer();
      if (!this.active) {
        await player.release();
        return;
      }
      this.avPlayer = player;
      player.on('stateChange', (state: string): void => {
        if (!this.active) return;
        this.audioState = state;
        if (state === 'initialized') {
          player.prepare().catch((error: BusinessError): void => {
            if (!this.active) return;
            this.audioError = error.message;
          });
        } else if (state === 'prepared') {
          this.audioDurationMs = player.duration > 0 ? player.duration : 0;
        }
      });
      player.on('timeUpdate', (time: number): void => {
        if (this.active) {
          this.audioPositionMs = time;
        }
      });
      player.on('durationUpdate', (duration: number): void => {
        if (this.active && duration > 0) {
          this.audioDurationMs = duration;
        }
      });
      player.on('error', (error: BusinessError): void => {
        if (this.active) {
          this.audioError = error.message;
        }
      });
      const file = fs.openSync(path, fs.OpenMode.READ_ONLY);
      this.audioFile = file;
      player.url = `fd://${file.fd}`;
    } catch (error) {
      this.releaseAudioPlayer();
      this.audioError = (error as Error).message;
      this.audioState = 'error';
    }
  }

  private closeAudioFile(file: fs.File | null): void {
    if (file === null) return;
    try {
      fs.closeSync(file);
    } catch (error) {
      Log.w('HarmonyFileContentPage', `Audio fd close failed: ${(error as Error).message}`);
    }
  }

  private releaseAudioPlayer(): void {
    const player = this.avPlayer;
    const file = this.audioFile;
    this.avPlayer = null;
    this.audioFile = null;
    if (player !== null) {
      player.release().catch((error: BusinessError): void => {
        Log.w('HarmonyFileContentPage', `AVPlayer release failed: ${error.message}`);
      }).finally((): void => {
        this.closeAudioFile(file);
      });
    } else {
      this.closeAudioFile(file);
    }
  }

  private async toggleAudioPlayback(): Promise<void> {
    const player = this.avPlayer;
    if (player === null) return;
    try {
      if (this.audioState === 'playing') {
        await player.pause();
      } else if (this.audioState === 'prepared' || this.audioState === 'paused' || this.audioState === 'completed') {
        await player.play();
      }
    } catch (error) {
      this.audioError = (error as Error).message;
    }
  }

  private async stopAudioPlayback(): Promise<void> {
    const player = this.avPlayer;
    if (player === null) return;
    try {
      await player.stop();
      this.audioPositionMs = 0;
    } catch (error) {
      this.audioError = (error as Error).message;
    }
  }

  private seekAudio(positionMs: number): void {
    const player = this.avPlayer;
    if (player === null) return;
    player.seek(Math.max(0, Math.round(positionMs)));
    this.audioPositionMs = positionMs;
  }

  @Builder
  private pdfPreview() {
    Column({ space: DesignTokens.spacingSm }) {
      if (this.pdfError.length > 0) {
        Column({ space: DesignTokens.spacingMd }) {
          SymbolGlyph($r('sys.symbol.doc_text'))
            .fontSize(40)
            .fontColor([$r('sys.color.icon_secondary')])
            .accessibilityLevel('no')
          Text(this.pdfError)
            .fontSize(DesignTokens.fontBody)
            .fontColor(destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
            .textAlign(TextAlign.Center)
          Button(this.text('transferOpenFile'))
            .height(48)
            .onClick((): void => { this.openLocalPreview(); })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .padding(DesignTokens.spacingXl)
      } else {
        Row({ space: DesignTokens.spacingSm }) {
          Text(this.text('filesPreviewTitle'))
            .fontSize(DesignTokens.fontCaption)
            .fontColor($r('sys.color.font_secondary'))
            .layoutWeight(1)
          Button(this.text('transferOpenFile'), { buttonStyle: ButtonStyleMode.TEXTUAL })
            .height(48)
            .onClick((): void => { this.openLocalPreview(); })
        }
        .width('100%')

        Web({ src: 'file://' + this.localPath, controller: this.webController })
          .width('100%')
          .layoutWeight(1)
          .fileAccess(true)
          .zoomAccess(true)
          .domStorageAccess(true)
          .mixedMode(MixedMode.None)
          .backgroundColor($r('sys.color.comp_background_primary'))
          .borderRadius(HARMONY_RADIUS_MD)
          .onLoadIntercept((event): boolean => {
            const url: string = event.data.getRequestUrl();
            return !url.startsWith('file://');
          })
          .onErrorReceive((event): void => {
            if (this.active) {
              this.pdfError = event.error.getErrorInfo();
            }
          })
      }
    }
    .width('100%')
    .layoutWeight(1)
  }

  @Builder
  private audioPreview() {
    Column({ space: DesignTokens.spacingLg }) {
      Column({ space: DesignTokens.spacingMd }) {
        SymbolGlyph(this.audioState === 'playing' ? $r('sys.symbol.pause') : $r('sys.symbol.play'))
          .fontSize(48)
          .fontColor([DesignTokens.moduleFiles])
          .accessibilityLevel('no')
        Text(this.routeArguments.get('name') as string)
          .fontSize(DesignTokens.fontTitle)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .textAlign(TextAlign.Center)
          .maxLines(2)

        if (this.audioError.length > 0) {
          Text(this.audioError)
            .fontSize(DesignTokens.fontBody)
            .fontColor(destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
            .textAlign(TextAlign.Center)
        } else {
          Slider({
            value: this.audioPositionMs,
            min: 0,
            max: this.audioDurationMs > 0 ? this.audioDurationMs : 1,
          })
            .width('100%')
            .enabled(this.audioDurationMs > 0)
            .accessibilityText(this.text('filesPreviewTitle'))
            .onChange((value: number, mode: SliderChangeMode): void => {
              if (mode === SliderChangeMode.End) {
                this.seekAudio(value);
              }
            })
          Row() {
            Text(formatAudioTime(this.audioPositionMs))
              .fontSize(DesignTokens.fontCaption)
              .fontColor($r('sys.color.font_secondary'))
            Blank()
            Text(formatAudioTime(this.audioDurationMs))
              .fontSize(DesignTokens.fontCaption)
              .fontColor($r('sys.color.font_secondary'))
          }
          .width('100%')

          Row({ space: DesignTokens.spacingMd }) {
            Button(this.audioState === 'playing'
              ? this.text('transferPause')
              : this.audioState === 'paused'
                ? this.text('transferResume')
                : this.text('commonStart'))
              .height(48)
              .constraintSize({ minWidth: 96 })
              .enabled(this.audioState === 'prepared' || this.audioState === 'playing' ||
                this.audioState === 'paused' || this.audioState === 'completed')
              .onClick((): void => { this.toggleAudioPlayback(); })
            Button(this.text('commonStop'), { buttonStyle: ButtonStyleMode.TEXTUAL })
              .height(48)
              .constraintSize({ minWidth: 80 })
              .enabled(this.audioState === 'playing' || this.audioState === 'paused')
              .onClick((): void => { this.stopAudioPlayback(); })
          }
          .justifyContent(FlexAlign.Center)
        }

        Button(this.text('transferOpenFile'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .height(48)
          .onClick((): void => { this.openLocalPreview(); })
      }
      .width('100%')
      .constraintSize({ maxWidth: 480 })
      .padding(DesignTokens.spacingXl)
      .backgroundColor($r('sys.color.comp_background_primary'))
      .borderRadius(HARMONY_RADIUS_MD)
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  private async openLocalPreview(): Promise<void> {
    try {
      const args = new Map<string, Object | null>();
      args.set('localPath', this.localPath);
      if (await HarmonyNativeBridge.instance.invoke<boolean>('openHarmonyFilePreview', args)) return;
      this.getUIContext().getPromptAction().showToast({ message: this.text('transferOpenFileError') });
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    }
  }

  @Builder
  private fileText() {
    Scroll() {
      Column({ space: 12 }) {
        Text(this.content)
          .fontSize(14)
          .fontFamily('monospace')
          .copyOption(CopyOptions.LocalDevice)
          .fontColor($r('sys.color.font_primary'))
          .width('100%')
        if (this.canLoadMore) {
          Button(this.text('commonLoad'))
            .height(48)
            .enabled(!this.loading)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick((): void => { this.load(true); })
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(16)
    }
    .align(Alignment.TopStart)
    .width('100%')
    .layoutWeight(1)
  }

  build() {
    NavDestination() {
      Column({ space: 8 }) {
        if (this.errorMessage.length > 0) {
          Column({ space: 12 }) {
            Text(this.errorMessage).fontSize(16).textAlign(TextAlign.Center)
              .fontColor($r('sys.color.font_secondary'))
            Button(this.text('commonRetry')).height(48)
              .onClick((): void => { this.load(false); })
          }
          .padding(24).width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else if (this.loading && this.content.length === 0) {
          Column() { LoadingProgress().width(40).height(40) }
            .width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else if (this.editable) {
          Row({ space: 8 }) {
            Button(this.encoding.toUpperCase())
              .height(48)
              .enabled(!this.saving)
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .accessibilityText(this.text('filesEditorEncoding'))
              .bindMenu(this.encodingMenu(), { systemMaterial: menuMaterial })
            Blank()
            Button(this.text('filesEditorSave'))
              .height(48)
              .enabled(!this.saving && this.content !== this.originalContent)
              .onClick((): void => { this.save(); })
          }
          .width('100%')
          TextArea({ text: this.content })
            .width('100%')
            .layoutWeight(1)
            .fontFamily('monospace')
            .fontSize(14)
            .backgroundColor($r('sys.color.comp_background_primary'))
            .accessibilityText(this.text('filesEditorTitle'))
            .onChange((content: string): void => { this.content = content; })
        } else if (this.previewKind === 'image' && this.localPath.length > 0) {
          Image('file://' + this.localPath)
            .width('100%')
            .layoutWeight(1)
            .alt(this.routeArguments.get('name') as string)
            .objectFit(ImageFit.Contain)
            .onError((): void => { this.errorMessage = this.text('filesPreviewError'); })
        } else if (this.previewKind === 'video' && this.localPath.length > 0) {
          Video({ src: 'file://' + this.localPath })
            .width('100%')
            .layoutWeight(1)
            .controls(true)
            .objectFit(ImageFit.Contain)
            .onError((): void => { this.errorMessage = this.text('filesPreviewError'); })
        } else if (this.previewKind === 'pdf' && this.localPath.length > 0) {
          this.pdfPreview()
        } else if (this.previewKind === 'audio' && this.localPath.length > 0) {
          this.audioPreview()
        } else if (this.previewKind === 'text' || this.previewKind === 'markdown') {
          this.fileText()
        } else if (this.localPath.length > 0) {
          Column() {
            Button(this.text('transferOpenFile')).height(48)
              .onClick((): void => { this.openLocalPreview(); })
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else {
          Column() {
            Text(this.text('filesPreviewUnsupported')).fontColor($r('sys.color.font_secondary'))
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        }
      }
      .padding({ left: 16, right: 16, bottom: 16 })
      .width('100%')
      .height('100%')
    }
    .title(this.routeArguments.get('name') as string, { barStyle: BarStyle.STANDARD })
    .backgroundColor($r('sys.color.background_secondary'))
    .onBackPressed((): boolean => this.requestBack())
  }
}
