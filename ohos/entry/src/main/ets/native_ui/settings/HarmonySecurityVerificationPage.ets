import { LengthMetrics, SymbolGlyphModifier } from '@kit.ArkUI';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge, formatHarmonyError } from '../HarmonyNativeBridge';
import { handleActivationKey } from '../HarmonyInteractionUtils';
import {
  HARMONY_RADIUS_MD,
  HARMONY_RADIUS_SM,
  HarmonyStatusBadge,
  destructiveActionColor,
  resolveHarmonyDarkMode,
  semanticToneTextColor,
} from '../HarmonyThemeHelpers';

interface HarmonyPasskeyItem {
  id: string;
  name: string;
  createdAt: string;
  lastUsedAt: string;
}

function readSecString(map: Map<string, Object | null>, key: string): string {
  const value = map.get(key);
  if (value === null || value === undefined) {
    return '';
  }
  return `${value}`;
}

function readSecBool(map: Map<string, Object | null>, key: string): boolean {
  return map.get(key) === true;
}

function readPasskeyItems(value: Object | null | undefined): HarmonyPasskeyItem[] {
  if (!Array.isArray(value)) {
    return [];
  }
  const raw = value as Object[];
  const items: HarmonyPasskeyItem[] = [];
  for (let i = 0; i < raw.length; i++) {
    const entry = raw[i];
    if (entry instanceof Map) {
      const itemMap = entry as Map<string, Object | null>;
      items.push({
        id: readSecString(itemMap, 'id'),
        name: readSecString(itemMap, 'name'),
        createdAt: readSecString(itemMap, 'createdAt'),
        lastUsedAt: readSecString(itemMap, 'lastUsedAt'),
      });
    }
  }
  return items;
}

@Component
export struct HarmonySecurityVerificationPage {
  @Prop inTab: boolean = false;
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private isLoading: boolean = true;
  @State private isOpening: boolean = false;
  @State private loadError: string = '';
  @State private serverUrl: string = '';
  @State private securityEntrance: string | null = null;
  @State private mfaLoaded: boolean = false;
  @State private mfaSuccess: boolean = false;
  @State private mfaRequiresLogin: boolean = false;
  @State private mfaEnabled: boolean | null = null;
  @State private mfaInterval: string = '';
  @State private mfaUserName: string = '';
  @State private mfaError: string = '';
  @State private passkeyLoaded: boolean = false;
  @State private passkeyStateReady: boolean = false;
  @State private passkeyBusy: boolean = false;
  @State private passkeyError: string = '';
  @State private isHttps: boolean = false;
  @State private isTrustedHttps: boolean = false;
  @State private sessionSupported: boolean = false;
  @State private passkeySupported: boolean = false;
  @State private passkeyLoginAvailable: boolean = false;
  @State private canRegisterPasskey: boolean = false;
  @State private availabilityReason: string = '';
  @State private needsCaptcha: boolean = false;
  @State private captchaId: string = '';
  @State private captchaImage: string = '';
  @State private sessionActive: boolean = false;
  @State private mfaRequired: boolean = false;
  @State private mfaPendingSessionId: string = '';
  @State private sessionUserName: string = '';
  @State private passkeysSupported: boolean = true;
  @State private passkeyLoadError: string = '';
  @State private passkeys: HarmonyPasskeyItem[] = [];
  @State private confirmUntrusted: boolean = false;
  @State private panelUsername: string = '';
  @State private panelPassword: string = '';
  @State private entranceCodeInput: string = '';
  @State private captchaCode: string = '';
  @State private mfaCodeInput: string = '';
  @State private newPasskeyName: string = '';
  private entranceEdited: boolean = false;
  private readonly bridge: HarmonyNativeBridge = HarmonyNativeBridge.instance;

  private text(key: string): string { return this.bridge.text(key); }

  private isDarkMode(): boolean {
    return resolveHarmonyDarkMode(this.themeMode, this.getUIContext());
  }

  private async refreshMfaStatus(): Promise<void> {
    try {
      const mfa = await this.bridge.invoke<Map<string, Object | null>>('getMfaStatus');
      this.mfaSuccess = mfa.get('success') === true;
      this.mfaRequiresLogin = mfa.get('requiresSessionLogin') === true;
      const rawEnabled = mfa.get('mfaEnabled');
      this.mfaEnabled = typeof rawEnabled === 'boolean' ? rawEnabled : null;
      this.mfaInterval = readSecString(mfa, 'mfaInterval');
      this.mfaUserName = readSecString(mfa, 'userName');
      this.mfaError = readSecString(mfa, 'error');
      this.mfaLoaded = true;
    } catch (mfaErr) {
      this.mfaSuccess = false;
      this.mfaError = formatHarmonyError(mfaErr);
      this.mfaLoaded = true;
    }
  }

  private applyPasskeyState(state: Map<string, Object | null>): void {
    this.passkeyLoaded = true;
    this.passkeyStateReady = true;
    this.passkeyError = '';
    this.isHttps = readSecBool(state, 'isHttps');
    this.isTrustedHttps = readSecBool(state, 'isTrustedHttps');
    this.sessionSupported = readSecBool(state, 'sessionSupported');
    this.passkeySupported = readSecBool(state, 'passkeySupported');
    this.passkeyLoginAvailable = readSecBool(state, 'passkeyLoginAvailable');
    this.canRegisterPasskey = readSecBool(state, 'canRegisterPasskey');
    this.availabilityReason = readSecString(state, 'availabilityReason');
    this.needsCaptcha = readSecBool(state, 'needsCaptcha');
    this.captchaId = readSecString(state, 'captchaId');
    this.captchaImage = readSecString(state, 'captchaImage');
    this.sessionActive = readSecBool(state, 'sessionActive');
    this.mfaRequired = readSecBool(state, 'mfaRequired');
    this.mfaPendingSessionId = readSecString(state, 'mfaPendingSessionId');
    this.sessionUserName = readSecString(state, 'userName');
    const rawPasskeysSupported = state.get('passkeysSupported');
    this.passkeysSupported = rawPasskeysSupported === undefined || rawPasskeysSupported === null
      ? true
      : rawPasskeysSupported === true;
    this.passkeyLoadError = readSecString(state, 'passkeyLoadError');
    this.passkeys = readPasskeyItems(state.get('passkeys'));

    const stateEntrance = readSecString(state, 'securityEntrance');
    if (!this.entranceEdited && this.entranceCodeInput.length === 0 && stateEntrance.length > 0) {
      this.entranceCodeInput = stateEntrance;
    }

    if (this.isTrustedHttps) {
      this.confirmUntrusted = false;
    }

    if (this.sessionActive) {
      const rawMfaEnabled = state.get('mfaEnabled');
      if (typeof rawMfaEnabled === 'boolean') {
        this.mfaSuccess = true;
        this.mfaRequiresLogin = false;
        this.mfaEnabled = rawMfaEnabled;
        this.mfaInterval = readSecString(state, 'mfaInterval');
        this.mfaUserName = this.sessionUserName;
        this.mfaError = '';
        this.mfaLoaded = true;
      }
    }
  }

  private async loadPasskeyState(): Promise<void> {
    try {
      const args = new Map<string, Object | null>();
      const state = await this.bridge.invoke<Map<string, Object | null>>('getNativePasskeyState', args);
      this.applyPasskeyState(state);
    } catch (passkeyErr) {
      this.passkeyError = formatHarmonyError(passkeyErr);
      this.passkeyLoaded = true;
    }
  }

  private async load(): Promise<void> {
    this.isLoading = true;
    this.loadError = '';
    this.mfaLoaded = false;
    this.mfaSuccess = false;
    this.mfaRequiresLogin = false;
    this.mfaEnabled = null;
    this.mfaInterval = '';
    this.mfaUserName = '';
    this.mfaError = '';
    this.passkeyLoaded = false;
    this.passkeyStateReady = false;
    this.passkeyError = '';
    const previousServerUrl = this.serverUrl;
    try {
      const result = await this.bridge.invoke<Map<string, Object | null>>('getHarmonyPanelEntrance');
      this.serverUrl = readSecString(result, 'serverUrl');
      const rawEntrance = readSecString(result, 'securityEntrance');
      this.securityEntrance = rawEntrance.length > 0 ? rawEntrance : null;
      if (previousServerUrl.length > 0 && previousServerUrl !== this.serverUrl) {
        this.entranceCodeInput = '';
        this.entranceEdited = false;
        this.confirmUntrusted = false;
        this.panelPassword = '';
        this.captchaCode = '';
        this.mfaCodeInput = '';
        this.newPasskeyName = '';
      }
      if (!this.entranceEdited && this.entranceCodeInput.length === 0 &&
        this.securityEntrance !== null && this.securityEntrance.length > 0) {
        this.entranceCodeInput = this.securityEntrance;
      }
      await this.refreshMfaStatus();
      await this.loadPasskeyState();
    } catch (error) {
      this.loadError = formatHarmonyError(error);
    } finally {
      this.isLoading = false;
    }
  }

  private async openEntrance(): Promise<void> {
    this.isOpening = true;
    try {
      const args = new Map<string, Object | null>();
      args.set('serverUrl', this.serverUrl);
      args.set('securityEntrance', this.securityEntrance);
      await this.bridge.invoke<Object | null>('openHarmonyPanelEntrance', args);
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({
        message: `${this.text('aboutLinkOpenFailed')} ${formatHarmonyError(error).slice(0, 96)}`,
      });
    } finally {
      this.isOpening = false;
    }
  }

  private async refreshCaptcha(): Promise<void> {
    if (this.passkeyBusy) {
      return;
    }
    this.passkeyBusy = true;
    this.passkeyError = '';
    try {
      const args = new Map<string, Object | null>();
      const state = await this.bridge.invoke<Map<string, Object | null>>('refreshNativePanelCaptcha', args);
      this.captchaCode = '';
      this.applyPasskeyState(state);
    } catch (error) {
      this.passkeyError = formatHarmonyError(error);
    } finally {
      this.passkeyBusy = false;
    }
  }

  private async signInWithPasskey(): Promise<void> {
    if (this.passkeyBusy) {
      return;
    }
    this.passkeyBusy = true;
    this.passkeyError = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('confirmUntrusted', this.confirmUntrusted);
      const trimmedEntrance = this.entranceCodeInput.trim();
      if (trimmedEntrance.length > 0) {
        args.set('entranceCode', trimmedEntrance);
      }
      const state = await this.bridge.invoke<Map<string, Object | null>>('signInNativeWithPasskey', args);
      this.applyPasskeyState(state);
      if (this.sessionActive) {
        this.getUIContext().getPromptAction().showToast({ message: '通行密钥登录成功' });
      }
    } catch (error) {
      this.passkeyError = formatHarmonyError(error);
    } finally {
      this.passkeyBusy = false;
    }
  }

  private async signInWithPassword(): Promise<void> {
    if (this.passkeyBusy) {
      return;
    }
    this.passkeyBusy = true;
    this.passkeyError = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('username', this.panelUsername.trim());
      args.set('password', this.panelPassword);
      args.set('confirmUntrusted', this.confirmUntrusted);
      const trimmedCaptcha = this.captchaCode.trim();
      if (this.needsCaptcha || trimmedCaptcha.length > 0) {
        args.set('captcha', trimmedCaptcha);
      }
      if (this.captchaId.length > 0) {
        args.set('captchaId', this.captchaId);
      }
      const trimmedEntrance = this.entranceCodeInput.trim();
      if (trimmedEntrance.length > 0) {
        args.set('entranceCode', trimmedEntrance);
      }
      const state = await this.bridge.invoke<Map<string, Object | null>>('signInNativePanelPassword', args);
      this.panelPassword = '';
      this.captchaCode = '';
      if (readSecBool(state, 'mfaRequired')) {
        this.mfaCodeInput = '';
      }
      this.applyPasskeyState(state);
      if (this.sessionActive) {
        this.getUIContext().getPromptAction().showToast({ message: '面板会话登录成功' });
      }
    } catch (error) {
      this.captchaCode = '';
      const message = formatHarmonyError(error);
      await this.loadPasskeyState();
      this.passkeyError = message;
    } finally {
      this.passkeyBusy = false;
    }
  }

  private async verifyPanelMfa(): Promise<void> {
    if (this.passkeyBusy) {
      return;
    }
    this.passkeyBusy = true;
    this.passkeyError = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('code', this.mfaCodeInput.trim());
      if (this.mfaPendingSessionId.length > 0) {
        args.set('sessionId', this.mfaPendingSessionId);
      }
      const trimmedEntrance = this.entranceCodeInput.trim();
      if (trimmedEntrance.length > 0) {
        args.set('entranceCode', trimmedEntrance);
      }
      const state = await this.bridge.invoke<Map<string, Object | null>>('verifyNativePanelMfa', args);
      this.mfaCodeInput = '';
      this.applyPasskeyState(state);
      if (this.sessionActive) {
        this.getUIContext().getPromptAction().showToast({ message: 'MFA 验证通过' });
      }
    } catch (error) {
      this.passkeyError = formatHarmonyError(error);
    } finally {
      this.passkeyBusy = false;
    }
  }

  private cancelMfaStep(): void {
    this.mfaCodeInput = '';
    this.signOutSession();
  }

  private async registerPasskey(): Promise<void> {
    if (this.passkeyBusy) {
      return;
    }
    const trimmedName = this.newPasskeyName.trim();
    if (trimmedName.length === 0) {
      return;
    }
    this.passkeyBusy = true;
    this.passkeyError = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('name', trimmedName);
      const state = await this.bridge.invoke<Map<string, Object | null>>('registerNativePasskey', args);
      this.newPasskeyName = '';
      this.applyPasskeyState(state);
      this.getUIContext().getPromptAction().showToast({ message: '通行密钥注册成功' });
    } catch (error) {
      this.passkeyError = formatHarmonyError(error);
    } finally {
      this.passkeyBusy = false;
    }
  }

  private confirmDeletePasskey(item: HarmonyPasskeyItem): void {
    const displayName = item.name.length > 0 ? item.name : 'Passkey';
    this.getUIContext().showAlertDialog({
      title: '删除通行密钥',
      message: `确认删除通行密钥“${displayName}”吗？此操作不可撤销。`,
      primaryButton: { value: this.text('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: this.text('commonDelete'),
        fontColor: destructiveActionColor(this.isDarkMode()),
        action: (): void => { this.deletePasskey(item.id); },
      },
    });
  }

  private async deletePasskey(id: string): Promise<void> {
    if (this.passkeyBusy || id.length === 0) {
      return;
    }
    this.passkeyBusy = true;
    this.passkeyError = '';
    try {
      const args = new Map<string, Object | null>();
      args.set('id', id);
      const state = await this.bridge.invoke<Map<string, Object | null>>('deleteNativePasskey', args);
      this.applyPasskeyState(state);
      this.getUIContext().getPromptAction().showToast({ message: '通行密钥已删除' });
    } catch (error) {
      this.passkeyError = formatHarmonyError(error);
    } finally {
      this.passkeyBusy = false;
    }
  }

  private async signOutSession(): Promise<void> {
    if (this.passkeyBusy) {
      return;
    }
    this.passkeyBusy = true;
    this.passkeyError = '';
    try {
      const args = new Map<string, Object | null>();
      const state = await this.bridge.invoke<Map<string, Object | null>>('signOutNativePanelSession', args);
      this.panelPassword = '';
      this.mfaCodeInput = '';
      this.captchaCode = '';
      this.newPasskeyName = '';
      this.applyPasskeyState(state);
      await this.refreshMfaStatus();
      this.getUIContext().getPromptAction().showToast({ message: '已退出面板会话' });
    } catch (error) {
      const message = formatHarmonyError(error);
      this.panelPassword = '';
      this.mfaCodeInput = '';
      this.captchaCode = '';
      this.newPasskeyName = '';
      await this.loadPasskeyState();
      await this.refreshMfaStatus();
      this.passkeyError = message;
    } finally {
      this.passkeyBusy = false;
    }
  }

  private canSubmitPasswordLogin(): boolean {
    if (!this.sessionSupported || this.passkeyBusy) {
      return false;
    }
    if (!this.isTrustedHttps && !this.confirmUntrusted) {
      return false;
    }
    if (this.panelUsername.trim().length === 0 || this.panelPassword.length === 0) {
      return false;
    }
    if (this.needsCaptcha && this.captchaCode.trim().length === 0) {
      return false;
    }
    return true;
  }

  private mfaTone(): string {
    if (!this.mfaLoaded) return 'neutral';
    if (!this.mfaSuccess) return 'negative';
    if (this.mfaRequiresLogin) return 'info';
    if (this.mfaEnabled === true) return 'positive';
    if (this.mfaEnabled === false) return 'warning';
    return 'neutral';
  }

  private mfaBadgeLabel(): string {
    if (!this.mfaLoaded) return '读取中';
    if (!this.mfaSuccess) return '查询失败';
    if (this.mfaRequiresLogin) return '需会话登录';
    if (this.mfaEnabled === true) return '已启用 MFA';
    if (this.mfaEnabled === false) return '未启用 MFA';
    return '状态未知';
  }

  private passkeyTone(): string {
    if (!this.passkeyLoaded) return 'neutral';
    if (this.sessionActive || this.passkeyLoginAvailable) return 'positive';
    if (!this.passkeyStateReady || !this.sessionSupported || !this.isHttps ||
      !this.passkeySupported || this.availabilityReason.length > 0) {
      return 'warning';
    }
    return 'neutral';
  }

  private passkeyBadgeLabel(): string {
    if (!this.passkeyLoaded) return '读取中';
    if (!this.passkeyStateReady && this.passkeyError.length > 0) return '读取失败';
    if (this.sessionActive) return '会话已登录';
    if (this.mfaRequired) return '等待 MFA 验证';
    if (this.passkeyLoginAvailable) return '可用通行密钥';
    if (!this.sessionSupported) return '暂不支持会话';
    if (!this.isHttps) return '需 HTTPS 连接';
    if (!this.passkeySupported) return '未启用通行密钥';
    return '未登录';
  }

  private menus(): NavigationMenuItem[] {
    return [{
      value: this.text('commonRefresh'),
      symbolIcon: new SymbolGlyphModifier($r('sys.symbol.arrow_clockwise')),
      action: (): void => { this.load(); },
      isEnabled: !this.isLoading && !this.passkeyBusy,
    }];
  }

  @Builder
  private mfaInfoRow(label: string, content: string) {
    Row({ space: DesignTokens.spacingMd }) {
      Text(label)
        .fontSize(DesignTokens.fontBody)
        .fontColor($r('sys.color.font_secondary'))
      Text(content.length > 0 ? content : '—')
        .fontSize(DesignTokens.fontBody)
        .fontColor($r('sys.color.font_primary'))
        .textAlign(TextAlign.End)
        .layoutWeight(1)
    }
    .width('100%')
    .constraintSize({ minHeight: 36 })
  }

  @Builder
  private passkeyItemRow(item: HarmonyPasskeyItem) {
    Row({ space: DesignTokens.spacingMd }) {
      Column({ space: 2 }) {
        Text(item.name.length > 0 ? item.name : 'Passkey')
          .fontSize(DesignTokens.fontTitle)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (item.createdAt.length > 0) {
          Text(`创建时间：${item.createdAt}`)
            .fontSize(DesignTokens.fontCaption)
            .fontColor($r('sys.color.font_secondary'))
        }
        if (item.lastUsedAt.length > 0) {
          Text(`最近使用：${item.lastUsedAt}`)
            .fontSize(DesignTokens.fontCaption)
            .fontColor($r('sys.color.font_secondary'))
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Button(this.text('commonDelete'))
        .height(48)
        .constraintSize({ minWidth: 48 })
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .fontColor(destructiveActionColor(this.isDarkMode()))
        .enabled(!this.passkeyBusy && item.id.length > 0)
        .accessibilityText(`删除通行密钥 ${item.name.length > 0 ? item.name : 'Passkey'}`)
        .onClick((): void => { this.confirmDeletePasskey(item); })
    }
    .width('100%')
    .constraintSize({ minHeight: 56 })
    .padding({
      left: DesignTokens.spacingMd,
      right: DesignTokens.spacingSm,
      top: DesignTokens.spacingSm,
      bottom: DesignTokens.spacingSm,
    })
    .backgroundColor($r('sys.color.comp_background_tertiary'))
    .borderRadius(HARMONY_RADIUS_SM)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  private passkeySignedOutSection() {
    Column({ space: DesignTokens.spacingMd }) {
      if (this.passkeyStateReady && !this.isTrustedHttps) {
        Row({ space: DesignTokens.spacingMd }) {
          Checkbox({ name: 'confirmUntrustedTransport' })
            .select(this.confirmUntrusted)
            .enabled(!this.passkeyBusy)
            .responseRegion({ x: -12, y: -12, width: 48, height: 48 })
            .accessibilityText('确认非受信任连接传输风险')
            .onChange((checked: boolean): void => { this.confirmUntrusted = checked; })
          Text('确认当前 HTTP 或未验证 TLS 证书连接的传输风险')
            .fontSize(DesignTokens.fontBody)
            .fontColor($r('sys.color.font_primary'))
            .layoutWeight(1)
            .accessibilityLevel('no')
            .onClick((): void => {
              if (!this.passkeyBusy) {
                this.confirmUntrusted = !this.confirmUntrusted;
              }
            })
        }
        .width('100%')
        .constraintSize({ minHeight: 48 })
        .alignItems(VerticalAlign.Center)
      }

      if (this.passkeyLoginAvailable) {
        Button('使用通行密钥登录')
          .width('100%')
          .height(48)
          .buttonStyle(ButtonStyleMode.EMPHASIZED)
          .enabled(!this.passkeyBusy && (this.isTrustedHttps || this.confirmUntrusted))
          .onClick((): void => { this.signInWithPasskey(); })

        Divider().color($r('sys.color.comp_divider'))
      }

      if (this.mfaRequired) {
        Text('请输入 6 位 MFA 验证码完成面板会话登录')
          .fontSize(DesignTokens.fontBody)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')

        TextInput({ text: this.mfaCodeInput, placeholder: '请输入 6 位 MFA 验证码' })
          .type(InputType.Number)
          .maxLength(6)
          .height(48)
          .width('100%')
          .enabled(!this.passkeyBusy)
          .accessibilityText('MFA 验证码')
          .onChange((value: string): void => { this.mfaCodeInput = value; })

        Button('验证 MFA')
          .width('100%')
          .height(48)
          .buttonStyle(ButtonStyleMode.EMPHASIZED)
          .enabled(!this.passkeyBusy && this.mfaCodeInput.trim().length >= 6)
          .onClick((): void => { this.verifyPanelMfa(); })

        Button('返回密码登录')
          .width('100%')
          .height(48)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .enabled(!this.passkeyBusy)
          .onClick((): void => { this.cancelMfaStep(); })
      } else {
        Text('面板密码会话登录')
          .fontSize(DesignTokens.fontBody)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .width('100%')

        TextInput({ text: this.panelUsername, placeholder: '面板用户名' })
          .height(48)
          .width('100%')
          .enabled(this.sessionSupported && !this.passkeyBusy)
          .accessibilityText('面板用户名')
          .onChange((value: string): void => { this.panelUsername = value; })

        TextInput({ text: this.panelPassword, placeholder: '面板密码' })
          .type(InputType.Password)
          .height(48)
          .width('100%')
          .enabled(this.sessionSupported && !this.passkeyBusy)
          .accessibilityText('面板密码')
          .onChange((value: string): void => { this.panelPassword = value; })

        TextInput({ text: this.entranceCodeInput, placeholder: '安全入口（选填）' })
          .height(48)
          .width('100%')
          .enabled(this.sessionSupported && !this.passkeyBusy)
          .accessibilityText('安全入口')
          .onChange((value: string): void => {
            this.entranceEdited = true;
            this.entranceCodeInput = value;
          })

        if (this.needsCaptcha) {
          Row({ space: DesignTokens.spacingMd }) {
            if (this.captchaImage.startsWith('data:image')) {
              Image(this.captchaImage)
                .width(140)
                .height(48)
                .objectFit(ImageFit.Contain)
                .borderRadius(HARMONY_RADIUS_SM)
                .backgroundColor($r('sys.color.comp_background_tertiary'))
                .accessibilityText('图形验证码')
            }
            Button('刷新验证码')
              .height(48)
              .buttonStyle(ButtonStyleMode.NORMAL)
              .enabled(!this.passkeyBusy)
              .onClick((): void => { this.refreshCaptcha(); })
          }
          .width('100%')
          .constraintSize({ minHeight: 48 })
          .alignItems(VerticalAlign.Center)

          TextInput({ text: this.captchaCode, placeholder: '请输入图形验证码' })
            .height(48)
            .width('100%')
            .enabled(this.sessionSupported && !this.passkeyBusy)
            .accessibilityText('图形验证码')
            .onChange((value: string): void => { this.captchaCode = value; })
        }

        Button('面板会话登录')
          .width('100%')
          .height(48)
          .buttonStyle(this.passkeyLoginAvailable ? ButtonStyleMode.NORMAL : ButtonStyleMode.EMPHASIZED)
          .enabled(this.canSubmitPasswordLogin())
          .onClick((): void => { this.signInWithPassword(); })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private passkeySignedInSection() {
    Column({ space: DesignTokens.spacingMd }) {
      Row({ space: DesignTokens.spacingMd }) {
        Column({ space: 2 }) {
          Text('当前会话用户')
            .fontSize(DesignTokens.fontCaption)
            .fontColor($r('sys.color.font_secondary'))
          Text(this.sessionUserName.length > 0 ? this.sessionUserName : '—')
            .fontSize(DesignTokens.fontTitle)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Button('退出会话')
          .height(48)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .enabled(!this.passkeyBusy)
          .onClick((): void => { this.signOutSession(); })
      }
      .width('100%')
      .constraintSize({ minHeight: 48 })
      .alignItems(VerticalAlign.Center)

      Divider().color($r('sys.color.comp_divider'))

      Text('已注册通行密钥')
        .fontSize(DesignTokens.fontBody)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
        .width('100%')

      if (!this.passkeysSupported) {
        Text('当前面板版本暂未提供 Passkey 管理接口')
          .fontSize(DesignTokens.fontBody)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
      } else {
        if (this.passkeyLoadError.length > 0) {
          Row({ space: DesignTokens.spacingMd }) {
            Text(this.passkeyLoadError)
              .fontSize(DesignTokens.fontCaption)
              .fontColor(semanticToneTextColor('negative', this.isDarkMode()))
              .copyOption(CopyOptions.LocalDevice)
              .layoutWeight(1)
            Button(this.text('commonRetry'))
              .height(48)
              .constraintSize({ minWidth: 48 })
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .enabled(!this.passkeyBusy)
              .onClick((): void => { this.loadPasskeyState(); })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }

        if (this.passkeys.length === 0 && this.passkeyLoadError.length === 0) {
          Text('暂无已注册通行密钥')
            .fontSize(DesignTokens.fontBody)
            .fontColor($r('sys.color.font_secondary'))
            .width('100%')
        } else if (this.passkeys.length > 0) {
          Column({ space: DesignTokens.spacingSm }) {
            ForEach(
              this.passkeys,
              (item: HarmonyPasskeyItem): void => {
                this.passkeyItemRow(item)
              },
              (item: HarmonyPasskeyItem, index: number): string =>
                item.id.length > 0 ? `${item.id}-${item.name}-${item.lastUsedAt}` : `${item.name}-${index}`,
            )
          }
          .width('100%')
        }
      }

      if (this.canRegisterPasskey) {
        Divider().color($r('sys.color.comp_divider'))

        TextInput({ text: this.newPasskeyName, placeholder: '输入新通行密钥名称' })
          .height(48)
          .width('100%')
          .enabled(!this.passkeyBusy)
          .accessibilityText('新通行密钥名称')
          .onChange((value: string): void => { this.newPasskeyName = value; })

        Button('注册新通行密钥')
          .width('100%')
          .height(48)
          .buttonStyle(ButtonStyleMode.EMPHASIZED)
          .enabled(!this.passkeyBusy && this.newPasskeyName.trim().length > 0)
          .onClick((): void => { this.registerPasskey(); })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private passkeyCard() {
    ListItem() {
      Column({ space: DesignTokens.spacingMd }) {
        Row({ space: DesignTokens.spacingMd }) {
          SymbolGlyph($r('sys.symbol.key_shield'))
            .fontSize(24)
            .fontColor([$r('sys.color.icon_primary')])
            .accessibilityLevel('no')
          Column({ space: 2 }) {
            Text('通行密钥（Passkey）与面板会话')
              .fontSize(DesignTokens.fontTitle)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))
            HarmonyStatusBadge({ label: this.passkeyBadgeLabel(), tone: this.passkeyTone() })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          if (this.passkeyBusy) {
            LoadingProgress().width(20).height(20)
          }
        }
        .width('100%')

        if (this.availabilityReason.length > 0) {
          Text(this.availabilityReason)
            .fontSize(DesignTokens.fontBody)
            .fontColor($r('sys.color.font_secondary'))
            .width('100%')
        }

        Divider().color($r('sys.color.comp_divider'))

        if (this.sessionActive) {
          this.passkeySignedInSection()
        } else {
          this.passkeySignedOutSection()
        }

        if (this.passkeyError.length > 0) {
          Text(this.passkeyError)
            .fontSize(DesignTokens.fontCaption)
            .fontColor(semanticToneTextColor('negative', this.isDarkMode()))
            .copyOption(CopyOptions.LocalDevice)
            .width('100%')
        }
      }
      .width('100%')
      .padding(DesignTokens.spacingLg)
      .backgroundColor($r('sys.color.comp_background_primary'))
      .borderRadius(HARMONY_RADIUS_MD)
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  private content() {
      if (this.isLoading) {
        Column() { LoadingProgress().width(48).height(48) }
          .width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else if (this.loadError.length > 0) {
        Column({ space: 16 }) {
          Text(this.loadError).fontSize(16).fontColor($r('sys.color.font_primary'))
          Button(this.text('commonRetry')).height(48).onClick((): void => { this.load(); })
        }.padding(24).width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else {
        List({ space: 16 }) {
          ListItem() {
            Column({ space: DesignTokens.spacingMd }) {
              Row({ space: DesignTokens.spacingMd }) {
                SymbolGlyph($r('sys.symbol.key_shield'))
                  .fontSize(24)
                  .fontColor([$r('sys.color.icon_primary')])
                  .accessibilityLevel('no')
                Column({ space: 2 }) {
                  Text('MFA 多因素认证状态')
                    .fontSize(DesignTokens.fontTitle)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('sys.color.font_primary'))
                  HarmonyStatusBadge({ label: this.mfaBadgeLabel(), tone: this.mfaTone() })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')

              if (this.mfaSuccess && !this.mfaRequiresLogin) {
                Divider().color($r('sys.color.comp_divider'))
                this.mfaInfoRow('当前账户', this.mfaUserName)
                this.mfaInfoRow('验证周期', this.mfaInterval.length > 0 ? `${this.mfaInterval} 秒` : '—')
              } else if (this.mfaRequiresLogin) {
                Text('当前服务器需先在网页安全入口登录会话后才可读取 MFA 状态。')
                  .fontSize(DesignTokens.fontBody)
                  .fontColor($r('sys.color.font_secondary'))
                  .width('100%')
              }

              if (this.mfaError.length > 0) {
                Text(this.mfaError)
                  .fontSize(DesignTokens.fontCaption)
                  .fontColor(semanticToneTextColor('negative', this.isDarkMode()))
                  .copyOption(CopyOptions.LocalDevice)
                  .width('100%')
              }
            }
            .width('100%')
            .padding(DesignTokens.spacingLg)
            .backgroundColor($r('sys.color.comp_background_primary'))
            .borderRadius(HARMONY_RADIUS_MD)
            .alignItems(HorizontalAlign.Start)
          }

          this.passkeyCard()

          ListItemGroup() {
            ListItem() {
              Row({ space: 12 }) {
                SymbolGlyph($r('sys.symbol.person'))
                  .fontSize(24).fontColor([$r('sys.color.icon_primary')])
                Column({ space: 4 }) {
                  Text(this.text('settingsPanelAccountSecurity')).fontSize(16)
                    .fontColor($r('sys.color.font_primary'))
                  Text(this.text('settingsPanelAccountSecurityDescription')).fontSize(14)
                    .fontColor($r('sys.color.font_secondary')).maxLines(3)
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                SymbolGlyph($r('sys.symbol.link'))
                  .fontSize(18).fontColor([$r('sys.color.icon_secondary')])
              }.width('100%').padding(16).constraintSize({ minHeight: 72 })
            }.backgroundColor($r('sys.color.comp_background_primary'))
              .enabled(!this.isOpening)
              .accessibilityText(this.text('settingsPanelAccountSecurity'))
              .onClick((): void => { this.openEntrance(); })
              .onKeyEvent((event?: KeyEvent): boolean => handleActivationKey(
                event,
                (): void => { this.openEntrance(); },
              ))
              .focusable(true)
              .focusOnTouch(true)
              .focusBox({ margin: LengthMetrics.vp(2) })
              .hoverEffect(HoverEffect.Highlight)
          }.borderRadius(HARMONY_RADIUS_MD).clip(true)
        }.width('100%').height('100%').padding({ left: 16, right: 16, top: 16, bottom: 24 })
      }
  }

  build() {
    if (this.inTab) {
      Navigation() { this.content() }
        .title(this.text('securityPageTitle'), { barStyle: BarStyle.STANDARD })
        .titleMode(NavigationTitleMode.Mini).hideBackButton(true)
        .menus(this.menus())
        .mode(NavigationMode.Stack).width('100%').height('100%')
        .backgroundColor($r('sys.color.background_secondary'))
        .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.BOTTOM])
    } else {
      NavDestination() { this.content() }
        .title(this.text('securityPageTitle'), { barStyle: BarStyle.STANDARD })
        .menus(this.menus())
        .backgroundColor($r('sys.color.background_secondary'))
        .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.BOTTOM])
    }
  }

  aboutToAppear(): void { this.load(); }
}
