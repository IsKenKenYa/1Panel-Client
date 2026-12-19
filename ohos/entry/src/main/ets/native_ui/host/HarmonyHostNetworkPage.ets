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
import { HarmonyHostFailure } from './HarmonyHostWidgets';

interface NetworkNextHop {
  gateway: string;
  iface: string;
  weight: number;
}

interface NetworkAddressItem {
  key: string;
  ifaceName: string;
  address: string;
  family: string;
  scope: string;
  editable: boolean;
  managed: boolean;
  applied: boolean;
  reason: string;
}

interface NetworkInterfaceItem {
  name: string;
  index: number;
  state: string;
  linkState: string;
  mac: string;
  mtu: number;
  backend: string;
  reason: string;
  flags: string[];
  addresses: NetworkAddressItem[];
}

interface NetworkRouteItem {
  key: string;
  source: string;
  destination: string;
  gateway: string;
  iface: string;
  metric: number;
  table: string;
  protocol: string;
  scope: string;
  family: string;
  editable: boolean;
  readOnly: boolean;
  managed: boolean;
  applied: boolean;
  reason: string;
  nextHops: NetworkNextHop[];
}

interface RouteCheckResult {
  reachable: boolean;
  message: string;
  skipped: boolean;
  failed: boolean;
}

function readNetStr(record: Map<string, Object | null>, key: string, fallback: string = ''): string {
  const value = record.get(key);
  if (value === null || value === undefined) {
    return fallback;
  }
  return `${value}`;
}

function readNetNum(record: Map<string, Object | null>, key: string, fallback: number = 0): number {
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

function readNetBool(record: Map<string, Object | null>, key: string): boolean {
  return record.get(key) === true;
}

function readNetMap(value: Object | null | undefined): Map<string, Object | null> {
  if (value instanceof Map) {
    return value as Map<string, Object | null>;
  }
  return new Map<string, Object | null>();
}

function readNetMapList(value: Object | null | undefined): Array<Map<string, Object | null>> {
  if (Array.isArray(value)) {
    return value as Array<Map<string, Object | null>>;
  }
  return [];
}

function readNetStrList(value: Object | null | undefined): string[] {
  if (Array.isArray(value)) {
    const items: string[] = [];
    const raw = value as Object[];
    for (let i = 0; i < raw.length; i++) {
      items.push(`${raw[i]}`);
    }
    return items;
  }
  return [];
}

function networkTr(key: string, fallback: string): string {
  const value = HarmonyNativeBridge.instance.text(key);
  return value === key ? fallback : value;
}

function buildRoutePayload(route: NetworkRouteItem): Map<string, Object | null> {
  const payload = new Map<string, Object | null>();
  payload.set('destination', route.destination.trim());
  payload.set('family', route.family.trim().length > 0 ? route.family.trim() : 'ipv4');
  if (route.gateway.trim().length > 0) {
    payload.set('gateway', route.gateway.trim());
  }
  if (route.iface.trim().length > 0) {
    payload.set('interface', route.iface.trim());
  }
  if (route.metric >= 0) {
    payload.set('metric', route.metric);
  }
  if (route.table.trim().length > 0) {
    payload.set('table', route.table.trim());
  }
  if (route.protocol.trim().length > 0) {
    payload.set('protocol', route.protocol.trim());
  }
  if (route.scope.trim().length > 0) {
    payload.set('scope', route.scope.trim());
  }
  if (route.source.trim().length > 0) {
    payload.set('source', route.source.trim());
  }
  return payload;
}

@Available({ minApiVersion: '26.0.0' })
@Component
export struct HarmonyHostNetworkPage {
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private loading: boolean = true;
  @State private busy: boolean = false;
  @State private errorMessage: string = '';
  @State private persistenceSupported: boolean = false;
  @State private persistenceOs: string = '';
  @State private persistenceReason: string = '';
  @State private interfaces: NetworkInterfaceItem[] = [];
  @State private routes: NetworkRouteItem[] = [];
  @State private activeTab: number = 0;
  @State private searchQuery: string = '';
  @State private selectedRouteKeys: string[] = [];
  @State private checkResults: Map<string, RouteCheckResult> = new Map<string, RouteCheckResult>();
  @State private checkingKeys: string[] = [];
  @State private sheetOpen: boolean = false;
  @State private sheetMode: string = '';
  @State private formError: string = '';
  @State private confirmationInput: string = '';
  @State private confirmationTarget: string = '';
  @State private addrIface: string = '';
  @State private addrValue: string = '';
  @State private addrPrevious: string = '';
  @State private routeDest: string = '';
  @State private routeFamily: string = 'ipv4';
  @State private routeGateway: string = '';
  @State private routeIface: string = '';
  @State private routeMetric: string = '0';
  @State private routeTable: string = '';
  @State private routeScope: string = '';
  @State private routeProtocol: string = '';
  @State private routePrevious: NetworkRouteItem | null = null;
  @State private pendingDeleteAddress: NetworkAddressItem | null = null;
  @State private pendingDeleteRoute: NetworkRouteItem | null = null;
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;
  private readonly tabLabels: string[] = ['拓扑总览', 'IP 地址', '路由与检测'];

  aboutToAppear(): void {
    this.loadOverview();
  }

  private isDark(): boolean {
    return resolveHarmonyDarkMode(this.themeMode, this.getUIContext());
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message.slice(0, 140) });
  }

  private async loadOverview(): Promise<void> {
    this.loading = true;
    this.errorMessage = '';
    try {
      const raw = await this.bridge.invoke<Map<string, Object | null>>('getHostNetworkOverview');
      const data = readNetMap(raw);
      const persistence = readNetMap(data.get('persistence'));
      this.persistenceSupported = readNetBool(persistence, 'supported');
      this.persistenceOs = readNetStr(persistence, 'os');
      this.persistenceReason = readNetStr(persistence, 'reason');

      const ifaceList: NetworkInterfaceItem[] = [];
      const rawIfaces = readNetMapList(data.get('interfaces'));
      for (let i = 0; i < rawIfaces.length; i++) {
        const item = rawIfaces[i];
        const name = readNetStr(item, 'name');
        const addrs: NetworkAddressItem[] = [];
        const rawAddrs = readNetMapList(item.get('addresses'));
        for (let j = 0; j < rawAddrs.length; j++) {
          const addrMap = rawAddrs[j];
          const address = readNetStr(addrMap, 'address');
          addrs.push({
            key: `${name}|${address}|${j}`,
            ifaceName: name,
            address: address,
            family: readNetStr(addrMap, 'family'),
            scope: readNetStr(addrMap, 'scope'),
            editable: readNetBool(addrMap, 'editable'),
            managed: readNetBool(addrMap, 'managed'),
            applied: readNetBool(addrMap, 'applied'),
            reason: readNetStr(addrMap, 'reason'),
          });
        }
        ifaceList.push({
          name: name,
          index: readNetNum(item, 'index', i),
          state: readNetStr(item, 'state'),
          linkState: readNetStr(item, 'linkState'),
          mac: readNetStr(item, 'mac'),
          mtu: readNetNum(item, 'mtu', 0),
          backend: readNetStr(item, 'backend'),
          reason: readNetStr(item, 'reason'),
          flags: readNetStrList(item.get('flags')),
          addresses: addrs,
        });
      }
      this.interfaces = ifaceList;

      const routeList: NetworkRouteItem[] = [];
      const rawRoutes = readNetMapList(data.get('routes'));
      for (let i = 0; i < rawRoutes.length; i++) {
        const r = rawRoutes[i];
        const nextHops: NetworkNextHop[] = [];
        const rawHops = readNetMapList(r.get('nextHops'));
        for (let k = 0; k < rawHops.length; k++) {
          const hop = rawHops[k];
          nextHops.push({
            gateway: readNetStr(hop, 'gateway'),
            iface: readNetStr(hop, 'interface'),
            weight: readNetNum(hop, 'weight', 1),
          });
        }
        const dest = readNetStr(r, 'destination');
        const gw = readNetStr(r, 'gateway');
        const iface = readNetStr(r, 'interface');
        const metric = readNetNum(r, 'metric', 0);
        const family = readNetStr(r, 'family', 'ipv4');
        const table = readNetStr(r, 'table');
        routeList.push({
          key: `${family}|${dest}|${gw}|${iface}|${metric}|${table}|${i}`,
          source: readNetStr(r, 'source'),
          destination: dest,
          gateway: gw,
          iface: iface,
          metric: metric,
          table: table,
          protocol: readNetStr(r, 'protocol'),
          scope: readNetStr(r, 'scope'),
          family: family,
          editable: readNetBool(r, 'editable'),
          readOnly: readNetBool(r, 'readOnly'),
          managed: readNetBool(r, 'managed'),
          applied: readNetBool(r, 'applied'),
          reason: readNetStr(r, 'reason'),
          nextHops: nextHops,
        });
      }
      this.routes = routeList;
      this.selectedRouteKeys = this.selectedRouteKeys.filter((key: string): boolean =>
        this.routes.some((r: NetworkRouteItem): boolean => r.key === key),
      );
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.loading = false;
    }
  }

  private totalAddresses(): number {
    let count = 0;
    for (let i = 0; i < this.interfaces.length; i++) {
      count += this.interfaces[i].addresses.length;
    }
    return count;
  }

  private managedRoutesCount(): number {
    let count = 0;
    for (let i = 0; i < this.routes.length; i++) {
      if (this.routes[i].managed) {
        count++;
      }
    }
    return count;
  }

  private routesForInterface(ifaceName: string): NetworkRouteItem[] {
    return this.routes.filter((r: NetworkRouteItem): boolean => {
      if (r.iface === ifaceName) {
        return true;
      }
      return r.nextHops.some((hop: NetworkNextHop): boolean => hop.iface === ifaceName);
    });
  }

  private filteredInterfaces(): NetworkInterfaceItem[] {
    const keyword = this.searchQuery.trim().toLowerCase();
    if (keyword.length === 0) {
      return this.interfaces;
    }
    return this.interfaces.filter((iface: NetworkInterfaceItem): boolean => {
      if (iface.name.toLowerCase().includes(keyword) || iface.mac.toLowerCase().includes(keyword)) {
        return true;
      }
      return iface.addresses.some((addr: NetworkAddressItem): boolean =>
        addr.address.toLowerCase().includes(keyword));
    });
  }

  private filteredRoutes(): NetworkRouteItem[] {
    const keyword = this.searchQuery.trim().toLowerCase();
    if (keyword.length === 0) {
      return this.routes;
    }
    return this.routes.filter((r: NetworkRouteItem): boolean =>
      r.destination.toLowerCase().includes(keyword) ||
      r.gateway.toLowerCase().includes(keyword) ||
      r.iface.toLowerCase().includes(keyword) ||
      r.table.toLowerCase().includes(keyword));
  }

  private openAddAddress(ifaceName: string): void {
    this.sheetMode = 'add-address';
    this.addrIface = ifaceName.length > 0 ? ifaceName : (this.interfaces.length > 0 ? this.interfaces[0].name : '');
    this.addrValue = '';
    this.addrPrevious = '';
    this.confirmationTarget = this.addrIface;
    this.confirmationInput = '';
    this.formError = '';
    this.sheetOpen = true;
  }

  private openEditAddress(item: NetworkAddressItem): void {
    this.sheetMode = 'edit-address';
    this.addrIface = item.ifaceName;
    this.addrValue = item.address;
    this.addrPrevious = item.address;
    this.confirmationTarget = item.ifaceName;
    this.confirmationInput = '';
    this.formError = '';
    this.sheetOpen = true;
  }

  private openDeleteAddress(item: NetworkAddressItem): void {
    this.sheetMode = 'delete-address';
    this.pendingDeleteAddress = item;
    this.addrIface = item.ifaceName;
    this.addrValue = item.address;
    this.confirmationTarget = item.ifaceName;
    this.confirmationInput = '';
    this.formError = '';
    this.sheetOpen = true;
  }

  private openAddRoute(ifaceName: string = ''): void {
    this.sheetMode = 'add-route';
    this.routeDest = '';
    this.routeFamily = 'ipv4';
    this.routeGateway = '';
    this.routeIface = ifaceName.length > 0 ? ifaceName : (this.interfaces.length > 0 ? this.interfaces[0].name : '');
    this.routeMetric = '0';
    this.routeTable = '';
    this.routeScope = '';
    this.routeProtocol = '';
    this.routePrevious = null;
    this.confirmationTarget = this.routeIface.length > 0 ? this.routeIface : 'route';
    this.confirmationInput = '';
    this.formError = '';
    this.sheetOpen = true;
  }

  private openEditRoute(route: NetworkRouteItem): void {
    this.sheetMode = 'edit-route';
    this.routeDest = route.destination;
    this.routeFamily = route.family.length > 0 ? route.family : 'ipv4';
    this.routeGateway = route.gateway;
    this.routeIface = route.iface;
    this.routeMetric = `${route.metric}`;
    this.routeTable = route.table;
    this.routeScope = route.scope;
    this.routeProtocol = route.protocol;
    this.routePrevious = route;
    this.confirmationTarget = route.iface.length > 0 ? route.iface : route.destination;
    this.confirmationInput = '';
    this.formError = '';
    this.sheetOpen = true;
  }

  private openDeleteRoute(route: NetworkRouteItem): void {
    this.sheetMode = 'delete-route';
    this.pendingDeleteRoute = route;
    this.confirmationTarget = route.iface.length > 0 ? route.iface : route.destination;
    this.confirmationInput = '';
    this.formError = '';
    this.sheetOpen = true;
  }

  private draftRoute(): NetworkRouteItem {
    const parsedMetric = Number(this.routeMetric);
    return {
      key: 'draft',
      source: '',
      destination: this.routeDest.trim(),
      gateway: this.routeGateway.trim(),
      iface: this.routeIface.trim(),
      metric: Number.isNaN(parsedMetric) ? 0 : parsedMetric,
      table: this.routeTable.trim(),
      protocol: this.routeProtocol.trim(),
      scope: this.routeScope.trim(),
      family: this.routeFamily,
      editable: true,
      readOnly: false,
      managed: true,
      applied: false,
      reason: '',
      nextHops: [],
    };
  }

  private async submitSheet(): Promise<void> {
    if (this.busy) {
      return;
    }
    this.formError = '';
    const confirmValue = this.confirmationInput.trim();
    if (this.confirmationTarget.length > 0 && confirmValue !== this.confirmationTarget) {
      this.formError = `请输入「${this.confirmationTarget}」以确认本次网络变更`;
      return;
    }
    this.busy = true;
    try {
      let method = '';
      const args = new Map<string, Object | null>();
      if (this.sheetMode === 'add-address' || this.sheetMode === 'edit-address') {
        if (this.addrIface.trim().length === 0 || this.addrValue.trim().length === 0) {
          this.formError = '网卡名称与 IP/CIDR 地址不能为空';
          return;
        }
        method = 'addHostNetworkAddress';
        args.set('interface', this.addrIface.trim());
        args.set('address', this.addrValue.trim());
        args.set('confirmation', confirmValue);
        if (this.addrPrevious.length > 0) {
          args.set('previousAddress', this.addrPrevious);
        }
      } else if (this.sheetMode === 'delete-address') {
        const target = this.pendingDeleteAddress;
        if (target === null) {
          return;
        }
        method = 'deleteHostNetworkAddress';
        args.set('interface', target.ifaceName);
        args.set('address', target.address);
        args.set('confirmation', confirmValue);
        args.set('previousAddress', target.address);
      } else if (this.sheetMode === 'add-route' || this.sheetMode === 'edit-route') {
        if (this.routeDest.trim().length === 0) {
          this.formError = '目标网段（Destination）不能为空';
          return;
        }
        method = 'addHostNetworkRoute';
        args.set('route', buildRoutePayload(this.draftRoute()));
        args.set('confirmation', confirmValue);
        if (this.routePrevious !== null) {
          args.set('previous', buildRoutePayload(this.routePrevious));
        }
      } else if (this.sheetMode === 'delete-route') {
        const target = this.pendingDeleteRoute;
        if (target === null) {
          return;
        }
        method = 'deleteHostNetworkRoute';
        args.set('route', buildRoutePayload(target));
        args.set('confirmation', confirmValue);
        args.set('previous', buildRoutePayload(target));
      } else {
        return;
      }

      const result = await this.bridge.invoke<Map<string, Object | null>>(method, args);
      if (!readNetBool(result, 'success')) {
        this.formError = readNetStr(result, 'error', '操作失败');
        return;
      }
      this.sheetOpen = false;
      this.toast('网络配置已更新');
      await this.loadOverview();
    } catch (error) {
      this.formError = (error as Error).message;
    } finally {
      this.busy = false;
    }
  }

  private toggleRouteSelection(routeKey: string): void {
    if (this.selectedRouteKeys.includes(routeKey)) {
      this.selectedRouteKeys = this.selectedRouteKeys.filter((k: string): boolean => k !== routeKey);
      return;
    }
    if (this.selectedRouteKeys.length >= 16) {
      this.toast('单次批量检测最多支持 16 条路由');
      return;
    }
    this.selectedRouteKeys = this.selectedRouteKeys.concat([routeKey]);
  }

  private async checkSingleRoute(route: NetworkRouteItem): Promise<void> {
    if (this.checkingKeys.includes(route.key)) {
      return;
    }
    this.checkingKeys = this.checkingKeys.concat([route.key]);
    try {
      const payload = buildRoutePayload(route);
      const reply = await this.bridge.invoke<Map<string, Object | null>>('checkHostNetworkRoute', payload);
      const next = new Map<string, RouteCheckResult>(this.checkResults);
      if (!readNetBool(reply, 'success')) {
        next.set(route.key, {
          reachable: false,
          message: readNetStr(reply, 'error', '检测失败'),
          skipped: false,
          failed: true,
        });
      } else {
        next.set(route.key, {
          reachable: readNetBool(reply, 'reachable'),
          message: readNetStr(reply, 'message'),
          skipped: readNetBool(reply, 'skipped'),
          failed: readNetBool(reply, 'failed'),
        });
      }
      this.checkResults = next;
    } catch (error) {
      const next = new Map<string, RouteCheckResult>(this.checkResults);
      next.set(route.key, {
        reachable: false,
        message: (error as Error).message,
        skipped: false,
        failed: true,
      });
      this.checkResults = next;
    } finally {
      this.checkingKeys = this.checkingKeys.filter((k: string): boolean => k !== route.key);
    }
  }

  private async batchCheckSelectedRoutes(): Promise<void> {
    if (this.busy || this.selectedRouteKeys.length === 0) {
      return;
    }
    const targets = this.routes.filter((r: NetworkRouteItem): boolean =>
      this.selectedRouteKeys.includes(r.key)).slice(0, 16);
    if (targets.length === 0) {
      return;
    }
    this.busy = true;
    try {
      const routePayloads: Array<Map<string, Object | null>> = [];
      for (let i = 0; i < targets.length; i++) {
        routePayloads.push(buildRoutePayload(targets[i]));
      }
      const args = new Map<string, Object | null>();
      args.set('routes', routePayloads);
      const reply = await this.bridge.invoke<Map<string, Object | null>>('batchCheckHostNetworkRoutes', args);
      if (!readNetBool(reply, 'success')) {
        this.toast(readNetStr(reply, 'error', '批量检测失败'));
        return;
      }
      const items = readNetMapList(reply.get('items'));
      const next = new Map<string, RouteCheckResult>(this.checkResults);
      for (let i = 0; i < targets.length && i < items.length; i++) {
        const res = items[i];
        next.set(targets[i].key, {
          reachable: readNetBool(res, 'reachable'),
          message: readNetStr(res, 'message'),
          skipped: readNetBool(res, 'skipped'),
          failed: readNetBool(res, 'failed'),
        });
      }
      this.checkResults = next;
      this.toast(`已完成 ${targets.length} 条路由可达性检测`);
    } catch (error) {
      this.toast((error as Error).message);
    } finally {
      this.busy = false;
    }
  }

  private rootMenus(): NavigationMenuItem[] {
    return [
      {
        value: '新增地址',
        symbolIcon: new SymbolGlyphModifier($r('sys.symbol.plus')),
        action: (): void => { this.openAddAddress(''); },
      },
      {
        value: networkTr('commonRefresh', '刷新'),
        symbolIcon: new SymbolGlyphModifier($r('sys.symbol.arrow_clockwise')),
        action: (): void => { this.loadOverview(); },
      },
    ];
  }

  private ifaceActions(iface: NetworkInterfaceItem): MenuElement[] {
    return [
      { value: '添加 IP 地址', action: (): void => { this.openAddAddress(iface.name); } },
      { value: '添加关联路由', action: (): void => { this.openAddRoute(iface.name); } },
    ];
  }

  private addrActions(item: NetworkAddressItem): MenuElement[] {
    if (!item.editable) {
      return [];
    }
    return [
      { value: '修改地址', action: (): void => { this.openEditAddress(item); } },
      { value: '删除地址', action: (): void => { this.openDeleteAddress(item); } },
    ];
  }

  private routeActions(route: NetworkRouteItem): MenuElement[] {
    const items: MenuElement[] = [
      { value: '检测可达性', action: (): void => { this.checkSingleRoute(route); } },
    ];
    if (route.editable && !route.readOnly) {
      items.push({ value: '编辑路由', action: (): void => { this.openEditRoute(route); } });
      items.push({ value: '删除路由', action: (): void => { this.openDeleteRoute(route); } });
    }
    return items;
  }

  @Builder
  private persistenceBanner() {
    Column({ space: DesignTokens.spacingXs }) {
      Row({ space: DesignTokens.spacingSm }) {
        SymbolGlyph(this.persistenceSupported ? $r('sys.symbol.checkmark_shield') : $r('sys.symbol.warning'))
          .fontSize(20)
          .fontColor([this.persistenceSupported ? DesignTokens.semanticSuccess : DesignTokens.semanticWarning])
        Text(this.persistenceSupported ? '支持系统持久化网络配置' : '当前环境为非持久化或受限模式')
          .fontSize(DesignTokens.fontBody)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        HarmonyStatusBadge({
          label: this.persistenceOs.length > 0 ? this.persistenceOs : 'OS',
          tone: this.persistenceSupported ? 'positive' : 'warning',
        })
      }.width('100%')
      if (this.persistenceReason.length > 0) {
        Text(this.persistenceReason)
          .fontSize(DesignTokens.fontCaption)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
      }
    }
    .width('100%')
    .padding(DesignTokens.spacingMd)
    .borderRadius(HARMONY_RADIUS_MD)
    .backgroundColor($r('sys.color.comp_background_primary'))
  }

  private checkResultOf(routeKey: string): RouteCheckResult | undefined {
    return this.checkResults.get(routeKey);
  }

  private checkBadgeLabel(routeKey: string): string {
    const result = this.checkResults.get(routeKey);
    if (result === undefined) {
      return '';
    }
    if (result.skipped) {
      return '已跳过';
    }
    return result.reachable ? '可达' : '不可达';
  }

  private checkBadgeTone(routeKey: string): string {
    const result = this.checkResults.get(routeKey);
    if (result === undefined) {
      return 'neutral';
    }
    if (result.skipped) {
      return 'warning';
    }
    return result.reachable ? 'positive' : 'danger';
  }

  private checkBadgeMessage(routeKey: string): string {
    const result = this.checkResults.get(routeKey);
    return result === undefined ? '' : result.message;
  }

  @Builder
  private summaryGrid() {
    GridRow({
      columns: { xs: 4, sm: 4, md: 8, lg: 12 },
      gutter: { x: DesignTokens.spacingSm, y: DesignTokens.spacingSm },
    }) {
      GridCol({ span: { xs: 4, sm: 4, md: 4, lg: 4 } }) {
        this.metricCard('网络接口', `${this.interfaces.length}`, $r('sys.symbol.link'), 'info')
      }
      GridCol({ span: { xs: 4, sm: 4, md: 4, lg: 4 } }) {
        this.metricCard('绑定地址', `${this.totalAddresses()}`, $r('sys.symbol.worldclock_fill'), 'positive')
      }
      GridCol({ span: { xs: 4, sm: 4, md: 4, lg: 4 } }) {
        this.metricCard('托管路由', `${this.managedRoutesCount()} / ${this.routes.length}`, $r('sys.symbol.rays'), 'neutral')
      }
    }.width('100%')
  }

  @Builder
  private metricCard(label: string, value: string, symbol: Resource, tone: string) {
    Row({ space: DesignTokens.spacingMd }) {
      SymbolGlyph(symbol)
        .fontSize(22)
        .fontColor([DesignTokens.moduleOperations])
      Column({ space: 2 }) {
        Text(label)
          .fontSize(DesignTokens.fontCaption)
          .fontColor($r('sys.color.font_secondary'))
        Text(value)
          .fontSize(DesignTokens.fontTitle)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      HarmonyStatusBadge({ label: tone === 'positive' ? '在线' : tone === 'info' ? '拓扑' : '路由', tone: tone })
    }
    .width('100%')
    .padding(DesignTokens.spacingMd)
    .borderRadius(HARMONY_RADIUS_MD)
    .backgroundColor($r('sys.color.comp_background_primary'))
  }

  @Builder
  private semanticBadges(editable: boolean, managed: boolean, applied: boolean, readOnly: boolean) {
    Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(6), cross: LengthMetrics.vp(6) } }) {
      HarmonyStatusBadge({ label: editable ? 'editable' : 'locked', tone: editable ? 'info' : 'neutral' })
      if (managed) {
        HarmonyStatusBadge({ label: 'managed', tone: 'positive' })
      }
      if (applied) {
        HarmonyStatusBadge({ label: 'applied', tone: 'positive' })
      }
      if (readOnly) {
        HarmonyStatusBadge({ label: 'readOnly', tone: 'warning' })
      }
    }
  }

  @Builder
  private topologyTab() {
    GridRow({
      columns: { xs: 4, sm: 4, md: 8, lg: 12 },
      gutter: { x: DesignTokens.spacingMd, y: DesignTokens.spacingMd },
    }) {
      ForEach(this.filteredInterfaces(), (iface: NetworkInterfaceItem): void => {
        GridCol({ span: { xs: 4, sm: 4, md: 4, lg: 4 } }) {
          Column({ space: DesignTokens.spacingSm }) {
            // 第一层：网卡节点
            Row({ space: DesignTokens.spacingSm }) {
              SymbolGlyph($r('sys.symbol.link'))
                .fontSize(20)
                .fontColor([iface.linkState.toLowerCase() === 'up' || iface.state.toLowerCase() === 'up'
                  ? DesignTokens.semanticSuccess : DesignTokens.semanticWarning])
              Column({ space: 2 }) {
                Text(iface.name)
                  .fontSize(DesignTokens.fontTitle)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('sys.color.font_primary'))
                Text(`${iface.mac.length > 0 ? iface.mac : '无 MAC'} · MTU ${iface.mtu}`)
                  .fontSize(DesignTokens.fontCaption)
                  .fontColor($r('sys.color.font_secondary'))
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              HarmonyStatusBadge({
                label: iface.linkState.length > 0 ? iface.linkState : (iface.state.length > 0 ? iface.state : 'unknown'),
                tone: iface.linkState.toLowerCase() === 'up' || iface.state.toLowerCase() === 'up' ? 'positive' : 'warning',
              })
              Button() { SymbolGlyph($r('sys.symbol.ellipsis_circle')).fontSize(20) }
                .width(48).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
                .accessibilityText(`${iface.name} 操作`)
                .bindMenu(this.ifaceActions(iface), { systemMaterial: menuMaterial })
            }.width('100%')

            if (iface.backend.length > 0 || iface.reason.length > 0) {
              Text(`${iface.backend}${iface.reason.length > 0 ? ' · ' + iface.reason : ''}`)
                .fontSize(DesignTokens.fontCaption)
                .fontColor($r('sys.color.font_secondary'))
                .width('100%')
            }

            // 连接线 -> 第二层：地址节点
            Row({ space: DesignTokens.spacingSm }) {
              Divider().vertical(true).strokeWidth(2).color(DesignTokens.moduleOperations).height(16)
              Text(`地址节点 (${iface.addresses.length})`)
                .fontSize(DesignTokens.fontCaption)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.font_secondary'))
            }.padding({ left: DesignTokens.spacingSm })

            if (iface.addresses.length === 0) {
              Text('无绑定 IP 地址')
                .fontSize(DesignTokens.fontCaption)
                .fontColor($r('sys.color.font_secondary'))
                .padding({ left: DesignTokens.spacingLg })
            } else {
              ForEach(iface.addresses, (addr: NetworkAddressItem): void => {
                Column({ space: 4 }) {
                  Row({ space: DesignTokens.spacingSm }) {
                    Text(addr.address)
                      .fontSize(DesignTokens.fontMono)
                      .fontFamily('monospace')
                      .fontColor($r('sys.color.font_primary'))
                      .copyOption(CopyOptions.InApp)
                      .layoutWeight(1)
                    Text(addr.family)
                      .fontSize(DesignTokens.fontCaption)
                      .fontColor($r('sys.color.font_secondary'))
                  }.width('100%')
                  this.semanticBadges(addr.editable, addr.managed, addr.applied, !addr.editable)
                }
                .width('100%')
                .padding(DesignTokens.spacingSm)
                .borderRadius(10)
                .backgroundColor($r('sys.color.comp_background_tertiary'))
                .onClick((): void => {
                  if (addr.editable) {
                    this.openEditAddress(addr);
                  }
                })
              }, (addr: NetworkAddressItem): string => addr.key)
            }

            // 连接线 -> 第三层：网关/路由节点
            Row({ space: DesignTokens.spacingSm }) {
              Divider().vertical(true).strokeWidth(2).color(DesignTokens.semanticSuccess).height(16)
              Text(`网关与路由 (${this.routesForInterface(iface.name).length})`)
                .fontSize(DesignTokens.fontCaption)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.font_secondary'))
            }.padding({ left: DesignTokens.spacingSm })

            ForEach(this.routesForInterface(iface.name).slice(0, 4), (route: NetworkRouteItem): void => {
              Row({ space: DesignTokens.spacingSm }) {
                Column({ space: 2 }) {
                  Text(route.destination)
                    .fontSize(DesignTokens.fontCaption)
                    .fontFamily('monospace')
                    .fontColor($r('sys.color.font_primary'))
                  Text(route.gateway.length > 0 ? `via ${route.gateway}` : `dev ${route.iface}`)
                    .fontSize(DesignTokens.fontCaption)
                    .fontColor($r('sys.color.font_secondary'))
                }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                if (this.checkResultOf(route.key) !== undefined) {
                  HarmonyStatusBadge({
                    label: this.checkBadgeLabel(route.key),
                    tone: this.checkBadgeTone(route.key),
                  })
                }
              }
              .width('100%')
              .padding(DesignTokens.spacingSm)
              .borderRadius(10)
              .backgroundColor($r('sys.color.comp_background_tertiary'))
            }, (route: NetworkRouteItem): string => route.key)

            Row({ space: DesignTokens.spacingSm }) {
              Button('加地址').height(48).layoutWeight(1).buttonStyle(ButtonStyleMode.NORMAL)
                .onClick((): void => { this.openAddAddress(iface.name); })
              Button('加路由').height(48).layoutWeight(1).buttonStyle(ButtonStyleMode.NORMAL)
                .onClick((): void => { this.openAddRoute(iface.name); })
            }.width('100%')
          }
          .width('100%')
          .padding(DesignTokens.spacingMd)
          .borderRadius(HARMONY_RADIUS_MD)
          .backgroundColor($r('sys.color.comp_background_primary'))
          .alignItems(HorizontalAlign.Start)
        }
      }, (iface: NetworkInterfaceItem): string => iface.name)
    }.width('100%')
  }

  @Builder
  private addressesTab() {
    Column({ space: DesignTokens.spacingMd }) {
      Button('新增 IP 地址').height(48).width('100%')
        .onClick((): void => { this.openAddAddress(''); })
      ForEach(this.filteredInterfaces(), (iface: NetworkInterfaceItem): void => {
        Column({ space: DesignTokens.spacingSm }) {
          Row({ space: DesignTokens.spacingSm }) {
            Text(iface.name).fontSize(DesignTokens.fontTitle).fontWeight(FontWeight.Medium).layoutWeight(1)
            Button('添加').height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
              .onClick((): void => { this.openAddAddress(iface.name); })
          }.width('100%')
          if (iface.addresses.length === 0) {
            Text('当前网卡暂无 IP 地址').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary'))
          }
          ForEach(iface.addresses, (addr: NetworkAddressItem): void => {
            Row({ space: DesignTokens.spacingSm }) {
              Column({ space: 4 }) {
                Text(addr.address)
                  .fontSize(DesignTokens.fontBody)
                  .fontFamily('monospace')
                  .copyOption(CopyOptions.InApp)
                Text(`${addr.family} · scope ${addr.scope}${addr.reason.length > 0 ? ' · ' + addr.reason : ''}`)
                  .fontSize(DesignTokens.fontCaption)
                  .fontColor($r('sys.color.font_secondary'))
                this.semanticBadges(addr.editable, addr.managed, addr.applied, !addr.editable)
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              if (addr.editable) {
                Button() { SymbolGlyph($r('sys.symbol.ellipsis_circle')).fontSize(20) }
                  .width(48).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
                  .accessibilityText(`${addr.address} 操作`)
                  .bindMenu(this.addrActions(addr), { systemMaterial: menuMaterial })
              }
            }
            .width('100%')
            .padding(DesignTokens.spacingSm)
            .borderRadius(10)
            .backgroundColor($r('sys.color.comp_background_tertiary'))
          }, (addr: NetworkAddressItem): string => addr.key)
        }
        .width('100%')
        .padding(DesignTokens.spacingMd)
        .borderRadius(HARMONY_RADIUS_MD)
        .backgroundColor($r('sys.color.comp_background_primary'))
        .alignItems(HorizontalAlign.Start)
      }, (iface: NetworkInterfaceItem): string => iface.name)
    }.width('100%')
  }

  @Builder
  private routesTab() {
    Column({ space: DesignTokens.spacingMd }) {
      Row({ space: DesignTokens.spacingSm }) {
        Button('新增路由').height(48).layoutWeight(1)
          .onClick((): void => { this.openAddRoute(''); })
        Button(`批量检测 (${this.selectedRouteKeys.length}/16)`)
          .height(48).layoutWeight(1)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .enabled(!this.busy && this.selectedRouteKeys.length > 0)
          .onClick((): void => { this.batchCheckSelectedRoutes(); })
      }.width('100%')

      ForEach(this.filteredRoutes(), (route: NetworkRouteItem): void => {
        Column({ space: DesignTokens.spacingXs }) {
          Row({ space: DesignTokens.spacingSm }) {
            Checkbox()
              .select(this.selectedRouteKeys.includes(route.key))
              .onChange((): void => { this.toggleRouteSelection(route.key); })
            Column({ space: 2 }) {
              Text(route.destination)
                .fontSize(DesignTokens.fontTitle)
                .fontFamily('monospace')
                .fontWeight(FontWeight.Medium)
                .copyOption(CopyOptions.InApp)
              Text(`${route.family} · ${route.gateway.length > 0 ? 'via ' + route.gateway : 'direct'} · ${route.iface} · metric ${route.metric}`)
                .fontSize(DesignTokens.fontCaption)
                .fontColor($r('sys.color.font_secondary'))
            }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            Button() { SymbolGlyph($r('sys.symbol.ellipsis_circle')).fontSize(20) }
              .width(48).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
              .accessibilityText(`${route.destination} 操作`)
              .bindMenu(this.routeActions(route), { systemMaterial: menuMaterial })
          }.width('100%')

          this.semanticBadges(route.editable, route.managed, route.applied, route.readOnly)

          if (route.nextHops.length > 0) {
            Text(route.nextHops.map((h: NetworkNextHop): string => `${h.gateway}/${h.iface}(w=${h.weight})`).join(' · '))
              .fontSize(DesignTokens.fontCaption)
              .fontColor($r('sys.color.font_secondary'))
          }
          if (route.reason.length > 0) {
            Text(route.reason)
              .fontSize(DesignTokens.fontCaption)
              .fontColor($r('sys.color.font_secondary'))
          }
          if (this.checkResults.has(route.key)) {
            this.routeCheckBadge(route.key)
          }
          Row({ space: DesignTokens.spacingSm }) {
            Button(this.checkingKeys.includes(route.key) ? '检测中...' : '可达性检测')
              .height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
              .enabled(!this.checkingKeys.includes(route.key))
              .onClick((): void => { this.checkSingleRoute(route); })
            if (route.editable && !route.readOnly) {
              Button('编辑').height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
                .onClick((): void => { this.openEditRoute(route); })
              Button('删除').height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
                .fontColor(destructiveActionColor(this.isDark()))
                .onClick((): void => { this.openDeleteRoute(route); })
            }
          }.width('100%')
        }
        .width('100%')
        .padding(DesignTokens.spacingMd)
        .borderRadius(HARMONY_RADIUS_MD)
        .backgroundColor($r('sys.color.comp_background_primary'))
        .alignItems(HorizontalAlign.Start)
      }, (route: NetworkRouteItem): string => route.key)
    }.width('100%')
  }

  @Builder
  private routeCheckBadge(routeKey: string) {
    Row({ space: DesignTokens.spacingSm }) {
      HarmonyStatusBadge({
        label: this.checkBadgeLabel(routeKey),
        tone: this.checkBadgeTone(routeKey),
      })
      Text(this.checkBadgeMessage(routeKey))
        .fontSize(DesignTokens.fontCaption)
        .fontColor($r('sys.color.font_secondary'))
        .layoutWeight(1)
    }.width('100%')
  }

  private sheetTitle(): string {
    if (this.sheetMode === 'add-address') return '新增 IP 地址';
    if (this.sheetMode === 'edit-address') return '修改 IP 地址';
    if (this.sheetMode === 'delete-address') return '确认删除 IP 地址';
    if (this.sheetMode === 'add-route') return '新增路由';
    if (this.sheetMode === 'edit-route') return '编辑路由';
    return '确认删除路由';
  }

  @Builder
  private networkSheet() {
    Scroll() {
      Column({ space: DesignTokens.spacingMd }) {
        Text(this.sheetTitle())
          .fontSize(DesignTokens.fontHeadline)
          .fontWeight(FontWeight.Medium)
          .width('100%')

        // 持久化 OS 提示
        Column({ space: 4 }) {
          Text(this.persistenceSupported
            ? `变更将写入 ${this.persistenceOs} 持久化网络配置，错误修改可能导致 SSH 断连。`
            : `当前环境（${this.persistenceOs.length > 0 ? this.persistenceOs : '未知'}）${this.persistenceReason.length > 0 ? this.persistenceReason : '不支持持久化，请谨慎变更'}。`)
            .fontSize(DesignTokens.fontCaption)
            .fontColor(destructiveActionColor(this.isDark()))
        }
        .width('100%')
        .padding(DesignTokens.spacingSm)
        .borderRadius(10)
        .backgroundColor($r('sys.color.comp_background_tertiary'))

        if (this.sheetMode === 'add-address' || this.sheetMode === 'edit-address') {
          Text('网卡接口').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary'))
          if (this.interfaces.length > 0 && this.sheetMode === 'add-address') {
            Select(this.interfaces.map((item: NetworkInterfaceItem): SelectOption => ({ value: item.name })))
              .value(this.addrIface)
              .height(48).width('100%')
              .onSelect((index: number): void => {
                this.addrIface = this.interfaces[index].name;
                this.confirmationTarget = this.addrIface;
              })
          } else {
            TextInput({ text: this.addrIface, placeholder: '例如 eth0' }).height(48)
              .enabled(this.sheetMode === 'add-address')
              .onChange((v: string): void => {
                this.addrIface = v;
                this.confirmationTarget = v.trim();
              })
          }
          Text('IP/CIDR 地址').fontSize(DesignTokens.fontCaption).fontColor($r('sys.color.font_secondary'))
          TextInput({ text: this.addrValue, placeholder: '例如 192.168.1.10/24' }).height(48)
            .onChange((v: string): void => { this.addrValue = v; })
        } else if (this.sheetMode === 'delete-address') {
          Text(`网卡：${this.addrIface}`).fontSize(DesignTokens.fontBody).width('100%')
          Text(`地址：${this.addrValue}`).fontSize(DesignTokens.fontMono).fontFamily('monospace').width('100%')
        } else if (this.sheetMode === 'add-route' || this.sheetMode === 'edit-route') {
          TextInput({ text: this.routeDest, placeholder: '目标网段（例如 10.0.0.0/8 或 default）' }).height(48)
            .onChange((v: string): void => { this.routeDest = v; })
          Select([{ value: 'ipv4' }, { value: 'ipv6' }])
            .selected(this.routeFamily === 'ipv6' ? 1 : 0)
            .value(this.routeFamily)
            .height(48).width('100%')
            .onSelect((index: number): void => { this.routeFamily = index === 1 ? 'ipv6' : 'ipv4'; })
          TextInput({ text: this.routeGateway, placeholder: '网关（可选）' }).height(48)
            .onChange((v: string): void => { this.routeGateway = v; })
          TextInput({ text: this.routeIface, placeholder: '网卡名称（例如 eth0）' }).height(48)
            .onChange((v: string): void => {
              this.routeIface = v;
              if (v.trim().length > 0) {
                this.confirmationTarget = v.trim();
              }
            })
          TextInput({ text: this.routeMetric, placeholder: 'Metric 权重' }).height(48).type(InputType.Number)
            .onChange((v: string): void => { this.routeMetric = v; })
          TextInput({ text: this.routeTable, placeholder: '路由表（可选）' }).height(48)
            .onChange((v: string): void => { this.routeTable = v; })
          TextInput({ text: this.routeScope, placeholder: 'Scope（可选）' }).height(48)
            .onChange((v: string): void => { this.routeScope = v; })
        } else if (this.sheetMode === 'delete-route' && this.pendingDeleteRoute !== null) {
          Text(`目标：${this.pendingDeleteRoute.destination}`).fontSize(DesignTokens.fontMono).fontFamily('monospace')
          Text(`网关：${this.pendingDeleteRoute.gateway.length > 0 ? this.pendingDeleteRoute.gateway : 'direct'} · 网卡：${this.pendingDeleteRoute.iface}`)
            .fontSize(DesignTokens.fontBody)
        }

        Text(`安全核对：请输入「${this.confirmationTarget}」确认`)
          .fontSize(DesignTokens.fontCaption)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
        TextInput({ text: this.confirmationInput, placeholder: this.confirmationTarget })
          .height(48)
          .onChange((v: string): void => { this.confirmationInput = v; })

        if (this.formError.length > 0) {
          Text(this.formError)
            .fontSize(DesignTokens.fontBody)
            .fontColor(destructiveActionColor(this.isDark()))
            .width('100%')
        }

        Button(this.busy ? '提交中...' : '确认执行变更')
          .height(48).width('100%')
          .enabled(!this.busy && this.confirmationInput.trim() === this.confirmationTarget)
          .onClick((): void => { this.submitSheet(); })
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
          Search({ value: this.searchQuery, placeholder: '搜索网卡、MAC、IP 或路由网段' })
            .height(48)
            .onChange((v: string): void => { this.searchQuery = v; })

          Row({ space: DesignTokens.spacingSm }) {
            ForEach(this.tabLabels, (label: string, index: number): void => {
              Button(label, {
                buttonStyle: this.activeTab === index ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.NORMAL,
              })
                .height(48).layoutWeight(1)
                .onClick((): void => { this.activeTab = index; })
            }, (label: string): string => label)
          }.width('100%')

          if (this.loading) {
            Column() { LoadingProgress().width(48).height(48) }
              .layoutWeight(1).width('100%').justifyContent(FlexAlign.Center)
          } else if (this.errorMessage.length > 0) {
            HarmonyHostFailure({ message: this.errorMessage, onRetry: (): void => { this.loadOverview(); } })
          } else {
            Scroll() {
              Column({ space: DesignTokens.spacingMd }) {
                this.persistenceBanner()
                this.summaryGrid()
                if (this.activeTab === 0) {
                  this.topologyTab()
                } else if (this.activeTab === 1) {
                  this.addressesTab()
                } else {
                  this.routesTab()
                }
              }.width('100%').padding({ bottom: DesignTokens.spacingXl })
            }.layoutWeight(1).width('100%')
          }
        }
        .width('100%')
        .height('100%')
        .padding(DesignTokens.spacingLg)
      }
      .title('主机网络拓扑', moduleTitleOptions)
      .titleMode(NavigationTitleMode.Mini)
      .menus(this.rootMenus())
      .mode(NavigationMode.Stack)
      .backgroundColor($r('sys.color.background_secondary'))
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .bindSheet($$this.sheetOpen, this.networkSheet, {
      height: SheetSize.LARGE,
      showClose: true,
      dragBar: true,
      systemMaterial: sheetMaterial,
    })
  }
}
