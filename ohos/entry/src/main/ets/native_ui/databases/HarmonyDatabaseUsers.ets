import { LengthMetrics } from '@kit.ArkUI';
import { DesignTokens } from '../../theme/DesignTokens';
import { HarmonyNativeBridge, menuMaterial, sheetMaterial } from '../HarmonyNativeBridge';
import { HARMONY_RADIUS_MD, HarmonyStatusBadge, destructiveActionColor, resolveHarmonyDarkMode } from '../HarmonyThemeHelpers';
import { HarmonyDatabaseItem, harmonyDatabaseText } from './HarmonyDatabaseModels';

interface PgUserRecord {
  username: string;
  password: string;
  description: string;
  superUser: boolean;
  isProtected: boolean;
  databases: string[];
}

function dbStr(record: Map<string, Object | null>, key: string): string {
  const value = record.get(key);
  return value === null || value === undefined ? '' : `${value}`;
}

function dbBool(record: Map<string, Object | null>, key: string): boolean {
  return record.get(key) === true;
}

function dbStrList(value: Object | null | undefined): string[] {
  if (Array.isArray(value)) {
    const out: string[] = [];
    const raw = value as Object[];
    for (let i = 0; i < raw.length; i++) {
      out.push(`${raw[i]}`);
    }
    return out;
  }
  return [];
}

@Component
export struct HarmonyDatabaseUsers {
  @Prop itemData: Map<string, Object | null> = new Map<string, Object | null>();
  @StorageLink('harmonyThemeMode') private themeMode: string = 'system';
  @State private users: Map<string, Object | null>[] = [];
  @State private pgUsers: PgUserRecord[] = [];
  @State private grants: Map<string, Object | null>[] = [];
  @State private isLoading: boolean = true;
  @State private isSaving: boolean = false;
  @State private errorMessage: string = '';
  @State private formMode: string = '';
  @State private username: string = '';
  @State private userHost: string = '%';
  @State private newHost: string = '';
  @State private userDescription: string = '';
  @State private passwordValue: string = '';
  @State private grantDatabase: string = '';
  @State private superUser: boolean = false;
  @State private mongodbPermission: string = '';
  @State private pgSheetOpen: boolean = false;
  @State private pgSheetMode: string = '';
  @State private pgSheetError: string = '';
  @State private pgTargetUsername: string = '';
  @State private pgPassword: string = '';
  @State private pgDescription: string = '';
  @State private pgSuperUser: boolean = false;
  @State private pgGrantDbName: string = '';
  @State private pgPasswordCheckResult: string = '';
  private readonly mongodbPermissions: string[] = ['dbOwner', 'read', 'readWrite', 'userAdmin'];

  aboutToAppear(): void {
    this.username = `${this.itemData.get('username') ?? ''}`;
    this.grantDatabase = this.itemData.get('name') as string;
    this.load();
  }

  private scope(): string {
    return this.itemData.get('scope') as string;
  }

  private async load(): Promise<void> {
    this.isLoading = true;
    this.errorMessage = '';
    const item = new HarmonyDatabaseItem(this.itemData);
    try {
      if (item.scope === 'mysql') {
        this.users = await HarmonyNativeBridge.instance.invoke<Array<Map<string, Object | null>>>(
          'getHarmonyDatabaseUsers', item.request());
        this.grants = await HarmonyNativeBridge.instance.invoke<Array<Map<string, Object | null>>>(
          'getDatabaseGrants', item.instanceRequest());
      } else if (item.scope === 'mongodb') {
        this.grants = await HarmonyNativeBridge.instance.invoke<Array<Map<string, Object | null>>>(
          'getHarmonyMongodbPrivileges', item.request());
      } else if (item.scope === 'postgresql') {
        const pgArgs = new Map<string, Object | null>();
        pgArgs.set('database', item.lookupName);
        const rawUsers = await HarmonyNativeBridge.instance.invoke<Array<Map<string, Object | null>>>(
          'getPostgresqlUsers', pgArgs);
        const parsed: PgUserRecord[] = [];
        for (let i = 0; i < rawUsers.length; i++) {
          const entry = rawUsers[i];
          parsed.push({
            username: dbStr(entry, 'username'),
            password: dbStr(entry, 'password'),
            description: dbStr(entry, 'description'),
            superUser: dbBool(entry, 'superUser'),
            isProtected: dbBool(entry, 'protected'),
            databases: dbStrList(entry.get('databases')),
          });
        }
        this.pgUsers = parsed;
        this.grants = await HarmonyNativeBridge.instance.invoke<Array<Map<string, Object | null>>>(
          'getHarmonyPostgresqlPrivileges', item.request());
      }
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.isLoading = false;
    }
  }

  private editUser(user: Map<string, Object | null>, mode: string): void {
    this.username = user.get('username') as string;
    this.userHost = user.get('host') as string;
    this.newHost = this.userHost;
    this.userDescription = `${user.get('description') ?? ''}`;
    this.passwordValue = '';
    this.formMode = mode;
  }

  private async write(method: string, args: Map<string, Object | null>, legacy: boolean): Promise<void> {
    this.isSaving = true;
    this.errorMessage = '';
    try {
      const result = await HarmonyNativeBridge.instance.invoke<Map<string, Object | null> | null>(method, args);
      if (legacy && result !== null && result.get('success') !== true) {
        throw new Error(result.get('error') as string);
      }
      this.formMode = '';
      this.passwordValue = '';
      this.getUIContext().getPromptAction().showToast({ message: harmonyDatabaseText('commonSaveSuccess') });
      await this.load();
    } catch (error) {
      this.errorMessage = (error as Error).message;
    } finally {
      this.isSaving = false;
    }
  }

  private saveUser(): void {
    const item = new HarmonyDatabaseItem(this.itemData);
    const args = item.request();
    args.set('username', this.username);
    args.set('password', this.passwordValue);
    args.set('permission', this.userHost);
    args.set('superUser', this.superUser);
    if (this.formMode === 'mongodb-privilege') {
      args.set('permission', this.mongodbPermission);
      this.write('changeHarmonyMongodbPrivileges', args, false);
      return;
    }
    if (this.formMode === 'bind') {
      this.write('bindHarmonyDatabaseUser', args, false);
      return;
    }
    if (this.formMode === 'privilege') {
      this.write('updateHarmonyDatabasePrivileges', args, false);
      return;
    }
    const legacyArgs = item.instanceRequest();
    legacyArgs.set('username', this.username);
    legacyArgs.set('host', this.userHost);
    legacyArgs.set('password', this.passwordValue);
    legacyArgs.set('newHost', this.newHost);
    legacyArgs.set('description', this.userDescription);
    legacyArgs.set('db', this.grantDatabase);
    const method = this.formMode === 'password' ? 'updateDatabaseUserPassword' :
      this.formMode === 'edit' ? 'updateDatabaseUser' : 'grantDatabaseUser';
    this.write(method, legacyArgs, true);
  }

  private confirmRemove(user: Map<string, Object | null>, grant: boolean): void {
    const item = new HarmonyDatabaseItem(this.itemData);
    const args = item.instanceRequest();
    args.set('username', user.get('username') as string);
    args.set('host', user.get('host') as string);
    if (grant) {
      args.set('db', user.get('database') as string);
    }
    this.getUIContext().showAlertDialog({
      title: harmonyDatabaseText('commonDelete'),
      message: `${user.get('username')}@${user.get('host')}`,
      primaryButton: { value: harmonyDatabaseText('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: harmonyDatabaseText('commonDelete'),
        fontColor: destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())),
        action: (): void => { this.write(grant ? 'revokeDatabaseGrant' : 'deleteDatabaseUser', args, true); },
      },
    });
  }

  private openPgSheet(mode: string, user: PgUserRecord | null = null): void {
    this.pgSheetMode = mode;
    this.pgSheetError = '';
    this.pgTargetUsername = user === null ? '' : user.username;
    this.pgDescription = user === null ? '' : user.description;
    this.pgSuperUser = user === null ? false : user.superUser;
    this.pgPassword = '';
    this.pgGrantDbName = `${this.itemData.get('name') ?? ''}`;
    this.pgSheetOpen = true;
  }

  private async submitPgSheet(): Promise<void> {
    if (this.isSaving) {
      return;
    }
    const item = new HarmonyDatabaseItem(this.itemData);
    const args = new Map<string, Object | null>();
    args.set('database', item.lookupName);
    let method = '';
    if (this.pgSheetMode === 'create') {
      if (this.pgTargetUsername.trim().length === 0 || this.pgPassword.length === 0) {
        this.pgSheetError = '用户名与密码不能为空';
        return;
      }
      method = 'createPostgresqlUser';
      args.set('username', this.pgTargetUsername.trim());
      args.set('password', this.pgPassword);
      args.set('description', this.pgDescription);
      args.set('superUser', this.pgSuperUser);
    } else if (this.pgSheetMode === 'edit') {
      method = 'updatePostgresqlUser';
      args.set('username', this.pgTargetUsername);
      args.set('description', this.pgDescription);
      args.set('superUser', this.pgSuperUser);
    } else if (this.pgSheetMode === 'update-password') {
      if (this.pgPassword.length === 0) {
        this.pgSheetError = '密码不能为空';
        return;
      }
      method = 'updatePostgresqlUserPassword';
      args.set('username', this.pgTargetUsername);
      args.set('password', this.pgPassword);
    } else if (this.pgSheetMode === 'save-password') {
      if (this.pgPassword.length === 0) {
        this.pgSheetError = '密码不能为空';
        return;
      }
      method = 'savePostgresqlUserPassword';
      args.set('username', this.pgTargetUsername);
      args.set('password', this.pgPassword);
    } else if (this.pgSheetMode === 'grant') {
      if (this.pgGrantDbName.trim().length === 0) {
        this.pgSheetError = '目标数据库名称不能为空';
        return;
      }
      method = 'grantPostgresqlUser';
      args.set('name', this.pgGrantDbName.trim());
      args.set('username', this.pgTargetUsername);
    } else {
      return;
    }

    this.isSaving = true;
    this.pgSheetError = '';
    try {
      const reply = await HarmonyNativeBridge.instance.invoke<Map<string, Object | null>>(method, args);
      if (reply === null || !dbBool(reply, 'success')) {
        this.pgSheetError = reply !== null ? dbStr(reply, 'error') : '操作失败';
        return;
      }
      this.pgSheetOpen = false;
      this.pgPassword = '';
      this.getUIContext().getPromptAction().showToast({ message: harmonyDatabaseText('commonSaveSuccess') });
      await this.load();
    } catch (error) {
      this.pgSheetError = (error as Error).message;
    } finally {
      this.isSaving = false;
    }
  }

  private async checkPgPassword(user: PgUserRecord): Promise<void> {
    const item = new HarmonyDatabaseItem(this.itemData);
    const args = new Map<string, Object | null>();
    args.set('database', item.lookupName);
    args.set('username', user.username);
    try {
      const reply = await HarmonyNativeBridge.instance.invoke<Map<string, Object | null>>('checkPostgresqlUserPassword', args);
      if (reply === null || !dbBool(reply, 'success')) {
        this.getUIContext().getPromptAction().showToast({ message: reply !== null ? dbStr(reply, 'error') : '检测失败' });
        return;
      }
      const matched = dbStrList(reply.get('users'));
      this.pgPasswordCheckResult = matched.length > 0
        ? `检测到关联用户：${matched.join(', ')}`
        : `${user.username} 密码检测通过，无异常关联用户`;
      this.getUIContext().showAlertDialog({
        title: 'PostgreSQL 密码检测',
        message: this.pgPasswordCheckResult,
        confirm: { value: harmonyDatabaseText('commonClose'), action: (): void => {} },
      });
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    }
  }

  private confirmDeletePgUser(user: PgUserRecord): void {
    const item = new HarmonyDatabaseItem(this.itemData);
    this.getUIContext().showAlertDialog({
      title: '删除 PostgreSQL 用户',
      message: `确认删除用户 ${user.username}？`,
      primaryButton: { value: harmonyDatabaseText('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: harmonyDatabaseText('commonDelete'),
        fontColor: destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())),
        action: async (): Promise<void> => {
          const args = new Map<string, Object | null>();
          args.set('database', item.lookupName);
          args.set('username', user.username);
          await this.write('deletePostgresqlUser', args, true);
        },
      },
    });
  }

  private confirmRevokePgGrant(user: PgUserRecord, dbName: string): void {
    const item = new HarmonyDatabaseItem(this.itemData);
    this.getUIContext().showAlertDialog({
      title: '撤销数据库授权',
      message: `确认撤销 ${user.username} 对 ${dbName} 的授权？`,
      primaryButton: { value: harmonyDatabaseText('commonCancel'), action: (): void => {} },
      secondaryButton: {
        value: '撤销',
        fontColor: destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())),
        action: async (): Promise<void> => {
          const args = new Map<string, Object | null>();
          args.set('database', item.lookupName);
          args.set('name', dbName);
          args.set('username', user.username);
          await this.write('revokePostgresqlUser', args, true);
        },
      },
    });
  }

  private async checkMysqlPassword(user: Map<string, Object | null>): Promise<void> {
    const item = new HarmonyDatabaseItem(this.itemData);
    const host = dbStr(user, 'host');
    const args = new Map<string, Object | null>();
    args.set('database', item.lookupName);
    args.set('username', dbStr(user, 'username'));
    args.set('host', host);
    args.set('newHost', host);
    try {
      const reply = await HarmonyNativeBridge.instance.invoke<Map<string, Object | null>>('checkMysqlUserPassword', args);
      if (reply === null || !dbBool(reply, 'success')) {
        this.getUIContext().getPromptAction().showToast({ message: reply !== null ? dbStr(reply, 'error') : '检测失败' });
        return;
      }
      const matched = dbStrList(reply.get('users'));
      this.getUIContext().showAlertDialog({
        title: 'MySQL 密码检测',
        message: matched.length > 0
          ? `检测到影响用户：${matched.join(', ')}`
          : `${dbStr(user, 'username')}@${host} 密码检测通过`,
        confirm: { value: harmonyDatabaseText('commonClose'), action: (): void => {} },
      });
    } catch (error) {
      this.getUIContext().getPromptAction().showToast({ message: (error as Error).message.slice(0, 120) });
    }
  }

  private pgUserMenu(user: PgUserRecord): MenuElement[] {
    const items: MenuElement[] = [
      { value: '编辑属性', action: (): void => { this.openPgSheet('edit', user); } },
      { value: '检测密码', action: (): void => { this.checkPgPassword(user); } },
      { value: '修改密码', action: (): void => { this.openPgSheet('update-password', user); } },
      { value: '保存密码', action: (): void => { this.openPgSheet('save-password', user); } },
      { value: '授权数据库', action: (): void => { this.openPgSheet('grant', user); } },
    ];
    if (!user.isProtected) {
      items.push({ value: '删除用户', action: (): void => { this.confirmDeletePgUser(user); } });
    }
    return items;
  }

  private pgSheetTitle(): string {
    if (this.pgSheetMode === 'create') return '新建 PostgreSQL 用户';
    if (this.pgSheetMode === 'edit') return '编辑 PostgreSQL 用户';
    if (this.pgSheetMode === 'update-password') return '修改用户密码';
    if (this.pgSheetMode === 'save-password') return '保存同步密码';
    return '授权数据库';
  }

  @Builder
  private pgUserSheet() {
    Scroll() {
      Column({ space: DesignTokens.spacingMd }) {
        Text(this.pgSheetTitle())
          .fontSize(DesignTokens.fontHeadline).fontWeight(FontWeight.Medium).width('100%')
        TextInput({ text: this.pgTargetUsername, placeholder: '用户名' })
          .height(48).enabled(this.pgSheetMode === 'create')
          .onChange((value: string): void => { this.pgTargetUsername = value; })
        if (this.pgSheetMode === 'create' || this.pgSheetMode === 'update-password' || this.pgSheetMode === 'save-password') {
          TextInput({ text: this.pgPassword, placeholder: '密码（原样提交，不裁剪首尾空格）' })
            .height(48).type(InputType.Password)
            .onChange((value: string): void => { this.pgPassword = value; })
        }
        if (this.pgSheetMode === 'create' || this.pgSheetMode === 'edit') {
          TextInput({ text: this.pgDescription, placeholder: '描述备注' })
            .height(48)
            .onChange((value: string): void => { this.pgDescription = value; })
          Row() {
            Text('超级用户（SUPERUSER）').fontSize(DesignTokens.fontBody).layoutWeight(1)
            Toggle({ type: ToggleType.Switch, isOn: this.pgSuperUser })
              .onChange((checked: boolean): void => { this.pgSuperUser = checked; })
          }.width('100%').constraintSize({ minHeight: 48 })
        }
        if (this.pgSheetMode === 'grant') {
          TextInput({ text: this.pgGrantDbName, placeholder: '授权数据库名称' })
            .height(48)
            .onChange((value: string): void => { this.pgGrantDbName = value; })
        }
        if (this.pgSheetError.length > 0) {
          Text(this.pgSheetError)
            .fontSize(DesignTokens.fontBody)
            .fontColor(destructiveActionColor(resolveHarmonyDarkMode(this.themeMode, this.getUIContext())))
            .width('100%')
        }
        Button(this.isSaving ? '提交中...' : '确认保存')
          .height(48).width('100%').enabled(!this.isSaving)
          .onClick((): void => { this.submitPgSheet(); })
      }.width('100%').padding(DesignTokens.spacingLg).alignItems(HorizontalAlign.Start)
    }.width('100%').height('100%')
  }

  @Builder
  private userMenu(user: Map<string, Object | null>) {
    Menu() {
      MenuItem({ content: harmonyDatabaseText('commonEdit') })
        .onClick((): void => { this.editUser(user, 'edit'); })
      MenuItem({ content: '检测密码' })
        .onClick((): void => { this.checkMysqlPassword(user); })
      MenuItem({ content: harmonyDatabaseText('databaseUserChangePassword') })
        .onClick((): void => { this.editUser(user, 'password'); })
      MenuItem({ content: harmonyDatabaseText('databasePermission') })
        .onClick((): void => { this.editUser(user, 'grant'); })
      MenuItem({ content: harmonyDatabaseText('commonDelete') })
        .onClick((): void => { this.confirmRemove(user, false); })
    }
  }

  @Builder
  private userForm() {
    Column({ space: DesignTokens.spacingMd }) {
      Text(harmonyDatabaseText('databaseUsernameLabel')).width('100%').fontSize(DesignTokens.fontBody)
      TextInput({ text: this.username }).height(48)
        .enabled(this.formMode === 'bind' || this.formMode === 'privilege')
        .onChange((content: string): void => { this.username = content; })
      if (this.formMode === 'bind' || this.formMode === 'password') {
        Text(harmonyDatabaseText('databasePasswordLabel')).width('100%').fontSize(14)
        TextInput({ text: this.passwordValue }).height(48).type(InputType.Password)
          .onChange((content: string): void => { this.passwordValue = content; })
      }
      if (this.scope() === 'mysql') {
        Text(harmonyDatabaseText('databaseUserHostLabel')).width('100%').fontSize(14)
        TextInput({ text: this.userHost }).height(48).enabled(this.formMode === 'bind')
          .onChange((content: string): void => { this.userHost = content; })
      }
      if (this.formMode === 'edit') {
        TextInput({ text: this.newHost, placeholder: harmonyDatabaseText('databaseUserHostLabel') }).height(48)
          .onChange((content: string): void => { this.newHost = content; })
        TextInput({ text: this.userDescription, placeholder: harmonyDatabaseText('commonDescription') }).height(48)
          .onChange((content: string): void => { this.userDescription = content; })
      }
      if (this.formMode === 'grant') {
        Text(harmonyDatabaseText('databaseDbLabel')).width('100%').fontSize(14)
        TextInput({ text: this.grantDatabase }).height(48)
          .onChange((content: string): void => { this.grantDatabase = content; })
      }
      if (this.scope() === 'postgresql') {
        Row({ space: 12 }) {
          Text(harmonyDatabaseText('databaseUserSuperUserLabel')).layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.superUser })
            .onChange((checked: boolean): void => { this.superUser = checked; })
        }
        .constraintSize({ minHeight: 48 })
      }
      if (this.formMode === 'mongodb-privilege') {
        Text(harmonyDatabaseText('databasePermission')).width('100%').fontSize(14)
        Select(this.mongodbPermissions.map((permission: string): SelectOption => ({ value: permission })))
          .height(48).value(this.mongodbPermission)
          .onSelect((index: number): void => { this.mongodbPermission = this.mongodbPermissions[index]; })
      }
      Row({ space: 12 }) {
        Button(harmonyDatabaseText('commonCancel')).height(48).layoutWeight(1)
          .buttonStyle(ButtonStyleMode.NORMAL)
          .onClick((): void => { this.formMode = ''; })
        Button(harmonyDatabaseText('commonSave')).height(48).layoutWeight(1).enabled(!this.isSaving)
          .onClick((): void => { this.saveUser(); })
      }
    }
    .padding(16).borderRadius(16).backgroundColor($r('sys.color.ohos_id_color_list_card_bg'))
  }

  build() {
    Column() {
      List({ space: 12 }) {
        if (this.isLoading) {
          ListItem() { LoadingProgress().width(48).height(48) }
        }
        if (this.errorMessage.length > 0) {
          ListItem() { Text(this.errorMessage).fontSize(14).padding(16) }
        }
        if (this.formMode.length > 0) {
          ListItem() { this.userForm() }
        } else if (this.scope() === 'mysql' || this.scope() === 'postgresql' || this.scope() === 'mongodb') {
          if (this.scope() === 'postgresql') {
            ListItem() {
              Row({ space: DesignTokens.spacingSm }) {
                Button('新建 PG 用户').height(48).layoutWeight(1)
                  .onClick((): void => { this.openPgSheet('create'); })
                Button(harmonyDatabaseText('databaseUserBindAction')).height(48).layoutWeight(1)
                  .buttonStyle(ButtonStyleMode.NORMAL)
                  .onClick((): void => { this.formMode = 'bind'; this.passwordValue = ''; })
              }.width('100%')
            }
            ListItem() {
              Button(harmonyDatabaseText('databaseUserPrivilegesAction')).height(48).width('100%')
                .buttonStyle(ButtonStyleMode.NORMAL)
                .onClick((): void => { this.formMode = 'privilege'; })
            }
          } else {
            ListItem() {
              Button(harmonyDatabaseText('databaseUserBindAction')).height(48).width('100%')
                .onClick((): void => { this.formMode = 'bind'; this.passwordValue = ''; })
            }
          }
        }
        if (this.scope() === 'postgresql') {
          ForEach(this.pgUsers, (user: PgUserRecord): void => {
            ListItem() {
              Column({ space: DesignTokens.spacingSm }) {
                Row({ space: DesignTokens.spacingSm }) {
                  Column({ space: 2 }) {
                    Text(user.username).fontSize(DesignTokens.fontTitle).fontWeight(FontWeight.Medium)
                    if (user.description.length > 0) {
                      Text(user.description).fontSize(DesignTokens.fontCaption)
                        .fontColor($r('sys.color.ohos_id_color_text_secondary'))
                    }
                  }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                  Button() { SymbolGlyph($r('sys.symbol.more')).fontSize(22) }
                    .width(48).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
                    .accessibilityText(`${user.username} 操作`)
                    .bindMenu(this.pgUserMenu(user), { systemMaterial: menuMaterial })
                }.width('100%')
                Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(6), cross: LengthMetrics.vp(6) } }) {
                  if (user.superUser) {
                    HarmonyStatusBadge({ label: 'SUPERUSER', tone: 'info' })
                  }
                  if (user.isProtected) {
                    HarmonyStatusBadge({ label: '受保护', tone: 'warning' })
                  }
                  ForEach(user.databases, (dbName: string): void => {
                    Button(`${dbName} ×`).height(48).buttonStyle(ButtonStyleMode.NORMAL)
                      .fontSize(DesignTokens.fontCaption)
                      .accessibilityText(`撤销 ${user.username} 对 ${dbName} 授权`)
                      .onClick((): void => { this.confirmRevokePgGrant(user, dbName); })
                  }, (dbName: string): string => `${user.username}:${dbName}`)
                }
              }
              .width('100%').padding(DesignTokens.spacingMd).borderRadius(HARMONY_RADIUS_MD)
              .backgroundColor($r('sys.color.ohos_id_color_list_card_bg'))
              .alignItems(HorizontalAlign.Start)
            }
          }, (user: PgUserRecord): string => user.username)
        }
        ForEach(this.users, (user: Map<string, Object | null>): void => {
          ListItem() {
            Row({ space: 12 }) {
              Column({ space: 2 }) {
                Text(`${user.get('username')}`).fontSize(16).fontWeight(FontWeight.Medium)
                Text(`${user.get('host')}`).fontSize(14).fontColor($r('sys.color.ohos_id_color_text_secondary'))
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Button() { SymbolGlyph($r('sys.symbol.more')).fontSize(22) }
                .width(48).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
                .accessibilityText(harmonyDatabaseText('commonMore'))
                .bindMenu(this.userMenu(user), { systemMaterial: menuMaterial })
            }
            .width('100%').padding(16).borderRadius(16)
            .backgroundColor($r('sys.color.ohos_id_color_list_card_bg'))
          }
        }, (user: Map<string, Object | null>): string => `${user.get('username')}@${user.get('host')}`)
        ForEach(this.grants, (grant: Map<string, Object | null>, index: number): void => {
          ListItem() {
            Row({ space: 12 }) {
              Column({ space: 2 }) {
                Text(`${grant.get('username') ?? grant.get('role') ?? grant.get('name') ?? ''}`).fontSize(16)
                if (this.scope() === 'postgresql' && grant.get('superUser') === true) {
                  Text(harmonyDatabaseText('databaseUserSuperUserLabel')).fontSize(14)
                } else if (this.scope() !== 'postgresql') {
                  Text(`${grant.get('privileges') ?? grant.get('database') ?? ''}`).fontSize(14)
                }
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              if (this.scope() === 'mysql') {
                Button(harmonyDatabaseText('commonDelete')).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
                  .onClick((): void => { this.confirmRemove(grant, true); })
              } else if (this.scope() === 'mongodb') {
                Button(harmonyDatabaseText('commonEdit')).height(48).buttonStyle(ButtonStyleMode.TEXTUAL)
                  .onClick((): void => {
                    this.mongodbPermission = grant.get('privileges') as string;
                    this.formMode = 'mongodb-privilege';
                  })
              }
            }
            .width('100%').padding(16).borderRadius(16)
            .backgroundColor($r('sys.color.ohos_id_color_list_card_bg'))
          }
        }, (grant: Map<string, Object | null>, index: number): string => `${grant.get('username')}@${grant.get('host')}:${grant.get('database')}:${index}`)
        ListItem() {
          Button(harmonyDatabaseText('commonRefresh')).height(48).width('100%')
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick((): void => { this.load(); })
        }
      }
      .padding(16).width('100%').layoutWeight(1)
    }
    .width('100%').height('100%')
    .bindSheet($$this.pgSheetOpen, this.pgUserSheet, {
      height: SheetSize.LARGE,
      showClose: true,
      dragBar: true,
      systemMaterial: sheetMaterial,
    })
  }
}
