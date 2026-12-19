/// 路由常量定义，独立于路由构建逻辑，供全项目引用。
class AppRoutes {
  static const localSettings = <String>{
    settings,
    settingsTheme,
    settingsAppLock,
    settingsStorage,
    settingsAbout,
    settingsUpdate,
    settingsLanguage,
    settingsFeedbackCenter,
    settingsLegalCenter,
    settingsMainlandSdkDisclosure,
  };

  static const shared = <String>{
    splash,
    onboarding,
    home,
    server,
    serverSelection,
    serverConfig,
    serverDetail,
    ...localSettings,
    '/help',
  };

  static const panelSettings = <String>{systemSettings, menuSettings, panelSsl};

  // Must be '/' because it's used as MaterialApp.initialRoute
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String server = '/server';
  static const String serverConfig = '/server-config';
  static const String serverSelection = '/server-selection';
  static const String serverDetail = '/server-detail';
  static const String dashboard = '/dashboard';
  static const String files = '/files';
  static const String containers = '/containers';
  static const String apps = '/apps';
  static const String databases = '/databases';
  static const String databaseDetail = '/database-detail';
  static const String databaseForm = '/database-form';
  static const String databaseRemote = '/database-remote';
  static const String databaseRedisConfig = '/database-redis-config';
  static const String databaseBackups = '/database-backups';
  static const String databaseUsers = '/database-users';
  static const String firewall = '/firewall';
  static const String firewallRules = '/firewall-rules';
  static const String firewallIps = '/firewall-ips';
  static const String firewallPorts = '/firewall-ports';
  static const String firewallRuleForm = '/firewall-rule-form';
  static const String firewallV2 = '/firewall-v2';
  static const String firewallV2Rules = '/firewall-v2-rules';
  static const String firewallV2Forward = '/firewall-v2-forward';
  static const String firewallV2Docker = '/firewall-v2-docker';
  static const String firewallV2Settings = '/firewall-v2-settings';
  static const String terminal = '/terminal';
  static const String monitoring = '/monitoring';
  static const String securityVerification = '/security-verification';
  static const String settings = '/settings';
  static const String settingsTheme = '/settings/theme';
  static const String settingsAppLock = '/settings/app-lock';
  static const String settingsStorage = '/settings/storage';
  static const String settingsAbout = '/settings/about';
  static const String settingsUpdate = '/settings/update';
  static const String settingsLanguage = '/settings/language';
  static const String settingsFeedbackCenter = '/settings/feedback-center';
  static const String settingsLegalCenter = '/settings/legal-center';
  static const String settingsMainlandSdkDisclosure =
      '/settings/legal-center/mainland-sdk';
  static const String systemSettings = '/system-settings';
  static const String menuSettings = '/system-settings/menu';
  static const String appStore = '/app-store';
  static const String appDetail = '/app-detail';
  static const String installedAppDetail = '/installed-app-detail';
  static const String containerDetail = '/container-detail';
  static const String ai = '/ai';
  static const String vm = '/vm';
  static const String alert = '/alert';
  static const String orchestration = '/orchestration';
  static const String websites = '/websites';
  static const String websiteDetail = '/website-detail';
  static const String websiteCreate = '/website-create';
  static const String websiteEdit = '/website-edit';
  static const String websiteConfigCenter = '/website-config-center';
  static const String websiteRoutingRules = '/website-routing-rules';
  static const String websiteSecurityAccess = '/website-security-access';
  static const String websiteDomains = '/website-domains';
  static const String websiteSiteSsl = '/website-site-ssl';
  static const String websiteSslCenter = '/website-ssl-center';
  static const String websiteCertificateDetail = '/website-certificate-detail';
  static const String websiteTemplates = '/website-templates';
  static const String websiteTemplateForm = '/website-template-form';
  static const String websiteTemplateOutputs = '/website-template-outputs';
  static const String websiteTemplateOutputCreate =
      '/website-template-output-create';
  static const String securityGatewayCenter = '/security-gateway';
  static const String openrestyCenter = '/openresty';
  static const String openrestySourceEditor = '/openresty-source-editor';
  static const String panelSsl = '/panel-ssl';
  static const String operations = '/operations';
  static const String groupCenter = '/operations/groups';
  static const String toolbox = '/toolbox';
  static const String toolboxDevice = '/toolbox/device';
  static const String toolboxDisk = '/toolbox/disk';
  static const String toolboxSystem = '/toolbox/system';
  static const String toolboxClam = '/toolbox/clam';
  static const String toolboxFail2ban = '/toolbox/fail2ban';
  static const String toolboxFtp = '/toolbox/ftp';
  static const String toolboxHostTool = '/toolbox/host-tool';
  static const String commands = '/commands';
  static const String commandForm = '/commands/form';
  static const String hostAssets = '/hosts-assets';
  static const String hostAssetForm = '/hosts-assets/form';
  static const String ssh = '/ssh';
  static const String sshCerts = '/ssh/certs';
  static const String sshLogs = '/ssh/logs';
  static const String sshSessions = '/ssh/sessions';
  static const String processes = '/processes';
  static const String processDetail = '/processes/detail';
  static const String cronjobs = '/cronjobs';
  static const String cronjobForm = '/cronjobs/form';
  static const String cronjobRecords = '/cronjobs/records';
  static const String scripts = '/scripts';
  static const String backups = '/backups';
  static const String backupAccountForm = '/backups/accounts/form';
  static const String backupRecords = '/backups/records';
  static const String backupRecover = '/backups/recover';
  static const String logs = '/logs';
  static const String systemLogViewer = '/logs/system';
  static const String systemLogEntries = '/logs/system/entries';
  static const String taskLogDetail = '/logs/task/detail';
  static const String runtimes = '/runtimes';
  static const String runtimeDetail = '/runtimes/detail';
  static const String runtimeForm = '/runtimes/form';
  static const String phpExtensions = '/runtimes/php/extensions';
  static const String phpConfig = '/runtimes/php/config';
  static const String phpSupervisor = '/runtimes/php/supervisor';
  static const String nodeModules = '/runtimes/node/modules';
  static const String nodeScripts = '/runtimes/node/scripts';
  // Website config sub-pages (frontend parity: HTTPS/redirect/CORS/leech/log/auth/resource/LB)
  static const String websiteHttps = '/website/https';
  static const String websiteRedirect = '/website/redirect';
  static const String websiteCors = '/website/cors';
  static const String websiteLeech = '/website/leech';
  static const String websiteLog = '/website/log';
  static const String websiteAuthBasic = '/website/auth-basic';
  static const String websiteResource = '/website/resource';
  static const String websiteLoadBalancer = '/website/load-balancer';
  // File management sub-pages
  static const String fileShare = '/files/share';
  static const String wgetManager = '/files/wget';
  static const String fileHistory = '/files/history';
  static const String filePermission = '/files/permission';
  static const String recycleBinStatus = '/files/recycle-status';
  // AI module sub-pages
  static const String aiAccounts = '/ai/accounts';
  static const String aiOllamaModels = '/ai/ollama-models';
  static const String aiAgents = '/ai/agents';
  static const String aiGpuHistory = '/ai/gpu-history';
  static const String mcpServerDetail = '/ai/mcp/detail';
  // Database sub-pages
  static const String databaseMongodb = '/databases/mongodb';
  static const String databaseMysqlVariables = '/databases/mysql/variables';
  static const String databasePgPrivileges = '/databases/pg/privileges';
  static const String databaseRedisPersistence = '/databases/redis/persistence';
  static const String databaseSlowLog = '/databases/slow-log';
  static const String databaseRemoteConfig = '/databases/remote-config';
  // Container sub-pages
  static const String containerInspect = '/containers/inspect';
  static const String containerFiles = '/containers/files';
  static const String containerMaintenance = '/containers/maintenance';
  static const String dockerConfig = '/containers/docker-config';
  static const String imageOperations = '/containers/image-operations';
  // Toolbox / monitor sub-pages
  static const String toolboxSupervisor = '/toolbox/supervisor';
  // Host diagnostics & AI agent plugins (V2 new)
  static const String hostDiagnostics = '/hosts/diagnostics';
  static const String hostNetwork = '/hosts/network';
  static const String websiteDnsRecords = '/websites/dns/records';
  static const String aiAgentPlugins = '/ai/agents/plugins';
}
