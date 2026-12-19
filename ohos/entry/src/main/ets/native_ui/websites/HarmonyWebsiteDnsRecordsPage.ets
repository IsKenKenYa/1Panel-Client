import { LengthMetrics, SymbolGlyphModifier } from '@kit.ArkUI';
import { Available } from '@kit.BasicServicesKit';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge, menuMaterial, sheetMaterial } from '../HarmonyNativeBridge';
import { moduleTitleOptions } from '../HarmonyModuleTitle';
import {
  HARMONY_RADIUS_MD,
  HarmonyStatusBadge,
  destructiveActionColor,
  resolveHarmonyDarkMode,
} from '../HarmonyThemeHelpers';

interface DnsAccountItem {
  id: number;
  name: string;
  providerType: string;
}

interface DnsZoneItem {
  id: string;
  name: string;
  commentLimit: number;
}

interface DnsRecordItem {
  id: string;
  name: string;
  type: string;
  value: string;
  ttl: number;
  priority: number;
  proxied: boolean;
  remark: string;
  line: string;
  status: string;
  alias: string;
  setIdentifier: string;
  readOnly: boolean;
  deleteProtected: boolean;
}

function dnsStr(record: Map<string, Object | null>, key: string, fallback: string = ''): string {
  const value = record.get(key);
  if (value === null || value === undefined) {
    return fallback;
  }
  return `${value}`;
}

function dnsNum(record: Map<string, Object | null>, key: string, fallback: number = 0): number {
  const value = record.get(key);
  if (typeof value === 'number' && !Number.isNaN(value)) {
    return value;
  }
  if (typeof value === 'string' && value.trim().length > 0) {
    const parsed = Number(value);
    if (!Number.isNaN(parsed)) {
      return parsed;
    }
  }
  return fallback;
}

function dnsBool(record: Map<string, Object | null>, key: string): boolean {
  return record.get(key) === true;
}

function dnsMapList(value: Object | null | undefined): Array<Map<string, Object | null>> {
  if (Array.isArray(value)) {
    return value as Array<Map<string, Object | null>>;
  }
  return [];
}

@Available({ minApiVersion: '26.0.0' })
@Component
export struct HarmonyWebsiteDnsRecordsPage {
  @Prop routeArguments: Map<string, Object | null> = new Map<string, Object | null>();
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private accounts: DnsAccountItem[] = [];
  @State private selectedAccountIndex: number = -1;
  @State private zones: DnsZoneItem[] = [];
  @State private selectedZoneIndex: number = -1;
  @State private records: DnsRecordItem[] = [];
  @State private loading: boolean = true;
  @State private busy: boolean = false;
  @State private errorMessage: string = '';
  @State private searchQuery: string = '';
  @State private typeFilter: string = 'ALL';
  @State private sheetOpen: boolean = false;
  @State private editingRecordId: string = '';
  @State private formName: string = '';
  @State private formType: string = 'A';
  @State private formValue: string = '';
  @State private formTtl: string = '600';
  @State private formPriority: string = '0';
  @State private formProxied: boolean = false;
  @State private formRemark: string = '';
  @State private formError: string = '';
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;
  private readonly recordTypes: string[] = ['A', 'AAAA', 'CNAME', 'MX', 'TXT', 'SRV', 'NS', 'CAA'];
  private readonly filterTypes: string[] = ['ALL', 'A', 'AAAA', 'CNAME', 'MX', 'TXT', 'SRV', 'NS', 'CAA'];

  aboutToAppear(): void {
    this.bootstrap();
  }

  private isDark(): boolean {
    return resolveHarmonyDarkMode(this.themeMode, this.getUIContext());
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message.slice(0, 140) });
  }

  private currentAccount(): DnsAccountItem | null {
    if (this.selectedAccountIndex < 0 || this.selectedAccountIndex >= this.accounts.length) {
      return null;
    }
    return this.accounts[this.selectedAccountIndex];
  }

  private currentZone(): DnsZoneItem | null {
    if (this.selectedZoneIndex < 0 || this.selectedZoneIndex >= this.zones.length) {
      return null;
    }
    return this.zones[this.selectedZoneIndex];
  }

  private async bootstrap(): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    try {
      const requestedId = Number(this.routeArguments.get('accountId') ?? 0);
      const requestedName = this.routeArguments.get('accountName') as string | null ?? '';
      const accountArgs = new Map<string, Object | null>();
      accountArgs.set('refresh', false);
      const reply = await this.bridge.invoke<Map<string, Object | null>>('getNativeWebsiteSslAccounts', accountArgs);
      const dnsList = dnsMapList(reply.get('dns'));
      const parsed: DnsAccountItem[] = [];
      for (let i = 0; i < dnsList.length; i++) {
        parsed.push({
          id: dnsNum(dnsList[i], 'id', 0),
          name: dnsStr(dnsList[i], 'name'),
          providerType: dnsStr(dnsList[i], 'type'),
        });
      }
      if (requestedId > 0 && !parsed.some((item: DnsAccountItem): boolean => item.id === requestedId)) {
        parsed.unshift({ id: requestedId, name: requestedName.length > 0 ? requestedName : `Account #${requestedId}`, providerType: '' });
      }
      this.accounts = parsed;
      if (this.accounts.length === 0) {
        this.zones = [];
        this.records = [];
        return;
      }
      const matchIdx = requestedId > 0
        ? this.accounts.findIndex((item: DnsAccountItem): boolean => item.id === requestedId)
        : 0;
      this.selectedAccountIndex = matchIdx >= 0 ? matchIdx : 0;
      await this.loadZones();
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private async loadZones(): Promise<void> {
    const account = this.currentAccount();
    if (account === null) {
      this.zones = [];
      this.records = [];
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('accountId', account.id);
      const rawZones = await this.bridge.invoke<Array<Map<string, Object | null>>>('getWebsiteDnsZones', args);
      const parsed: DnsZoneItem[] = [];
      const list = dnsMapList(rawZones);
      for (let i = 0; i < list.length; i++) {
        parsed.push({
          id: dnsStr(list[i], 'id'),
          name: dnsStr(list[i], 'name'),
          commentLimit: dnsNum(list[i], 'commentLimit', 0),
        });
      }
      this.zones = parsed;
      if (this.zones.length === 0) {
        this.selectedZoneIndex = -1;
        this.records = [];
        return;
      }
      const domainHint = (this.routeArguments.get('domain') as string | null ?? '').toLowerCase();
      let preferred = 0;
      if (domainHint.length > 0) {
        const match = this.zones.findIndex((z: DnsZoneItem): boolean =>
          domainHint === z.name.toLowerCase() || domainHint.endsWith('.' + z.name.toLowerCase()));
        if (match >= 0) {
          preferred = match;
        }
      }
      this.selectedZoneIndex = preferred;
      await this.loadRecords();
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private async loadRecords(): Promise<void> {
    const account = this.currentAccount();
    const zone = this.currentZone();
    if (account === null || zone === null) {
      this.records = [];
      return;
    }
    this.loading = true;
    this.errorMessage = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('accountId', account.id);
      args.set('zoneId', zone.id);
      args.set('zoneName', zone.name);
      const rawRecords = await this.bridge.invoke<Array<Map<string, Object | null>>>('getWebsiteDnsRecords', args);
      const parsed: DnsRecordItem[] = [];
      const list = dnsMapList(rawRecords);
      for (let i = 0; i < list.length; i++) {
        const r = list[i];
        parsed.push({
          id: dnsStr(r, 'id'),
          name: dnsStr(r, 'name'),
          type: dnsStr(r, 'type', 'A'),
          value: dnsStr(r, 'value'),
          ttl: dnsNum(r, 'ttl', 600),
          priority: dnsNum(r, 'priority', 0),
          proxied: dnsBool(r, 'proxied'),
          remark: dnsStr(r, 'remark'),
          line: dnsStr(r, 'line'),
          status: dnsStr(r, 'status'),
          alias: dnsStr(r, 'alias'),
          setIdentifier: dnsStr(r, 'setIdentifier'),
          readOnly: dnsBool(r, 'readOnly'),
          deleteProtected: dnsBool(r, 'deleteProtected'),
        });
      }
      this.records = parsed;
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private filteredRecords(): DnsRecordItem[] {
    const query = this.searchQuery.trim().toLowerCase();
    return this.records.filter((r: DnsRecordItem): boolean => {
      if (this.typeFilter !== 'ALL' && r.type.toUpperCase() !== this.typeFilter) {
        return false;
      }
      if (query.length === 0) {
        return true;
      }
      return r.name.toLowerCase().includes(query) ||
        r.value.toLowerCase().includes(query) ||
        r.remark.toLowerCase().includes(query);
    });
  }

  private proxiedCount(): number {
    let count = 0;
    for (let i = 0; i < this.records.length; i++) {
      if (this.records[i].proxied) {
        count++;
      }
    }
    return count;
  }

  private openCreate(): void {
    this.editingRecordId = '';
    this.formName = '';
    this.formType = 'A';
    this.formValue = '';
    this.formTtl = '600';
    this.formPriority = '0';
    this.formProxied = false;
    this.formRemark = '';
    this.formError = '';
    this.sheetOpen = true;
  }

  private openEdit(record: DnsRecordItem): void {
    this.editingRecordId = record.id;
    this.formName = record.name;
    this.formType = record.type;
    this.formValue = record.value;
    this.formTtl = `${record.ttl}`;
    this.formPriority = `${record.priority}`;
    this.formProxied = record.proxied;
    this.formRemark = record.remark;
    this.formError = '';
    this.sheetOpen = true;
  }

  private async saveRecord(): Promise<void> {
    const account = this.currentAccount();
    const zone = this.currentZone();
    if (account === null || zone === null || this.busy) {
      return;
    }
    const value = this.formValue.trim();
    if (value.length === 0) {
      this.formError = '记录值不能为空';
      return;
    }
    if (zone.commentLimit > 0 && this.formRemark.length > zone.commentLimit) {
      this.formError = `备注不能超过 ${zone.commentLimit} 个字符`;
      return;
    }
    this.busy = true;
    this.formError = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('accountId', account.id);
      args.set('zoneId', zone.id);
      args.set('zoneName', zone.name);
      if (this.editingRecordId.length > 0) {
        args.set('id', this.editingRecordId);
      }
      if (this.formName.trim().length > 0) {
        args.set('name', this.formName.trim());
      }
      args.set('type', this.formType);
      args.set('value', value);
      const ttl = Number(this.formTtl);
      if (!Number.isNaN(ttl) && ttl > 0) {
        args.set('ttl', Math.floor(ttl));
      }
      const priority = Number(this.formPriority);
      if (!Number.isNaN(priority) && priority >= 0) {
        args.set('priority', Math.floor(priority));
      }
      args.set('proxied', this.formProxied);
      args.set('remark', this.formRemark);
      const method = this.editingRecordId.length > 0 ? 'updateWebsiteDnsRecord' : 'createWebsiteDnsRecord';
      const reply = await this.bridge.invoke<Map<string, Object | null>>(method, args);
      if (!dnsBool(reply, 'success')) {
        this.formError = dnsStr(reply, 'error', '保存失败');
        return;
      }
      this.sheetOpen = false;
      this.toast(this.editingRecordId.length > 0 ? '记录已更新' : '记录已创建');
      await this.loadRecords();
    } catch (error) {
      this.formError = (error as Error).message;
    } finally {
      this.busy = false;
    }
  }

  private confirmDelete(record: DnsRecordItem): void {
    this.getUIContext().showAlertDialog({
      title: '删除 DNS 记录',
      message: `${record.type} ${record.name.length > 0 ? record.name : '@'} → ${record.value}`,
      primaryButton: { value: '取消', action: (): void => {} },
      secondaryButton: {
        value: '删除',
        fontColor: destructiveActionColor(this.isDark()),
        action: (): void => { this.deleteRecord(record); },
      },
    });
  }

  private async deleteRecord(record: DnsRecordItem): Promise<void> {
    const account = this.currentAccount();
    const zone = this.currentZone();
    if (account === null || zone === null || this.busy) {
      return;
    }
    this.busy = true;
    try {
      const args = new Map<string, Object | null>();
      args.set('accountId', account.id);
      args.set('zoneId', zone.id);
      args.set('zoneName', zone.name);
      args.set('id', record.id);
      args.set('name', record.name);
      args.set('type', record.type);
      const reply = await this.bridge.invoke<Map<string, Object | null>>('deleteWebsiteDnsRecord', args);
      if (!dnsBool(reply, 'success')) {
        this.toast(dnsStr(reply, 'error', '删除失败'));
        return;
      }
      this.toast('记录已删除');
      await this.loadRecords();
    } catch (error) {
      this.toast((error as Error).message);
    } finally {
      this.busy = false;
    }
  }

  private rootMenus(): NavigationMenuItem[] {
    return [
      {
        value: '新增记录',
        symbolIcon: new SymbolGlyphModifier($r('sys.symbol.plus')),
        isEnabled: this.currentZone() !== null,
        action: (): void => { this.openCreate(); },
      },
      {
        value: '刷新',
        symbolIcon: new SymbolGlyphModifier($r('sys.symbol.arrow_clockwise')),
        isEnabled: !this.loading,
        action: (): void => { this.loadRecords(); },
      },
    ];
  }

  private rowMenu(record: DnsRecordItem): MenuElement[] {
    const items: MenuElement[] = [];
    if (!record.readOnly) {
      items.push({ value: '编辑', action: (): void => { this.openEdit(record); } });
    }
    if (!record.readOnly && !record.deleteProtected) {
      items.push({ value: '删除', action: (): void => { this.confirmDelete(record); } });
    }
    return items;
  }

  @Builder
  private recordSheet() {
    Scroll() {
      Column({ space: DesignTokens.spacingMd }) {
        Text(this.editingRecordId.length > 0 ? '编辑 DNS 记录' : '新增 DNS 记录')
          .fontSize(DesignTokens.fontHeadline)
          .fontWeight(FontWeight.Medium)
          .width('100%')

        Text('记录类型').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary'))
        Select(this.recordTypes.map((t: string): SelectOption => ({ value: t })))
          .selected(Math.max(0, this.recordTypes.indexOf(this.formType)))
          .value(this.formType)
          .height(48).width('100%')
          .onSelect((index: number): void => { this.formType = this.recordTypes[index]; })

        Text('主机记录（留空或 @ 表示根域名）').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary'))
        TextInput({ text: this.formName, placeholder: '例如 www、api 或 @' })
          .height(48).onChange((v: string): void => { this.formName = v; })

        Text('记录值').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary'))
        TextInput({ text: this.formValue, placeholder: 'IP、域名或 TXT 值' })
          .height(48).onChange((v: string): void => { this.formValue = v; })

        Row({ space: DesignTokens.spacingSm }) {
          Column({ space: 4 }) {
            Text('TTL (秒)').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary'))
            TextInput({ text: this.formTtl, placeholder: '600' })
              .height(48).type(InputType.Number)
              .onChange((v: string): void => { this.formTtl = v; })
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          if (this.formType === 'MX' || this.formType === 'SRV') {
            Column({ space: 4 }) {
              Text('优先级').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary'))
              TextInput({ text: this.formPriority, placeholder: '10' })
                .height(48).type(InputType.Number)
                .onChange((v: string): void => { this.formPriority = v; })
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
          }
        }.width('100%')

        Row() {
          Text('代理模式（Proxy）').fontSize(DesignTokens.fontBody).layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.formProxied })
            .onChange((checked: boolean): void => { this.formProxied = checked; })
        }.width('100%').constraintSize({ minHeight: 48 })

        Text(`备注${(this.currentZone()?.commentLimit ?? 0) > 0 ? `（最多 ${this.currentZone()?.commentLimit} 字符）` : ''}`)
          .fontSize(DesignTokens.fontCaption)
          .fontColor($r('sys.color.font_secondary'))
        TextInput({ text: this.formRemark, placeholder: '可选备注' })
          .height(48).onChange((v: string): void => { this.formRemark = v; })

        if (this.formError.length > 0) {
          Text(this.formError)
            .fontSize(DesignTokens.fontBody)
            .fontColor(destructiveActionColor(this.isDark()))
            .width('100%')
        }

        Button(this.busy ? '保存中...' : '保存记录')
          .height(48).width('100%')
          .enabled(!this.busy)
          .onClick((): void => { this.saveRecord(); })
      }
      .width('100%')
      .padding(DesignTokens.spacingLg)
      .alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%')
  }

  build() {
    Column() {
      Navigation() {
        Column({ space: DesignTokens.spacingMd }) {
          if (this.accounts.length > 0) {
            Row({ space: DesignTokens.spacingSm }) {
              Select(this.accounts.map((a: DnsAccountItem): SelectOption => ({ value: a.name })))
                .selected(Math.max(0, this.selectedAccountIndex))
                .value(this.currentAccount()?.name ?? '选择 DNS 账户')
                .height(48).layoutWeight(1)
                .onSelect((index: number): void => {
                  this.selectedAccountIndex = index;
                  this.loadZones();
                })
              if (this.zones.length > 0) {
                Select(this.zones.map((z: DnsZoneItem): SelectOption => ({ value: z.name })))
                  .selected(Math.max(0, this.selectedZoneIndex))
                  .value(this.currentZone()?.name ?? '选择 Zone')
                  .height(48).layoutWeight(1)
                  .onSelect((index: number): void => {
                    this.selectedZoneIndex = index;
                    this.loadRecords();
                  })
              }
            }.width('100%')
          }

          GridRow({
            columns: { xs: 4, sm: 4, md: 8, lg: 12 },
            gutter: { x: DesignTokens.spacingSm, y: DesignTokens.spacingSm },
          }) {
            GridCol({ span: { xs: 4, sm: 4, md: 4, lg: 4 } }) {
              Row({ space: DesignTokens.spacingSm }) {
                Text('Zone').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary')).layoutWeight(1)
                Text(`${this.zones.length}`).fontSize(DesignTokens.fontTitle).fontWeight(FontWeight.Medium)
              }.width('100%').padding(DesignTokens.spacingMd).borderRadius(HARMONY_RADIUS_MD)
                .backgroundColor($r('sys.color.comp_background_primary'))
            }
            GridCol({ span: { xs: 4, sm: 4, md: 4, lg: 4 } }) {
              Row({ space: DesignTokens.spacingSm }) {
                Text('记录总数').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary')).layoutWeight(1)
                Text(`${this.records.length}`).fontSize(DesignTokens.fontTitle).fontWeight(FontWeight.Medium)
              }.width('100%').padding(DesignTokens.spacingMd).borderRadius(HARMONY_RADIUS_MD)
                .backgroundColor($r('sys.color.comp_background_primary'))
            }
            GridCol({ span: { xs: 4, sm: 4, md: 4, lg: 4 } }) {
              Row({ space: DesignTokens.spacingSm }) {
                Text('已代理').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary')).layoutWeight(1)
                Text(`${this.proxiedCount()}`).fontSize(DesignTokens.fontTitle).fontWeight(FontWeight.Medium)
              }.width('100%').padding(DesignTokens.spacingMd).borderRadius(HARMONY_RADIUS_MD)
                .backgroundColor($r('sys.color.comp_background_primary'))
            }
          }.width('100%')

          Search({ value: this.searchQuery, placeholder: '搜索主机记录、记录值或备注' })
            .height(48).onChange((v: string): void => { this.searchQuery = v; })

          Scroll() {
            Row({ space: DesignTokens.spacingSm }) {
              ForEach(this.filterTypes, (t: string): void => {
                Button(t === 'ALL' ? '全部' : t, {
                  buttonStyle: this.typeFilter === t ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL,
                })
                  .height(48)
                  .onClick((): void => { this.typeFilter = t; })
              }, (t: string): string => t)
            }
          }.scrollable(ScrollDirection.Horizontal).scrollBar(BarState.Off).width('100%')

          if (this.loading) {
            Column() { LoadingProgress().width(48).height(48) }
              .layoutWeight(1).width('100%').justifyContent(FlexAlign.Center)
          } else if (this.errorMessage.length > 0) {
            Column({ space: DesignTokens.spacingMd }) {
              Text(this.errorMessage).fontSize(DesignTokens.fontBody)
                .fontColor(destructiveActionColor(this.isDark()))
              Button('重试').height(48).onClick((): void => { this.bootstrap(); })
            }.width('100%').padding(DesignTokens.spacingLg)
          } else if (this.accounts.length === 0) {
            Column({ space: DesignTokens.spacingMd }) {
              Text('未配置 DNS 账户，请先在 SSL 账户中新增 DNS 账户')
                .fontSize(DesignTokens.fontBody)
                .fontColor($r('sys.color.font_secondary'))
              Button('前往 SSL/DNS 账户').height(48)
                .onClick((): void => { this.bridge.openNativePage('/website-ssl-center'); })
            }.width('100%').padding(DesignTokens.spacingXl)
          } else if (this.filteredRecords().length === 0) {
            Text('暂无匹配的 DNS 记录')
              .fontSize(DesignTokens.fontBody)
              .fontColor($r('sys.color.font_secondary'))
              .padding(DesignTokens.spacingXl)
          } else {
            List({ space: DesignTokens.spacingSm }) {
              ForEach(this.filteredRecords(), (record: DnsRecordItem): void => {
                ListItem() {
                  Column({ space: 6 }) {
                    Row({ space: DesignTokens.spacingSm }) {
                      HarmonyStatusBadge({ label: record.type, tone: 'info' })
                      Text(record.name.length > 0 ? record.name : '@')
                        .fontSize(DesignTokens.fontTitle)
                        .fontWeight(FontWeight.Medium)
                        .fontColor($r('sys.color.font_primary'))
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .layoutWeight(1)
                      if (this.rowMenu(record).length > 0) {
                        Button() { SymbolGlyph($r('sys.symbol.ellipsis_circle')).fontSize(20) }
                          .width(48).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
                          .accessibilityText(`${record.name} 操作`)
                          .bindMenu(this.rowMenu(record), { systemMaterial: menuMaterial })
                      }
                    }.width('100%')

                    Text(record.value)
                      .fontSize(DesignTokens.fontMono)
                      .fontFamily('monospace')
                      .fontColor($r('sys.color.font_primary'))
                      .copyOption(CopyOptions.InApp)
                      .width('100%')

                    Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(6), cross: LengthMetrics.vp(6) } }) {
                      HarmonyStatusBadge({ label: `TTL ${record.ttl}`, tone: 'neutral' })
                      if (record.priority > 0) {
                        HarmonyStatusBadge({ label: `Prio ${record.priority}`, tone: 'neutral' })
                      }
                      if (record.proxied) {
                        HarmonyStatusBadge({ label: '已代理', tone: 'positive' })
                      }
                      if (record.status.length > 0) {
                        HarmonyStatusBadge({ label: record.status, tone: 'info' })
                      }
                      if (record.line.length > 0) {
                        HarmonyStatusBadge({ label: record.line, tone: 'neutral' })
                      }
                      if (record.readOnly) {
                        HarmonyStatusBadge({ label: 'readOnly', tone: 'warning' })
                      }
                      if (record.deleteProtected) {
                        HarmonyStatusBadge({ label: 'deleteProtected', tone: 'warning' })
                      }
                    }

                    if (record.remark.length > 0) {
                      Text(record.remark)
                        .fontSize(DesignTokens.fontCaption)
                        .fontColor($r('sys.color.font_secondary'))
                        .width('100%')
                    }
                  }
                  .width('100%')
                  .padding(DesignTokens.spacingMd)
                  .borderRadius(HARMONY_RADIUS_MD)
                  .backgroundColor($r('sys.color.comp_background_primary'))
                  .alignItems(HorizontalAlign.Start)
                }
              }, (record: DnsRecordItem): string => `${record.id}|${record.name}|${record.type}|${record.value}`)
            }.layoutWeight(1).width('100%')
          }
        }
        .width('100%')
        .height('100%')
        .padding(DesignTokens.spacingLg)
      }
      .title('DNS 记录管理', moduleTitleOptions)
      .titleMode(NavigationTitleMode.Mini)
      .menus(this.rootMenus())
      .mode(NavigationMode.Stack)
      .backgroundColor($r('sys.color.background_secondary'))
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .bindSheet($$this.sheetOpen, this.recordSheet, {
      height: SheetSize.LARGE,
      showClose: true,
      dragBar: true,
      systemMaterial: sheetMaterial,
    })
  }
}
