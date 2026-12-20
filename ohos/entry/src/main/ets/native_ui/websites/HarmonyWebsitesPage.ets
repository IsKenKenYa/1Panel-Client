import { SymbolGlyphModifier } from '@kit.ArkUI';
import { HarmonyNativeBridge, formatHarmonyError, menuMaterial, sheetMaterial } from '../HarmonyNativeBridge';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyStatusBadge, HARMONY_RADIUS_MD } from '../HarmonyThemeHelpers';
import { moduleTitleOptions, MODULE_SPLIT_MIN_CONTENT_WIDTH, MODULE_SPLIT_NAV_BAR_RANGE, MODULE_SPLIT_NAV_BAR_WIDTH } from '../HarmonyModuleTitle';
import { HarmonySplitPlaceholderContent } from '../HarmonySplitPlaceholder';
import { HarmonyWebsiteForm } from './HarmonyWebsiteForm';
import { HarmonyWebsiteDomains } from './HarmonyWebsiteDomains';
import { HarmonyWebsiteConfigPage } from './config/HarmonyWebsiteConfigPage';
import { HarmonyWebsiteTemplatesPage } from './templates/HarmonyWebsiteTemplatesPage';
import { HarmonyOpenRestyPage } from './security/HarmonyOpenRestyPage';
import { HarmonySecurityGatewayPage } from './security/HarmonySecurityGatewayPage';
import { HarmonyWebsiteLocation, HarmonyWebsiteOption, HarmonyWebsiteRecord } from './HarmonyWebsiteModels';

interface HarmonyWebsiteSection {
  section: string;
  titleKey: string;
}

interface HarmonyBatchPhpResult {
  id: number;
  domain: string;
  status: string;
  message: string;
}

@Component
export struct HarmonyWebsitesPage {
  initialRoute: string = '/websites';
  routeArguments: Map<string, Object | null> = new Map<string, Object | null>();
  @Prop inTab: boolean = false;
  @State private websites: HarmonyWebsiteRecord[] = [];
  /** 窗口宽度达到 600vp 时列表与详情同屏显示。 */
  @State private splitLayout: boolean = false;
  @State private groups: HarmonyWebsiteOption[] = [];
  @State private loading: boolean = true;
  @State private pageError: string = '';
  @State private query: string = '';
  @State private selectedType: number = 0;
  @State private selectedGroup: number = 0;
  @State private selectedIds: number[] = [];
  @State private selecting: boolean = false;
  @State private onlyFavorites: boolean = false;
  @State private sortingMode: boolean = false;
  @State private sortDirty: boolean = false;
  @State private phpSheetOpen: boolean = false;
  @State private phpRuntimes: HarmonyWebsiteOption[] = [];
  @State private phpRuntimeIndex: number = 0;
  @State private phpCreateIndexFile: boolean = false;
  @State private phpUpdating: boolean = false;
  @State private phpResults: HarmonyBatchPhpResult[] = [];
  @State private pageNumber: number = 1;
  @State private total: number = 0;
  @State private detail: Map<string, Object | null> = new Map<string, Object | null>();
  @State private detailLoading: boolean = false;
  @State private detailError: string = '';
  private started: boolean = false;
  private paths: NavPathStack = new NavPathStack();
  private bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;
  private splitPlaceholder: HarmonySplitPlaceholderContent =
    new HarmonySplitPlaceholderContent($r('sys.symbol.worldclock'));
  private types: string[] = ['', 'runtime', 'proxy', 'subsite', 'static'];
  private sections: HarmonyWebsiteSection[] = [
    { section: 'edit', titleKey: 'websitesLifecycleEditTitle' },
    { section: 'domains', titleKey: 'websitesDomainsPageTitle' },
    { section: 'config', titleKey: 'websitesConfigPageTitle' },
    { section: 'routing', titleKey: 'websitesTabProxy' },
    { section: 'security', titleKey: 'securitySettingsAccessControl' },
    { section: 'ssl', titleKey: 'websitesSslPageTitle' },
    { section: 'dns', titleKey: 'websitesDnsRecordsTitle' },
  ];

  aboutToAppear(): void {
    this.loadGroups();
    this.load();
  }

  private text(key: string): string {
    return this.bridge.text(key);
  }

  private async loadGroups(): Promise<void> {
    try {
      const args = new Map<string, Object | null>();
      const result = await this.bridge.invoke<Array<Map<string, Object | null>>>('getNativeWebsiteGroups', args);
      this.groups = result.map((item: Map<string, Object | null>): HarmonyWebsiteOption => new HarmonyWebsiteOption(item));
    } catch (error) {
      this.pageError = formatHarmonyError(error);
    }
  }

  private async load(): Promise<void> {
    this.loading = true;
    this.pageError = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('page', this.pageNumber);
      args.set('pageSize', 100);
      if (this.query.trim().length > 0) args.set('name', this.query.trim());
      if (this.selectedType > 0) args.set('type', this.types[this.selectedType]);
      if (this.selectedGroup > 0) args.set('groupId', this.groups[this.selectedGroup - 1].optionId);
      const result = await this.bridge.invoke<Map<string, Object | null>>('searchNativeWebsites', args);
      const parsed = (result.get('items') as Array<Map<string, Object | null>>)
        .map((item: Map<string, Object | null>): HarmonyWebsiteRecord => new HarmonyWebsiteRecord(item));
      this.websites = parsed;
      this.sortDirty = false;
      this.total = result.get('total') as number;
      this.selectedIds = [];
    } catch (error) {
      this.pageError = formatHarmonyError(error);
    } finally {
      this.loading = false;
    }
  }

  private begin(): void {
    if (this.started) return;
    this.started = true;
    if (this.initialRoute === '/openresty' || this.initialRoute === '/openresty-source-editor') {
      this.push('openresty');
      return;
    }
    if (this.initialRoute === '/security-gateway') { this.push('gateway'); return; }
    if (this.initialRoute.startsWith('/website-template')) { this.push('templates'); return; }
    if (this.initialRoute === '/website-create') {
      this.push('create');
      return;
    }
    const websiteId = this.routeArguments.get('websiteId') as number | undefined;
    if (websiteId === undefined) return;
    let section = 'detail';
    if (this.initialRoute === '/website-edit') section = 'edit';
    if (this.initialRoute === '/website-domains') section = 'domains';
    if (this.initialRoute === '/website-config-center') section = 'config';
    if (this.initialRoute === '/website-routing-rules') section = 'routing';
    if (this.initialRoute === '/website-security-access') section = 'security';
    if (this.initialRoute === '/website-site-ssl') section = 'ssl';
    if (this.initialRoute === '/website/https') section = 'https';
    if (this.initialRoute === '/website/redirect') section = 'redirect';
    if (this.initialRoute === '/website/cors') section = 'cors';
    if (this.initialRoute === '/website/leech') section = 'leech';
    if (this.initialRoute === '/website/log') section = 'logs';
    if (this.initialRoute === '/website/auth-basic') section = 'auth';
    if (this.initialRoute === '/website/resource') section = 'resource';
    if (this.initialRoute === '/website/load-balancer') section = 'loadbalance';
    this.push(section, websiteId);
  }

  private push(section: string, websiteId?: number): void {
    if (section === 'ssl') {
      this.openNative('/website-site-ssl', websiteId ?? null);
      return;
    }
    if (section === 'dns') {
      const dnsArgs = new Map<string, Object | null>();
      const domain = this.detail.get('primaryDomain') as string | null ?? '';
      if (domain.length > 0) {
        dnsArgs.set('domain', domain);
      }
      this.bridge.openNativePage('/website-dns-records', dnsArgs).catch((error: Error): void => {
        this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
      });
      return;
    }
    if (websiteId === undefined) {
      const route: NavPathInfo = { name: section };
      this.paths.pushPath(route);
    } else {
      const location: HarmonyWebsiteLocation = { websiteId: websiteId, section: section };
      const route: NavPathInfo = { name: section, param: location };
      this.paths.pushPath(route);
    }
  }

  private async loadDetail(websiteId: number): Promise<void> {
    this.detailLoading = true;
    this.detailError = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('id', websiteId);
      this.detail = await this.bridge.invoke<Map<string, Object | null>>('getNativeWebsiteDetail', args);
    } catch (error) {
      this.detailError = formatHarmonyError(error);
    } finally {
      this.detailLoading = false;
    }
  }

  private value(key: string): string {
    const content = this.detail.get(key);
    return content === null || content === undefined ? '—' : `${content}`;
  }

  private toggleSelection(websiteId: number): void {
    this.selectedIds = this.selectedIds.includes(websiteId)
      ? this.selectedIds.filter((id: number): boolean => id !== websiteId)
      : this.selectedIds.concat([websiteId]);
  }

  private async operate(ids: number[], operation: string): Promise<void> {
    try {
      const args = new Map<string, Object | null>();
      args.set('ids', ids);
      args.set('operation', operation);
      await this.bridge.invoke<Object | null>('operateNativeWebsites', args);
      await this.load();
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
    }
  }

  private confirmOperation(ids: number[], operation: string, title: string): void {
    this.getUIContext().showAlertDialog({
      title: title,
      message: operation === 'delete' ? this.text('websitesBatchDeleteMessage').replace('{count}', `${ids.length}`) : title,
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: { value: this.text('commonConfirm'), action: (): void => { this.operate(ids, operation); } },
    });
  }

  private async setDefault(websiteId: number): Promise<void> {
    try {
      const args = new Map<string, Object | null>();
      args.set('id', websiteId);
      await this.bridge.invoke<Object | null>('setNativeDefaultWebsite', args);
      await this.load();
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
    }
  }

  private groupMenu(): MenuElement[] {
    return this.groups.map((group: HarmonyWebsiteOption): MenuElement => ({
      value: group.label,
      action: (): void => { this.assignGroup(group.optionId); },
    }));
  }

  private async assignGroup(groupId: number): Promise<void> {
    try {
      const args = new Map<string, Object | null>();
      args.set('ids', this.selectedIds);
      args.set('groupId', groupId);
      await this.bridge.invoke<Object | null>('setNativeWebsiteGroup', args);
      await this.load();
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
    }
  }

  private openNative(route: string, websiteId: number | null = null): void {
    const args = new Map<string, Object | null>();
    if (websiteId !== null) args.set('websiteId', websiteId);
    this.bridge.openNativePage(route, args).catch((error: Error): void => {
      this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
    });
  }

  private visibleWebsites(): HarmonyWebsiteRecord[] {
    if (!this.onlyFavorites) {
      return this.websites;
    }
    return this.websites.filter((w: HarmonyWebsiteRecord): boolean => w.favorite);
  }

  private async toggleFavorite(website: HarmonyWebsiteRecord): Promise<void> {
    const nextFav = !website.favorite;
    const args = new Map<string, Object | null>();
    args.set('id', website.websiteId);
    args.set('favorite', nextFav);
    try {
      const reply = await this.bridge.invoke<Map<string, Object | null>>('toggleWebsiteFavorite', args);
      if (reply.get('success') !== true) {
        throw new Error((reply.get('error') as string | null) ?? '收藏切换失败');
      }
      await this.load();
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
    }
  }

  private moveWebsiteOrder(index: number, delta: number): void {
    const targetIndex = index + delta;
    if (targetIndex < 0 || targetIndex >= this.websites.length) {
      return;
    }
    const next = this.websites.slice();
    const current = next[index];
    next[index] = next[targetIndex];
    next[targetIndex] = current;
    this.websites = next;
    this.sortDirty = true;
  }

  private async saveWebsiteSort(): Promise<void> {
    const ids = this.websites.map((w: HarmonyWebsiteRecord): number => w.websiteId);
    const args = new Map<string, Object | null>();
    args.set('ids', ids);
    try {
      const reply = await this.bridge.invoke<Map<string, Object | null>>('updateWebsiteSort', args);
      if (reply.get('success') !== true) {
        throw new Error((reply.get('error') as string | null) ?? '保存排序失败');
      }
      this.sortingMode = false;
      this.sortDirty = false;
      this.getUIContext().getPromptAction().showToast({ message: '站点排序已保存' });
      await this.load();
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
    }
  }

  private async openBatchPhpSheet(): Promise<void> {
    this.phpResults = [];
    this.phpRuntimeIndex = 0;
    this.phpCreateIndexFile = false;
    try {
      const options = await this.bridge.invoke<Map<string, Object | null>>('getWebsiteCreateOptions');
      const runtimesRaw = (options.get('runtimes') as Array<Map<string, Object | null>> | null) ?? [];
      this.phpRuntimes = runtimesRaw.map((item: Map<string, Object | null>): HarmonyWebsiteOption =>
        new HarmonyWebsiteOption(item));
      this.phpSheetOpen = true;
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
    }
  }

  private async submitBatchPhp(): Promise<void> {
    if (this.phpUpdating || this.selectedIds.length === 0) {
      return;
    }
    this.phpUpdating = true;
    try {
      const runtimeId = this.phpRuntimeIndex === 0 ? 0 : this.phpRuntimes[this.phpRuntimeIndex - 1].optionId;
      const args = new Map<string, Object | null>();
      args.set('ids', this.selectedIds);
      args.set('runtimeID', runtimeId);
      args.set('createIndexFile', this.phpCreateIndexFile);
      const reply = await this.bridge.invoke<Map<string, Object | null>>('batchUpdateWebsitePhpVersion', args);
      if (reply.get('success') !== true) {
        throw new Error((reply.get('error') as string | null) ?? '批量切换 PHP 失败');
      }
      const rawResults = (reply.get('results') as Array<Map<string, Object | null>> | null) ?? [];
      const parsed: HarmonyBatchPhpResult[] = [];
      for (let i = 0; i < rawResults.length; i++) {
        const r = rawResults[i];
        parsed.push({
          id: Number(r.get('id') ?? 0),
          domain: `${r.get('domain') ?? ''}`,
          status: `${r.get('status') ?? ''}`,
          message: `${r.get('message') ?? ''}`,
        });
      }
      this.phpResults = parsed;
      this.getUIContext().getPromptAction().showToast({ message: '批量切换完成' });
      await this.load();
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
    } finally {
      this.phpUpdating = false;
    }
  }

  private phpRuntimeOptions(): SelectOption[] {
    const items: SelectOption[] = [{ value: '静态 / 无 PHP' }];
    for (let i = 0; i < this.phpRuntimes.length; i++) {
      items.push({ value: this.phpRuntimes[i].label });
    }
    return items;
  }

  private sectionLabel(section: HarmonyWebsiteSection): string {
    const translated = this.text(section.titleKey);
    if (section.section === 'dns' && translated === section.titleKey) {
      return 'DNS 记录管理';
    }
    return translated;
  }

  private rowMenu(website: HarmonyWebsiteRecord): MenuElement[] {
    return [
      { value: website.favorite ? '取消收藏' : '收藏网站', action: (): void => { this.toggleFavorite(website); } },
      { value: 'DNS 记录管理', action: (): void => {
        const dnsArgs = new Map<string, Object | null>();
        dnsArgs.set('domain', website.domain);
        this.bridge.openNativePage('/website-dns-records', dnsArgs).catch((error: Error): void => {
          this.getUIContext().getPromptAction().showToast({ message: formatHarmonyError(error).slice(0, 120) });
        });
      } },
      { value: this.text('commonEdit'), action: (): void => { this.push('edit', website.websiteId); } },
      { value: this.text('websitesActionStart'), action: (): void => { this.operate([website.websiteId], 'start'); } },
      { value: this.text('websitesActionStop'), action: (): void => {
        this.confirmOperation([website.websiteId], 'stop', this.text('websitesActionStop')); } },
      { value: this.text('websitesActionRestart'), action: (): void => {
        this.confirmOperation([website.websiteId], 'restart', this.text('websitesActionRestart')); } },
      { value: this.text('websitesSetDefaultAction'), action: (): void => { this.setDefault(website.websiteId); } },
      { value: this.text('commonDelete'), action: (): void => {
        this.confirmOperation([website.websiteId], 'delete', this.text('websitesDeleteTitle')); } },
    ];
  }

  private navigationMenus(): NavigationMenuItem[] {
    return [
      { value: this.text('commonRefresh'), symbolIcon: new SymbolGlyphModifier($r('sys.symbol.arrow_clockwise')),
        action: (): void => { this.load(); } },
      { value: this.text('websitesLifecycleCreateTitle'), symbolIcon: new SymbolGlyphModifier($r('sys.symbol.plus')),
        action: (): void => { this.push('create'); } },
    ];
  }

  /** 侧栏栏宽有限，次级入口通过列表侧「更多」菜单承载。 */
  private secondaryActions(): MenuElement[] {
    return [
      { value: 'DNS 记录管理', action: (): void => { this.openNative('/website-dns-records'); } },
      { value: this.text('websitesTemplateTitle'), action: (): void => { this.push('templates'); } },
      { value: this.text('websitesSslPageTitle'), action: (): void => { this.openNative('/website-ssl-center'); } },
      { value: this.text('operationsRuntimesTitle'), action: (): void => { this.openNative('/runtimes'); } },
      { value: this.text('openrestyPageTitle'), action: (): void => { this.push('openresty'); } },
      { value: this.text('securityGatewayPageTitle'), action: (): void => { this.push('gateway'); } },
      { value: '调整排序', action: (): void => { this.sortingMode = true; this.onlyFavorites = false; this.selecting = false; } },
      { value: this.text('websitesSelectionEnable'), action: (): void => { this.selecting = true; this.sortingMode = false; this.selectedIds = []; } },
    ];
  }

  private typeOptions(): SelectOption[] {
    return [
      { value: this.text('websitesFilterAllTypes') },
      { value: this.text('websitesLifecycleTypeRuntime') },
      { value: this.text('websitesLifecycleTypeProxy') },
      { value: this.text('websitesLifecycleTypeSubsite') },
      { value: this.text('websitesLifecycleTypeStatic') },
    ];
  }

  private groupOptions(): SelectOption[] {
    const options: SelectOption[] = [{ value: this.text('websitesFilterAllGroups') }];
    this.groups.forEach((group: HarmonyWebsiteOption): void => { options.push({ value: group.label }); });
    return options;
  }

  private websiteStatus(status: string): string {
    if (status.toLowerCase() === 'running') return this.text('websitesStatusRunning');
    if (status.toLowerCase() === 'stopped') return this.text('websitesStatusStopped');
    return status;
  }

  private websiteType(type: string): string {
    if (type === 'runtime') return this.text('websitesLifecycleTypeRuntime');
    if (type === 'proxy') return this.text('websitesLifecycleTypeProxy');
    if (type === 'static') return this.text('websitesLifecycleTypeStatic');
    if (type === 'subsite') return this.text('websitesLifecycleTypeSubsite');
    return type;
  }

  @Builder
  private websiteRow(website: HarmonyWebsiteRecord, index: number) {
    Row({ space: 8 }) {
      if (this.selecting) {
        Checkbox().select(this.selectedIds.includes(website.websiteId))
          .onChange((): void => { this.toggleSelection(website.websiteId); })
      } else {
        SymbolGlyph($r('sys.symbol.worldclock')).fontSize(24).fontColor([$r('sys.color.icon_primary')])
      }
      Column({ space: 2 }) {
        Row({ space: 6 }) {
          Text(website.domain).fontSize(16).fontWeight(FontWeight.Medium).maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
          if (website.favorite) {
            HarmonyStatusBadge({ label: '已收藏', tone: 'warning' })
          }
        }.width('100%')
        Text(`${this.websiteStatus(website.status)} · ${this.websiteType(website.websiteType)}`)
          .fontSize(14).fontColor($r('sys.color.font_secondary')).maxLines(1)
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      if (this.sortingMode) {
        Button() { SymbolGlyph($r('sys.symbol.arrow_up')).fontSize(18) }
          .width(48).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
          .enabled(index > 0)
          .accessibilityText(`上移 ${website.domain}`)
          .onClick((): void => { this.moveWebsiteOrder(index, -1); })
        Button() { SymbolGlyph($r('sys.symbol.arrow_down')).fontSize(18) }
          .width(48).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
          .enabled(index < this.websites.length - 1)
          .accessibilityText(`下移 ${website.domain}`)
          .onClick((): void => { this.moveWebsiteOrder(index, 1); })
      } else {
        Button(website.favorite ? '★' : '☆')
          .width(48).height(48).fontSize(20).buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor(website.favorite ? DesignTokens.semanticWarning : $r('sys.color.icon_secondary'))
          .accessibilityText(website.favorite ? `取消收藏 ${website.domain}` : `收藏 ${website.domain}`)
          .onClick((): void => { this.toggleFavorite(website); })
        Button() { SymbolGlyph($r('sys.symbol.ellipsis_circle')).fontSize(22) }
          .width(48).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
          .accessibilityText(this.text('commonMore'))
          .bindMenu(this.rowMenu(website), { systemMaterial: menuMaterial })
      }
    }
    .padding({ left: 16, right: 8 })
    .width('100%')
    .constraintSize({ minHeight: 64 })
    .onClick((): void => {
      if (this.sortingMode) return;
      if (this.selecting) this.toggleSelection(website.websiteId);
      else this.push('detail', website.websiteId);
    })
  }

  @Builder
  private batchPhpSheet() {
    Scroll() {
      Column({ space: DesignTokens.spacingMd }) {
        Text(`批量切换 PHP 版本（${this.selectedIds.length} 个站点）`)
          .fontSize(DesignTokens.fontHeadline).fontWeight(FontWeight.Medium).width('100%')
        Select(this.phpRuntimeOptions())
          .selected(this.phpRuntimeIndex)
          .value(this.phpRuntimeOptions()[this.phpRuntimeIndex].value)
          .height(48).width('100%')
          .onSelect((index: number): void => { this.phpRuntimeIndex = index; })
        Row() {
          Text('若缺少默认首页则自动创建 index.php').fontSize(DesignTokens.fontBody).layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.phpCreateIndexFile })
            .onChange((checked: boolean): void => { this.phpCreateIndexFile = checked; })
        }.width('100%').constraintSize({ minHeight: 48 })
        Button(this.phpUpdating ? '执行中...' : '确认切换')
          .height(48).width('100%').enabled(!this.phpUpdating && this.selectedIds.length > 0)
          .onClick((): void => { this.submitBatchPhp(); })
        if (this.phpResults.length > 0) {
          ForEach(this.phpResults, (item: HarmonyBatchPhpResult): void => {
            Row({ space: DesignTokens.spacingSm }) {
              Column({ space: 2 }) {
                Text(item.domain).fontSize(DesignTokens.fontBody).fontWeight(FontWeight.Medium)
                if (item.message.length > 0) {
                  Text(item.message).fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary'))
                }
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              HarmonyStatusBadge({
                label: item.status,
                tone: item.status.toLowerCase() === 'success' || item.status.toLowerCase() === 'ok' ? 'positive' : 'warning',
              })
            }
            .width('100%').padding(DesignTokens.spacingMd).borderRadius(HARMONY_RADIUS_MD)
            .backgroundColor($r('sys.color.comp_background_primary'))
          }, (item: HarmonyBatchPhpResult): string => `${item.id}:${item.domain}`)
        }
      }.width('100%').padding(DesignTokens.spacingLg).alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%')
  }

  @Builder
  private listBody() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Search({ value: this.query, placeholder: this.text('commonSearch') })
          .layoutWeight(1)
          .height(48)
          .onChange((content: string): void => { this.query = content; })
          .onSubmit((): void => { this.pageNumber = 1; this.load(); })
        if (this.splitLayout) {
          Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.TEXTUAL }) {
            SymbolGlyph($r('sys.symbol.more')).fontSize(22)
              .fontColor([$r('sys.color.ohos_id_color_text_primary')])
          }
          .width(48).height(48)
          .accessibilityText(this.text('commonMore'))
          .bindMenu(this.secondaryActions(), { systemMaterial: menuMaterial })
        }
      }.width('100%')
      if (this.sortingMode) {
        Row({ space: 8 }) {
          Button(this.text('commonCancel')).height(48).layoutWeight(1).buttonStyle(ButtonStyleMode.NORMAL)
            .onClick((): void => { this.sortingMode = false; this.load(); })
          Button('保存排序').height(48).layoutWeight(1).enabled(this.sortDirty)
            .onClick((): void => { this.saveWebsiteSort(); })
        }.width('100%')
      } else if (this.selecting) {
        Button(this.text('commonCancel'))
          .width('100%').height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick((): void => { this.selecting = false; this.selectedIds = []; })
      } else {
        Row({ space: 8 }) {
          Button(this.onlyFavorites ? '★ 仅看收藏' : '☆ 仅看收藏', {
            buttonStyle: this.onlyFavorites ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL,
          })
            .height(48).layoutWeight(1)
            .onClick((): void => { this.onlyFavorites = !this.onlyFavorites; })
          Button('DNS 记录').height(48).layoutWeight(1).buttonStyle(ButtonStyleMode.NORMAL)
            .onClick((): void => { this.openNative('/website-dns-records'); })
          Button('排序').height(48).buttonStyle(ButtonStyleMode.NORMAL)
            .onClick((): void => { this.sortingMode = true; this.onlyFavorites = false; })
        }.width('100%')
        Select(this.typeOptions()).selected(this.selectedType)
          .value(this.typeOptions()[this.selectedType].value)
          .width('100%').height(48)
          .font({ size: 14 })
          .onSelect((index: number): void => { this.selectedType = index; this.pageNumber = 1; this.load(); })
        Select(this.groupOptions()).selected(this.selectedGroup)
          .value(this.groupOptions()[this.selectedGroup].value)
          .width('100%').height(48)
          .font({ size: 14 })
          .onSelect((index: number): void => { this.selectedGroup = index; this.pageNumber = 1; this.load(); })
      }
      if (this.selectedIds.length > 0) {
        Scroll() {
          Row({ space: 8 }) {
            Text(`${this.selectedIds.length}`).fontSize(16)
            Button(this.text('websitesActionStart')).height(48).buttonStyle(ButtonStyleMode.NORMAL)
              .onClick((): void => { this.operate(this.selectedIds, 'start'); })
            Button(this.text('websitesActionStop')).height(48).buttonStyle(ButtonStyleMode.NORMAL)
              .onClick((): void => { this.confirmOperation(this.selectedIds, 'stop', this.text('websitesActionStop')); })
            Button('批量切换 PHP').height(48).buttonStyle(ButtonStyleMode.NORMAL)
              .onClick((): void => { this.openBatchPhpSheet(); })
            Button(this.text('websitesSetGroupAction')).height(48).buttonStyle(ButtonStyleMode.NORMAL)
              .bindMenu(this.groupMenu(), { systemMaterial: menuMaterial })
            Button(this.text('commonDelete')).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
              .onClick((): void => { this.confirmOperation(this.selectedIds, 'delete', this.text('commonDelete')); })
          }
        }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%')
      }
      if (this.pageError.length > 0) {
        Text(this.pageError).fontSize(14).width('100%')
        Button(this.text('commonRetry')).height(48).onClick((): void => { this.load(); })
      }
      if (this.loading) {
        LoadingProgress().width(48).height(48)
      } else {
        List({ space: 12 }) {
          if (this.visibleWebsites().length > 0) {
            ListItemGroup({ style: ListItemGroupStyle.CARD }) {
              ForEach(this.visibleWebsites(), (website: HarmonyWebsiteRecord, index: number): void => {
                ListItem() { this.websiteRow(website, index) }
              }, (website: HarmonyWebsiteRecord): string => `${website.websiteId}:${website.favorite}:${website.sort}`)
            }
          }
          if (this.visibleWebsites().length === 0 && this.pageError.length === 0) {
            ListItem() { Text(this.onlyFavorites ? '暂无收藏网站' : this.text('websitesEmptyTitle')).fontSize(16).padding(24) }
          }
          if (this.pageNumber > 1 || this.pageNumber * 100 < this.total) {
            ListItem() {
              Row({ space: 16 }) {
                Button() { SymbolGlyph($r('sys.symbol.chevron_left')).fontSize(20) }
                  .height(48).width(48).enabled(this.pageNumber > 1)
                  .accessibilityText(this.text('commonPreviousPage'))
                  .onClick((): void => { this.pageNumber--; this.load(); })
                Text(`${this.pageNumber}`).fontSize(16)
                Button() { SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(20) }
                  .height(48).width(48).enabled(this.pageNumber * 100 < this.total)
                  .accessibilityText(this.text('commonNextPage'))
                  .onClick((): void => { this.pageNumber++; this.load(); })
              }.width('100%').justifyContent(FlexAlign.Center)
            }
          }
        }.layoutWeight(1).width('100%').scrollBar(BarState.Auto)
      }
    }
    .padding(16)
    .width('100%')
    .height('100%')
  }

  @Builder
  private infoRow(labelKey: string, content: string) {
    Row({ space: 12 }) {
      Text(this.text(labelKey)).fontSize(14).fontColor($r('sys.color.font_secondary'))
      Text(content).fontSize(16).layoutWeight(1).textAlign(TextAlign.End).copyOption(CopyOptions.InApp)
    }.width('100%').constraintSize({ minHeight: 48 })
  }

  @Builder
  private detailBody(websiteId: number) {
    List({ space: 16 }) {
      if (this.detailLoading) {
        ListItem() { LoadingProgress().width(48).height(48) }
      }
      if (this.detailError.length > 0) {
        ListItem() { Text(this.detailError).fontSize(14) }
      }
      ListItem() {
        Column() {
          this.infoRow('websitesPrimaryDomainLabel', this.value('primaryDomain'))
          this.infoRow('websitesAliasLabel', this.value('alias'))
          this.infoRow('websitesStatusLabel', this.websiteStatus(this.value('status')))
          this.infoRow('websitesTypeLabel', this.websiteType(this.value('type')))
          this.infoRow('websitesSiteDirLabel', this.value('siteDir'))
          this.infoRow('websitesRemarkLabel', this.value('remark'))
        }.padding(16).width('100%').backgroundColor($r('sys.color.comp_background_primary')).borderRadius(16)
      }
      ForEach(this.sections, (section: HarmonyWebsiteSection): void => {
        ListItem() {
          Row({ space: 12 }) {
            Text(this.sectionLabel(section)).fontSize(16).layoutWeight(1)
            SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(16).fontColor([$r('sys.color.icon_secondary')])
          }.width('100%').constraintSize({ minHeight: 56 }).padding(16)
            .backgroundColor($r('sys.color.comp_background_primary')).borderRadius(16)
            .onClick((): void => { this.push(section.section, websiteId); })
        }
      }, (section: HarmonyWebsiteSection): string => section.section)
    }.padding(16).width('100%').height('100%')
  }

  @Builder
  private destination(name: string, parameter: Object) {
    if (name === 'create') {
      NavDestination() {
        HarmonyWebsiteForm({ onSaved: (): void => { this.paths.pop(); this.load(); } })
      }.title(this.text('websitesLifecycleCreateTitle'), { barStyle: BarStyle.STANDARD })
    } else if (name === 'edit') {
      NavDestination() {
        HarmonyWebsiteForm({ websiteId: (parameter as HarmonyWebsiteLocation).websiteId,
          onSaved: (): void => { this.paths.pop(); this.load(); } })
      }.title(this.text('websitesLifecycleEditTitle'), { barStyle: BarStyle.STANDARD })
    } else if (name === 'detail') {
      NavDestination() { this.detailBody((parameter as HarmonyWebsiteLocation).websiteId) }
        .title(this.text('websitesDetailTitle'), { barStyle: BarStyle.STANDARD })
        .onShown((): void => { this.loadDetail((parameter as HarmonyWebsiteLocation).websiteId); })
    } else if (name === 'domains') {
      NavDestination() { HarmonyWebsiteDomains({ websiteId: (parameter as HarmonyWebsiteLocation).websiteId }) }
        .title(this.text('websitesDomainsPageTitle'), { barStyle: BarStyle.STANDARD })
    } else if (name === 'config' || name === 'routing' || name === 'security' || name === 'https' || name === 'redirect' ||
      name === 'cors' || name === 'leech' || name === 'logs' || name === 'auth' || name === 'resource' || name === 'loadbalance') {
      NavDestination() {
        HarmonyWebsiteConfigPage({
          websiteId: (parameter as HarmonyWebsiteLocation).websiteId, initialSection: name, embedded: true,
        })
      }.title(this.text('websitesConfigPageTitle'), { barStyle: BarStyle.STANDARD })
    } else if (name === 'templates') {
      NavDestination() {
        HarmonyWebsiteTemplatesPage({ initialRoute: this.initialRoute, routeArguments: this.routeArguments, embedded: true })
      }.title(this.text('websitesTemplateTitle'), { barStyle: BarStyle.STANDARD })
    } else if (name === 'openresty') {
      NavDestination() {
        HarmonyOpenRestyPage({
          showSourceEditor: this.initialRoute === '/openresty-source-editor',
          initialSource: this.routeArguments.get('initialContent') as string | null ?? null,
          onOpenApps: (): void => { this.openNative('/apps'); },
          embedded: true,
        })
      }.title(this.text('openrestyPageTitle'), { barStyle: BarStyle.STANDARD })
    } else if (name === 'gateway') {
      NavDestination() {
        HarmonySecurityGatewayPage({
          onOpenPanelTls: (): void => { this.openNative('/panel-ssl'); },
          onOpenCertificates: (): void => { this.openNative('/website-ssl-center'); },
          onOpenWebsiteStrategy: (websiteId: number): void => { this.openNative('/website-site-ssl', websiteId); },
          onOpenOpenResty: (): void => { this.push('openresty'); },
          embedded: true,
        })
      }.title(this.text('securityGatewayPageTitle'), { barStyle: BarStyle.STANDARD })
    }
  }

  private updateSplitLayout(mode: NavigationMode): void {
    this.splitLayout = mode === NavigationMode.Split;
  }

  build() {
    Column() {
      Navigation(this.paths) { this.listBody() }
        .title(this.text('websitesPageTitle'), moduleTitleOptions)
        .titleMode(NavigationTitleMode.Mini)
        .hideBackButton(this.inTab)
        .menus(this.navigationMenus())
        .navDestination(this.destination)
        .mode(NavigationMode.Auto)
        .navBarWidth(MODULE_SPLIT_NAV_BAR_WIDTH)
        .navBarWidthRange(MODULE_SPLIT_NAV_BAR_RANGE)
        .minContentWidth(MODULE_SPLIT_MIN_CONTENT_WIDTH)
        .splitPlaceholder(this.splitPlaceholder.content(this.getUIContext()))
        .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.BOTTOM])
        .backgroundColor($r('sys.color.background_secondary'))
        .width('100%')
        .height('100%')
        .onAppear((): void => { this.begin(); })
        .onNavigationModeChange((mode: NavigationMode): void => {
          this.updateSplitLayout(mode);
        })
    }
    .width('100%')
    .height('100%')
    .bindSheet($$this.phpSheetOpen, this.batchPhpSheet, {
      height: SheetSize.LARGE,
      showClose: true,
      dragBar: true,
      systemMaterial: sheetMaterial,
    })
  }
}
