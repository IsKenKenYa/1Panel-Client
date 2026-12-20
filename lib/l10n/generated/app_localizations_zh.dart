// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'KenPanel';

  @override
  String get commonLoading => '加载中...';

  @override
  String get commonRetry => '重试';

  @override
  String get commonCancel => '取消';

  @override
  String get commonConfirm => '确认';

  @override
  String get commonClose => '关闭';

  @override
  String get commonCopy => '复制';

  @override
  String get commonImport => '导入';

  @override
  String get commonExport => '导出';

  @override
  String get commonMore => '更多';

  @override
  String commonActionsMenu(String target) {
    return '$target 的操作';
  }

  @override
  String get commonAdd => '添加';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonLoad => '加载';

  @override
  String get commonSave => '保存';

  @override
  String get commonSaveSuccess => '保存成功';

  @override
  String get commonSaveFailed => '保存失败';

  @override
  String get commonDelete => '删除';

  @override
  String get commonUpload => '上传';

  @override
  String get commonRefresh => '刷新';

  @override
  String get commonPreviousPage => '上一页';

  @override
  String get commonNextPage => '下一页';

  @override
  String get commonReset => '重置';

  @override
  String get commonYes => '是';

  @override
  String get commonNo => '否';

  @override
  String get commonComingSoon => '即将支持';

  @override
  String get commonEmpty => '暂无数据';

  @override
  String get commonSplitPlaceholderHint => '在左侧列表中选择一项，详情显示在这里';

  @override
  String get commonLoadFailedTitle => '加载失败';

  @override
  String get websitesPageTitle => '网站管理';

  @override
  String get websitesStatsTitle => '网站统计';

  @override
  String get websitesStatsTotal => '总数';

  @override
  String get websitesStatsRunning => '运行中';

  @override
  String get websitesStatsStopped => '已停止';

  @override
  String get websitesEmptyTitle => '暂无网站';

  @override
  String get websitesEmptySubtitle => '请先在 1Panel 中创建网站。';

  @override
  String get websitesUnknownDomain => '未知网站';

  @override
  String get websitesStatusLabel => '状态';

  @override
  String get websitesTypeLabel => '类型';

  @override
  String get websitesStatusRunning => '运行中';

  @override
  String get websitesStatusStopped => '已停止';

  @override
  String get websitesActionStart => '启动';

  @override
  String get websitesActionStop => '停止';

  @override
  String get websitesActionRestart => '重启';

  @override
  String get websitesActionDelete => '删除';

  @override
  String get websitesSetDefaultAction => '设为默认站点';

  @override
  String get websitesDefaultServerLabel => '默认站点';

  @override
  String get websitesGroupLabel => '分组';

  @override
  String get websitesRemarkLabel => '备注';

  @override
  String get websitesAliasLabel => '别名';

  @override
  String get websitesPrimaryDomainLabel => '主域名';

  @override
  String get websitesProxyAddressLabel => '代理地址';

  @override
  String get websitesProxyTypeLabel => '代理类型';

  @override
  String get websitesParentWebsiteLabel => '父站点';

  @override
  String get websitesSiteDirLabel => '站点目录';

  @override
  String get websitesFilterAllGroups => '全部分组';

  @override
  String get websitesFilterAllTypes => '全部类型';

  @override
  String get websitesSelectionEnable => '选择';

  @override
  String get websitesSelectionDisable => '取消选择';

  @override
  String get websitesSetGroupAction => '设置分组';

  @override
  String get websitesSetHttpsAction => '设置 HTTPS';

  @override
  String get websitesLifecycleCreateTitle => '创建网站';

  @override
  String get websitesLifecycleEditTitle => '编辑网站';

  @override
  String get websitesLifecycleTypeLabel => '网站类型';

  @override
  String get websitesLifecycleTypeRuntime => '运行时';

  @override
  String get websitesLifecycleTypeProxy => '反向代理';

  @override
  String get websitesLifecycleTypeSubsite => '子站点';

  @override
  String get websitesLifecycleTypeStatic => '静态站点';

  @override
  String get websitesValidationGroupRequired => '请选择网站分组。';

  @override
  String get websitesValidationPrimaryDomainRequired => '请输入主域名。';

  @override
  String get websitesValidationAliasRequired => '请输入别名。';

  @override
  String get websitesValidationRuntimeRequired => '请选择运行时。';

  @override
  String get websitesValidationProxyRequired => '请输入代理地址。';

  @override
  String get websitesValidationParentRequired => '请选择父站点。';

  @override
  String get websitesOperateSuccess => '操作成功';

  @override
  String get websitesOperateFailed => '操作失败';

  @override
  String websitesSelectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String websitesLoadFailedMessage(String error) {
    return '$error';
  }

  @override
  String get websitesDefaultName => 'default';

  @override
  String get websitesDeleteTitle => '删除网站';

  @override
  String websitesDeleteMessage(String domain) {
    return '确定要删除 $domain 吗？此操作不可撤销。';
  }

  @override
  String get websitesDeleteSuccess => '网站已删除';

  @override
  String websitesBatchDeleteMessage(int count) {
    return '确定删除 $count 个网站吗？此操作不可撤销。';
  }

  @override
  String get websitesDetailTitle => '网站';

  @override
  String get websitesTabOverview => '概览';

  @override
  String get websitesTabConfig => '配置';

  @override
  String get websitesTabDomains => '域名';

  @override
  String get websitesTabSsl => 'SSL';

  @override
  String get websitesTabCertificates => '证书';

  @override
  String get websitesTabRewrite => '伪静态';

  @override
  String get websitesCustomRewriteSave => '保存为自定义伪静态';

  @override
  String get websitesCustomRewriteDelete => '删除自定义伪静态';

  @override
  String get websitesCrossSiteProtection => '防跨站攻击';

  @override
  String get websitesComposerTitle => '执行 Composer';

  @override
  String get websitesComposerCommand => '执行参数';

  @override
  String get websitesComposerExtCommand => '附加参数';

  @override
  String get websitesComposerUser => '执行用户';

  @override
  String get websitesComposerDir => '执行目录';

  @override
  String get websitesTabProxy => '反向代理';

  @override
  String get websitesSslInfoTitle => '证书';

  @override
  String get websitesSslNoCert => '未绑定证书';

  @override
  String get websitesSslPrimaryDomain => '主域名';

  @override
  String get websitesSslExpireDate => '到期时间';

  @override
  String get websitesSslStatus => '状态';

  @override
  String get websitesSslAutoRenew => '自动续期';

  @override
  String get websitesSslDownload => '下载';

  @override
  String get websitesConfigHint => 'Nginx 配置内容';

  @override
  String get websitesJsonHint => 'JSON 内容';

  @override
  String get websitesDomainAddTitle => '添加域名';

  @override
  String get websitesDomainEditTitle => '编辑域名';

  @override
  String get websitesDomainLabel => '域名';

  @override
  String get websitesDomainEmpty => '暂无域名';

  @override
  String get websitesDomainDefault => '默认';

  @override
  String get websitesDomainSslLabel => 'SSL';

  @override
  String get websitesDomainValidationRequired => '请输入域名。';

  @override
  String get websitesDomainValidationPort => '端口必须在 1 到 65535 之间。';

  @override
  String get websitesDomainValidationDuplicate => '该域名已存在。';

  @override
  String get websitesDomainBatchAddTitle => '批量添加域名';

  @override
  String get websitesDomainBatchAddAction => '导入域名';

  @override
  String get websitesDomainBatchAddHint => '每行一个域名，支持 `域名` 或 `域名:端口` 格式。';

  @override
  String get websitesDomainBatchInputLabel => '域名列表';

  @override
  String get websitesDomainBatchValidationEmpty => '请至少输入一个域名。';

  @override
  String websitesDomainBatchValidationInvalid(String line) {
    return '无效的域名行：$line';
  }

  @override
  String websitesDomainDeleteMessage(String domain) {
    return '确定删除域名 $domain 吗？';
  }

  @override
  String get websitesRewriteNameLabel => '规则名称';

  @override
  String get websitesRewriteHint => '伪静态内容';

  @override
  String get websitesProxyNameLabel => '代理名称';

  @override
  String get websitesProxyHint => '代理内容';

  @override
  String get websitesNginxAdvancedAction => '高级配置';

  @override
  String get websitesNginxAdvancedTitle => 'Nginx 高级配置';

  @override
  String get websitesNginxScopeTitle => '范围读取';

  @override
  String get websitesNginxScopeLabel => '范围';

  @override
  String get websitesNginxScopeWebsiteIdLabel => '网站 ID（可选）';

  @override
  String get websitesNginxScopeLoad => '加载范围配置';

  @override
  String get websitesNginxScopeResultLabel => '范围结果';

  @override
  String get websitesNginxUpdateTitle => '范围更新';

  @override
  String get websitesNginxUpdateOperateLabel => '操作类型';

  @override
  String get websitesNginxUpdateScopeLabel => '范围';

  @override
  String get websitesNginxUpdateWebsiteIdLabel => '网站 ID（可选）';

  @override
  String get websitesNginxUpdateParamsLabel => '参数 JSON';

  @override
  String get websitesNginxUpdateAction => '提交更新';

  @override
  String get websitesProtocolLabel => '协议';

  @override
  String get websitesDetailInfoTitle => '站点信息';

  @override
  String get websitesSitePathLabel => '站点路径';

  @override
  String get websitesRuntimeLabel => '运行环境';

  @override
  String get websitesSslStatusLabel => 'SSL 状态';

  @override
  String get websitesSslExpireLabel => 'SSL 到期';

  @override
  String get websitesDetailActionsTitle => '快捷操作';

  @override
  String get websitesConfigPageTitle => '配置管理';

  @override
  String get websitesConfigPageSubtitle => 'Nginx 配置与 PHP 版本';

  @override
  String get websitesBasicConfigTitle => '基础配置';

  @override
  String get websitesBasicConfigDatabaseTitle => '数据库绑定';

  @override
  String get websitesDomainsPageTitle => '域名管理';

  @override
  String get websitesDomainsPageSubtitle => '绑定与维护站点域名';

  @override
  String get websitesSslPageTitle => 'SSL 证书';

  @override
  String get websitesSslPageSubtitle => '证书配置与 HTTPS';

  @override
  String get websitesOpenrestySubtitle => '服务状态与模块管理';

  @override
  String get websitesConfigEditorTitle => 'Nginx 配置文件';

  @override
  String get websitesConfigScopeTitle => '高级配置';

  @override
  String get websitesConfigScopeLabel => '配置范围';

  @override
  String get websitesConfigScopeEmpty => '暂无范围配置';

  @override
  String websitesConfigScopeEditTitle(String name) {
    return '编辑 $name 参数';
  }

  @override
  String get websitesConfigScopeValuesLabel => '参数列表';

  @override
  String get websitesConfigScopeValuesHint => '使用逗号分隔多个参数';

  @override
  String get websitesPhpVersionTitle => 'PHP 版本切换';

  @override
  String get websitesPhpRuntimeIdLabel => '运行时 ID';

  @override
  String get websitesPhpRuntimeIdHint => '请输入要切换的 runtimeID';

  @override
  String get websitesDomainPortLabel => '端口';

  @override
  String get websitesDomainPrimary => '主域名';

  @override
  String get websitesSslCreateAction => '创建证书';

  @override
  String get websitesSslUploadAction => '上传证书';

  @override
  String get websitesSslListTitle => '证书列表';

  @override
  String get websitesSslListEmpty => '暂无证书';

  @override
  String get websitesSslApplyAction => '申请证书';

  @override
  String get websitesSslResolveAction => '解析证书';

  @override
  String get websitesSslUpdateAction => '更新证书';

  @override
  String get websitesSslDeleteTitle => '删除证书';

  @override
  String websitesSslDeleteMessage(String domain) {
    return '确定删除 $domain 的证书吗？';
  }

  @override
  String get websitesSslAcmeAccountIdLabel => 'ACME 账户 ID';

  @override
  String get websitesSslProviderLabel => '证书提供商';

  @override
  String get websiteDnsAccount => 'DNS 账户';

  @override
  String get websiteDnsManual => '手动 DNS 验证';

  @override
  String get websitesSslIsIp => 'IP 证书';

  @override
  String get websitesSslOtherDomainsLabel => '其他域名（逗号分隔）';

  @override
  String get websitesSslDisableLogLabel => '禁用日志';

  @override
  String get websitesSslSkipDnsCheckLabel => '跳过 DNS 校验';

  @override
  String get websitesSslNameserversLabel => 'Nameserver 列表';

  @override
  String get websitesSslDescriptionLabel => '描述';

  @override
  String get websitesSslUploadTypeLabel => '上传方式';

  @override
  String get websitesSslUploadTypePaste => '粘贴内容';

  @override
  String get websitesSslUploadTypeLocal => '本地路径';

  @override
  String get websitesSslUploadTypeFile => '上传文件';

  @override
  String get websitesSslCertificateFileLabel => '选择证书文件';

  @override
  String get websitesSslPrivateKeyFileLabel => '选择私钥文件';

  @override
  String get websitesSslUploadTypeDeviceFiles => '设备文件';

  @override
  String get websitesSslUploadTypeServerFiles => '服务器文件路径';

  @override
  String get websitesSslCertificateLabel => '证书内容';

  @override
  String get websitesSslPrivateKeyLabel => '私钥内容';

  @override
  String get websitesSslCertificatePathLabel => '证书路径';

  @override
  String get websitesSslPrivateKeyPathLabel => '私钥路径';

  @override
  String get websitesHttpsConfigTitle => 'HTTPS 配置';

  @override
  String get websitesHttpsEnableLabel => '启用 HTTPS';

  @override
  String get websitesHttpsModeLabel => 'HTTP 配置模式';

  @override
  String get websitesHttpsTypeLabel => '证书类型';

  @override
  String get websitesHttpsSslIdLabel => '证书 ID';

  @override
  String get websitesSslAutoRenewMissingFields => '证书缺少主域名或提供商信息，无法更新自动续期。';

  @override
  String websitesSslDownloadHint(String link) {
    return '证书下载链接：$link';
  }

  @override
  String get websitesSslExpirationViewTitle => '到期视图';

  @override
  String websitesSslFilterAllCount(int count) {
    return '全部（$count）';
  }

  @override
  String websitesSslFilterExpiredCount(int count) {
    return '已过期（$count）';
  }

  @override
  String websitesSslFilterWithin7DaysCount(int count) {
    return '7 天内到期（$count）';
  }

  @override
  String websitesSslFilterWithin30DaysCount(int count) {
    return '30 天内到期（$count）';
  }

  @override
  String websitesSslAffectedWebsitesCount(int count) {
    return '受影响网站：$count';
  }

  @override
  String websitesSslAffectedWebsitesDomains(String domains) {
    return '受影响域名：$domains';
  }

  @override
  String get websitesSslImpactHintApply => '立即将该证书应用到已绑定网站吗？';

  @override
  String get websitesSslImpactWarningHigh => '该操作会影响多个网站，请先确认维护窗口。';

  @override
  String get websitesSslNoAffectedWebsites => '暂无绑定网站。';

  @override
  String get websitesSslOpenBoundSiteAction => '打开绑定站点';

  @override
  String get websitesSslGroupAll => '全部证书';

  @override
  String get websitesSslGroupExpired => '已过期';

  @override
  String get websitesSslGroupWithin7Days => '7 天内到期';

  @override
  String get websitesSslGroupWithin30Days => '30 天内到期';

  @override
  String get websitesSslGroupHealthy => '健康';

  @override
  String get websitesSslProviderFilterAll => '全部提供商';

  @override
  String get websitesSslHealthHealthy => '健康';

  @override
  String get websitesSslHealthExpiringSoon => '即将过期';

  @override
  String get websitesSslHealthExpired => '已过期';

  @override
  String get websitesSslHealthUnknown => '未知';

  @override
  String get websitesSslAccountsCaTab => 'CA';

  @override
  String get websitesSslAccountsAcmeTab => 'ACME';

  @override
  String get websitesSslAccountsDnsTab => 'DNS';

  @override
  String get websitesSslAccountsEmpty => '暂无账户';

  @override
  String get websitesSslAccountsCreateCaAction => '创建 CA';

  @override
  String get websitesSslAccountsCreateAcmeAction => '创建 ACME 账户';

  @override
  String get websitesSslAccountsEditAcmeAction => '编辑 ACME 账户';

  @override
  String get websitesSslAccountsCreateDnsAction => '创建 DNS 账户';

  @override
  String get websitesSslAccountsEditDnsAction => '编辑 DNS 账户';

  @override
  String get websitesSslAccountsObtainAction => '签发证书';

  @override
  String get websitesSslAccountsRenewAction => '续期证书';

  @override
  String get websitesSslAccountsDownloadAction => '下载 CA 文件';

  @override
  String get websitesSslAccountsTypeLabel => '类型';

  @override
  String get websitesSslAccountsAuthorizationLabel => '授权 JSON';

  @override
  String get websitesSslAccountsEmailLabel => '邮箱';

  @override
  String get websitesSslAccountsKeyTypeLabel => '密钥类型';

  @override
  String get websitesSslAccountsUseProxyLabel => '使用代理';

  @override
  String get websitesSslAccountsCommonNameLabel => '通用名称';

  @override
  String get websitesSslAccountsCountryLabel => '国家';

  @override
  String get websitesSslAccountsOrganizationLabel => '组织';

  @override
  String get websitesSslAccountsOrganizationUnitLabel => '组织单位';

  @override
  String get websitesSslAccountsProvinceLabel => '省份';

  @override
  String get websitesSslAccountsCityLabel => '城市';

  @override
  String get websitesSslAccountsDomainsLabel => '域名（逗号分隔）';

  @override
  String get websitesSslAccountsTimeLabel => '有效期';

  @override
  String get websitesSslAccountsUnitLabel => '单位';

  @override
  String get websitesSslAccountsValidationNameRequired => '名称不能为空。';

  @override
  String get websitesSslAccountsValidationTypeRequired => '类型不能为空。';

  @override
  String get websitesSslAccountsValidationEmailRequired => '邮箱不能为空。';

  @override
  String get websitesSslAccountsValidationAuthorizationRequired => '授权信息不能为空。';

  @override
  String get websitesSslAccountsValidationAuthorizationInvalid =>
      '授权信息必须是合法 JSON 对象。';

  @override
  String get websitesSslAccountsValidationRequiredFields => '请补齐必填字段。';

  @override
  String get websitesSslAccountsValidationDomainsRequired => '域名不能为空。';

  @override
  String get websitesSslAccountsValidationTimeInvalid => '有效期必须大于 0。';

  @override
  String get websitesSslAccountsMissingId => '缺少账户 ID。';

  @override
  String get websitesSslAccountsMissingSslId => '缺少可续期的 SSL ID。';

  @override
  String get websitesSslAccountsRenewConfirmMessage => '确认立即续期该证书吗？';

  @override
  String get websitesSslAccountsDownloadSuccess => '已提交 CA 下载请求。';

  @override
  String websitesSslAccountsDeleteDnsMessage(String name) {
    return '确认删除 DNS 账户 $name 吗？';
  }

  @override
  String websitesSslAccountsDeleteAcmeMessage(String email) {
    return '确认删除 ACME 账户 $email 吗？';
  }

  @override
  String websitesSslAccountsDeleteCaMessage(String name) {
    return '确认删除 CA $name 吗？';
  }

  @override
  String get openrestyPageTitle => 'OpenResty';

  @override
  String get openrestyNotInstalledTitle => 'OpenResty 未安装';

  @override
  String get openrestyNotInstalledDescription =>
      'OpenResty 未安装或未就绪，请先在应用商店安装 OpenResty 后再管理网站';

  @override
  String get openrestyGoStore => '前往应用商店';

  @override
  String get openrestyTabStatus => '状态';

  @override
  String get openrestyTabHttps => 'HTTPS';

  @override
  String get openrestyTabModules => '模块';

  @override
  String get openrestyTabConfig => '配置';

  @override
  String get openrestyTabBuild => '构建';

  @override
  String get openrestyTabScope => '范围';

  @override
  String get openrestyBuildMirrorLabel => '构建镜像地址';

  @override
  String get openrestyBuildTaskIdLabel => '任务 ID';

  @override
  String get openrestyBuildAction => '构建 OpenResty';

  @override
  String get openrestyScopeLabel => '配置范围';

  @override
  String get openrestyScopeWebsiteIdLabel => '网站 ID（可选）';

  @override
  String get openrestyScopeLoad => '加载范围配置';

  @override
  String get openrestyScopeResultHint => '范围配置结果';

  @override
  String get openrestyAdvancedSourceEditorTooltip => '高级源码编辑器';

  @override
  String get openrestyRiskBannerTitle => '网关风险提示';

  @override
  String get openrestyRunningStatusLabel => '运行状态';

  @override
  String get openrestyBuildVersionLabel => '构建镜像';

  @override
  String get openrestyCoreSummaryLabel => '核心摘要';

  @override
  String get openrestyHttpsSummaryLabel => 'HTTPS 摘要';

  @override
  String get openrestyModulesSummaryLabel => '模块摘要';

  @override
  String get openrestyCurrentStateLabel => '当前状态';

  @override
  String get openrestyRejectHandshakeLabel => '拒绝握手';

  @override
  String get openrestyEditHttpsAction => '编辑 HTTPS';

  @override
  String get openrestyPreviewDiffAction => '预览差异';

  @override
  String get openrestyRollbackAction => '回滚';

  @override
  String get openrestyHttpsDiffPreviewTitle => 'HTTPS 差异预览';

  @override
  String get openrestyUnnamedModule => '未命名模块';

  @override
  String get openrestyNoModulesReturned => '网关未返回任何模块。';

  @override
  String get openrestyModuleDiffPreviewTitle => '模块差异预览';

  @override
  String get openrestyCurrentConfigLabel => '当前配置';

  @override
  String get openrestyAdvancedAction => '高级';

  @override
  String get openrestyConfigDiffPreviewTitle => '配置差异预览';

  @override
  String get openrestyBuildLastResultLabel => '最近结果';

  @override
  String get openrestyBuildNoRecentAction => '暂无最近构建操作';

  @override
  String get openrestyBuildStartAction => '开始构建';

  @override
  String get openrestyStatusNotRunningSummary => '未运行';

  @override
  String openrestyStatusRunningSummary(int active) {
    return '运行中 · $active 个活动连接';
  }

  @override
  String get openrestyHttpsEnabledSummary => 'HTTPS 已启用';

  @override
  String get openrestyHttpsDisabledSummary => 'HTTPS 已禁用';

  @override
  String openrestyModulesEnabledSummary(int enabled, int total) {
    return '已启用模块 $enabled/$total';
  }

  @override
  String get openrestyBuildNoMirrorConfigured => '未配置构建镜像地址';

  @override
  String get openrestyConfigNotLoaded => '配置未加载';

  @override
  String openrestyConfigLoadedSummary(int lines) {
    return '已加载 $lines 行';
  }

  @override
  String get openrestyDialogUpdateHttpsTitle => '更新 HTTPS';

  @override
  String get openrestyDialogEnableHttpsLabel => '启用 HTTPS';

  @override
  String get openrestyDialogRejectInvalidHandshakesLabel => '拒绝无效握手';

  @override
  String get openrestyDialogModuleTitleFallback => '模块';

  @override
  String get openrestyDialogEnableModuleLabel => '启用模块';

  @override
  String get openrestyDialogPackagesLabel => '依赖包';

  @override
  String get openrestyDialogParamsLabel => '参数';

  @override
  String get openrestyDialogScriptLabel => '脚本';

  @override
  String get openrestyDialogPreviewConfigTitle => '预览配置变更';

  @override
  String get openrestyDialogConfigSourceLabel => '配置源码';

  @override
  String get openrestyDialogStartBuildTitle => '开始构建 OpenResty';

  @override
  String get openrestyDialogBuildRiskHint => '构建会刷新网关二进制与模块依赖，请在生产节点执行前再次确认。';

  @override
  String get openrestyBuildSubmittedMessage => '构建请求已提交';

  @override
  String openrestyBuildSubmittedWithMirrorMessage(String mirror) {
    return '已使用镜像 $mirror 提交构建请求。';
  }

  @override
  String get openrestyRiskGatewayInactiveTitle => '网关未激活';

  @override
  String get openrestyRiskGatewayInactiveMessage => 'OpenResty 当前未上报活动连接。';

  @override
  String get openrestyRiskHttpsDisabledTitle => 'HTTPS 已禁用';

  @override
  String get openrestyRiskHttpsDisabledMessage => '禁用 HTTPS 会降低网关默认安全基线。';

  @override
  String get openrestyRiskNoModulesTitle => '未加载模块';

  @override
  String get openrestyRiskNoModulesMessage => 'OpenResty 模块列表为空，请检查构建与模块配置。';

  @override
  String get openrestyRiskBuildMirrorMissingTitle => '缺少构建镜像地址';

  @override
  String get openrestyRiskBuildMirrorMissingMessage => '当前未配置构建镜像地址，可能影响构建速度。';

  @override
  String get openrestyRiskRejectHandshakeTitle => '已启用拒绝握手';

  @override
  String get openrestyRiskRejectHandshakeMessage => '这可能阻止 TLS 协商配置不正确的客户端。';

  @override
  String get openrestyRiskModuleDisabledTitle => '模块已禁用';

  @override
  String openrestyRiskModuleDisabledMessage(String module) {
    return '禁用 $module 可能立即改变网关行为。';
  }

  @override
  String get openrestyRiskDependencyChangeTitle => '依赖变更';

  @override
  String openrestyRiskDependencyChangeMessage(String module) {
    return '依赖包或脚本变更可能为 $module 引入依赖冲突。';
  }

  @override
  String get openrestyRiskEmptyConfigTitle => '配置为空';

  @override
  String get openrestyRiskEmptyConfigMessage => '保存空配置会破坏当前网关配置。';

  @override
  String get openrestyRiskBraceMismatchTitle => '括号不匹配';

  @override
  String get openrestyRiskBraceMismatchMessage => '配置中可能存在未匹配的大括号，请先校验。';

  @override
  String get openrestyRiskMissingHttpBlockTitle => '缺少 http 块';

  @override
  String get openrestyRiskMissingHttpBlockMessage => '在配置源码中未检测到 http 块。';

  @override
  String get openrestyRiskTemporaryMarkersTitle => '存在临时标记';

  @override
  String get openrestyRiskTemporaryMarkersMessage => '配置中仍包含 TODO 或 FIXME 标记。';

  @override
  String get openrestyDiffLabelHttps => 'HTTPS';

  @override
  String get openrestyDiffLabelRejectHandshake => '拒绝握手';

  @override
  String get openrestyDiffLabelEnabled => '启用';

  @override
  String get openrestyDiffLabelPackages => '依赖包';

  @override
  String get openrestyDiffLabelParams => '参数';

  @override
  String get openrestyDiffLabelScript => '脚本';

  @override
  String get openrestyDiffLabelConfigSource => '配置源码';

  @override
  String get monitorNetworkLabel => '网络';

  @override
  String get monitorMetricCurrent => '当前';

  @override
  String get monitorMetricMin => '最小';

  @override
  String get monitorMetricAvg => '平均';

  @override
  String get monitorMetricMax => '最大';

  @override
  String get navServer => '服务器';

  @override
  String get navFiles => '文件';

  @override
  String get navSecurity => '安全';

  @override
  String get navSettings => '设置';

  @override
  String get hostNavScriptLibrary => '脚本库';

  @override
  String get hostNavDatabases => '数据库';

  @override
  String get hostNavCronJobs => '计划任务';

  @override
  String get hostNavBackups => '备份';

  @override
  String get hostNavHost => '主机';

  @override
  String get hostNavCommands => '命令库';

  @override
  String get hostNavLogs => '日志';

  @override
  String get hostNavGateway => '网关';

  @override
  String noServerSelectedTitle(String module) {
    return '$module 需要先选择服务器';
  }

  @override
  String get noServerSelectedDescription => '请先选择当前服务器，再进入该模块。';

  @override
  String get shellPinnedModulesTitle => '底部标签';

  @override
  String get shellPinnedModulesDescription => '选择 2 个模块固定到底部标签栏，其他模块保留在“更多”中。';

  @override
  String get shellPinnedModulesCustomize => '调整标签栏';

  @override
  String get shellPinnedModulesPrimary => '标签 1';

  @override
  String get shellPinnedModulesSecondary => '标签 2';

  @override
  String get moduleSubnavCustomize => '自定义分区';

  @override
  String moduleSubnavHint(int count) {
    return '前 $count 项固定显示，其余进入“更多”。';
  }

  @override
  String get moduleSubnavVisible => '直接显示';

  @override
  String get moduleSubnavHidden => '收纳到更多';

  @override
  String get serverPageTitle => '服务器';

  @override
  String get serverSearchHint => '请输入服务器名称或 IP';

  @override
  String get serverAdd => '添加';

  @override
  String get serverListEmptyTitle => '暂无服务器';

  @override
  String get serverListEmptyDesc => '先添加一个 1Panel 服务器开始使用。';

  @override
  String get serverOnline => '在线';

  @override
  String get serverOffline => '离线';

  @override
  String get serverCurrent => '当前';

  @override
  String get serverDefault => '默认';

  @override
  String get serverIpLabel => 'IP';

  @override
  String get serverCpuLabel => 'CPU';

  @override
  String get serverMemoryLabel => '内存';

  @override
  String get serverLoadLabel => '负载';

  @override
  String get serverDiskLabel => '磁盘';

  @override
  String get serverMetricsUnavailable => '监控数据暂不可用';

  @override
  String get serverUnreachable => '无法连接面板';

  @override
  String serverLatencyLabel(int ms) {
    return '响应 $ms 毫秒';
  }

  @override
  String get serverOpenDetail => '查看详情';

  @override
  String get serverDetailTitle => '服务器详情';

  @override
  String get serverModulesTitle => '功能模块';

  @override
  String get serverModuleDashboard => '概览';

  @override
  String get serverModuleApps => '应用';

  @override
  String get serverModuleContainers => '容器';

  @override
  String get serverModuleWebsites => '网站';

  @override
  String get serverModuleAi => 'AI';

  @override
  String get aiTabModels => '模型';

  @override
  String get aiTabGpu => 'GPU';

  @override
  String get aiTabModelDownloader => '模型下载';

  @override
  String get aiTabDomain => '域名';

  @override
  String get aiModelCreate => '创建模型';

  @override
  String get aiModelSync => '同步模型';

  @override
  String get aiModelRecreate => '重新创建模型';

  @override
  String get aiModelNameLabel => '模型名称';

  @override
  String get aiTaskIdOptional => '任务 ID（可选）';

  @override
  String get aiModelNameRequired => '请输入模型名称';

  @override
  String get aiForceDelete => '强制删除';

  @override
  String get aiOperationSuccess => '操作成功';

  @override
  String aiOperationFailed(String error) {
    return '操作失败：$error';
  }

  @override
  String get aiOperationResult => '操作结果';

  @override
  String get aiNoGpuData => '暂无 GPU 数据';

  @override
  String get aiFanSpeed => '风扇速度';

  @override
  String get aiPowerUsage => '功耗';

  @override
  String get aiPerformanceState => '性能状态';

  @override
  String get aiDomainHint => '配置 Ollama 域名绑定。请先填写应用安装 ID，再加载或提交绑定信息。';

  @override
  String get aiAppInstallIdLabel => '应用安装 ID';

  @override
  String get aiAppInstallIdRequired => '请输入应用安装 ID';

  @override
  String get aiIpAllowListLabel => 'IP 白名单';

  @override
  String get aiSslIdOptionalLabel => 'SSL ID（可选）';

  @override
  String get aiWebsiteIdOptionalLabel => '网站 ID（可选）';

  @override
  String get aiLoadBinding => '加载当前绑定';

  @override
  String get aiBindDomain => '绑定域名';

  @override
  String get aiCurrentBinding => '当前绑定';

  @override
  String get aiConnUrl => '连接地址';

  @override
  String get containerSystemProtectedNetwork => '系统网络不可删除';

  @override
  String get serverModuleDatabases => '数据库';

  @override
  String get serverModuleFirewall => '防火墙';

  @override
  String get databaseMysqlTab => 'MySQL';

  @override
  String get databasePostgresqlTab => 'PostgreSQL';

  @override
  String get databaseRedisTab => 'Redis';

  @override
  String get databaseRemoteTab => '远程';

  @override
  String get databaseRemoteUnbindAction => '解除绑定';

  @override
  String get databaseRemoteUnbindMessage => '从面板移除此连接，保留数据库和备份。';

  @override
  String get databaseRemoteUnbindInUse => '以下应用仍在使用此连接。';

  @override
  String get databaseRemoteUnbindServerChanged => '当前服务器已切换，请刷新数据库列表后重试。';

  @override
  String get databaseMongodbTab => 'MongoDB';

  @override
  String get databaseOverviewTitle => '概览';

  @override
  String get databaseGrantedUsersTitle => '授权用户';

  @override
  String get databaseGrantedUsersEmpty => '该数据库没有授权用户';

  @override
  String get databaseConfigTitle => '配置文件';

  @override
  String get databaseBaseInfoTitle => '基础信息';

  @override
  String get databaseStatusTitle => '状态';

  @override
  String get databaseVariablesTitle => '变量';

  @override
  String get databaseScopeLabel => '数据库范围';

  @override
  String get databaseFormBasicSectionTitle => '基本配置';

  @override
  String get databaseFormAdvancedSectionTitle => '高级设置';

  @override
  String get databaseEngineLabel => '引擎';

  @override
  String get databaseSourceLabel => '来源';

  @override
  String get databaseAddressLabel => '地址';

  @override
  String get databasePortLabel => '端口';

  @override
  String get databaseContainerLabel => '容器';

  @override
  String get databaseUsernameLabel => '用户名';

  @override
  String get databasePasswordLabel => '密码';

  @override
  String get databaseRemoteAccessLabel => '远程访问';

  @override
  String get databaseChangePasswordAction => '修改密码';

  @override
  String get databaseBindUserAction => '绑定用户';

  @override
  String get databaseTestConnectionAction => '测试连接';

  @override
  String get databaseRedisConfigTitle => 'Redis 配置';

  @override
  String get databaseRedisCliTitle => 'Redis 命令行';

  @override
  String get databaseRedisCliInstalled => 'Redis 命令行已就绪';

  @override
  String get databaseRedisCliMissing => 'Redis 命令行未安装';

  @override
  String get databaseRedisCliInstall => '安装';

  @override
  String get databaseRedisTimeoutLabel => '超时时间';

  @override
  String get databaseRedisMaxClientsLabel => '最大客户端数';

  @override
  String get databaseRedisPersistenceTitle => 'Redis 持久化';

  @override
  String get databaseRedisAppendOnlyLabel => '仅追加模式';

  @override
  String get databaseRedisSaveLabel => '保存策略';

  @override
  String get databaseManageTitle => '管理';

  @override
  String get databaseBackupsPageTitle => '备份';

  @override
  String get databaseUsersPageTitle => '用户';

  @override
  String get databaseBackupCreateAction => '创建备份';

  @override
  String get databaseBackupRestoreAction => '恢复备份';

  @override
  String get databaseBackupDeleteAction => '删除备份';

  @override
  String get databaseBackupSecretLabel => '压缩密码';

  @override
  String get databaseBackupEmpty => '暂无备份记录。';

  @override
  String get databaseBackupUnsupported => '当前数据库类型不支持备份。';

  @override
  String get databaseBackupRestoreConfirmMessage => '确定恢复此备份记录吗？现有数据可能被覆盖。';

  @override
  String get databaseBackupDeleteConfirmMessage => '确定删除此备份记录吗？此操作不可恢复。';

  @override
  String get databaseUserCurrentLabel => '当前用户';

  @override
  String get databaseUserPermissionLabel => '权限';

  @override
  String get databaseUserSuperUserLabel => '超级用户';

  @override
  String get databaseUserBindAction => '绑定用户';

  @override
  String get databaseUserPrivilegesAction => '更新权限';

  @override
  String get databaseUserNoBinding => '暂无已绑定用户信息。';

  @override
  String get databaseUserUnsupported => '当前数据库类型不支持用户管理。';

  @override
  String get databasePrivilegeUnavailable => '绑定用户后才可调整权限。';

  @override
  String get databaseTargetInstance => '目标实例';

  @override
  String get databaseTargetInstanceRequired => '请选择目标实例';

  @override
  String get databasePermission => '权限';

  @override
  String get databasePermissionIps => '允许的 IP';

  @override
  String get databasePermissionIpsHint => '使用逗号分隔，例如 192.168.0.0/16';

  @override
  String get databaseCharsetLabel => '字符集';

  @override
  String get databaseFormatLabel => '格式';

  @override
  String get databaseDbLabel => '数据库';

  @override
  String get firewallTabStatus => '状态';

  @override
  String get firewallTabRules => '规则';

  @override
  String get firewallTabIps => 'IP';

  @override
  String get firewallTabPorts => '端口';

  @override
  String get firewallNameLabel => '名称';

  @override
  String get firewallVersionLabel => '版本';

  @override
  String get firewallPingLabel => 'Ping';

  @override
  String get firewallPingEnabled => '已启用';

  @override
  String get firewallPingDisabled => '已禁用';

  @override
  String get firewallActiveLabel => '启用';

  @override
  String get firewallInitLabel => '已初始化';

  @override
  String get firewallBoundLabel => '已绑定';

  @override
  String get firewallProtocolLabel => '协议';

  @override
  String get firewallAddressLabel => '地址';

  @override
  String get firewallStrategyLabel => '策略';

  @override
  String get firewallPortLabel => '端口';

  @override
  String get firewallFamilyLabel => '族';

  @override
  String get firewallSourcePortLabel => '源端口';

  @override
  String get firewallDestinationPortLabel => '目标端口';

  @override
  String get firewallRuleDefaultTitle => '规则';

  @override
  String get firewallUnknownStrategy => '未知';

  @override
  String get firewallSourceLabel => '来源';

  @override
  String get firewallSourceAnywhere => '任意位置';

  @override
  String get firewallSourceAddress => '指定地址';

  @override
  String get firewallStrategyAccept => '允许';

  @override
  String get firewallStrategyDrop => '拒绝';

  @override
  String get firewallStrategyAll => '全部';

  @override
  String get firewallSearchHint => '按描述、地址或端口搜索';

  @override
  String get firewallRulesEmptyTitle => '暂无规则';

  @override
  String get firewallRulesEmptyHint => '点击右上角添加按钮，创建端口或 IP 访问规则。';

  @override
  String get firewallIpsEmptyTitle => '暂无 IP 规则';

  @override
  String get firewallIpsEmptyHint => '点击右上角添加按钮，添加需要封禁的 IP 地址。';

  @override
  String get firewallPortsEmptyTitle => '暂无端口规则';

  @override
  String get firewallPortsEmptyHint => '点击右上角添加按钮，放行需要开放的端口。';

  @override
  String get firewallSelectionModeEnable => '选择';

  @override
  String get firewallSelectionModeDisable => '完成';

  @override
  String get firewallBatchDeleteAction => '批量删除';

  @override
  String get firewallBatchAcceptAction => '批量允许';

  @override
  String get firewallBatchDropAction => '批量拒绝';

  @override
  String firewallSelectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String firewallDeleteSelectedConfirm(int count) {
    return '确定删除已选择的 $count 条规则吗？';
  }

  @override
  String get firewallCreatePortRuleAction => '创建端口规则';

  @override
  String get firewallCreateIpRuleAction => '创建 IP 规则';

  @override
  String get firewallCreateRuleAction => '创建规则';

  @override
  String get firewallRuleKindLabel => '规则类型';

  @override
  String get firewallDescriptionLabel => '描述';

  @override
  String get firewallRuleSectionTitle => '规则配置';

  @override
  String get firewallToggleStrategyAction => '切换策略';

  @override
  String firewallRuleActionsMenu(String target) {
    return '规则操作：$target';
  }

  @override
  String get firewallOperationConfirmTitle => '确认防火墙变更';

  @override
  String get firewallStartConfirmMessage => '确定启动防火墙服务吗？新规则会立即开始生效。';

  @override
  String get firewallStopConfirmMessage => '确定停止防火墙服务吗？这可能导致服务暴露在无包过滤状态下。';

  @override
  String get firewallRestartConfirmMessage => '确定重启防火墙服务吗？现有连接可能会短暂中断。';

  @override
  String get firewallAddressRequired => '请输入地址。';

  @override
  String get firewallPortRequired => '请输入端口。';

  @override
  String get firewallChainLabel => '链';

  @override
  String get firewallBindAction => '绑定';

  @override
  String get firewallUnbindAction => '解绑';

  @override
  String get firewallForwardStrategyToggleError => '转发规则不支持切换策略。';

  @override
  String get firewallTargetIPLabel => '目标 IP';

  @override
  String get firewallTargetPortLabel => '目标端口';

  @override
  String get firewallInterfaceLabel => '接口';

  @override
  String get serverModuleTerminal => '终端';

  @override
  String get serverModuleMonitoring => '监控';

  @override
  String get serverModuleFiles => '文件管理';

  @override
  String get serverInsightsTitle => '运行概览';

  @override
  String get serverActionsTitle => '快捷操作';

  @override
  String get serverActionRefresh => '刷新';

  @override
  String get serverActionSwitch => '切换服务器';

  @override
  String get serverActionSecurity => '安全';

  @override
  String get serverFormTitle => '添加服务器';

  @override
  String get serverFormEditTitle => '编辑服务器';

  @override
  String get serverFormKeepCredential => '留空可保留已保存的凭据';

  @override
  String get serverFormStorageError => '无法访问已保存的服务器配置。';

  @override
  String get serverPanelType => '面板类型';

  @override
  String serverPanelUnavailable(String type) {
    return '当前未安装 $type 面板适配器。';
  }

  @override
  String get serverFormName => '服务器名称';

  @override
  String get serverFormNameHint => '例如：生产环境';

  @override
  String get serverFormUrl => '服务器地址';

  @override
  String get serverFormUrlHint => '例如：https://panel.example.com';

  @override
  String get serverFormApiKey => 'API 密钥';

  @override
  String get serverFormApiKeyHint => '请输入 API 密钥';

  @override
  String get serverFormSaveConnect => '保存并继续';

  @override
  String get serverFormBasicSectionTitle => '基本配置';

  @override
  String get serverFormConnectionSectionTitle => '连接配置';

  @override
  String get serverFormTest => '测试连接';

  @override
  String get serverFormRequired => '该字段不能为空';

  @override
  String get serverFormSaveSuccess => '服务器已保存';

  @override
  String serverFormSaveFailed(String error) {
    return '保存服务器失败：$error';
  }

  @override
  String get serverDeleteConfirmTitle => '删除服务器';

  @override
  String serverDeleteConfirmMessage(String name) {
    return '确定删除服务器 $name 吗？';
  }

  @override
  String serverDeleteSuccess(String name) {
    return '已删除服务器 $name';
  }

  @override
  String serverDeleteFailed(String error) {
    return '删除服务器失败：$error';
  }

  @override
  String get serverFormTestHint => '连接测试可在 client 适配后接入。';

  @override
  String get serverTestSuccess => '连接成功';

  @override
  String get serverTestFailed => '连接失败';

  @override
  String get serverTestTesting => '正在测试连接...';

  @override
  String get serverMetricsAvailable => '监控数据已加载';

  @override
  String get serverTokenValidity => '接口密钥有效期';

  @override
  String get serverTokenValidityHint => '设置为0时不校验时间戳';

  @override
  String get serverFormApiKeyKeepHint => '留空则沿用已保存的密钥。';

  @override
  String get serverFormAllowInsecureTls => '忽略 TLS 证书校验';

  @override
  String get serverFormAllowInsecureTlsHint => '仅在可信的自签名或内网环境中启用。';

  @override
  String get serverFormMinutes => '分钟';

  @override
  String get filesPageTitle => '文件';

  @override
  String get filesPath => '路径';

  @override
  String get filesRoot => '根目录';

  @override
  String get filesNavigateUp => '返回上级';

  @override
  String get filesEmptyTitle => '此文件夹为空';

  @override
  String get filesEmptyDesc => '点击下方按钮创建新文件或文件夹。';

  @override
  String get filesActionUpload => '上传';

  @override
  String get filesActionNewFile => '新建文件';

  @override
  String get filesActionNewFolder => '新建文件夹';

  @override
  String get filesActionNew => '新建';

  @override
  String get filesActionOpen => '打开';

  @override
  String get filesActionDownload => '下载';

  @override
  String get filesActionRename => '重命名';

  @override
  String get filesActionCopy => '复制';

  @override
  String get filesActionMove => '移动';

  @override
  String get filesActionExtract => '解压';

  @override
  String get filesActionCompress => '压缩';

  @override
  String get filesActionDelete => '删除';

  @override
  String get filesActionSelectAll => '全选';

  @override
  String get filesActionDeselect => '取消选择';

  @override
  String get filesActionSort => '排序';

  @override
  String get filesActionSearch => '搜索';

  @override
  String get filesNameLabel => '名称';

  @override
  String get filesNameHint => '输入名称';

  @override
  String get filesTargetPath => '目标路径';

  @override
  String get filesTypeDirectory => '目录';

  @override
  String get filesSelected => '已选择';

  @override
  String filesSelectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String get filesSelectPath => '选择路径';

  @override
  String get filesCurrentFolder => '当前文件夹';

  @override
  String get filesNoSubfolders => '没有子文件夹';

  @override
  String get filesPathSelectorTitle => '选择目标路径';

  @override
  String get filesDeleteTitle => '删除文件';

  @override
  String filesDeleteConfirm(int count) {
    return '确定删除选中的 $count 个项目？';
  }

  @override
  String get filesSortByName => '按名称排序';

  @override
  String get filesSortBySize => '按大小排序';

  @override
  String get filesSortByDate => '按日期排序';

  @override
  String get filesSearchHint => '搜索文件';

  @override
  String get filesSearchClear => '清除';

  @override
  String get filesRecycleBin => '回收站';

  @override
  String get filesCopyFailed => '复制失败';

  @override
  String get filesMoveFailed => '移动失败';

  @override
  String get filesRenameFailed => '重命名失败';

  @override
  String get filesDeleteFailed => '删除失败';

  @override
  String get filesCompressFailed => '压缩失败';

  @override
  String get filesCompressing => '正在压缩文件，可在提示条中取消。';

  @override
  String get filesExtractFailed => '解压失败';

  @override
  String get filesDecompressing => '正在解压文件，可在提示条中取消。';

  @override
  String get filesCreateFailed => '创建失败';

  @override
  String get filesDownloadFailed => '下载失败';

  @override
  String get filesDownloadSuccess => '下载成功';

  @override
  String filesDownloadProgress(int progress) {
    return '下载中 $progress%';
  }

  @override
  String get filesDownloadCancelled => '下载已取消';

  @override
  String get filesDownloadDirectoryUnsupported => '目录不支持下载';

  @override
  String get filesMoveSuccess => '移动成功';

  @override
  String get filesMoveDestination => '目标目录';

  @override
  String get filesUploadSuccess => '上传成功';

  @override
  String get filesUploadFailed => '上传失败';

  @override
  String filesDownloadSaving(String path) {
    return '正在保存到: $path';
  }

  @override
  String get filesOperationSuccess => '操作成功';

  @override
  String get filesCompressType => '类型';

  @override
  String get filesUploadDeveloping => '上传功能需要进一步开发';

  @override
  String get commonCreate => '创建';

  @override
  String get commonName => '名称';

  @override
  String get commonUsername => '用户名';

  @override
  String get commonPassword => '密码';

  @override
  String get commonUrl => 'URL';

  @override
  String get commonDescription => '描述';

  @override
  String get commonContent => '内容';

  @override
  String get commonRepo => '仓库';

  @override
  String get commonTemplate => '模版';

  @override
  String get commonEditRepo => '编辑仓库';

  @override
  String get commonEditTemplate => '编辑模版';

  @override
  String get commonDeleteRepoConfirm => '确定要删除此仓库吗？';

  @override
  String get commonDeleteTemplateConfirm => '确定要删除此模版吗？';

  @override
  String get commonSearch => '搜索';

  @override
  String get commonPath => '路径';

  @override
  String get commonSelectDirectory => '选择目录';

  @override
  String get commonBrowseServerDirectory => '浏览服务器目录';

  @override
  String get commonParentDirectory => '上一级目录';

  @override
  String get commonNoSubdirectory => '该目录下没有子目录';

  @override
  String get commonDriver => '驱动';

  @override
  String get commonUnknownError => '未知错误';

  @override
  String get commonMegabyte => 'MB';

  @override
  String get commonHttp => 'HTTP';

  @override
  String get commonHttps => 'HTTPS';

  @override
  String get securityPageTitle => '安全';

  @override
  String get securityStatusTitle => 'MFA 状态';

  @override
  String get securityStatusEnabled => '已启用';

  @override
  String get securityStatusDisabled => '未启用';

  @override
  String get securitySecretLabel => '密钥';

  @override
  String get securityCodeLabel => '验证码';

  @override
  String get securityCodeHint => '输入 6 位验证码';

  @override
  String get securityLoadInfo => '加载 MFA 信息';

  @override
  String get securityBind => '绑定 MFA';

  @override
  String get securityBindSuccess => 'MFA 绑定请求已提交';

  @override
  String securityBindFailed(String error) {
    return '绑定 MFA 失败：$error';
  }

  @override
  String get securityMockNotice => '当前页面运行在 UI 适配模式，后续可直接接入 API client。';

  @override
  String get settingsPageTitle => '设置';

  @override
  String get settingsGeneral => '通用';

  @override
  String get settingsStorage => '存储';

  @override
  String get settingsSystem => '系统';

  @override
  String get settingsAppSectionTitle => '应用';

  @override
  String get settingsSupport => '支持与反馈';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageHint => '语言修改会立即生效，未指定时将跟随系统。';

  @override
  String get settingsLanguageRestartHint => '重启应用后生效。';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsUIRenderMode => '界面风格';

  @override
  String get settingsUIRenderModeNative => '原生界面';

  @override
  String get settingsUIRenderModeAppleGlass => 'Apple 原生界面 · 液态玻璃';

  @override
  String get settingsUIRenderModeAppleGlassDesc =>
      'iOS 和 macOS 26 或更新版本的导航与控件使用 Apple 液态玻璃。';

  @override
  String get settingsUIRenderModeLiquidGlass => 'MDUI3 液态玻璃';

  @override
  String get settingsUIRenderModeLiquidGlassDesc => '半透明导航栏带有玻璃效果。';

  @override
  String get settingsUIRenderModeMD3 => 'MDUI3';

  @override
  String get settingsUIRenderModeRestartHint => '切换到原生宿主已保存，正在启动原生界面。';

  @override
  String get settingsUIRenderModeSwitchApplied => '界面风格已切换，部分原生界面需重启应用后生效。';

  @override
  String get settingsUIRenderModeHostMissing =>
      '未找到原生宿主。请先执行构建：dotnet build windows/runner/native_host/OnePanelNativeHost/OnePanelNativeHost.csproj -c Debug';

  @override
  String get settingsUIRenderModeHostMissingStatus =>
      '原生宿主未就绪（未找到 OnePanelNativeHost.exe），本次启动已回退为 MDUI3。';

  @override
  String get settingsTheme => '主题';

  @override
  String get settingsThemeSubtitle => '浅色、深色与系统跟随';

  @override
  String get settingsAppLock => '应用锁';

  @override
  String get settingsAppLockDesc => '使用生物识别或设备凭据保护敏感模块';

  @override
  String get settingsServerManagement => '服务器管理';

  @override
  String get settingsServerManagementSubtitle => '添加、编辑和切换服务器连接。';

  @override
  String get settingsAppearanceLanguage => '外观与语言';

  @override
  String get settingsSecurityStorage => '安全与存储';

  @override
  String get settingsConnections => '服务器';

  @override
  String get settingsHelpAbout => '帮助与关于';

  @override
  String get settingsPreviewCache => '文件预览缓存';

  @override
  String get systemSettingsConnectionsSection => '网络与终端';

  @override
  String get settingsInvalidFolderName => '请输入有效的文件夹名称';

  @override
  String get settingsResetOnboarding => '下次启动时显示新手引导';

  @override
  String get settingsAbout => '关于';

  @override
  String get settingsAboutSubtitle => '版本信息、项目简介与官方链接';

  @override
  String get settingsFeedback => '反馈建议';

  @override
  String get settingsFeedbackCenterTitle => '反馈中心';

  @override
  String get settingsFeedbackCenterSubtitle => '日志管理与问题反馈入口';

  @override
  String get settingsFeedbackCenterIntro => '提交问题前建议先导出日志并补充复现步骤，这能显著提升定位效率。';

  @override
  String get settingsFeedbackGuideTitle => '反馈清单';

  @override
  String get settingsFeedbackGuideStep1 => '先确认问题可稳定复现，并记录关键操作路径。';

  @override
  String get settingsFeedbackGuideStep2 => '导出应用日志，附上异常时间点和渠道信息。';

  @override
  String get settingsFeedbackGuideStep3 => '说明“预期行为”和“实际行为”的差异。';

  @override
  String get settingsFeedbackIssueSubtitle => '在 GitHub Issues 提交 bug 或改进建议';

  @override
  String get settingsFeedbackCopyTemplate => '复制反馈模板';

  @override
  String get settingsFeedbackTemplateHint => '一键复制结构化模板，粘贴后直接填写';

  @override
  String get settingsFeedbackLogsTitle => '日志管理';

  @override
  String get settingsFeedbackLogExportWarningTitle => '导出日志与测试提示';

  @override
  String get settingsFeedbackLogExportWarningMessage =>
      '当前为面向公众测试与反馈收集的 Dev 版本，推荐使用内网 IP（内网 1Panel 服务器或虚拟机）进行测试以避免影响。\n\n系统已自动对日志中的公网 IP 等信息进行脱敏处理。请勿将日志随意发送给无关人员，并在反馈问题前自行检查是否还有其他敏感信息遗留。';

  @override
  String get settingsFeedbackLogExportConfirm => '确认导出';

  @override
  String get settingsFeedbackTemplateTitle => '问题概述';

  @override
  String get settingsFeedbackTemplateSummary => '现象描述';

  @override
  String get settingsFeedbackTemplateRepro => '复现步骤';

  @override
  String get settingsFeedbackTemplateExpected => '预期行为';

  @override
  String get settingsFeedbackTemplateActual => '实际行为';

  @override
  String get settingsFeedbackTemplateLogs => '日志与截图';

  @override
  String get settingsFeedbackTemplateEnvironment => '环境信息';

  @override
  String get settingsLegalCenterTitle => '法律文件';

  @override
  String get settingsLegalCenterSubtitle => '隐私、条款与开源许可信息';

  @override
  String get settingsLegalCenterIntro => '以下文档用于说明应用的数据处理、服务条款与开源依赖信息。';

  @override
  String get settingsLegalDocumentsTitle => '法律与合规文档';

  @override
  String get settingsLegalPrivacyPolicy => '隐私政策';

  @override
  String get settingsLegalTermsOfService => '服务条款';

  @override
  String get settingsLegalThirdPartyNotices => '第三方许可证声明';

  @override
  String get settingsLegalOpenSourceLicense => '项目开源许可证（GPL-3.0）';

  @override
  String get settingsLegalFlutterPackages => 'Flutter 依赖许可证列表';

  @override
  String get settingsMainlandSdkDisclosureTitle => '中国大陆第三方 SDK 披露';

  @override
  String get settingsMainlandSdkDisclosureSubtitle => '查看当前集成依赖与地区说明';

  @override
  String get settingsMainlandSdkDisclaimer => '本页展示已集成依赖的自动扫描结果，并预留地区合规说明。';

  @override
  String get settingsMainlandSdkNone => '当前未单独接入仅面向中国大陆的专有 SDK；如后续接入会在此更新。';

  @override
  String get settingsMainlandSdkAutoScanTitle => '自动扫描依赖清单';

  @override
  String get settingsMainlandSdkAutoScanEmpty => '未读取到依赖信息，请点击右上角刷新重试。';

  @override
  String get settingsFeedbackOpenFailed => '无法打开反馈页面。';

  @override
  String get settingsResetOnboardingDone => '下次启动时将显示新手引导';

  @override
  String get settingsCacheTitle => '文件与存储';

  @override
  String get settingsCacheStrategy => '缓存策略';

  @override
  String get settingsCacheStrategyHybrid => '混合模式';

  @override
  String get settingsCacheStrategyMemoryOnly => '仅内存';

  @override
  String get settingsCacheStrategyDiskOnly => '仅硬盘';

  @override
  String get settingsCacheMaxSize => '内存上限';

  @override
  String get settingsCacheStats => '缓存状态';

  @override
  String get settingsCacheItemCount => '缓存项数';

  @override
  String get settingsCacheCurrentSize => '当前大小';

  @override
  String get settingsCacheClear => '清除文件预览缓存';

  @override
  String get settingsCacheClearConfirm => '清除文件预览缓存？';

  @override
  String get settingsCacheClearConfirmMessage => '将清除本机缓存的文件预览。下次打开文件时将重新下载内容。';

  @override
  String get settingsCacheCleared => '文件预览缓存已清除';

  @override
  String get settingsCacheLimit => '缓存限制';

  @override
  String get settingsCacheStatus => '内存使用情况';

  @override
  String get settingsCacheStrategyHybridDesc => '内存+硬盘双缓存，体验最佳';

  @override
  String get settingsCacheStrategyMemoryOnlyDesc => '仅内存缓存，减少闪存损耗';

  @override
  String get settingsCacheStrategyDiskOnlyDesc => '仅硬盘缓存，支持离线查看';

  @override
  String get settingsCacheExpiration => '过期时间';

  @override
  String get settingsCacheExpirationUnit => '分钟';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get languageSystem => '系统';

  @override
  String get languageZh => '中文';

  @override
  String get languageEn => '英文';

  @override
  String get commonExperimental => '抢先体验';

  @override
  String get releaseChannelPreview => 'Dev';

  @override
  String get releaseChannelAlpha => 'Dev（Alpha）';

  @override
  String get releaseChannelBeta => 'Beta';

  @override
  String get releaseChannelPreRelease => 'Pre-Release';

  @override
  String get releaseChannelRelease => 'Release';

  @override
  String testingWarningDialogTitle(String channel) {
    return '$channel 风险提示';
  }

  @override
  String get testingWarningDialogBody => '当前版本用于测试与反馈收集，请在了解风险后继续。';

  @override
  String get testingWarningRiskUnstable => '版本可能不稳定，部分功能可能随时调整。';

  @override
  String get testingWarningRiskDataLoss => '测试期间可能出现数据丢失或配置异常，请提前备份。';

  @override
  String get testingWarningRiskNoProd => '请勿在生产服务器上参与测试。';

  @override
  String get testingWarningConsentText => '我已了解以上风险，并同意继续使用测试版本。';

  @override
  String get testingWarningExit => '退出应用';

  @override
  String get testingWarningContinue => '继续';

  @override
  String get testingWarningAgreeAndContinue => '同意并继续';

  @override
  String get onboardingSkip => '跳过';

  @override
  String get onboardingNext => '下一步';

  @override
  String get onboardingStart => '开始使用';

  @override
  String get onboardingTitle1 => '多面板服务器统一装进一个客户端';

  @override
  String get onboardingDesc1 =>
      '集中连接和管理 1Panel、DPanel 等多类面板服务器，常用运维操作不再分散在不同设备里。';

  @override
  String get onboardingTitle2 => '把常用运维入口放到手边';

  @override
  String get onboardingDesc2 => '查看状态、管理文件、容器、应用和网站，日常操作都能更快完成。';

  @override
  String get onboardingTitle3 => '切换更快，状态更清楚';

  @override
  String get onboardingDesc3 => '通过清晰的状态卡片和快捷入口，快速判断服务器情况并切换到目标机器。';

  @override
  String get onboardingTitle4 => '先连接第一台服务器';

  @override
  String get onboardingDesc4 => '选择面板类型并准备好服务器地址与凭据，连接后即可开始使用 KenPanel。';

  @override
  String get coachServerAddTitle => '先添加第一台服务器';

  @override
  String get coachServerAddDesc => '点击右上角添加按钮，填写服务器地址和 API Key 开始连接。';

  @override
  String get coachServerCardTitle => '从服务器卡片进入功能';

  @override
  String get coachServerCardDesc => '添加完成后，点击服务器卡片查看详情，并进入文件、容器、网站等功能。';

  @override
  String get aboutPageTitle => '关于 KenPanel';

  @override
  String get aboutBuildSectionTitle => '版本信息';

  @override
  String get aboutVersionLabel => '版本号';

  @override
  String get aboutBuildLabel => '构建号';

  @override
  String get aboutPackageNameLabel => '包名';

  @override
  String get aboutChannelLabel => '发布渠道';

  @override
  String get aboutBranchLabel => '来源分支';

  @override
  String get aboutCommitLabel => '提交 ID';

  @override
  String get aboutBuildDateLabel => '编译时间';

  @override
  String get aboutOfficialDomainLabel => '官方域名';

  @override
  String get aboutProjectSectionTitle => '项目简介';

  @override
  String get aboutProjectSummary =>
      'KenPanel 是面向 1Panel、DPanel 等主流 Linux 面板的第三方跨平台客户端，支持多环境统一管理并持续扩展社区面板适配。';

  @override
  String get aboutProjectFeatureList => '核心能力：多服务器管理、容器与文件操作、网站管理、终端访问、运行状态监控。';

  @override
  String get aboutFeedbackAction => '打开 GitHub Issues';

  @override
  String get aboutFeedbackHint => '欢迎反馈 bug、交互问题和建议，帮助我们继续打磨 KenPanel。';

  @override
  String get aboutReleaseNotesSectionTitle => '版本更新';

  @override
  String get aboutReleaseNotesBody => '可在 Releases 页面查看最新更新说明与变更记录。';

  @override
  String get aboutRepositorySectionTitle => '项目仓库';

  @override
  String get aboutLinkOpenAction => '打开链接';

  @override
  String get aboutRepositoryOpenAction => '打开仓库';

  @override
  String get aboutRepositoryHttpsLabel => 'HTTPS';

  @override
  String get aboutRepositorySshLabel => 'SSH';

  @override
  String get aboutReleaseAction => '查看 Releases';

  @override
  String get aboutLinkOpenFailed => '无法打开链接。';

  @override
  String get aboutExperimentalModulesTitle => '功能模块';

  @override
  String get aboutExperimentalModulesDescription => '服务器、网站、容器、数据库、防火墙、终端与监控。';

  @override
  String get aboutExperimentalModulesList =>
      '服务器 · 网站 · 容器 · 数据库 · 防火墙 · 终端 · 监控';

  @override
  String get dashboardTitle => '仪表盘';

  @override
  String get dashboardLoadFailedTitle => '加载失败';

  @override
  String get dashboardServerInfoTitle => '服务器信息';

  @override
  String get dashboardServerStatusOk => '运行正常';

  @override
  String get dashboardServerStatusConnecting => '连接中...';

  @override
  String get dashboardHostNameLabel => '主机名';

  @override
  String get dashboardOsLabel => '操作系统';

  @override
  String get dashboardUptimeLabel => '运行时间';

  @override
  String dashboardUptimeDaysHours(int days, int hours) {
    return '$days天 $hours小时';
  }

  @override
  String dashboardUptimeHours(int hours) {
    return '$hours小时';
  }

  @override
  String dashboardUptimeMinutes(int minutes) {
    return '$minutes分钟';
  }

  @override
  String dashboardUpdatedAt(String time) {
    return '更新时间：$time';
  }

  @override
  String get dashboardResourceTitle => '系统资源';

  @override
  String get dashboardCpuUsage => 'CPU 使用率';

  @override
  String get dashboardMemoryUsage => '内存使用率';

  @override
  String get dashboardDiskUsage => '磁盘使用率';

  @override
  String get dashboardQuickActionsTitle => '快捷操作';

  @override
  String get dashboardActionRestart => '重启服务器';

  @override
  String get dashboardActionUpdate => '系统更新';

  @override
  String get dashboardActionBackup => '创建备份';

  @override
  String get dashboardActionSecurity => '安全检查';

  @override
  String get dashboardRestartTitle => '重启服务器';

  @override
  String get dashboardRestartDesc => '确定要重启服务器吗？这将导致所有服务暂时不可用。';

  @override
  String get dashboardRestartSuccess => '重启请求已发送';

  @override
  String dashboardRestartFailed(String error) {
    return '重启失败：$error';
  }

  @override
  String get dashboardUpdateTitle => '系统更新';

  @override
  String get dashboardUpdateDesc => '现在开始系统更新吗？更新期间面板可能暂时不可用。';

  @override
  String get dashboardUpdateSuccess => '更新请求已发送';

  @override
  String dashboardUpdateFailed(String error) {
    return '更新失败：$error';
  }

  @override
  String get dashboardActivityTitle => '最近活动';

  @override
  String get dashboardActivityEmpty => '暂无活动记录';

  @override
  String dashboardActivityDaysAgo(int count) {
    return '$count天前';
  }

  @override
  String dashboardActivityHoursAgo(int count) {
    return '$count小时前';
  }

  @override
  String dashboardActivityMinutesAgo(int count) {
    return '$count分钟前';
  }

  @override
  String get dashboardActivityJustNow => '刚刚';

  @override
  String get dashboardTopProcessesTitle => '进程监控';

  @override
  String get dashboardCpuTab => 'CPU';

  @override
  String get dashboardMemoryTab => '内存';

  @override
  String get dashboardNoProcesses => '暂无进程数据';

  @override
  String get authLoginTitle => '1Panel 登录';

  @override
  String get authLoginSubtitle => '请输入您的登录凭据';

  @override
  String get authUsername => '用户名';

  @override
  String get authPassword => '密码';

  @override
  String get authCaptcha => '验证码';

  @override
  String get authLogin => '登录';

  @override
  String get authUsernameRequired => '请输入用户名';

  @override
  String get authPasswordRequired => '请输入密码';

  @override
  String get authCaptchaRequired => '请输入验证码';

  @override
  String get authMfaTitle => '双因素认证';

  @override
  String get authMfaDesc => '请输入您的认证器应用中的验证码';

  @override
  String get authMfaHint => '000000';

  @override
  String get authMfaVerify => '验证';

  @override
  String get authMfaCancel => '返回登录';

  @override
  String get authPasskeyLogin => '使用 Passkey 登录';

  @override
  String get authPasskeyUnsupported => 'Passkey 暂不可用';

  @override
  String get authDemoMode => '演示模式：部分功能受限';

  @override
  String get authLoginFailed => '登录失败';

  @override
  String get authLogoutSuccess => '已成功登出';

  @override
  String get appLockTitle => '应用锁';

  @override
  String get appLockDeviceAuthStatus => '设备认证能力';

  @override
  String get appLockDeviceAuthSupported => '当前设备支持生物识别或设备凭据';

  @override
  String get appLockDeviceAuthUnsupported => '当前设备不支持本地认证';

  @override
  String get appLockEnable => '启用应用锁';

  @override
  String get appLockEnableDesc => '打开受保护内容前需要本地认证';

  @override
  String get appLockLockOnAppOpen => '进入应用时要求解锁';

  @override
  String get appLockLockOnAppOpenDesc => '进入应用主页前先验证身份';

  @override
  String get appLockLockOnProtectedModule => '访问受保护模块时要求解锁';

  @override
  String get appLockLockOnProtectedModuleDesc => '仅对你选择的模块再次验证身份';

  @override
  String get appLockRelockAfterMinutes => '后台停留后重新上锁';

  @override
  String get appLockRelockAfterMinutesDesc => '回到前台后再次验证身份的时间';

  @override
  String get appLockBehaviorSection => '锁定行为';

  @override
  String appLockRelockAfterMinutesOption(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get appLockProtectedModules => '受保护模块';

  @override
  String get appLockProtectedModulesDesc => '选择需要再次验证身份的功能模块';

  @override
  String get appLockSelectAll => '全选';

  @override
  String get appLockClearAll => '清空';

  @override
  String get appLockNoProtectedModules => '当前未启用模块级保护。';

  @override
  String get appLockAuthFailed => '认证失败';

  @override
  String get appLockUnlockReasonEnable => '请验证身份以启用应用锁';

  @override
  String get appLockUnlockReasonDisable => '验证身份以关闭应用锁';

  @override
  String get appLockUnlockReasonAppOpen => '请验证身份以打开 KenPanel';

  @override
  String get appLockUnlockAction => '解锁应用';

  @override
  String appLockUnlockReasonModule(String module) {
    return '请验证身份以打开 $module';
  }

  @override
  String get coachDone => '我知道了';

  @override
  String get notFoundTitle => '页面不存在';

  @override
  String get notFoundDesc => '请求的页面不存在或已迁移。';

  @override
  String get legacyRouteRedirect => '该旧路由已跳转到新版主界面。';

  @override
  String get monitorDataPoints => '数据点数量';

  @override
  String monitorDataPointsCount(int count, String time) {
    return '$count个点 ($time)';
  }

  @override
  String get monitorRefreshInterval => '刷新间隔';

  @override
  String monitorSeconds(int count) {
    return '$count秒';
  }

  @override
  String monitorSecondsDefault(int count) {
    return '$count秒 (默认)';
  }

  @override
  String monitorMinute(int count) {
    return '$count分钟';
  }

  @override
  String monitorTimeMinutes(int count) {
    return '$count分钟';
  }

  @override
  String monitorTimeHours(int count) {
    return '$count小时';
  }

  @override
  String monitorDataPointsLabel(int count) {
    return '$count 个数据点';
  }

  @override
  String get monitorSettings => '监控设置';

  @override
  String get monitorChartSettings => '图表显示';

  @override
  String get monitorIntervalValidation => '请输入 10 到 43200 之间的整数';

  @override
  String get monitorRetentionValidation => '请输入大于零的整数';

  @override
  String get monitorEnable => '启用监控';

  @override
  String get monitorInterval => '监控间隔';

  @override
  String get monitorIntervalUnit => '秒';

  @override
  String get monitorRetention => '数据保留时间';

  @override
  String get monitorRetentionUnit => '天';

  @override
  String get monitorCleanData => '清除主机监控记录';

  @override
  String get monitorCleanConfirm => '确定永久删除这台服务器的主机监控记录吗？';

  @override
  String get monitorCleanSuccess => '监控数据清理成功';

  @override
  String get monitorCleanFailed => '清理监控数据失败';

  @override
  String get monitorSettingsSaved => '设置保存成功';

  @override
  String get monitorSettingsFailed => '保存设置失败';

  @override
  String get monitorGPU => 'GPU监控';

  @override
  String get monitorGPUName => '名称';

  @override
  String get monitorGPUUtilization => '利用率';

  @override
  String get monitorGPUMemory => '显存';

  @override
  String get monitorGPUTemperature => '温度';

  @override
  String get monitorGPUNotAvailable => 'GPU监控不可用';

  @override
  String get monitorTimeRange => '时间范围';

  @override
  String get monitorTimeRangeLast1h => '最近1小时';

  @override
  String get monitorTimeRangeLast6h => '最近6小时';

  @override
  String get monitorTimeRangeLast24h => '最近24小时';

  @override
  String get monitorTimeRangeLast7d => '最近7天';

  @override
  String get monitorTimeRangeCustom => '自定义';

  @override
  String get monitorTimeRangeFrom => '从';

  @override
  String get monitorTimeRangeTo => '到';

  @override
  String get systemSettingsTitle => '系统设置';

  @override
  String get systemSettingsRefresh => '刷新';

  @override
  String get systemSettingsLoadFailed => '加载设置失败';

  @override
  String get systemSettingsPanelSection => '面板设置';

  @override
  String get systemSettingsFileExportSection => '文件导出与下载';

  @override
  String get systemSettingsFileExportUsePicker => '保存文件时使用文件选择器';

  @override
  String get systemSettingsFileExportUsePickerDesc => '关闭时直接保存到默认下载目录（按子目录归类）';

  @override
  String get systemSettingsFileExportSubDirTitle => '默认子目录名';

  @override
  String get systemSettingsFileExportSubDirHelper =>
      '关闭选择器时使用，留空则直接保存到下载目录。默认 KenPanel';

  @override
  String fileSaveSuccessPicker(String displayName) {
    return '已保存为 $displayName';
  }

  @override
  String get fileSaveSuccessDownloads => '已保存到下载目录';

  @override
  String get fileSaveCancelled => '已取消保存';

  @override
  String get fileSavePrivateFallback => '文件选择器不可用，已保存到应用私有目录';

  @override
  String get filePickerUnavailable => '文件选择器不可用';

  @override
  String get systemSettingsPanelConfig => '面板配置';

  @override
  String get systemSettingsPanelConfigDesc => '面板名称、端口、绑定地址等';

  @override
  String get systemSettingsTerminal => '终端设置';

  @override
  String get systemSettingsTerminalDesc => '终端样式、字体、滚动等';

  @override
  String get systemSettingsSecuritySection => '安全设置';

  @override
  String get systemSettingsSecurityConfig => '安全配置';

  @override
  String get systemSettingsSecurityConfigDesc => 'MFA认证、访问控制等';

  @override
  String get systemSettingsDashboardMemo => '仪表盘备忘录';

  @override
  String get systemSettingsDashboardMemoHint => '写点备忘内容，展示在仪表盘...';

  @override
  String get systemSettingsAppLogsExportSubtitle => '导出本地应用调试日志';

  @override
  String get systemSettingsAppLogsPreviewButton => '导出预览';

  @override
  String get systemSettingsAppLogsPreviewSubtitle =>
      '查看最近 200 行日志，预览人读/AI Agent 格式';

  @override
  String get systemSettingsAppLogsPreviewTabHuman => '人读格式';

  @override
  String get systemSettingsAppLogsPreviewTabAi => 'AI Agent 格式';

  @override
  String get systemSettingsAppLogsPreviewSave => '保存此格式';

  @override
  String get systemSettingsAppLogsPreviewEmpty => '暂无日志';

  @override
  String get systemSettingsAppLogsPreviewLoading => '正在加载日志...';

  @override
  String get systemSettingsAppLogsLevelTitle => '应用日志级别';

  @override
  String get systemSettingsAppLogsLevelLocked => '当前渠道已锁定日志级别（强制 Debug）。';

  @override
  String get systemSettingsLogLevelTrace => '跟踪';

  @override
  String get systemSettingsLogLevelDebug => '调试';

  @override
  String get systemSettingsLogLevelInfo => '信息';

  @override
  String get systemSettingsLogLevelWarning => '警告';

  @override
  String get systemSettingsLogLevelError => '错误';

  @override
  String get systemSettingsLogLevelFatal => '致命';

  @override
  String get systemSettingsAppLogsClearSubtitle => '删除本地持久化日志文件';

  @override
  String get systemSettingsAppLogsClearTitle => '清理应用日志';

  @override
  String get systemSettingsAppLogsClearConfirm => '确定清理本地应用日志吗？此操作不可恢复。';

  @override
  String get systemSettingsAppLogsCleared => '应用日志已清理';

  @override
  String get systemSettingsApiKey => 'API密钥';

  @override
  String get systemSettingsBackupSection => '备份恢复';

  @override
  String get systemSettingsSnapshot => '快照管理';

  @override
  String get systemSettingsSnapshotDesc => '创建、恢复、删除系统快照';

  @override
  String get systemSettingsBackupAccountTitle => '备份账户';

  @override
  String get systemSettingsBackupAccountDesc => '管理备份存储账户';

  @override
  String get systemSettingsSystemSection => '系统信息';

  @override
  String get systemSettingsUpgrade => '系统升级';

  @override
  String get systemSettingsAbout => '关于';

  @override
  String get systemSettingsAboutDesc => '系统信息与版本';

  @override
  String systemSettingsLastUpdated(String time) {
    return '最后更新: $time';
  }

  @override
  String get systemSettingsPanelName => '1Panel面板';

  @override
  String get systemSettingsSystemVersion => '系统版本';

  @override
  String get systemSettingsMfaStatus => 'MFA状态';

  @override
  String get systemSettingsEnabled => '启用';

  @override
  String get systemSettingsDisabled => '禁用';

  @override
  String get systemSettingsApiKeyManage => 'API密钥管理';

  @override
  String get settingsPanelAccountSecurity => '面板账号安全';

  @override
  String get settingsPanelAccountSecurityDescription =>
      '在面板中管理密码、MFA、Passkey 和 API 密钥。';

  @override
  String get systemSettingsCurrentStatus => '当前状态';

  @override
  String get systemSettingsUnknown => '未知';

  @override
  String get systemSettingsApiKeyLabel => 'API密钥';

  @override
  String get systemSettingsNotSet => '未设置';

  @override
  String get systemSettingsGenerateNewKey => '生成新密钥';

  @override
  String get systemSettingsApiKeyGenerated => 'API密钥已生成';

  @override
  String get systemSettingsGenerateFailed => '生成失败';

  @override
  String get apiKeySettingsTitle => 'API密钥管理';

  @override
  String get apiKeySettingsStatus => '状态';

  @override
  String get apiKeySettingsEnabled => 'API接口';

  @override
  String get apiKeySettingsInfo => '密钥信息';

  @override
  String get apiKeySettingsKey => 'API密钥';

  @override
  String get apiKeySettingsIpWhitelist => 'IP白名单';

  @override
  String get apiKeySettingsValidityTime => '有效期';

  @override
  String get apiKeySettingsActions => '操作';

  @override
  String get apiKeySettingsRegenerate => '重新生成';

  @override
  String get apiKeySettingsRegenerateDesc => '生成新的API密钥';

  @override
  String get apiKeySettingsRegenerateConfirm => '确定要重新生成API密钥吗？旧密钥将立即失效。';

  @override
  String get apiKeySettingsRegenerateSuccess => 'API密钥已重新生成';

  @override
  String get apiKeySettingsEnable => '启用API';

  @override
  String get apiKeySettingsDisable => '禁用API';

  @override
  String get apiKeySettingsEnableConfirm => '确定要启用API接口吗？';

  @override
  String get apiKeySettingsDisableConfirm => '确定要禁用API接口吗？';

  @override
  String get commonCopied => '已复制到剪贴板';

  @override
  String get sslSettingsTitle => 'SSL证书管理';

  @override
  String get sslSettingsInfo => '证书信息';

  @override
  String get sslSettingsDomain => '域名';

  @override
  String get sslSettingsStatus => '状态';

  @override
  String get sslSettingsType => '类型';

  @override
  String get sslSettingsProvider => '提供商';

  @override
  String get sslSettingsExpiration => '过期时间';

  @override
  String get sslSettingsActions => '操作';

  @override
  String get sslSettingsUpload => '上传证书';

  @override
  String get sslSettingsUploadDesc => '上传SSL证书文件';

  @override
  String get sslSettingsDownload => '下载证书';

  @override
  String get sslSettingsDownloadDesc => '下载当前SSL证书';

  @override
  String get sslSettingsDownloadSuccess => '证书下载成功';

  @override
  String get sslSettingsCert => '证书内容';

  @override
  String get sslSettingsKey => '私钥内容';

  @override
  String get panelTlsTitle => '面板 TLS';

  @override
  String get panelTlsOverviewTitle => '概览';

  @override
  String get panelTlsCertificateTitle => '证书';

  @override
  String get panelTlsRiskTitle => '风险';

  @override
  String get panelTlsHistoryTitle => '历史';

  @override
  String get panelTlsUploadHint => '新证书在确认应用后生效。';

  @override
  String get panelTlsIssuerLabel => '签发者';

  @override
  String get panelTlsCertificatePathLabel => '证书路径';

  @override
  String get panelTlsKeyPathLabel => '私钥路径';

  @override
  String get panelTlsSerialNumberLabel => '序列号';

  @override
  String get panelTlsLastUpdatedLabel => '最近更新时间';

  @override
  String get panelTlsNoRecentActions => '暂无最近本地操作。';

  @override
  String get panelTlsUploadDialogTitle => '上传面板证书';

  @override
  String get panelTlsCertificatePemLabel => '证书 PEM';

  @override
  String get panelTlsPrivateKeyPemLabel => '私钥 PEM';

  @override
  String get panelTlsApplyUpdateTitle => '应用证书更新';

  @override
  String get panelTlsApplyUpdateMessage =>
      '应用所填证书和私钥，并启用面板 HTTPS。当前为混合访问模式时会保留该模式。';

  @override
  String get panelTlsDownloadDialogTitle => '下载面板证书';

  @override
  String get panelTlsDownloadDialogMessage => '将当前面板的公开证书保存为 server.crt。';

  @override
  String get panelTlsContinueAction => '继续';

  @override
  String panelTlsDownloadSuccess(int bytes) {
    return '已保存面板证书（$bytes 字节）';
  }

  @override
  String get panelTlsHealthHealthy => '健康';

  @override
  String get panelTlsHealthExpiringSoon => '即将到期';

  @override
  String get panelTlsHealthExpired => '已过期';

  @override
  String get panelTlsHealthUnknown => '未知';

  @override
  String get panelTlsRiskUnknownTitle => '证书到期时间未知';

  @override
  String get panelTlsRiskUnknownMessage => '无法解析面板证书的到期时间。';

  @override
  String get panelTlsRiskExpiredTitle => '证书已过期';

  @override
  String get panelTlsRiskExpiredMessage => '面板 TLS 证书已过期，请立即更换。';

  @override
  String get panelTlsRiskExpiringSoonTitle => '证书即将到期';

  @override
  String panelTlsRiskExpiringSoonMessage(int days) {
    return '面板 TLS 证书将在 $days 天后到期。';
  }

  @override
  String get panelTlsRiskSelfSignedTitle => '自签名证书';

  @override
  String get panelTlsRiskSelfSignedMessage => '自签名证书可能触发浏览器信任告警。';

  @override
  String get panelTlsValidationDomainRequired => '域名不能为空。';

  @override
  String get panelTlsValidationCertificateRequired => '证书内容不能为空。';

  @override
  String get panelTlsValidationCertificatePemRequired => '证书内容必须包含 PEM 证书块。';

  @override
  String get panelTlsValidationPrivateKeyRequired => '私钥内容不能为空。';

  @override
  String get panelTlsValidationPrivateKeyPemRequired => '私钥内容必须包含 PEM 私钥块。';

  @override
  String panelTlsHistoryLoaded(String domain) {
    return '已加载 $domain 的面板 TLS 状态';
  }

  @override
  String panelTlsHistoryUploaded(String domain) {
    return '已为 $domain 上传新的面板 TLS 证书';
  }

  @override
  String panelTlsHistoryDownloaded(int bytes) {
    return '已下载面板证书（$bytes 字节）';
  }

  @override
  String get upgradeTitle => '系统升级';

  @override
  String get upgradeCurrentVersion => '当前版本';

  @override
  String get upgradeCurrentVersionLabel => '当前系统版本';

  @override
  String get upgradeAvailableVersions => '可用版本';

  @override
  String get upgradeNoUpdates => '已是最新版本';

  @override
  String get upgradeLatest => '最新';

  @override
  String get upgradeConfirm => '确认升级';

  @override
  String upgradeConfirmMessage(Object version) {
    return '确定要升级到版本 $version 吗？';
  }

  @override
  String get upgradeDowngradeConfirm => '确认降级';

  @override
  String upgradeDowngradeMessage(Object version) {
    return '确定要降级到版本 $version 吗？降级可能会导致数据不兼容。';
  }

  @override
  String get upgradeButton => '升级';

  @override
  String get upgradeDowngradeButton => '降级';

  @override
  String get upgradeStarted => '升级已开始';

  @override
  String get upgradeViewNotes => '查看更新说明';

  @override
  String upgradeNotesTitle(Object version) {
    return '版本 $version 更新说明';
  }

  @override
  String get upgradeNotesLoading => '正在加载...';

  @override
  String get upgradeNotesEmpty => '暂无更新说明';

  @override
  String get upgradeNotesError => '加载失败';

  @override
  String get monitorSettingsTitle => '监控设置';

  @override
  String get monitorSettingsInterval => '监控间隔';

  @override
  String get monitorSettingsStoreDays => '数据保留天数';

  @override
  String get monitorSettingsEnable => '启用监控';

  @override
  String get systemSettingsCurrentVersion => '当前版本';

  @override
  String get systemSettingsCheckingUpdate => '正在检查更新...';

  @override
  String get systemSettingsClose => '关闭';

  @override
  String get panelSettingsTitle => '面板设置';

  @override
  String get panelSettingsBasicInfo => '基本信息';

  @override
  String get panelSettingsPanelName => '面板名称';

  @override
  String get panelSettingsVersion => '系统版本';

  @override
  String get panelSettingsPort => '监听端口';

  @override
  String get panelSettingsBindAddress => '绑定地址';

  @override
  String get panelSettingsAccessTitle => '面板访问';

  @override
  String get panelSettingsPortEditTitle => '修改监听端口';

  @override
  String get panelSettingsPortField => '新端口';

  @override
  String get panelSettingsPortInvalid => '请输入 1 到 65535 之间的端口';

  @override
  String get panelSettingsBindEditTitle => '修改绑定地址';

  @override
  String get panelSettingsBindField => '绑定地址';

  @override
  String get panelSettingsBindHint => '留空表示监听所有网卡';

  @override
  String get fileHistorySettingsTitle => '文件版本历史';

  @override
  String get fileHistorySettingsEnable => '保留文件历史版本';

  @override
  String get fileHistorySettingsMaxPerPath => '每个路径的版本数';

  @override
  String get fileHistorySettingsDiskQuota => '磁盘配额';

  @override
  String get fileHistorySettingsMaxPerPathLabel => '每个路径的版本数';

  @override
  String get fileHistorySettingsDiskQuotaLabel => '磁盘配额（MB）';

  @override
  String get fileHistorySettingsInvalidNumber => '请输入范围内的整数';

  @override
  String get terminalSettingsAiTitle => 'AI 助手';

  @override
  String get terminalSettingsAiEnable => '启用 AI 助手';

  @override
  String get terminalSettingsAiAccount => 'AI 账户';

  @override
  String get terminalSettingsAiAccountField => 'AI 账户 ID';

  @override
  String get terminalSettingsAiPrefix => '命令前缀';

  @override
  String get terminalSettingsAiPrefixField => 'AI 命令前追加的前缀';

  @override
  String get terminalSettingsAiRiskCommands => '风险命令';

  @override
  String get terminalSettingsAiRiskCommandsField => '需要确认的命令';

  @override
  String get filesAiSettingsTitle => '文件 AI 助手';

  @override
  String get filesAiSettingsEnable => '启用文件 AI 助手';

  @override
  String get filesAiSettingsAccount => 'AI 账户';

  @override
  String get filesAiSettingsAccountField => 'AI 账户 ID';

  @override
  String get terminalSettingsTestSavedConnection => '测试已保存的连接';

  @override
  String get terminalSettingsConnectionOk => '本地连接可用';

  @override
  String get terminalSettingsConnectionFailed => '本地连接失败';

  @override
  String get panelSettingsInterface => '界面设置';

  @override
  String get panelSettingsTheme => '主题';

  @override
  String get panelSettingsLanguage => '语言';

  @override
  String get panelSettingsMenuTabs => '菜单标签';

  @override
  String get panelSettingsAdvanced => '高级设置';

  @override
  String get panelSettingsDeveloperMode => '开发者模式';

  @override
  String get panelSettingsIpv6 => 'IPv6';

  @override
  String get panelSettingsSessionTimeout => '会话超时';

  @override
  String panelSettingsMinutes(String count) {
    return '$count 分钟';
  }

  @override
  String get terminalSettingsTitle => '终端设置';

  @override
  String get terminalSettingsDisplay => '显示设置';

  @override
  String get terminalSettingsCursorStyle => '光标样式';

  @override
  String get terminalSettingsCursorBlink => '光标闪烁';

  @override
  String get terminalSettingsFontSize => '字体大小';

  @override
  String get terminalSettingsScroll => '滚动设置';

  @override
  String get terminalSettingsScrollSensitivity => '滚动灵敏度';

  @override
  String get terminalSettingsScrollback => '滚动缓冲区';

  @override
  String get terminalSettingsStyle => '样式设置';

  @override
  String get terminalSettingsLineHeight => '行高';

  @override
  String get terminalSettingsLetterSpacing => '字母间距';

  @override
  String get terminalSettingsFontFamily => '字体族';

  @override
  String get terminalSettingsBackgroundColor => '背景色';

  @override
  String get terminalSettingsForegroundColor => '前景色';

  @override
  String get terminalSettingsDefaultLocalConnection => '默认本地连接';

  @override
  String get terminalSettingsShowLocalByDefault => '默认显示本地会话';

  @override
  String get terminalSettingsCurrentConnection => '当前连接';

  @override
  String get terminalSettingsPreview => '预览';

  @override
  String get terminalSettingsFontFamilyHint => '选择一个或多个等宽字体用于终端渲染。';

  @override
  String get terminalSettingsCursorBlock => '块状';

  @override
  String get terminalSettingsCursorUnderline => '下划线';

  @override
  String get terminalSettingsCursorBar => '竖线';

  @override
  String get terminalSettingsConnectionSetup => '连接设置';

  @override
  String get terminalSettingsTestConnection => '测试连接';

  @override
  String get terminalSettingsConnectionAuthMode => '认证方式';

  @override
  String get terminalSettingsConnectionPassword => '密码';

  @override
  String get terminalSettingsConnectionPrivateKey => '私钥';

  @override
  String get terminalSettingsConnectionPassPhrase => '口令';

  @override
  String get securitySettingsTitle => '安全设置';

  @override
  String get securitySettingsPasswordSection => '密码管理';

  @override
  String get securitySettingsChangePassword => '修改密码';

  @override
  String get securitySettingsChangePasswordDesc => '修改登录密码';

  @override
  String get securitySettingsOldPassword => '当前密码';

  @override
  String get securitySettingsNewPassword => '新密码';

  @override
  String get securitySettingsConfirmPassword => '确认密码';

  @override
  String get securitySettingsPasswordMismatch => '两次密码输入不一致';

  @override
  String get securitySettingsMfaSection => 'MFA认证';

  @override
  String get securitySettingsMfaStatus => 'MFA状态';

  @override
  String get securitySettingsMfaBind => '绑定MFA';

  @override
  String get securitySettingsMfaUnbind => '解绑MFA';

  @override
  String get securitySettingsMfaUnbindDesc => '解绑后将无法使用MFA认证，确定要解绑吗？';

  @override
  String get securitySettingsMfaScanQr => '请使用认证器APP扫描二维码';

  @override
  String securitySettingsMfaSecret(Object secret) {
    return '密钥: $secret';
  }

  @override
  String get securitySettingsMfaCode => '验证码';

  @override
  String get securitySettingsUnbindMfa => '解绑MFA';

  @override
  String get securitySettingsPasskeySection => 'Passkey';

  @override
  String get securitySettingsPasskeyRegister => '注册 Passkey';

  @override
  String get securitySettingsPasskeyRegisterDesc => '在当前设备创建新的 Passkey';

  @override
  String get securitySettingsPasskeyUnsupported => '当前不支持 Passkey';

  @override
  String get securitySettingsPasskeyUnsupportedDesc => '当前平台或浏览器暂不支持 Passkey。';

  @override
  String get securitySettingsPasskeyEmpty => '暂无 Passkey';

  @override
  String get securitySettingsPasskeyCreatedAt => '创建时间';

  @override
  String get securitySettingsPasskeyLastUsedAt => '最近使用';

  @override
  String get securitySettingsPasskeyName => 'Passkey 名称';

  @override
  String get securitySettingsPasskeyNameHint => '例如：我的 iPhone / 工作电脑';

  @override
  String get securitySettingsPasskeyDeleteTitle => '删除 Passkey';

  @override
  String securitySettingsPasskeyDeleteMessage(String name) {
    return '确认删除 Passkey \"$name\" 吗？此操作不可撤销。';
  }

  @override
  String get securitySettingsAccessControl => '访问控制';

  @override
  String get securitySettingsSecurityEntrance => '安全入口';

  @override
  String get securitySettingsBindDomain => '绑定域名';

  @override
  String get securitySettingsAllowIPs => '允许IP列表';

  @override
  String get securitySettingsPasswordPolicy => '密码策略';

  @override
  String get securitySettingsComplexityVerification => '复杂度验证';

  @override
  String get securitySettingsExpirationDays => '过期天数';

  @override
  String get securitySettingsEnableMfa => '启用MFA';

  @override
  String get securitySettingsDisableMfa => '禁用MFA';

  @override
  String get securitySettingsEnableMfaConfirm => '确定要启用MFA认证吗？';

  @override
  String get securitySettingsDisableMfaConfirm => '确定要禁用MFA认证吗？';

  @override
  String get securitySettingsEnterMfaCode => '请输入MFA验证码';

  @override
  String get securitySettingsVerifyCode => '验证码';

  @override
  String get securitySettingsMfaCodeHint => '请输入6位验证码';

  @override
  String get securitySettingsMfaUnbound => 'MFA已解绑';

  @override
  String get securitySettingsUnbindFailed => '解绑失败';

  @override
  String get snapshotTitle => '快照管理';

  @override
  String get snapshotCreate => '创建快照';

  @override
  String get snapshotEmpty => '暂无快照';

  @override
  String get snapshotCreatedAt => '创建时间';

  @override
  String get snapshotDescription => '描述';

  @override
  String get snapshotRecover => '恢复';

  @override
  String get snapshotDownload => '下载';

  @override
  String get snapshotDelete => '删除';

  @override
  String get snapshotImport => '导入快照';

  @override
  String get snapshotRollback => '回滚';

  @override
  String get snapshotEditDesc => '编辑描述';

  @override
  String get snapshotEnterDesc => '请输入快照描述（可选）';

  @override
  String get snapshotDescLabel => '描述';

  @override
  String get snapshotDescHint => '请输入快照描述';

  @override
  String get snapshotCreateSuccess => '快照创建成功';

  @override
  String get snapshotCreateFailed => '快照创建失败';

  @override
  String get snapshotImportTitle => '导入快照';

  @override
  String get snapshotImportPath => '快照文件路径';

  @override
  String get snapshotImportPathHint => '请输入快照文件路径';

  @override
  String get snapshotImportSuccess => '快照导入成功';

  @override
  String get snapshotImportFailed => '快照导入失败';

  @override
  String get snapshotRollbackTitle => '回滚快照';

  @override
  String get snapshotRollbackConfirm => '确定要回滚到此快照吗？回滚后当前配置将被覆盖。';

  @override
  String get snapshotRollbackSuccess => '快照回滚成功';

  @override
  String get snapshotRollbackFailed => '快照回滚失败';

  @override
  String get snapshotEditDescTitle => '编辑快照描述';

  @override
  String get snapshotEditDescSuccess => '描述更新成功';

  @override
  String get snapshotEditDescFailed => '描述更新失败';

  @override
  String get snapshotRecoverTitle => '恢复快照';

  @override
  String get snapshotRecoverConfirm => '确定要恢复此快照吗？恢复后当前配置将被覆盖。';

  @override
  String get snapshotRecoverSuccess => '快照恢复成功';

  @override
  String get snapshotRecoverFailed => '快照恢复失败';

  @override
  String get snapshotDeleteTitle => '删除快照';

  @override
  String get snapshotDeleteConfirm => '确定要删除选中的快照吗？此操作不可恢复。';

  @override
  String get snapshotDeleteSuccess => '快照删除成功';

  @override
  String get snapshotDeleteFailed => '快照删除失败';

  @override
  String get snapshotLoadFailed => '加载快照列表失败';

  @override
  String snapshotLoadFailedWithError(String error) {
    return '加载快照列表失败: $error';
  }

  @override
  String get snapshotBackupAccountLoadFailed => '加载备份账户失败';

  @override
  String get snapshotNoBackupAccountHint => '没有可用的备份账户，请先在备份账户管理中添加备份账户';

  @override
  String get snapshotBackupAccountLabel => '备份账户';

  @override
  String get snapshotCreateErrorTitle => '创建快照失败';

  @override
  String get snapshotImportErrorTitle => '导入快照失败';

  @override
  String get snapshotRecoverErrorTitle => '恢复快照失败';

  @override
  String get snapshotRollbackErrorTitle => '回滚快照失败';

  @override
  String get snapshotEditDescErrorTitle => '更新描述失败';

  @override
  String get snapshotDeleteErrorTitle => '删除快照失败';

  @override
  String get proxySettingsTitle => '代理设置';

  @override
  String get proxySettingsEnable => '启用代理';

  @override
  String get proxySettingsConnectionSection => '代理服务器';

  @override
  String get proxySettingsType => '代理类型';

  @override
  String get proxySettingsHttp => 'HTTP代理';

  @override
  String get proxySettingsHttps => 'HTTPS代理';

  @override
  String get proxySettingsHost => '代理地址';

  @override
  String get proxySettingsPort => '代理端口';

  @override
  String get proxySettingsUser => '用户名';

  @override
  String get proxySettingsPassword => '密码';

  @override
  String get proxySettingsSaved => '代理设置已保存';

  @override
  String get proxySettingsFailed => '保存失败';

  @override
  String get bindSettingsTitle => '绑定地址';

  @override
  String get bindSettingsAddress => '绑定地址';

  @override
  String get bindSettingsPort => '面板端口';

  @override
  String get bindSettingsSaved => '绑定设置已保存';

  @override
  String get bindSettingsFailed => '保存失败';

  @override
  String get serverModuleSystemSettings => '系统设置';

  @override
  String get filesFavorites => '收藏夹';

  @override
  String get filesFavoritesEmpty => '暂无收藏';

  @override
  String get filesFavoritesEmptyDesc => '长按文件或文件夹可添加到收藏夹';

  @override
  String get filesAddToFavorites => '添加到收藏夹';

  @override
  String get filesRemoveFromFavorites => '取消收藏';

  @override
  String get filesFavoritesAdded => '已添加到收藏夹';

  @override
  String get filesFavoritesRemoved => '已从收藏夹移除';

  @override
  String get filesNavigateToFolder => '跳转到所在目录';

  @override
  String get filesFavoritesLoadFailed => '加载收藏夹失败';

  @override
  String get filesPermissionTitle => '权限管理';

  @override
  String get filesPermissionMode => '权限模式';

  @override
  String get filesPermissionOwner => '所有者';

  @override
  String get filesPermissionGroup => '所属组';

  @override
  String get filesPermissionRead => '读取';

  @override
  String get filesPermissionWrite => '写入';

  @override
  String get filesPermissionExecute => '执行';

  @override
  String get filesPermissionOwnerLabel => '所有者权限';

  @override
  String get filesPermissionGroupLabel => '组权限';

  @override
  String get filesPermissionOtherLabel => '其他权限';

  @override
  String get filesPermissionRecursive => '递归应用到子目录';

  @override
  String get filesPermissionUser => '用户';

  @override
  String get filesPermissionUserHint => '选择用户';

  @override
  String get filesPermissionGroupHint => '选择组';

  @override
  String get filesPermissionChangeOwner => '修改所有者';

  @override
  String get filesPermissionChangeMode => '修改权限';

  @override
  String get filesPermissionSuccess => '权限修改成功';

  @override
  String get transferListTitle => '传输列表';

  @override
  String get transferClearCompleted => '清除已完成';

  @override
  String get transferEmpty => '暂无传输任务';

  @override
  String get transferBackgroundDownloadUnsupported => '当前平台暂不支持后台下载';

  @override
  String get transferStatusRunning => '传输中';

  @override
  String get transferStatusPaused => '已暂停';

  @override
  String get transferStatusCompleted => '已完成';

  @override
  String get transferStatusFailed => '失败';

  @override
  String get transferStatusCancelled => '已取消';

  @override
  String get transferStatusPending => '等待中';

  @override
  String get transferUploading => '上传中';

  @override
  String get transferDownloading => '下载中';

  @override
  String get transferChunks => '分块';

  @override
  String get transferSpeed => '速度';

  @override
  String get transferEta => '剩余时间';

  @override
  String get filesPermissionFailed => '权限修改失败';

  @override
  String get filesPermissionLoadFailed => '加载权限信息失败';

  @override
  String get filesPermissionOctal => '八进制表示';

  @override
  String get filesPreviewTitle => '文件预览';

  @override
  String get filesEditorTitle => '编辑文件';

  @override
  String get filesPreviewLoading => '加载中...';

  @override
  String get filesPreviewError => '加载失败';

  @override
  String get filesPreviewUnsupported => '不支持预览此文件类型';

  @override
  String get filesEditorSave => '保存';

  @override
  String get filesEditorSaved => '已保存';

  @override
  String get filesEditorUnsaved => '未保存';

  @override
  String get filesEditorDiscardChanges => '放弃修改';

  @override
  String get filesEditorSaving => '保存中...';

  @override
  String get filesEditorEncoding => '编码';

  @override
  String get filesEditorLineNumbers => '行号';

  @override
  String get filesEditorWordWrap => '自动换行';

  @override
  String get filesGoToLine => '跳转行';

  @override
  String get filesLineNumber => '行号';

  @override
  String get filesReload => '重新加载';

  @override
  String get filesEditorReloadConfirm => '切换编码将重新加载文件内容，未保存修改将丢失，是否继续？';

  @override
  String get filesEncodingConvert => '转换编码';

  @override
  String get filesConvertLogs => '转换记录';

  @override
  String get filesConvertLogsEmpty => '没有转换记录';

  @override
  String get filesEncodingFrom => '源编码';

  @override
  String get filesEncodingTo => '目标编码';

  @override
  String get filesEncodingBackup => '备份原文件';

  @override
  String get filesEncodingConvertDone => '编码转换成功';

  @override
  String get filesEncodingConvertFailed => '编码转换失败';

  @override
  String get filesEncodingLog => '转换日志';

  @override
  String get filesEncodingLogEmpty => '暂无日志';

  @override
  String get filesPreviewImage => '图片预览';

  @override
  String get filesPreviewCode => '代码预览';

  @override
  String get filesPreviewText => '文本预览';

  @override
  String get filesEditFile => '编辑文件';

  @override
  String get filesActionWgetDownload => '远程下载';

  @override
  String get filesWgetUrl => '下载地址';

  @override
  String get filesWgetUrlHint => '请输入文件URL';

  @override
  String get filesWgetFilename => '文件名';

  @override
  String get filesWgetFilenameHint => '留空则使用URL中的文件名';

  @override
  String get filesWgetOverwrite => '覆盖已存在的文件';

  @override
  String get filesWgetDownload => '开始下载';

  @override
  String filesWgetSuccess(String path) {
    return '下载成功: $path';
  }

  @override
  String get filesWgetFailed => '下载失败';

  @override
  String get recycleBinRestore => '恢复';

  @override
  String recycleBinRestoreConfirm(int count) {
    return '确定要恢复选中的 $count 个文件吗？';
  }

  @override
  String get recycleBinRestoreSuccess => '文件恢复成功';

  @override
  String get recycleBinRestoreFailed => '恢复文件失败';

  @override
  String recycleBinRestoreSingleConfirm(String name) {
    return '确定要恢复 \"$name\" 吗？';
  }

  @override
  String get recycleBinDeletePermanently => '彻底删除';

  @override
  String recycleBinDeletePermanentlyConfirm(int count) {
    return '确定要彻底删除选中的 $count 个文件吗？此操作无法撤销。';
  }

  @override
  String get recycleBinDeletePermanentlySuccess => '文件已彻底删除';

  @override
  String get recycleBinDeletePermanentlyFailed => '彻底删除文件失败';

  @override
  String recycleBinDeletePermanentlySingleConfirm(String name) {
    return '确定要彻底删除 \"$name\" 吗？此操作无法撤销。';
  }

  @override
  String get recycleBinClear => '清空回收站';

  @override
  String get recycleBinClearConfirm => '确定要清空回收站吗？所有文件将被永久删除。';

  @override
  String get recycleBinClearSuccess => '回收站已清空';

  @override
  String get recycleBinClearFailed => '清空回收站失败';

  @override
  String get recycleBinSearch => '搜索文件';

  @override
  String get recycleBinEmpty => '回收站为空';

  @override
  String get recycleBinNoResults => '未找到文件';

  @override
  String get recycleBinSourcePath => '原路径';

  @override
  String get transferManagerTitle => '传输管理';

  @override
  String get transferFilterAll => '全部';

  @override
  String get transferFilterUploading => '上传中';

  @override
  String get transferFilterDownloading => '下载中';

  @override
  String get transferSortNewest => '最新';

  @override
  String get transferSortOldest => '最旧';

  @override
  String get transferSortName => '名称';

  @override
  String get transferSortSize => '大小';

  @override
  String get transferTabActive => '进行中';

  @override
  String get transferTabPending => '等待中';

  @override
  String get transferTabCompleted => '已完成';

  @override
  String get transferFileNotFound => '文件不存在';

  @override
  String get transferFileAlreadyDownloaded => '文件已下载完成，无需重试';

  @override
  String get transferFileLocationOpened => '已打开文件位置';

  @override
  String get transferOpenFileError => '打开文件失败';

  @override
  String get transferOpenFile => '打开文件';

  @override
  String get transferOpenDownloadedFileUnsupported => '当前平台暂不支持直接打开已下载文件';

  @override
  String get transferClearTitle => '清除已完成任务';

  @override
  String get transferClearConfirm => '确定要清除所有已完成的传输任务吗？';

  @override
  String get transferPause => '暂停';

  @override
  String get transferCancel => '取消';

  @override
  String get transferResume => '继续';

  @override
  String get transferOpenLocation => '打开位置';

  @override
  String get transferOpenDownloadsFolder => '打开下载目录';

  @override
  String get transferCopyPath => '复制路径';

  @override
  String get transferCopyDirectoryPath => '复制目录路径';

  @override
  String get transferDownloads => '下载';

  @override
  String get transferUploads => '上传';

  @override
  String get transferSettings => '设置';

  @override
  String get transferSettingsTitle => '传输设置';

  @override
  String get transferHistoryRetentionHint => '历史记录保留天数（超过天数自动清理）';

  @override
  String transferHistoryDays(int days) {
    return '$days天';
  }

  @override
  String get transferHistorySaved => '设置已保存';

  @override
  String get largeFileDownloadTitle => '大文件下载';

  @override
  String get largeFileDownloadHint => '文件较大，已添加到后台下载队列';

  @override
  String get largeFileDownloadView => '查看下载';

  @override
  String get permissionRequired => '需要权限';

  @override
  String get permissionStorageRequired => '需要存储权限才能保存文件';

  @override
  String get permissionGoToSettings => '去设置';

  @override
  String get fileSaveSuccess => '文件已保存';

  @override
  String get fileSaveFailed => '保存文件失败';

  @override
  String fileSaveLocation(String path) {
    return '保存位置: $path';
  }

  @override
  String get filesPropertiesTitle => '文件属性';

  @override
  String get filesCreatedLabel => '创建时间';

  @override
  String get filesModifiedLabel => '修改时间';

  @override
  String get filesAccessedLabel => '访问时间';

  @override
  String get filesCreateLinkTitle => '创建链接';

  @override
  String get filesLinkNameLabel => '链接名称';

  @override
  String get filesLinkTypeLabel => '链接类型';

  @override
  String get filesLinkTypeSymbolic => '符号链接';

  @override
  String get filesLinkTypeHard => '硬链接';

  @override
  String get filesLinkPath => '目标路径';

  @override
  String get filesContentSearch => '内容搜索';

  @override
  String get filesContentSearchHint => '搜索内容';

  @override
  String get filesUploadHistory => '上传历史';

  @override
  String get filesMounts => '挂载点';

  @override
  String get filesActionUp => '返回上级';

  @override
  String get commonError => '发生错误';

  @override
  String get commonCreateSuccess => '创建成功';

  @override
  String get commonCopySuccess => '复制成功';

  @override
  String get appStoreTitle => '应用商店';

  @override
  String get appStoreInstalledBadge => '已安装';

  @override
  String get appsPageTitle => '应用管理';

  @override
  String get appsInstalledEmptyDescription => '尚未安装应用，前往应用商店安装。';

  @override
  String get appStoreInstall => '安装';

  @override
  String get appStoreInstalled => '已安装';

  @override
  String get appStoreUpdate => '更新';

  @override
  String get appStoreUpdatable => '可更新';

  @override
  String get appStoreUpdatesEmptyTitle => '暂无可更新应用';

  @override
  String get appStoreUpdatesEmptyDesc => '所有已安装应用均为最新版本。';

  @override
  String get appStoreAllCategories => '全部';

  @override
  String get appDetailSpecsTitle => '应用规格';

  @override
  String get appDetailKeyLabel => '应用标识';

  @override
  String get appDetailArchLabel => '支持架构';

  @override
  String get appDetailMemoryLabel => '建议内存';

  @override
  String get appDetailGpuLabel => 'GPU 支持';

  @override
  String get appDetailLatestVersionLabel => '最新版本';

  @override
  String get appDetailWebsiteLabel => '官网';

  @override
  String get appDetailGithubLabel => 'GitHub';

  @override
  String get appDetailSupported => '支持';

  @override
  String get appDetailUnsupported => '不支持';

  @override
  String get appStoreSearchHint => '搜索应用';

  @override
  String get appMoveToTop => '置顶显示';

  @override
  String get appStoreSync => '同步应用';

  @override
  String get appStoreSyncSuccess => '同步应用列表成功';

  @override
  String get appStoreSyncFailed => '同步应用列表失败';

  @override
  String get appStoreSyncLocal => '同步本地应用';

  @override
  String get appStoreSyncLocalSuccess => '同步本地应用成功';

  @override
  String get appStoreSyncLocalFailed => '同步本地应用失败';

  @override
  String get appIgnoredUpdatesTitle => '忽略更新';

  @override
  String get appIgnoredUpdatesLoadFailed => '加载忽略列表失败';

  @override
  String get appIgnoredUpdatesEmpty => '暂无忽略更新';

  @override
  String get appIgnoreUpdate => '忽略更新';

  @override
  String get appIgnoreUpdateReason => '原因';

  @override
  String get appIgnoreUpdateSuccess => '已忽略更新';

  @override
  String appIgnoreUpdateFailed(String error) {
    return '忽略更新失败：$error';
  }

  @override
  String get appIgnoreUpdateCancel => '取消忽略';

  @override
  String get appStoreTagWebsite => '网站';

  @override
  String get appStoreTagDatabase => '数据库';

  @override
  String get appStoreTagRuntime => '运行环境';

  @override
  String get appStoreTagTool => '工具';

  @override
  String get appStoreTagDocker => 'Docker';

  @override
  String get appStoreTagCICD => 'CI/CD';

  @override
  String get appStoreTagMonitoring => '监控';

  @override
  String get appDetailTitle => '应用详情';

  @override
  String get appStatusRunning => '运行中';

  @override
  String get appStatusStopped => '已停止';

  @override
  String get appStatusError => '错误';

  @override
  String get appActionStart => '启动';

  @override
  String get appActionStop => '停止';

  @override
  String get appActionRestart => '重启';

  @override
  String get appActionUninstall => '卸载';

  @override
  String get appServiceList => '服务列表';

  @override
  String get appBaseInfo => '基本信息';

  @override
  String get appInfoName => '应用名称';

  @override
  String get appInfoVersion => '版本';

  @override
  String get appInfoStatus => '状态';

  @override
  String get appInfoCreated => '创建时间';

  @override
  String get appUninstallConfirm => '确定要卸载该应用吗？此操作不可恢复。';

  @override
  String get appNoPortInfo => '暂无端口信息';

  @override
  String get appConnInfo => '连接信息';

  @override
  String get appConnInfoFailed => '获取连接信息失败';

  @override
  String appReadmeImageUnsupported(String url) {
    return '图片不支持：$url';
  }

  @override
  String get appOperateSuccess => '操作成功';

  @override
  String get commonPort => '端口';

  @override
  String get commonParams => '参数';

  @override
  String get appUpdate => '更新';

  @override
  String get appUpdateTitle => '软件更新';

  @override
  String appUpdateConfirm(String app, String version) {
    return '确定要将 $app 更新到 $version 吗？';
  }

  @override
  String get appUpdateSuccess => '更新任务已启动';

  @override
  String appUpdateFailed(String error) {
    return '更新失败: $error';
  }

  @override
  String appOperateFailed(String error) {
    return '操作失败：$error';
  }

  @override
  String get appInstallContainerName => '容器名称';

  @override
  String get appInstallCpuLimit => 'CPU 限制';

  @override
  String get appInstallMemoryLimit => '内存限制';

  @override
  String get appInstallPorts => '端口';

  @override
  String get appInstallAllowPort => '允许外部访问';

  @override
  String get appInstallEnv => '环境变量';

  @override
  String get appInstallEnvKey => '键';

  @override
  String get appInstallEnvValue => '值';

  @override
  String get appInstallPortService => '服务端口';

  @override
  String get appInstallPortHost => '主机端口';

  @override
  String get appTabInfo => '信息';

  @override
  String get appTabConfig => '配置';

  @override
  String get containerTitle => '容器管理';

  @override
  String get containerStatusRunning => '运行中';

  @override
  String get containerStatusStopped => '已停止';

  @override
  String get containerStatusPaused => '已暂停';

  @override
  String get containerStatusExited => '已退出';

  @override
  String get containerStatusRestarting => '重启中';

  @override
  String get containerStatusRemoving => '删除中';

  @override
  String get containerStatusDead => '已死亡';

  @override
  String get containerStatusCreated => '已创建';

  @override
  String get containerActionStart => '启动';

  @override
  String get containerActionStop => '停止';

  @override
  String get containerActionRestart => '重启';

  @override
  String get containerActionDelete => '删除';

  @override
  String get containerActionLogs => '日志';

  @override
  String get containerActionTerminal => '终端';

  @override
  String get containerActionStats => '监控';

  @override
  String get containerActionInspect => '详情';

  @override
  String get containerInspectJson => '查看 JSON';

  @override
  String get containerTabInfo => '信息';

  @override
  String get containerTabLogs => '日志';

  @override
  String get containerTabStats => '监控';

  @override
  String get containerTabTerminal => '终端';

  @override
  String get containerTabFiles => '文件';

  @override
  String get containerFileBinaryHint => '二进制文件不支持预览';

  @override
  String get containerDetailTitle => '容器详情';

  @override
  String get containerInfoId => '容器ID';

  @override
  String get containerInfoName => '名称';

  @override
  String get containerInfoImage => '镜像';

  @override
  String get containerInfoStatus => '状态';

  @override
  String get containerInfoCreated => '创建时间';

  @override
  String get containerInfoCommand => '命令';

  @override
  String get containerInfoPorts => '端口映射';

  @override
  String get containerInfoEnv => '环境变量';

  @override
  String get containerInfoLabels => '标签';

  @override
  String get containerInfoProject => '项目';

  @override
  String get containerStatsCpu => 'CPU使用率';

  @override
  String get containerStatsMemory => '内存使用';

  @override
  String get containerStatsNetwork => '网络I/O';

  @override
  String get containerStatsBlock => '磁盘I/O';

  @override
  String get containerLogsAutoRefresh => '自动刷新';

  @override
  String get containerLogsDownload => '下载日志';

  @override
  String get containerLogsFollowing => '正在跟随实时日志';

  @override
  String get containerLogsFollowPaused => '已停止跟随，显示已加载的日志';

  @override
  String get containerLogsFollow => '跟随日志';

  @override
  String get containerLogsFollowHint => '持续接收容器新日志';

  @override
  String get containerLogsConnecting => '正在连接日志流';

  @override
  String get containerLogsStreamEnded => '日志流已结束';

  @override
  String get containerLogsStopFollow => '停止跟随';

  @override
  String get containerLogsResumeFollow => '恢复跟随';

  @override
  String containerDeleteConfirm(Object name) {
    return '确定要删除容器 $name 吗？此操作不可恢复。';
  }

  @override
  String get containerOperateSuccess => '操作成功';

  @override
  String containerOperateFailed(String error) {
    return '操作失败：$error';
  }

  @override
  String get containerActionRename => '重命名';

  @override
  String get containerActionUpgrade => '升级';

  @override
  String get containerActionEdit => '编辑';

  @override
  String get containerActionCommit => '提交镜像';

  @override
  String get containerActionCleanLog => '清理日志';

  @override
  String get containerActionDownloadLog => '查看日志';

  @override
  String get containerActionPrune => '清理';

  @override
  String get containerActionTag => '标记';

  @override
  String get containerActionPush => '推送';

  @override
  String get containerActionPushHelper => '镜像将推送到所选仓库';

  @override
  String get containerRepoLabel => '仓库';

  @override
  String get containerReposEmpty => '暂无仓库';

  @override
  String get containerImageNameHelper => '镜像名称，例如 myapp';

  @override
  String get containerBuildTagsHelper => '每行一个值';

  @override
  String get containerBuildName => '镜像名称';

  @override
  String get containerBuildDockerfileSource => 'Dockerfile 来源';

  @override
  String get containerBuildSourceEdit => '编辑内容';

  @override
  String get containerBuildSourcePath => '选择路径';

  @override
  String get containerBuildDockerfileContent => 'Dockerfile 内容';

  @override
  String get containerActionSave => '保存';

  @override
  String get containerImage => '镜像';

  @override
  String get containerUpgradeForcePull => '强制拉取';

  @override
  String get containerCommitImage => '新镜像名';

  @override
  String get containerCommitAuthor => '作者';

  @override
  String get containerCommitComment => '备注';

  @override
  String get containerCommitPause => '暂停容器';

  @override
  String get containerActionForceStop => '强制停止';

  @override
  String get containerActionPause => '暂停';

  @override
  String get containerActionResume => '恢复';

  @override
  String get containerFileUploadAction => '上传文件';

  @override
  String get containerFileDeleteAction => '删除文件';

  @override
  String get containerCpuShares => 'CPU 配额';

  @override
  String get containerMemory => '内存';

  @override
  String containerCleanLogConfirm(String name) {
    return '确定清理 $name 的日志吗？';
  }

  @override
  String get containerPruneType => '清理类型';

  @override
  String get containerPruneTypeContainer => '容器';

  @override
  String get containerPruneTypeImage => '镜像';

  @override
  String get containerPruneTypeVolume => '存储卷';

  @override
  String get containerPruneTypeNetwork => '网络';

  @override
  String get containerPruneTypeBuildCache => '构建缓存';

  @override
  String get containerPruneWithTagAll => '包含所有标签';

  @override
  String get containerBuildContext => '构建上下文目录';

  @override
  String get containerBuildDockerfile => 'Dockerfile 路径';

  @override
  String get containerBuildTags => '标签（逗号分隔）';

  @override
  String get containerBuildArgs => '构建参数';

  @override
  String get containerImageLoadPath => '镜像文件路径';

  @override
  String get containerImageRepo => '镜像仓库';

  @override
  String get containerImageRepoEmpty => '没有可用的镜像仓库';

  @override
  String get containerImageTagName => '镜像标签';

  @override
  String get containerImageTags => '目标标签（逗号分隔）';

  @override
  String get containerPushTargetName => '目标名称';

  @override
  String get containerSaveName => '文件名';

  @override
  String get containerTagLabel => '目标镜像';

  @override
  String get containerPushConfirm => '确定推送此镜像吗？';

  @override
  String get containerSavePath => '保存路径';

  @override
  String get containerNoLogs => '暂无日志';

  @override
  String get containerLoading => '加载中...';

  @override
  String get containerTerminalConnect => '连接';

  @override
  String get containerTerminalDisconnect => '断开';

  @override
  String get commonStart => '启动';

  @override
  String get commonStop => '停止';

  @override
  String get commonRestart => '重启';

  @override
  String get commonLogs => '日志';

  @override
  String get commonDeleteConfirm => '确定要删除此项吗？';

  @override
  String get orchestrationTitle => '编排';

  @override
  String get orchestrationCompose => '编排';

  @override
  String get orchestrationImages => '镜像';

  @override
  String get orchestrationNetworks => '网络';

  @override
  String get orchestrationVolumes => '卷';

  @override
  String get orchestrationPullImage => '拉取镜像';

  @override
  String get orchestrationPullImageHint => '输入镜像名称 (如 nginx:latest)';

  @override
  String get orchestrationPullSuccess => '已开始拉取镜像';

  @override
  String get orchestrationPullFailed => '拉取镜像失败';

  @override
  String get orchestrationComposeCreateTitle => '创建 Compose 项目';

  @override
  String get orchestrationComposeSourcePath => '已有文件';

  @override
  String get orchestrationComposePathHint => '编排文件路径';

  @override
  String get orchestrationComposeContentLabel => 'Compose 内容';

  @override
  String get orchestrationComposeContentHint => '粘贴 docker-compose.yml 内容';

  @override
  String get orchestrationComposeUpdate => '更新 Compose';

  @override
  String get orchestrationComposeTest => '测试 Compose';

  @override
  String get orchestrationComposeCleanLog => '清理 Compose 日志';

  @override
  String orchestrationComposeCleanLogConfirm(String name) {
    return '确定清理 $name 的日志吗？';
  }

  @override
  String get orchestrationComposePin => '置顶编排';

  @override
  String get orchestrationComposeUnpin => '取消置顶';

  @override
  String get orchestrationComposeDelete => '删除编排';

  @override
  String orchestrationComposeDeleteConfirm(String name) {
    return '停止并删除 $name 中的所有容器？';
  }

  @override
  String get orchestrationComposeForceDelete => '强制删除';

  @override
  String get orchestrationComposeDeleteFile => '删除编排文件';

  @override
  String get orchestrationStatusUnknown => '未知';

  @override
  String get orchestrationServicesLabel => '服务';

  @override
  String get orchestrationImageBuild => '构建镜像';

  @override
  String get orchestrationImageLoad => '加载镜像';

  @override
  String get orchestrationImageSearch => '搜索镜像';

  @override
  String get orchestrationImageSearchResult => '搜索结果';

  @override
  String get orchestrationImageId => 'ID';

  @override
  String get orchestrationImageDigest => '摘要';

  @override
  String get orchestrationImageTags => '标签';

  @override
  String get orchestrationImageTagHint => '标签';

  @override
  String get orchestrationImageSizeLabel => '大小';

  @override
  String get orchestrationImageCreatedLabel => '创建时间';

  @override
  String get orchestrationImageInUse => '使用中';

  @override
  String get appActionWeb => 'Web';

  @override
  String get containerManagement => '容器管理';

  @override
  String get orchestration => '容器编排';

  @override
  String get images => '镜像';

  @override
  String get networks => '网络';

  @override
  String get volumes => '数据卷';

  @override
  String get compose => 'Compose';

  @override
  String get ports => '端口';

  @override
  String get env => '环境变量';

  @override
  String get viewContainer => '查看容器';

  @override
  String get webUI => 'Web界面';

  @override
  String get readme => '说明文档';

  @override
  String get appDescription => '应用描述';

  @override
  String get statusRunning => '运行中';

  @override
  String get statusStopped => '已停止';

  @override
  String get statusRestarting => '重启中';

  @override
  String get actionStart => '启动';

  @override
  String get actionStop => '停止';

  @override
  String get actionRestart => '重启';

  @override
  String get actionUninstall => '卸载';

  @override
  String get logSearchHint => '搜索日志...';

  @override
  String get logRefresh => '刷新日志';

  @override
  String get logScrollToBottom => '滚动到底部';

  @override
  String get logSettings => '设置';

  @override
  String get logSettingsTitle => '日志设置';

  @override
  String get logFontSize => '字体大小';

  @override
  String get logWrap => '自动换行';

  @override
  String get logShowTimestamp => '显示时间戳';

  @override
  String get logTheme => '配色主题';

  @override
  String get logNoLogs => '暂无日志';

  @override
  String get logNoMatches => '未找到匹配项';

  @override
  String get logTimestampFormat => '时间戳格式';

  @override
  String get logTimestampAbsolute => '绝对时间';

  @override
  String get logTimestampRelative => '相对时间';

  @override
  String logMatchCount(int current, int total) {
    return '$current/$total 匹配';
  }

  @override
  String get logPreviousMatch => '上一个匹配';

  @override
  String get logNextMatch => '下一个匹配';

  @override
  String get logEditTheme => '编辑配色规则';

  @override
  String get logThemeEditor => '配色编辑器';

  @override
  String get logRulePattern => '匹配模式';

  @override
  String get logRuleType => '类型';

  @override
  String get logRuleCaseSensitive => '区分大小写';

  @override
  String get logRuleCaseInsensitive => '不区分大小写';

  @override
  String get logRuleColor => '文字颜色';

  @override
  String get logRuleBackgroundColor => '背景颜色';

  @override
  String get logRuleBold => '粗体';

  @override
  String get logRuleItalic => '斜体';

  @override
  String get logRuleUnderline => '下划线';

  @override
  String get logImportTheme => '导入主题';

  @override
  String get logExportTheme => '导出主题';

  @override
  String get logImportSuccess => '主题导入成功';

  @override
  String get logInvalidJson => '无效的JSON格式';

  @override
  String get logLineHeight => '行高';

  @override
  String get logViewMode => '显示模式';

  @override
  String get logModeWrap => '自动换行';

  @override
  String get logModeScrollLine => '单行滑动';

  @override
  String get logModeScrollPage => '整页滑动';

  @override
  String get themeDynamicColor => '动态取色';

  @override
  String get themeDynamicColorDesc => '使用系统提供的主题色';

  @override
  String get themeSeedColor => '自定义颜色';

  @override
  String get themeSeedColorFallbackDesc => '当动态取色不可用时使用';

  @override
  String get containerTabOverview => '概览';

  @override
  String get containerTabContainers => '容器';

  @override
  String get containerTabOrchestration => '编排';

  @override
  String get containerTabImages => '镜像';

  @override
  String get containerTabNetworks => '网络';

  @override
  String get containerTabVolumes => '存储卷';

  @override
  String get containerTabRepositories => '仓库';

  @override
  String get containerTabTemplates => '编排模版';

  @override
  String get containerTabConfig => '配置';

  @override
  String get containerSearch => '搜索容器';

  @override
  String get containerFilter => '筛选容器';

  @override
  String get containerNetworkSubnetLabel => '子网';

  @override
  String get containerNetworkSubnetHint => '例如 172.20.0.0/16';

  @override
  String get containerNetworkGatewayLabel => '网关';

  @override
  String get containerNetworkGatewayHint => '例如 172.20.0.1';

  @override
  String get containerRepoUrlExample => '例如 https://github.com/user/repo';

  @override
  String get containerTemplateContentHint => 'YAML 内容';

  @override
  String get containerTemplateCreateTitle => '新建编排模版';

  @override
  String get containerTemplateViewContent => '查看内容';

  @override
  String get containerCreate => '创建容器';

  @override
  String get containerCreateBasicSectionTitle => '基本配置';

  @override
  String get containerCreateRestartLabel => '重启策略';

  @override
  String get containerCreatePortsHint => '每行一条，例如 8080:80';

  @override
  String get containerCreateEnvHint => '每行一条 KEY=VALUE';

  @override
  String get containerCreateVolumesHint => '每行一条，例如 /host:/container';

  @override
  String get containerCreateAdvancedSectionTitle => '高级选项';

  @override
  String get containerCreateAutoRemove => '退出后自动删除';

  @override
  String get containerCreatePrivileged => '特权模式';

  @override
  String get containerCreatePublishAllPorts => '发布所有端口';

  @override
  String get containerEmptyTitle => '暂无容器';

  @override
  String get containerEmptyDesc => '点击右下角按钮创建容器';

  @override
  String get containerStatsTitle => '容器统计';

  @override
  String get containerStatsDetailTitle => '详细状态';

  @override
  String get containerStatsImages => '镜像';

  @override
  String get containerStatsNetworks => '网络';

  @override
  String get containerStatsVolumes => '卷';

  @override
  String get containerStatsRepos => '仓库';

  @override
  String get containerStatsTotal => '总数';

  @override
  String get containerStatsRunning => '运行中';

  @override
  String get containerStatsStopped => '已停止';

  @override
  String containerFeatureDeveloping(Object feature) {
    return '$feature 功能开发中';
  }

  @override
  String get orchestrationCreateProject => '创建项目';

  @override
  String get orchestrationCreateNetwork => '创建网络';

  @override
  String get orchestrationCreateVolume => '创建存储卷';

  @override
  String get orchestrationCreateRepo => '创建仓库';

  @override
  String get orchestrationCreateTemplate => '创建模版';

  @override
  String get operationsCenterPageTitle => '运维中心';

  @override
  String get operationsCenterIntro => '服务器运维工具的统一入口，按功能分类组织。';

  @override
  String get operationsCenterServerEntryTitle => '运维中心';

  @override
  String get operationsCenterServerEntrySubtitle => '把自动化、运行时和系统控制放到统一入口';

  @override
  String get operationsCenterAutomationSectionTitle => '自动化';

  @override
  String get operationsCenterAutomationSectionDescription => '命令、计划任务、脚本库和备份管理';

  @override
  String get operationsCenterRuntimeSectionTitle => '运行时与交付';

  @override
  String get operationsCenterRuntimeSectionDescription =>
      'PHP 与 Node.js 的通用运行时链路';

  @override
  String get operationsCenterSystemSectionTitle => '系统控制';

  @override
  String get operationsCenterSystemSectionDescription =>
      '分组中心、主机资产、SSH、进程、日志与工具箱工具入口';

  @override
  String get operationsCommandsTitle => '命令库';

  @override
  String get operationsCommandFormTitle => '命令表单';

  @override
  String get operationsHostAssetsTitle => '主机资产';

  @override
  String get operationsHostAssetFormTitle => '主机资产表单';

  @override
  String get operationsSshTitle => 'SSH';

  @override
  String get operationsSshCertsTitle => 'SSH 证书';

  @override
  String get operationsSshLogsTitle => 'SSH 日志';

  @override
  String get operationsSshSessionsTitle => 'SSH 会话';

  @override
  String get operationsProcessesTitle => '进程';

  @override
  String get operationsProcessDetailTitle => '进程详情';

  @override
  String get operationsToolboxTitle => '工具箱';

  @override
  String get operationsCronjobsTitle => '计划任务';

  @override
  String get operationsCronjobFormTitle => '计划任务表单';

  @override
  String get operationsCronjobRecordsTitle => '计划任务记录';

  @override
  String get operationsScriptsTitle => '脚本库';

  @override
  String get toolboxCenterTitle => '工具箱';

  @override
  String get toolboxCenterIntro => '工具聚合入口，包含 ClamAV、Fail2ban、FTP 与设备管理。';

  @override
  String get toolboxCommonOverviewTitle => '概览';

  @override
  String get toolboxCommonRecentRecordsTitle => '最近记录';

  @override
  String get toolboxStatusLabel => '状态';

  @override
  String get toolboxVersionLabel => '版本';

  @override
  String get toolboxStatusEnabled => '已启用';

  @override
  String get toolboxStatusDisabled => '已停用';

  @override
  String get toolboxClamTitle => 'ClamAV';

  @override
  String get toolboxClamCardSubtitle => '扫描任务状态与最近扫描记录';

  @override
  String get toolboxClamTasksTitle => '扫描任务';

  @override
  String get toolboxClamRecordsTitle => '最近扫描记录';

  @override
  String get toolboxFail2banTitle => 'Fail2ban';

  @override
  String get toolboxFail2banCardSubtitle => '封禁策略与拦截记录';

  @override
  String get toolboxFail2banConfigTitle => 'Fail2ban 配置';

  @override
  String get toolboxFail2banEditConfig => '编辑 Fail2ban 配置';

  @override
  String get toolboxFail2banBantime => '封禁时长';

  @override
  String get toolboxFail2banFindtime => '统计窗口';

  @override
  String get toolboxFail2banMaxretry => '最大重试次数';

  @override
  String get toolboxFail2banPort => '端口';

  @override
  String get toolboxFtpTitle => 'FTP';

  @override
  String get toolboxFtpCardSubtitle => 'FTP 服务状态与用户同步';

  @override
  String get toolboxFtpUsersTitle => 'FTP 用户';

  @override
  String get toolboxFtpBaseDir => '根目录';

  @override
  String get toolboxFtpSyncAction => '同步用户';

  @override
  String get toolboxFtpSyncSuccess => 'FTP 用户同步成功';

  @override
  String get toolboxFtpSyncFailed => 'FTP 用户同步失败';

  @override
  String get toolboxFtpUsersEmptyDesc => '创建用户并同步后可在这里管理。';

  @override
  String get toolboxDeviceTitle => '设备管理';

  @override
  String get toolboxDeviceCardSubtitle => '主机名、DNS、NTP 与 Swap 配置';

  @override
  String get toolboxDeviceOverviewTitle => '设备概览';

  @override
  String get toolboxDeviceConfigTitle => '设备配置';

  @override
  String get toolboxDeviceUsersTitle => '系统用户';

  @override
  String get toolboxDeviceZoneOptionsTitle => '时区选项';

  @override
  String get toolboxDeviceHostname => '主机名';

  @override
  String get toolboxDeviceDns => 'DNS';

  @override
  String get toolboxDeviceNtp => 'NTP';

  @override
  String get toolboxDeviceSwap => 'Swap';

  @override
  String get toolboxDeviceSwapNewEntry => '新建交换分区';

  @override
  String get toolboxDeviceTimeLabel => '本地时间';

  @override
  String get toolboxDeviceSystemLabel => '系统';

  @override
  String get toolboxDeviceCheckDns => '检查 DNS';

  @override
  String get toolboxDeviceEditConfig => '编辑配置';

  @override
  String get toolboxDeviceCheckDnsSuccess => 'DNS 检查通过';

  @override
  String get toolboxDeviceCheckDnsFailed => 'DNS 检查失败';

  @override
  String get toolboxDeviceDnsRequired => '请先填写 DNS';

  @override
  String get cronjobsSearchHint => '搜索计划任务';

  @override
  String get cronjobsFilterAllGroups => '全部分组';

  @override
  String get cronjobsGroupFilterAction => '按分组筛选';

  @override
  String get cronjobsMoveGroup => '移入分组';

  @override
  String get cronjobsEmptyTitle => '暂无计划任务';

  @override
  String get cronjobsEmptyDescription => '创建计划任务后，将在这里展示任务列表与执行记录。';

  @override
  String get cronjobsSpecLabel => '计划表达式';

  @override
  String get cronjobsNextRunLabel => '下次执行';

  @override
  String get cronjobsTypeLabel => '类型';

  @override
  String get cronjobsLastRecordLabel => '最近记录';

  @override
  String get cronjobsEnableAction => '启用';

  @override
  String get cronjobsDisableAction => '停用';

  @override
  String get cronjobsHandleOnceAction => '执行一次';

  @override
  String get cronjobsRecordsAction => '执行记录';

  @override
  String get cronjobsStopAction => '停止';

  @override
  String get cronjobsStatusEnable => '已启用';

  @override
  String get cronjobsStatusDisable => '已停用';

  @override
  String get cronjobsStatusPending => '执行中';

  @override
  String get cronjobsTypeShell => 'Shell';

  @override
  String get cronjobsTypeWebsite => '网站';

  @override
  String get cronjobsTypeDatabase => '数据库';

  @override
  String get cronjobsTypeDirectory => '目录';

  @override
  String get cronjobsTypeSnapshot => '快照';

  @override
  String get cronjobsTypeLog => '日志清理';

  @override
  String cronjobsUpdateStatusConfirm(String name, String status) {
    return '确认将计划任务 $name 更新为 $status 吗？';
  }

  @override
  String cronjobsHandleOnceConfirm(String name) {
    return '确认立即执行一次计划任务 $name 吗？';
  }

  @override
  String cronjobsStopConfirm(String name) {
    return '确认停止正在执行的计划任务 $name 吗？';
  }

  @override
  String get cronjobRecordsEmptyTitle => '暂无执行记录';

  @override
  String get cronjobRecordsEmptyDescription => '计划任务运行后，会在这里展示执行记录。';

  @override
  String get cronjobRecordsStatusAll => '全部';

  @override
  String get cronjobRecordsStatusSuccess => '成功';

  @override
  String get cronjobRecordsStatusWaiting => '等待中';

  @override
  String get cronjobRecordsStatusUnexecuted => '未执行';

  @override
  String get cronjobRecordsStatusFailed => '失败';

  @override
  String get cronjobRecordsIntervalLabel => '耗时';

  @override
  String get cronjobRecordsMessageLabel => '消息';

  @override
  String get cronjobRecordsViewLogTitle => '记录日志';

  @override
  String get cronjobRecordsCleanAction => '清理记录';

  @override
  String get cronjobRecordsCleanConfirm => '确认清理这个计划任务的执行记录吗？';

  @override
  String cronjobsDeleteConfirm(String name) {
    return '确认删除计划任务 $name 吗？';
  }

  @override
  String get cronjobFormCreateTitle => '创建计划任务';

  @override
  String get cronjobFormEditTitle => '编辑计划任务';

  @override
  String get cronjobFormBasicSectionTitle => '基础信息';

  @override
  String get cronjobFormScheduleSectionTitle => '调度规则';

  @override
  String get cronjobFormTargetSectionTitle => '执行目标';

  @override
  String get cronjobFormPolicySectionTitle => '保留与告警';

  @override
  String get cronjobFormTypeLabel => '类型';

  @override
  String get cronjobFormUrlTypeLabel => 'URL';

  @override
  String get cronjobFormCustomSpecLabel => '自定义表达式';

  @override
  String get cronjobFormPreviewAction => '预览下次执行';

  @override
  String get cronjobFormBuilderModeLabel => '使用规则构建';

  @override
  String get cronjobFormRawModeLabel => '使用原始表达式';

  @override
  String get cronjobFormDeleteConfirm => '确认删除这个计划任务吗？';

  @override
  String get cronjobFormBackupTypeLabel => '备份类型';

  @override
  String get cronjobFormDatabaseTypeLabel => '数据库类型';

  @override
  String get cronjobFormBackupArgsLabel => '备份参数';

  @override
  String get cronjobFormBackupDirectoryLabel => '备份目录';

  @override
  String get cronjobFormDirectoryPathLabel => '目录路径';

  @override
  String get cronjobFormSelectedFilesLabel => '选中文件';

  @override
  String get cronjobFormExcludePatternsLabel => '排除规则';

  @override
  String get cronjobFormIncludeImagesLabel => '包含镜像';

  @override
  String get cronjobFormSourceAccountsLabel => '来源账户';

  @override
  String get cronjobFormDownloadAccountLabel => '默认下载路径';

  @override
  String get cronjobFormSecretLabel => '密钥';

  @override
  String get cronjobFormExecutorLabel => '执行器';

  @override
  String get cronjobFormUserLabel => '用户';

  @override
  String get cronjobFormShellInlineLabel => '内联内容';

  @override
  String get cronjobFormShellLibraryLabel => '脚本库';

  @override
  String get cronjobFormShellPathLabel => '路径';

  @override
  String get cronjobFormScriptLibraryLabel => '脚本库';

  @override
  String get cronjobFormScriptPathLabel => '脚本路径';

  @override
  String get cronjobFormScriptLabel => '脚本内容';

  @override
  String get cronjobFormRetainCopiesLabel => '保留副本数';

  @override
  String get cronjobFormRetryTimesLabel => '重试次数';

  @override
  String get cronjobFormTimeoutLabel => '超时';

  @override
  String get cronjobFormTimeoutUnitLabel => '单位';

  @override
  String get cronjobFormSecondsLabel => '秒';

  @override
  String get cronjobFormMinutesLabel => '分钟';

  @override
  String get cronjobFormHoursLabel => '小时';

  @override
  String get cronjobFormIgnoreErrorsLabel => '忽略错误';

  @override
  String get cronjobFormArgumentsLabel => '附加参数';

  @override
  String get cronjobFormEnableAlertsLabel => '启用告警';

  @override
  String get cronjobFormAlertCountLabel => '告警次数';

  @override
  String get cronjobFormScheduleModeLabel => '模式';

  @override
  String get cronjobFormScheduleDaily => '每天';

  @override
  String get cronjobFormScheduleWeekly => '每周';

  @override
  String get cronjobFormScheduleMonthly => '每月';

  @override
  String get cronjobFormScheduleEveryHours => '每 N 小时';

  @override
  String get cronjobFormScheduleEveryMinutes => '每 N 分钟';

  @override
  String get cronjobFormScheduleMinuteLabel => '分钟';

  @override
  String get cronjobFormScheduleHourLabel => '小时';

  @override
  String get cronjobFormScheduleWeekdayLabel => '周几';

  @override
  String get cronjobFormScheduleDayLabel => '日期';

  @override
  String get cronjobFormScheduleIntervalLabel => '间隔';

  @override
  String get scriptLibrarySearchHint => '搜索脚本';

  @override
  String get scriptLibraryFilterAllGroups => '全部分组';

  @override
  String get scriptLibraryGroupFilterAction => '按分组筛选';

  @override
  String get scriptLibraryEmptyTitle => '暂无脚本';

  @override
  String get scriptLibraryEmptyDescription => '脚本库加载到脚本后，会在这里展示。';

  @override
  String get scriptLibraryViewCodeAction => '查看代码';

  @override
  String get scriptLibraryRunAction => '运行';

  @override
  String get scriptLibrarySyncAction => '同步';

  @override
  String get scriptLibraryDeleteAction => '删除';

  @override
  String get scriptLibraryInteractiveLabel => '交互式';

  @override
  String get scriptLibraryInteractiveYes => '是';

  @override
  String get scriptLibraryInteractiveNo => '否';

  @override
  String get scriptLibraryCreatedAtLabel => '创建时间';

  @override
  String get scriptLibrarySyncConfirm => '确认立即同步脚本库吗？';

  @override
  String scriptLibraryDeleteConfirm(String name) {
    return '确认删除脚本 $name 吗？';
  }

  @override
  String get scriptLibraryCodeTitle => '脚本代码';

  @override
  String get scriptLibraryRunTitle => '运行脚本';

  @override
  String get scriptLibraryRunWaiting => '正在连接脚本输出...';

  @override
  String get scriptLibraryRunNoOutput => '暂无输出';

  @override
  String get scriptLibraryRunDisconnected => '脚本输出已断开';

  @override
  String get operationsBackupsTitle => '备份中心';

  @override
  String get operationsBackupAccountFormTitle => '备份账户表单';

  @override
  String get operationsBackupRecordsTitle => '备份记录';

  @override
  String get operationsBackupRecoverTitle => '备份恢复';

  @override
  String get backupAccountsSearchHint => '搜索备份账户';

  @override
  String get backupAccountsFilterAllTypes => '全部类型';

  @override
  String get backupAccountsEmptyTitle => '暂无备份账户';

  @override
  String get backupAccountsEmptyDescription => '添加备份账户后，即可开始备份管理。';

  @override
  String get backupAccountsScopePublic => '公共';

  @override
  String get backupAccountsScopePrivate => '私有';

  @override
  String get backupAccountsTokenRefreshed => 'Token 已刷新';

  @override
  String get backupAccountsSectionTitle => '备份账户';

  @override
  String get backupAccountsCreateTitle => '新建备份账户';

  @override
  String get backupAccountsCheckAction => '检测连通性';

  @override
  String get backupAccountsNameLabel => '账户名称';

  @override
  String get backupAccountsTypeLabel => '账户类型';

  @override
  String get backupAccountsConnectionOk => '连接成功';

  @override
  String get backupAccountsConnectionFailed => '连接失败';

  @override
  String backupAccountsDeleteConfirm(String name) {
    return '确认删除备份账户 $name 吗？';
  }

  @override
  String get backupFilesSheetTitle => '备份文件';

  @override
  String get backupAccountCardBucketLabel => 'Bucket';

  @override
  String get backupAccountCardEndpointLabel => 'Endpoint';

  @override
  String get backupAccountCardPathLabel => '路径';

  @override
  String get backupAccountCardBrowseFilesAction => '浏览文件';

  @override
  String get backupAccountCardRefreshTokenAction => '刷新 Token';

  @override
  String get backupFormBasicSectionTitle => '基础信息';

  @override
  String get backupFormCredentialsSectionTitle => '凭据';

  @override
  String get backupFormStorageSectionTitle => '存储配置';

  @override
  String get backupFormVerifySectionTitle => '连接验证';

  @override
  String get backupFormPublicScopeLabel => '公共范围';

  @override
  String get backupFormProviderTypeLabel => 'Provider 类型';

  @override
  String get backupFormAccessKeyLabel => 'Access Key';

  @override
  String get backupFormUsernameAccessKeyLabel => '用户名 / Access Key';

  @override
  String get backupFormCredentialLabel => '凭据';

  @override
  String get backupFormAddressLabel => '地址';

  @override
  String get backupFormPortLabel => '端口';

  @override
  String get backupFormChinaCloudLabel => '使用中国区云';

  @override
  String get backupFormClientIdLabel => 'Client ID';

  @override
  String get backupFormClientSecretLabel => 'Client Secret';

  @override
  String get backupFormRedirectUriLabel => '回调地址';

  @override
  String get backupFormAuthCodeLabel => '授权码';

  @override
  String get backupFormOpenAuthorizeAction => '打开授权页';

  @override
  String get backupFormTokenJsonLabel => 'Token JSON';

  @override
  String get backupFormDriveIdLabel => 'Drive ID';

  @override
  String get backupFormRefreshTokenLabel => 'Refresh Token';

  @override
  String get backupFormRememberCredentialsLabel => '记住凭据';

  @override
  String get backupFormRegionLabel => '地域';

  @override
  String get backupFormDomainLabel => '域名';

  @override
  String get backupFormEndpointLabel => 'Endpoint';

  @override
  String get backupFormBucketLabel => 'Bucket';

  @override
  String get backupFormBackupPathLabel => '备份路径';

  @override
  String get backupFormVerifiedLabel => '已验证';

  @override
  String get backupFormNotVerifiedLabel => '未验证';

  @override
  String get backupFormTestingLabel => '验证中...';

  @override
  String get backupFormTestConnectionAction => '测试连接';

  @override
  String get backupRecordsEmptyTitle => '暂无备份记录';

  @override
  String get backupRecordsEmptyDescription => '执行备份后，会在这里展示记录。';

  @override
  String get backupRecordsFilterAction => '筛选';

  @override
  String get backupRecordsRunAction => '立即备份';

  @override
  String backupRecordsRunConfirmMessage(String type, String name) {
    return '备份类型 $type，名称 $name？';
  }

  @override
  String get backupRecordsEditDescriptionAction => '编辑备注';

  @override
  String get backupRecordsEditDescriptionTitle => '编辑备份备注';

  @override
  String get backupRecordsDescriptionLabel => '备注';

  @override
  String backupRecordsDeleteConfirm(String name) {
    return '确认删除备份记录 $name 吗？';
  }

  @override
  String get backupRecordsTypeLabel => '类型';

  @override
  String get backupRecordsNameLabel => '名称';

  @override
  String get backupRecordsDetailNameLabel => '详细名称';

  @override
  String get backupRecordsApplyAction => '应用';

  @override
  String get backupRecordsStatusLabel => '状态';

  @override
  String get backupRecordsSizeLabel => '大小';

  @override
  String get backupRecordsDownloadAction => '下载';

  @override
  String get backupRecordsRecoverAction => '恢复';

  @override
  String get backupRecoverResourceStepTitle => '资源';

  @override
  String get backupRecoverRecordStepTitle => '记录';

  @override
  String get backupRecoverConfirmStepTitle => '确认';

  @override
  String get backupRecoverTypeLabel => '类型';

  @override
  String get backupRecoverAppLabel => '应用';

  @override
  String get backupRecoverWebsiteLabel => '网站';

  @override
  String get backupRecoverDatabaseLabel => '数据库';

  @override
  String get backupRecoverOtherLabel => '其他';

  @override
  String get backupRecoverSourceTypeLabel => '来源类型';

  @override
  String get backupRecoverDatabaseTypeLabel => '数据库类型';

  @override
  String get backupRecoverDatabaseItemLabel => '数据库项';

  @override
  String get backupRecoverLoadRecordsAction => '加载记录';

  @override
  String get backupRecoverNoCandidateRecords => '暂无可恢复记录';

  @override
  String get backupRecoverRecordLabel => '备份记录';

  @override
  String get backupRecoverSecretLabel => '密钥';

  @override
  String get backupRecoverTimeoutLabel => '超时';

  @override
  String get backupRecoverStartAction => '开始恢复';

  @override
  String get backupRecoverConfirmMessage => '确认从所选备份记录发起恢复吗？';

  @override
  String backupRecoverUnsupportedTypeHint(String type) {
    return '当前主链先保留 $type 记录的恢复上下文，直接恢复操作暂未开放。';
  }

  @override
  String backupRecoverUnsupportedTypeSubmitHint(String type) {
    return '当前暂不支持对 $type 记录直接提交恢复。';
  }

  @override
  String backupResourceTypeUnknownLabel(String type) {
    return '未知类型：$type';
  }

  @override
  String get backupErrorOauthOpenFailed => '无法打开授权页面';

  @override
  String get backupErrorOauthUnsupportedProvider => '当前备份提供商不支持移动端授权流程';

  @override
  String get backupErrorRecordPathEmpty => '备份记录路径为空';

  @override
  String get backupErrorRecordDownloadEmpty => '下载得到的备份文件为空';

  @override
  String get cronjobFormErrorImportInvalidJson => '导入的计划任务文件必须是 JSON 数组。';

  @override
  String get cronjobFormErrorExportEmpty => '导出的计划任务文件为空。';

  @override
  String get cronjobFormErrorSpecRequired => '计划任务表达式不能为空。';

  @override
  String get cronjobFormErrorUnsupportedType => '当前移动端表单暂不支持该计划任务类型。';

  @override
  String get backupTypeLocal => '本地';

  @override
  String get backupTypeSftp => 'SFTP';

  @override
  String get backupTypeWebdav => 'WebDAV';

  @override
  String get backupTypeS3 => 'S3';

  @override
  String get backupTypeMinio => 'MINIO';

  @override
  String get backupTypeOss => 'OSS';

  @override
  String get backupTypeCos => 'COS';

  @override
  String get backupTypeKodo => 'KODO';

  @override
  String get backupTypeUpyun => 'UPYUN';

  @override
  String get backupTypeOneDrive => 'OneDrive';

  @override
  String get backupTypeGoogleDrive => 'Google Drive';

  @override
  String get backupTypeAliyun => '阿里云盘';

  @override
  String get backupTypeApp => '应用';

  @override
  String get backupTypeWebsite => '网站';

  @override
  String get backupTypeDatabase => '数据库';

  @override
  String get backupTypeDirectory => '目录';

  @override
  String get backupTypeSnapshot => '快照';

  @override
  String get backupTypeLog => '日志';

  @override
  String get backupTypeContainer => '容器';

  @override
  String get backupTypeCompose => '编排';

  @override
  String get backupTypeOther => '其他';

  @override
  String get databaseTypeMysql => 'MySQL';

  @override
  String get databaseTypeMysqlCluster => 'MySQL 集群';

  @override
  String get databaseTypeMariadb => 'MariaDB';

  @override
  String get databaseTypePostgresql => 'PostgreSQL';

  @override
  String get databaseTypePostgresqlCluster => 'PostgreSQL 集群';

  @override
  String get databaseTypeRedis => 'Redis';

  @override
  String get cronjobFormAppsLabel => '应用';

  @override
  String get cronjobFormWebsitesLabel => '网站';

  @override
  String get cronjobFormDatabasesLabel => '数据库';

  @override
  String get cronjobFormIgnoreAppsLabel => '忽略应用';

  @override
  String get cronjobFormShellModeInline => '内联';

  @override
  String get cronjobFormShellModeLibrary => '脚本库';

  @override
  String get cronjobFormShellModePath => '路径';

  @override
  String cronjobFormUrlItemLabel(int index) {
    return 'URL $index';
  }

  @override
  String get cronjobFormAddUrlAction => '添加 URL';

  @override
  String get cronjobFormAlertMethodMail => '邮件';

  @override
  String get cronjobFormAlertMethodWecom => '企业微信';

  @override
  String get cronjobFormAlertMethodDingtalk => '钉钉';

  @override
  String cronjobFormCustomSpecItemLabel(int index) {
    return '自定义表达式 $index';
  }

  @override
  String get cronjobFormImportInvalidJson => '导入的计划任务文件必须是 JSON 数组';

  @override
  String get cronjobFormExportEmpty => '导出的计划任务文件为空';

  @override
  String get cronjobFormSpecRequired => '计划任务表达式不能为空';

  @override
  String get cronjobFormUnsupportedType => '当前移动端暂不支持这种计划任务类型';

  @override
  String cronjobFormUnknownBackupType(String type) {
    return '未知备份类型：$type';
  }

  @override
  String cronjobFormUnknownDatabaseType(String type) {
    return '未知数据库类型：$type';
  }

  @override
  String cronjobFormUnknownAlertMethod(String method) {
    return '未知告警方式：$method';
  }

  @override
  String cronjobFormUnknownError(String message) {
    return '计划任务表单出现未预期错误：$message';
  }

  @override
  String get operationsLogsTitle => '日志中心';

  @override
  String get operationsSystemLogViewerTitle => '系统日志查看';

  @override
  String get operationsTaskLogDetailTitle => '任务日志详情';

  @override
  String get logsCenterTabOperation => '操作';

  @override
  String get logsCenterTabLogin => '登录';

  @override
  String get logsCenterTabTask => '任务';

  @override
  String get logsCenterTabSystem => '系统';

  @override
  String get logsOperationSourceLabel => '来源';

  @override
  String get logsOperationActionLabel => '操作';

  @override
  String get logsOperationEmptyTitle => '暂无操作日志';

  @override
  String get logsOperationEmptyDescription => '服务端记录操作后，会在这里显示操作日志。';

  @override
  String get logsLoginIpLabel => 'IP';

  @override
  String get logsLoginEmptyTitle => '暂无登录日志';

  @override
  String get logsLoginEmptyDescription => '服务端记录认证活动后，会在这里显示登录日志。';

  @override
  String get logsTaskTypeLabel => '任务类型';

  @override
  String logsTaskExecutingCountLabel(int count) {
    return '执行中：$count';
  }

  @override
  String get logsTaskOpenDetailAction => '查看日志';

  @override
  String get logsTaskEmptyTitle => '暂无任务日志';

  @override
  String get logsTaskEmptyDescription => '服务端执行后台任务后，会在这里显示任务日志。';

  @override
  String get logsSystemFilesLabel => '日志文件';

  @override
  String get logsSystemSourceLabel => '来源';

  @override
  String get logsSystemSourceAgent => 'Agent';

  @override
  String get logsSystemSourceCore => 'Core';

  @override
  String get logsSystemOpenViewerAction => '打开查看器';

  @override
  String get logsSystemEmptyTitle => '暂无系统日志文件';

  @override
  String get logsSystemEmptyDescription => '服务端暴露日志输出后，会在这里显示系统日志文件。';

  @override
  String get logsSystemViewerNoFileSelected => '请选择要查看的日志文件。';

  @override
  String get logsSystemWatchLabel => '监听';

  @override
  String get logsStatusAll => '全部';

  @override
  String get logsStatusSuccess => '成功';

  @override
  String get logsStatusFailed => '失败';

  @override
  String get logsStatusExecuting => '执行中';

  @override
  String get logsTaskDetailIdLabel => '任务 ID';

  @override
  String get logsTaskDetailTypeLabel => '任务类型';

  @override
  String get logsTaskDetailStatusLabel => '状态';

  @override
  String get logsTaskDetailCurrentStepLabel => '当前步骤';

  @override
  String get logsTaskDetailCreatedAtLabel => '创建时间';

  @override
  String get logsTaskDetailLogFileLabel => '日志文件';

  @override
  String get logsTaskDetailErrorLabel => '错误信息';

  @override
  String get logsOperationLoadFailed => '加载操作日志失败。';

  @override
  String get logsLoginLoadFailed => '加载登录日志失败。';

  @override
  String get logsTaskLoadFailed => '加载任务日志失败。';

  @override
  String get logsTaskDetailLoadFailed => '加载任务日志内容失败。';

  @override
  String get logsTaskMissingTaskId => '缺少任务 ID，无法加载任务日志内容。';

  @override
  String get logsSystemFilesLoadFailed => '加载系统日志文件失败。';

  @override
  String get logsSystemContentLoadFailed => '加载系统日志内容失败。';

  @override
  String get logsSystemEntriesLoadFailed => '加载系统日志失败。';

  @override
  String get logsSystemEntriesEmptyTitle => '暂无系统日志';

  @override
  String get logsSystemEntriesEmptyDescription => '调整筛选条件或刷新后可重新查询系统日志。';

  @override
  String get logsSystemPriorityLabel => '级别';

  @override
  String get logsSystemPriorityDebug => '调试';

  @override
  String get logsSystemPriorityInfo => '信息';

  @override
  String get logsSystemPriorityNotice => '通知';

  @override
  String get logsSystemPriorityWarning => '警告';

  @override
  String get logsSystemPriorityError => '错误';

  @override
  String get logsSystemPriorityCritical => '严重';

  @override
  String get logsSystemServiceLabel => '服务';

  @override
  String get logsSystemKeywordLabel => '关键字';

  @override
  String get logsSystemKeywordUnsupported => '当前日志来源不支持关键字筛选。';

  @override
  String get logsSystemPreviousPage => '上一页';

  @override
  String get logsSystemNextPage => '下一页';

  @override
  String get logsSystemRefreshAction => '刷新';

  @override
  String get logsSystemFilterAction => '筛选';

  @override
  String get logsSystemRawLabel => '原始记录';

  @override
  String get operationsRuntimesTitle => '运行时';

  @override
  String get operationsRuntimeDetailTitle => '运行时详情';

  @override
  String get operationsRuntimeFormTitle => '运行时表单';

  @override
  String get runtimeFormCreateTitle => '创建运行时';

  @override
  String get runtimeFormEditTitle => '编辑运行时';

  @override
  String get runtimeOverviewTab => '概览';

  @override
  String get runtimeConfigTab => '配置';

  @override
  String get runtimeAdvancedTab => '高级';

  @override
  String get runtimeSearchHint => '搜索运行时...';

  @override
  String get runtimeEmptyTitle => '暂无运行时';

  @override
  String get runtimeEmptyDescription => '当前语言分类下的运行时会显示在这里。';

  @override
  String get runtimeActionStart => '启动';

  @override
  String get runtimeActionStop => '停止';

  @override
  String get runtimeActionRestart => '重启';

  @override
  String get runtimeActionSync => '同步';

  @override
  String runtimeActionUnknown(String action) {
    return '未知操作：$action';
  }

  @override
  String get runtimeTypePhp => 'PHP';

  @override
  String get runtimeTypeNode => 'Node';

  @override
  String get runtimeTypeJava => 'Java';

  @override
  String get runtimeTypeGo => 'Go';

  @override
  String get runtimeTypePython => 'Python';

  @override
  String get runtimeTypeDotnet => '.NET';

  @override
  String runtimeTypeUnknown(String type) {
    return '未知运行时：$type';
  }

  @override
  String get runtimeResourceLocal => '本地';

  @override
  String get runtimeResourceAppStore => '应用商店';

  @override
  String runtimeResourceUnknown(String resource) {
    return '未知来源：$resource';
  }

  @override
  String get runtimeStatusAll => '全部';

  @override
  String get runtimeStatusRunning => '运行中';

  @override
  String get runtimeStatusStopped => '已停止';

  @override
  String get runtimeStatusError => '错误';

  @override
  String get runtimeStatusStarting => '启动中';

  @override
  String get runtimeStatusBuilding => '构建中';

  @override
  String get runtimeStatusRecreating => '重建中';

  @override
  String get runtimeStatusSystemRestart => '系统重启中';

  @override
  String runtimeStatusUnknown(String status) {
    return '未知状态：$status';
  }

  @override
  String get runtimeFieldType => '类型';

  @override
  String get runtimeFieldStatus => '状态';

  @override
  String get runtimeFieldVersion => '版本';

  @override
  String get runtimeFieldResource => '来源';

  @override
  String get runtimeFieldImage => '镜像';

  @override
  String get runtimeFieldCodeDir => '代码目录';

  @override
  String get runtimeFieldExternalPort => '外部端口';

  @override
  String get runtimeFieldPath => '路径';

  @override
  String get runtimeFieldSource => '源地址';

  @override
  String get runtimeFieldRemark => '备注';

  @override
  String get runtimeFieldHostIp => '主机 IP';

  @override
  String get runtimeFieldContainerName => '容器名称';

  @override
  String get runtimeFieldContainerStatus => '容器状态';

  @override
  String get runtimeFieldExecScript => '运行脚本';

  @override
  String get runtimeFieldPackageManager => '包管理器';

  @override
  String get runtimeFieldCreatedAt => '创建时间';

  @override
  String get runtimeFieldParams => '参数';

  @override
  String get runtimeFieldRebuild => '保存时重建';

  @override
  String get runtimeFormBasicSectionTitle => '基础信息';

  @override
  String get runtimeFormRuntimeSectionTitle => '运行时配置';

  @override
  String get runtimeFormAdvancedSectionTitle => '高级设置';

  @override
  String get runtimeFormAppStoreCreateWeek8Hint =>
      '应用商店运行时请在应用商店中安装；此处用于手动创建运行环境。';

  @override
  String get runtimeFormPhpCreateWeek8Hint => 'PHP 运行环境同样使用此表单创建，镜像与启动命令按需填写。';

  @override
  String get runtimeFormNameRequired => '运行时名称不能为空。';

  @override
  String get runtimeFormImageRequired => '运行时镜像不能为空。';

  @override
  String get runtimeFormCodeDirRequired => '代码目录不能为空。';

  @override
  String get runtimeFormPortInvalid => '外部端口必须大于 0。';

  @override
  String get runtimeFormContainerNameRequired => '容器名称不能为空。';

  @override
  String get runtimeFormExecScriptRequired => '当前运行时类型必须填写运行脚本。';

  @override
  String get runtimeFormPackageManagerRequired => 'Node 运行时必须选择包管理器。';

  @override
  String get runtimeAdvancedRequiresRunning => '运行时启动后，才会解锁更多语言专属高级能力。';

  @override
  String runtimeAdvancedSummary(
    int ports,
    int environments,
    int volumes,
    int hosts,
  ) {
    return '高级配置统计：$ports 个端口、$environments 个环境变量、$volumes 个挂载、$hosts 个额外主机。';
  }

  @override
  String runtimeDeleteConfirm(String name) {
    return '确认删除运行时 $name 吗？';
  }

  @override
  String runtimeOperateConfirm(String action, String name) {
    return '确认对运行时 $name 执行 $action 吗？';
  }

  @override
  String get runtimeListLoadFailed => '加载运行时列表失败。';

  @override
  String get runtimeDetailLoadFailed => '加载运行时详情失败。';

  @override
  String get runtimeFormLoadFailed => '加载运行时表单数据失败。';

  @override
  String get runtimeFormSaveFailed => '保存运行时失败。';

  @override
  String get runtimeSyncFailed => '同步运行时状态失败。';

  @override
  String get runtimeDeleteFailed => '删除运行时失败。';

  @override
  String get runtimeOperateFailed => '执行运行时操作失败。';

  @override
  String get runtimeRemarkSaveFailed => '保存运行时备注失败。';

  @override
  String get runtimeRemarkTooLong => '备注不能超过 128 个字符。';

  @override
  String runtimeNodeScriptExecuting(String name) {
    return '正在执行脚本 $name，并回读运行时状态...';
  }

  @override
  String get runtimeNodeScriptCompleted => '脚本执行完成';

  @override
  String get runtimeNodeScriptFailed => '脚本执行失败';

  @override
  String runtimeNodeScriptRuntimeStatus(String status) {
    return '运行时状态：$status';
  }

  @override
  String runtimeNodeScriptRuntimeMessage(String message) {
    return '运行时消息：$message';
  }

  @override
  String runtimeNodeScriptPollAttempts(int count) {
    return '状态轮询次数：$count';
  }

  @override
  String runtimeNodeScriptCompletedWithStatus(String status) {
    return '脚本执行完成，运行时状态：$status';
  }

  @override
  String runtimeNodeScriptFailedWithStatus(String status) {
    return '脚本执行失败，运行时状态：$status';
  }

  @override
  String get runtimeNodeScriptWaitTimeout => '脚本已触发，但状态确认超时，请稍后手动刷新确认。';

  @override
  String get operationsPhpExtensionsTitle => 'PHP 扩展';

  @override
  String get operationsPhpConfigTitle => 'PHP 配置';

  @override
  String get runtimePhpTabBasic => '基础';

  @override
  String get runtimePhpTabFpm => 'FPM';

  @override
  String get runtimePhpTabContainer => '容器';

  @override
  String get runtimePhpTabPhpFile => 'PHP 文件';

  @override
  String get runtimePhpTabFpmFile => 'FPM 文件';

  @override
  String get runtimePhpFpmConfigTitle => 'FPM 参数';

  @override
  String get runtimePhpFpmMode => '进程管理模式';

  @override
  String get runtimePhpFpmMaxChildren => 'pm.max_children';

  @override
  String get runtimePhpFpmStartServers => 'pm.start_servers';

  @override
  String get runtimePhpFpmMinSpareServers => 'pm.min_spare_servers';

  @override
  String get runtimePhpFpmMaxSpareServers => 'pm.max_spare_servers';

  @override
  String get runtimePhpContainerExtraHosts => '额外主机';

  @override
  String get runtimePhpContainerPort => '容器端口';

  @override
  String get runtimePhpHostPort => '主机端口';

  @override
  String get runtimePhpHostIp => '主机 IP';

  @override
  String get runtimePhpVolumeTarget => '目标';

  @override
  String get operationsSupervisorTitle => 'Supervisor 管理';

  @override
  String get runtimeSupervisorStatusWarning => '部分运行';

  @override
  String get operationsNodeModulesTitle => 'Node 模块';

  @override
  String get operationsNodeScriptsTitle => 'Node 脚本';

  @override
  String get commandsCreateTitle => '创建命令';

  @override
  String get commandsEditTitle => '编辑命令';

  @override
  String get commandsSearchHint => '搜索命令';

  @override
  String get commandsFilterAllGroups => '全部分组';

  @override
  String get commandsGroupFilterAction => '按分组筛选';

  @override
  String get commandsEmptyTitle => '暂无命令';

  @override
  String get commandsEmptyDescription => '先创建快捷命令，或导入 CSV 建立你的命令库。';

  @override
  String get commandsGroupFieldLabel => '分组';

  @override
  String get commandsCommandFieldLabel => '命令';

  @override
  String get commandsPreviewLabel => '命令预览';

  @override
  String get commandsImportPreviewEmptyTitle => '没有可导入内容';

  @override
  String get commandsImportPreviewEmpty => 'CSV 预览没有返回任何命令。';

  @override
  String get commandsImportingLabel => '导入预览已就绪';

  @override
  String get commandsSelectAll => '全选';

  @override
  String get commandsApplyGroup => '统一改组';

  @override
  String commandsExportSaved(String path) {
    return '命令导出已保存到 $path';
  }

  @override
  String commandsDeleteConfirm(String name) {
    return '确认删除命令 $name 吗？';
  }

  @override
  String commandsDeleteSelectedConfirm(int count) {
    return '确认删除已选中的 $count 条命令吗？';
  }

  @override
  String get hostAssetsCreateTitle => '创建主机资产';

  @override
  String get hostAssetsEditTitle => '编辑主机资产';

  @override
  String get hostAssetsSearchHint => '搜索主机';

  @override
  String get hostAssetsFilterAllGroups => '全部分组';

  @override
  String get hostAssetsGroupFilterAction => '按分组筛选';

  @override
  String get hostAssetsEmptyTitle => '暂无主机';

  @override
  String get hostAssetsEmptyDescription => '先添加一个主机资产，在手机端统一管理 SSH 目标和连接配置。';

  @override
  String hostAssetsDeleteConfirm(String name) {
    return '确认删除主机 $name 吗？';
  }

  @override
  String hostAssetsDeleteSelectedConfirm(int count) {
    return '确认删除已选中的 $count 台主机吗？';
  }

  @override
  String get hostAssetsBasicSectionTitle => '基础信息';

  @override
  String get hostAssetsAuthSectionTitle => '认证方式';

  @override
  String get hostAssetsConnectionSectionTitle => '连接验证';

  @override
  String get hostAssetsAddressLabel => '地址';

  @override
  String get hostAssetsPortLabel => '端口';

  @override
  String get hostAssetsGroupLabel => '分组';

  @override
  String get hostAssetsUserLabel => '用户';

  @override
  String get hostAssetsPasswordLabel => '密码';

  @override
  String get hostAssetsPrivateKeyLabel => '私钥';

  @override
  String get hostAssetsPassPhraseLabel => '密钥口令';

  @override
  String get hostAssetsRememberPasswordLabel => '记住密码';

  @override
  String get hostAssetsPasswordMode => '密码';

  @override
  String get hostAssetsKeyMode => '私钥';

  @override
  String get hostAssetsTestAction => '测试连接';

  @override
  String get hostAssetsMoveGroupAction => '移动分组';

  @override
  String get hostAssetsStatusNotTested => '未测试';

  @override
  String get hostAssetsStatusSuccess => '成功';

  @override
  String get hostAssetsStatusFailed => '失败';

  @override
  String get hostAssetsConnectionVerified => '连接验证通过';

  @override
  String get hostAssetsConnectionNeedsTest => '保存前请先完成连接测试';

  @override
  String get hostAssetsTestFailed => '连接测试失败';

  @override
  String get sshSettingsServiceSectionTitle => '服务';

  @override
  String get sshSettingsAuthenticationSectionTitle => '认证';

  @override
  String get sshSettingsNetworkSectionTitle => '网络';

  @override
  String get sshSettingsRawFileSectionTitle => '原始配置文件';

  @override
  String get sshAutoStartLabel => '开机启动';

  @override
  String get sshPortLabel => '端口';

  @override
  String get sshListenAddressLabel => '监听地址';

  @override
  String get sshPermitRootLoginLabel => '允许 root 登录';

  @override
  String get sshPasswordAuthenticationLabel => '密码认证';

  @override
  String get sshPubkeyAuthenticationLabel => '公钥认证';

  @override
  String get sshUseDnsLabel => '使用 DNS';

  @override
  String get sshCurrentUserLabel => '当前用户';

  @override
  String get sshRawFilePlaceholder => '# SSH 配置文件为空。';

  @override
  String get sshReloadAction => '重新加载';

  @override
  String get sshSaveRawFileConfirm => '确认用当前内容覆盖 SSH 配置文件吗？';

  @override
  String sshOperateConfirm(String operation) {
    return '确认执行 SSH 操作：$operation 吗？';
  }

  @override
  String sshUpdateSettingConfirm(String label, String value) {
    return '确认将 $label 更新为 $value 吗？';
  }

  @override
  String get sshCertsEmptyTitle => '暂无 SSH 证书';

  @override
  String get sshCertsEmptyDescription => '先创建或同步一个 SSH 证书，用于面板管理密钥登录。';

  @override
  String get sshCertSyncConfirm => '确认从当前服务器同步 SSH 证书吗？';

  @override
  String sshCertDeleteConfirm(String name) {
    return '确认删除 SSH 证书 $name 吗？';
  }

  @override
  String get sshCertCreateTitle => '创建 SSH 证书';

  @override
  String get sshCertEditTitle => '编辑 SSH 证书';

  @override
  String get sshCertEncryptionModeLabel => '加密模式';

  @override
  String get sshCertPassPhraseLabel => '口令';

  @override
  String get sshCertPublicKeyLabel => '公钥';

  @override
  String get sshCertPrivateKeyLabel => '私钥';

  @override
  String get sshCertModeLabel => '创建方式';

  @override
  String get sshCertModeGenerate => '生成';

  @override
  String get sshCertModeInput => '手动输入';

  @override
  String get sshCertModeImport => '导入';

  @override
  String get sshCertCreatedAtLabel => '创建时间';

  @override
  String get sshAuthModePassword => '密码';

  @override
  String get sshAuthModeKey => '密钥';

  @override
  String get sshLogsEmptyTitle => '暂无 SSH 日志';

  @override
  String get sshLogsEmptyDescription => '服务器产生 SSH 登录记录后，会在这里展示。';

  @override
  String get sshLogsSearchHint => '搜索 IP、用户或消息';

  @override
  String get sshLogsStatusAll => '全部';

  @override
  String get sshLogsStatusSuccess => '成功';

  @override
  String get sshLogsStatusFailed => '失败';

  @override
  String get sshLogsIpLabel => 'IP';

  @override
  String get sshLogsAreaLabel => '地区';

  @override
  String get sshLogsAuthModeLabel => '认证方式';

  @override
  String get sshLogsTimeLabel => '时间';

  @override
  String get sshLogsMessageLabel => '消息';

  @override
  String sshLogsExportSaved(String path) {
    return 'SSH 日志已导出到 $path';
  }

  @override
  String get sshLogCopied => 'SSH 日志已复制';

  @override
  String get sshSessionsEmptyTitle => '暂无 SSH 会话';

  @override
  String get sshSessionsEmptyDescription => '活跃的 SSH 会话将在这里展示。';

  @override
  String get sshSessionsLoginUserLabel => '登录用户';

  @override
  String get sshSessionsLoginIpLabel => '登录 IP';

  @override
  String get sshSessionsTerminalLabel => 'TTY';

  @override
  String get sshSessionsHostLabel => '主机';

  @override
  String get sshSessionsLoginTimeLabel => '登录时间';

  @override
  String get terminalWorkbenchSessionsTitle => '终端会话';

  @override
  String get terminalWorkbenchNoSessions => '暂无终端会话';

  @override
  String get terminalWorkbenchOpenHint => '打开或创建一个终端会话';

  @override
  String get terminalWorkbenchLocalLabel => '本地';

  @override
  String get terminalWorkbenchStatusConnected => '已连接';

  @override
  String get terminalWorkbenchStatusClosed => '已关闭';

  @override
  String get terminalWorkbenchStatusIdle => '空闲';

  @override
  String get terminalWorkbenchKeyboard => '键盘';

  @override
  String get terminalWorkbenchCommand => '命令';

  @override
  String get terminalWorkbenchQuickCommand => '快捷命令';

  @override
  String get terminalWorkbenchSearchHost => '搜索主机';

  @override
  String get terminalWorkbenchPaste => '粘贴';

  @override
  String get terminalWorkbenchSessionClosed => '会话已关闭';

  @override
  String sshSessionDisconnectConfirm(String username) {
    return '确认断开用户 $username 的 SSH 会话吗？';
  }

  @override
  String get processesSearchPidLabel => 'PID';

  @override
  String get processesSearchNameLabel => '名称';

  @override
  String get processesSearchUserLabel => '用户';

  @override
  String get processesFilterStatusLabel => '状态';

  @override
  String get processesSortCpu => 'CPU';

  @override
  String get processesSortMemory => '内存';

  @override
  String get processesSortName => '名称';

  @override
  String get processesSortPid => 'PID';

  @override
  String get processesEmptyTitle => '暂无进程';

  @override
  String get processesEmptyDescription => 'websocket 返回进程列表后，会在这里展示。';

  @override
  String get processesListeningPortsLabel => '监听端口';

  @override
  String get processesConnectionsLabel => '连接数';

  @override
  String get processesStartTimeLabel => '启动时间';

  @override
  String get processesThreadsLabel => '线程数';

  @override
  String processesStopConfirm(String name) {
    return '确认停止进程 $name 吗？';
  }

  @override
  String get processesStatusRunning => '运行中';

  @override
  String get processesStatusSleep => '休眠';

  @override
  String get processesStatusStop => '已停止';

  @override
  String get processesStatusIdle => '空闲';

  @override
  String get processesStatusWait => '等待';

  @override
  String get processesStatusLock => '锁定';

  @override
  String get processesStatusZombie => '僵尸';

  @override
  String get processDetailOverviewSectionTitle => '概览';

  @override
  String get processDetailMemorySectionTitle => '内存';

  @override
  String get processDetailOpenFilesSectionTitle => '打开文件';

  @override
  String get processDetailConnectionsSectionTitle => '连接';

  @override
  String get processDetailEnvironmentSectionTitle => '环境变量';

  @override
  String get processDetailParentPidLabel => '父进程 PID';

  @override
  String get processDetailDiskReadLabel => '磁盘读取';

  @override
  String get processDetailDiskWriteLabel => '磁盘写入';

  @override
  String get processDetailCommandLineLabel => '命令行';

  @override
  String get processDetailNoEnvironment => '暂无环境变量';

  @override
  String get processDetailNoConnections => '暂无网络连接';

  @override
  String get processDetailNoOpenFiles => '暂无打开文件';

  @override
  String get operationsPlaceholderBackAction => '返回运维中心';

  @override
  String operationsPlaceholderDescription(String moduleName, int week) {
    return '$moduleName 计划在第 $week 周交付。Week 1 仅先打通路由、共享基础设施与可评审骨架。';
  }

  @override
  String get operationsGroupSelectorTitle => '选择分组';

  @override
  String get operationsGroupCreateTitle => '创建分组';

  @override
  String get operationsGroupRenameTitle => '重命名分组';

  @override
  String get operationsGroupCenterTitle => '分组中心';

  @override
  String get operationsGroupCenterDescription =>
      '统一管理 core 与 agent 命名空间下的可复用分组。';

  @override
  String get operationsGroupScopeCore => 'Core';

  @override
  String get operationsGroupScopeAgent => 'Agent';

  @override
  String get operationsGroupNameHint => '请输入分组名称';

  @override
  String get operationsGroupEmptyDescription =>
      '当前模块还没有可用分组，先创建一个，后续主机、命令或计划任务就能复用。';

  @override
  String get operationsGroupDefaultLabel => '默认分组';

  @override
  String get operationsGroupDeleteConfirmTitle => '删除分组';

  @override
  String operationsGroupDeleteConfirmMessage(String groupName) {
    return '确认删除分组 $groupName 吗？后续相关模块项需要重新指定分组。';
  }

  @override
  String get commonClear => '清空';

  @override
  String get aiTabMcp => 'MCP';

  @override
  String get aiMcpSearchHint => '搜索 MCP 服务器';

  @override
  String get aiMcpCreate => '创建服务器';

  @override
  String get aiMcpEdit => '编辑服务器';

  @override
  String get aiMcpBindDomain => '绑定域名';

  @override
  String get aiMcpBindingTitle => 'MCP 域名绑定';

  @override
  String get aiMcpNoServers => '暂无 MCP 服务器';

  @override
  String get aiMcpConfigPreviewTitle => '配置预览';

  @override
  String aiMcpDeleteConfirm(String name) {
    return '确认删除 MCP 服务器 $name 吗？';
  }

  @override
  String get aiMcpDialogCreateTitle => '创建 MCP 服务器';

  @override
  String get aiMcpDialogEditTitle => '编辑 MCP 服务器';

  @override
  String get aiMcpCommandLabel => '命令';

  @override
  String get aiMcpTransportLabel => '传输方式';

  @override
  String get aiMcpTypeLabel => '类型';

  @override
  String get aiMcpPortLabel => '端口';

  @override
  String get aiMcpBaseUrlLabel => '基础地址';

  @override
  String get aiMcpHostIpLabel => '主机 IP';

  @override
  String get aiMcpContainerLabel => '容器名称';

  @override
  String get aiMcpSsePathLabel => 'SSE 路径';

  @override
  String get aiMcpStreamablePathLabel => 'Streamable HTTP 路径';

  @override
  String get aiMcpExternalUrl => '外部地址';

  @override
  String get aiMcpStatusLabel => '状态';

  @override
  String get aiMcpNameRequired => '请输入服务器名称';

  @override
  String get aiMcpCommandRequired => '请输入命令';

  @override
  String get aiMcpTypeRequired => '请输入类型';

  @override
  String get aiMcpTransportRequired => '请输入传输方式';

  @override
  String get aiMcpPortRequired => '请输入有效端口';

  @override
  String get aiMcpDomainDialogTitle => '更新 MCP 域名';

  @override
  String get aiMcpDomainRequired => '请输入域名';

  @override
  String get menuSettingsTitle => '菜单设置';

  @override
  String get menuSettingsDescription => '管理面板返回的默认菜单顺序。';

  @override
  String get menuSettingsAddLabel => '菜单项';

  @override
  String get menuSettingsEditTitle => '编辑菜单项';

  @override
  String get menuSettingsMoveUp => '向上移动';

  @override
  String get menuSettingsMoveDown => '向下移动';

  @override
  String get menuSettingsSaveSuccess => '菜单设置已保存';

  @override
  String get toolboxDiskTitle => '磁盘管理';

  @override
  String get toolboxDiskCardSubtitle => '查看磁盘、分区和挂载状态';

  @override
  String get toolboxDiskOverviewTitle => '磁盘概览';

  @override
  String get toolboxDiskTotalDisksLabel => '磁盘总数';

  @override
  String get toolboxDiskTotalCapacityLabel => '总容量';

  @override
  String get toolboxDiskUnpartitionedSectionTitle => '未分区磁盘';

  @override
  String get toolboxDiskSystemSectionTitle => '系统磁盘';

  @override
  String get toolboxDiskDataSectionTitle => '数据磁盘';

  @override
  String get toolboxDiskMountAction => '挂载';

  @override
  String get toolboxDiskUnmountAction => '卸载';

  @override
  String get toolboxDiskPartitionAction => '分区';

  @override
  String get toolboxDiskFilesystemLabel => '文件系统';

  @override
  String get toolboxDiskMountPointLabel => '挂载点';

  @override
  String get toolboxDiskAutoMountLabel => '开机自动挂载';

  @override
  String get toolboxDiskNoFailLabel => '失败时跳过';

  @override
  String get toolboxDiskLabelLabel => '标签';

  @override
  String get toolboxDiskMountSuccess => '磁盘挂载成功';

  @override
  String get toolboxDiskPartitionSuccess => '磁盘分区成功';

  @override
  String get toolboxDiskUnmountSuccess => '磁盘卸载成功';

  @override
  String get toolboxDiskSizeLabel => '容量';

  @override
  String get toolboxDiskModelLabel => '型号';

  @override
  String get toolboxDiskUnmounted => '未挂载';

  @override
  String get toolboxDiskSystemDiskTag => '系统盘';

  @override
  String get toolboxHostToolTitle => '主机工具';

  @override
  String get toolboxHostToolCardSubtitle => '管理 supervisord 服务和进程文件';

  @override
  String get toolboxHostToolServiceSectionTitle => 'Supervisor 服务';

  @override
  String get toolboxHostToolConfigSectionTitle => 'Supervisor 配置';

  @override
  String get toolboxHostToolProcessSectionTitle => 'Supervisor 进程';

  @override
  String get toolboxHostToolStatusLabel => '状态';

  @override
  String get toolboxHostToolVersionLabel => '版本';

  @override
  String get toolboxHostToolConfigPathLabel => '配置路径';

  @override
  String get toolboxHostToolServiceNameLabel => '服务名称';

  @override
  String get toolboxHostToolInitAction => '初始化';

  @override
  String get toolboxHostToolStartAction => '启动';

  @override
  String get toolboxHostToolStopAction => '停止';

  @override
  String get toolboxHostToolSaveSuccess => '主机工具已更新';

  @override
  String get toolboxHostToolCommandLabel => '命令';

  @override
  String get toolboxHostToolNumprocsLabel => '进程数';

  @override
  String get toolboxHostToolUserLabel => '用户';

  @override
  String get toolboxHostToolDirLabel => '工作目录';

  @override
  String get toolboxHostToolEnvironmentLabel => '环境变量';

  @override
  String get toolboxHostToolAutoStartLabel => '自动启动';

  @override
  String get toolboxHostToolAutoRestartLabel => '自动重启';

  @override
  String get toolboxHostToolProcessCreateTitle => '创建 Supervisor 进程';

  @override
  String get toolboxHostToolProcessEditTitle => '编辑 Supervisor 进程';

  @override
  String get toolboxHostToolConfigFileAction => '配置文件';

  @override
  String get toolboxHostToolOutLogAction => '标准输出日志';

  @override
  String get toolboxHostToolErrLogAction => '错误日志';

  @override
  String get aiTabAgents => 'Agents';

  @override
  String get aiAgentsSubTabAgent => 'Agents';

  @override
  String get aiAgentsSubTabModel => '模型';

  @override
  String get aiAgentsSearchHint => '搜索 Agents';

  @override
  String get aiAgentsCreate => '创建 Agent';

  @override
  String get aiAgentsDeleteConfirm => '确定要删除此项吗？';

  @override
  String aiAgentsDeleteWithDependencies(Object items) {
    return '该智能体还有 $items，删除会一并移除。确认继续？';
  }

  @override
  String get aiAgentsMoreActions => '更多操作';

  @override
  String get aiAgentsUnbindWebsite => '解绑网站';

  @override
  String get aiAgentsUnbindWebsiteConfirm => '解除这个智能体与网站的绑定？';

  @override
  String get aiAgentSkillsTitle => '已安装技能';

  @override
  String get aiAgentSkillsEmpty => '没有已安装技能';

  @override
  String get aiAgentSkillsUninstall => '卸载技能';

  @override
  String get aiAgentSkillsUninstallConfirm => '从这个智能体卸载该技能？';

  @override
  String get aiAgentsNoAgents => '暂无 Agent';

  @override
  String get aiAgentsNoSelection => '请选择一个 Agent 查看详情';

  @override
  String get aiAgentsOverview => '概览';

  @override
  String get aiAgentsChannels => '渠道';

  @override
  String get aiAgentsSkills => '技能';

  @override
  String get aiAgentsSettings => '设置';

  @override
  String get aiAgentsSkillSearchHint => '搜索技能';

  @override
  String get aiAgentsInstall => '安装';

  @override
  String get aiAgentsEnabled => '已启用';

  @override
  String get aiAgentsDisabled => '已禁用';

  @override
  String get aiAgentsNotInstalled => '未安装';

  @override
  String get aiAgentsAllowedOrigins => '允许来源';

  @override
  String get aiAgentsTimezone => '时区';

  @override
  String get aiAgentsNpmRegistry => 'NPM 镜像';

  @override
  String get aiAgentsBrowserEnabled => '启用浏览器工具';

  @override
  String get aiAgentsConfigFile => '配置文件';

  @override
  String get aiAgentsSaveConfig => '保存配置';

  @override
  String get aiAgentsAgentType => 'Agent 类型';

  @override
  String get aiAgentsOpenclaw => 'OpenClaw';

  @override
  String get aiAgentsCopaw => 'CoPaw';

  @override
  String get aiAgentsAppVersion => '应用版本';

  @override
  String get aiAgentsVersionRequired => '应用版本不能为空';

  @override
  String get aiAgentsWebUiPort => 'WebUI 端口';

  @override
  String get aiAgentsPortRequired => '请输入有效端口';

  @override
  String get aiAgentsAccount => '账号';

  @override
  String get aiAgentsAccountRequired => '请选择账号';

  @override
  String get aiAgentsModel => '模型';

  @override
  String get aiAgentsModelRequired => '请选择模型';

  @override
  String get aiAgentsTokenOptional => 'Token（可选）';

  @override
  String get aiAgentsNameRequired => '名称不能为空';

  @override
  String get aiAgentsProvider => '供应商';

  @override
  String get aiAgentsProviderRequired => '请选择供应商';

  @override
  String get aiAgentsApiKey => 'API Key';

  @override
  String get aiAgentsApiKeyRequired => 'API Key 不能为空';

  @override
  String get aiAgentsBaseUrl => 'Base URL';

  @override
  String get aiAgentsApiType => 'API 类型';

  @override
  String get aiAgentsApiTypeRequired => 'API 类型不能为空';

  @override
  String get aiAgentsRememberApiKey => '记住 API Key';

  @override
  String get aiAgentsSyncAgents => '同步关联 Agent';

  @override
  String get aiAgentsVerify => '校验';

  @override
  String get aiAgentsVerified => '已校验';

  @override
  String get aiAgentsUnverified => '未校验';

  @override
  String get aiAgentsAllProviders => '全部供应商';

  @override
  String get aiAgentsBrowserConfig => '浏览器配置';

  @override
  String get aiAgentsBrowserDefaultProfile => '默认 Profile';

  @override
  String get aiAgentsBrowserExecutablePath => '可执行文件路径';

  @override
  String get aiAgentsBrowserHeadless => '无界面模式';

  @override
  String get aiAgentsBrowserNoSandbox => '禁用沙箱';

  @override
  String get aiAgentsSaveBrowserConfig => '保存浏览器配置';

  @override
  String get aiAgentsBrowserDefaultProfileRequired => '默认 Profile 不能为空';

  @override
  String get aiAgentsFeishuPairing => '飞书配对';

  @override
  String get aiAgentsPairingCode => '配对码';

  @override
  String get aiAgentsApprovePairing => '审批配对';

  @override
  String get aiAgentsPairingCodeRequired => '请输入配对码';

  @override
  String get aiAgentsPairingApproveSuccess => '配对审批成功';

  @override
  String get containerNetworkIdLabel => 'ID';

  @override
  String get containerNetworkDriverLabel => '驱动';

  @override
  String get containerNetworkScopeLabel => '作用域';

  @override
  String get containerNetworkInternalLabel => '内部';

  @override
  String get containerNetworkAttachableLabel => '可连接';

  @override
  String containerNetworkDriverChip(String driver) {
    return '驱动: $driver';
  }

  @override
  String get containerNetworkSystemChip => '系统';

  @override
  String get containerNetworkEnableIPv6 => '启用 IPv6';

  @override
  String get containerNetworkLabelsLabel => '标签';

  @override
  String get containerNetworkLabelsHint => 'key1=value1,key2=value2';

  @override
  String get volumeDetailDriver => '驱动';

  @override
  String get volumeDetailMountpoint => '挂载点';

  @override
  String get volumeDetailLabels => '标签';

  @override
  String get volumeDetailOptions => '选项';

  @override
  String get volumeFormLabels => '标签';

  @override
  String get volumeFormLabelsHint => '每行一个 key=value';

  @override
  String get volumeFormOptions => '挂载选项';

  @override
  String get volumeFormOptionsHint => '每行一个 key=value';

  @override
  String get securityGatewayPageTitle => '安全与网关';

  @override
  String get securityGatewayUnifiedSummaryTitle => '统一安全摘要';

  @override
  String get securityGatewaySummarySection => '安全摘要';

  @override
  String get securityGatewayEntryFocusLabel => '入口焦点';

  @override
  String get securityGatewayAvailable => '可用';

  @override
  String get securityGatewayUnavailable => '不可用';

  @override
  String get securityGatewayWebsiteExpiringLabel => '网站证书过期';

  @override
  String securityGatewayCertificateCount(int count) {
    return '$count 个证书';
  }

  @override
  String get securityGatewayLatestApplyLabel => '最近操作';

  @override
  String get securityGatewayQuickActionsSection => '快捷操作';

  @override
  String get securityGatewayCertificateCenterAction => '证书中心';

  @override
  String get securityGatewayOpenRestyHttpsAction => 'OpenResty HTTPS';

  @override
  String get securityGatewayRollbackSuccess => '已回滚最近的本地快照。';

  @override
  String get securityGatewayRollbackEmpty => '无可用回滚快照。';

  @override
  String get securityGatewayRollbackLatestAction => '回滚最近';

  @override
  String get securityGatewayPanelTlsSection => '面板 TLS';

  @override
  String get securityGatewayStatusLabel => '状态';

  @override
  String get securityGatewayLoaded => '已加载';

  @override
  String get securityGatewayRiskLabel => '风险';

  @override
  String get securityGatewayNoPanelTlsRisk => '未检测到面板 TLS 风险';

  @override
  String get securityGatewayRecentLabel => '最近';

  @override
  String get securityGatewayOpenPanelTlsAction => '打开面板 TLS 详情';

  @override
  String get securityGatewayWebsiteCertsSection => '网站证书';

  @override
  String get securityGatewaySummaryLabel => '摘要';

  @override
  String securityGatewayCertsLoadedCount(int count) {
    return '已加载 $count 个证书';
  }

  @override
  String securityGatewayExpiringSoonCount(int count) {
    return '$count 个即将过期';
  }

  @override
  String get securityGatewayOpenCertCenterAction => '打开证书中心';

  @override
  String get securityGatewayOpenWebsiteStrategyAction => '打开当前网站策略';

  @override
  String get securityGatewayOpenRestyGatewaySection => 'OpenResty 网关';

  @override
  String get securityGatewayOpenOpenRestyAction => '打开 OpenResty 控制台';

  @override
  String get securityGatewayEntryPanelTls => '面板 TLS';

  @override
  String get securityGatewayEntryWebsiteCerts => '网站证书';

  @override
  String get securityGatewayEntryOpenResty => 'OpenResty 网关';

  @override
  String get securityGatewayOpenRestyLabel => 'OpenResty';

  @override
  String get securityGatewayRunning => '运行中';

  @override
  String get securityGatewayInactive => '未运行';

  @override
  String get securityGatewayEnabled => '已启用';

  @override
  String get securityGatewayDisabled => '已禁用';

  @override
  String get securityGatewayRiskPanelTlsExpiredTitle => '面板 TLS 已过期';

  @override
  String get securityGatewayRiskPanelTlsExpiredMessage => '面板 TLS 证书已过期，需要更换。';

  @override
  String get securityGatewayRiskWebsiteCertsExpiringTitle => '网站证书即将过期';

  @override
  String securityGatewayRiskWebsiteCertsExpiringMessage(int count) {
    return '$count 个网站证书将在 30 天内过期。';
  }

  @override
  String get securityGatewayRiskOpenRestyUnavailableTitle => 'OpenResty 状态不可用';

  @override
  String get securityGatewayRiskOpenRestyUnavailableMessage => '网关未报告为活跃状态。';

  @override
  String get securityGatewayNoRecentSnapshot => '无最近本地快照';

  @override
  String get websiteSiteSslPageTitle => 'HTTPS 策略';

  @override
  String websiteSiteSslPageTitleWithDomain(String domain) {
    return 'HTTPS 策略 · $domain';
  }

  @override
  String get websiteSiteSslRiskNoticesTitle => '风险提示';

  @override
  String get websiteSiteSslCurrentCertSection => '当前证书';

  @override
  String get websiteSiteSslNoCertificateBound => '未绑定证书';

  @override
  String get websiteSiteSslProviderRow => '提供商';

  @override
  String get websiteSiteSslExpirationRow => '到期时间';

  @override
  String get websiteSiteSslCurrentModeRow => '当前模式';

  @override
  String get websiteSiteSslStrategySection => 'HTTPS 策略';

  @override
  String get websiteSiteSslHttpModeRow => 'HTTP 模式';

  @override
  String get websiteSiteSslCertTypeRow => '证书类型';

  @override
  String get websiteSiteSslEditStrategyAction => '编辑策略';

  @override
  String get websiteSiteSslPreviewDiffAction => '预览差异';

  @override
  String get websiteSiteSslStrategyDiffTitle => '策略差异预览';

  @override
  String get websiteSiteSslCertActionsSection => '证书操作';

  @override
  String get websiteSiteSslSelectedCertRow => '已选证书';

  @override
  String get websiteSiteSslOpenCertCenterAction => '打开证书中心';

  @override
  String get websiteSiteSslRollbackSuccess => '已回滚上一次成功的 HTTPS 策略。';

  @override
  String get websiteSiteSslRollbackAction => '回滚上次变更';

  @override
  String get websiteSiteSslAdvancedSection => '高级';

  @override
  String get websiteSiteSslAdvancedDescription =>
      '使用高级页面处理证书获取/上传/更新等不在绑定策略路径中的流程。';

  @override
  String get websiteSiteSslOpenAdvancedAction => '打开高级 SSL 页面';

  @override
  String get websiteSiteSslUpdateDialogTitle => '更新 HTTPS 策略';

  @override
  String get websiteSiteSslEnableHttpsLabel => '启用 HTTPS';

  @override
  String get websiteSiteSslNoCertificate => '无证书';

  @override
  String get websiteSiteSslPreviewAction => '预览';

  @override
  String get websiteSiteSslRiskNoCertTitle => '启用 HTTPS 但未选择证书';

  @override
  String get websiteSiteSslRiskNoCertMessage => '请先选择有效证书再启用 HTTPS。';

  @override
  String get websiteSiteSslRiskDomainMismatchTitle => '域名不匹配';

  @override
  String get websiteSiteSslRiskDomainMismatchMessage => '所选证书的主域名与当前网站域名不匹配。';

  @override
  String get websiteSiteSslRiskExpiredCertTitle => '证书已过期';

  @override
  String get websiteSiteSslRiskExpiredCertMessage => '所选证书已过期。';

  @override
  String get websiteSiteSslRiskExpiringSoonTitle => '证书即将过期';

  @override
  String get websiteSiteSslRiskExpiringSoonMessage => '所选证书应尽快更换。';

  @override
  String get websiteSiteSslDiffLabelHttps => 'HTTPS';

  @override
  String get websiteSiteSslDiffLabelHttpMode => 'HTTP 模式';

  @override
  String get websiteSiteSslDiffLabelCertificate => '证书';

  @override
  String get websiteSiteSslDiffLabelExpiration => '到期时间';

  @override
  String get websiteSiteSslDiffLabelProvider => '提供商';

  @override
  String phpExtensionsRecordsTitle(String title) {
    return '$title 记录';
  }

  @override
  String get phpExtensionsLabel => '扩展';

  @override
  String get commonUpdated => '更新成功';

  @override
  String get commonUpdateFailed => '更新失败';

  @override
  String get commonOperationFailed => '操作失败';

  @override
  String get commonOperationSuccess => '操作成功';

  @override
  String get commonDeleted => '删除成功';

  @override
  String get commonDeleteFailed => '删除失败';

  @override
  String get commonTestConnection => '测试连接';

  @override
  String get commonTestPassed => '连接测试通过';

  @override
  String get commonTestFailed => '连接测试失败';

  @override
  String get commonAddress => '地址';

  @override
  String get commonVersion => '版本';

  @override
  String get commonStatus => '状态';

  @override
  String get commonSize => '大小';

  @override
  String get commonType => '类型';

  @override
  String get commonCommand => '命令';

  @override
  String get commonImage => '镜像';

  @override
  String get commonTimeout => '超时';

  @override
  String get commonOk => '确定';

  @override
  String get commonAction => '操作';

  @override
  String get commonEnable => '启用';

  @override
  String get commonWebsiteIds => '网站 ID（逗号分隔）';

  @override
  String get commonTimeoutSeconds => '超时（秒）';

  @override
  String get websiteHttpsUpdateFailed => '更新 HTTPS 配置失败';

  @override
  String get websiteHttpsHsts => 'HSTS';

  @override
  String get websiteHttpsSslCertificate => 'SSL 证书';

  @override
  String get websiteRedirectTitle => '重定向';

  @override
  String get websiteRedirectEmpty => '暂无重定向规则';

  @override
  String get websiteCorsTitle => 'CORS';

  @override
  String get websiteLeechTitle => '防盗链';

  @override
  String get websiteLeechProtection => '防盗链保护';

  @override
  String get websiteLogClear => '清空日志';

  @override
  String get websiteLogEmpty => '暂无日志';

  @override
  String get websiteAuthBasicTitle => '基础认证';

  @override
  String get websiteAuthBasicEmpty => '暂无认证用户';

  @override
  String get websiteResourceTitle => '资源';

  @override
  String get websiteLoadBalancerTitle => '负载均衡';

  @override
  String get websiteLoadBalancerEmpty => '暂无负载均衡';

  @override
  String get routingRulesBatchActions => '批量操作';

  @override
  String get routingRulesBatchProxyStatus => '批量更新代理状态';

  @override
  String get routingRulesBatchDeleteProxy => '批量删除代理';

  @override
  String get routingRulesBatchRedirectFile => '批量保存重定向配置';

  @override
  String get routingRulesBatchLoadBalancerFile => '批量保存负载均衡配置';

  @override
  String get routingRulesBatchInvalidIds => '没有有效的网站 ID。';

  @override
  String routingRulesBatchResult(int success, int failed) {
    return '批量操作完成：成功 $success 个，失败 $failed 个。';
  }

  @override
  String get fileShareTitle => '文件分享';

  @override
  String get fileShareEmpty => '暂无分享';

  @override
  String get wgetTitle => 'WGET 下载';

  @override
  String get wgetEmpty => '暂无下载任务';

  @override
  String get wgetStopFailed => '停止失败';

  @override
  String get wgetStopped => '已停止';

  @override
  String get fileHistoryEmpty => '暂无历史';

  @override
  String get fileHistoryRestore => '恢复';

  @override
  String get fileHistoryRestored => '恢复成功';

  @override
  String get fileHistoryRestoreFailed => '恢复失败';

  @override
  String get filePermissionApply => '应用';

  @override
  String get filePermissionRecursive => '递归';

  @override
  String get filePermissionOwner => '所有者（如 root）';

  @override
  String get filePermissionGroup => '用户组（如 root）';

  @override
  String get filePermissionMode => '权限（如 0644、0755）';

  @override
  String get filePermissionUpdated => '权限已更新';

  @override
  String get recycleBinStatusTitle => '回收站状态';

  @override
  String get recycleBinTitle => '回收站';

  @override
  String get aiGpuHistoryTitle => 'GPU 历史';

  @override
  String get aiGpuHistoryEmpty => '暂无 GPU 数据';

  @override
  String get mcpServerDetailServerName => '服务器名称';

  @override
  String get mcpServerDetailSyncStatus => '同步状态';

  @override
  String get mcpServerDetailSynced => '状态已同步';

  @override
  String get mcpServerDetailSyncFailed => '同步失败';

  @override
  String get mcpServerDetailTestFailed => '测试失败';

  @override
  String get aiAccountsTitle => 'AI 账户';

  @override
  String get aiAccountsEmpty => '暂无账户';

  @override
  String get aiOllamaTitle => 'Ollama 模型';

  @override
  String get aiOllamaEmpty => '暂无模型';

  @override
  String get aiOllamaSync => '同步';

  @override
  String get aiOllamaSynced => '同步成功';

  @override
  String get aiOllamaSyncFailed => '同步失败';

  @override
  String get aiOllamaLoadFailed => '加载失败';

  @override
  String get aiOllamaLoading => '加载中';

  @override
  String get aiOllamaModified => '修改时间';

  @override
  String get aiAgentsTitle => 'AI 智能体';

  @override
  String get aiHermesSessionsTitle => '聊天会话';

  @override
  String get aiHermesSessionsEmpty => '没有聊天会话';

  @override
  String get aiHermesSessionsRename => '重命名会话';

  @override
  String get aiHermesSessionsTitleField => '会话标题';

  @override
  String get aiHermesSessionsDeleteConfirm => '删除这个聊天会话？';

  @override
  String get aiAgentsResetToken => '重置令牌';

  @override
  String get aiAgentsResetTokenConfirmMessage => '现有令牌会立即失效，确认继续？';

  @override
  String get aiAgentsModelConfig => '模型配置';

  @override
  String get aiAgentsModelConfigAccount => '选择 AI 账户';

  @override
  String get aiAgentsModelConfigModel => '选择模型';

  @override
  String get aiAgentsModelConfigNoAccounts => '没有可用的 AI 账户';

  @override
  String get aiAgentsModelConfigNoModels => '该账户没有可用模型';

  @override
  String get aiAccountModelsTitle => '账户模型';

  @override
  String get aiAccountModelsEmpty => '该账户没有模型';

  @override
  String get aiAccountModelsAdd => '新增模型';

  @override
  String get aiAccountModelsEdit => '编辑模型';

  @override
  String get aiAccountModelsDeleteConfirm => '从账户中移除这个模型？';

  @override
  String get aiAccountModelFieldId => '模型 ID';

  @override
  String get aiAccountModelFieldName => '显示名称';

  @override
  String get aiAccountModelFieldRequired => '不能为空';

  @override
  String get aiAccountModelFieldContextWindow => '上下文窗口';

  @override
  String get aiAccountModelFieldMaxTokens => '最大 token';

  @override
  String get aiAccountModelFieldInput => '输入类型（逗号分隔）';

  @override
  String get aiAccountModelFieldReasoning => '推理模式';

  @override
  String get aiAgentChannelsTitle => '智能体渠道';

  @override
  String get aiAgentChannelsFeishu => '飞书';

  @override
  String get aiAgentChannelsTelegram => 'Telegram';

  @override
  String get aiAgentChannelsEnabled => '已启用';

  @override
  String get aiAgentChannelsDisabled => '未启用';

  @override
  String get aiAgentChannelsDmPolicy => '私聊策略';

  @override
  String get aiAgentChannelsBotName => '机器人名称';

  @override
  String get aiAgentChannelsAppId => '应用 ID';

  @override
  String get aiAgentChannelsAppSecret => '应用密钥';

  @override
  String get aiAgentChannelsBotToken => '机器人令牌';

  @override
  String get aiAgentChannelsProxy => '代理地址';

  @override
  String get aiAgentChannelsDiscord => 'Discord';

  @override
  String get aiAgentChannelsWecom => '企业微信';

  @override
  String get aiAgentChannelsDingTalk => '钉钉';

  @override
  String get aiAgentChannelsQQBot => 'QQ 机器人';

  @override
  String get aiAgentChannelsGroupPolicy => '群聊策略';

  @override
  String get aiAgentChannelsAllowFrom => '允许的私聊用户';

  @override
  String get aiAgentChannelsGroupAllowFrom => '允许的群聊用户';

  @override
  String get aiAgentChannelsClientId => '客户端 ID';

  @override
  String get aiAgentChannelsClientSecret => '客户端密钥';

  @override
  String get aiAgentChannelsBotId => '机器人 ID';

  @override
  String get aiAgentChannelsSecret => '密钥';

  @override
  String get aiAgentChannelsWeixin => '微信';

  @override
  String get aiAgentChannelsWeixinLogin => '扫码登录';

  @override
  String get aiAgentChannelsWeixinUnbind => '解绑';

  @override
  String get aiAgentChannelsWeixinUnbindConfirm => '把这个智能体的微信渠道解绑？';

  @override
  String get aiAgentChannelsInstallPlugin => '安装渠道插件';

  @override
  String get aiAgentChannelsApprovePairing => '批准配对码';

  @override
  String get aiAgentChannelsPairingCode => '配对码';

  @override
  String get aiAgentChannelsAddBot => '添加机器人';

  @override
  String get aiAgentChannelsEditBot => '编辑机器人';

  @override
  String get aiAgentChannelsAccountId => '账号标识';

  @override
  String get aiAgentChannelsDefaultAccount => '默认账号';

  @override
  String get aiAgentChannelsListHelper => '多项之间用逗号或换行分隔';

  @override
  String get aiAgentChannelsStreaming => '流式回复';

  @override
  String get aiAgentChannelsThreadSession => '话题会话';

  @override
  String get aiAgentChannelsReplyMode => '回复模式';

  @override
  String get aiAgentChannelsRequireMention => '需要 @ 提及';

  @override
  String get aiAgentChannelsGroupSessionScope => '群会话粒度';

  @override
  String get aiAgentChannelsSeparateSession => '按会话分开';

  @override
  String get aiAgentChannelsSharedMemory => '跨会话共享记忆';

  @override
  String get aiAgentChannelsAsyncMode => '异步模式';

  @override
  String get aiAgentChannelsAckText => '确认文案';

  @override
  String get aiAgentChannelsBots => '机器人';

  @override
  String get aiAgentChannelsPolicyPairing => '配对';

  @override
  String get aiAgentChannelsPolicyOpen => '开放';

  @override
  String get aiAgentChannelsPolicyAllowlist => '白名单';

  @override
  String get aiAgentChannelsPolicyDisabled => '禁用';

  @override
  String get aiAgentChannelsMentionTrue => '必须';

  @override
  String get aiAgentChannelsMentionFalse => '不需要';

  @override
  String get aiAgentChannelsMentionOpen => '继承';

  @override
  String get aiAgentChannelsScopeGroup => '群组';

  @override
  String get aiAgentChannelsScopeGroupSender => '群组加发送者';

  @override
  String get aiAgentChannelsScopeGroupTopic => '群组加话题';

  @override
  String get aiAgentChannelsScopeGroupTopicSender => '群组加话题加发送者';

  @override
  String get aiAgentChannelsStreamOff => '关闭';

  @override
  String get aiAgentChannelsStreamPartial => '部分';

  @override
  String get aiAgentChannelsStreamBlock => '整段';

  @override
  String get aiAgentChannelsStreamProgress => '进度';

  @override
  String get databaseMongodbEmpty => '暂无数据库';

  @override
  String get databaseMysqlVariablesTitle => 'MySQL 变量';

  @override
  String get databaseMysqlVariablesEmpty => '暂无变量';

  @override
  String get databasePgPrivilegesTitle => 'PostgreSQL 权限';

  @override
  String get databasePgPrivilegesEmpty => '暂无权限';

  @override
  String get databaseRedisRdbTitle => 'RDB 持久化';

  @override
  String get databaseRedisRdbDesc => 'RDB 快照';

  @override
  String get databaseRedisAofTitle => 'AOF 持久化';

  @override
  String get databaseRedisAofDesc => '仅追加文件';

  @override
  String get databaseSlowLogTitle => '慢查询日志';

  @override
  String get databaseSlowLogEmpty => '暂无慢查询';

  @override
  String get databaseSlowLogDuration => '耗时';

  @override
  String get databaseRemoteTitle => '远程';

  @override
  String get databaseRemoteTimeoutLabel => '超时（秒）';

  @override
  String get databaseRemoteTestBeforeSave => '保存前请先测试连接';

  @override
  String get containerInspectEntrypoint => '入口点';

  @override
  String get containerInspectWorkingDir => '工作目录';

  @override
  String get containerInspectGateway => '网关';

  @override
  String get dockerConfigTitle => 'Docker 配置';

  @override
  String get dockerAdvancedOptions => '高级选项';

  @override
  String get dockerLogMaxSize => '日志文件上限';

  @override
  String get dockerLogMaxFile => '日志保留个数';

  @override
  String get dockerResourceLimit => '资源限制';

  @override
  String get dockerRepoSearch => '搜索镜像仓库';

  @override
  String get dockerRepoStatus => '检查仓库状态';

  @override
  String get dockerIpv6Option => 'IPv6 选项';

  @override
  String get containerMaintenanceTitle => '容器维护';

  @override
  String get containerMaintenanceCommitTitle => '提交容器';

  @override
  String get containerMaintenanceCommitMessage => '提交信息（可选）';

  @override
  String get containerMaintenanceNewImageName => '新镜像名（如 myimage:v1）';

  @override
  String get containerMaintenanceCommit => '提交';

  @override
  String get containerMaintenanceCommitted => '提交成功';

  @override
  String get containerMaintenanceCommitFailed => '提交失败';

  @override
  String get containerMaintenancePruneTitle => '清理已停止容器';

  @override
  String get containerMaintenancePruneDesc => '清理全部已停止的容器以释放磁盘空间。';

  @override
  String get containerMaintenancePrune => '清理';

  @override
  String get containerMaintenancePruneFailed => '清理失败';

  @override
  String get containerMaintenanceContainerId => '容器 ID';

  @override
  String get containerFilesTitle => '文件';

  @override
  String get containerFilesEmpty => '暂无文件';

  @override
  String get containerFilesDirectory => '目录';

  @override
  String containerFilesSizeBytes(String size) {
    return '$size 字节';
  }

  @override
  String get imageOpsTitle => '镜像操作';

  @override
  String get imageOpsPushImage => '推送镜像';

  @override
  String get imageOpsPush => '推送';

  @override
  String get imageOpsPushStarted => '推送已开始';

  @override
  String get imageOpsPushFailed => '推送失败';

  @override
  String get imageOpsSaveImage => '保存镜像为 Tar';

  @override
  String get imageOpsImageSaved => '镜像已保存';

  @override
  String get imageOpsTagImage => '标记镜像';

  @override
  String get imageOpsTag => '标记';

  @override
  String get imageOpsTagged => '标记成功';

  @override
  String get imageOpsTagFailed => '标记失败';

  @override
  String get imageOpsSourceImage => '源镜像';

  @override
  String get imageOpsTargetTag => '目标标签';

  @override
  String get imageOpsImageName => '镜像名';

  @override
  String get imageOpsImageNameHint => '镜像名（如 registry/myimage:v1）';

  @override
  String get toolboxSupervisorTitle => 'Supervisor';

  @override
  String get toolboxSupervisorStatusTitle => 'Supervisor 状态';

  @override
  String get toolboxSupervisorProcesses => '进程列表';

  @override
  String get toolboxSupervisorEmpty => '暂无进程';

  @override
  String get toolboxSupervisorNotInit => '未初始化';

  @override
  String get monitorSettingsStatus => '监控状态';

  @override
  String fileHistoryTitleWith(String path) {
    return '历史: $path';
  }

  @override
  String filePermissionTitleWith(int count) {
    return '权限（$count 个文件）';
  }

  @override
  String aiOllamaSizeWith(String size) {
    return '大小: $size';
  }

  @override
  String aiAgentsTypeWith(String type) {
    return '类型: $type';
  }

  @override
  String databaseMongodbSizeWith(String size) {
    return '大小: $size';
  }

  @override
  String databasePgPrivilegeWith(String privileges) {
    return '权限: $privileges';
  }

  @override
  String databaseSlowLogTimeWith(String time) {
    return '时间: $time';
  }

  @override
  String containerInspectIpWith(String ip) {
    return 'IP: $ip';
  }

  @override
  String get containerInspectIpLabel => 'IP 地址';

  @override
  String monitorSettingsEdit(String key) {
    return '编辑 $key';
  }

  @override
  String get containerInspectTitle => '检查';

  @override
  String get orchestrationTemplates => '模版';

  @override
  String get composeTemplateCreate => '创建模版';

  @override
  String get composeTemplateEdit => '编辑模版';

  @override
  String get composeTemplateContent => '模版内容';

  @override
  String get composeTemplateNameRequired => '请输入模版名称';

  @override
  String get composeTemplateEmpty => '暂无模版';

  @override
  String get containerTerminal => '终端';

  @override
  String composeTemplateDeleteConfirm(String name) {
    return '删除模版 $name ？';
  }

  @override
  String get toolboxClamFilesTitle => '配置文件';

  @override
  String get toolboxClamFileContent => '文件内容';

  @override
  String get toolboxClamFileReadonly => '日志内容（只读）';

  @override
  String get toolboxClamCronExpression => 'Cron 表达式';

  @override
  String get toolboxClamInfectedDirectory => '感染文件目录';

  @override
  String get logsCenterTabWebsite => '网站日志';

  @override
  String get logsWebsiteSelectorLabel => '选择网站';

  @override
  String get databaseUserListTitle => '数据库用户';

  @override
  String get databaseUserChangePassword => '修改密码';

  @override
  String databaseUserDeleteConfirm(String name) {
    return '删除用户 $name ？';
  }

  @override
  String databaseDeleteConfirmMessage(String name) {
    return '确认删除数据库 $name 吗？此操作不可撤销。';
  }

  @override
  String databaseDeleteDependenciesMessage(int count, String names) {
    return '该数据库有 $count 个依赖对象：$names。删除数据库会一并移除这些依赖。';
  }

  @override
  String get databaseUserNewPasswordLabel => '新密码';

  @override
  String get aiAgentPluginsTitle => '智能体插件';

  @override
  String get aiAgentInstalledPlugins => '已安装插件';

  @override
  String get aiAgentPluginMarket => '插件市场';

  @override
  String get aiAgentPluginSearchHint => '搜索市场插件';

  @override
  String get aiAgentPluginMarketEmpty => '搜索市场以发现插件';

  @override
  String get aiAgentPluginInstallConfirm => '安装该插件？';

  @override
  String get aiAgentPluginUninstall => '卸载';

  @override
  String get aiAgentPluginUpgrade => '升级';

  @override
  String get hostDiagnosticsTitle => '运行时诊断';

  @override
  String get hostDiagnosticsSummary => '诊断摘要';

  @override
  String get hostDiagnosticsCaptureTitle => '采集性能剖析';

  @override
  String get hostDiagnosticsDuration => '时长';

  @override
  String get hostDiagnosticsCapture => '采集';

  @override
  String get hostDiagnosticsGoroutines => 'Goroutine 转储';

  @override
  String get hostDiagnosticsCaptureDone => '剖析采集完成';

  @override
  String get toolboxClamFreshStart => 'Freshclam 启动';

  @override
  String get toolboxClamFreshStop => 'Freshclam 停止';

  @override
  String get toolboxClamFreshRestart => 'Freshclam 重启';

  @override
  String get websiteRoutingProxyStatusDelete => '代理状态 / 删除';

  @override
  String get databaseSourceAll => '全部';

  @override
  String get databaseSourceLocal => '本地';

  @override
  String get databaseSourceRemote => '远程';

  @override
  String get databaseFormPgSuperuser => 'PostgreSQL 超级用户';

  @override
  String get filePreviewLoadFailed => '文件加载失败';

  @override
  String get filePreviewSaveFailed => '文件保存失败';

  @override
  String get filePreviewLoadSuccess => '文件已加载';

  @override
  String get dashboardRefreshInterval => '刷新间隔';

  @override
  String get dashboardInterval3s => '3秒';

  @override
  String get dashboardInterval5s => '5秒 (默认)';

  @override
  String get dashboardInterval10s => '10秒';

  @override
  String get dashboardInterval30s => '30秒';

  @override
  String get dashboardInterval1m => '1分钟';

  @override
  String get filePreviewLoadImageFailed => '图片加载失败';

  @override
  String get filePreviewLoadPdfFailed => 'PDF 加载失败';

  @override
  String get filePreviewVideoNotInitialized => '视频播放器未初始化';

  @override
  String get websitesTemplateTitle => '网站模版';

  @override
  String get websitesTemplateOutputsTitle => '模版输出';

  @override
  String get websitesTemplateCreate => '新建模版';

  @override
  String get websitesTemplateEdit => '编辑模版';

  @override
  String get websitesTemplateName => '模版名称';

  @override
  String get websitesTemplateType => '模版类型';

  @override
  String get websitesTemplateTypeSingle => '单文件';

  @override
  String get websitesTemplateTypeMulti => '压缩包';

  @override
  String get websitesTemplateContent => '模版内容';

  @override
  String get websitesTemplateRemark => '备注';

  @override
  String get websitesTemplateVariables => '变量定义';

  @override
  String get websitesTemplateSearchHint => '按名称搜索';

  @override
  String get websitesTemplateEmpty => '暂无网站模版';

  @override
  String get websitesTemplateOutputEmpty => '暂无模版输出';

  @override
  String get websitesTemplateOutputName => '输出名称';

  @override
  String get websitesTemplateOutputPath => '输出路径';

  @override
  String get websitesTemplateGenerate => '生成输出';

  @override
  String get websitesTemplatePreview => '预览';

  @override
  String get websitesTemplateDeleteConfirm => '确定删除此模版吗？';

  @override
  String get websitesTemplateOutputDeleteConfirm => '确定删除此输出吗？';

  @override
  String get websitesTemplateRequired => '请填写必填字段';

  @override
  String get websitesTemplateLoadFailed => '加载模版失败';

  @override
  String get firewallV2Title => '防火墙管理';

  @override
  String get firewallV2SectionTitle => '统一防火墙';

  @override
  String get firewallV2SectionDesc => '按系统防火墙、转发、Docker 保护与设置四类管理';

  @override
  String get firewallV2SystemRules => '系统防火墙规则';

  @override
  String get firewallV2SystemRulesDesc => '统一规则清单、备份与原生详情';

  @override
  String get firewallV2Forward => '端口转发';

  @override
  String get firewallV2ForwardDesc => '转发规则与启用状态';

  @override
  String get firewallV2Docker => 'Docker 端口保护';

  @override
  String get firewallV2DockerDesc => '已发布端口与保护策略';

  @override
  String get firewallV2Settings => '防火墙设置';

  @override
  String get firewallV2SettingsDesc => '后端、IPv6、白名单与禁 Ping';

  @override
  String get firewallV2EnableForwardAction => '启用转发';

  @override
  String get firewallV2DockerInitializeAction => '初始化';

  @override
  String get firewallV2DockerBindAction => '绑定';

  @override
  String get firewallV2DockerUnbindAction => '解绑';

  @override
  String get firewallV2DockerActionLabel => 'Docker 守卫操作';

  @override
  String get firewallV2IPv6Enable => '启用 IPv6';

  @override
  String get firewallV2ConfirmTitle => '确认防火墙变更';

  @override
  String get firewallV2LoadFailed => '加载防火墙信息失败';

  @override
  String get firewallV2Empty => '暂无记录';

  @override
  String get firewallV2RuleSearch => '规则清单';

  @override
  String get firewallV2ForwardSearch => '转发规则';

  @override
  String get firewallV2DockerPorts => '监听端口';

  @override
  String get firewallV2Backups => '规则备份';

  @override
  String get firewallV2Whitelist => '端口白名单';

  @override
  String get firewallV2Refresh => '刷新';

  @override
  String get commonErrorServer => '服务器处理请求失败，请稍后重试';

  @override
  String get commonErrorNetwork => '网络连接失败，请检查服务器地址与网络';

  @override
  String get commonErrorUnauthorized => '登录凭据已失效，请更新服务器的 API Key';

  @override
  String get commonErrorBadRequest => '请求被服务器拒绝';

  @override
  String get commonErrorNotFound => '请求的资源不存在';

  @override
  String get commonRefreshSuccess => '刷新成功';

  @override
  String get aiOllamaEmptyDesc => '创建模型或同步 Ollama 模型后会显示在这里。';

  @override
  String get aiNoGpuDataDesc => '该服务器没有上报 GPU 信息，或面板版本不提供 GPU 数据。';

  @override
  String get aiAgentsNoAgentsDesc => '创建 Agent 后可以在这里查看状态与详情。';

  @override
  String get aiMcpNoServersDesc => '创建 MCP 服务器后可以在这里绑定域名。';

  @override
  String get databaseEmptyDesc => '创建数据库后可以在这里管理账号与备份。';

  @override
  String get databaseRemoteEmptyDesc => '添加远程数据库后会显示在这里。';

  @override
  String get databaseContainerNotRunning => '数据库容器未运行，请在应用管理中启动对应的数据库应用。';

  @override
  String get monitorGpuUnavailable => '未检测到可用的 GPU 设备';

  @override
  String get monitorAll => '全部';

  @override
  String get monitorIoDeviceLabel => '磁盘 IO 设备';

  @override
  String get monitorIoDeviceHelper => '优先选择具体设备，all 常返回空数据。';

  @override
  String get monitorNetworkInterfaceLabel => '网络接口';

  @override
  String get monitorNetworkInterfaceHelper => '优先选择具体网卡，all 常返回空数据。';

  @override
  String get monitorIoEmptyHint => '在监控设置中选择磁盘 IO 设备（例如 /dev/vda2）。';

  @override
  String get monitorNetworkEmptyHint => '在监控设置中选择网络接口（例如 eth0）。';

  @override
  String get monitorSeriesEmptyDesc => '面板暂未返回该指标的时间序列。';

  @override
  String get filePreviewUnsupported => '该文件类型不支持预览';

  @override
  String get filesPathLabel => '路径';

  @override
  String get filesTypeLabel => '类型';

  @override
  String get filesSizeLabel => '大小';

  @override
  String get commonDetails => '详情';

  @override
  String get commonShow => '显示';

  @override
  String get commonHide => '隐藏';

  @override
  String get commonBack => '返回';

  @override
  String get webVaultTitle => '浏览器中的 KenPanel';

  @override
  String get webVaultDescription =>
      '服务器配置保存在当前浏览器。API Key 与登录凭据经过加密，连接由浏览器直接发送到你的 1Panel。';

  @override
  String get webVaultPasswordMode => '使用本地密码';

  @override
  String get webVaultBrowserMode => '使用浏览器密钥';

  @override
  String get webVaultBrowserModeHelp =>
      '浏览器保存解密密钥，打开网页即可使用。能够使用此浏览器的人也能访问已保存的服务器。';

  @override
  String get webVaultPasswordModeHelp =>
      '关闭网页后需要重新输入密码。可以让浏览器的密码管理器保存密码。本应用不会上传本地密码与解密密钥。';

  @override
  String get webVaultPassword => '本地密码';

  @override
  String get webVaultConfirmPassword => '确认本地密码';

  @override
  String get webVaultPasswordRequired => '请输入本地密码';

  @override
  String get webVaultPasswordMismatch => '两次输入的密码需要相同';

  @override
  String get webVaultCreate => '创建本地存储';

  @override
  String get webVaultUnlock => '解锁本地存储';

  @override
  String get webVaultUnlockError => '密码错误或浏览器数据无法读取，原有数据已保留。';

  @override
  String get webVaultStorageError => '无法打开浏览器存储。请使用 HTTPS，并允许此网站保存数据。';

  @override
  String get webVaultRetention =>
      '正常关闭浏览器后数据仍会保存。清除网站数据、隐私浏览或浏览器回收存储空间可能删除数据。请保存服务器配置的备份。';

  @override
  String get webConnectionRequirements =>
      '支持 HTTP 与 HTTPS 地址。面板需要允许当前网站的跨域请求（CORS）。HTTPS 网页访问 HTTP 面板仍受浏览器限制；部分 Chrome/Edge 可授权访问局域网 HTTP 服务，Safari 暂不支持同类授权。';

  @override
  String get webConnectionAddressInvalid =>
      '请输入有效的 HTTP 或 HTTPS 地址，地址中不能包含用户名和密码';

  @override
  String get webHttpConnectionTitle => '确认使用 HTTP 连接';

  @override
  String get webHttpConnectionWarning =>
      'HTTP 不加密通信。认证签名和面板数据可能被截获或篡改；签名在有效期内可能被重放。请确认你信任当前网络，或使用加密的 VPN。浏览器仍会检查跨域、混合内容和局域网访问权限。';

  @override
  String get webHttpConnectionContinue => '我了解，继续连接';

  @override
  String get webConnectionTlsUnsupported => '浏览器需要可信证书，无法忽略 TLS 证书验证';

  @override
  String get webConnectionFailed =>
      '浏览器未能读取面板响应，请检查网络、CORS、混合内容与局域网权限；使用 HTTPS 时还需要可信证书。';

  @override
  String get webVaultInstallHint =>
      'iPhone 或 iPad：在 Safari 分享菜单中选择“添加到主屏幕”，即可从主屏幕打开。';

  @override
  String get webTerminalUnsupported =>
      '当前 1Panel 终端需要浏览器 WebSocket 无法设置的认证请求头。请打开你的 1Panel 网页面板使用终端。';

  @override
  String get appsListEmptyTitle => '暂无应用';

  @override
  String get websitesListEmptyTitle => '暂无网站';

  @override
  String get monitorSystemUsageTitle => '系统占用';

  @override
  String get monitorLoadAverageTitle => '系统负载';

  @override
  String get monitorHistoryTitle => '历史曲线';

  @override
  String get monitorHistoryEmpty => '暂无历史采样';

  @override
  String get monitorHistoryMinLabel => '最小';

  @override
  String get monitorHistoryAvgLabel => '平均';

  @override
  String get monitorHistoryMaxLabel => '最大';

  @override
  String get monitorHistoryHour1 => '1 小时';

  @override
  String get monitorHistoryHour6 => '6 小时';

  @override
  String get monitorHistoryHour24 => '24 小时';

  @override
  String get monitorHistoryHour168 => '7 天';

  @override
  String get monitorSettingTitle => '监控设置';

  @override
  String get monitorSettingEnabledLabel => '启用监控';

  @override
  String get monitorSettingIntervalLabel => '采样间隔（秒）';

  @override
  String get monitorSettingRetentionLabel => '保留天数';

  @override
  String get monitorSettingDefaultsTitle => '默认设备';

  @override
  String get monitorSettingNetworkLabel => '默认网卡';

  @override
  String get monitorSettingIOLabel => '默认磁盘';

  @override
  String get monitorSettingNone => '无';

  @override
  String get monitorSettingCleanAction => '清理监控数据';

  @override
  String get monitorSettingCleanConfirmTitle => '清理监控数据？';

  @override
  String get monitorSettingCleanConfirmMessage => '历史监控采样将被删除。';

  @override
  String get monitorSettingCleaned => '监控数据已清理';

  @override
  String get containerStateLabel => '状态';

  @override
  String get deleteConfirmTitle => '确认删除';

  @override
  String get deleteCannotUndoMessage => '删除后无法恢复';

  @override
  String get cronjobNameLabel => '名称';

  @override
  String get cronjobScheduleLabel => '执行周期';

  @override
  String get cronjobLastResultLabel => '最近结果';

  @override
  String get databaseNameLabel => '名称';

  @override
  String get databaseVersionLabel => '版本';

  @override
  String get backupRecordsDateLabel => '日期';

  @override
  String get dashboardCpuCoresLabel => 'CPU 核心数';

  @override
  String get dashboardPanelVersionLabel => '面板版本';

  @override
  String get databasesEmptyTitle => '暂无数据库';

  @override
  String get databasesEmptyHint => '在 1Panel 中创建数据库后，会在这里展示。';

  @override
  String get aiModelsEmptyTitle => '暂无模型';

  @override
  String get aiModelsEmptyHint => '在 1Panel 中添加模型后，会在这里展示。';

  @override
  String get backupsEmptyHint => '在 1Panel 中执行备份后，会在这里展示记录。';

  @override
  String get cronjobsEmptyHint => '在 1Panel 中创建计划任务后，会在这里展示。';

  @override
  String get appsEmptyHint => '前往应用商店安装应用后，会在这里展示。';

  @override
  String get websitesEmptyHint => '点击右上角添加按钮，创建第一个网站。';

  @override
  String get aiModelName => '模型名称';

  @override
  String get aiModelSize => '大小';

  @override
  String get aiModelModified => '修改时间';

  @override
  String get connect => '连接';

  @override
  String get addServer => '添加服务器';

  @override
  String get uninstallConfirm => '确认卸载';

  @override
  String get uninstallCannotUndo => '卸载后无法恢复';

  @override
  String get filesTypeFolder => '文件夹';

  @override
  String get filesTypeFile => '文件';

  @override
  String get filesFolderNameLabel => '文件夹名称';

  @override
  String get dashboardKernelVersionLabel => '内核版本';

  @override
  String get containerLogsEmpty => '暂无日志';

  @override
  String get settingsSystemBackdrop => '系统背景效果';

  @override
  String get settingsRestartRequired => '重启后生效';

  @override
  String get commonNone => '无';

  @override
  String get hostServersRefreshFailed => '刷新服务器列表失败。';

  @override
  String get hostServersActions => '服务器操作';

  @override
  String get hostServersSwitch => '切换';

  @override
  String get hostServersDeleteCurrentBlocked => '当前服务器无法删除，请先切换到其他服务器';

  @override
  String get hostServersNamePlaceholder => '我的服务器';

  @override
  String get hostServersUrlRequired => 'URL 不能为空。';

  @override
  String get hostServersUrlHttpRequired => 'URL 必须以 http:// 或 https:// 开头。';

  @override
  String get hostServersApiKeyRequired => 'API 密钥不能为空。';

  @override
  String get hostFilesPathPlaceholder => '输入路径并按回车';

  @override
  String get hostFilesFolderNamePlaceholder => '文件夹名称';

  @override
  String get hostFilesFolderNameEmpty => '文件夹名称不能为空。';

  @override
  String get hostContainersRefreshFailed => '刷新容器列表失败。';

  @override
  String get hostContainersStopContainer => '停止容器';

  @override
  String get hostContainersStartContainer => '启动容器';

  @override
  String get hostContainersRestartContainer => '重启容器';

  @override
  String get hostContainersDeleteContainer => '删除容器';

  @override
  String get hostContainersDeleteConfirm => '删除容器';

  @override
  String get hostAppsRefreshFailed => '刷新应用列表失败。';

  @override
  String get hostAppsInstallOpenresty => '安装 OpenResty';

  @override
  String get hostAppsStopApp => '停止应用';

  @override
  String get hostAppsStartApp => '启动应用';

  @override
  String get hostAppsUninstallApp => '卸载应用';

  @override
  String get hostAppsUninstallConfirm => '卸载应用';

  @override
  String get hostAppsOpenrestyInstallConfirm =>
      'OpenResty 将从应用商店下载并安装，可能需要几分钟，是否继续？';

  @override
  String get hostAppsOpenrestyInstallSubmitted => 'OpenResty 安装任务已提交。';

  @override
  String get hostWebsitesRefreshFailed => '刷新网站失败';

  @override
  String get hostWebsitesStopWebsite => '停止网站';

  @override
  String get hostWebsitesStartWebsite => '启动网站';

  @override
  String get hostWebsitesPrimaryDomainHint => '例如：example.com';

  @override
  String get hostWebsitesAliasHint => '留空时根据域名自动生成';

  @override
  String get hostWebsitesAddFailed => '添加网站失败';

  @override
  String get hostCommonOptional => '可选';

  @override
  String get hostCommonPortNumeric => '端口必须为数字。';

  @override
  String get hostOpenrestyRefreshFailed => '刷新 OpenResty 信息失败';

  @override
  String get hostOpenrestyConfigEmptyHint =>
      '# OpenResty 配置源码为空或不可用（/etc/nginx/nginx.conf）';

  @override
  String get hostOpenrestyConfigSource => '配置源码（/etc/nginx/nginx.conf）';

  @override
  String get hostOpenrestySaveConfig => '保存 OpenResty 配置';

  @override
  String get hostOpenrestySaveConfigConfirm =>
      '将使用编辑后的内容覆盖 /etc/nginx/nginx.conf。\n无效的配置可能导致托管的网站不可用。是否继续？';

  @override
  String get hostOpenrestySaveConfigFailed => '保存 OpenResty 配置失败';

  @override
  String get hostDatabaseCreate => '创建数据库';

  @override
  String get hostDatabaseRefreshFailed => '刷新数据库失败';

  @override
  String get hostDatabaseActions => '数据库操作';

  @override
  String get hostDatabasePasswordRequired => '请输入新密码。';

  @override
  String get hostDatabaseDeleteTitle => '删除数据库';

  @override
  String get hostDatabaseNameHint => '例如：app_db';

  @override
  String get hostDatabaseAddressHint => '例如：192.168.1.10';

  @override
  String get hostDatabasePortHint => '例如：3306';

  @override
  String get hostDatabaseCreateFailed => '创建数据库失败';

  @override
  String get hostDatabaseCreateRetryHint => '创建失败，请调整输入后重试。';

  @override
  String get hostDatabaseRemoteAddressRequired => '远程数据库必须填写地址。';

  @override
  String get hostDatabaseRemotePortRequired => '远程数据库必须填写端口。';

  @override
  String get hostDatabaseRemoteUsernameRequired => '远程数据库必须填写用户名。';

  @override
  String get hostDatabaseRemotePasswordRequired => '远程数据库必须填写密码。';

  @override
  String get hostOrchestrationRefreshFailed => '刷新编排失败';

  @override
  String get hostOrchestrationActions => '编排操作';

  @override
  String get hostOrchestrationUp => '启动';

  @override
  String get hostOrchestrationDown => '停止';

  @override
  String get hostOrchestrationDownTitle => '停止编排';

  @override
  String get hostOrchestrationNamePlaceholder => '例如 my-app';

  @override
  String get hostOrchestrationCreateFrom => '创建方式';

  @override
  String get hostOrchestrationFromPath => '从路径创建';

  @override
  String get hostOrchestrationFromContent => '从内容创建';

  @override
  String get hostOrchestrationFromTemplate => '从模板创建';

  @override
  String get hostOrchestrationComposeFilePath => '编排文件路径';

  @override
  String get hostOrchestrationPathPlaceholder =>
      '例如 /opt/1panel/docker/compose/my-app/docker-compose.yml';

  @override
  String get hostOrchestrationNewComposeContent => '新编排内容 (YAML)';

  @override
  String get hostOrchestrationFullReplacementHint => '完整替换：粘贴完整的新配置；内容为空将被拒绝';

  @override
  String get hostOrchestrationTemplateId => '模板 ID';

  @override
  String get hostOrchestrationTemplateIdPlaceholder => '例如 1';

  @override
  String get hostOrchestrationCreateFailed => '创建编排失败';

  @override
  String get hostOrchestrationContentRequired => '编排内容不能为空';

  @override
  String get hostOrchestrationEditTitle => '编辑编排';

  @override
  String get hostOrchestrationReplace => '替换';

  @override
  String get hostOrchestrationSaveFailedReopen => '保存失败，编辑器将保留内容重新打开，请重试';

  @override
  String get hostOrchestrationPathRequired => '编排文件路径不能为空';

  @override
  String get hostOrchestrationTemplateIdRequired => '模板 ID 不能为空';

  @override
  String get hostOrchestrationTemplateIdInteger => '模板 ID 必须为整数';

  @override
  String get hostCommonCreateFailed => '创建失败，请调整输入后重试';

  @override
  String get hostCommonSaveFailed => '保存失败，请调整输入后重试';

  @override
  String get hostCronJobsCreateTask => '创建任务';

  @override
  String get hostCronJobsRefreshFailed => '刷新计划任务失败';

  @override
  String get hostCronJobsLastRun => '上次执行';

  @override
  String get hostCronJobsTaskActions => '任务操作';

  @override
  String get hostCronJobsDeleteTaskTitle => '删除任务';

  @override
  String get hostCronJobsNamePlaceholder => '例如 清理日志';

  @override
  String get hostCronJobsScriptReplaceHint => '可选；提交后将替换已保存的脚本';

  @override
  String get hostCronJobsScriptPlaceholder => '可选 Shell 脚本';

  @override
  String get hostCronJobsEditTask => '编辑任务';

  @override
  String get hostCronJobsSaveFailed => '保存任务失败';

  @override
  String get hostCronJobsCreateFailed => '创建任务失败';

  @override
  String get hostBackupsRefreshFailed => '刷新备份记录失败';

  @override
  String get hostBackupsActions => '备份操作';

  @override
  String get hostBackupsRestoreUnavailableFailed => '备份记录失败时不可恢复';

  @override
  String get hostBackupsRestoreUnavailableSize => '文件大小未知时不可恢复';

  @override
  String get hostBackupsDeleteUnavailableWaiting => '备份仍在等待时不可删除';

  @override
  String get hostBackupsRestoreOverwriteWarning => '此操作将覆盖当前数据且无法撤销';

  @override
  String get hostBackupsDeleteRecordTitle => '删除备份记录';

  @override
  String get hostHostSshTitle => 'SSH';

  @override
  String get hostHostSshRefreshFailed => '刷新 SSH 信息失败。';

  @override
  String get hostHostSshNotInstalled => '此服务器未安装 SSH 服务。';

  @override
  String get hostHostSshConfigLoadFailed => '配置文件加载失败。';

  @override
  String get hostHostSshConfigEmptyPlaceholder =>
      '# SSH 配置文件不存在或为空 (/etc/ssh/sshd_config)';

  @override
  String get hostHostSshConfigFileTitle => '配置文件 (/etc/ssh/sshd_config)';

  @override
  String get hostHostSshSaveTitle => '保存 SSH 配置';

  @override
  String get hostHostSshSaveMessage =>
      '将使用编辑后的内容覆盖 /etc/ssh/sshd_config。\n无效的配置可能导致 SSH 服务不可用。是否继续？';

  @override
  String get hostHostSshSaveFailed => '保存 SSH 配置失败。';

  @override
  String get hostToolboxSnapshotRefreshFailed => '刷新设备快照失败。';

  @override
  String get serverDeviceSnapshotTitle => '设备信息';

  @override
  String get serverLocalTimeLabel => '本地时间';

  @override
  String get serverDnsLabel => 'DNS';

  @override
  String get hostToolboxKernelLabel => '内核';

  @override
  String get hostToolboxProductLabel => '产品';

  @override
  String get hostToolboxTimeZoneLabel => '时区';

  @override
  String get hostToolboxNtpServerLabel => 'NTP 服务器';

  @override
  String get hostToolboxSwapOff => '已关闭';

  @override
  String get hostToolboxSwapOffHint => '此主机未启用 Swap。';

  @override
  String get hostToolboxSwapTotalHint => 'Swap 总大小。';

  @override
  String get hostToolboxDnsPlaceholder => '例如 8.8.8.8';

  @override
  String get hostToolboxDnsVerifyAction => '检测';

  @override
  String get hostToolboxDnsReachable => 'DNS 可达';

  @override
  String get hostToolboxDnsEmptyError => '请输入要检测的 DNS 服务器。';

  @override
  String get hostToolboxUsersTitle => '用户';

  @override
  String get hostAiModelsRefreshFailed => '刷新 AI 模型失败。';

  @override
  String get hostAiModelUnknownName => '未知';

  @override
  String get hostAiConnectionTitle => '连接';

  @override
  String get hostAiOllamaNotDetected => '未在此服务器上检测到 Ollama。';

  @override
  String get hostAiDomainBoundHint => '域名绑定成功，刷新后可查看连接详情。';

  @override
  String get hostAiIpAllowlistLabel => 'IP 白名单（可选，逗号分隔）';

  @override
  String get hostAiBindDomainFailed => '绑定域名失败。';

  @override
  String get hostAiBindFailedRetry => '绑定失败，请调整输入后重试。';

  @override
  String get hostAiModelActions => '模型操作';

  @override
  String get hostAiModelRecreateAction => '重新创建';

  @override
  String get hostAiModelDeleteTitle => '删除 AI 模型';

  @override
  String get hostAiModelCreateFailed => '创建模型失败。';

  @override
  String get hostAiCreateFailedRetry => '创建失败，请调整输入后重试。';

  @override
  String get hostCommandsRefreshFailed => '刷新命令失败。';

  @override
  String get hostCommandsRowActions => '命令操作';

  @override
  String get hostCommandsDeleteTitle => '删除命令';

  @override
  String get hostCommandsNameHint => '例如：清理日志';

  @override
  String get hostCommandsCommandHint => '例如：docker ps -a';

  @override
  String get hostCommandsDefaultGroup => '默认分组';

  @override
  String get hostCommandsCreateFailed => '创建命令失败。';

  @override
  String get hostCommandsCreateFormError => '创建失败，请调整输入后重试。';

  @override
  String get hostCommandsCommandRequired => '命令不能为空。';

  @override
  String get hostScriptLibraryRefreshFailed => '刷新脚本失败。';

  @override
  String get hostScriptLibraryDeleteSelected => '删除选中';

  @override
  String get hostScriptLibraryRowActions => '脚本操作';

  @override
  String get hostScriptLibraryDeleteTitle => '删除脚本';

  @override
  String get hostScriptLibraryDeleteSelectedTitle => '批量删除脚本';

  @override
  String get hostLogsRefreshOperationFailed => '刷新操作日志失败。';

  @override
  String get hostLogsRefreshLoginFailed => '刷新登录日志失败。';

  @override
  String get hostLogsFileNameRequired => '请输入文件名。';

  @override
  String get hostLogsRefreshTab => '刷新当前页签';

  @override
  String get hostLogsFileNameLabel => '文件名';

  @override
  String get hostLogsCoreToggle => '核心日志';

  @override
  String get hostLogsSystemHint => '输入日志文件名并点击“加载”查看内容。';

  @override
  String get hostSecurityRefreshFailed => '刷新防火墙规则失败。';

  @override
  String get hostSecurityAddRule => '添加规则';

  @override
  String get hostSecurityDeleteRule => '删除规则';

  @override
  String get hostSecurityPortHint => '例如：8080';

  @override
  String get hostSecurityAddressHint => '留空表示所有地址';

  @override
  String get hostSecurityAddRuleTitle => '添加规则';

  @override
  String get hostSecurityPortNumeric => '端口必须为数字。';

  @override
  String get hostSecurityDeleteRuleTitle => '删除规则';

  @override
  String get hostGatewayRefreshFailed => '刷新安全网关快照失败。';

  @override
  String get hostGatewayOpenrestyStatus => 'OpenResty 状态';

  @override
  String get hostGatewayHttpsRedirectTitle => '默认 HTTPS 重定向';

  @override
  String get hostGatewayHttpsRedirectDescription => '将所有网站的 HTTP 重定向到 HTTPS';

  @override
  String get hostGatewayStateUnknown => '当前状态未知';

  @override
  String get hostGatewayDisable => '禁用';

  @override
  String get hostGatewayHttpsRedirectEnableTitle => '启用默认 HTTPS 重定向';

  @override
  String get hostGatewayHttpsRedirectDisableTitle => '禁用默认 HTTPS 重定向';

  @override
  String get hostGatewayHttpsRedirectEnableMessage => '为所有网站启用 HTTP→HTTPS 重定向？';

  @override
  String get hostGatewayHttpsRedirectDisableMessage => '禁用 HTTP→HTTPS 重定向？';

  @override
  String get hostGatewayHttpsRedirectEnableFailed => '启用默认 HTTPS 重定向失败。';

  @override
  String get hostGatewayHttpsRedirectDisableFailed => '禁用默认 HTTPS 重定向失败。';

  @override
  String get hostGatewayCertificatePlaceholder => '粘贴完整 PEM 证书链';

  @override
  String get hostGatewayPrivateKeyPlaceholder => '粘贴对应的 PEM 私钥';

  @override
  String get hostGatewayDescriptionOptional => '描述（可选）';

  @override
  String get hostGatewayDescriptionPlaceholder =>
      '例如：*.example.com 签发于 2026-09';

  @override
  String get hostGatewayCertificateRequired => '证书不能为空。';

  @override
  String get hostGatewayUploadConfirmMessage => '证书将导入面板并可供网站使用，是否继续？';

  @override
  String get hostGatewayUploadFailed => '证书上传失败。';

  @override
  String get hostGatewayUploadFormError => '上传失败，表单将保留已填内容重新打开，请重试。';

  @override
  String get hostGatewayRenewNoId => '该证书缺少 ID，无法续期。';

  @override
  String get hostGatewayRenew => '续期';

  @override
  String get hostGatewayRenewalRequested => '已请求续期。';

  @override
  String get hostGatewayExpiresToday => '今天到期';

  @override
  String get hostGatewayValid => '有效';

  @override
  String get hostDashboardRefreshFailed => '刷新仪表盘失败。';

  @override
  String get hostDashboardKernelLabel => '内核';

  @override
  String get hostDashboardCpuCoresLabel => 'CPU 核心数';

  @override
  String get hostDashboardPanelVersionLabel => '面板版本';

  @override
  String get hostMonitoringRefreshFailed => '刷新监控数据失败。';

  @override
  String get hostMonitoringLoadAverage => '平均负载';

  @override
  String get hostMonitoringLoad1 => '1 分钟负载';

  @override
  String get hostMonitoringLoad5 => '5 分钟负载';

  @override
  String get hostMonitoringLoad15 => '15 分钟负载';

  @override
  String get hostMonitoringLoadWindows => '1/5/15 分钟';

  @override
  String get hostAuthDeleteConfirm => '删除该密码访问用户？该操作无法撤销。';

  @override
  String get hostAuthDeleteFailed => '删除密码访问用户失败。';

  @override
  String get hostAuthDisableConfirm => '停用该网站的密码访问？';

  @override
  String get hostAuthEditHelper => '密码为非对称加密，无法回显，编辑需要重新设置密码';

  @override
  String get hostAuthEnableConfirm => '为 {0} 开启密码访问？';

  @override
  String get hostAuthEnableFailed => '更新密码访问开关失败。';

  @override
  String get hostAuthEnableSwitch => '开启密码访问';

  @override
  String get hostAuthLoadFailed => '加载密码访问配置失败。';

  @override
  String get hostAuthNameRequired => '名称不能为空。';

  @override
  String get hostAuthPasswordInvalid => '密码仅支持字母、数字和 _-.@\$!%*?&（最长 72 位）。';

  @override
  String get hostAuthPasswordRequired => '请输入密码。';

  @override
  String get hostAuthPathDeleteConfirm => '删除路径认证规则 {0}？该操作无法撤销。';

  @override
  String get hostAuthPathEmpty => '暂无路径认证规则';

  @override
  String get hostAuthPathRequired => '请输入路径。';

  @override
  String get hostAuthRandom => '随机密码';

  @override
  String get hostAuthRemark => '备注';

  @override
  String get hostAuthSaveFailed => '更新密码访问失败。';

  @override
  String get hostAuthSaved => '密码访问已更新。';

  @override
  String get hostAuthScopeGlobal => '全局';

  @override
  String get hostAuthPathSectionTitle => '路径认证';

  @override
  String get hostAuthUsernameRequired => '请输入用户名。';

  @override
  String get hostCorsAllowCredentials => '允许携带cookies';

  @override
  String get hostCorsAllowHeaders => '允许的请求头';

  @override
  String get hostCorsAllowMethods => '允许的请求方法';

  @override
  String get hostCorsAllowOrigins => '允许访问的域名';

  @override
  String get hostCorsEnable => '开启跨域';

  @override
  String get hostCorsLoadFailed => '加载跨域配置失败。';

  @override
  String get hostCorsOriginsRequired => '开启跨域后，允许访问的域名不能为空。';

  @override
  String get hostCorsPreflight => '预检请求快速响应';

  @override
  String get hostCorsPreflightHelper =>
      '开启后，当浏览器发送跨域预检请求（OPTIONS 请求）时，系统会自动返回 204 状态码并设置必要的跨域响应头';

  @override
  String get hostCorsSaveConfirm => '保存 {0} 的跨域配置？';

  @override
  String get hostCorsSaveFailed => '保存跨域配置失败。';

  @override
  String get hostCorsSaved => '跨域配置已保存。';

  @override
  String get hostDomainsActionsLabel => '操作';

  @override
  String get hostDomainsAddFailed => '添加域名失败。';

  @override
  String get hostDomainsAddSuccess => '域名添加成功。';

  @override
  String get hostDomainsDeleteConfirm => '删除域名 {0}？该操作无法撤销。';

  @override
  String get hostDomainsDeleteFailed => '删除域名失败。';

  @override
  String get hostDomainsDeleteSuccess => '域名已删除。';

  @override
  String get hostDomainsDeleteTitle => '删除域名';

  @override
  String get hostDomainsInputHint => '一行一个域名，所有域名共用下方的端口和 SSL 选项。';

  @override
  String get hostDomainsInputRequired => '请至少输入一个域名。';

  @override
  String get hostDomainsLastDeleteDisabled => '至少需要保留一个域名。';

  @override
  String get hostDomainsLoadFailed => '加载域名列表失败。';

  @override
  String get hostHttpsAlgorithmLabel => '加密算法';

  @override
  String get hostHttpsAlgorithmRequired => '请选择加密算法。';

  @override
  String get hostHttpsCertEmpty => '暂无可用证书，请先在 SSL 证书页面导入。';

  @override
  String get hostHttpsCertLoadFailed => '加载证书失败。';

  @override
  String get hostHttpsCertRequired => '请输入证书和私钥。';

  @override
  String get hostHttpsCertSelectPlaceholder => '选择证书';

  @override
  String get hostHttpsCertificateLabel => '证书';

  @override
  String get hostHttpsDisableConfirm => '禁用 HTTPS会删除证书相关配置，是否继续？';

  @override
  String get hostHttpsDisableTitle => '禁用 HTTPS';

  @override
  String get hostHttpsHelper =>
      '注意：请勿将SSL证书用于非法网站 \n 如开启后无法使用HTTPS访问，请检查安全组是否正确放行443端口';

  @override
  String get hostHttpsHstsHelper => '开启 HSTS 可以增加网站安全性';

  @override
  String get hostHttpsHstsSubDomainsLabel => 'HSTS 包含子域名';

  @override
  String get hostHttpsHttp3Helper =>
      'HTTP/3 是 HTTP/2 的升级版本，提供更快的连接速度和更好的性能，但是不是所有浏览器都支持 HTTP/3，开启后可能会导致部分浏览器无法访问';

  @override
  String get hostHttpsHttp3Label => 'HTTP3';

  @override
  String get hostHttpsHttpConfigAlso => 'HTTP可直接访问';

  @override
  String get hostHttpsHttpConfigLabel => 'HTTP 选项';

  @override
  String get hostHttpsHttpConfigOnly => '禁止 HTTP';

  @override
  String get hostHttpsHttpConfigToHttps => '访问HTTP自动跳转到HTTPS';

  @override
  String get hostHttpsInsecureSuffix => '（不安全）';

  @override
  String get hostHttpsIpWarn => 'IP 为域名的网站，需要设置为默认站点才能正常访问';

  @override
  String get hostHttpsLoadFailed => '加载 HTTPS 配置失败。';

  @override
  String get hostHttpsPortLabel => 'HTTPS 端口';

  @override
  String get hostHttpsPrivateKeyLabel => '私钥';

  @override
  String get hostHttpsProtocolLabel => '支持的协议版本';

  @override
  String get hostHttpsProtocolRequired => '请至少选择一个 TLS 协议版本。';

  @override
  String get hostHttpsSaveConfirm => '将 HTTPS 配置应用到 {0}？';

  @override
  String get hostHttpsSaveConfirmTitle => '保存 HTTPS 设置';

  @override
  String get hostHttpsSectionAdvanced => 'SSL 协议设置';

  @override
  String get hostHttpsSectionBasic => '基本';

  @override
  String get hostHttpsSectionCert => '证书设置';

  @override
  String get hostHttpsSelectCertRequired => '请选择证书。';

  @override
  String get hostHttpsTypeExisted => '选择已有证书';

  @override
  String get hostHttpsTypeLabel => 'SSL 选项';

  @override
  String get hostHttpsTypeManual => '手动导入证书';

  @override
  String get hostLeechAccessDomains => '允许的域名';

  @override
  String get hostLeechBlockedHelper =>
      '允许 Referer 为空启用时，不会阻止无 Referer 的请求（直接访问等），启用非标准 Referer 时会放行任何不以 http/https 开头的 Referer 请求（客户端请求等）';

  @override
  String get hostLeechBlockedRef => '允许非标准 Referer';

  @override
  String get hostLeechBrowserCache => '浏览器缓存';

  @override
  String get hostLeechCacheControl => '缓存控制';

  @override
  String get hostLeechCacheTime => '浏览器缓存时间';

  @override
  String get hostLeechCacheTimeHelper =>
      '静态资源在浏览器本地缓存的时间，减少重复请求。到期前用户刷新页面会直接使用本地缓存。';

  @override
  String get hostLeechCacheTimeInvalid => '缓存时间必须是 1-65535 之间的整数。';

  @override
  String get hostLeechUnitSeconds => '秒';

  @override
  String get hostLeechUnitMinutes => '分钟';

  @override
  String get hostLeechUnitHours => '小时';

  @override
  String get hostLeechUnitDays => '天';

  @override
  String get hostLeechUnitWeeks => '周';

  @override
  String get hostLeechDomainsHelper => '一行一个域名';

  @override
  String get hostLeechDomainsRequired => '开启后，允许的域名不能为空。';

  @override
  String get hostLeechEnable => '开启';

  @override
  String get hostLeechExtends => '文件扩展名';

  @override
  String get hostLeechLoadFailed => '加载防盗链配置失败。';

  @override
  String get hostLeechLogEnable => '记录请求日志';

  @override
  String get hostLeechLogHelper => '记录静态资源的请求，生产环境通常可以关闭避免过多无意义的日志';

  @override
  String get hostLeechNoneRef => '允许 Referer 为空';

  @override
  String get hostLeechReturn => '响应资源';

  @override
  String get hostLeechReturnHelper => '拦截盗链请求后，返回的 HTTP 状态码';

  @override
  String get hostLeechSaveConfirm => '保存 {0} 的防盗链配置？';

  @override
  String get hostLeechSaveFailed => '保存防盗链配置失败。';

  @override
  String get hostLeechSaved => '防盗链配置已保存。';

  @override
  String get hostLogsAccessLog => '网站日志';

  @override
  String get hostLogsErrorLog => '错误日志';

  @override
  String get hostLogsLoadFailed => '加载网站日志失败。';

  @override
  String get hostLogsRefreshFailed => '刷新网站日志失败。';

  @override
  String get hostLogsStateHint => '日志开关状态（当前版本只读）';

  @override
  String get hostProxyAdd => '添加反向代理';

  @override
  String get hostProxyAddressPlaceholder => '例: 127.0.0.1:8080';

  @override
  String get hostProxyAddressRequired => '请输入代理地址。';

  @override
  String get hostProxyAllowCredentials => '允许携带cookies';

  @override
  String get hostProxyAllowHeaders => '允许的请求头';

  @override
  String get hostProxyAllowMethods => '允许的请求方法';

  @override
  String get hostProxyAllowOrigins => '允许访问的域名';

  @override
  String get hostProxyBrowserCache => '浏览器缓存';

  @override
  String get hostProxyBrowserCacheNoModify => '不修改';

  @override
  String get hostProxyBrowserCacheTime => '浏览器缓存时间';

  @override
  String get hostProxyBrowserCacheTimeHelper =>
      '静态资源在浏览器本地缓存的时间，减少重复请求。到期前用户刷新页面会直接使用本地缓存。';

  @override
  String get hostProxyCacheSection => '缓存';

  @override
  String get hostProxyCacheTimeInvalid => '缓存时间必须是 1-65535 之间的数字。';

  @override
  String get hostProxyCancelEdit => '取消编辑';

  @override
  String get hostProxyCors => '开启跨域';

  @override
  String get hostProxyCorsSection => '跨域访问';

  @override
  String get hostProxyDeleteConfirmMessage => '删除反向代理 {0}？对应的配置文件将被移除。';

  @override
  String get hostProxyDeleteConfirmTitle => '删除反向代理';

  @override
  String get hostProxyDeleteFailed => '删除反向代理失败。';

  @override
  String get hostProxyDeleted => '反向代理已删除。';

  @override
  String get hostProxyDisable => '禁用';

  @override
  String get hostProxyDisabled => '已停止';

  @override
  String get hostProxyEditTitle => '编辑反向代理';

  @override
  String get hostProxyEmpty => '暂无反向代理规则。';

  @override
  String get hostProxyHost => '后端域名';

  @override
  String get hostProxyHostHelper => '将域名添加到请求头传递到代理服务器';

  @override
  String get hostProxyHostRequired => '请输入后端域名。';

  @override
  String get hostProxyListTitle => '反向代理规则';

  @override
  String get hostProxyLoadFailed => '加载反向代理列表失败。';

  @override
  String get hostProxyMatch => '前端请求路径';

  @override
  String get hostProxyMatchRequired => '请输入前端请求路径。';

  @override
  String get hostProxyNameRequired => '名称不能为空。';

  @override
  String get hostProxyOriginsRequired => '开启跨域后，允许访问的域名不能为空。';

  @override
  String get hostProxyPass => '后端代理地址';

  @override
  String get hostProxyPassHelper => '代理的站点，必须为可正常访问的URL';

  @override
  String get hostProxyPreflight => '预检请求快速响应';

  @override
  String get hostProxySaveFailed => '保存反向代理失败。';

  @override
  String get hostProxyServerCache => '服务器缓存';

  @override
  String get hostProxyServerCacheTime => '服务器缓存时间';

  @override
  String get hostProxyServerCacheTimeHelper =>
      '请求在服务器端缓存的时间，到期前相同请求会直接返回缓存结果，不再请求源站。';

  @override
  String get hostProxySni => '回源 SNI';

  @override
  String get hostProxySniHelper =>
      '反代后端为 https 的时候可能需要设置回源 SNI，具体需要看 CDN 服务商文档';

  @override
  String get hostProxySslVerify => '校验后端 SSL 证书';

  @override
  String get hostProxySslVerifyHelper => '开启后，反向代理 HTTPS 后端时将严格校验服务器证书（默认不校验）';

  @override
  String get hostProxyStatusFailed => '更新反向代理状态失败。';

  @override
  String get hostProxyStatusUpdated => '反向代理状态已更新。';

  @override
  String get hostRedirectAdd => '添加重定向';

  @override
  String get hostRedirectCancelEdit => '取消编辑';

  @override
  String get hostRedirectDeleteConfirmMessage => '删除重定向 {0}？';

  @override
  String get hostRedirectDeleteConfirmTitle => '删除重定向';

  @override
  String get hostRedirectDeleteFailed => '删除重定向失败。';

  @override
  String get hostRedirectDeleted => '重定向已删除。';

  @override
  String get hostRedirectDisable => '禁用';

  @override
  String get hostRedirectDisableConfirmMessage => '禁用重定向 {0}？';

  @override
  String get hostRedirectDisableConfirmTitle => '禁用重定向';

  @override
  String get hostRedirectDomains => '域名';

  @override
  String get hostRedirectDomainsHelper => '一行一个域名。';

  @override
  String get hostRedirectDomainsPlaceholder => '一行一个域名，例如 old.example.com';

  @override
  String get hostRedirectDomainsRequired => '请至少输入一个域名。';

  @override
  String get hostRedirectEditTitle => '编辑重定向';

  @override
  String get hostRedirectEnableConfirmMessage => '启用重定向 {0}？';

  @override
  String get hostRedirectEnableConfirmTitle => '启用重定向';

  @override
  String get hostRedirectEmpty => '暂无重定向规则。';

  @override
  String get hostRedirectFileEmpty => '重定向源文件为空或无法读取。';

  @override
  String get hostRedirectKeep => '保留路径';

  @override
  String get hostRedirectKeepPath => '保留路径';

  @override
  String get hostRedirectKeepPathHelper => '将原始请求路径附加到目标 URL 之后。';

  @override
  String get hostRedirectListTitle => '重定向规则';

  @override
  String get hostRedirectLoadFailed => '加载重定向列表失败。';

  @override
  String get hostRedirectNameRequired => '名称不能为空。';

  @override
  String get hostRedirectNotKeep => '不保留路径';

  @override
  String get hostRedirectPathRequired => '请输入路径。';

  @override
  String get hostRedirectRoot => '重定向站点根路径';

  @override
  String get hostRedirectSaveFailed => '保存重定向失败。';

  @override
  String get hostRedirectStatusFailed => '更新重定向状态失败。';

  @override
  String get hostRedirectStatusUpdated => '重定向状态已更新。';

  @override
  String get hostRedirectTarget => '目标URL地址';

  @override
  String get hostRedirectTargetRequired => '请输入目标URL地址。';

  @override
  String get hostRedirectTypeDomain => '域名';

  @override
  String get hostRedirectTypePath => '路径';

  @override
  String get hostRedirectWay => '方式';

  @override
  String get hostRedirectWayHelper => '301永久重定向，302临时重定向';

  @override
  String get hostRewriteCardTitle => '伪静态规则';

  @override
  String get hostRewriteContentPlaceholder => '# nginx 伪静态规则';

  @override
  String get hostRewriteCurrent => '当前';

  @override
  String get hostRewriteHelper => '保存后 nginx 将自动重载并使规则生效。';

  @override
  String get hostRewriteHelper2 => '修改伪静态规则可能影响网站的访问解析。';

  @override
  String get hostRewriteLoadFailed => '加载伪静态内容失败。';

  @override
  String get hostRewriteMode => '方案';

  @override
  String get hostRewriteSaveAndReload => '保存并重载';

  @override
  String get hostRewriteSaveConfirmMessage => '保存 {0} 的伪静态规则并重载 nginx？';

  @override
  String get hostRewriteSaveFailed => '保存伪静态规则失败。';

  @override
  String get hostRewriteSaved => '伪静态规则已保存，nginx 已重载。';

  @override
  String get hostWebsiteConfigBack => '返回网站列表';

  @override
  String get hostWebsiteTabPlaceholder => '该模块将在后续批次提供。';

  @override
  String get hostWebsitesConfig => '配置';

  @override
  String get hostWebsitesConfigHint => '网站设置';

  @override
  String get hostHttpsTabTitle => 'HTTPS';

  @override
  String get hostDomainsTabTitle => '域名';

  @override
  String get hostWebsiteTabProxy => '反向代理';

  @override
  String get hostWebsiteTabRedirect => '重定向';

  @override
  String get hostWebsiteTabRewrite => '伪静态';

  @override
  String get hostWebsiteTabCors => '跨域共享（CORS）';

  @override
  String get hostWebsiteTabAntiLeech => '防盗链';

  @override
  String get hostWebsiteTabBasicAuth => '密码访问';

  @override
  String get hostWebsiteTabLogs => '日志';

  @override
  String get hostFilesEditorBack => '返回文件列表';

  @override
  String get hostFilesEditorLoadFailed => '加载文件内容失败。';

  @override
  String get hostFilesEditorSaveConfirm => '保存对 {0} 的更改？';

  @override
  String get hostFilesSearchNoMatch => '没有匹配的文件。';

  @override
  String get hostFilesPasteAction => '粘贴';

  @override
  String get hostFilesCutAction => '剪切';

  @override
  String get hostFilesPermissionLabel => '权限';

  @override
  String get hostFilesFileNamePlaceholder => '文件名';

  @override
  String get hostFilesFileNameEmpty => '文件名不能为空。';

  @override
  String get hostFilesCreateFileFailed => '创建文件 {0} 失败。';

  @override
  String get hostFilesRenameFailed => '重命名 {0} 失败。';

  @override
  String get hostFilesCutToast => '已剪切。请到目标目录粘贴。';

  @override
  String get hostFilesCopyToast => '已复制。请到目标目录粘贴。';

  @override
  String get hostFilesPasteFailed => '粘贴失败。';

  @override
  String get hostFilesDestinationLabel => '目标目录';

  @override
  String get hostFilesCompressFailed => '压缩 {0} 失败。';

  @override
  String get hostFilesModePlaceholder => '如 755';

  @override
  String get hostFilesModeInvalid => '请输入 3 位八进制权限（如 755）。';

  @override
  String get hostFilesModeFailed => '修改 {0} 的权限失败。';

  @override
  String get hostFilesFavoriteFailed => '添加收藏失败。';

  @override
  String get hostAiAccountsAddAction => '添加账号';

  @override
  String get hostAiAccountsTitle => '智能体账号';

  @override
  String get hostAiAccountProviderLabel => '供应商';

  @override
  String get hostAiAccountApiTypeLabel => 'API 类型';

  @override
  String get hostAiAccountBaseUrlLabel => 'Base URL';

  @override
  String get hostAiAccountApiKeyLabel => 'API Key';

  @override
  String get hostAiAccountRemarkLabel => '备注';

  @override
  String get hostAiAccountsRefreshFailed => '刷新智能体账号失败。';

  @override
  String get hostAiAccountsEmpty => '暂无智能体账号。';

  @override
  String get hostAiAccountProviderRequired => '请选择供应商。';

  @override
  String get hostAiAccountNameRequired => '请输入名称。';

  @override
  String get hostAiAccountApiTypeRequired => '请选择 API 类型。';

  @override
  String get hostAiAccountBaseUrlRequired => '请输入 Base URL。';

  @override
  String get hostAiAccountApiKeyRequired => '请输入 API Key。';

  @override
  String get hostAiAccountsSaved => '智能体账号已保存。';

  @override
  String get hostAiAccountsUpdateFailed => '更新智能体账号失败。';

  @override
  String get hostAiAccountsCreateFailed => '创建智能体账号失败。';

  @override
  String get hostAiAccountsSaveFailedRetry => '保存失败，请调整输入后重试。';

  @override
  String get hostAiAccountDeleteConfirm => '删除智能体账号 {0}？该操作无法撤销。';

  @override
  String get hostAiAccountsDeleted => '智能体账号已删除。';

  @override
  String get hostAiAccountsDeleteFailed => '删除智能体账号失败。';

  @override
  String get hostAiAccountsLoadFailed => '加载智能体账号失败。';

  @override
  String get hostAiGpuEmpty => '未在此服务器上检测到 GPU。';

  @override
  String get hostAiGpuRefreshFailed => '刷新 GPU 状态失败。';

  @override
  String get hostAiGpuDriverVersion => '驱动版本';

  @override
  String get hostAiGpuCudaVersion => 'CUDA 版本';

  @override
  String get hostAiGpuTitle => 'GPU';

  @override
  String get hostAiGpuUnknownDevice => '未知设备';

  @override
  String get hostAiGpuUtilization => 'GPU 使用率';

  @override
  String get hostAiGpuTemperature => '温度';

  @override
  String get hostAiGpuPerformanceState => '性能状态';

  @override
  String get hostAiGpuPowerUsage => '功耗';

  @override
  String get hostAiGpuMemoryUsage => '显存使用';

  @override
  String get hostAiGpuFanSpeed => '风扇转速';

  @override
  String get hostAiGpuBusId => '总线地址';

  @override
  String get hostAiGpuPersistenceMode => '持续模式';

  @override
  String get hostAiGpuDisplayActive => '显卡初始化';

  @override
  String get hostAiGpuEcc => '不可纠正 ECC';

  @override
  String get hostAiGpuComputeMode => '计算模式';

  @override
  String get hostAiGpuMigMode => 'MIG 模式';

  @override
  String get hostAiGpuMemoryUtilization => '显存使用率';

  @override
  String get hostAiGpuFrequency => '频率';

  @override
  String get hostAiGpuProcesses => '进程信息';

  @override
  String get hostAiGpuShr => '共享显存';

  @override
  String get hostAiGpuProcessName => '进程名称';

  @override
  String get hostAiGpuProcessMemory => '显存使用';

  @override
  String get hostAiGpuProcessTypeC => '计算';

  @override
  String get hostAiGpuProcessTypeG => '图形';

  @override
  String get hostAiGpuProcessTypeCG => '计算+图形';

  @override
  String get hostAiGpuLoadFailed => '加载 GPU 状态失败。';

  @override
  String get hostAiMcpLoadFailed => '加载 MCP 服务器失败。';

  @override
  String get hostAiMcpTestConnection => '测试连接';

  @override
  String get hostAiMcpOperateConfirm => '确认对 MCP 服务器 {1} 执行 {0} 操作？';

  @override
  String get hostAiMcpOperationSuccess => '操作成功。';

  @override
  String get hostAiMcpOperationFailed => 'MCP 服务器操作失败。';

  @override
  String get hostAiMcpTestSuccess => '连接测试成功。';

  @override
  String get hostAiMcpTestFailed => '连接测试失败。';

  @override
  String get hostAiMcpDeleteFailed => '删除 MCP 服务器失败。';

  @override
  String get hostAiMcpUrlRequired => '请输入 Base URL。';

  @override
  String get hostAiMcpPathRequired => '请输入传输路径。';

  @override
  String get hostAiMcpContainerRequired => '请输入容器名称。';

  @override
  String get hostAiMcpImageRequired => '请输入网关镜像。';

  @override
  String get hostAiMcpCreateFailed => '创建 MCP 服务器失败。';

  @override
  String get hostAiMcpStatusError => '错误';

  @override
  String get hostAiAgentTypeHermes => 'Hermes 智能体';

  @override
  String get hostAiAgentCreateFailed =>
      '智能体创建失败或超时。安装可能仍在服务器上进行，请耐心等待或查看服务器任务列表。';

  @override
  String get hostAiAgentLoadFailed => '加载智能体失败。';

  @override
  String get hostAiAgentOverviewFailed => '加载智能体概览失败。';

  @override
  String get hostAiAgentDefaultModelLabel => '默认模型';

  @override
  String get hostAiAgentJobCountLabel => '定时任务数量';

  @override
  String get hostAiAgentSessionCountLabel => '会话数量';

  @override
  String get hostAiAgentDeleteConfirm => '删除智能体 {0}？该操作无法撤销。';

  @override
  String get hostAiAgentOperationSuccess => '操作成功。';

  @override
  String get hostAiAgentDeleteFailed => '删除智能体失败。';

  @override
  String get hostAiAgentStatusError => '错误';

  @override
  String get hostAiTabModels => '本地模型';

  @override
  String get hostAiTabAccounts => '账号';

  @override
  String get hostAiTabMcp => 'MCP';

  @override
  String get hostAiTabAgents => '智能体';

  @override
  String get hostAiTabGpu => 'GPU';

  @override
  String get appCatalogSummaryLabel => '简介';

  @override
  String get appCatalogArchLabel => '架构';

  @override
  String get appCatalogMemoryLabel => '内存需求';

  @override
  String get appCatalogGpuLabel => 'GPU 支持';

  @override
  String get appCatalogVersionsLabel => '可选版本';

  @override
  String get appCatalogHomepageLabel => '项目主页';

  @override
  String get appCatalogSourceLabel => '源码仓库';

  @override
  String get appCatalogReadmeTitle => '说明文档';

  @override
  String get appCatalogReadmeEmpty => '该应用未提供说明文档。';

  @override
  String get appInstallParamsTitle => '安装参数';

  @override
  String get appTerminalTitle => '容器终端';

  @override
  String get cronjobRecordsTitle => '执行记录';

  @override
  String get cronjobRecordEmpty => '暂无执行记录。';

  @override
  String get cronjobRecordTaskIdLabel => '任务 ID';

  @override
  String get commonOpenAction => '打开';

  @override
  String get databaseChangePasswordHint => '保存后数据库密码立即更新。';

  @override
  String get serverHomeTitle => '服务器首页';

  @override
  String get fileContentTitle => '文件内容';

  @override
  String get fileContentEmpty => '文件为空';

  @override
  String get fileActionPermissions => '权限';

  @override
  String get fileCompressTypeLabel => '压缩格式';

  @override
  String get fileCompressNameLabel => '压缩包名称';

  @override
  String get filePermissionTitle => '权限设置';

  @override
  String get databaseUserCreateAction => '新建用户';

  @override
  String get databaseUserHostLabel => '主机';

  @override
  String get cronjobsNameLabel => '任务名称';

  @override
  String get panelSslSectionTitle => '面板 SSL';

  @override
  String get logsOperationTabLabel => '操作日志';

  @override
  String get logsLoginTabLabel => '登录日志';

  @override
  String get logsSystemTabLabel => '系统日志';

  @override
  String get fileCompressTypeZip => 'ZIP';

  @override
  String get containerImageInUse => '使用中';

  @override
  String get serverModuleVm => '虚拟机';

  @override
  String get serverModuleRuntime => '运行环境';

  @override
  String get serverModuleSsh => 'SSH 服务';

  @override
  String get serverModuleGroup => '主机分组';

  @override
  String get serverModuleHostAssets => '主机资源';

  @override
  String get toolboxDeviceDnsCheckTitle => 'DNS 校验';

  @override
  String get toolboxDeviceDnsLabel => 'DNS 服务器';

  @override
  String get toolboxDeviceDnsCheckAction => '校验 DNS';

  @override
  String get toolboxDeviceDnsReachable => 'DNS 可达';

  @override
  String get toolboxDeviceDnsUnreachable => 'DNS 不可达';

  @override
  String get toolboxDiskEmptyTitle => '暂无磁盘';

  @override
  String get toolboxDiskTotalLabel => '磁盘总数';

  @override
  String get toolboxDiskCapacityLabel => '总容量';

  @override
  String get toolboxDiskUnmountedLabel => '未挂载';

  @override
  String get groupEmptyTitle => '暂无分组';

  @override
  String get sshNotInstalled => 'SSH 服务未安装';

  @override
  String get sshOperationConfirm => '确认执行此 SSH 服务操作？';

  @override
  String get openrestyModulesTitle => '模块';

  @override
  String get openrestyConfigTitle => '配置';

  @override
  String get vmPageTitle => '虚拟机';

  @override
  String get vmTabOverview => '概览';

  @override
  String get vmTabInstances => '虚拟机';

  @override
  String get vmInstanceCountUnit => '台';

  @override
  String get vmTabIso => 'ISO';

  @override
  String get vmTabTemplates => '模板';

  @override
  String get vmTabNetworks => '网络';

  @override
  String get vmTabStorages => '存储池';

  @override
  String get vmEnvironmentSectionTitle => '运行环境';

  @override
  String get vmEnvironmentReady => '运行环境就绪';

  @override
  String get vmEnvironmentNotReady => '运行环境未就绪';

  @override
  String get vmEnvironmentEnableAction => '启用运行环境';

  @override
  String get vmEnvironmentArchLabel => '系统架构';

  @override
  String get vmEnvironmentHelperLabel => '辅助程序';

  @override
  String get vmEnvironmentKvmLabel => 'KVM 硬件加速';

  @override
  String get vmEnvironmentLibvirtLabel => 'Libvirt 服务';

  @override
  String get vmEnvironmentStorageLabel => '存储目录';

  @override
  String get vmEnvironmentLibvirtInactive => '已安装但未运行';

  @override
  String get vmEnvironmentEnableConfirm =>
      '启用运行环境会安装 KVM、libvirt 与存储依赖，耗时较长。确认继续吗？';

  @override
  String get vmOverviewRunningLabel => '运行中';

  @override
  String get vmOverviewStoppedLabel => '已停止';

  @override
  String get vmOverviewCreatingLabel => '创建中';

  @override
  String get vmOverviewAbnormalLabel => '异常';

  @override
  String get vmOverviewCpuAllocation => 'CPU 分配';

  @override
  String get vmOverviewMemoryAllocation => '内存分配';

  @override
  String get vmOverviewStorageUsage => '存储使用';

  @override
  String get vmOverviewRiskSectionTitle => '风险提醒';

  @override
  String get vmOverviewRiskEnvironment => '运行环境未就绪，虚拟机功能不可用';

  @override
  String vmOverviewRiskStorageHigh(String name, String percent) {
    return '存储池 $name 使用率达到 $percent';
  }

  @override
  String vmOverviewRiskStorageCritical(String name) {
    return '存储池 $name 使用率已超过 90%，请及时清理';
  }

  @override
  String vmOverviewRiskAbnormalVm(int count) {
    return '存在 $count 台异常虚拟机';
  }

  @override
  String vmOverviewRiskPausedVm(int count) {
    return '存在 $count 台暂停虚拟机';
  }

  @override
  String vmOverviewRiskMemoryHigh(String percent) {
    return '已分配内存达到宿主机的 $percent';
  }

  @override
  String get vmOverviewNoRisk => '当前没有需要处理的风险项';

  @override
  String get vmOverviewOrphanAction => '孤儿文件清理';

  @override
  String get vmOverviewStorageSectionTitle => '存储池概况';

  @override
  String get vmOverviewCoresUnit => '核';

  @override
  String get vmOverviewUnlimited => '不限制';

  @override
  String get vmOrphanDialogTitle => '孤儿文件清理';

  @override
  String get vmOrphanWarning => '以下文件不属于任何虚拟机记录，可安全清理。清理后不可恢复。';

  @override
  String get vmOrphanScanAction => '扫描';

  @override
  String get vmOrphanCleanAction => '清理选中';

  @override
  String get vmOrphanEmptyMessage => '没有发现孤儿文件';

  @override
  String get vmOrphanPathColumn => '路径';

  @override
  String get vmOrphanTypeColumn => '类型';

  @override
  String get vmOrphanSizeColumn => '大小';

  @override
  String get vmOrphanModifiedColumn => '修改时间';

  @override
  String vmOrphanSelectedSummary(int count, String size) {
    return '已选 $count 项，共 $size';
  }

  @override
  String get vmInstanceSearchHint => '搜索虚拟机名称';

  @override
  String get vmInstanceCreateAction => '创建虚拟机';

  @override
  String get vmInstanceSyncAction => '同步';

  @override
  String get vmInstanceEmptyTitle => '还没有虚拟机';

  @override
  String get vmInstanceEmptyDescription => '创建虚拟机或从 ISO、模板开始。';

  @override
  String get vmInstanceQuotaLabel => '配额';

  @override
  String get vmInstanceQuotaReached => '已达到虚拟机数量上限，无法继续创建';

  @override
  String get vmInstanceCreateDisabledHint => '运行环境未就绪，暂时无法创建虚拟机';

  @override
  String get vmInstanceStatusFilterAll => '全部状态';

  @override
  String get vmInstanceCardViewLabel => '卡片视图';

  @override
  String get vmInstanceTableViewLabel => '列表视图';

  @override
  String get vmInstanceCpuColumn => 'CPU';

  @override
  String get vmInstanceMemoryColumn => '内存';

  @override
  String get vmInstanceDiskColumn => '磁盘';

  @override
  String get vmInstanceNetworkColumn => '网络';

  @override
  String get vmInstanceStorageColumn => '存储池';

  @override
  String get vmInstanceDiskPathColumn => '磁盘路径';

  @override
  String get vmInstanceDescriptionColumn => '描述';

  @override
  String get vmInstanceNameColumn => '名称';

  @override
  String get vmInstanceStatusColumn => '状态';

  @override
  String get vmInstanceUuidLabel => 'UUID';

  @override
  String get vmInstanceBootOrderLabel => '启动顺序';

  @override
  String get vmInstanceIsoPathsLabel => 'ISO 路径';

  @override
  String get vmInstanceGraphicsLabel => 'VNC 图形';

  @override
  String get vmInstanceDisksSectionTitle => '磁盘';

  @override
  String get vmInstanceInterfacesSectionTitle => '网卡';

  @override
  String get vmInstanceDiskDeviceColumn => '设备';

  @override
  String get vmInstanceDiskTargetColumn => 'Target';

  @override
  String get vmInstanceDiskBusColumn => 'Bus';

  @override
  String get vmInstanceDiskSourceColumn => '源路径';

  @override
  String get vmInstanceNicTypeColumn => '类型';

  @override
  String get vmInstanceNicNetworkColumn => '网络';

  @override
  String get vmInstanceNicModelColumn => 'Model';

  @override
  String get vmInstanceNicMacColumn => 'MAC';

  @override
  String get vmInstanceNicIpColumn => 'IP';

  @override
  String get vmInstanceAutoStartLabel => '自动启动';

  @override
  String get vmInstanceActionStart => '启动';

  @override
  String get vmInstanceActionShutdown => '关机';

  @override
  String get vmInstanceActionReboot => '重启';

  @override
  String get vmInstanceActionSuspend => '挂起';

  @override
  String get vmInstanceActionResume => '恢复';

  @override
  String get vmInstanceActionDestroy => '强制停止';

  @override
  String get vmInstanceActionRename => '重命名';

  @override
  String get vmInstanceActionEdit => '编辑配置';

  @override
  String get vmInstanceActionDisk => '磁盘扩容';

  @override
  String get vmInstanceActionSnapshot => '快照';

  @override
  String get vmInstanceActionTemplate => '转为模板';

  @override
  String get vmInstanceActionHealthCheck => '健康检查';

  @override
  String get vmInstanceActionMonitor => '监控';

  @override
  String get vmInstanceActionConsole => 'VNC 控制台';

  @override
  String get vmInstanceActionDetail => '详情';

  @override
  String get vmInstanceActionDelete => '删除';

  @override
  String get vmInstanceResourcesTitle => '资源';

  @override
  String get vmInstancePowerSectionTitle => '电源操作';

  @override
  String vmInstanceOperateConfirm(String name, String operation) {
    return '确认对 $name 执行$operation吗？';
  }

  @override
  String vmInstanceOperateCompleted(String operation) {
    return '已提交$operation请求';
  }

  @override
  String get vmInstanceConsoleUnavailable => '虚拟机的图形控制台未就绪，需要运行中且图形类型为 VNC';

  @override
  String get vmInstanceConsoleOpenHint => 'VNC 控制台在面板网页中打开，已复制地址';

  @override
  String get vmInstanceConsoleOpenAction => '在浏览器打开';

  @override
  String get vmInstanceConsoleAddressLabel => '控制台地址';

  @override
  String get vmInstanceCreateTitle => '创建虚拟机';

  @override
  String get vmInstanceEditTitle => '编辑虚拟机';

  @override
  String get vmInstanceNameLabel => '名称';

  @override
  String get vmInstanceCpuLabel => 'CPU 核数';

  @override
  String get vmInstanceMemoryLabel => '内存';

  @override
  String get vmInstanceDiskSizeLabel => '磁盘大小';

  @override
  String get vmInstanceStoragePoolLabel => '存储池';

  @override
  String get vmInstanceNetworkLabel => '网络';

  @override
  String get vmInstanceTemplateLabel => '从模板创建';

  @override
  String get vmInstanceTemplateNone => '不使用模板';

  @override
  String get vmInstanceIsoLabel => 'ISO 镜像';

  @override
  String get vmInstanceIsoNone => '不使用 ISO';

  @override
  String get vmInstanceOsTypeLabel => '操作系统类型';

  @override
  String get vmInstanceDiskBusLabel => '磁盘总线';

  @override
  String get vmInstanceBootOrderLabelCreate => '启动顺序';

  @override
  String get vmInstanceBootDiskFirst => '硬盘优先';

  @override
  String get vmInstanceBootCdFirst => '光驱优先';

  @override
  String get vmInstanceStartAfterCreateLabel => '创建后启动';

  @override
  String vmInstanceMemoryHint(String value) {
    return '可分配 $value';
  }

  @override
  String vmInstanceCpuHint(int value) {
    return '宿主机共 $value 核';
  }

  @override
  String get vmInstanceDeleteTitle => '删除虚拟机';

  @override
  String vmInstanceDeleteConfirmHint(String name) {
    return '删除后不可恢复。输入虚拟机名称 $name 以确认。';
  }

  @override
  String get vmInstanceDeleteForceLabel => '强制删除';

  @override
  String get vmInstanceDeleteNameMismatch => '名称不匹配，无法删除';

  @override
  String get vmInstanceRenameTitle => '重命名虚拟机';

  @override
  String get vmInstanceRenameNewNameLabel => '新名称';

  @override
  String get vmInstanceRenameSameName => '新名称与当前名称相同';

  @override
  String get vmInstanceTemplateDialogTitle => '转为模板';

  @override
  String get vmInstanceTemplateNameLabel => '模板名称';

  @override
  String get vmInstanceSnapshotTitle => '快照';

  @override
  String get vmInstanceSnapshotCreateAction => '创建快照';

  @override
  String get vmInstanceSnapshotEmptyMessage => '还没有快照';

  @override
  String get vmInstanceSnapshotNameLabel => '快照名称';

  @override
  String get vmInstanceSnapshotCurrentLabel => '当前';

  @override
  String get vmInstanceSnapshotRecoverAction => '恢复';

  @override
  String get vmInstanceSnapshotDeleteAction => '删除';

  @override
  String vmInstanceSnapshotRecoverConfirm(String name) {
    return '确认恢复到快照 $name 吗？当前状态将丢失。';
  }

  @override
  String get vmInstanceSnapshotNeedShutOff => '恢复快照需要先关机';

  @override
  String get vmInstanceDiskResizeTitle => '磁盘扩容';

  @override
  String get vmInstanceDiskCapacityLabel => '当前容量';

  @override
  String get vmInstanceDiskNewCapacityLabel => '扩容后容量（GiB）';

  @override
  String get vmInstanceDiskResizeHint => '最小值为当前容量加 1 GiB';

  @override
  String get vmInstanceDiskResizeBlockedLabel => '不可扩容原因';

  @override
  String get vmInstanceDiskResizeUnavailable => '可扩容';

  @override
  String get vmHealthCheckTitle => '健康检查';

  @override
  String vmHealthCheckSummary(int pass, int warn, int fail) {
    return '通过 $pass 项，警告 $warn 项，失败 $fail 项';
  }

  @override
  String get vmHealthCheckAllPassed => '全部检查通过';

  @override
  String get vmHealthCheckNeedAttention => '存在需要处理的问题';

  @override
  String get vmHealthCheckFixCommandLabel => '修复命令';

  @override
  String get vmHealthCheckDetailLabel => '技术详情';

  @override
  String get vmMonitorTitle => '实时监控';

  @override
  String get vmMonitorCpuChart => 'CPU 使用率';

  @override
  String get vmMonitorMemoryChart => '内存使用率';

  @override
  String get vmMonitorDiskChart => '磁盘读写速率';

  @override
  String get vmMonitorNetworkChart => '网络收发速率';

  @override
  String get vmMonitorStopped => '虚拟机未运行，监控已停止';

  @override
  String get vmMonitorWaitingSamples => '正在采集数据';

  @override
  String get vmMonitorCurrentLabel => '当前值';

  @override
  String get vmIsoStatusReady => '可用';

  @override
  String get vmIsoStatusUploading => '上传中';

  @override
  String get vmIsoStatusDownloading => '下载中';

  @override
  String get vmIsoStatusFailed => '失败';

  @override
  String get vmIsoStatusFileMissing => '文件不存在';

  @override
  String get vmIsoCreateAction => '添加 ISO';

  @override
  String get vmIsoEditAction => '编辑';

  @override
  String get vmIsoDeleteAction => '删除';

  @override
  String get vmIsoDeleteFileLabel => '同时删除源文件';

  @override
  String get vmIsoEmptyTitle => '还没有 ISO 镜像';

  @override
  String get vmIsoEmptyDescription => '添加 ISO 后可创建虚拟机。';

  @override
  String get vmIsoNameLabel => '名称';

  @override
  String get vmIsoTypeLabel => '系统类型';

  @override
  String get vmIsoSourceSectionTitle => '来源';

  @override
  String get vmIsoSourceServerFile => '服务器文件';

  @override
  String get vmIsoSourceUpload => '本地上传';

  @override
  String get vmIsoSourceDownload => '服务器下载';

  @override
  String get vmIsoServerPathLabel => '服务器路径';

  @override
  String get vmIsoDownloadUrlLabel => '下载地址';

  @override
  String get vmIsoTargetDirLabel => '目标目录';

  @override
  String get vmIsoImportStartAction => '开始导入';

  @override
  String get vmIsoImportProgressLabel => '导入进度';

  @override
  String get vmIsoImportCancelAction => '取消导入';

  @override
  String get vmIsoImportCancelled => '导入已取消';

  @override
  String get vmIsoPathColumn => '路径';

  @override
  String get vmIsoSizeColumn => '大小';

  @override
  String get vmIsoCreatedAtColumn => '创建时间';

  @override
  String get vmTemplateEmptyTitle => '还没有模板';

  @override
  String get vmTemplateEmptyDescription => '从关机状态的虚拟机创建模板后可重复部署。';

  @override
  String get vmTemplateSourceVmLabel => '来源虚拟机';

  @override
  String get vmTemplateSizeLabel => '模板大小';

  @override
  String get vmTemplateDeleteDiskLabel => '同时删除模板磁盘';

  @override
  String get vmTemplateDeleteAction => '删除';

  @override
  String get vmNetworkTypeNat => 'NAT';

  @override
  String get vmNetworkTypeBridge => 'Bridge';

  @override
  String get vmNetworkTypeMacvtap => 'Macvtap';

  @override
  String get vmNetworkCreateAction => '创建网络';

  @override
  String get vmNetworkEmptyTitle => '还没有虚拟机网络';

  @override
  String get vmNetworkEmptyDescription => '创建 NAT 或桥接网络供虚拟机使用。';

  @override
  String get vmNetworkNameLabel => '网络名称';

  @override
  String get vmNetworkTypeLabel => '类型';

  @override
  String get vmNetworkBridgeLabel => '网桥';

  @override
  String get vmNetworkBridgeHint => '只显示标记为推荐的网桥';

  @override
  String get vmNetworkSourceInterfaceLabel => '源网卡';

  @override
  String get vmNetworkCidrLabel => '网段';

  @override
  String get vmNetworkGatewayLabel => '网关';

  @override
  String get vmNetworkDhcpStartLabel => 'DHCP 起始地址';

  @override
  String get vmNetworkDhcpEndLabel => 'DHCP 结束地址';

  @override
  String get vmNetworkAutoStartLabel => '开机自启';

  @override
  String get vmNetworkUsedIpAction => '已用 IP';

  @override
  String get vmNetworkUsedIpTitle => '已用 IP 地址';

  @override
  String get vmNetworkUsedIpEmpty => '该网络下没有已分配地址';

  @override
  String get vmNetworkVmCountLabel => '虚拟机数量';

  @override
  String get vmNetworkNotRegistered => '未注册到 libvirt';

  @override
  String get vmNetworkIpColumn => 'IP';

  @override
  String get vmNetworkVmColumn => '虚拟机';

  @override
  String get vmNetworkMacColumn => 'MAC';

  @override
  String get vmNetworkSourceColumn => '来源';

  @override
  String get vmStorageTypeLabel => '类型';

  @override
  String get vmStorageCreateAction => '创建存储池';

  @override
  String get vmStorageEmptyTitle => '还没有存储池';

  @override
  String get vmStorageEmptyDescription => '创建存储池用于存放虚拟机磁盘。';

  @override
  String get vmStorageNameLabel => '存储池名称';

  @override
  String get vmStoragePathLabel => '目录路径';

  @override
  String get vmStorageCapacityLabel => '容量';

  @override
  String get vmStorageAvailableLabel => '可用';

  @override
  String get vmStorageUsedPercentLabel => '使用率';

  @override
  String get vmStorageStatusStart => '启动';

  @override
  String get vmStorageStatusStop => '停止';

  @override
  String get vmStorageAutoStartLabel => '开机自启';

  @override
  String get vmStorageDescriptionEdit => '编辑描述';

  @override
  String get alertPageTitle => '告警中心';

  @override
  String get alertTabRules => '告警任务';

  @override
  String get alertTabLogs => '告警日志';

  @override
  String get alertTabChannels => '通知渠道';

  @override
  String get alertRuleTitleColumn => '标题';

  @override
  String get alertRuleTypeColumn => '类型';

  @override
  String get alertRuleStatusColumn => '状态';

  @override
  String get alertRuleMethodColumn => '告警方式';

  @override
  String get alertRuleCycleColumn => '告警规则';

  @override
  String get alertRuleActionColumn => '操作';

  @override
  String get alertRuleStatusEnable => '启用';

  @override
  String get alertRuleStatusDisable => '停用';

  @override
  String alertRuleToggleConfirm(String action, String title) {
    return '确认$action告警任务 $title 吗？';
  }

  @override
  String alertRuleDeleteConfirm(String title) {
    return '确认删除告警任务 $title 吗？';
  }

  @override
  String get alertRuleCreateAction => '创建告警任务';

  @override
  String get alertRuleEmptyTitle => '还没有告警任务';

  @override
  String get alertRuleEmptyDescription => '创建告警任务后，达到阈值时会推送通知。';

  @override
  String get alertRuleFilterAllTypes => '全部类型';

  @override
  String get alertRuleFilterAllStatuses => '全部状态';

  @override
  String get alertRuleTypePasswordExpiry => '面板密码到期';

  @override
  String get alertRuleTypePanelLogin => '面板登录';

  @override
  String get alertRuleTypeLicenseException => '许可证异常';

  @override
  String get alertRuleTypeNodeException => '节点异常';

  @override
  String get alertRuleTypePanelUpdate => '面板更新';

  @override
  String get alertRuleTypeSshLogin => 'SSH 登录';

  @override
  String get alertRuleTypeSsl => '证书到期';

  @override
  String get alertRuleTypeSiteExpiry => '网站到期';

  @override
  String get alertRuleTypeCpu => 'CPU 占用';

  @override
  String get alertRuleTypeMemory => '内存占用';

  @override
  String get alertRuleTypeDisk => '磁盘占用';

  @override
  String get alertRuleTypeLoad => '负载';

  @override
  String get alertRuleTypeClams => '病毒扫描';

  @override
  String get alertRuleTypeCronJob => '计划任务';

  @override
  String get alertRuleTitleLabel => '标题';

  @override
  String get alertRuleTypeLabel => '任务类型';

  @override
  String get alertRuleCronjobSubTypeLabel => '计划任务类型';

  @override
  String get alertRuleCronjobTaskLabel => '计划任务';

  @override
  String get alertRuleCronjobTaskNone => '全部计划任务';

  @override
  String get alertRuleCronjobTriggerModeLabel => '触发模式';

  @override
  String get alertRuleCronjobTriggerFailed => '失败时';

  @override
  String get alertRuleCronjobTriggerSuccess => '成功时';

  @override
  String get alertRuleCronjobTriggerBoth => '成功或失败';

  @override
  String get alertRuleCycleDaysLabel => '剩余天数阈值';

  @override
  String get alertRuleThresholdLabel => '超限阈值';

  @override
  String get alertRuleThresholdUnitPercent => '百分比';

  @override
  String get alertRuleThresholdUnitGb => '容量（GB）';

  @override
  String get alertRuleDiskTargetsLabel => '监控磁盘';

  @override
  String get alertRuleDiskAll => '全部磁盘';

  @override
  String get alertRuleCertificateTargetsLabel => '监控证书';

  @override
  String get alertRuleCertificateAll => '全部证书';

  @override
  String get alertRuleWebsiteTargetsLabel => '监控网站';

  @override
  String get alertRuleWebsiteAll => '全部网站';

  @override
  String get alertRuleClamTargetLabel => '病毒扫描任务';

  @override
  String get alertRuleSendCountLabel => '每日发送次数';

  @override
  String get alertRuleMethodsLabel => '告警方式';

  @override
  String get alertRuleMethodsEmpty => '请先在通知渠道中创建发送方式';

  @override
  String get alertRuleIntervalLabel => '均值统计时长';

  @override
  String get alertRuleIntervalMinute1 => '1 分钟';

  @override
  String get alertRuleIntervalMinute5 => '5 分钟';

  @override
  String get alertRuleIntervalMinute15 => '15 分钟';

  @override
  String get alertRuleAdvancedParamsLabel => '高级参数';

  @override
  String get alertRuleAdvancedParamsHint => '按服务端约定的 JSON 结构填写，例如登录失败次数与白名单';

  @override
  String get alertLogStatusSuccess => '推送成功';

  @override
  String get alertLogStatusPushing => '推送中';

  @override
  String get alertLogStatusSendSuccess => '发送成功';

  @override
  String get alertLogStatusError => '推送失败';

  @override
  String get alertLogStatusSyncError => '同步失败';

  @override
  String get alertLogMessageColumn => '告警消息';

  @override
  String get alertLogMethodColumn => '告警方式';

  @override
  String get alertLogStatusColumn => '状态';

  @override
  String get alertLogCreatedAtColumn => '创建时间';

  @override
  String get alertLogCountColumn => '发送次数';

  @override
  String get alertLogCleanAction => '清空日志';

  @override
  String get alertLogCleanConfirm => '确认清空全部告警日志吗？';

  @override
  String get alertLogEmptyTitle => '还没有告警日志';

  @override
  String get alertLogEmptyDescription => '告警任务触发后会在这里记录推送结果。';

  @override
  String get alertLogFilterAllStatuses => '全部状态';

  @override
  String get alertLogFailureReasonLabel => '失败原因';

  @override
  String get alertLogSyncUnsupported => '社区版不提供告警日志同步端点';

  @override
  String get alertChannelCreateAction => '新建通知渠道';

  @override
  String get alertChannelEmptyTitle => '还没有通知渠道';

  @override
  String get alertChannelEmptyDescription => '创建通知渠道后，告警任务可以推送到邮箱或 Webhook。';

  @override
  String get alertChannelTypeEmail => '邮箱';

  @override
  String get alertChannelTypeBark => 'Bark';

  @override
  String get alertChannelTypeWeCom => '企业微信';

  @override
  String get alertChannelTypeDingTalk => '钉钉';

  @override
  String get alertChannelTypeFeiShu => '飞书';

  @override
  String get alertChannelTypeCustom => 'Webhook';

  @override
  String get alertChannelDisplayNameLabel => '显示名称';

  @override
  String get alertChannelSenderLabel => '发件人';

  @override
  String get alertChannelUsernameLabel => '用户名';

  @override
  String get alertChannelPasswordLabel => '密码';

  @override
  String get alertChannelHostLabel => 'SMTP 主机';

  @override
  String get alertChannelPortLabel => '端口';

  @override
  String get alertChannelEncryptionLabel => '加密方式';

  @override
  String get alertChannelEncryptionNone => '不加密';

  @override
  String get alertChannelEncryptionSsl => 'SSL';

  @override
  String get alertChannelEncryptionTls => 'TLS';

  @override
  String get alertChannelRecipientLabel => '收件人';

  @override
  String get alertChannelRecipientHint => '多个收件人用逗号分隔';

  @override
  String get alertChannelWebhookUrlLabel => 'Webhook 地址';

  @override
  String get alertChannelPasswordKeep => '保持不变';

  @override
  String get alertChannelPasswordReplace => '替换';

  @override
  String get alertChannelPasswordClear => '清除';

  @override
  String get alertChannelTestAction => '测试';

  @override
  String get alertChannelTestPassedHint => '测试通过后才能保存';

  @override
  String get alertChannelTestRequired => '请先测试渠道并等待通过';

  @override
  String alertChannelDeleteConfirm(String title) {
    return '确认删除通知渠道 $title 吗？';
  }

  @override
  String get alertChannelEnabledLabel => '启用';

  @override
  String get alertChannelDisabledLabel => '停用';

  @override
  String get alertChannelCustomPresetLabel => '预设';

  @override
  String get alertChannelCustomPresetGeneric => '通用 JSON';

  @override
  String get alertChannelCustomPresetSlack => 'Slack';

  @override
  String get alertChannelCustomPresetDiscord => 'Discord';

  @override
  String get alertChannelCustomPresetTeams => 'Teams Workflows';

  @override
  String get alertChannelCustomPresetCustom => '自定义';

  @override
  String get alertChannelCustomBodyTypeLabel => 'Body 类型';

  @override
  String get alertChannelCustomBodyJson => 'JSON';

  @override
  String get alertChannelCustomBodyForm => 'Form';

  @override
  String get alertChannelCustomBodyText => 'Text';

  @override
  String get alertChannelCustomTemplateLabel => 'Body 模板';

  @override
  String get alertChannelCustomFormatAction => '格式化';

  @override
  String get alertChannelCustomFormPairLabel => '键值对';

  @override
  String get alertChannelCustomHeadersLabel => '自定义 Headers';

  @override
  String get alertChannelCustomHeaderKeyLabel => 'Header 名称';

  @override
  String get alertChannelCustomHeaderValueLabel => 'Header 值';

  @override
  String get alertChannelCustomAddHeaderAction => '添加 Header';

  @override
  String get alertChannelCustomAddPairAction => '添加键值对';

  @override
  String get alertChannelCustomVariableHint => '点击插入模板变量';

  @override
  String get alertChannelCustomVariableTitle => '标题';

  @override
  String get alertChannelCustomVariableMessage => '消息';

  @override
  String get alertChannelCustomVariableType => 'id';

  @override
  String get alertChannelCustomVariableNode => '节点';

  @override
  String get alertChannelCustomVariableTimestamp => '时间戳';

  @override
  String get alertChannelTestResultTitle => '测试结果';

  @override
  String get alertChannelTestSuccess => '渠道测试通过';

  @override
  String get alertChannelTestFailed => '渠道测试失败';

  @override
  String get modelDownloaderTabLabel => '模型下载';

  @override
  String get modelDownloaderFeaturedSectionTitle => '推荐模型';

  @override
  String get modelDownloaderSearchSectionTitle => '模型市场';

  @override
  String get modelDownloaderTasksSectionTitle => '下载任务';

  @override
  String get modelDownloaderLocalSectionTitle => '本地模型';

  @override
  String get modelDownloaderFeaturedEmptyTitle => '暂无推荐模型';

  @override
  String get modelDownloaderFeaturedEmptyDescription => '同步推荐目录后即可浏览。';

  @override
  String get modelDownloaderFeaturedSyncAction => '同步目录';

  @override
  String get modelDownloaderFeaturedSyncEnabled => '自动同步已开启';

  @override
  String get modelDownloaderFeaturedSyncDisabled => '自动同步已关闭';

  @override
  String get modelDownloaderFeaturedAutoSyncLabel => '自动同步';

  @override
  String get modelDownloaderSearchHint => '输入模型名称或仓库 ID';

  @override
  String get modelDownloaderSearchSourceLabel => '来源';

  @override
  String get modelDownloaderSearchSourceHf => 'Hugging Face';

  @override
  String get modelDownloaderSearchSourceModelScope => 'ModelScope';

  @override
  String get modelDownloaderSearchSortLabel => '排序';

  @override
  String get modelDownloaderSortTrending => '热门';

  @override
  String get modelDownloaderSortDownloads => '下载量';

  @override
  String get modelDownloaderSortLikes => '点赞数';

  @override
  String get modelDownloaderSortUpdated => '最近更新';

  @override
  String get modelDownloaderSearchAction => '搜索';

  @override
  String get modelDownloaderDownloadAction => '下载';

  @override
  String get modelDownloaderDownloadStarted => '已提交下载任务';

  @override
  String get modelDownloaderDownloadTypeLabel => '下载内容';

  @override
  String get modelDownloaderDownloadTypeAll => '完整模型';

  @override
  String get modelDownloaderDownloadTypeTokenizer => '仅分词器';

  @override
  String get modelDownloaderRevisionLabel => '版本';

  @override
  String get modelDownloaderModelInfoTitle => '模型详情';

  @override
  String get modelDownloaderModelCardLabel => '模型说明';

  @override
  String get modelDownloaderModelFilesLabel => '文件';

  @override
  String get modelDownloaderDownloadCountLabel => '下载量';

  @override
  String get modelDownloaderLikeCountLabel => '点赞数';

  @override
  String get modelDownloaderTaskStatusLabel => '状态';

  @override
  String get modelDownloaderTaskProgressLabel => '进度';

  @override
  String get modelDownloaderTaskCancelAction => '取消';

  @override
  String get modelDownloaderTaskRetryAction => '重试';

  @override
  String get modelDownloaderTaskRemoveAction => '移除记录';

  @override
  String get modelDownloaderTaskRemoveWithFileLabel => '同时删除已下载文件';

  @override
  String modelDownloaderTaskCancelConfirm(String name) {
    return '确认取消下载任务 $name 吗？';
  }

  @override
  String modelDownloaderTaskRemoveConfirm(String name) {
    return '确认移除下载任务 $name 的记录吗？';
  }

  @override
  String modelDownloaderTaskRetryConfirm(String name) {
    return '确认重试下载任务 $name 吗？';
  }

  @override
  String get modelDownloaderTaskEmptyTitle => '暂无下载任务';

  @override
  String get modelDownloaderTaskEmptyDescription => '在模型市场中选择模型开始下载。';

  @override
  String get modelDownloaderTaskStatusRunning => '下载中';

  @override
  String get modelDownloaderTaskStatusCompleted => '已完成';

  @override
  String get modelDownloaderTaskStatusFailed => '失败';

  @override
  String get modelDownloaderTaskStatusCancelled => '已取消';

  @override
  String get modelDownloaderTaskStatusWaiting => '等待中';

  @override
  String get modelDownloaderLocalEmptyTitle => '暂无本地模型';

  @override
  String get modelDownloaderLocalEmptyDescription => '下载完成的模型会出现在这里。';

  @override
  String get modelDownloaderLocalDeleteAction => '删除';

  @override
  String get modelDownloaderLocalDeleteFileLabel => '同时删除模型文件';

  @override
  String modelDownloaderLocalDeleteConfirm(String name) {
    return '确认删除本地模型 $name 吗？';
  }

  @override
  String get modelDownloaderLocalPathLabel => '路径';

  @override
  String get modelDownloaderLocalSizeLabel => '大小';

  @override
  String get modelDownloaderLocalSourceLabel => '来源';

  @override
  String get modelDownloaderLocalCreatedAtLabel => '下载时间';

  @override
  String get modelDownloaderSettingsAction => '下载设置';

  @override
  String get modelDownloaderSettingsTitle => '模型下载设置';

  @override
  String get modelDownloaderSettingsModelDirLabel => '模型目录';

  @override
  String get modelDownloaderSettingsHfEndpointLabel => 'Hugging Face 地址';

  @override
  String get modelDownloaderSettingsHfTokenLabel => 'Hugging Face 令牌';

  @override
  String get modelDownloaderSettingsModelScopeEndpointLabel => 'ModelScope 地址';

  @override
  String get modelDownloaderSettingsModelScopeTokenLabel => 'ModelScope 令牌';

  @override
  String get modelDownloaderSettingsFeaturedSyncLabel => '推荐目录自动同步';

  @override
  String get modelDownloaderSettingsSaveSuccess => '下载设置已保存';

  @override
  String get modelDownloaderRequiresProHint =>
      '模型下载器在社区版面板上可能不可用，保存失败时以服务端返回为准';

  @override
  String get firewallV2ForwardRules => '转发规则';

  @override
  String get firewallV2AddForwardRule => '新增转发规则';

  @override
  String get firewallV2DockerPolicies => 'Docker 策略';

  @override
  String get firewallV2AddDockerPolicy => '新增 Docker 策略';

  @override
  String get firewallV2PublishedPorts => '发布端口';

  @override
  String get firewallV2PolicyModeLabel => '策略模式';

  @override
  String get firewallV2ModeDenySources => '拒绝指定来源';

  @override
  String get firewallV2ModeAllowSources => '放行指定来源';

  @override
  String get firewallV2ModeDenyAll => '拒绝全部';

  @override
  String get firewallV2ModeAcceptSources => '接受指定来源';

  @override
  String get firewallV2ModeAcceptAll => '接受全部';

  @override
  String get firewallV2HostIPLabel => '主机 IP';

  @override
  String get firewallV2SourcesLabel => '来源';

  @override
  String get firewallV2SourcesHint => '多个地址使用逗号分隔。';

  @override
  String get firewallV2AddWhitelist => '新增白名单规则';

  @override
  String get firewallV2EditWhitelist => '编辑白名单规则';

  @override
  String get firewallV2WhitelistTypeLabel => '类型';

  @override
  String get firewallV2WhitelistTypeNone => '无';

  @override
  String get firewallV2WhitelistTypePanel => '面板';

  @override
  String get firewallV2WhitelistTypeSSH => 'SSH';

  @override
  String get firewallV2SwitchBackend => '切换后端';

  @override
  String get firewallV2SubsystemLabel => '子系统';

  @override
  String get firewallV2BackendLabel => '后端';

  @override
  String get firewallV2SubsystemSystem => '系统';

  @override
  String get firewallV2SubsystemForwarding => '转发';

  @override
  String get firewallV2SubsystemDocker => 'Docker';

  @override
  String get firewallV2ConfirmBackend => '切换后端';

  @override
  String get firewallV2BackendInstalled => '已安装';

  @override
  String get firewallV2BackendUnsupported => '不支持';

  @override
  String get firewallV2BackendActive => '运行中';

  @override
  String get firewallV2RequiredFields => '请填写必填字段。';

  @override
  String get websitesCacheTitle => '代理缓存';

  @override
  String get websitesCacheEnableLabel => '启用缓存';

  @override
  String get websitesCacheLimitLabel => '缓存容量';

  @override
  String get websitesCacheShareLabel => '共享缓存容量';

  @override
  String get websitesCacheExpireLabel => '缓存过期时间';

  @override
  String get websitesCacheLimitHint => '容量与过期时间作用于面板服务器上的代理缓存。';

  @override
  String get websitesCacheNumberHint => '请输入 0 到 9999 之间的数字。';

  @override
  String get websitesCacheClearAction => '清理代理缓存';

  @override
  String get websitesCacheClearConfirm => '清理代理缓存？';

  @override
  String get websitesCacheClearMessage => '该网站的缓存响应将从面板服务器移除。';

  @override
  String get websitesCacheClearSuccess => '代理缓存已清理';

  @override
  String get websitesRealIpTitle => '真实 IP';

  @override
  String get websitesRealIpEnableLabel => '启用真实 IP';

  @override
  String get websitesRealIpFromLabel => '可信来源地址';

  @override
  String get websitesRealIpHeaderLabel => 'IP 请求头';

  @override
  String get websitesRealIpOtherLabel => '自定义请求头';

  @override
  String get websitesRealIpFromHint => '每行填写一个 CIDR 或地址。';

  @override
  String get websitesRealIpFromRequired => '请填写可信来源地址。';

  @override
  String get websitesRealIpOtherRequired => '请填写自定义请求头名称。';

  @override
  String get websitesStreamTitle => 'TCP/UDP 转发';

  @override
  String get websitesStreamPortsLabel => '转发端口';

  @override
  String get websitesStreamUdpLabel => 'UDP';

  @override
  String get websitesStreamServersLabel => '上游服务器';

  @override
  String get websitesStreamServersEmpty => '暂无上游服务器，请先配置负载均衡。';

  @override
  String get websitesStreamHelper => '多个端口使用逗号分隔。';

  @override
  String get websitesStreamAlgorithmLabel => '调度算法';

  @override
  String get websitesStreamPortsRequired => '请至少填写一个转发端口。';

  @override
  String get websitesLoadBalanceTitle => '负载均衡';

  @override
  String get websitesLoadBalanceEmpty => '暂无负载均衡';

  @override
  String get websitesLoadBalanceCreateTitle => '新建负载均衡';

  @override
  String get websitesLoadBalanceEditTitle => '编辑负载均衡';

  @override
  String get websitesLoadBalanceAlgorithmLabel => '调度算法';

  @override
  String get websitesLoadBalanceAlgorithmDefault => '默认';

  @override
  String get websitesLoadBalanceAlgorithmIpHash => 'IP 哈希';

  @override
  String get websitesLoadBalanceAlgorithmLeastConn => '最少连接';

  @override
  String get websitesLoadBalanceServerLabel => '服务器地址';

  @override
  String get websitesLoadBalanceWeightLabel => '权重';

  @override
  String get websitesLoadBalanceFlagLabel => '状态策略';

  @override
  String get websitesLoadBalanceFlagNone => '正常';

  @override
  String get websitesLoadBalanceFlagDown => '下线';

  @override
  String get websitesLoadBalanceFlagBackup => '备用';

  @override
  String get websitesLoadBalanceMaxFailsLabel => '最大失败次数';

  @override
  String get websitesLoadBalanceFailTimeoutLabel => '失败超时';

  @override
  String get websitesLoadBalanceMaxConnsLabel => '最大连接数';

  @override
  String get websitesLoadBalanceAddServer => '添加服务器';

  @override
  String get websitesLoadBalanceRemoveServer => '移除服务器';

  @override
  String get websitesLoadBalanceNameRequired => '请填写名称。';

  @override
  String get websitesLoadBalanceAlgorithmRequired => '请选择调度算法。';

  @override
  String get websitesLoadBalanceServersRequired => '请至少添加一个服务器。';

  @override
  String get websitesLoadBalanceServerRequired => '请填写服务器地址。';

  @override
  String get websitesLoadBalanceDuplicateServer => '服务器地址不能重复。';

  @override
  String get websitesLoadBalanceWeightRange => '权重必须在 0 到 100 之间。';

  @override
  String get websitesLoadBalanceMaxFailsRange => '最大失败次数必须在 0 到 1000 之间。';

  @override
  String get websitesLoadBalanceMaxConnsRange => '最大连接数必须在 0 到 10000 之间。';

  @override
  String get websitesLoadBalanceFailTimeoutRange => '失败超时必须在 0 到 300 之间。';

  @override
  String get websitesLoadBalanceIpHashBackup => 'IP 哈希不支持备用服务器。';

  @override
  String get websiteSourceFileLabel => '源文件';

  @override
  String get websitesLoadBalanceFileEmpty => '源文件为空或无法读取。';

  @override
  String get websitesUpstreamServersEmpty => '暂无上游服务器。';

  @override
  String get websitesUpstreamServersHint =>
      '地址使用 主机:端口；权重与限制遵循 nginx upstream 规则。';

  @override
  String get backupRecordsDetailTitle => '备份详情';

  @override
  String get backupRecordsFileNameLabel => '文件名';

  @override
  String get backupRecordsFilePathLabel => '文件路径';

  @override
  String get backupRecordsAccountLabel => '下载账号';

  @override
  String get cronjobsDetailTitle => '任务详情';

  @override
  String get cronjobsGroupLabel => '分组';

  @override
  String get cronjobsCommandLabel => '命令';

  @override
  String get logsOperationDetailTitle => '操作日志详情';

  @override
  String get logsLoginDetailTitle => '登录日志详情';

  @override
  String get logsDetailMessageLabel => '消息';

  @override
  String get logsOperationPathLabel => '请求路径';

  @override
  String get securitySshDetailTitle => 'SSH 服务详情';

  @override
  String get securityPanelSslDetailTitle => '面板 SSL 详情';

  @override
  String get securityPanelSslExpireDateLabel => '到期时间';

  @override
  String get firewallV2BatchDockerAction => '批量修改';

  @override
  String get firewallV2DockerSelectPolicies => '选择策略';

  @override
  String get firewallV2DockerBatchApply => '应用到所选策略';

  @override
  String get firewallV2DockerImportAction => '导入 JSON';

  @override
  String get firewallV2DockerChooseFile => '选择 JSON 文件';

  @override
  String get firewallV2DockerPreview => '预览';

  @override
  String get firewallV2DockerImportHint => '选择 JSON 策略文件，预览中会移除重复的端点。';

  @override
  String get firewallV2DockerImportInvalid => 'JSON 无效。';

  @override
  String get firewallV2DockerImportTotal => '文件内策略数';

  @override
  String get firewallV2DockerImportDuplicates => '已移除的重复端点';

  @override
  String get firewallV2DockerImportSkipped => '已跳过的条目';

  @override
  String get firewallV2DockerImportLimit => '每个文件最多 500 条策略、256 KB。';

  @override
  String get firewallV2DockerImportNoneValid => '文件中没有有效策略。';

  @override
  String get firewallV2DockerIssueFamily => '地址类型必须为 ipv4 或 ipv6';

  @override
  String get firewallV2DockerIssueHost => '缺少主机地址';

  @override
  String get firewallV2DockerIssuePort => '主机端口必须在 1 到 65535 之间';

  @override
  String get firewallV2DockerIssueProtocol => '协议必须为 tcp 或 udp';

  @override
  String get firewallV2DockerIssueMode => '策略模式不受支持';

  @override
  String get firewallV2NoSelection => '请至少选择一条策略。';

  @override
  String get firewallV2BackendActions => '后端操作';

  @override
  String get firewallV2BackendInitializeAction => '初始化后端';

  @override
  String get firewallV2BackendCleanupAction => '清理后端';

  @override
  String get firewallV2BackendActionsHint => '操作作用于当前选中的后端，可能改变防火墙规则。';

  @override
  String get containerComposeDetailTitle => 'Compose 详情';

  @override
  String get containerComposeFileTitle => 'Compose 文件';

  @override
  String get containerComposeValidateSuccess => 'Compose 校验通过';

  @override
  String get containerComposeAllContainers => '全部容器';

  @override
  String get containerNetworkDetailTitle => '网络详情';

  @override
  String get containerResourceCreatedAtLabel => '创建时间';

  @override
  String get containerVolumeDetailTitle => '存储卷详情';

  @override
  String get containerVolumeMountpointLabel => '挂载点';

  @override
  String get containerCreateRepo => '创建仓库';

  @override
  String get databaseUserEmpty => '暂无用户';

  @override
  String get hostAuthTitle => '基础认证';

  @override
  String get hostAuthEnable => '启用';

  @override
  String get hostAuthEmpty => '暂无认证用户';

  @override
  String get hostAuthAddPath => '添加路径';

  @override
  String get hostAuthAddUser => '添加用户';

  @override
  String get hostAuthRootSectionTitle => '基础认证';

  @override
  String get hostLeechProtection => '防盗链';

  @override
  String get panelSslTitle => '面板 SSL';

  @override
  String get panelSslUnavailable => '面板 SSL 信息不可用。';

  @override
  String get sshServiceTitle => 'SSH 服务';

  @override
  String get sshStartAction => '启动';

  @override
  String get sshStopAction => '停止';

  @override
  String get sshRestartAction => '重启';

  @override
  String get sshLoadFailedHint => '加载 SSH 配置失败。';

  @override
  String get websiteAuthTitle => '认证';

  @override
  String get websiteRewriteTitle => '伪静态';

  @override
  String get websiteCertificatesTitle => '证书';

  @override
  String get websiteCertificatesEmpty => '暂无证书';

  @override
  String get websitesDomainAddAction => '添加域名';

  @override
  String get websitesDomainsEmpty => '暂无域名';

  @override
  String get websitesPortLabel => '端口';

  @override
  String get websitesProxyCreateAction => '添加反向代理';

  @override
  String get websitesProxyDeleteAction => '删除反向代理';

  @override
  String get websitesProxyEmpty => '暂无反向代理';

  @override
  String get websitesProxyMatchLabel => '路径';

  @override
  String get websitesHttpsTitle => 'HTTPS';

  @override
  String get websitesHttpsCertificateLabel => '证书';

  @override
  String get websitesHttpsCertificateRequired => '启用 HTTPS 需要选择证书。';

  @override
  String get websitesHttpsNoCertificate => '未绑定';

  @override
  String get websitesHttpsHTTPConfigLabel => 'HTTP 模式';

  @override
  String get websitesHttpsHTTPConfigHTTP => 'HTTP';

  @override
  String get websitesHttpsHTTPConfigToHttps => 'HTTP 跳转 HTTPS';

  @override
  String get websitesHttpsHTTPConfigAlso => '同时支持 HTTP 与 HTTPS';

  @override
  String get websitesHttpsHTTPConfigOnly => '仅 HTTPS';

  @override
  String get websitesHttpsHTTPConfigHTTPS => 'HTTPS';

  @override
  String get websitesHttpsAdvancedTitle => '高级设置';

  @override
  String get websitesHttpsHstsSubdomains => 'HSTS 应用到子域名';

  @override
  String get websiteSslDisableCname => '禁用 CNAME';

  @override
  String get websiteSslPushDirectory => '同步到目录';

  @override
  String get websiteSslRunScript => '执行脚本';

  @override
  String get websiteSslPushNodes => '同步到节点';

  @override
  String get websiteSslNodeIds => '节点 ID，逗号分隔';

  @override
  String get websiteSslSelectAccount => '选择账户';

  @override
  String get dashboardNetworkRealtimeTitle => '实时网络速率';

  @override
  String get dashboardNetworkUpload => '上行';

  @override
  String get dashboardNetworkDownload => '下行';

  @override
  String get dashboardNetworkTotalSent => '累计上行';

  @override
  String get dashboardNetworkTotalRecv => '累计下行';

  @override
  String get dashboardDiskPartitionsTitle => '磁盘分区';

  @override
  String get dashboardAwaitingNextSample => '正在采集速率样本...';

  @override
  String get desktopQuickPaletteTitle => '快速跳转';

  @override
  String get desktopAlwaysOnTop => '窗口置顶';

  @override
  String get desktopQuickPaletteHint => '搜索模块或服务器';

  @override
  String get desktopSidebarCollapse => '收起侧边栏';

  @override
  String get desktopSidebarExpand => '展开侧边栏';

  @override
  String get textPreviewLineNumbers => '显示行号';

  @override
  String dashboardDiskShowAll(int count) {
    return '展开全部 ($count)';
  }

  @override
  String get dashboardDiskCollapse => '收起';

  @override
  String get panelSessionSectionTitle => '面板账号会话';

  @override
  String get panelSessionSignedOutDesc =>
      '输入 1Panel 账号密码建立临时会话以管理 MFA 与 Passkey，凭据仅保留在当前内存会话中。';

  @override
  String panelSessionSignedInAs(String user) {
    return '当前会话账号：$user';
  }

  @override
  String get panelSessionSignInAction => '登录面板账号';

  @override
  String get panelSessionPasskeyLogin => '使用通行密钥登录';

  @override
  String get panelSessionSignOutAction => '结束会话';

  @override
  String get panelSessionAuthTitle => '1Panel 会话验证';

  @override
  String get panelSessionCaptchaLabel => '图形验证码结果';

  @override
  String get panelSessionCaptchaRefresh => '刷新验证码';

  @override
  String get panelSessionEntranceLabel => '安全入口（选填）';

  @override
  String get panelSessionMfaTitle => '输入二次验证码';

  @override
  String get panelSessionMfaBindLoaded => '已生成认证器密钥';

  @override
  String get panelSessionMfaCopySecret => '复制密钥';

  @override
  String get panelSessionMfaBindSuccess => 'MFA 绑定成功';

  @override
  String get panelSessionPasskeyRegistered => 'Passkey 注册成功';

  @override
  String get panelSessionPasskeyDeleted => 'Passkey 已删除';

  @override
  String get panelSessionPasskeyHttpsRequired =>
      '注册 Passkey 需要使用与 BindDomain 一致的 HTTPS 面板地址。';

  @override
  String get panelSessionWebUnsupportedDesc =>
      '受浏览器安全策略限制，Web 端无法在应用内持有 1Panel 会话 Cookie，请通过下方网页入口前往面板管理 MFA 与 Passkey。';

  @override
  String get panelSessionPasskeyUnsupportedVersion =>
      '当前面板版本暂未提供 Passkey 管理接口，MFA 仍可正常管理。';

  @override
  String get panelSessionUntrustedTransportTitle => '非受信任加密连接提示';

  @override
  String get panelSessionUntrustedTransportConfirm =>
      '当前服务器使用 HTTP 明文传输或允许未验证的 TLS 证书，登录会话将传输面板账号密码并建立管理会话，存在被拦截或中间人篡改风险。是否继续？';

  @override
  String get panelSessionPasskeyAppleDomain =>
      'Apple 客户端未声明自定义面板域名的 Associated Domains，请通过下方网页入口在浏览器中注册 Passkey。';

  @override
  String get panelSessionPasskeyAndroidOrigin =>
      'Android 原生通行密钥使用应用签名来源，与 1Panel Web 来源校验不兼容，请通过下方网页入口在浏览器中注册。';

  @override
  String get panelSessionPasskeyWindowsPort =>
      'Windows 原生通行密钥仅支持标准 443 端口 HTTPS 域名，非标准端口请通过下方网页入口在浏览器中注册。';

  @override
  String get panelSessionMfaTitleLabel => '验证器账号标识';

  @override
  String get panelSessionMfaIntervalLabel => '刷新周期（15–60 秒）';

  @override
  String get panelSessionMfaIntervalRangeError => '刷新周期需在 15 至 60 秒之间';

  @override
  String get panelSessionErrAuth => '面板用户名或密码错误';

  @override
  String get panelSessionErrEntrance => '安全入口校验失败';

  @override
  String get panelSessionErrCaptcha => '图形验证码错误';

  @override
  String get panelSessionErrMfa => 'MFA 验证码错误或已过期';

  @override
  String get panelSessionErrLocked => '登录失败次数过多，请稍后再试';

  @override
  String get panelSessionErrPasskeyDisabled =>
      'Passkey 需要与 BindDomain 一致的 HTTPS 面板连接';

  @override
  String get panelSessionErrPasskeyNotConfigured => '面板尚未绑定域名或未配置 Passkey';

  @override
  String get panelSessionErrPasskeyLimit => '已达到 Passkey 注册数量上限';

  @override
  String get panelSessionErrPasskeyDuplicate => '该 Passkey 凭证已存在';

  @override
  String get panelSessionErrRemoteLogout => '已清除本地会话，但未能确认面板端注销，请在面板中核对会话状态';

  @override
  String get panelSessionErrPublicKeyMissing => '未能获取面板公钥，请改用网页管理';

  @override
  String get panelSessionErrRedirectBlocked => '会话通道不允许重定向，请使用面板直连地址';

  @override
  String get panelSessionErrHtmlFallback => '当前面板版本或安全入口路径不可达';

  @override
  String get panelSessionErrUntrustedTransport => '当前连接非受信任 HTTPS，请先确认传输风险后再登录';

  @override
  String get panelSessionErrLoginFailed => '登录失败';

  @override
  String get panelSessionErrMfaSessionMissing => '缺少 MFA 会话，请重新登录';

  @override
  String get panelSessionErrMfaVerifyFailed => 'MFA 验证失败';

  @override
  String get settingsSearchHint => '搜索设置';

  @override
  String get settingsSearchEmpty => '没有匹配的设置';

  @override
  String get settingsThemeDisplay => '主题与显示';

  @override
  String get settingsUpdateTitle => '软件更新';

  @override
  String get settingsUpdateSubtitleIdle => '未检查更新';

  @override
  String get settingsUpdateSubtitleChecking => '正在检查更新';

  @override
  String get settingsUpdateSubtitleLatest => '已是最新版本';

  @override
  String settingsUpdateSubtitleAvailable(String version) {
    return '有新版本 $version';
  }

  @override
  String get settingsUpdateSubtitleError => '检查更新失败';

  @override
  String get settingsTextScale => '字体大小';

  @override
  String get settingsTextScaleSystem => '跟随系统';

  @override
  String get settingsTextScaleLarge => '大';

  @override
  String get settingsTextScaleExtraLarge => '特大';

  @override
  String get settingsTextScaleDesc => '在系统文字缩放基础上再放大，总缩放上限 2.0 倍';

  @override
  String get settingsReduceMotion => '减少动画';

  @override
  String get settingsReduceMotionDesc => '关闭本应用内的过渡与装饰动画';

  @override
  String get appUpdateCurrentVersion => '当前版本';

  @override
  String get appUpdateVersionLabel => '版本号';

  @override
  String get appUpdateStatusTitle => '更新状态';

  @override
  String get appUpdateSettingsTitle => '更新设置';

  @override
  String get appUpdateLastChecked => '上次检查';

  @override
  String get appUpdateReady => '下载完成，可安装';

  @override
  String get appUpdateLatestVersion => '最新版本';

  @override
  String get appUpdateCheck => '检查更新';

  @override
  String get appUpdateChecking => '正在检查...';

  @override
  String get appUpdateUpToDate => '已是最新版本';

  @override
  String appUpdateAvailable(String version) {
    return '发现新版本 $version';
  }

  @override
  String get appUpdateDownload => '下载更新';

  @override
  String appUpdateDownloading(int percent) {
    return '正在下载 $percent%';
  }

  @override
  String get appUpdateInstall => '安装更新';

  @override
  String get appUpdateOpenReleases => '前往 Releases';

  @override
  String get appUpdateCancel => '取消下载';

  @override
  String get appUpdateRetry => '重试';

  @override
  String get appUpdateAutoCheck => '自动检查更新';

  @override
  String get appUpdateAutoCheckDesc => '每天最多检查一次，仅检查版本，不自动下载';

  @override
  String get appUpdateWifiOnly => '仅 Wi-Fi 下载';

  @override
  String get appUpdateWifiOnlyDesc => '使用移动网络时阻止下载安装包';

  @override
  String get appUpdateWifiRequired => '当前不是 Wi-Fi 网络，已阻止下载';

  @override
  String get appUpdateNoRelease => '当前渠道暂无可用版本';

  @override
  String get appUpdateNoAsset => '没有适用于本机架构的安装包';

  @override
  String get appUpdateNoDigest => '该安装包缺少校验信息，请前往 Releases 下载';

  @override
  String get appUpdateRateLimited => 'GitHub 请求受限，请稍后再试';

  @override
  String get appUpdateNetworkError => '检查更新失败，请检查网络';

  @override
  String get appUpdateDigestMismatch => '安装包校验失败，请重试';

  @override
  String get appUpdateDownloadFailed => '下载更新失败';

  @override
  String get appUpdatePermissionDenied => '未授予安装权限，请在系统设置中允许安装应用';

  @override
  String get appUpdateInstallFailed => '无法启动系统安装器';

  @override
  String get appUpdateInstallerOpened => '已打开系统安装器，请按提示完成安装';

  @override
  String get appUpdateUnsupported => '当前平台请前往 Releases 下载';

  @override
  String get appUpdateNotesTitle => '更新说明';

  @override
  String get appUpdateNotesEmpty => '暂无更新说明';

  @override
  String get appUpdateReleaseDate => '发布时间';

  @override
  String get appUpdateAssetSize => '安装包大小';

  @override
  String get appUpdateChannel => '发布渠道';

  @override
  String get appUpdatePlatform => '运行平台';

  @override
  String get appUpdateAbi => '本机架构';

  @override
  String get appUpdateBuildNumber => '构建号';

  @override
  String get appUpdateCheckFailed => '检查失败';

  @override
  String get appUpdateNotesAction => '查看更新说明';

  @override
  String get appUpdateCanceled => '已取消下载';

  @override
  String get aboutBuildLocalValue => '本地构建（未注入）';

  @override
  String get aboutPlatformLabel => '运行平台';

  @override
  String get aboutAbiLabel => '本机架构';

  @override
  String get aboutUpdateSectionTitle => '软件更新';

  @override
  String get aboutUpdateCheckAction => '检查更新';

  @override
  String get aboutUpdateDetailsAction => '查看详情';

  @override
  String get aboutUpdateLatest => '已是最新版本';

  @override
  String aboutUpdateAvailable(String version) {
    return '有新版本 $version';
  }

  @override
  String get aboutUpdateChecking => '正在检查...';

  @override
  String get aboutUpdateError => '检查失败';

  @override
  String get settingsUpdateCacheTitle => '更新安装包';

  @override
  String get settingsUpdateCacheDesc => '已下载的更新安装包';

  @override
  String get settingsUpdateCacheClear => '清理更新安装包';

  @override
  String get settingsUpdateCacheEmpty => '暂无更新安装包';

  @override
  String get settingsUpdateCacheCleared => '已清理更新安装包';

  @override
  String settingsUpdateCacheSize(String size) {
    return '占用 $size';
  }

  @override
  String get settingsAppLockOn => '已开启';

  @override
  String get settingsAppLockOff => '未开启';

  @override
  String settingsAppLockRelockMinutes(int minutes) {
    return '自动锁定 $minutes 分钟';
  }

  @override
  String get settingsCurrentPanel => '当前面板设置';

  @override
  String get settingsApiTestTitle => 'API 接口测试';

  @override
  String get settingsApiTestSubtitle => '探测当前服务器的核心 API 端点连通性与响应。';

  @override
  String get toolboxSystemTitle => '系统清理';

  @override
  String get toolboxSystemIntro => '扫描主机并清理选中项';

  @override
  String get toolboxSystemCleanable => '可清理项';

  @override
  String get toolboxSystemScan => '重新扫描';

  @override
  String get toolboxSystemClean => '清理选中项';

  @override
  String get toolboxSystemLogs => '清理历史';

  @override
  String get toolboxSystemScanSubmitted => '扫描任务已提交';

  @override
  String get toolboxSystemCleanSubmitted => '清理任务已提交';

  @override
  String get toolboxDeviceSaveRawConfig => '按原文保存';

  @override
  String get toolboxFail2banSaveRawConfig => '按原文保存';

  @override
  String get toolboxFtpLogs => 'FTP 日志';

  @override
  String get toolboxClamUpdateStatus => '更新状态';

  @override
  String get toolboxProcessFileRead => '读取进程文件';

  @override
  String get sshLogsClean => '清理登录日志';

  @override
  String get hostNetworkTitle => '主机网络';

  @override
  String get hostNetworkPersistenceTitle => '持久化状态';

  @override
  String hostNetworkPersistenceSupported(String os) {
    return '持久化配置可用（$os）';
  }

  @override
  String get hostNetworkPersistenceSupportedGeneric => '持久化配置可用';

  @override
  String get hostNetworkPersistenceLimited => '持久化配置受限';

  @override
  String get hostNetworkPersistenceDetailSupported => '地址与路由变更可持久保存。';

  @override
  String get hostNetworkPersistenceDetailLimited => '当前系统不支持持久保存网络变更。';

  @override
  String hostNetworkInterfacesTitle(int count) {
    return '网络接口（$count）';
  }

  @override
  String hostNetworkRoutesTitle(int count) {
    return '路由表（$count）';
  }

  @override
  String hostNetworkAddAddress(String name) {
    return '添加地址到 $name';
  }

  @override
  String hostNetworkAddAddressTitle(String name) {
    return '添加地址 · $name';
  }

  @override
  String get hostNetworkCidrLabel => 'CIDR 地址（例如 192.0.2.10/24）';

  @override
  String hostNetworkConfirmInterfaceLabel(String name) {
    return '确认文本（输入 $name）';
  }

  @override
  String get hostNetworkConfirmInterfaceGenericLabel => '确认文本（须与网卡名称一致）';

  @override
  String get hostNetworkAddressRequired => '请填写 CIDR 地址和确认文本';

  @override
  String hostNetworkDeleteAddressConfirm(String address, String name) {
    return '确认移除 $name 上的地址 $address？';
  }

  @override
  String get hostNetworkAddRoute => '添加路由';

  @override
  String get hostNetworkDestinationLabel => '目标网段（例如 198.51.100.0/24）';

  @override
  String get hostNetworkGatewayLabel => '网关地址（可选）';

  @override
  String get hostNetworkInterfaceLabel => '网卡名称';

  @override
  String get hostNetworkRouteRequired => '请填写目标网段、网卡名称和确认文本';

  @override
  String hostNetworkRouteConfirmMismatch(String name) {
    return '确认文本必须与网卡名称一致（$name）';
  }

  @override
  String hostNetworkDeleteRouteConfirm(String destination, String name) {
    return '确认移除 $name 上的路由 $destination？';
  }

  @override
  String get hostNetworkDeleteRouteMissingIface => '当前路由缺少网卡名称，无法确认移除';

  @override
  String hostNetworkCheckRoute(String destination) {
    return '检测路由 $destination';
  }

  @override
  String get hostNetworkBatchCheck => '批量检测路由';

  @override
  String get hostNetworkBatchCheckDone => '批量检测完成';

  @override
  String get hostNetworkBatchCheckFailed => '批量检测失败';

  @override
  String get hostNetworkCheckFailed => '路由检测失败';

  @override
  String get hostNetworkReachable => '可达';

  @override
  String get hostNetworkUnreachable => '不可达';

  @override
  String get hostNetworkSkipped => '已跳过';

  @override
  String get hostAssetsPasswordlessMode => '免密登录';

  @override
  String get hostAssetsConfigurePasswordless => '自动配置免密登录';

  @override
  String get databasePgUserProtected => '受保护';

  @override
  String get databasePgUserSavePassword => '保存密码';

  @override
  String get databasePgUserSavePasswordTitle => '保存密码到面板';

  @override
  String get databasePgUserGrantDatabase => '绑定数据库';

  @override
  String get databasePgUserDatabaseNameLabel => '数据库名';

  @override
  String get databasePgUserRevokeGrant => '撤销授权';

  @override
  String get databasePgUserRevokeGrantTitle => '撤销授权';

  @override
  String get websiteDnsRecordsTitle => 'DNS 解析记录';

  @override
  String get websiteDnsRecordsEmptyZones => '暂无可用域名区域';

  @override
  String get websiteDnsRecordsZoneLabel => '域名区域';

  @override
  String get websiteDnsRecordsEmpty => '暂无解析记录';

  @override
  String get websiteDnsRecordsProxied => '代理已开启';

  @override
  String get websiteDnsRecordsReadOnly => '只读';

  @override
  String get websiteDnsRecordsCreateTitle => '创建解析记录';

  @override
  String get websiteDnsRecordsEditTitle => '编辑解析记录';

  @override
  String get websiteDnsRecordsTypeLabel => '记录类型';

  @override
  String get websiteDnsRecordsHostLabel => '主机记录';

  @override
  String get websiteDnsRecordsValueLabel => '记录值';

  @override
  String get websiteDnsRecordsTtlHint => '留空使用默认';

  @override
  String get websiteDnsRecordsPriorityLabel => '优先级';

  @override
  String get websitesSortByLabel => '排序方式';

  @override
  String get websitesSortCreatedAt => '创建时间';

  @override
  String get websitesSortCustomOrder => '自定义排序';

  @override
  String get websitesSortPrimaryDomain => '主域名';

  @override
  String get websitesSortType => '类型';

  @override
  String get websitesSortStatus => '状态';

  @override
  String get websitesSortExpireDate => '到期时间';

  @override
  String get websitesActionPin => '置顶';

  @override
  String get websitesActionUnpin => '取消置顶';

  @override
  String get websitesActionMoveUp => '上移';

  @override
  String get websitesActionMoveDown => '下移';

  @override
  String get websitesBatchSwitchPhp => '切换 PHP';

  @override
  String get websitesBatchSwitchPhpTitle => '批量切换 PHP 版本';

  @override
  String get websitesBatchPhpRuntimeLabel => '目标 PHP 环境';

  @override
  String get websitesBatchPhpCreateIndex => '为静态站点创建 index.php';

  @override
  String get websitesBatchPhpNoRuntimes => '暂无可用 PHP 运行环境';

  @override
  String get hostNetworkTopologyView => '拓扑视图';

  @override
  String get hostNetworkListView => '清单视图';

  @override
  String get hostNetworkTopologySearchHint => '搜索网卡、IP、网段或网关';

  @override
  String get hostNetworkTopologyEmpty => '未找到匹配的网络节点';

  @override
  String get hostNetworkStatusManagedApplied => '已托管·已应用';

  @override
  String get hostNetworkStatusManagedPending => '已托管·待应用';

  @override
  String get hostNetworkStatusEditable => '可编辑';

  @override
  String get hostNetworkStatusReadOnly => '只读';

  @override
  String get hostNetworkAutoFill => '自动填入';

  @override
  String get hostNetworkRiskWarning => '修改网络地址或路由可能中断当前连接，请核对网卡名称并确认持久化配置状态。';

  @override
  String hostNetworkBatchCheckSummary(
    int reachable,
    int unreachable,
    int skipped,
    int failed,
  ) {
    return '检测完成：可达 $reachable，不可达 $unreachable，已跳过 $skipped，失败 $failed';
  }

  @override
  String get databaseMysqlCheckPassword => '检测影响应用';

  @override
  String get databaseMysqlNoAffectedApps => '当前没有关联应用受改密影响';

  @override
  String get databaseMysqlHostLabel => '访问主机';

  @override
  String get websitesFavoritesOnly => '仅看收藏';

  @override
  String websitesSslExpireBadge(String date) {
    return 'HTTPS $date';
  }

  @override
  String get websitesSslExpiredBadge => '证书已过期';

  @override
  String get websitesDnsRecordsAction => 'DNS 解析记录';

  @override
  String get aiAccountsFilterAllTypes => '全部类型';

  @override
  String get aiAccountsFilterAllAuth => '全部认证';

  @override
  String get aiAccountsTypeLabel => '账户类型';

  @override
  String get aiAccountsAuthModeLabel => '认证方式';

  @override
  String get aiAccountsModelsLabel => '模型列表（每行一个）';

  @override
  String get aiAccountsVerifyModelLabel => '校验模型';

  @override
  String get aiAccountsModelPoolAction => '管理模型池';

  @override
  String get aiOllamaDescriptionLabel => '备注（最多 256 字）';

  @override
  String get aiOllamaDescriptionEdit => '编辑备注';

  @override
  String get aiOllamaDescriptionTooLong => '备注不能超过 256 个字符';

  @override
  String get aiGpuSharedMemory => '共享显存';

  @override
  String get aiGpuRoceAddresses => 'RoCE 地址';

  @override
  String get aiGpuVendorWarnings => '厂商告警';

  @override
  String get cronjobFormCompressTypeLabel => '压缩格式';

  @override
  String get cronjobImportWarningsTitle => '导入完成，存在提示信息';

  @override
  String get cronjobsImportAction => '导入任务';

  @override
  String get cronjobsImportJsonLabel => 'JSON 任务配置数组';

  @override
  String get cronjobsImportInvalidJson => '请输入有效的计划任务 JSON 内容';

  @override
  String get cronjobsImportSuccess => '计划任务导入成功';

  @override
  String get fileShareCreateAction => '创建分享';

  @override
  String get fileSharePathLabel => '文件或目录路径';

  @override
  String get fileShareResolveAction => '解析符号链接目标';

  @override
  String fileShareResolvedTarget(String target) {
    return '真实目标：$target';
  }

  @override
  String get fileShareResolveFailed => '路径解析失败';

  @override
  String get appStoreSyncStore => '同步商店';

  @override
  String get appStoreSyncStoreSuccess => '应用商店同步任务已提交';

  @override
  String get appStoreSyncStoreFailed => '应用商店同步失败';

  @override
  String get containerSortByLabel => '排序字段';

  @override
  String get containerSortCreatedAt => '创建时间';

  @override
  String get containerSortName => '名称';

  @override
  String get containerSortState => '运行状态';

  @override
  String get toolboxDiskDepsMissingTitle => '缺少分区依赖工具';

  @override
  String get toolboxDiskDepsReadyTitle => '分区依赖工具已就绪';

  @override
  String get toolboxClamScanUnavailable => '当前不可扫描';

  @override
  String get storagePartitionsTitle => '本地数据与缓存分区';

  @override
  String get storagePartitionCredentialVault => '凭据保险库';

  @override
  String get storagePartitionCredentialVaultNote => '加密存放，永不随日志或设置导出';

  @override
  String get storagePartitionMemoryQueryCache => '内存查询缓存';

  @override
  String get storagePartitionMemoryQueryCacheNote => '仅进程内临时复用查询结果';

  @override
  String get storagePartitionDiagnosticLogs => '诊断日志文件';

  @override
  String get storagePartitionDiagnosticLogsNote => '导出前强制脱敏，仅用于故障排查';

  @override
  String get storagePartitionTempAndExportCache => '临时与导出缓存';

  @override
  String get storagePartitionTempAndExportCacheNote => '含更新包、图标与预览临时文件';

  @override
  String get storagePartitionLocalPrefs => '本地偏好与服务器目录';

  @override
  String get storagePartitionLocalPrefsNote => '仅本地保存界面配置与目录索引，不进入诊断包';

  @override
  String get storageMetricServers => '已配置服务器';

  @override
  String get storageMetricHitRate => '命中率';

  @override
  String get storageMetricEntries => '缓存条目';

  @override
  String get storageMetricCoalesced => '并发合并';

  @override
  String get storageMetricEvictions => '淘汰次数';

  @override
  String get storageMetricPath => '存放位置';

  @override
  String get storageMetricFileCount => '文件数';

  @override
  String get storageMetricTotalSize => '占用空间';

  @override
  String get storageMetricRetention => '保留策略';

  @override
  String get storageMetricPrefKeys => '偏好键数';

  @override
  String storageMetricRetentionValue(int days, int files) {
    return '$days 天 / 最多 $files 个文件';
  }

  @override
  String get storageClearMemoryQueryCache => '清空内存查询缓存';

  @override
  String get storageMemoryQueryCacheCleared => '内存查询缓存已清空';

  @override
  String get storageClearDiagnosticLogs => '清空诊断日志';

  @override
  String get storageDiagnosticLogsCleared => '诊断日志已清空';

  @override
  String get storageClearTempCache => '清空临时与导出缓存';

  @override
  String get storageTempCacheCleared => '临时与导出缓存已清空';

  @override
  String get storageExportSanitizedBundle => '导出脱敏诊断包';

  @override
  String get diagnosticLatestErrorTitle => '最近错误编号';

  @override
  String get diagnosticNoRecentError => '当前会话暂无错误记录';

  @override
  String get diagnosticCopyErrorId => '复制错误编号';

  @override
  String get diagnosticBundlePreviewTitle => '脱敏诊断包预览';

  @override
  String get diagnosticBundlePreviewSubtitle => '查看导出前已脱敏的环境、错误编号、操作路径与日志尾部';

  @override
  String get diagnosticBundleExportTitle => '导出脱敏诊断包';

  @override
  String get diagnosticBundleExportSubtitle => '已自动剔除凭据、公网地址、本机用户名与无关应用设置';

  @override
  String get diagnosticBundlePrivacyBadge => '导出前强制脱敏，已剔除凭据与无关应用设置';

  @override
  String get apiTestCurrentConfigTitle => '当前 API 配置';

  @override
  String apiTestConfigName(String name) {
    return '名称：$name';
  }

  @override
  String apiTestConfigUrl(String url) {
    return '地址：$url';
  }

  @override
  String apiTestConfigKey(String key) {
    return '密钥：$key';
  }

  @override
  String get apiTestNoConfigHint => '暂无配置，请先添加 API 配置';

  @override
  String get apiTestRefreshConfig => '刷新配置';

  @override
  String get apiTestSectionTitle => 'API 测试';

  @override
  String get apiTestSelectEndpoint => '选择 API 端点';

  @override
  String get apiTestRunButton => '测试 API';

  @override
  String get apiTestResultTitle => '测试结果';

  @override
  String get apiTestDocsTitle => 'API 说明';

  @override
  String get apiTestDocsBody =>
      '1Panel v2 API 使用自定义 Token 进行身份验证，格式为：\n\nToken = hmac_sha256(API-Key, \"1panel:\" + UnixTimestamp)\n\n每次请求必须携带以下两个 Header：\n\n- 1Panel-Token: 自定义的 Token 值\n- 1Panel-Timestamp: 当前时间戳\n\n注意事项：\n- 确保服务器与客户端时间同步，否则会导致验证失败\n- 建议将可信任的 IP 或 IP 段加入白名单，避免频繁 Token 验证的开销';

  @override
  String apiTestLoadConfigFailed(String error) {
    return '加载配置失败：$error';
  }

  @override
  String get apiTestPleaseConfigure => '请先配置 API';

  @override
  String apiTestRequestSuccess(String statusCode, String data) {
    return '请求成功！\n\n状态码：$statusCode\n\n响应数据：\n$data';
  }

  @override
  String apiTestRequestFailed(String error) {
    return '请求失败！\n\n错误信息：$error';
  }

  @override
  String get commonErrorUnsupportedPanelFeature => '当前面板版本不支持该功能';

  @override
  String get commonErrorNoServerConfigured => '未配置服务器连接';
}
