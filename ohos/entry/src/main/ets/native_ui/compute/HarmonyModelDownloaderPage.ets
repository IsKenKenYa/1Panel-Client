import { LengthMetrics, SymbolGlyphModifier } from '@kit.ArkUI';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge, menuMaterial } from '../HarmonyNativeBridge';
import { moduleTitleOptions } from '../HarmonyModuleTitle';
import { handleActivationKey } from '../HarmonyInteractionUtils';
import {
  HARMONY_RADIUS_MD,
  HarmonyStatusBadge,
  destructiveActionColor,
  resolveHarmonyDarkMode,
} from '../HarmonyThemeHelpers';
import {
  HarmonyComputeField,
  HarmonyComputeInfo,
  HarmonyComputeToggle,
  computeWrite,
} from './HarmonyComputeControls';

@Component
export struct HarmonyModelDownloaderPage {
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private loading: boolean = false;
  @State private errorMessage: string = '';
  @State private activeTab: number = 0;
  @State private searchText: string = '';
  @State private source: string = 'hf';
  @State private sortIndex: number = 0;
  @State private featured: Map<string, Object | null>[] = [];
  @State private market: Map<string, Object | null>[] = [];
  @State private tasks: Map<string, Object | null>[] = [];
  @State private localModels: Map<string, Object | null>[] = [];
  @State private selected: Map<string, Object | null> = new Map<string, Object | null>();
  @State private modelRepo: string = '';
  @State private modelSource: string = 'hf';
  @State private modelRevision: string = '';
  @State private modelDownloadType: string = 'all';
  @State private modelInfo: Map<string, Object | null> = new Map<string, Object | null>();
  @State private modelDir: string = '';
  @State private hfEndpoint: string = '';
  @State private hfToken: string = '';
  @State private modelScopeEndpoint: string = '';
  @State private modelScopeToken: string = '';
  @State private modelAutoSync: boolean = true;
  @State private removeFiles: boolean = false;
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;
  private readonly paths: NavPathStack = new NavPathStack();
  private readonly tabKeys: string[] = [
    'modelDownloaderFeaturedSectionTitle',
    'modelDownloaderSearchSectionTitle',
    'modelDownloaderTasksSectionTitle',
    'modelDownloaderLocalSectionTitle',
  ];
  private readonly sorts: string[] = ['trending', 'downloads', 'likes', 'updated'];

  aboutToAppear(): void {
    this.loadAll();
  }

  private text(key: string): string {
    return this.bridge.text(key);
  }

  private str(record: Map<string, Object | null>, key: string): string {
    const value = record.get(key);
    return value === undefined || value === null ? '' : `${value}`;
  }

  private items(result: Map<string, Object | null>): Map<string, Object | null>[] {
    return (result.get('items') as Map<string, Object | null>[] | undefined) ?? [];
  }

  private async loadAll(): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    try {
      const pageArgs = new Map<string, Object | null>([['page', 1], ['pageSize', 50]]);
      const results = await Promise.all([
        this.bridge.invoke<Map<string, Object | null>>('getModelDownloaderFeatured', pageArgs),
        this.bridge.invoke<Map<string, Object | null>>('getModelDownloaderTasks'),
        this.bridge.invoke<Map<string, Object | null>>('getModelDownloaderLocal'),
      ]);
      this.featured = this.items(results[0]);
      this.tasks = this.items(results[1]);
      this.localModels = this.items(results[2]);
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private async searchMarket(): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('source', this.source);
      args.set('query', this.searchText.trim());
      args.set('sort', this.sorts[this.sortIndex]);
      args.set('page', 1);
      args.set('pageSize', 50);
      this.market = this.items(await this.bridge.invoke<Map<string, Object | null>>('getModelDownloaderSearch', args));
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private async mutate(
    method: string,
    args: Map<string, Object | null>,
    refresh: boolean = true,
    toastKey: string = 'commonOperationSuccess',
  ): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    try {
      await computeWrite(method, args);
      if (toastKey.length > 0) {
        this.getUIContext().getPromptAction().showToast({ message: this.text(toastKey) });
      }
      if (refresh) {
        await this.loadAll();
      }
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private openModelInfo(item: Map<string, Object | null>): void {
    this.modelSource = item.has('preferredSource') ? this.str(item, 'preferredSource') : this.source;
    this.modelRepo = item.has('preferredRepoID') ? this.str(item, 'preferredRepoID') : this.str(item, 'repoID');
    this.modelRevision = '';
    this.modelDownloadType = 'all';
    this.modelInfo = new Map<string, Object | null>();
    this.paths.pushPath({ name: 'model-info' });
    this.loadModelInfo();
  }

  private modelArgs(): Map<string, Object | null> {
    const args = new Map<string, Object | null>();
    args.set('source', this.modelSource.toLowerCase() === 'hf' ? 'hf' : 'modelScope');
    args.set('repoID', this.modelRepo);
    if (this.modelRevision.trim().length > 0) {
      args.set('revision', this.modelRevision.trim());
    }
    return args;
  }

  private async loadModelInfo(): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    try {
      this.modelInfo = await this.bridge.invoke<Map<string, Object | null>>(
        'harmonyCompute/getNativeModelDownloadInfo',
        this.modelArgs(),
      );
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private async startDownload(): Promise<void> {
    const args = this.modelArgs();
    args.set('downloadType', this.modelDownloadType);
    await this.mutate('downloadModel', args, false, 'modelDownloaderDownloadStarted');
    if (this.errorMessage.length === 0) {
      this.paths.pop();
      this.activeTab = 2;
      await this.loadAll();
    }
  }

  private async openSettings(): Promise<void> {
    this.errorMessage = '';
    try {
      const settings = await this.bridge.invoke<Map<string, Object | null>>('getModelDownloaderSettings');
      this.modelDir = this.str(settings, 'modelDir');
      this.hfEndpoint = this.str(settings, 'hfEndpoint');
      this.hfToken = this.str(settings, 'hfToken');
      this.modelScopeEndpoint = this.str(settings, 'modelScopeEndpoint');
      this.modelScopeToken = this.str(settings, 'modelScopeToken');
      this.modelAutoSync = settings.get('featuredModelsSync') !== 'Disable';
      this.paths.pushPath({ name: 'model-settings' });
    } catch (error) {
      this.errorMessage = (error as Error).message;
    }
  }

  private async saveSettings(): Promise<void> {
    const args = new Map<string, Object | null>();
    args.set('modelDir', this.modelDir.trim());
    args.set('hfEndpoint', this.hfEndpoint.trim());
    args.set('hfToken', this.hfToken.trim());
    args.set('modelScopeEndpoint', this.modelScopeEndpoint.trim());
    args.set('modelScopeToken', this.modelScopeToken.trim());
    args.set('featuredSync', this.modelAutoSync);
    await this.mutate('updateModelDownloaderSettings', args, false, 'modelDownloaderSettingsSaveSuccess');
    if (this.errorMessage.length === 0) {
      this.paths.pop();
    }
  }

  private confirmTaskAction(item: Map<string, Object | null>, action: string): void {
    const dark = resolveHarmonyDarkMode(this.themeMode, this.getUIContext());
    const messageKey = action === 'cancel' ? 'modelDownloaderTaskCancelConfirm' : 'modelDownloaderTaskRetryConfirm';
    const titleKey = action === 'cancel' ? 'modelDownloaderTaskCancelAction' : 'modelDownloaderTaskRetryAction';
    this.getUIContext().showAlertDialog({
      title: this.text(titleKey),
      message: this.text(messageKey).replace('{name}', this.str(item, 'repoID')),
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: this.text('commonConfirm'),
        fontColor: action === 'cancel' ? destructiveActionColor(dark) : $r('sys.color.font_primary'),
        action: (): void => {
          const args = new Map<string, Object | null>([['id', item.get('id') as number]]);
          this.mutate(action === 'cancel' ? 'cancelModelTask' : 'retryModelTask', args);
        },
      },
    });
  }

  private openRemoval(item: Map<string, Object | null>, local: boolean): void {
    this.selected = item;
    this.removeFiles = local;
    this.paths.pushPath({ name: local ? 'remove-local' : 'remove-task' });
  }

  private async executeRemoval(local: boolean): Promise<void> {
    const args = new Map<string, Object | null>([['withFile', this.removeFiles]]);
    if (local) {
      const name = this.str(this.selected, 'name');
      args.set('name', name.length > 0 ? name : this.str(this.selected, 'repoID'));
      args.set('downloadType', this.str(this.selected, 'downloadType'));
    } else {
      args.set('id', this.selected.get('id') as number);
    }
    await this.mutate(local ? 'deleteLocalModel' : 'removeModelTask', args, false);
    if (this.errorMessage.length === 0) {
      this.paths.pop();
      await this.loadAll();
    }
  }

  private taskStatusLabel(item: Map<string, Object | null>): string {
    const status = this.str(item, 'status');
    const key = status.length === 0 ? '' : `modelDownloaderTaskStatus${status[0].toUpperCase()}${status.substring(1)}`;
    const translated = this.text(key);
    return translated === key ? status : translated;
  }

  private rootMenus(): NavigationMenuItem[] {
    return [
      {
        value: this.text('commonRefresh'),
        symbolIcon: new SymbolGlyphModifier($r('sys.symbol.arrow_clockwise')),
        action: (): void => { this.loadAll(); },
      },
      {
        value: this.text('modelDownloaderFeaturedSyncAction'),
        symbolIcon: new SymbolGlyphModifier($r('sys.symbol.arrow_clockwise')),
        action: (): void => { this.mutate('syncModelDownloaderFeatured', new Map<string, Object | null>()); },
      },
      {
        value: this.text('modelDownloaderSettingsAction'),
        symbolIcon: new SymbolGlyphModifier($r('sys.symbol.gearshape')),
        action: (): void => { this.openSettings(); },
      },
    ];
  }

  @Builder
  private taskMenu(item: Map<string, Object | null>) {
    Menu() {
      if (item.get('canCancel') === true) {
        MenuItem({ content: this.text('modelDownloaderTaskCancelAction') })
          .onClick((): void => { this.confirmTaskAction(item, 'cancel'); })
      }
      if (item.get('canRetry') === true) {
        MenuItem({ content: this.text('modelDownloaderTaskRetryAction') })
          .onClick((): void => { this.confirmTaskAction(item, 'retry'); })
      }
      if (item.get('canRemoveRecord') === true) {
        MenuItem({ content: this.text('modelDownloaderTaskRemoveAction') })
          .onClick((): void => { this.openRemoval(item, false); })
      }
    }
  }

  @Builder
  private modelCard(item: Map<string, Object | null>, subtitle: string) {
    Column({ space: DesignTokens.spacingSm }) {
      Text(this.str(item, 'repoID'))
        .fontSize(DesignTokens.fontTitle)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
      Text(subtitle)
        .fontSize(DesignTokens.fontCaption)
        .fontColor($r('sys.color.font_secondary'))
        .maxLines(2)
        .width('100%')
      Row() {
        Blank()
        Button(this.text('modelDownloaderModelInfoTitle'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .height(48)
          .onClick((): void => { this.openModelInfo(item); })
      }
      .width('100%')
    }
    .width('100%')
    .padding(DesignTokens.spacingLg)
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(HARMONY_RADIUS_MD)
    .alignItems(HorizontalAlign.Start)
    .focusable(true)
    .focusBox({ margin: LengthMetrics.vp(2) })
    .onClick((): void => { this.openModelInfo(item); })
    .onKeyEvent((event?: KeyEvent): boolean => handleActivationKey(
      event,
      (): void => { this.openModelInfo(item); },
    ))
  }

  @Builder
  private mainBody() {
    Column({ space: DesignTokens.spacingMd }) {
      Scroll() {
        Row({ space: DesignTokens.spacingSm }) {
          ForEach(this.tabKeys, (key: string, index: number): void => {
            Button(this.text(key), {
              buttonStyle: this.activeTab === index ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.TEXTUAL,
            })
              .height(48)
              .onClick((): void => { this.activeTab = index; })
          }, (key: string): string => key)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      if (this.activeTab === 1) {
        Row({ space: DesignTokens.spacingSm }) {
          TextInput({ text: this.searchText, placeholder: this.text('commonSearch') })
            .layoutWeight(1)
            .height(48)
            .onChange((content: string): void => { this.searchText = content; })
          Button() { SymbolGlyph($r('sys.symbol.magnifyingglass')).fontSize(20) }
            .width(48)
            .height(48)
            .accessibilityText(this.text('commonSearch'))
            .onClick((): void => { this.searchMarket(); })
        }
        Row({ space: DesignTokens.spacingSm }) {
          Select([{ value: 'Hugging Face' }, { value: 'ModelScope' }])
            .selected(this.source === 'hf' ? 0 : 1)
            .height(48)
            .layoutWeight(1)
            .accessibilityText(this.text('modelDownloaderSearchSourceLabel'))
            .onSelect((index: number): void => {
              this.source = index === 0 ? 'hf' : 'modelScope';
              this.searchMarket();
            })
          Select([
            { value: this.text('modelDownloaderSortTrending') },
            { value: this.text('modelDownloaderSortDownloads') },
            { value: this.text('modelDownloaderSortLikes') },
            { value: this.text('modelDownloaderSortUpdated') },
          ])
            .selected(this.sortIndex)
            .height(48)
            .layoutWeight(1)
            .accessibilityText(this.text('modelDownloaderSearchSortLabel'))
            .onSelect((index: number): void => {
              this.sortIndex = index;
              this.searchMarket();
            })
        }
        .width('100%')
      }

      if (this.loading) {
        LoadingProgress().width(40).height(40)
      }
      if (this.errorMessage.length > 0) {
        Text(this.errorMessage)
          .fontSize(DesignTokens.fontBody)
          .fontColor(destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
          .width('100%')
      }

      Scroll() {
        Column({ space: DesignTokens.spacingMd }) {
          if (this.activeTab === 0) {
            if (this.featured.length === 0 && !this.loading) {
              Text(this.text('commonEmpty')).fontColor($r('sys.color.font_secondary'))
            } else {
              GridRow({
                columns: { xs: 4, sm: 4, md: 8, lg: 12 },
                gutter: DesignTokens.spacingMd,
              }) {
                ForEach(this.featured, (item: Map<string, Object | null>): void => {
                  GridCol({ span: { xs: 4, sm: 4, md: 4, lg: 4 } }) {
                    this.modelCard(item, `${this.str(item, 'family')} · ${this.str(item, 'weightGB')} GB`)
                  }
                }, (item: Map<string, Object | null>): string => this.str(item, 'key'))
              }
              .width('100%')
            }
          } else if (this.activeTab === 1) {
            if (this.market.length === 0 && !this.loading) {
              Text(this.text('commonEmpty')).fontColor($r('sys.color.font_secondary'))
            } else {
              GridRow({
                columns: { xs: 4, sm: 4, md: 8, lg: 12 },
                gutter: DesignTokens.spacingMd,
              }) {
                ForEach(this.market, (item: Map<string, Object | null>): void => {
                  GridCol({ span: { xs: 4, sm: 4, md: 4, lg: 4 } }) {
                    this.modelCard(item, this.str(item, 'sizeFormatted'))
                  }
                }, (item: Map<string, Object | null>): string => this.str(item, 'repoID'))
              }
              .width('100%')
            }
          } else if (this.activeTab === 2) {
            if (this.tasks.length === 0 && !this.loading) {
              Text(this.text('commonEmpty')).fontColor($r('sys.color.font_secondary'))
            }
            ForEach(this.tasks, (item: Map<string, Object | null>): void => {
              Column({ space: DesignTokens.spacingSm }) {
                Row({ space: DesignTokens.spacingSm }) {
                  Column({ space: DesignTokens.spacingXs }) {
                    Text(this.str(item, 'repoID'))
                      .fontSize(DesignTokens.fontTitle)
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('sys.color.font_primary'))
                    HarmonyStatusBadge({
                      label: this.taskStatusLabel(item),
                      tone: this.str(item, 'statusTone'),
                    })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                  Button() { SymbolGlyph($r('sys.symbol.more')).fontSize(22) }
                    .width(48)
                    .height(48)
                    .buttonStyle(ButtonStyleMode.TEXTUAL)
                    .accessibilityText(this.text('commonMore'))
                    .bindMenu(this.taskMenu(item), { systemMaterial: menuMaterial })
                }
                .width('100%')
                Progress({ value: Math.round(((item.get('progressRatio') as number | null) ?? 0) * 100), total: 100 })
                  .width('100%')
                  .color(DesignTokens.moduleAi)
                if (this.str(item, 'errorMessage').length > 0) {
                  Text(this.str(item, 'errorMessage'))
                    .fontSize(DesignTokens.fontCaption)
                    .fontColor(destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
                    .width('100%')
                }
              }
              .width('100%')
              .padding(DesignTokens.spacingLg)
              .backgroundColor($r('sys.color.comp_background_primary'))
              .borderRadius(HARMONY_RADIUS_MD)
            }, (item: Map<string, Object | null>): string => this.str(item, 'id'))
          } else {
            if (this.localModels.length === 0 && !this.loading) {
              Text(this.text('commonEmpty')).fontColor($r('sys.color.font_secondary'))
            }
            ForEach(this.localModels, (item: Map<string, Object | null>): void => {
              Row({ space: DesignTokens.spacingMd }) {
                Column({ space: DesignTokens.spacingXs }) {
                  Text(this.str(item, 'repoID'))
                    .fontSize(DesignTokens.fontTitle)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('sys.color.font_primary'))
                  Text(`${this.str(item, 'source')} · ${this.str(item, 'sizeFormatted')}`)
                    .fontSize(DesignTokens.fontCaption)
                    .fontColor($r('sys.color.font_secondary'))
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
                Button(this.text('commonDelete'), { buttonStyle: ButtonStyleMode.TEXTUAL })
                  .height(48)
                  .fontColor(destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
                  .onClick((): void => { this.openRemoval(item, true); })
              }
              .width('100%')
              .padding(DesignTokens.spacingLg)
              .backgroundColor($r('sys.color.comp_background_primary'))
              .borderRadius(HARMONY_RADIUS_MD)
            }, (item: Map<string, Object | null>): string => `${this.str(item, 'path')}:${this.str(item, 'downloadType')}`)
          }
        }
        .width('100%')
        .padding({ bottom: DesignTokens.spacingXl })
      }
      .layoutWeight(1)
      .width('100%')
      .align(Alignment.Top)
    }
    .padding(DesignTokens.spacingLg)
    .width('100%')
    .height('100%')
  }

  @Builder
  private destination(name: string) {
    if (name === 'model-settings') {
      NavDestination() {
        Scroll() {
          Column({ space: DesignTokens.spacingMd }) {
            HarmonyComputeField({ labelKey: 'modelDownloaderSettingsModelDirLabel', fieldText: this.modelDir })
            HarmonyComputeField({ labelKey: 'modelDownloaderSettingsHfEndpointLabel', fieldText: this.hfEndpoint })
            HarmonyComputeField({
              labelKey: 'modelDownloaderSettingsHfTokenLabel',
              fieldText: this.hfToken,
              inputType: InputType.Password,
            })
            HarmonyComputeField({
              labelKey: 'modelDownloaderSettingsModelScopeEndpointLabel',
              fieldText: this.modelScopeEndpoint,
            })
            HarmonyComputeField({
              labelKey: 'modelDownloaderSettingsModelScopeTokenLabel',
              fieldText: this.modelScopeToken,
              inputType: InputType.Password,
            })
            HarmonyComputeToggle({
              labelKey: 'modelDownloaderSettingsFeaturedSyncLabel',
              selected: this.modelAutoSync,
            })
            Button(this.text('commonSave'))
              .height(48)
              .width('100%')
              .enabled(!this.loading && this.modelDir.trim().length > 0)
              .onClick((): void => { this.saveSettings(); })
          }
          .padding(DesignTokens.spacingLg)
          .width('100%')
        }
        .width('100%')
        .height('100%')
      }
      .title(this.text('modelDownloaderSettingsTitle'), { barStyle: BarStyle.STANDARD })
      .backgroundColor($r('sys.color.background_secondary'))
    } else if (name === 'model-info') {
      NavDestination() {
        Scroll() {
          Column({ space: DesignTokens.spacingMd }) {
            HarmonyComputeInfo({ labelKey: 'commonName', content: this.modelRepo })
            HarmonyComputeInfo({
              labelKey: 'modelDownloaderSearchSourceLabel',
              content: this.modelSource.toLowerCase() === 'hf' ? 'Hugging Face' : 'ModelScope',
            })
            HarmonyComputeField({ labelKey: 'modelDownloaderRevisionLabel', fieldText: this.modelRevision })
            Button(this.text('commonRefresh'), { buttonStyle: ButtonStyleMode.TEXTUAL })
              .height(48)
              .enabled(!this.loading)
              .onClick((): void => { this.loadModelInfo(); })
            if (this.modelInfo.has('repoID')) {
              HarmonyComputeInfo({
                labelKey: 'modelDownloaderLocalSizeLabel',
                content: this.str(this.modelInfo, 'sizeFormatted'),
              })
              HarmonyComputeInfo({
                labelKey: 'modelDownloaderDownloadCountLabel',
                content: this.str(this.modelInfo, 'downloads'),
              })
              HarmonyComputeInfo({
                labelKey: 'modelDownloaderLikeCountLabel',
                content: this.str(this.modelInfo, 'likes'),
              })
              if (this.str(this.modelInfo, 'modelCard').length > 0) {
                Text(this.str(this.modelInfo, 'modelCard'))
                  .fontSize(DesignTokens.fontBody)
                  .copyOption(CopyOptions.InApp)
                  .width('100%')
              }
            }
            Select([
              { value: this.text('modelDownloaderDownloadTypeAll') },
              { value: this.text('modelDownloaderDownloadTypeTokenizer') },
            ])
              .selected(this.modelDownloadType === 'all' ? 0 : 1)
              .height(48)
              .width('100%')
              .onSelect((index: number): void => {
                this.modelDownloadType = index === 0 ? 'all' : 'tokenizer';
              })
            Button(this.text('modelDownloaderDownloadAction'))
              .height(48)
              .width('100%')
              .enabled(!this.loading)
              .onClick((): void => { this.startDownload(); })
          }
          .padding(DesignTokens.spacingLg)
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .height('100%')
      }
      .title(this.text('modelDownloaderModelInfoTitle'), { barStyle: BarStyle.STANDARD })
      .backgroundColor($r('sys.color.background_secondary'))
    } else {
      NavDestination() {
        Column({ space: DesignTokens.spacingMd }) {
          Text(this.str(this.selected, 'repoID'))
            .fontSize(DesignTokens.fontTitle)
            .fontWeight(FontWeight.Medium)
            .width('100%')
          HarmonyComputeToggle({
            labelKey: name === 'remove-local'
              ? 'modelDownloaderLocalDeleteFileLabel'
              : 'modelDownloaderTaskRemoveWithFileLabel',
            selected: this.removeFiles,
          })
          Button(this.text(name === 'remove-local' ? 'modelDownloaderLocalDeleteAction' : 'modelDownloaderTaskRemoveAction'))
            .height(48)
            .width('100%')
            .backgroundColor(DesignTokens.semanticDanger)
            .enabled(!this.loading)
            .onClick((): void => { this.executeRemoval(name === 'remove-local'); })
        }
        .padding(DesignTokens.spacingLg)
        .width('100%')
      }
      .title(this.text(name === 'remove-local' ? 'modelDownloaderLocalDeleteAction' : 'modelDownloaderTaskRemoveAction'),
        { barStyle: BarStyle.STANDARD })
      .backgroundColor($r('sys.color.background_secondary'))
    }
  }

  build() {
    Navigation(this.paths) {
      this.mainBody()
    }
    .title(this.text('aiTabModelDownloader'), moduleTitleOptions)
    .titleMode(NavigationTitleMode.Mini)
    .menus(this.rootMenus())
    .navDestination(this.destination)
    .mode(NavigationMode.Stack)
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
