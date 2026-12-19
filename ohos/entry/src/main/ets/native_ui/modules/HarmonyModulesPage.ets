import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { HarmonyNativeBridge, formatHarmonyError, sheetMaterial } from '../HarmonyNativeBridge';
import { DesignTokens } from '../../theme/DesignTokens';

interface HarmonyModuleDestination {
  titleKey: string;
  route: string;
  icon: Resource;
  group: string;
  pin?: string;
  accent?: string;
}

@Component
export struct HarmonyModulesPage {
  @State private isLoading: boolean = true;
  @State private loadError: string = '';
  @State private currentServerName: string = '';
  @State private currentServerId: string = '';
  @State private isOnePanel: boolean = false;
  @State private pins: string[] = [];
  @State private primaryPin: string = '';
  @State private secondaryPin: string = '';
  @State private pinSheetVisible: boolean = false;
  @State private savingPins: boolean = false;
  @State private pinError: string = '';
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';

  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;
  private readonly destinations: HarmonyModuleDestination[] = [
    { titleKey: 'serverModuleDashboard', route: '/dashboard', icon: $r('sys.symbol.dial'), group: 'system',
      accent: DesignTokens.moduleDashboard },
    { titleKey: 'operationsHostAssetsTitle', route: '/hosts-assets', icon: $r('sys.symbol.externaldrive'), group: 'system' },
    { titleKey: 'operationsSshTitle', route: '/ssh', icon: $r('sys.symbol.lock'), group: 'system' },
    { titleKey: 'operationsProcessesTitle', route: '/processes', icon: $r('sys.symbol.list_bullet'), group: 'system' },
    { titleKey: 'operationsSystemLogViewerTitle', route: '/logs/system', icon: $r('sys.symbol.doc_text'), group: 'system' },
    { titleKey: 'hostDiagnosticsTitle', route: '/hosts/diagnostics', icon: $r('sys.symbol.gearshape'), group: 'system' },
    { titleKey: 'serverModuleFiles', route: '/files', icon: $r('sys.symbol.folder'), group: 'system', pin: 'files',
      accent: DesignTokens.moduleFiles },
    { titleKey: 'serverModuleContainers', route: '/containers', icon: $r('sys.symbol.rectangle_on_rectangle'),
      group: 'system', pin: 'containers', accent: DesignTokens.moduleContainers },
    { titleKey: 'serverModuleRuntime', route: '/runtimes', icon: $r('sys.symbol.puzzle'), group: 'apps' },
    { titleKey: 'serverModuleApps', route: '/apps', icon: $r('sys.symbol.square_grid_2x2'), group: 'apps', pin: 'apps',
      accent: DesignTokens.moduleApps },
    { titleKey: 'serverModuleWebsites', route: '/websites', icon: $r('sys.symbol.worldclock'),
      group: 'apps', pin: 'websites', accent: DesignTokens.moduleWebsites },
    { titleKey: 'serverModuleDatabases', route: '/databases', icon: $r('sys.symbol.externaldrive'), group: 'apps',
      accent: DesignTokens.moduleDatabases },
    { titleKey: 'serverModuleAi', route: '/ai', icon: $r('sys.symbol.rays'), group: 'apps', pin: 'ai',
      accent: DesignTokens.moduleAi },
    { titleKey: 'aiTabModelDownloader', route: '/ai/model-downloader', icon: $r('sys.symbol.arrow_down_circle'),
      group: 'apps', accent: DesignTokens.moduleAi },
    { titleKey: 'serverModuleVm', route: '/vm', icon: $r('sys.symbol.rectangle_split_3x1'), group: 'apps', pin: 'vm',
      accent: DesignTokens.moduleVm },
    { titleKey: 'alertPageTitle', route: '/alert', icon: $r('sys.symbol.bell_fill'), group: 'system' },
    { titleKey: 'serverModuleFirewall', route: '/firewall', icon: $r('sys.symbol.checkmark_shield'), group: 'system',
      accent: DesignTokens.moduleFirewall },
    { titleKey: 'serverModuleTerminal', route: '/terminal', icon: $r('sys.symbol.doc_plaintext'), group: 'system',
      accent: DesignTokens.moduleTerminal },
    { titleKey: 'serverModuleMonitoring', route: '/monitoring', icon: $r('sys.symbol.clock'), group: 'system',
      accent: DesignTokens.moduleMonitoring },
    { titleKey: 'serverActionSecurity', route: '/security-verification', icon: $r('sys.symbol.key_shield'),
      group: 'system', pin: 'verification', accent: DesignTokens.moduleVerification },
    { titleKey: 'openrestyPageTitle', route: '/openresty', icon: $r('sys.symbol.worldclock_fill'), group: 'apps' },
    { titleKey: 'operationsCenterServerEntryTitle', route: '/operations', icon: $r('sys.symbol.slider_horizontal_2'), group: 'system' },
    { titleKey: 'serverModuleSystemSettings', route: '/system-settings', icon: $r('sys.symbol.gearshape'), group: 'settings',
      accent: DesignTokens.moduleSettings },
  ];

  aboutToAppear(): void {
    this.loadCurrentServer();
  }

  private text(key: string): string {
    return this.bridge.text(key);
  }

  private async loadCurrentServer(): Promise<void> {
    this.isLoading = true;
    this.loadError = '';
    try {
      const server = await this.bridge.invoke<Map<string, Object | null> | null>('getCurrentServer');
      if (server === null) {
        this.currentServerId = '';
        this.currentServerName = '';
        this.isOnePanel = false;
      } else {
        this.currentServerId = server.get('id') as string;
        this.currentServerName = server.get('name') as string;
        this.isOnePanel = server.get('panelType') === '1panel';
      }
      this.pins = await this.bridge.getPinnedModules();
    } catch (error) {
      this.loadError = formatHarmonyError(error);
    } finally {
      this.isLoading = false;
    }
  }

  private pinOptions(): HarmonyModuleDestination[] {
    return this.destinations.filter((entry: HarmonyModuleDestination): boolean => entry.pin !== undefined);
  }

  private pinnedDestinations(): HarmonyModuleDestination[] {
    return this.destinations.filter((entry: HarmonyModuleDestination): boolean =>
      entry.pin === this.pins[0] || entry.pin === this.pins[1])
      .sort((left: HarmonyModuleDestination, right: HarmonyModuleDestination): number =>
        left.pin === this.pins[0] ? -1 : right.pin === this.pins[0] ? 1 : 0);
  }

  private groupDestinations(group: string): HarmonyModuleDestination[] {
    return this.destinations.filter((entry: HarmonyModuleDestination): boolean =>
      entry.group === group && (entry.pin === undefined || !this.pins.includes(entry.pin)));
  }

  private openPinSheet(): void {
    this.primaryPin = this.pins[0];
    this.secondaryPin = this.pins[1];
    this.pinError = '';
    this.pinSheetVisible = true;
  }

  private async savePins(reset: boolean): Promise<void> {
    if (this.savingPins) return;
    this.savingPins = true;
    this.pinError = '';
    try {
      this.pins = reset ? await this.bridge.setPinnedModules() :
        await this.bridge.setPinnedModules(this.primaryPin, this.secondaryPin);
      this.pinSheetVisible = false;
    } catch (error) {
      this.pinError = (error as Error).message;
    } finally {
      this.savingPins = false;
    }
  }

  private pinChoices(): SelectOption[] {
    return this.pinOptions().map((entry: HarmonyModuleDestination): SelectOption => ({
      value: this.text(entry.titleKey),
    }));
  }

  private pinIndex(pin: string): number {
    return this.pinOptions().findIndex((entry: HarmonyModuleDestination): boolean => entry.pin === pin);
  }

  @Builder
  private pinControl(titleKey: string, selectedPin: string, primary: boolean) {
    Row({ space: 12 }) {
      Text(this.text(titleKey)).fontSize(16).layoutWeight(1)
      Select(this.pinChoices())
        .selected(this.pinIndex(selectedPin))
        .value(this.text(this.pinOptions()[this.pinIndex(selectedPin)].titleKey))
        .height(48).accessibilityText(this.text(titleKey)).enabled(!this.savingPins)
        .onSelect((index: number): void => {
          const pin = this.pinOptions()[index].pin as string;
          if (primary) {
            this.primaryPin = pin;
          } else {
            this.secondaryPin = pin;
          }
        })
    }.width('100%')
  }

  @Builder
  private pinSheet() {
    Column({ space: 16 }) {
      Text(this.text('shellPinnedModulesTitle')).fontSize(20).fontWeight(FontWeight.Medium)
      Text(this.text('shellPinnedModulesDescription')).fontSize(14).fontColor($r('sys.color.font_secondary'))
      this.pinControl('shellPinnedModulesPrimary', this.primaryPin, true)
      this.pinControl('shellPinnedModulesSecondary', this.secondaryPin, false)
      if (this.pinError.length > 0) {
        Text(this.pinError).fontColor($r('sys.color.ohos_id_color_alert'))
      }
      Row({ space: 12 }) {
        Button(this.text('commonReset')).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
          .enabled(!this.savingPins).onClick((): void => { this.savePins(true); })
        Button(this.text('commonSave')).height(48)
          .enabled(!this.savingPins && this.primaryPin !== this.secondaryPin)
          .onClick((): void => { this.savePins(false); })
      }.width('100%').justifyContent(FlexAlign.End)
    }.width('100%').padding(24).alignItems(HorizontalAlign.Start)
  }

  @Builder
  private pinnedHeader() {
    Row({ space: 12 }) {
      Text(this.text('shellPinnedModulesTitle')).fontSize(14).fontColor($r('sys.color.font_secondary'))
        .layoutWeight(1)
      Button(this.text('shellPinnedModulesCustomize')).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick((): void => { this.openPinSheet(); })
    }.width('100%').padding({ left: 16, right: 8 })
  }

  private async openDestination(route: string): Promise<void> {
    try {
      const args = new Map<string, Object | null>();
      if (this.currentServerId.length > 0) {
        args.set('serverId', this.currentServerId);
      }
      await this.bridge.openNativePage(route, args);
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
    }
  }

  @Builder
  private moduleHeader(titleKey: string) {
    Text(this.text(titleKey)).fontSize(14).fontColor($r('sys.color.font_secondary'))
      .padding({
        left: DesignTokens.spacingLg,
        top: DesignTokens.spacingSm,
        bottom: DesignTokens.spacingSm,
      })
  }

  private isDarkMode(): boolean {
    if (this.themeMode === 'dark') {
      return true;
    }
    if (this.themeMode === 'light') {
      return false;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return false;
    }
    return (context as common.UIAbilityContext).config.colorMode ===
      ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
  }

  private relativeLuminance(color: string): number {
    const hex = color.startsWith('#') ? color.substring(1) : color;
    if (hex.length !== 6) {
      return 0;
    }
    const red = parseInt(hex.substring(0, 2), 16) / 255;
    const green = parseInt(hex.substring(2, 4), 16) / 255;
    const blue = parseInt(hex.substring(4, 6), 16) / 255;
    const linear = (channel: number): number =>
      channel <= 0.03928 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4);
    return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue);
  }

  private mixWithWhite(color: string, amount: number): string {
    const hex = color.startsWith('#') ? color.substring(1) : color;
    const channel = (start: number): string => {
      const value = parseInt(hex.substring(start, start + 2), 16);
      const mixed = Math.round(value + (255 - value) * amount);
      return mixed.toString(16).padStart(2, '0').toUpperCase();
    };
    return `#${channel(0)}${channel(2)}${channel(4)}`;
  }

  /// 深色卡片上亮度不足的模块色向白色提亮到 3:1 以上，浅色模式与已达标的深色保持令牌原值。
  private accessibleAccent(color: string): string {
    if (!this.isDarkMode() || this.relativeLuminance(color) >= 0.2) {
      return color;
    }
    let amount = 0.1;
    let mixed = this.mixWithWhite(color, amount);
    while (this.relativeLuminance(mixed) < 0.2 && amount < 1) {
      amount += 0.1;
      mixed = this.mixWithWhite(color, amount);
    }
    return mixed;
  }

  private iconColor(destination: HarmonyModuleDestination): ResourceColor {
    const accent = destination.accent;
    if (accent === undefined) {
      return $r('sys.color.icon_primary');
    }
    return this.accessibleAccent(accent);
  }

  @Builder
  private moduleRow(destination: HarmonyModuleDestination) {
    ListItem() {
      Button({ type: ButtonType.Normal }) {
        Row({ space: DesignTokens.spacingMd }) {
          SymbolGlyph(destination.icon).fontSize(24).fontColor([this.iconColor(destination)])
          Text(this.text(destination.titleKey))
            .fontSize(16)
            .fontColor($r('sys.color.font_primary'))
            .layoutWeight(1)
            .maxLines(2)
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(16)
            .fontColor([$r('sys.color.icon_tertiary')])
        }
        .width('100%')
        .padding(DesignTokens.spacingLg)
      }
      .width('100%')
      .constraintSize({ minHeight: 56 })
      .buttonStyle(ButtonStyleMode.TEXTUAL)
      .backgroundColor($r('sys.color.comp_background_primary'))
      .borderRadius(0)
      .id(`harmony.modules.${destination.titleKey}`)
      .accessibilityText(this.text(destination.titleKey))
      .onClick((): void => {
        this.openDestination(destination.route);
      })
    }
  }

  build() {
    Column({ space: 16 }) {
      if (this.isLoading) {
        LoadingProgress()
          .width(40)
          .height(40)
          .accessibilityText(this.text('commonLoading'))
      } else if (this.loadError.length > 0) {
        Text(this.loadError)
          .fontSize(16)
          .fontColor($r('sys.color.font_primary'))
        Button(this.text('commonRetry'))
          .constraintSize({ minWidth: 48, minHeight: 48 })
          .onClick((): void => {
            this.loadCurrentServer();
          })
      } else {
        Row({ space: 12 }) {
          Text(this.currentServerName)
            .fontSize(14)
            .fontColor($r('sys.color.font_secondary'))
            .layoutWeight(1)
            .maxLines(2)
          Button(this.text('commonRefresh'))
            .constraintSize({ minWidth: 48, minHeight: 48 })
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick((): void => {
              this.loadCurrentServer();
            })
        }
        .width('100%')
        if (this.currentServerId.length === 0) {
          Text(this.text('noServerSelectedDescription'))
            .fontSize(16)
            .fontColor($r('sys.color.font_secondary'))
            .width('100%')
        }
        if (this.currentServerId.length === 0) {
          Button(this.text('settingsServerManagement'))
            .width('100%').constraintSize({ minHeight: 48 })
            .onClick((): void => { this.openDestination('/server'); })
        }
        if (this.isOnePanel) {
          List({ space: 16 }) {
            ListItemGroup({ header: this.pinnedHeader }) {
              ForEach(this.pinnedDestinations(), (destination: HarmonyModuleDestination): void => {
                this.moduleRow(destination)
              }, (destination: HarmonyModuleDestination): string => destination.route)
            }.borderRadius(16).clip(true)
            ListItemGroup({ header: this.moduleHeader('operationsCenterSystemSectionTitle') }) {
              ForEach(this.groupDestinations('system'),
                (destination: HarmonyModuleDestination): void => { this.moduleRow(destination) },
                (destination: HarmonyModuleDestination): string => destination.route)
            }.borderRadius(16).clip(true)
            ListItemGroup({ header: this.moduleHeader('operationsCenterRuntimeSectionTitle') }) {
              ForEach(this.groupDestinations('apps'),
                (destination: HarmonyModuleDestination): void => { this.moduleRow(destination) },
                (destination: HarmonyModuleDestination): string => destination.route)
            }.borderRadius(16).clip(true)
            ListItemGroup() {
              ForEach(this.destinations.filter((entry: HarmonyModuleDestination): boolean => entry.group === 'settings'),
                (destination: HarmonyModuleDestination): void => { this.moduleRow(destination) },
                (destination: HarmonyModuleDestination): string => destination.route)
            }.borderRadius(16).clip(true)
          }
          .width('100%')
          .layoutWeight(1)
          .scrollBar(BarState.Auto)
        }
      }
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 16, right: 16, top: 16, bottom: 24 })
    .backgroundColor($r('sys.color.background_secondary'))
    .bindSheet($$this.pinSheetVisible, this.pinSheet, { height: SheetSize.FIT_CONTENT, dragBar: true, systemMaterial: sheetMaterial })
  }
}
