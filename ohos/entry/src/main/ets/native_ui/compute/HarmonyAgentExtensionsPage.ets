import { util } from '@kit.ArkTS';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge, menuMaterial } from '../HarmonyNativeBridge';
import {
  HARMONY_RADIUS_MD,
  HarmonyStatusBadge,
  destructiveActionColor,
  resolveHarmonyDarkMode,
} from '../HarmonyThemeHelpers';
import { computeWrite } from './HarmonyComputeControls';

@Component
export struct HarmonyAgentExtensionsPage {
  @Prop pluginsMode: boolean = true;
  @Prop agentId: number = 0;
  @Prop agentType: string = 'openclaw';
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private installed: Map<string, Object | null>[] = [];
  @State private market: Map<string, Object | null>[] = [];
  @State private query: string = '';
  @State private sourceIndex: number = 0;
  @State private loading: boolean = false;
  @State private errorMessage: string = '';
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;

  aboutToAppear(): void {
    this.loadInstalled();
  }

  private text(key: string): string {
    return this.bridge.text(key);
  }

  private str(record: Map<string, Object | null>, key: string): string {
    const value = record.get(key);
    return value === undefined || value === null ? '' : `${value}`;
  }

  private isHermes(): boolean {
    return this.agentType.toLowerCase().includes('hermes');
  }

  private skillSources(): string[] {
    return this.isHermes()
      ? ['official', 'skills-sh']
      : ['clawhub-global', 'clawhub-cn', 'skillhub'];
  }

  private hasInstalledActions(item: Map<string, Object | null>): boolean {
    if (this.pluginsMode) {
      return true;
    }
    if (!this.isHermes()) {
      return true;
    }
    return item.get('uninstallable') === true;
  }

  private async loadInstalled(): Promise<void> {
    if (this.agentId <= 0) {
      this.errorMessage = this.text('commonErrorBadRequest');
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = new Map<string, Object | null>([['agentId', this.agentId]]);
      this.installed = await this.bridge.invoke<Map<string, Object | null>[]>(
        this.pluginsMode ? 'getNativeAgentPlugins' : 'getNativeAgentSkills',
        args,
      );
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private async searchMarket(): Promise<void> {
    if (this.agentId <= 0 || this.query.trim().length === 0) {
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = new Map<string, Object | null>([
        ['agentId', this.agentId],
        ['keyword', this.query.trim()],
      ]);
      if (this.pluginsMode) {
        args.set('limit', 20);
      } else {
        args.set('source', this.skillSources()[this.sourceIndex]);
      }
      this.market = await this.bridge.invoke<Map<string, Object | null>[]>(
        this.pluginsMode ? 'searchNativeAgentPlugins' : 'searchNativeAgentSkills',
        args,
      );
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private async runAction(item: Map<string, Object | null>, action: string): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    const args = new Map<string, Object | null>([['agentId', this.agentId]]);
    const taskId = util.generateRandomUUID();
    let method: string;
    if (action === 'install') {
      args.set('taskID', taskId);
      if (this.pluginsMode) {
        method = 'installNativeAgentPlugin';
        args.set('package', this.str(item, 'package'));
        args.set('version', this.str(item, 'version'));
      } else {
        method = 'installNativeAgentSkill';
        args.set('source', this.str(item, 'source'));
        args.set('slug', this.str(item, 'slug'));
      }
    } else if (this.pluginsMode) {
      method = 'operateNativeAgentPlugin';
      args.set('taskID', taskId);
      args.set('pluginId', this.str(item, 'id'));
      args.set('operate', action);
    } else if (action === 'uninstall') {
      method = 'uninstallNativeAgentSkill';
      args.set('name', this.str(item, 'name'));
    } else {
      method = 'toggleNativeAgentSkill';
      args.set('name', this.str(item, 'name'));
      args.set('enabled', action === 'enable');
    }
    try {
      await computeWrite(method, args);
      if (args.has('taskID')) {
        await this.bridge.openNativePage('/logs/task/detail', new Map<string, Object | null>([['taskId', taskId]]));
      } else {
        this.getUIContext().getPromptAction().showToast({ message: this.text('commonOperationSuccess') });
        await this.loadInstalled();
      }
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private confirmAction(item: Map<string, Object | null>, action: string, labelKey: string): void {
    const dark = resolveHarmonyDarkMode(this.themeMode, this.getUIContext());
    this.getUIContext().showAlertDialog({
      title: this.text(labelKey),
      message: this.str(item, 'name'),
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: this.text('commonConfirm'),
        fontColor: action === 'uninstall' ? destructiveActionColor(dark) : $r('sys.color.font_primary'),
        action: (): void => { this.runAction(item, action); },
      },
    });
  }

  @Builder
  private itemMenu(item: Map<string, Object | null>) {
    Menu() {
      if (this.pluginsMode || !this.isHermes()) {
        MenuItem({
          content: this.text(this.pluginsMode
            ? (item.get('enabled') === true ? 'cronjobsDisableAction' : 'commonEnable')
            : (item.get('disabled') === true ? 'commonEnable' : 'cronjobsDisableAction')),
        })
          .onClick((): void => {
            const isEnabled = this.pluginsMode ? item.get('enabled') === true : item.get('disabled') !== true;
            this.confirmAction(item, isEnabled ? 'disable' : 'enable',
              isEnabled ? 'cronjobsDisableAction' : 'commonEnable');
          })
      }
      if (this.pluginsMode && item.get('origin') !== 'bundled') {
        MenuItem({ content: this.text('aiAgentPluginUpgrade') })
          .onClick((): void => { this.confirmAction(item, 'update', 'aiAgentPluginUpgrade'); })
        MenuItem({ content: this.text('aiAgentPluginUninstall') })
          .onClick((): void => { this.confirmAction(item, 'uninstall', 'aiAgentPluginUninstall'); })
      } else if (!this.pluginsMode && this.isHermes() && item.get('uninstallable') === true) {
        MenuItem({ content: this.text('aiAgentPluginUninstall') })
          .onClick((): void => { this.confirmAction(item, 'uninstall', 'aiAgentSkillsUninstall'); })
      }
    }
  }

  @Builder
  private extensionCard(item: Map<string, Object | null>, fromMarket: boolean) {
    Row({ space: DesignTokens.spacingMd }) {
      Column({ space: DesignTokens.spacingXs }) {
        Text(this.str(item, 'name'))
          .fontSize(DesignTokens.fontTitle)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .width('100%')
        Text(this.pluginsMode && !fromMarket
          ? `${this.str(item, 'version')} · ${this.str(item, 'origin')}`
          : this.str(item, 'description'))
          .fontSize(DesignTokens.fontBody)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(2)
          .width('100%')
        if (!fromMarket && (this.pluginsMode || !this.isHermes())) {
          HarmonyStatusBadge({
            label: this.text(
              (this.pluginsMode ? item.get('enabled') === true : item.get('disabled') !== true)
                ? 'aiAgentChannelsEnabled'
                : 'aiAgentChannelsDisabled',
            ),
            tone: (this.pluginsMode ? item.get('enabled') === true : item.get('disabled') !== true)
              ? 'positive'
              : 'neutral',
          })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (fromMarket) {
        Button(this.text('aiAgentsInstall'), { buttonStyle: ButtonStyleMode.TEXTUAL })
          .height(48)
          .enabled(!this.loading)
          .onClick((): void => { this.confirmAction(item, 'install', 'aiAgentsInstall'); })
      } else if (this.hasInstalledActions(item)) {
        Button() { SymbolGlyph($r('sys.symbol.more')).fontSize(22) }
          .width(48)
          .height(48)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .enabled(!this.loading)
          .accessibilityText(this.text('commonMore'))
          .bindMenu(this.itemMenu(item), { systemMaterial: menuMaterial })
      }
    }
    .padding({
      left: DesignTokens.spacingLg,
      right: DesignTokens.spacingSm,
      top: DesignTokens.spacingSm,
      bottom: DesignTokens.spacingSm,
    })
    .constraintSize({ minHeight: 68 })
    .width('100%')
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(HARMONY_RADIUS_MD)
  }

  build() {
    NavDestination() {
      List({ space: DesignTokens.spacingMd }) {
        ListItem() {
          Column({ space: DesignTokens.spacingSm }) {
            if (this.pluginsMode) {
              Text(this.text('aiAgentPluginMarket'))
                .fontSize(DesignTokens.fontTitle)
                .fontWeight(FontWeight.Medium)
                .width('100%')
            }
            Row({ space: DesignTokens.spacingSm }) {
              TextInput({
                text: this.query,
                placeholder: this.text(this.pluginsMode ? 'aiAgentPluginSearchHint' : 'aiAgentsSkillSearchHint'),
              })
                .height(48)
                .layoutWeight(1)
                .onChange((content: string): void => { this.query = content; })
              Button() { SymbolGlyph($r('sys.symbol.magnifyingglass')).fontSize(20) }
                .width(48)
                .height(48)
                .enabled(!this.loading && this.query.trim().length > 0)
                .accessibilityText(this.text('commonSearch'))
                .onClick((): void => { this.searchMarket(); })
            }
            if (!this.pluginsMode) {
              Select(this.skillSources().map((source: string): SelectOption => ({ value: source })))
                .selected(this.sourceIndex)
                .height(48)
                .width('100%')
                .onSelect((index: number): void => {
                  this.sourceIndex = index;
                  this.market = [];
                })
            }
            if (this.loading) {
              LoadingProgress().width(36).height(36)
            }
            if (this.errorMessage.length > 0) {
              Text(this.errorMessage)
                .fontSize(DesignTokens.fontBody)
                .fontColor(destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
                .width('100%')
            }
          }
          .width('100%')
        }
        ForEach(this.market, (item: Map<string, Object | null>): void => {
          ListItem() { this.extensionCard(item, true) }
        }, (item: Map<string, Object | null>): string => this.str(item, this.pluginsMode ? 'package' : 'slug'))
        ListItem() {
          Row({ space: DesignTokens.spacingSm }) {
            Text(this.text(this.pluginsMode ? 'aiAgentInstalledPlugins' : 'aiAgentsSkills'))
              .fontSize(DesignTokens.fontTitle)
              .fontWeight(FontWeight.Medium)
              .layoutWeight(1)
            Button() { SymbolGlyph($r('sys.symbol.arrow_clockwise')).fontSize(20) }
              .width(48)
              .height(48)
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .enabled(!this.loading)
              .accessibilityText(this.text('commonRefresh'))
              .onClick((): void => { this.loadInstalled(); })
          }
          .width('100%')
        }
        if (!this.loading && this.installed.length === 0) {
          ListItem() {
            Text(this.text('commonEmpty'))
              .fontSize(DesignTokens.fontBody)
              .fontColor($r('sys.color.font_secondary'))
          }
        }
        ForEach(this.installed, (item: Map<string, Object | null>): void => {
          ListItem() { this.extensionCard(item, false) }
        }, (item: Map<string, Object | null>): string => this.str(item, this.pluginsMode ? 'id' : 'name'))
      }
      .padding(DesignTokens.spacingLg)
      .width('100%')
      .height('100%')
    }
    .title(this.text(this.pluginsMode ? 'aiAgentPluginsTitle' : 'aiAgentsSkills'), { barStyle: BarStyle.STANDARD })
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
