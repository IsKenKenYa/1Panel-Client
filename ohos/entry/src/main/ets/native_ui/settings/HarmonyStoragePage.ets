import { LengthMetrics, SymbolGlyphModifier } from '@kit.ArkUI';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge, sheetMaterial } from '../HarmonyNativeBridge';
import { handleActivationKey } from '../HarmonyInteractionUtils';
import {
  HARMONY_RADIUS_MD,
  HarmonyStatusBadge,
  destructiveActionColor,
  resolveHarmonyDarkMode,
} from '../HarmonyThemeHelpers';

interface StoragePartitionItem {
  id: string;
  path: string;
  fileCount: number;
  totalBytes: number;
  clearable: boolean;
  exportable: boolean;
  encrypted: boolean;
  includedInDiagnosticBundle: boolean;
  details: Map<string, Object | null>;
}

function readMapString(map: Map<string, Object | null>, key: string): string {
  const value = map.get(key);
  if (value === null || value === undefined) {
    return '';
  }
  return `${value}`;
}

function readMapNumber(map: Map<string, Object | null>, key: string): number {
  const value = map.get(key);
  if (typeof value === 'number' && Number.isFinite(value)) {
    return value;
  }
  return 0;
}

function readMapBool(map: Map<string, Object | null>, key: string): boolean {
  return map.get(key) === true;
}

function readMapObject(map: Map<string, Object | null>, key: string): Map<string, Object | null> {
  const value = map.get(key);
  if (value instanceof Map) {
    return value as Map<string, Object | null>;
  }
  return new Map<string, Object | null>();
}

function readMapStringArray(map: Map<string, Object | null>, key: string): string[] {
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

function formatBytes(bytes: number): string {
  if (bytes <= 0) {
    return '0 B';
  }
  if (bytes < 1024) {
    return `${Math.round(bytes)} B`;
  }
  if (bytes < 1024 * 1024) {
    return `${(bytes / 1024).toFixed(1)} KB`;
  }
  if (bytes < 1024 * 1024 * 1024) {
    return `${(bytes / (1024 * 1024)).toFixed(2)} MB`;
  }
  return `${(bytes / (1024 * 1024 * 1024)).toFixed(2)} GB`;
}

function formatHitRate(rate: number): string {
  return `${(rate * 100).toFixed(1)}%`;
}

@Component
export struct HarmonyStoragePage {
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private isLoading: boolean = true;
  @State private isSaving: boolean = false;
  @State private loadError: string = '';
  @State private cacheStrategy: string = 'hybrid';
  @State private maxSizeMB: number = 100;
  @State private currentSizeMB: string = '';
  @State private itemCount: number = 0;
  @State private expirationMinutes: number = 0;
  @State private usePicker: boolean = true;
  @State private folder: string = '';
  @State private folderDraft: string = '';
  @State private folderSheet: boolean = false;
  @State private sizeOptions: number[] = [50, 100, 200, 500];
  @State private partitions: StoragePartitionItem[] = [];
  @State private totalTrackedBytes: number = 0;
  @State private summaryGeneratedAt: string = '';
  @State private resetQueryStatsOnClear: boolean = false;
  @State private clearMemoryRingWithLogs: boolean = false;
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;
  private readonly strategies: string[] = ['hybrid', 'memoryOnly', 'diskOnly'];
  private readonly strategyKeys: string[] = [
    'settingsCacheStrategyHybrid', 'settingsCacheStrategyMemoryOnly', 'settingsCacheStrategyDiskOnly',
  ];

  private text(key: string): string { return this.bridge.text(key); }

  private async load(): Promise<void> {
    this.isLoading = true;
    this.loadError = '';
    try {
      const result = await this.bridge.invoke<Map<string, Object | null>>('getHarmonyStorage');
      this.cacheStrategy = result.get('strategy') as string;
      this.maxSizeMB = result.get('maxSizeMB') as number;
      this.usePicker = result.get('usePicker') as boolean;
      this.folder = result.get('folder') as string;
      const stats = result.get('stats') as Map<string, Object | null>;
      this.currentSizeMB = `${stats.get('currentSizeMB')}`;
      this.itemCount = stats.get('itemCount') as number;
      this.expirationMinutes = stats.get('expirationMinutes') as number;
      const options: number[] = [50, 100, 200, 500];
      if (!options.includes(this.maxSizeMB)) options.push(this.maxSizeMB);
      this.sizeOptions = options.sort((first: number, second: number): number => first - second);

      const summary = await this.bridge.invoke<Map<string, Object | null>>('getStorageTransparencySummary');
      this.totalTrackedBytes = readMapNumber(summary, 'totalBytes');
      this.summaryGeneratedAt = readMapString(summary, 'generatedAt');
      const rawPartitions = summary.get('partitions');
      const parsed: StoragePartitionItem[] = [];
      if (Array.isArray(rawPartitions)) {
        for (let i = 0; i < rawPartitions.length; i++) {
          const item = rawPartitions[i] as Map<string, Object | null>;
          parsed.push({
            id: readMapString(item, 'id'),
            path: readMapString(item, 'path'),
            fileCount: readMapNumber(item, 'fileCount'),
            totalBytes: readMapNumber(item, 'totalBytes'),
            clearable: readMapBool(item, 'clearable'),
            exportable: readMapBool(item, 'exportable'),
            encrypted: readMapBool(item, 'encrypted'),
            includedInDiagnosticBundle: readMapBool(item, 'includedInDiagnosticBundle'),
            details: readMapObject(item, 'details'),
          });
        }
      }
      this.partitions = parsed;
    } catch (error) {
      this.loadError = (error as Error).message;
    } finally {
      this.isLoading = false;
    }
  }

  private async save(key: string, settingValue: string | number | boolean): Promise<boolean> {
    this.isSaving = true;
    try {
      const args = new Map<string, Object | null>();
      args.set('key', key);
      args.set('value', settingValue);
      args.set('failureMessage', this.text('settingsInvalidFolderName'));
      await this.bridge.invoke<Object | null>('updateHarmonyStorage', args);
      await this.load();
      if (key === 'clear') {
        this.getUIContext().getPromptAction().showToast({ message: this.text('settingsCacheCleared') });
      }
      return true;
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
      return false;
    } finally {
      this.isSaving = false;
    }
  }

  private async clearPartition(partitionId: string): Promise<void> {
    this.isSaving = true;
    try {
      if (partitionId === 'memoryQueryCache') {
        const args = new Map<string, Object | null>();
        args.set('resetStats', this.resetQueryStatsOnClear);
        await this.bridge.invoke<Map<string, Object | null>>('clearMemoryQueryCache', args);
        this.getUIContext().getPromptAction().showToast({ message: this.text('storageMemoryQueryCacheCleared') });
      } else if (partitionId === 'diagnosticLogs') {
        const args = new Map<string, Object | null>();
        args.set('clearMemoryRing', this.clearMemoryRingWithLogs);
        await this.bridge.invoke<Map<string, Object | null>>('clearDiagnosticLogs', args);
        this.getUIContext().getPromptAction().showToast({ message: this.text('storageDiagnosticLogsCleared') });
      } else if (partitionId === 'tempAndExportCache') {
        const res = await this.bridge.invoke<Map<string, Object | null>>('clearTempCache');
        const clearedBytes = readMapNumber(res, 'clearedBytes');
        this.getUIContext().getPromptAction().showToast({
          message: `${this.text('storageTempCacheCleared')} (${formatBytes(clearedBytes)})`,
        });
      }
      await this.load();
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    } finally {
      this.isSaving = false;
    }
  }

  private confirmClearPartition(partition: StoragePartitionItem): void {
    const title = this.partitionClearLabel(partition.id);
    const note = this.partitionNote(partition.id);
    this.getUIContext().showAlertDialog({
      title: title,
      message: note,
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: this.text('commonConfirm'),
        fontColor: destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())),
        action: (): void => { this.clearPartition(partition.id); },
      },
    });
  }

  private clearCache(): void {
    this.getUIContext().showAlertDialog({
      title: this.text('settingsCacheClearConfirm'),
      message: this.text('settingsCacheClearConfirmMessage'),
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: this.text('settingsCacheClear'),
        fontColor: destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())),
        action: (): void => { this.save('clear', true); },
      },
    });
  }

  private async saveFolder(): Promise<void> {
    if (await this.save('folder', this.folderDraft)) this.folderSheet = false;
  }

  private async openDiagnostics(): Promise<void> {
    try {
      await this.bridge.openNativePage('/settings/feedback-center');
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    }
  }

  private partitionTitle(id: string): string {
    if (id === 'credentialVault') return this.text('storagePartitionCredentialVault');
    if (id === 'memoryQueryCache') return this.text('storagePartitionMemoryQueryCache');
    if (id === 'diagnosticLogs') return this.text('storagePartitionDiagnosticLogs');
    if (id === 'tempAndExportCache') return this.text('storagePartitionTempAndExportCache');
    if (id === 'localPreferencesAndDirectory') return this.text('storagePartitionLocalPrefs');
    return id;
  }

  private partitionNote(id: string): string {
    if (id === 'credentialVault') return this.text('storagePartitionCredentialVaultNote');
    if (id === 'memoryQueryCache') return this.text('storagePartitionMemoryQueryCacheNote');
    if (id === 'diagnosticLogs') return this.text('storagePartitionDiagnosticLogsNote');
    if (id === 'tempAndExportCache') return this.text('storagePartitionTempAndExportCacheNote');
    if (id === 'localPreferencesAndDirectory') return this.text('storagePartitionLocalPrefsNote');
    return '';
  }

  private partitionClearLabel(id: string): string {
    if (id === 'memoryQueryCache') return this.text('storageClearMemoryQueryCache');
    if (id === 'diagnosticLogs') return this.text('storageClearDiagnosticLogs');
    if (id === 'tempAndExportCache') return this.text('storageClearTempCache');
    return this.text('commonClear');
  }

  private partitionSymbol(id: string): Resource {
    if (id === 'credentialVault') return $r('sys.symbol.lock');
    if (id === 'memoryQueryCache') return $r('sys.symbol.slider_horizontal_2');
    if (id === 'diagnosticLogs') return $r('sys.symbol.doc_text');
    if (id === 'tempAndExportCache') return $r('sys.symbol.trash');
    return $r('sys.symbol.folder');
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
  private sectionHeading(key: string) {
    Text(this.text(key)).fontSize(DesignTokens.fontBody).fontColor($r('sys.color.font_secondary'))
      .padding({ left: DesignTokens.spacingLg, top: DesignTokens.spacingSm, bottom: DesignTokens.spacingSm })
  }

  @Builder
  private metricRow(label: string, content: string, copyable: boolean = false) {
    Row({ space: DesignTokens.spacingMd }) {
      Text(label)
        .fontSize(DesignTokens.fontBody)
        .fontColor($r('sys.color.font_secondary'))
      Text(content.length > 0 ? content : '—')
        .fontSize(DesignTokens.fontBody)
        .fontColor($r('sys.color.font_primary'))
        .textAlign(TextAlign.End)
        .copyOption(copyable ? CopyOptions.LocalDevice : CopyOptions.None)
        .layoutWeight(1)
    }
    .width('100%')
    .constraintSize({ minHeight: 32 })
  }

  @Builder
  private statusRow(titleKey: string, detail: string) {
    ListItem() {
      Row({ space: 16 }) {
        Text(this.text(titleKey)).fontSize(16).fontColor($r('sys.color.font_primary')).layoutWeight(1)
        Text(detail).fontSize(14).fontColor($r('sys.color.font_secondary'))
      }.padding(16).width('100%').constraintSize({ minHeight: 56 })
    }.backgroundColor($r('sys.color.comp_background_primary'))
  }

  @Builder
  private partitionCard(partition: StoragePartitionItem) {
    Column({ space: DesignTokens.spacingSm }) {
      Row({ space: DesignTokens.spacingMd }) {
        SymbolGlyph(this.partitionSymbol(partition.id))
          .fontSize(22)
          .fontColor([partition.encrypted ? DesignTokens.semanticSuccess : $r('sys.color.icon_primary')])
          .accessibilityLevel('no')
        Column({ space: 2 }) {
          Text(this.partitionTitle(partition.id))
            .fontSize(DesignTokens.fontTitle)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
          Text(this.partitionNote(partition.id))
            .fontSize(DesignTokens.fontCaption)
            .fontColor($r('sys.color.font_secondary'))
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')

      Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(6), cross: LengthMetrics.vp(6) } }) {
        if (partition.encrypted) {
          HarmonyStatusBadge({ label: '加密隔离', tone: 'positive' })
        }
        if (!partition.exportable && partition.id === 'credentialVault') {
          HarmonyStatusBadge({ label: '永不导出', tone: 'positive' })
        }
        if (partition.clearable) {
          HarmonyStatusBadge({ label: '可清理', tone: 'info' })
        }
        HarmonyStatusBadge({
          label: partition.includedInDiagnosticBundle ? '进入诊断包（脱敏）' : '不进入诊断包',
          tone: partition.includedInDiagnosticBundle ? 'warning' : 'neutral',
        })
      }
      .width('100%')

      Divider().color($r('sys.color.comp_divider'))

      this.metricRow(this.text('storageMetricPath'), partition.path, true)

      if (partition.id === 'credentialVault') {
        this.metricRow(this.text('storageMetricServers'), `${readMapNumber(partition.details, 'configuredServerCount')}`)
      } else if (partition.id === 'memoryQueryCache') {
        this.metricRow(this.text('storageMetricHitRate'),
          `${formatHitRate(readMapNumber(partition.details, 'hitRate'))} (${readMapNumber(partition.details, 'hits')}/${readMapNumber(partition.details, 'misses')})`)
        this.metricRow(this.text('storageMetricEntries'),
          `${readMapNumber(partition.details, 'entries')} / ${readMapNumber(partition.details, 'maxEntries')}`)
        this.metricRow(this.text('storageMetricCoalesced'),
          `${readMapNumber(partition.details, 'coalesced')}（进行中 ${readMapNumber(partition.details, 'inflight')}）`)
        this.metricRow(this.text('storageMetricEvictions'),
          `${readMapNumber(partition.details, 'evictions')}`)
        this.metricRow(this.text('storageMetricTotalSize'),
          `${formatBytes(readMapNumber(partition.details, 'previewMemoryBytes'))}（${readMapNumber(partition.details, 'previewMemoryItems')} 项）`)
      } else if (partition.id === 'diagnosticLogs') {
        this.metricRow(this.text('storageMetricFileCount'), `${partition.fileCount}`)
        this.metricRow(this.text('storageMetricTotalSize'), formatBytes(partition.totalBytes))
        this.metricRow(this.text('storageMetricRetention'),
          this.text('storageMetricRetentionValue')
            .replace('{days}', `${readMapNumber(partition.details, 'retentionDays')}`)
            .replace('{files}', `${readMapNumber(partition.details, 'maxFiles')}`))
        this.metricRow('内存记录',
          `错误 ${readMapNumber(partition.details, 'errorCount')} · 面包屑 ${readMapNumber(partition.details, 'breadcrumbCount')}`)
      } else if (partition.id === 'tempAndExportCache') {
        this.metricRow(this.text('storageMetricFileCount'), `${partition.fileCount}`)
        this.metricRow(this.text('storageMetricTotalSize'), formatBytes(partition.totalBytes))
        this.metricRow('包含目录', readMapStringArray(partition.details, 'includes').join(' · '))
      } else if (partition.id === 'localPreferencesAndDirectory') {
        this.metricRow(this.text('storageMetricPrefKeys'), `${readMapNumber(partition.details, 'preferenceKeyCount')}`)
        this.metricRow(this.text('storageMetricServers'), `${readMapNumber(partition.details, 'serverDirectoryCount')}`)
      }

      if (partition.id === 'memoryQueryCache') {
        Row({ space: DesignTokens.spacingMd }) {
          Text('清理时同时重置命中率统计')
            .fontSize(DesignTokens.fontCaption)
            .fontColor($r('sys.color.font_secondary'))
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.resetQueryStatsOnClear })
            .enabled(!this.isSaving)
            .responseRegion({ x: -6, y: -14, width: 48, height: 48 })
            .accessibilityText('清理时同时重置命中率统计')
            .onChange((checked: boolean): void => { this.resetQueryStatsOnClear = checked; })
        }
        .width('100%')
        .constraintSize({ minHeight: 40 })
      }

      if (partition.id === 'diagnosticLogs') {
        Row({ space: DesignTokens.spacingMd }) {
          Text('清理时同时清空内存错误记录')
            .fontSize(DesignTokens.fontCaption)
            .fontColor($r('sys.color.font_secondary'))
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.clearMemoryRingWithLogs })
            .enabled(!this.isSaving)
            .responseRegion({ x: -6, y: -14, width: 48, height: 48 })
            .accessibilityText('清理时同时清空内存错误记录')
            .onChange((checked: boolean): void => { this.clearMemoryRingWithLogs = checked; })
        }
        .width('100%')
        .constraintSize({ minHeight: 40 })
      }

      if (partition.clearable) {
        Button(this.partitionClearLabel(partition.id))
          .width('100%')
          .height(48)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor(destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
          .enabled(!this.isSaving)
          .focusBox({ margin: LengthMetrics.vp(2) })
          .accessibilityText(this.partitionClearLabel(partition.id))
          .onClick((): void => { this.confirmClearPartition(partition); })
      }

      if (partition.exportable) {
        Button(this.text('storageExportSanitizedBundle'))
          .width('100%')
          .height(48)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .enabled(!this.isSaving)
          .focusBox({ margin: LengthMetrics.vp(2) })
          .accessibilityText(this.text('storageExportSanitizedBundle'))
          .onClick((): void => { this.openDiagnostics(); })
      }
    }
    .width('100%')
    .padding(DesignTokens.spacingLg)
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(HARMONY_RADIUS_MD)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private editFolderSheet() {
    Column({ space: 16 }) {
      TextInput({ text: this.folderDraft, placeholder: this.text('systemSettingsFileExportSubDirTitle') })
        .height(48).onChange((input: string): void => { this.folderDraft = input; })
      Text(this.text('systemSettingsFileExportSubDirHelper')).fontSize(14)
        .fontColor($r('sys.color.font_secondary')).width('100%')
      Button(this.text('commonSave')).width('100%').height(48).enabled(!this.isSaving)
        .onClick((): void => { this.saveFolder(); })
    }.padding(24).width('100%')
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
            Column({ space: DesignTokens.spacingSm }) {
              Row({ space: DesignTokens.spacingMd }) {
                SymbolGlyph($r('sys.symbol.checkmark_shield'))
                  .fontSize(24)
                  .fontColor([DesignTokens.semanticSuccess])
                  .accessibilityLevel('no')
                Column({ space: 2 }) {
                  Text(this.text('storagePartitionsTitle'))
                    .fontSize(DesignTokens.fontTitle)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('sys.color.font_primary'))
                  Text(`可统计占用总计：${formatBytes(this.totalTrackedBytes)}`)
                    .fontSize(DesignTokens.fontBody)
                    .fontColor($r('sys.color.font_secondary'))
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              if (this.summaryGeneratedAt.length > 0) {
                Text(`统计时间：${this.summaryGeneratedAt}`)
                  .fontSize(DesignTokens.fontCaption)
                  .fontColor($r('sys.color.font_secondary'))
              }
            }
            .width('100%')
            .padding(DesignTokens.spacingLg)
            .backgroundColor($r('sys.color.comp_background_primary'))
            .borderRadius(HARMONY_RADIUS_MD)
            .alignItems(HorizontalAlign.Start)
          }

          ForEach(this.partitions, (partition: StoragePartitionItem): void => {
            ListItem() {
              this.partitionCard(partition)
            }
          }, (partition: StoragePartitionItem): string => partition.id)

          ListItemGroup({ header: this.sectionHeading('settingsPreviewCache') }) {
            ListItem() {
              Row({ space: 16 }) {
                Text(this.text('settingsCacheStrategy'))
                  .fontSize(16)
                  .fontColor($r('sys.color.font_primary'))
                  .layoutWeight(1)
                Select(this.strategyKeys.map((key: string): SelectOption => ({ value: this.text(key) })))
                  .selected(Math.max(0, this.strategies.indexOf(this.cacheStrategy)))
                  .value(this.text(this.strategyKeys[Math.max(0, this.strategies.indexOf(this.cacheStrategy))]))
                  .height(48).enabled(!this.isSaving)
                  .accessibilityText(this.text('settingsCacheStrategy'))
                  .onSelect((index: number): void => { this.save('strategy', this.strategies[index]); })
              }.padding({ left: 16, right: 16 }).constraintSize({ minHeight: 64 }).width('100%')
            }.backgroundColor($r('sys.color.comp_background_primary'))
            if (this.cacheStrategy !== 'diskOnly') {
              ListItem() {
                Row({ space: 16 }) {
                  Text(this.text('settingsCacheMaxSize')).fontSize(16).fontColor($r('sys.color.font_primary')).layoutWeight(1)
                  Select(this.sizeOptions.map((size: number): SelectOption => ({ value: `${size} MB` })))
                    .selected(this.sizeOptions.indexOf(this.maxSizeMB)).value(`${this.maxSizeMB} MB`)
                    .height(48).enabled(!this.isSaving)
                    .onSelect((index: number): void => { this.save('maxSizeMB', this.sizeOptions[index]); })
                }.padding({ left: 16, right: 16 }).constraintSize({ minHeight: 64 }).width('100%')
              }.backgroundColor($r('sys.color.comp_background_primary'))
              this.statusRow('settingsCacheStatus', `${this.currentSizeMB} MB / ${this.maxSizeMB} MB`)
              this.statusRow('settingsCacheItemCount', this.itemCount.toString())
              this.statusRow('settingsCacheExpiration', `${this.expirationMinutes} ${this.text('settingsCacheExpirationUnit')}`)
            }
            ListItem() {
              Button(this.text('settingsCacheClear')).height(56).width('100%').buttonStyle(ButtonStyleMode.TEXTUAL)
                .enabled(!this.isSaving).onClick((): void => { this.clearCache(); })
            }.backgroundColor($r('sys.color.comp_background_primary'))
          }.borderRadius(HARMONY_RADIUS_MD).clip(true)

          ListItemGroup({ header: this.sectionHeading('systemSettingsFileExportSection') }) {
            ListItem() {
              Row({ space: 16 }) {
                Column({ space: 4 }) {
                  Text(this.text('systemSettingsFileExportUsePicker')).fontSize(16).fontColor($r('sys.color.font_primary'))
                  Text(this.text('systemSettingsFileExportUsePickerDesc')).fontSize(14).fontColor($r('sys.color.font_secondary'))
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: this.usePicker }).enabled(!this.isSaving)
                  .accessibilityText(this.text('systemSettingsFileExportUsePicker'))
                  .onChange((checked: boolean): void => { this.save('usePicker', checked); })
              }.padding(16).width('100%')
            }.backgroundColor($r('sys.color.comp_background_primary'))
            if (!this.usePicker) {
              ListItem() {
                Row({ space: 16 }) {
                  Column({ space: 4 }) {
                    Text(this.text('systemSettingsFileExportSubDirTitle')).fontSize(16).fontColor($r('sys.color.font_primary'))
                    Text(this.folder.length > 0 ? this.folder : this.text('systemSettingsFileExportSubDirHelper'))
                      .fontSize(14).fontColor($r('sys.color.font_secondary'))
                  }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                  SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16).fontColor([$r('sys.color.icon_tertiary')])
                }.padding(16).width('100%').constraintSize({ minHeight: 64 })
              }.backgroundColor($r('sys.color.comp_background_primary'))
                .onClick((): void => { this.folderDraft = this.folder; this.folderSheet = true; })
                .onKeyEvent((event?: KeyEvent): boolean => handleActivationKey(event, (): void => {
                  this.folderDraft = this.folder;
                  this.folderSheet = true;
                }))
                .focusable(true)
                .focusOnTouch(true)
                .focusBox({ margin: LengthMetrics.vp(2) })
                .hoverEffect(HoverEffect.Highlight)
            }
          }.borderRadius(HARMONY_RADIUS_MD).clip(true)
        }.padding({ left: 16, right: 16, top: 16, bottom: 24 }).width('100%').height('100%')
      }
    }
    .title(this.text('settingsCacheTitle'), { barStyle: BarStyle.STANDARD })
    .menus(this.menus())
    .backgroundColor($r('sys.color.background_secondary'))
    .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.BOTTOM])
    .bindSheet($$this.folderSheet, this.editFolderSheet, {
      height: SheetSize.MEDIUM, showClose: true, title: { title: this.text('systemSettingsFileExportSubDirTitle') },
      systemMaterial: sheetMaterial,
    })
    .onShown((): void => { this.load(); })
  }
}
