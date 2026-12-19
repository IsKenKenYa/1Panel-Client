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
}
