using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;

namespace OnePanelNativeHost;

/// <summary>
/// WindowsBridge 扩展平台模块部分类：安全网关聚合状态、文件二级视图与传输任务、
/// 模型下载器、虚拟机、告警中心、运行环境、进程、主机资产、分组管理、
/// 宿主终端、应用锁与 MFA 入口、以及设置子视图（关于/法律/存储/反馈）。
/// </summary>
public static partial class WindowsBridge
{
    // ── 安全网关聚合状态 ────────────────────────────────────────────────────

    /// <summary>读取安全网关聚合状态（panelTlsEnabled、expiringCertificateCount、openRestyRunning、openRestyHttps、risks、recentSnapshots）。</summary>
    public static async Task<JsonElement?> GetSecurityGatewayStateAsync(int? websiteId = null)
    {
        var args = new Dictionary<string, object?>();
        if (websiteId.HasValue) args["websiteId"] = websiteId.Value;
        return await InvokeJsonAsync("getNativeSecurityGatewayState", args);
    }

    /// <summary>回滚最近一次安全网关配置快照。</summary>
    public static async Task<JsonElement?> RollbackSecurityGatewayAsync(int? websiteId = null)
    {
        var args = new Dictionary<string, object?>();
        if (websiteId.HasValue) args["websiteId"] = websiteId.Value;
        return await InvokeJsonAsync("rollbackNativeSecurityGateway", args);
    }

    // ── 文件二级视图与传输任务 ──────────────────────────────────────────────

    /// <summary>加载文件二级视图（route: /files/favorites | /files/mounts | /files/recycle | /files/recycle-status | /files/history | /files/share | /files/wget | /files/permission）。</summary>
    public static async Task<JsonElement?> GetFileSecondaryAsync(
        string route, int page = 1, string path = "/")
        => await InvokeJsonAsync("getHarmonyFileSecondary", new Dictionary<string, object?>
        {
            ["route"] = route,
            ["page"] = page,
            ["path"] = path,
        });

    /// <summary>执行文件二级视图操作。</summary>
    public static async Task<JsonElement?> OperateFileSecondaryAsync(
        Dictionary<string, object?> args)
        => await InvokeJsonAsync("operateHarmonyFileSecondary", args);

    /// <summary>读取上传下载传输任务列表。</summary>
    public static async Task<JsonElement?> GetFileTransfersAsync()
        => await InvokeJsonAsync("getHarmonyFileTransfers", new Dictionary<string, object?>());

    /// <summary>控制传输任务（action: pause|resume|cancel|delete|retry|open|clear）。</summary>
    public static async Task<JsonElement?> OperateFileTransferAsync(
        string action, string? id = null, bool upload = false)
    {
        var args = new Dictionary<string, object?> { ["action"] = action };
        if (id != null) args["id"] = id;
        if (upload) args["upload"] = true;
        return await InvokeJsonAsync("operateHarmonyFileTransfer", args);
    }

    // ── 模型下载器 ──────────────────────────────────────────────────────────

    public static async Task<JsonElement?> GetModelDownloaderFeaturedAsync(
        string? family = null, int page = 1, int pageSize = 50)
        => await InvokeJsonAsync("getModelDownloaderFeatured", new Dictionary<string, object?>
        {
            ["family"] = family ?? "",
            ["page"] = page,
            ["pageSize"] = pageSize,
        });

    public static async Task<JsonElement?> GetModelDownloaderSearchAsync(
        string source, string query, string sort = "trending", int page = 1, int pageSize = 50)
        => await InvokeJsonAsync("getModelDownloaderSearch", new Dictionary<string, object?>
        {
            ["source"] = source,
            ["query"] = query,
            ["sort"] = sort,
            ["page"] = page,
            ["pageSize"] = pageSize,
        });

    public static async Task<JsonElement?> GetModelDownloaderTasksAsync(string? status = null)
        => await InvokeJsonAsync("getModelDownloaderTasks",
            new Dictionary<string, object?> { ["status"] = status ?? "" });

    public static async Task<JsonElement?> GetModelDownloaderLocalAsync(string? info = null)
        => await InvokeJsonAsync("getModelDownloaderLocal",
            new Dictionary<string, object?> { ["info"] = info ?? "" });

    public static async Task<JsonElement?> GetModelDownloaderSettingsAsync()
        => await InvokeJsonAsync("getModelDownloaderSettings");

    public static async Task<bool> SyncModelDownloaderFeaturedAsync()
        => IsSuccess(await InvokeAsync("syncModelDownloaderFeatured", new Dictionary<string, object?>()));

    public static async Task<bool> SetModelDownloaderFeaturedSyncAsync(bool enabled)
        => IsSuccess(await InvokeAsync("setModelDownloaderFeaturedSync",
            new Dictionary<string, object?> { ["enabled"] = enabled }));

    public static async Task<string?> DownloadModelAsync(
        string repoID, string source, string downloadType = "all", string? revision = null)
        => ErrorTextOf(await InvokeJsonAsync("downloadModel", new Dictionary<string, object?>
        {
            ["repoID"] = repoID,
            ["source"] = source,
            ["downloadType"] = downloadType,
            ["revision"] = revision ?? "",
        }));

    public static async Task<bool> CancelModelTaskAsync(long id, bool withFile = false)
        => IsSuccess(await InvokeAsync("cancelModelTask",
            new Dictionary<string, object?> { ["id"] = id, ["withFile"] = withFile }));

    public static async Task<bool> RetryModelTaskAsync(long id)
        => IsSuccess(await InvokeAsync("retryModelTask",
            new Dictionary<string, object?> { ["id"] = id }));

    public static async Task<bool> RemoveModelTaskAsync(long id, bool withFile = false)
        => IsSuccess(await InvokeAsync("removeModelTask",
            new Dictionary<string, object?> { ["id"] = id, ["withFile"] = withFile }));

    public static async Task<bool> DeleteLocalModelAsync(
        string name, string? downloadType = null, bool withFile = true)
        => IsSuccess(await InvokeAsync("deleteLocalModel", new Dictionary<string, object?>
        {
            ["name"] = name,
            ["downloadType"] = downloadType ?? "",
            ["withFile"] = withFile,
        }));

    public static async Task<string?> UpdateModelDownloaderSettingsAsync(
        string modelDir, bool featuredSync,
        string? hfEndpoint, string? hfToken,
        string? modelScopeEndpoint, string? modelScopeToken)
        => ErrorTextOf(await InvokeJsonAsync("updateModelDownloaderSettings", new Dictionary<string, object?>
        {
            ["modelDir"] = modelDir,
            ["featuredSync"] = featuredSync,
            ["hfEndpoint"] = hfEndpoint ?? "",
            ["hfToken"] = hfToken ?? "",
            ["modelScopeEndpoint"] = modelScopeEndpoint ?? "",
            ["modelScopeToken"] = modelScopeToken ?? "",
        }));

    // ── 虚拟机 ──────────────────────────────────────────────────────────────

    public static async Task<JsonElement?> GetVmEnvironmentAsync()
        => await InvokeJsonAsync("getVmEnvironment");

    public static async Task<JsonElement?> GetVmsAsync(string? info = null)
        => await InvokeJsonAsync("getVms", new Dictionary<string, object?> { ["info"] = info ?? "" });

    public static async Task<JsonElement?> GetVmInfoAsync(string name, bool checkDisks = false)
        => await InvokeJsonAsync("getVmInfo", new Dictionary<string, object?>
        {
            ["name"] = name,
            ["checkDisks"] = checkDisks,
        });

    public static async Task<JsonElement?> GetVmSnapshotsAsync(string name)
        => await InvokeJsonAsync("getVmSnapshots", new Dictionary<string, object?> { ["name"] = name });

    public static async Task<JsonElement?> GetVmHealthAsync(string name)
        => await InvokeJsonAsync("getVmHealth", new Dictionary<string, object?> { ["name"] = name });

    public static async Task<JsonElement?> GetVmStatsAsync(string name)
        => await InvokeJsonAsync("getVmStats", new Dictionary<string, object?> { ["name"] = name });

    public static async Task<JsonElement?> GetVmIsosAsync()
        => await InvokeJsonAsync("getVmIsos");

    public static async Task<JsonElement?> GetVmTemplatesAsync()
        => await InvokeJsonAsync("getVmTemplates");

    public static async Task<JsonElement?> GetVmNetworksAsync()
        => await InvokeJsonAsync("getVmNetworks");

    public static async Task<JsonElement?> GetVmStoragesAsync()
        => await InvokeJsonAsync("getVmStorages");

    public static async Task<bool> EnableVmEnvironmentAsync()
    {
        var result = await InvokeAsync("enableVmEnvironment", new Dictionary<string, object?>());
        return IsSuccess(result);
    }

    public static async Task<bool> SyncVmsAsync()
    {
        var result = await InvokeAsync("syncVms", new Dictionary<string, object?>());
        return IsSuccess(result);
    }

    public static async Task<bool> OperateVmAsync(string name, string operate)
    {
        var result = await InvokeAsync("operateVm", new Dictionary<string, object?>
        {
            ["name"] = name,
            ["operate"] = operate,
        });
        return IsSuccess(result);
    }

    public static async Task<bool> CreateVmSnapshotAsync(string name, string snapshotName, string? description = null)
    {
        var result = await InvokeAsync("createVmSnapshot", new Dictionary<string, object?>
        {
            ["name"] = name,
            ["snapshotName"] = snapshotName,
            ["description"] = description ?? "",
        });
        return IsSuccess(result);
    }

    public static async Task<bool> RecoverVmSnapshotAsync(string name, string snapshotName)
    {
        var result = await InvokeAsync("recoverVmSnapshot", new Dictionary<string, object?>
        {
            ["name"] = name,
            ["snapshotName"] = snapshotName,
        });
        return IsSuccess(result);
    }

    public static async Task<bool> DeleteVmSnapshotAsync(string name, string snapshotName)
    {
        var result = await InvokeAsync("deleteVmSnapshot", new Dictionary<string, object?>
        {
            ["name"] = name,
            ["snapshotName"] = snapshotName,
        });
        return IsSuccess(result);
    }

    // ── 告警中心 ────────────────────────────────────────────────────────────

    public static async Task<JsonElement?> GetAlertRulesAsync(
        int page = 1, int pageSize = 50, string? type = null, string? status = null)
        => await InvokeJsonAsync("getAlertRules", new Dictionary<string, object?>
        {
            ["page"] = page,
            ["pageSize"] = pageSize,
            ["type"] = type ?? "",
            ["status"] = status ?? "",
        });

    public static async Task<JsonElement?> GetAlertLogsAsync(
        int page = 1, int pageSize = 50, string? status = null)
        => await InvokeJsonAsync("getAlertLogs", new Dictionary<string, object?>
        {
            ["page"] = page,
            ["pageSize"] = pageSize,
            ["status"] = status ?? "",
        });

    public static async Task<JsonElement?> GetAlertChannelsAsync()
        => await InvokeJsonAsync("getAlertChannels");

    public static async Task<JsonElement?> GetAlertOptionsAsync()
        => await InvokeJsonAsync("getAlertOptions");

    public static async Task<string?> CreateAlertRuleAsync(Dictionary<string, object?> args)
        => ErrorTextOf(await InvokeJsonAsync("createAlertRule", args));

    public static async Task<string?> UpdateAlertRuleAsync(Dictionary<string, object?> args)
        => ErrorTextOf(await InvokeJsonAsync("updateAlertRule", args));

    public static async Task<bool> DeleteAlertRuleAsync(long id)
        => IsSuccess(await InvokeAsync("deleteAlertRule", new Dictionary<string, object?> { ["id"] = id }));

    public static async Task<bool> ToggleAlertRuleAsync(long id, bool enable)
        => IsSuccess(await InvokeAsync("toggleAlertRule", new Dictionary<string, object?>
        {
            ["id"] = id,
            ["enable"] = enable,
        }));

    public static async Task<bool> CleanAlertLogsAsync()
        => IsSuccess(await InvokeAsync("cleanAlertLogs", new Dictionary<string, object?>()));

    public static async Task<string?> SaveAlertChannelAsync(Dictionary<string, object?> args)
        => ErrorTextOf(await InvokeJsonAsync("saveAlertChannel", args));

    public static async Task<bool> DeleteAlertChannelAsync(long id)
        => IsSuccess(await InvokeAsync("deleteAlertChannel", new Dictionary<string, object?> { ["id"] = id }));

    public static async Task<bool> ToggleAlertChannelAsync(long id, bool enable)
        => IsSuccess(await InvokeAsync("toggleAlertChannel", new Dictionary<string, object?>
        {
            ["id"] = id,
            ["enable"] = enable,
        }));

    public static async Task<JsonElement?> TestAlertChannelAsync(Dictionary<string, object?> args)
        => await InvokeJsonAsync("testAlertChannel", args);

    // ── 运行环境 ────────────────────────────────────────────────────────────

    public static async Task<JsonElement?> GetRuntimesAsync()
        => await InvokeJsonAsync("getRuntimes");

    public static async Task<bool> OperateRuntimeAsync(long id, string operation)
        => IsSuccess(await InvokeAsync("operateRuntime", new Dictionary<string, object?>
        {
            ["id"] = id,
            ["operation"] = operation,
        }));

    public static async Task<JsonElement?> SyncNativeRuntimesAsync()
        => await InvokeJsonAsync("syncNativeRuntimes", new Dictionary<string, object?>());

    public static async Task<JsonElement?> CheckNativeRuntimeDeleteAsync(long id)
        => await InvokeJsonAsync("checkNativeRuntimeDelete", new Dictionary<string, object?> { ["id"] = id });

    public static async Task<JsonElement?> DeleteNativeRuntimeAsync(long id)
        => await InvokeJsonAsync("deleteNativeRuntime", new Dictionary<string, object?> { ["id"] = id });

    public static async Task<JsonElement?> UpdateNativeRuntimeRemarkAsync(long id, string remark)
        => await InvokeJsonAsync("updateNativeRuntimeRemark", new Dictionary<string, object?>
        {
            ["id"] = id,
            ["remark"] = remark,
        });

    // ── 进程管理 ────────────────────────────────────────────────────────────

    public static async Task<JsonElement?> GetNativeProcessesAsync(
        long? pid = null, string? name = null, string? username = null)
        => await InvokeJsonAsync("getNativeProcesses", new Dictionary<string, object?>
        {
            ["pid"] = pid,
            ["name"] = name ?? "",
            ["username"] = username ?? "",
        });

    public static async Task<JsonElement?> GetNativeProcessDetailAsync(long pid)
        => await InvokeJsonAsync("getNativeProcessDetail", new Dictionary<string, object?> { ["pid"] = pid });

    public static async Task<JsonElement?> StopNativeProcessAsync(long pid)
        => await InvokeJsonAsync("stopNativeProcess", new Dictionary<string, object?> { ["pid"] = pid });

    // ── 主机资产 ────────────────────────────────────────────────────────────

    public static async Task<JsonElement?> GetNativeHostAssetsAsync(
        int page = 1, int pageSize = 50, long? groupID = null, string? info = null)
        => await InvokeJsonAsync("getNativeHostAssets", new Dictionary<string, object?>
        {
            ["page"] = page,
            ["pageSize"] = pageSize,
            ["groupID"] = groupID,
            ["info"] = info,
        });

    public static async Task<JsonElement?> SaveNativeHostAssetAsync(Dictionary<string, object?> args)
        => await InvokeJsonAsync("saveNativeHostAsset", args);

    public static async Task<JsonElement?> TestNativeHostAssetAsync(Dictionary<string, object?> args)
        => await InvokeJsonAsync("testNativeHostAsset", args);

    public static async Task<JsonElement?> DeleteNativeHostAssetsAsync(List<long> ids)
        => await InvokeJsonAsync("deleteNativeHostAssets", new Dictionary<string, object?> { ["ids"] = ids });

    public static async Task<JsonElement?> UpdateNativeHostGroupAsync(long id, long groupID)
        => await InvokeJsonAsync("updateNativeHostGroup", new Dictionary<string, object?>
        {
            ["id"] = id,
            ["groupID"] = groupID,
        });

    // ── 分组管理 ────────────────────────────────────────────────────────────

    public static async Task<JsonElement?> ListNativeGroupsAsync(string type, string scope = "core")
        => await InvokeJsonAsync("listNativeGroups", new Dictionary<string, object?>
        {
            ["type"] = type,
            ["scope"] = scope,
        });

    public static async Task<bool> SaveNativeGroupAsync(
        long? id, string type, string name, bool isDefault = false, string scope = "core")
        => IsSuccess(await InvokeAsync("saveNativeGroup", new Dictionary<string, object?>
        {
            ["id"] = id,
            ["type"] = type,
            ["name"] = name,
            ["isDefault"] = isDefault,
            ["scope"] = scope,
        }));

    public static async Task<bool> DeleteNativeGroupAsync(long id, string type, string scope = "core")
        => IsSuccess(await InvokeAsync("deleteNativeGroup", new Dictionary<string, object?>
        {
            ["id"] = id,
            ["type"] = type,
            ["scope"] = scope,
        }));

    // ── 宿主与 SSH 终端 ──────────────────────────────────────────────────────

    public static async Task<JsonElement?> OpenNativeHostTerminalAsync(long? hostId = null)
        => await InvokeJsonAsync("openNativeHostTerminal", hostId.HasValue
            ? new Dictionary<string, object?> { ["hostId"] = hostId.Value }
            : new Dictionary<string, object?>());

    public static async Task<JsonElement?> ReadNativeHostTerminalAsync(string sessionId)
        => await InvokeJsonAsync("readNativeHostTerminal",
            new Dictionary<string, object?> { ["sessionId"] = sessionId });

    public static async Task<JsonElement?> WriteNativeHostTerminalAsync(string sessionId, string data)
        => await InvokeJsonAsync("writeNativeHostTerminal",
            new Dictionary<string, object?> { ["sessionId"] = sessionId, ["data"] = data });

    public static async Task<JsonElement?> ResizeNativeHostTerminalAsync(string sessionId, int columns, int rows)
        => await InvokeJsonAsync("resizeNativeHostTerminal", new Dictionary<string, object?>
        {
            ["sessionId"] = sessionId,
            ["columns"] = columns,
            ["rows"] = rows,
        });

    public static async Task<JsonElement?> CloseNativeHostTerminalAsync(string sessionId)
        => await InvokeJsonAsync("closeNativeHostTerminal",
            new Dictionary<string, object?> { ["sessionId"] = sessionId });

    // ── 应用锁与面板安全入口（MFA） ──────────────────────────────────────────

    public static async Task<JsonElement?> GetAppLockAsync()
        => await InvokeJsonAsync("getHarmonyAppLock");

    public static async Task<JsonElement?> UpdateAppLockAsync(Dictionary<string, object?> args)
        => await InvokeJsonAsync("updateHarmonyAppLock", args);

    public static async Task<JsonElement?> GetPanelEntranceAsync()
        => await InvokeJsonAsync("getHarmonyPanelEntrance");

    public static async Task<JsonElement?> OpenPanelEntranceAsync(string serverUrl, string? securityEntrance)
        => await InvokeJsonAsync("openHarmonyPanelEntrance", new Dictionary<string, object?>
        {
            ["serverUrl"] = serverUrl,
            ["securityEntrance"] = securityEntrance,
        });

    // ── 设置子视图（关于、法律、许可、存储、反馈） ───────────────────────────

    public static async Task<JsonElement?> GetAboutInfoAsync()
        => await InvokeJsonAsync("getHarmonyAboutInfo");

    public static async Task<JsonElement?> OpenAboutLinkAsync(string id)
        => await InvokeJsonAsync("openHarmonyAboutLink", new Dictionary<string, object?> { ["id"] = id });

    public static async Task<JsonElement?> CopyAboutFieldAsync(string field)
        => await InvokeJsonAsync("copyHarmonyAboutField", new Dictionary<string, object?> { ["field"] = field });

    public static async Task<JsonElement?> GetLegalDocumentsAsync()
        => await InvokeJsonAsync("getHarmonyLegalDocuments");

    public static async Task<JsonElement?> OpenLegalDocumentAsync(string id)
        => await InvokeJsonAsync("openHarmonyLegalDocument", new Dictionary<string, object?> { ["id"] = id });

    public static async Task<JsonElement?> GetLicensePackagesAsync(bool refresh = false)
        => await InvokeJsonAsync("getHarmonyLicensePackages", new Dictionary<string, object?> { ["refresh"] = refresh });

    public static async Task<JsonElement?> GetPackageLicensesAsync(string packageName)
        => await InvokeJsonAsync("getHarmonyPackageLicenses", new Dictionary<string, object?> { ["package"] = packageName });

    public static async Task<JsonElement?> GetStorageSettingsAsync()
        => await InvokeJsonAsync("getHarmonyStorage");

    public static async Task<JsonElement?> UpdateStorageSettingsAsync(Dictionary<string, object?> args)
        => await InvokeJsonAsync("updateHarmonyStorage", args);

    public static async Task<JsonElement?> GetFeedbackInfoAsync()
        => await InvokeJsonAsync("getHarmonyFeedback");

    public static async Task<JsonElement?> GetLogPreviewAsync(string format)
        => await InvokeJsonAsync("getHarmonyLogPreview", new Dictionary<string, object?> { ["format"] = format });

    public static async Task<JsonElement?> UpdateLogLevelAsync(string level)
        => await InvokeJsonAsync("updateHarmonyLogLevel", new Dictionary<string, object?> { ["level"] = level });

    public static async Task<JsonElement?> CopyFeedbackTemplateAsync(string template)
        => await InvokeJsonAsync("copyHarmonyFeedbackTemplate", new Dictionary<string, object?> { ["template"] = template });

    public static async Task<JsonElement?> ExportLogsAsync(string format)
        => await InvokeJsonAsync("exportHarmonyLogs", new Dictionary<string, object?> { ["format"] = format });

    public static async Task<JsonElement?> ClearLogsAsync()
        => await InvokeJsonAsync("clearHarmonyLogs");

    // ── 1Panel v2.6.1 统一通道（32 方法） ───────────────────────────────────

    // 主机网络（7）

    public static async Task<JsonElement?> GetHostNetworkOverviewAsync()
        => await InvokeJsonAsync("getHostNetworkOverview");

    public static async Task<JsonElement?> AddHostNetworkAddressAsync(
        string iface, string address, string confirmation, string? previousAddress = null)
        => await InvokeJsonAsync("addHostNetworkAddress",
            BuildHostNetworkAddressChangeArgs(iface, address, confirmation, previousAddress));

    public static async Task<JsonElement?> DeleteHostNetworkAddressAsync(
        string iface, string address, string confirmation, string? previousAddress = null)
        => await InvokeJsonAsync("deleteHostNetworkAddress",
            BuildHostNetworkAddressChangeArgs(iface, address, confirmation, previousAddress));

    public static async Task<JsonElement?> AddHostNetworkRouteAsync(
        Dictionary<string, object?> route, string confirmation, Dictionary<string, object?>? previous = null)
        => await InvokeJsonAsync("addHostNetworkRoute",
            BuildHostNetworkRouteChangeArgs(route, confirmation, previous));

    public static async Task<JsonElement?> DeleteHostNetworkRouteAsync(
        Dictionary<string, object?> route, string confirmation, Dictionary<string, object?>? previous = null)
        => await InvokeJsonAsync("deleteHostNetworkRoute",
            BuildHostNetworkRouteChangeArgs(route, confirmation, previous));

    public static async Task<JsonElement?> CheckHostNetworkRouteAsync(Dictionary<string, object?> route)
        => await InvokeJsonAsync("checkHostNetworkRoute", route);

    public static async Task<JsonElement?> BatchCheckHostNetworkRoutesAsync(
        List<Dictionary<string, object?>> routes)
        => await InvokeJsonAsync("batchCheckHostNetworkRoutes",
            BuildBatchCheckHostNetworkRoutesArgs(routes));

    // PostgreSQL 用户与授权 + MySQL 密码检测（10）

    public static async Task<JsonElement?> GetPostgresqlUsersAsync(string database)
        => await InvokeJsonAsync("getPostgresqlUsers",
            new Dictionary<string, object?> { ["database"] = database });

    public static async Task<JsonElement?> CreatePostgresqlUserAsync(
        string database, string username, string password, string? description = null, bool superUser = false)
        => await InvokeJsonAsync("createPostgresqlUser", new Dictionary<string, object?>
        {
            ["database"] = database,
            ["username"] = username,
            ["password"] = password,
            ["description"] = description ?? "",
            ["superUser"] = superUser,
        });

    public static async Task<JsonElement?> UpdatePostgresqlUserAsync(
        string database, string username, string? description = null, bool superUser = false)
        => await InvokeJsonAsync("updatePostgresqlUser", new Dictionary<string, object?>
        {
            ["database"] = database,
            ["username"] = username,
            ["description"] = description ?? "",
            ["superUser"] = superUser,
        });

    public static async Task<JsonElement?> DeletePostgresqlUserAsync(string database, string username)
        => await InvokeJsonAsync("deletePostgresqlUser", new Dictionary<string, object?>
        {
            ["database"] = database,
            ["username"] = username,
        });

    public static async Task<JsonElement?> CheckPostgresqlUserPasswordAsync(string database, string username)
        => await InvokeJsonAsync("checkPostgresqlUserPassword", new Dictionary<string, object?>
        {
            ["database"] = database,
            ["username"] = username,
        });

    public static async Task<JsonElement?> UpdatePostgresqlUserPasswordAsync(
        string database, string username, string password)
        => await InvokeJsonAsync("updatePostgresqlUserPassword", new Dictionary<string, object?>
        {
            ["database"] = database,
            ["username"] = username,
            ["password"] = password,
        });

    public static async Task<JsonElement?> SavePostgresqlUserPasswordAsync(
        string database, string username, string password)
        => await InvokeJsonAsync("savePostgresqlUserPassword", new Dictionary<string, object?>
        {
            ["database"] = database,
            ["username"] = username,
            ["password"] = password,
        });

    public static async Task<JsonElement?> GrantPostgresqlUserAsync(
        string database, string name, string username)
        => await InvokeJsonAsync("grantPostgresqlUser", new Dictionary<string, object?>
        {
            ["database"] = database,
            ["name"] = name,
            ["username"] = username,
        });

    public static async Task<JsonElement?> RevokePostgresqlUserAsync(
        string database, string name, string username)
        => await InvokeJsonAsync("revokePostgresqlUser", new Dictionary<string, object?>
        {
            ["database"] = database,
            ["name"] = name,
            ["username"] = username,
        });

    public static async Task<JsonElement?> CheckMysqlUserPasswordAsync(
        string database, string username, string host, string newHost)
        => await InvokeJsonAsync("checkMysqlUserPassword", new Dictionary<string, object?>
        {
            ["database"] = database,
            ["username"] = username,
            ["host"] = host,
            ["newHost"] = newHost,
        });

    // 网站 DNS 记录 + 收藏/排序/批量切 PHP（8）

    public static async Task<JsonElement?> GetWebsiteDnsZonesAsync(int accountId)
        => await InvokeJsonAsync("getWebsiteDnsZones",
            new Dictionary<string, object?> { ["accountId"] = accountId });

    public static async Task<JsonElement?> GetWebsiteDnsRecordsAsync(
        int accountId, string zoneId, string zoneName)
        => await InvokeJsonAsync("getWebsiteDnsRecords", new Dictionary<string, object?>
        {
            ["accountId"] = accountId,
            ["zoneId"] = zoneId,
            ["zoneName"] = zoneName,
        });

    public static async Task<JsonElement?> CreateWebsiteDnsRecordAsync(
        int accountId, string zoneId, string zoneName, string? name, string type, string value,
        int? ttl = null, int? priority = null, bool proxied = false, string? remark = null)
        => await InvokeJsonAsync("createWebsiteDnsRecord",
            BuildDnsRecordOperateArgs(accountId, zoneId, zoneName, null, name, type, value, ttl, priority, proxied, remark));

    public static async Task<JsonElement?> UpdateWebsiteDnsRecordAsync(
        int accountId, string zoneId, string zoneName, string id, string? name, string type, string value,
        int? ttl = null, int? priority = null, bool proxied = false, string? remark = null)
        => await InvokeJsonAsync("updateWebsiteDnsRecord",
            BuildDnsRecordOperateArgs(accountId, zoneId, zoneName, id, name, type, value, ttl, priority, proxied, remark));

    public static async Task<JsonElement?> DeleteWebsiteDnsRecordAsync(
        int accountId, string zoneId, string zoneName, string id, string? name = null, string? type = null)
    {
        var args = new Dictionary<string, object?>
        {
            ["accountId"] = accountId,
            ["zoneId"] = zoneId,
            ["zoneName"] = zoneName,
            ["id"] = id,
        };
        if (!string.IsNullOrWhiteSpace(name)) args["name"] = name;
        if (!string.IsNullOrWhiteSpace(type)) args["type"] = type;
        return await InvokeJsonAsync("deleteWebsiteDnsRecord", args);
    }

    public static async Task<JsonElement?> ToggleWebsiteFavoriteAsync(int id, bool favorite)
        => await InvokeJsonAsync("toggleWebsiteFavorite", new Dictionary<string, object?>
        {
            ["id"] = id,
            ["favorite"] = favorite,
        });

    public static async Task<JsonElement?> UpdateWebsiteSortAsync(int[] ids)
        => await InvokeJsonAsync("updateWebsiteSort",
            new Dictionary<string, object?> { ["ids"] = ids });

    public static async Task<JsonElement?> BatchUpdateWebsitePhpVersionAsync(
        int[] ids, int runtimeId, bool createIndexFile = false)
        => await InvokeJsonAsync("batchUpdateWebsitePhpVersion", new Dictionary<string, object?>
        {
            ["ids"] = ids,
            ["runtimeID"] = runtimeId,
            ["createIndexFile"] = createIndexFile,
        });

    // AI / 主机 / 计划任务 / 应用 / 文件（7）

    public static async Task<JsonElement?> UpdateAiAccountModelsAsync(
        int accountId, List<Dictionary<string, object?>> models, string? verifyModel = null)
    {
        var args = new Dictionary<string, object?>
        {
            ["accountId"] = accountId,
            ["models"] = models,
        };
        if (!string.IsNullOrEmpty(verifyModel)) args["verifyModel"] = verifyModel;
        return await InvokeJsonAsync("updateAiAccountModels", args);
    }

    public static async Task<JsonElement?> UpdateOllamaModelDescriptionAsync(int id, string description)
        => await InvokeJsonAsync("updateOllamaModelDescription", new Dictionary<string, object?>
        {
            ["id"] = id,
            ["description"] = description,
        });

    public static async Task<JsonElement?> GetHostUsersAsync()
        => await InvokeJsonAsync("getHostUsers");

    public static async Task<JsonElement?> GetDiskPartitionDependenciesAsync()
        => await InvokeJsonAsync("getDiskPartitionDependencies");

    public static async Task<JsonElement?> GetCronjobCapabilitiesAsync()
        => await InvokeJsonAsync("getCronjobCapabilities");

    public static async Task<JsonElement?> SyncAppStoreAsync(string? taskId = null)
    {
        var args = new Dictionary<string, object?>();
        if (!string.IsNullOrWhiteSpace(taskId)) args["taskID"] = taskId;
        return await InvokeJsonAsync("syncAppStore", args);
    }

    public static async Task<JsonElement?> ResolveFileShareTargetAsync(string path)
        => await InvokeJsonAsync("resolveFileShareTarget",
            new Dictionary<string, object?> { ["path"] = path });

    // ── 透明存储、脱敏诊断、快捷命令保存、脚本删除、主机诊断、应用锁/MFA 与 API 探测 ──

    public static async Task<JsonElement?> GetStorageTransparencySummaryAsync()
        => await InvokeJsonAsync("getStorageTransparencySummary");

    public static async Task<JsonElement?> GetDiagnosticSummaryAsync()
        => await InvokeJsonAsync("getDiagnosticSummary");

    public static async Task<JsonElement?> PreviewSanitizedDiagnosticBundleAsync(
        int? maxLogLines = null, string format = "aiAgent")
        => await InvokeJsonAsync("previewSanitizedDiagnosticBundle",
            BuildDiagnosticBundleArgs(maxLogLines, format));

    public static async Task<JsonElement?> ExportSanitizedDiagnosticBundleAsync(
        int? maxLogLines = null, string format = "aiAgent")
        => await InvokeJsonAsync("exportSanitizedDiagnosticBundle",
            BuildDiagnosticBundleArgs(maxLogLines, format));

    public static async Task<JsonElement?> ClearMemoryQueryCacheAsync(bool resetStats = false)
        => await InvokeJsonAsync("clearMemoryQueryCache",
            new Dictionary<string, object?> { ["resetStats"] = resetStats });

    public static async Task<JsonElement?> ClearDiagnosticLogsAsync(bool clearMemoryRing = true)
        => await InvokeJsonAsync("clearDiagnosticLogs",
            new Dictionary<string, object?> { ["clearMemoryRing"] = clearMemoryRing });

    public static async Task<JsonElement?> ClearTempCacheAsync()
        => await InvokeJsonAsync("clearTempCache");

    public static async Task<JsonElement?> SaveCommandAsync(
        long? id, string name, string command, long groupID = 0, string type = "command")
        => await InvokeJsonAsync("saveCommand",
            BuildSaveCommandArgs(id, name, command, groupID, type));

    public static async Task<JsonElement?> DeleteScriptAsync(
        long? id = null, IReadOnlyList<long>? ids = null)
        => await InvokeJsonAsync("deleteScript",
            BuildDeleteScriptArgs(id, ids));

    public static async Task<JsonElement?> GetHostDiagnosticsAsync(bool includeGoroutines = false)
        => await InvokeJsonAsync("getHostDiagnostics",
            new Dictionary<string, object?> { ["includeGoroutines"] = includeGoroutines });

    public static async Task<JsonElement?> GetAppLockStateAsync()
        => await InvokeJsonAsync("getAppLockState");

    public static async Task<JsonElement?> UpdateAppLockSettingsAsync(
        Dictionary<string, object?> args)
        => await InvokeJsonAsync("updateAppLockSettings", args);

    public static async Task<JsonElement?> GetMfaStatusAsync(string? serverId = null)
    {
        var args = new Dictionary<string, object?>();
        if (!string.IsNullOrWhiteSpace(serverId))
        {
            args["serverId"] = serverId.Trim();
        }
        return await InvokeJsonAsync("getMfaStatus", args);
    }

    public static async Task<JsonElement?> ProbePanelApiAsync(
        string? serverId = null, string? url = null, string? apiKey = null,
        string? panelType = null, bool? allowInsecureTls = null)
        => await InvokeJsonAsync("probePanelApi",
            BuildProbePanelApiArgs(serverId, url, apiKey, panelType, allowInsecureTls));

    internal static Dictionary<string, object?> BuildDiagnosticBundleArgs(
        int? maxLogLines = null, string format = "aiAgent")
    {
        var args = new Dictionary<string, object?>
        {
            ["format"] = string.IsNullOrWhiteSpace(format) ? "aiAgent" : format.Trim(),
        };
        if (maxLogLines.HasValue && maxLogLines.Value > 0)
        {
            args["maxLogLines"] = maxLogLines.Value;
        }
        return args;
    }

    internal static Dictionary<string, object?> BuildSaveCommandArgs(
        long? id, string name, string command, long groupID = 0, string type = "command")
    {
        var args = new Dictionary<string, object?>
        {
            ["name"] = name,
            ["command"] = command,
            ["groupID"] = groupID,
            ["type"] = string.IsNullOrWhiteSpace(type) ? "command" : type.Trim(),
        };
        if (id.HasValue && id.Value > 0)
        {
            args["id"] = id.Value;
        }
        return args;
    }

    internal static Dictionary<string, object?> BuildDeleteScriptArgs(
        long? id = null, IReadOnlyList<long>? ids = null)
    {
        var args = new Dictionary<string, object?>();
        if (id.HasValue && id.Value > 0)
        {
            args["id"] = id.Value;
        }
        if (ids != null && ids.Count > 0)
        {
            var validIds = new List<long>();
            foreach (var item in ids)
            {
                if (item > 0 && !validIds.Contains(item))
                {
                    validIds.Add(item);
                }
            }
            if (validIds.Count > 0)
            {
                args["ids"] = validIds;
            }
        }
        return args;
    }

    internal static Dictionary<string, object?> BuildProbePanelApiArgs(
        string? serverId = null, string? url = null, string? apiKey = null,
        string? panelType = null, bool? allowInsecureTls = null)
    {
        var args = new Dictionary<string, object?>();
        if (!string.IsNullOrWhiteSpace(serverId)) args["serverId"] = serverId.Trim();
        if (!string.IsNullOrWhiteSpace(url)) args["url"] = url.Trim();
        if (!string.IsNullOrWhiteSpace(apiKey)) args["apiKey"] = apiKey.Trim();
        if (!string.IsNullOrWhiteSpace(panelType)) args["panelType"] = panelType.Trim();
        if (allowInsecureTls.HasValue) args["allowInsecureTls"] = allowInsecureTls.Value;
        return args;
    }

    // ── v2.6.1 载荷构造器（供测试直测键名与类型） ───────────────────────────

    internal static Dictionary<string, object?> BuildHostNetworkAddressChangeArgs(
        string iface, string address, string confirmation, string? previousAddress = null)
    {
        var args = new Dictionary<string, object?>
        {
            ["interface"] = iface,
            ["address"] = address,
            ["confirmation"] = confirmation,
        };
        if (!string.IsNullOrWhiteSpace(previousAddress))
        {
            args["previousAddress"] = previousAddress;
        }
        return args;
    }

    internal static Dictionary<string, object?> BuildHostNetworkRouteChangeArgs(
        Dictionary<string, object?> route, string confirmation, Dictionary<string, object?>? previous = null)
    {
        var args = new Dictionary<string, object?>
        {
            ["route"] = route,
            ["confirmation"] = confirmation,
        };
        if (previous != null) args["previous"] = previous;
        return args;
    }

    internal static Dictionary<string, object?> BuildBatchCheckHostNetworkRoutesArgs(
        List<Dictionary<string, object?>> routes)
        => new() { ["routes"] = routes };

    internal static Dictionary<string, object?> BuildDnsRecordOperateArgs(
        int accountId, string zoneId, string zoneName, string? id, string? name,
        string type, string value, int? ttl = null, int? priority = null,
        bool proxied = false, string? remark = null)
    {
        var args = new Dictionary<string, object?>
        {
            ["accountId"] = accountId,
            ["zoneId"] = zoneId,
            ["zoneName"] = zoneName,
            ["type"] = type,
            ["value"] = value,
            ["proxied"] = proxied,
        };
        if (!string.IsNullOrWhiteSpace(id)) args["id"] = id;
        if (name != null) args["name"] = name;
        if (ttl.HasValue) args["ttl"] = ttl.Value;
        if (priority.HasValue) args["priority"] = priority.Value;
        if (remark != null) args["remark"] = remark;
        return args;
    }

    internal static Dictionary<string, object?> BuildHostNetworkRoutePayload(
        string destination, string family = "IPv4", string? gateway = null,
        string? iface = null, int metric = 0, int table = 0,
        string protocol = "", string scope = "")
    {
        var route = new Dictionary<string, object?>
        {
            ["destination"] = destination,
            ["family"] = family,
            ["metric"] = metric,
        };
        if (!string.IsNullOrWhiteSpace(gateway)) route["gateway"] = gateway;
        if (!string.IsNullOrWhiteSpace(iface)) route["interface"] = iface;
        if (table > 0) route["table"] = table;
        if (!string.IsNullOrWhiteSpace(protocol)) route["protocol"] = protocol;
        if (!string.IsNullOrWhiteSpace(scope)) route["scope"] = scope;
        return route;
    }

    // ── v2.6.1 DTO 与解析器 ────────────────────────────────────────────────

    internal static HostNetworkOverviewDto ParseHostNetworkOverview(JsonElement root)
    {
        var persistence = new HostNetworkPersistenceDto();
        if (root.ValueKind == JsonValueKind.Object &&
            root.TryGetProperty("persistence", out var p) &&
            p.ValueKind == JsonValueKind.Object)
        {
            persistence = new HostNetworkPersistenceDto
            {
                Supported = ReadBool(p, "supported"),
                Os = ReadString(p, "os"),
                Reason = ReadString(p, "reason"),
            };
        }

        var interfaces = new List<HostNetworkInterfaceDto>();
        if (root.ValueKind == JsonValueKind.Object &&
            root.TryGetProperty("interfaces", out var ifaces) &&
            ifaces.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in ifaces.EnumerateArray())
            {
                if (item.ValueKind != JsonValueKind.Object) continue;
                var flags = ReadStringList(item, "flags");
                var addresses = new List<HostNetworkAddressDto>();
                if (item.TryGetProperty("addresses", out var addrs) && addrs.ValueKind == JsonValueKind.Array)
                {
                    foreach (var addr in addrs.EnumerateArray())
                    {
                        if (addr.ValueKind != JsonValueKind.Object) continue;
                        addresses.Add(new HostNetworkAddressDto
                        {
                            Editable = ReadBool(addr, "editable"),
                            Reason = ReadString(addr, "reason"),
                            Address = ReadString(addr, "address"),
                            Family = ReadString(addr, "family", "IPv4"),
                            Scope = ReadString(addr, "scope"),
                            Managed = ReadBool(addr, "managed"),
                            Applied = ReadBool(addr, "applied"),
                        });
                    }
                }
                interfaces.Add(new HostNetworkInterfaceDto
                {
                    Backend = ReadString(item, "backend"),
                    Reason = ReadString(item, "reason"),
                    Index = ReadInt(item, "index"),
                    Name = ReadString(item, "name"),
                    State = ReadString(item, "state"),
                    LinkState = ReadString(item, "linkState"),
                    Mac = ReadString(item, "mac"),
                    Mtu = ReadInt(item, "mtu"),
                    Flags = flags,
                    Addresses = addresses,
                });
            }
        }

        var routes = new List<HostNetworkRouteDto>();
        if (root.ValueKind == JsonValueKind.Object &&
            root.TryGetProperty("routes", out var routeArray) &&
            routeArray.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in routeArray.EnumerateArray())
            {
                if (item.ValueKind != JsonValueKind.Object) continue;
                var nextHops = new List<HostNetworkNextHopDto>();
                if (item.TryGetProperty("nextHops", out var hops) && hops.ValueKind == JsonValueKind.Array)
                {
                    foreach (var hop in hops.EnumerateArray())
                    {
                        if (hop.ValueKind != JsonValueKind.Object) continue;
                        nextHops.Add(new HostNetworkNextHopDto
                        {
                            Gateway = ReadString(hop, "gateway"),
                            Interface = ReadString(hop, "interface"),
                            Weight = ReadInt(hop, "weight"),
                        });
                    }
                }
                routes.Add(new HostNetworkRouteDto
                {
                    Editable = ReadBool(item, "editable"),
                    Reason = ReadString(item, "reason"),
                    Source = ReadString(item, "source"),
                    Destination = ReadString(item, "destination"),
                    Gateway = ReadNullableString(item, "gateway"),
                    Interface = ReadNullableString(item, "interface"),
                    Metric = ReadInt(item, "metric"),
                    Table = ReadInt(item, "table"),
                    Protocol = ReadString(item, "protocol"),
                    Scope = ReadString(item, "scope"),
                    Family = ReadString(item, "family", "IPv4"),
                    ReadOnly = ReadBool(item, "readOnly"),
                    NextHops = nextHops,
                    Managed = ReadBool(item, "managed"),
                    Applied = ReadBool(item, "applied"),
                });
            }
        }

        return new HostNetworkOverviewDto
        {
            Persistence = persistence,
            Interfaces = interfaces,
            Routes = routes,
        };
    }

    internal static HostNetworkRouteCheckDto ParseHostNetworkRouteCheck(JsonElement item)
        => new()
        {
            Reachable = ReadBool(item, "reachable"),
            Message = ReadString(item, "message"),
            Skipped = ReadBool(item, "skipped"),
            Failed = ReadBool(item, "failed"),
        };

    internal static List<HostNetworkRouteCheckDto> ParseHostNetworkBatchRouteChecks(JsonElement root)
    {
        var result = new List<HostNetworkRouteCheckDto>();
        if (root.ValueKind == JsonValueKind.Object &&
            root.TryGetProperty("items", out var items) &&
            items.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in items.EnumerateArray())
            {
                if (item.ValueKind == JsonValueKind.Object)
                {
                    result.Add(ParseHostNetworkRouteCheck(item));
                }
            }
        }
        return result;
    }

    internal static List<PostgresqlUserDto> ParsePostgresqlUsers(JsonElement root)
    {
        var result = new List<PostgresqlUserDto>();
        if (root.ValueKind != JsonValueKind.Array) return result;
        foreach (var item in root.EnumerateArray())
        {
            if (item.ValueKind != JsonValueKind.Object) continue;
            result.Add(new PostgresqlUserDto
            {
                Username = ReadString(item, "username"),
                Password = ReadString(item, "password"),
                Description = ReadString(item, "description"),
                SuperUser = ReadBool(item, "superUser"),
                Protected = ReadBool(item, "protected"),
                Databases = ReadStringList(item, "databases"),
            });
        }
        return result;
    }

    internal static List<string> ParseCheckPasswordUsers(JsonElement root)
        => root.ValueKind == JsonValueKind.Object ? ReadStringList(root, "users") : new List<string>();

    internal static List<DnsZoneDto> ParseDnsZones(JsonElement root)
    {
        var result = new List<DnsZoneDto>();
        if (root.ValueKind != JsonValueKind.Array) return result;
        foreach (var item in root.EnumerateArray())
        {
            if (item.ValueKind != JsonValueKind.Object) continue;
            result.Add(new DnsZoneDto
            {
                Id = ReadString(item, "id"),
                Name = ReadString(item, "name"),
                CommentLimit = ReadNullableInt(item, "commentLimit"),
            });
        }
        return result;
    }

    internal static List<DnsRecordDto> ParseDnsRecords(JsonElement root)
    {
        var result = new List<DnsRecordDto>();
        if (root.ValueKind != JsonValueKind.Array) return result;
        foreach (var item in root.EnumerateArray())
        {
            if (item.ValueKind != JsonValueKind.Object) continue;
            result.Add(new DnsRecordDto
            {
                Id = ReadString(item, "id"),
                Name = ReadString(item, "name"),
                Type = ReadString(item, "type"),
                Value = ReadString(item, "value"),
                Ttl = ReadNullableInt(item, "ttl"),
                Priority = ReadNullableInt(item, "priority"),
                Proxied = ReadBool(item, "proxied"),
                Remark = ReadString(item, "remark"),
                Line = ReadNullableString(item, "line"),
                Status = ReadNullableString(item, "status"),
                Alias = ReadNullableString(item, "alias"),
                SetIdentifier = ReadNullableString(item, "setIdentifier"),
                ReadOnly = ReadBool(item, "readOnly"),
                DeleteProtected = ReadBool(item, "deleteProtected"),
            });
        }
        return result;
    }

    internal static List<WebsiteBatchPhpResultDto> ParseWebsiteBatchPhpResults(JsonElement root)
    {
        var result = new List<WebsiteBatchPhpResultDto>();
        if (root.ValueKind == JsonValueKind.Object &&
            root.TryGetProperty("results", out var arr) &&
            arr.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in arr.EnumerateArray())
            {
                if (item.ValueKind != JsonValueKind.Object) continue;
                result.Add(new WebsiteBatchPhpResultDto
                {
                    Id = ReadInt(item, "id"),
                    Domain = ReadString(item, "domain"),
                    Status = ReadString(item, "status"),
                    Message = ReadString(item, "message"),
                });
            }
        }
        return result;
    }

    internal static List<string> ParseHostUsers(JsonElement root)
    {
        var list = new List<string>();
        if (root.ValueKind != JsonValueKind.Array) return list;
        foreach (var item in root.EnumerateArray())
        {
            if (item.ValueKind == JsonValueKind.String)
            {
                var value = item.GetString();
                if (!string.IsNullOrEmpty(value)) list.Add(value);
            }
        }
        return list;
    }

    internal static DiskPartitionDependenciesDto ParseDiskPartitionDependencies(JsonElement root)
        => new()
        {
            Installed = root.ValueKind == JsonValueKind.Object && ReadBool(root, "installed"),
        };

    internal static CronjobCapabilitiesDto ParseCronjobCapabilities(JsonElement root)
        => new()
        {
            WebsiteSelectionVersion = root.ValueKind == JsonValueKind.Object
                ? ReadInt(root, "websiteSelectionVersion", 1)
                : 1,
        };

    internal static string? ParseResolvedFileShareTarget(JsonElement root)
        => IsSuccess(root) && root.ValueKind == JsonValueKind.Object
            ? ReadString(root, "targetPath")
            : null;

    // ── 透明存储与诊断 DTO 解析器 ───────────────────────────────────────────

    internal static StorageTransparencySummaryDto ParseStorageTransparencySummary(JsonElement root)
    {
        var result = new StorageTransparencySummaryDto();
        if (root.ValueKind != JsonValueKind.Object) return result;

        result.TotalBytes = ReadLong(root, "totalBytes");
        result.IsWeb = ReadBool(root, "isWeb");
        result.GeneratedAt = ReadString(root, "generatedAt");

        if (root.TryGetProperty("partitions", out var arr) && arr.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in arr.EnumerateArray())
            {
                if (item.ValueKind != JsonValueKind.Object) continue;
                var details = new Dictionary<string, string>();
                var includes = new List<string>();
                if (item.TryGetProperty("details", out var detailsObj) && detailsObj.ValueKind == JsonValueKind.Object)
                {
                    foreach (var prop in detailsObj.EnumerateObject())
                    {
                        if (prop.Name == "includes" && prop.Value.ValueKind == JsonValueKind.Array)
                        {
                            foreach (var inc in prop.Value.EnumerateArray())
                            {
                                if (inc.ValueKind == JsonValueKind.String && inc.GetString() is { } s)
                                {
                                    includes.Add(s);
                                }
                            }
                            details[prop.Name] = string.Join(", ", includes);
                        }
                        else
                        {
                            details[prop.Name] = prop.Value.ValueKind switch
                            {
                                JsonValueKind.String => prop.Value.GetString() ?? "",
                                JsonValueKind.True => "true",
                                JsonValueKind.False => "false",
                                JsonValueKind.Null => "",
                                _ => prop.Value.GetRawText(),
                            };
                        }
                    }
                }

                result.Partitions.Add(new StoragePartitionDto
                {
                    Id = ReadString(item, "id"),
                    Path = ReadString(item, "path"),
                    FileCount = ReadInt(item, "fileCount"),
                    TotalBytes = ReadLong(item, "totalBytes"),
                    Clearable = ReadBool(item, "clearable"),
                    Exportable = ReadBool(item, "exportable"),
                    Encrypted = ReadBool(item, "encrypted"),
                    IncludedInDiagnosticBundle = ReadBool(item, "includedInDiagnosticBundle"),
                    Details = details,
                    Includes = includes,
                });
            }
        }
        return result;
    }

    internal static DiagnosticSummaryDto ParseDiagnosticSummary(JsonElement root)
    {
        var result = new DiagnosticSummaryDto();
        if (root.ValueKind != JsonValueKind.Object) return result;

        result.LatestErrorId = ReadNullableString(root, "latestErrorId");
        result.ErrorCount = ReadInt(root, "errorCount");
        result.BreadcrumbCount = ReadInt(root, "breadcrumbCount");
        result.MaxErrors = ReadInt(root, "maxErrors");
        result.MaxBreadcrumbs = ReadInt(root, "maxBreadcrumbs");
        result.LogLevel = ReadString(root, "logLevel");
        result.LevelLocked = ReadBool(root, "levelLocked");

        if (root.TryGetProperty("errors", out var errs) && errs.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in errs.EnumerateArray())
            {
                if (item.ValueKind != JsonValueKind.Object) continue;
                result.Errors.Add(new DiagnosticErrorRecordDto
                {
                    Id = ReadString(item, "id"),
                    Timestamp = ReadString(item, "timestamp"),
                    PackageName = ReadString(item, "packageName"),
                    Summary = ReadString(item, "summary"),
                    StackFrames = ReadStringList(item, "stackFrames"),
                });
            }
        }

        if (root.TryGetProperty("breadcrumbs", out var crumbs) && crumbs.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in crumbs.EnumerateArray())
            {
                if (item.ValueKind != JsonValueKind.Object) continue;
                result.Breadcrumbs.Add(new DiagnosticBreadcrumbDto
                {
                    Timestamp = ReadString(item, "timestamp"),
                    Category = ReadString(item, "category"),
                    Action = ReadString(item, "action"),
                    Detail = ReadNullableString(item, "detail"),
                });
            }
        }
        return result;
    }

    internal static DiagnosticBundlePreviewDto ParseDiagnosticBundlePreview(JsonElement root)
    {
        if (root.ValueKind != JsonValueKind.Object) return new DiagnosticBundlePreviewDto();
        return new DiagnosticBundlePreviewDto
        {
            Text = ReadString(root, "text"),
            LatestErrorId = ReadNullableString(root, "latestErrorId"),
            PrivacyNotice = ReadString(root, "privacyNotice"),
            GeneratedAt = ReadString(root, "generatedAt"),
        };
    }

    internal static DiagnosticBundleExportDto ParseDiagnosticBundleExport(JsonElement root)
    {
        if (root.ValueKind != JsonValueKind.Object) return new DiagnosticBundleExportDto();
        return new DiagnosticBundleExportDto
        {
            Success = ReadBool(root, "success"),
            WasCancelled = ReadBool(root, "wasCancelled"),
            PrivateFallbackUsed = ReadBool(root, "privateFallbackUsed"),
            DisplayName = ReadNullableString(root, "displayName"),
            FilePath = ReadNullableString(root, "filePath"),
            ErrorMessage = ReadNullableString(root, "errorMessage"),
            LatestErrorId = ReadNullableString(root, "latestErrorId"),
        };
    }

    internal static ClearMemoryQueryCacheResultDto ParseClearMemoryQueryCacheResult(JsonElement root)
    {
        var result = new ClearMemoryQueryCacheResultDto();
        if (root.ValueKind != JsonValueKind.Object) return result;
        result.Success = ReadBool(root, "success");
        if (root.TryGetProperty("stats", out var stats) && stats.ValueKind == JsonValueKind.Object)
        {
            result.Hits = ReadLong(stats, "hits");
            result.Misses = ReadLong(stats, "misses");
            result.Coalesced = ReadLong(stats, "coalesced");
            result.Entries = ReadInt(stats, "entries");
            result.HitRate = ReadDouble(stats, "hitRate");
        }
        return result;
    }

    internal static ClearTempCacheResultDto ParseClearTempCacheResult(JsonElement root)
    {
        if (root.ValueKind != JsonValueKind.Object) return new ClearTempCacheResultDto();
        return new ClearTempCacheResultDto
        {
            Success = ReadBool(root, "success"),
            ClearedBytes = ReadLong(root, "clearedBytes"),
        };
    }

    internal static HostDiagnosticsDto ParseHostDiagnostics(JsonElement root)
    {
        var result = new HostDiagnosticsDto();
        if (root.ValueKind != JsonValueKind.Object) return result;
        result.Success = ReadBool(root, "success");
        result.Error = ReadNullableString(root, "error");
        result.Goroutines = ReadNullableString(root, "goroutines");

        if (root.TryGetProperty("summary", out var summary))
        {
            if (summary.ValueKind == JsonValueKind.String)
            {
                result.SummaryText = summary.GetString() ?? "";
            }
            else if (summary.ValueKind == JsonValueKind.Object)
            {
                foreach (var prop in summary.EnumerateObject())
                {
                    result.SummaryFields[prop.Name] = prop.Value.ValueKind switch
                    {
                        JsonValueKind.String => prop.Value.GetString() ?? "",
                        JsonValueKind.True => "true",
                        JsonValueKind.False => "false",
                        JsonValueKind.Null => "—",
                        _ => prop.Value.GetRawText(),
                    };
                }
            }
            else if (summary.ValueKind != JsonValueKind.Null && summary.ValueKind != JsonValueKind.Undefined)
            {
                result.SummaryText = summary.GetRawText();
            }
        }
        return result;
    }

    internal static AppLockStateDto ParseAppLockState(JsonElement root)
    {
        if (root.ValueKind != JsonValueKind.Object) return new AppLockStateDto();
        return new AppLockStateDto
        {
            Enabled = ReadBool(root, "enabled"),
            LockOnAppOpen = ReadBool(root, "lockOnAppOpen"),
            LockOnProtectedModule = ReadBool(root, "lockOnProtectedModule"),
            RelockAfterMinutes = ReadInt(root, "relockAfterMinutes"),
            ProtectedModuleIds = ReadStringList(root, "protectedModuleIds"),
            Supported = ReadBool(root, "supported"),
            Reason = ReadNullableString(root, "reason"),
            Unlocked = ReadBool(root, "unlocked"),
        };
    }

    internal static AppLockUpdateResultDto ParseAppLockUpdateResult(JsonElement root)
    {
        var result = new AppLockUpdateResultDto();
        if (root.ValueKind != JsonValueKind.Object) return result;
        result.Success = ReadBool(root, "success");
        result.Error = ReadNullableString(root, "error");
        if (root.TryGetProperty("state", out var stateEl) && stateEl.ValueKind == JsonValueKind.Object)
        {
            result.State = ParseAppLockState(stateEl);
        }
        return result;
    }

    internal static MfaStatusDto ParseMfaStatus(JsonElement root)
    {
        if (root.ValueKind != JsonValueKind.Object) return new MfaStatusDto();
        return new MfaStatusDto
        {
            Success = ReadBool(root, "success"),
            ServerId = ReadString(root, "serverId"),
            RequiresSessionLogin = ReadBool(root, "requiresSessionLogin"),
            MfaEnabled = ReadNullableBool(root, "mfaEnabled"),
            MfaInterval = ReadNullableInt(root, "mfaInterval"),
            UserName = ReadNullableString(root, "userName"),
            Error = ReadNullableString(root, "error"),
        };
    }

    internal static PanelApiProbeResultDto ParsePanelApiProbeResult(JsonElement root)
    {
        if (root.ValueKind != JsonValueKind.Object) return new PanelApiProbeResultDto();
        return new PanelApiProbeResultDto
        {
            Success = ReadBool(root, "success"),
            Error = ReadNullableString(root, "error"),
            OperatingSystem = ReadNullableString(root, "operatingSystem"),
            ResponseTimeMs = ReadNullableInt(root, "responseTimeMs"),
        };
    }

    internal static string FormatByteSize(long bytes)
    {
        if (bytes < 0) bytes = 0;
        if (bytes < 1024) return $"{bytes} B";
        if (bytes < 1024 * 1024) return $"{bytes / 1024.0:F1} KB";
        if (bytes < 1024L * 1024L * 1024L) return $"{bytes / (1024.0 * 1024.0):F2} MB";
        return $"{bytes / (1024.0 * 1024.0 * 1024.0):F2} GB";
    }

    private static string ReadString(JsonElement obj, string key, string fallback = "")
        => obj.TryGetProperty(key, out var prop) && prop.ValueKind == JsonValueKind.String
            ? prop.GetString() ?? fallback
            : fallback;

    private static string? ReadNullableString(JsonElement obj, string key)
        => obj.TryGetProperty(key, out var prop) && prop.ValueKind == JsonValueKind.String
            ? prop.GetString()
            : null;

    private static bool ReadBool(JsonElement obj, string key)
        => obj.TryGetProperty(key, out var prop) && prop.ValueKind == JsonValueKind.True;

    private static bool? ReadNullableBool(JsonElement obj, string key)
    {
        if (!obj.TryGetProperty(key, out var prop)) return null;
        if (prop.ValueKind == JsonValueKind.True) return true;
        if (prop.ValueKind == JsonValueKind.False) return false;
        return null;
    }

    private static long ReadLong(JsonElement obj, string key, long fallback = 0)
    {
        if (!obj.TryGetProperty(key, out var prop)) return fallback;
        if (prop.ValueKind == JsonValueKind.Number && prop.TryGetInt64(out var n)) return n;
        if (prop.ValueKind == JsonValueKind.Number && prop.TryGetDouble(out var d)) return (long)d;
        if (prop.ValueKind == JsonValueKind.String && long.TryParse(prop.GetString(), out var parsed)) return parsed;
        return fallback;
    }

    private static double ReadDouble(JsonElement obj, string key, double fallback = 0)
    {
        if (!obj.TryGetProperty(key, out var prop)) return fallback;
        if (prop.ValueKind == JsonValueKind.Number && prop.TryGetDouble(out var d)) return d;
        if (prop.ValueKind == JsonValueKind.String && double.TryParse(prop.GetString(), System.Globalization.CultureInfo.InvariantCulture, out var parsed)) return parsed;
        return fallback;
    }

    private static int ReadInt(JsonElement obj, string key, int fallback = 0)
    {
        if (!obj.TryGetProperty(key, out var prop)) return fallback;
        if (prop.ValueKind == JsonValueKind.Number && prop.TryGetInt32(out var n)) return n;
        if (prop.ValueKind == JsonValueKind.String && int.TryParse(prop.GetString(), out var parsed)) return parsed;
        return fallback;
    }

    private static int? ReadNullableInt(JsonElement obj, string key)
    {
        if (!obj.TryGetProperty(key, out var prop)) return null;
        if (prop.ValueKind == JsonValueKind.Number && prop.TryGetInt32(out var n)) return n;
        if (prop.ValueKind == JsonValueKind.String && int.TryParse(prop.GetString(), out var parsed)) return parsed;
        return null;
    }

    private static List<string> ReadStringList(JsonElement obj, string key)
    {
        var list = new List<string>();
        if (obj.TryGetProperty(key, out var prop) && prop.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in prop.EnumerateArray())
            {
                if (item.ValueKind == JsonValueKind.String)
                {
                    var text = item.GetString();
                    if (text != null) list.Add(text);
                }
            }
        }
        return list;
    }
}

internal sealed class HostNetworkPersistenceDto
{
    public bool Supported { get; set; }
    public string Os { get; set; } = "";
    public string Reason { get; set; } = "";
}

internal sealed class HostNetworkAddressDto
{
    public bool Editable { get; set; }
    public string Reason { get; set; } = "";
    public string Address { get; set; } = "";
    public string Family { get; set; } = "IPv4";
    public string Scope { get; set; } = "";
    public bool Managed { get; set; }
    public bool Applied { get; set; }
}

internal sealed class HostNetworkInterfaceDto
{
    public string Backend { get; set; } = "";
    public string Reason { get; set; } = "";
    public int Index { get; set; }
    public string Name { get; set; } = "";
    public string State { get; set; } = "";
    public string LinkState { get; set; } = "";
    public string Mac { get; set; } = "";
    public int Mtu { get; set; }
    public List<string> Flags { get; set; } = new();
    public List<HostNetworkAddressDto> Addresses { get; set; } = new();
}

internal sealed class HostNetworkNextHopDto
{
    public string Gateway { get; set; } = "";
    public string Interface { get; set; } = "";
    public int Weight { get; set; }
}

internal sealed class HostNetworkRouteDto
{
    public bool Editable { get; set; }
    public string Reason { get; set; } = "";
    public string Source { get; set; } = "";
    public string Destination { get; set; } = "";
    public string? Gateway { get; set; }
    public string? Interface { get; set; }
    public int Metric { get; set; }
    public int Table { get; set; }
    public string Protocol { get; set; } = "";
    public string Scope { get; set; } = "";
    public string Family { get; set; } = "IPv4";
    public bool ReadOnly { get; set; }
    public List<HostNetworkNextHopDto> NextHops { get; set; } = new();
    public bool Managed { get; set; }
    public bool Applied { get; set; }

    public Dictionary<string, object?> ToPayload()
        => WindowsBridge.BuildHostNetworkRoutePayload(
            Destination, Family, Gateway, Interface, Metric, Table, Protocol, Scope);
}

internal sealed class HostNetworkOverviewDto
{
    public HostNetworkPersistenceDto Persistence { get; set; } = new();
    public List<HostNetworkInterfaceDto> Interfaces { get; set; } = new();
    public List<HostNetworkRouteDto> Routes { get; set; } = new();
}

internal sealed class HostNetworkRouteCheckDto
{
    public bool Reachable { get; set; }
    public string Message { get; set; } = "";
    public bool Skipped { get; set; }
    public bool Failed { get; set; }
}

internal sealed class PostgresqlUserDto
{
    public string Username { get; set; } = "";
    public string Password { get; set; } = "";
    public string Description { get; set; } = "";
    public bool SuperUser { get; set; }
    public bool Protected { get; set; }
    public List<string> Databases { get; set; } = new();
}

internal sealed class DnsZoneDto
{
    public string Id { get; set; } = "";
    public string Name { get; set; } = "";
    public int? CommentLimit { get; set; }
}

internal sealed class DnsRecordDto
{
    public string Id { get; set; } = "";
    public string Name { get; set; } = "";
    public string Type { get; set; } = "";
    public string Value { get; set; } = "";
    public int? Ttl { get; set; }
    public int? Priority { get; set; }
    public bool Proxied { get; set; }
    public string Remark { get; set; } = "";
    public string? Line { get; set; }
    public string? Status { get; set; }
    public string? Alias { get; set; }
    public string? SetIdentifier { get; set; }
    public bool ReadOnly { get; set; }
    public bool DeleteProtected { get; set; }
}

internal sealed class WebsiteBatchPhpResultDto
{
    public int Id { get; set; }
    public string Domain { get; set; } = "";
    public string Status { get; set; } = "";
    public string Message { get; set; } = "";
}

internal sealed class DiskPartitionDependenciesDto
{
    public bool Installed { get; set; }
}

internal sealed class CronjobCapabilitiesDto
{
    public int WebsiteSelectionVersion { get; set; } = 1;
}

internal sealed class StoragePartitionDto
{
    public string Id { get; set; } = "";
    public string Path { get; set; } = "";
    public int FileCount { get; set; }
    public long TotalBytes { get; set; }
    public bool Clearable { get; set; }
    public bool Exportable { get; set; }
    public bool Encrypted { get; set; }
    public bool IncludedInDiagnosticBundle { get; set; }
    public Dictionary<string, string> Details { get; set; } = new();
    public List<string> Includes { get; set; } = new();

    public string GetDetail(string key) => Details.TryGetValue(key, out var v) ? v : "";
}

internal sealed class StorageTransparencySummaryDto
{
    public List<StoragePartitionDto> Partitions { get; set; } = new();
    public long TotalBytes { get; set; }
    public bool IsWeb { get; set; }
    public string GeneratedAt { get; set; } = "";
}

internal sealed class DiagnosticBreadcrumbDto
{
    public string Timestamp { get; set; } = "";
    public string Category { get; set; } = "";
    public string Action { get; set; } = "";
    public string? Detail { get; set; }
}

internal sealed class DiagnosticErrorRecordDto
{
    public string Id { get; set; } = "";
    public string Timestamp { get; set; } = "";
    public string PackageName { get; set; } = "";
    public string Summary { get; set; } = "";
    public List<string> StackFrames { get; set; } = new();
}

internal sealed class DiagnosticSummaryDto
{
    public string? LatestErrorId { get; set; }
    public int ErrorCount { get; set; }
    public int BreadcrumbCount { get; set; }
    public int MaxErrors { get; set; }
    public int MaxBreadcrumbs { get; set; }
    public List<DiagnosticErrorRecordDto> Errors { get; set; } = new();
    public List<DiagnosticBreadcrumbDto> Breadcrumbs { get; set; } = new();
    public string LogLevel { get; set; } = "";
    public bool LevelLocked { get; set; }
}

internal sealed class DiagnosticBundlePreviewDto
{
    public string Text { get; set; } = "";
    public string? LatestErrorId { get; set; }
    public string PrivacyNotice { get; set; } = "";
    public string GeneratedAt { get; set; } = "";
}

internal sealed class DiagnosticBundleExportDto
{
    public bool Success { get; set; }
    public bool WasCancelled { get; set; }
    public bool PrivateFallbackUsed { get; set; }
    public string? DisplayName { get; set; }
    public string? FilePath { get; set; }
    public string? ErrorMessage { get; set; }
    public string? LatestErrorId { get; set; }
}

internal sealed class ClearMemoryQueryCacheResultDto
{
    public bool Success { get; set; }
    public long Hits { get; set; }
    public long Misses { get; set; }
    public long Coalesced { get; set; }
    public int Entries { get; set; }
    public double HitRate { get; set; }
}

internal sealed class ClearTempCacheResultDto
{
    public bool Success { get; set; }
    public long ClearedBytes { get; set; }
}

internal sealed class HostDiagnosticsDto
{
    public bool Success { get; set; }
    public string? Error { get; set; }
    public string SummaryText { get; set; } = "";
    public Dictionary<string, string> SummaryFields { get; set; } = new();
    public string? Goroutines { get; set; }
}

internal sealed class AppLockStateDto
{
    public bool Enabled { get; set; }
    public bool LockOnAppOpen { get; set; }
    public bool LockOnProtectedModule { get; set; }
    public int RelockAfterMinutes { get; set; }
    public List<string> ProtectedModuleIds { get; set; } = new();
    public bool Supported { get; set; }
    public string? Reason { get; set; }
    public bool Unlocked { get; set; }
}

internal sealed class AppLockUpdateResultDto
{
    public bool Success { get; set; }
    public AppLockStateDto? State { get; set; }
    public string? Error { get; set; }
}

internal sealed class MfaStatusDto
{
    public bool Success { get; set; }
    public string ServerId { get; set; } = "";
    public bool RequiresSessionLogin { get; set; }
    public bool? MfaEnabled { get; set; }
    public int? MfaInterval { get; set; }
    public string? UserName { get; set; }
    public string? Error { get; set; }
}

internal sealed class PanelApiProbeResultDto
{
    public bool Success { get; set; }
    public string? Error { get; set; }
    public string? OperatingSystem { get; set; }
    public int? ResponseTimeMs { get; set; }
}
