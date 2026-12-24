using System;
using System.Collections.Generic;
using System.Text.Json;
using System.Threading.Tasks;

namespace OnePanelNativeHost;

/// <summary>单个已注册通行密钥条目。</summary>
public sealed record NativePasskeyItemDto(
    string Id,
    string Name,
    string CreatedAt,
    string LastUsedAt);

/// <summary>原生通行密钥与面板会话聚合状态。</summary>
public sealed record NativePasskeyStateDto(
    string ServerId,
    string ServerName,
    string ServerUrl,
    string SecurityEntrance,
    bool IsOnePanel,
    bool IsHttps,
    bool IsTrustedHttps,
    bool SessionSupported,
    bool PasskeySetting,
    bool PasskeySupported,
    bool PasskeyLoginAvailable,
    bool CanRegisterPasskey,
    string AvailabilityReason,
    string IssueCode,
    bool NeedsCaptcha,
    string CaptchaId,
    string CaptchaImage,
    bool SessionActive,
    bool MfaRequired,
    string MfaPendingSessionId,
    string UserName,
    bool MfaEnabled,
    int MfaInterval,
    IReadOnlyList<NativePasskeyItemDto> Passkeys,
    bool PasskeysSupported = true,
    string PasskeyLoadError = "");

/// <summary>文件多媒体与文本预览结果。</summary>
public sealed record NativeFilePreviewDto(
    string Kind,
    string? LocalPath,
    string FileName,
    long Size,
    string Content);

/// <summary>AI 智能体渠道状态条目。</summary>
public sealed record NativeAgentChannelDto(
    string Type,
    bool Enabled,
    string DmPolicy,
    string AccountId,
    bool Unavailable = false,
    string Error = "");

/// <summary>AI 智能体插件或技能条目。</summary>
public sealed record NativeAgentExtensionDto(
    string Id,
    string Name,
    string Version,
    string Description,
    string Source,
    string Slug,
    string Package,
    bool Enabled,
    bool Uninstallable = false);

/// <summary>后台任务日志轮询响应。</summary>
public sealed record NativeTaskLogContentDto(
    IReadOnlyList<string> Lines,
    string TaskStatus,
    int TotalLines,
    bool End,
    string LoadError = "");

/// <summary>Hermes 智能体聊天会话条目。</summary>
public sealed record NativeHermesSessionDto(
    string Id,
    string Title,
    string Model,
    string Source,
    string LastActive,
    string UpdatedAt,
    int MessageCount);

/// <summary>Ollama 绑定域名回读结果。</summary>
public sealed record NativeOllamaBindingDto(
    string Domain,
    int? SslId,
    int? WebsiteId,
    string AllowIps,
    string ConnUrl);

/// <summary>
/// WindowsBridge 多端功能同步部分类：通行密钥与面板会话、文件多媒体预览、
/// AI 智能体子页（渠道、插件、技能、Hermes 会话）以及 Ollama 域名绑定回读。
/// </summary>
public static partial class WindowsBridge
{
    // ── 通行密钥与面板会话 ──────────────────────────────────────────────────

    /// <summary>构造 getNativePasskeyState 参数字典。</summary>
    public static Dictionary<string, object?> BuildNativePasskeyStateArgs(
        bool refreshCaptcha = false)
        => new()
        {
            ["refreshCaptcha"] = refreshCaptcha,
        };

    /// <summary>读取当前服务器的通行密钥与面板会话状态。</summary>
    public static async Task<JsonElement?> GetNativePasskeyStateAsync(
        bool refreshCaptcha = false)
        => await InvokeJsonAsync(
            "getNativePasskeyState",
            BuildNativePasskeyStateArgs(refreshCaptcha));

    /// <summary>刷新当前服务器面板登录验证码并返回最新状态。</summary>
    public static async Task<JsonElement?> RefreshNativePanelCaptchaAsync()
        => await InvokeJsonAsync("refreshNativePanelCaptcha");

    /// <summary>构造 signInNativePanelPassword 参数字典（密码原文透传不裁剪空白）。</summary>
    public static Dictionary<string, object?> BuildSignInNativePanelPasswordArgs(
        string username,
        string password,
        string? captcha = null,
        string? captchaId = null,
        string? entranceCode = null,
        bool confirmUntrusted = false)
    {
        var args = new Dictionary<string, object?>
        {
            ["username"] = username.Trim(),
            ["password"] = password,
            ["confirmUntrusted"] = confirmUntrusted,
        };
        if (!string.IsNullOrWhiteSpace(captcha))
        {
            args["captcha"] = captcha.Trim();
        }
        if (!string.IsNullOrWhiteSpace(captchaId))
        {
            args["captchaId"] = captchaId.Trim();
        }
        if (!string.IsNullOrWhiteSpace(entranceCode))
        {
            args["entranceCode"] = entranceCode.Trim();
        }
        return args;
    }

    /// <summary>使用面板账号与密码建立内存会话。</summary>
    public static async Task<JsonElement?> SignInNativePanelPasswordAsync(
        string username,
        string password,
        string? captcha = null,
        string? captchaId = null,
        string? entranceCode = null,
        bool confirmUntrusted = false)
        => await InvokeJsonAsync(
            "signInNativePanelPassword",
            BuildSignInNativePanelPasswordArgs(
                username, password, captcha, captchaId, entranceCode, confirmUntrusted));

    /// <summary>构造 verifyNativePanelMfa 参数字典。</summary>
    public static Dictionary<string, object?> BuildVerifyNativePanelMfaArgs(
        string code,
        string? sessionId = null,
        string? entranceCode = null)
    {
        var args = new Dictionary<string, object?>
        {
            ["code"] = code.Trim(),
        };
        if (!string.IsNullOrWhiteSpace(sessionId))
        {
            args["sessionId"] = sessionId.Trim();
        }
        if (!string.IsNullOrWhiteSpace(entranceCode))
        {
            args["entranceCode"] = entranceCode.Trim();
        }
        return args;
    }

    /// <summary>提交面板登录二次验证 MFA 验证码。</summary>
    public static async Task<JsonElement?> VerifyNativePanelMfaAsync(
        string code,
        string? sessionId = null,
        string? entranceCode = null)
        => await InvokeJsonAsync(
            "verifyNativePanelMfa",
            BuildVerifyNativePanelMfaArgs(code, sessionId, entranceCode));

    /// <summary>构造 signInNativeWithPasskey 参数字典。</summary>
    public static Dictionary<string, object?> BuildSignInNativeWithPasskeyArgs(
        bool confirmUntrusted = false,
        string? entranceCode = null)
    {
        var args = new Dictionary<string, object?>
        {
            ["confirmUntrusted"] = confirmUntrusted,
        };
        if (!string.IsNullOrWhiteSpace(entranceCode))
        {
            args["entranceCode"] = entranceCode.Trim();
        }
        return args;
    }

    /// <summary>使用原生通行密钥登录当前面板会话。</summary>
    public static async Task<JsonElement?> SignInNativeWithPasskeyAsync(
        bool confirmUntrusted = false,
        string? entranceCode = null)
        => await InvokeJsonAsync(
            "signInNativeWithPasskey",
            BuildSignInNativeWithPasskeyArgs(confirmUntrusted, entranceCode));

    /// <summary>构造 registerNativePasskey 参数字典。</summary>
    public static Dictionary<string, object?> BuildRegisterNativePasskeyArgs(string name)
        => new()
        {
            ["name"] = name.Trim(),
        };

    /// <summary>为当前已登录面板会话注册新的通行密钥。</summary>
    public static async Task<JsonElement?> RegisterNativePasskeyAsync(string name)
        => await InvokeJsonAsync(
            "registerNativePasskey",
            BuildRegisterNativePasskeyArgs(name));

    /// <summary>构造 deleteNativePasskey 参数字典。</summary>
    public static Dictionary<string, object?> BuildDeleteNativePasskeyArgs(string id)
        => new()
        {
            ["id"] = id.Trim(),
        };

    /// <summary>删除指定的已注册通行密钥。</summary>
    public static async Task<JsonElement?> DeleteNativePasskeyAsync(string id)
        => await InvokeJsonAsync(
            "deleteNativePasskey",
            BuildDeleteNativePasskeyArgs(id));

    /// <summary>注销当前面板内存会话并返回最新状态。</summary>
    public static async Task<JsonElement?> SignOutNativePanelSessionAsync()
        => await InvokeJsonAsync("signOutNativePanelSession");

    /// <summary>解析通行密钥与面板会话状态响应。</summary>
    public static NativePasskeyStateDto ParseNativePasskeyState(JsonElement el)
    {
        if (el.ValueKind != JsonValueKind.Object)
        {
            return new NativePasskeyStateDto(
                ServerId: "",
                ServerName: "",
                ServerUrl: "",
                SecurityEntrance: "",
                IsOnePanel: false,
                IsHttps: false,
                IsTrustedHttps: false,
                SessionSupported: false,
                PasskeySetting: false,
                PasskeySupported: false,
                PasskeyLoginAvailable: false,
                CanRegisterPasskey: false,
                AvailabilityReason: "",
                IssueCode: "",
                NeedsCaptcha: false,
                CaptchaId: "",
                CaptchaImage: "",
                SessionActive: false,
                MfaRequired: false,
                MfaPendingSessionId: "",
                UserName: "",
                MfaEnabled: false,
                MfaInterval: 0,
                Passkeys: Array.Empty<NativePasskeyItemDto>(),
                PasskeysSupported: true,
                PasskeyLoadError: "");
        }

        var passkeys = new List<NativePasskeyItemDto>();
        if (el.TryGetProperty("passkeys", out var passkeysEl) &&
            passkeysEl.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in passkeysEl.EnumerateArray())
            {
                if (item.ValueKind != JsonValueKind.Object) continue;
                passkeys.Add(new NativePasskeyItemDto(
                    Id: ReadParityScalarString(item, "id"),
                    Name: ReadString(item, "name"),
                    CreatedAt: ReadString(item, "createdAt"),
                    LastUsedAt: ReadString(item, "lastUsedAt")));
            }
        }

        return new NativePasskeyStateDto(
            ServerId: ReadParityScalarString(el, "serverId"),
            ServerName: ReadString(el, "serverName"),
            ServerUrl: ReadString(el, "serverUrl"),
            SecurityEntrance: ReadString(el, "securityEntrance"),
            IsOnePanel: ReadBool(el, "isOnePanel"),
            IsHttps: ReadBool(el, "isHttps"),
            IsTrustedHttps: ReadBool(el, "isTrustedHttps"),
            SessionSupported: ReadBool(el, "sessionSupported"),
            PasskeySetting: ReadBool(el, "passkeySetting"),
            PasskeySupported: ReadBool(el, "passkeySupported"),
            PasskeyLoginAvailable: ReadBool(el, "passkeyLoginAvailable"),
            CanRegisterPasskey: ReadBool(el, "canRegisterPasskey"),
            AvailabilityReason: ReadString(el, "availabilityReason"),
            IssueCode: ReadString(el, "issueCode"),
            NeedsCaptcha: ReadBool(el, "needsCaptcha"),
            CaptchaId: ReadParityScalarString(el, "captchaId"),
            CaptchaImage: ReadString(el, "captchaImage"),
            SessionActive: ReadBool(el, "sessionActive"),
            MfaRequired: ReadBool(el, "mfaRequired"),
            MfaPendingSessionId: ReadParityScalarString(el, "mfaPendingSessionId"),
            UserName: ReadString(el, "userName"),
            MfaEnabled: ReadBool(el, "mfaEnabled"),
            MfaInterval: ReadInt(el, "mfaInterval"),
            Passkeys: passkeys,
            PasskeysSupported: !el.TryGetProperty("passkeysSupported", out _)
                || ReadBool(el, "passkeysSupported"),
            PasskeyLoadError: ReadString(el, "passkeyLoadError"));
    }

    // ── 文件多媒体预览 ──────────────────────────────────────────────────────

    /// <summary>构造 getNativeFilePreview 参数字典。</summary>
    public static Dictionary<string, object?> BuildNativeFilePreviewArgs(
        string path,
        string name,
        string session)
        => new()
        {
            ["path"] = path,
            ["name"] = name,
            ["session"] = session,
        };

    /// <summary>按会话获取文件预览数据（图片/音视频/PDF 生成临时本地文件，文本直接返回内容）。</summary>
    public static async Task<JsonElement?> GetNativeFilePreviewAsync(
        string path,
        string name,
        string session)
        => await InvokeJsonAsync(
            "getNativeFilePreview",
            BuildNativeFilePreviewArgs(path, name, session),
            timeout: MediaPreviewTimeout);

    /// <summary>构造 releaseNativeFilePreview 参数字典。</summary>
    public static Dictionary<string, object?> BuildReleaseNativeFilePreviewArgs(string session)
        => new()
        {
            ["session"] = session,
        };

    /// <summary>释放指定预览会话关联的受管临时预览文件。</summary>
    public static async Task<JsonElement?> ReleaseNativeFilePreviewAsync(string session)
        => await InvokeJsonAsync(
            "releaseNativeFilePreview",
            BuildReleaseNativeFilePreviewArgs(session));

    /// <summary>解析文件预览响应。</summary>
    public static NativeFilePreviewDto ParseNativeFilePreview(JsonElement el)
    {
        if (el.ValueKind != JsonValueKind.Object)
        {
            return new NativeFilePreviewDto(
                Kind: "",
                LocalPath: null,
                FileName: "",
                Size: 0L,
                Content: "");
        }

        return new NativeFilePreviewDto(
            Kind: ReadString(el, "kind"),
            LocalPath: ReadNullableString(el, "localPath"),
            FileName: ReadString(el, "fileName"),
            Size: ReadLong(el, "size"),
            Content: ReadString(el, "content"));
    }

    // ── AI 智能体子页（渠道、插件、技能、Hermes 会话） ──────────────────────

    /// <summary>构造 getNativeAgentChannels 参数字典。</summary>
    public static Dictionary<string, object?> BuildNativeAgentChannelsArgs(
        int agentId,
        string? agentType = null)
    {
        var args = new Dictionary<string, object?>
        {
            ["agentId"] = agentId,
        };
        if (!string.IsNullOrWhiteSpace(agentType))
        {
            args["agentType"] = agentType.Trim();
        }
        return args;
    }

    /// <summary>读取智能体渠道配置列表。</summary>
    public static async Task<JsonElement?> GetNativeAgentChannelsAsync(
        int agentId,
        string? agentType = null)
        => await InvokeJsonAsync(
            "harmonyCompute/getNativeAgentChannels",
            BuildNativeAgentChannelsArgs(agentId, agentType));

    /// <summary>解析智能体渠道列表。</summary>
    public static IReadOnlyList<NativeAgentChannelDto> ParseNativeAgentChannels(JsonElement el)
    {
        if (!TryReadParityArray(el, out var arrayEl))
        {
            return Array.Empty<NativeAgentChannelDto>();
        }

        var result = new List<NativeAgentChannelDto>();
        foreach (var item in arrayEl.EnumerateArray())
        {
            if (item.ValueKind != JsonValueKind.Object) continue;
            var type = ReadString(item, "type");
            if (string.IsNullOrEmpty(type)) continue;
            result.Add(new NativeAgentChannelDto(
                Type: type,
                Enabled: ReadBool(item, "enabled"),
                DmPolicy: ReadString(item, "dmPolicy"),
                AccountId: ReadParityScalarString(item, "accountId"),
                Unavailable: ReadBool(item, "unavailable"),
                Error: ReadString(item, "error")));
        }
        return result;
    }

    /// <summary>构造 approveNativeAgentChannelPairing 参数字典。</summary>
    public static Dictionary<string, object?> BuildApproveNativeAgentChannelPairingArgs(
        int agentId,
        string channelType,
        string code,
        string? accountId = null)
    {
        var args = new Dictionary<string, object?>
        {
            ["agentId"] = agentId,
            ["channelType"] = channelType.Trim(),
            ["code"] = code.Trim(),
        };
        if (!string.IsNullOrWhiteSpace(accountId))
        {
            args["accountId"] = accountId.Trim();
        }
        return args;
    }

    /// <summary>审批智能体渠道配对码。</summary>
    public static async Task<JsonElement?> ApproveNativeAgentChannelPairingAsync(
        int agentId,
        string channelType,
        string code,
        string? accountId = null)
        => await InvokeJsonAsync(
            "harmonyCompute/approveNativeAgentChannelPairing",
            BuildApproveNativeAgentChannelPairingArgs(agentId, channelType, code, accountId));

    /// <summary>读取智能体已安装插件列表。</summary>
    public static async Task<JsonElement?> GetNativeAgentPluginsAsync(int agentId)
        => await InvokeJsonAsync(
            "getNativeAgentPlugins",
            new Dictionary<string, object?> { ["agentId"] = agentId });

    /// <summary>构造 searchNativeAgentPlugins 参数字典。</summary>
    public static Dictionary<string, object?> BuildSearchNativeAgentPluginsArgs(
        int agentId,
        string keyword,
        int limit = 20)
        => new()
        {
            ["agentId"] = agentId,
            ["keyword"] = keyword.Trim(),
            ["limit"] = limit > 0 ? limit : 20,
        };

    /// <summary>检索智能体插件市场。</summary>
    public static async Task<JsonElement?> SearchNativeAgentPluginsAsync(
        int agentId,
        string keyword,
        int limit = 20)
        => await InvokeJsonAsync(
            "searchNativeAgentPlugins",
            BuildSearchNativeAgentPluginsArgs(agentId, keyword, limit));

    /// <summary>构造 installNativeAgentPlugin 参数字典（服务端键名为 taskID）。</summary>
    public static Dictionary<string, object?> BuildInstallNativeAgentPluginArgs(
        int agentId,
        string package,
        string version,
        string taskId)
        => new()
        {
            ["agentId"] = agentId,
            ["package"] = package.Trim(),
            ["version"] = version.Trim(),
            ["taskID"] = taskId.Trim(),
        };

    /// <summary>安装智能体市场插件。</summary>
    public static async Task<JsonElement?> InstallNativeAgentPluginAsync(
        int agentId,
        string package,
        string version,
        string taskId)
        => await InvokeJsonAsync(
            "installNativeAgentPlugin",
            BuildInstallNativeAgentPluginArgs(agentId, package, version, taskId));

    /// <summary>构造 operateNativeAgentPlugin 参数字典（服务端键名为 taskID）。</summary>
    public static Dictionary<string, object?> BuildOperateNativeAgentPluginArgs(
        int agentId,
        string pluginId,
        string operate,
        string taskId)
        => new()
        {
            ["agentId"] = agentId,
            ["pluginId"] = pluginId.Trim(),
            ["operate"] = operate.Trim(),
            ["taskID"] = taskId.Trim(),
        };

    /// <summary>对已安装智能体插件执行启停、升级或卸载操作。</summary>
    public static async Task<JsonElement?> OperateNativeAgentPluginAsync(
        int agentId,
        string pluginId,
        string operate,
        string taskId)
        => await InvokeJsonAsync(
            "operateNativeAgentPlugin",
            BuildOperateNativeAgentPluginArgs(agentId, pluginId, operate, taskId));

    /// <summary>读取智能体已安装技能列表。</summary>
    public static async Task<JsonElement?> GetNativeAgentSkillsAsync(int agentId)
        => await InvokeJsonAsync(
            "getNativeAgentSkills",
            new Dictionary<string, object?> { ["agentId"] = agentId });

    /// <summary>构造 searchNativeAgentSkills 参数字典。</summary>
    public static Dictionary<string, object?> BuildSearchNativeAgentSkillsArgs(
        int agentId,
        string source,
        string keyword)
        => new()
        {
            ["agentId"] = agentId,
            ["source"] = source.Trim(),
            ["keyword"] = keyword.Trim(),
        };

    /// <summary>按来源检索智能体技能市场。</summary>
    public static async Task<JsonElement?> SearchNativeAgentSkillsAsync(
        int agentId,
        string source,
        string keyword)
        => await InvokeJsonAsync(
            "searchNativeAgentSkills",
            BuildSearchNativeAgentSkillsArgs(agentId, source, keyword));

    /// <summary>构造 toggleNativeAgentSkill 参数字典。</summary>
    public static Dictionary<string, object?> BuildToggleNativeAgentSkillArgs(
        int agentId,
        string name,
        bool enabled)
        => new()
        {
            ["agentId"] = agentId,
            ["name"] = name.Trim(),
            ["enabled"] = enabled,
        };

    /// <summary>切换智能体技能启用状态。</summary>
    public static async Task<JsonElement?> ToggleNativeAgentSkillAsync(
        int agentId,
        string name,
        bool enabled)
        => await InvokeJsonAsync(
            "toggleNativeAgentSkill",
            BuildToggleNativeAgentSkillArgs(agentId, name, enabled));

    /// <summary>构造 installNativeAgentSkill 参数字典（服务端键名为 taskID）。</summary>
    public static Dictionary<string, object?> BuildInstallNativeAgentSkillArgs(
        int agentId,
        string source,
        string slug,
        string taskId)
        => new()
        {
            ["agentId"] = agentId,
            ["source"] = source.Trim(),
            ["slug"] = slug.Trim(),
            ["taskID"] = taskId.Trim(),
        };

    /// <summary>安装智能体技能。</summary>
    public static async Task<JsonElement?> InstallNativeAgentSkillAsync(
        int agentId,
        string source,
        string slug,
        string taskId)
        => await InvokeJsonAsync(
            "installNativeAgentSkill",
            BuildInstallNativeAgentSkillArgs(agentId, source, slug, taskId));

    /// <summary>构造 uninstallNativeAgentSkill 参数字典。</summary>
    public static Dictionary<string, object?> BuildUninstallNativeAgentSkillArgs(
        int agentId,
        string name)
        => new()
        {
            ["agentId"] = agentId,
            ["name"] = name.Trim(),
        };

    /// <summary>卸载智能体技能。</summary>
    public static async Task<JsonElement?> UninstallNativeAgentSkillAsync(
        int agentId,
        string name)
        => await InvokeJsonAsync(
            "uninstallNativeAgentSkill",
            BuildUninstallNativeAgentSkillArgs(agentId, name));

    /// <summary>
    /// 解析智能体插件或技能列表。
    /// 插件按 enabled == true 判定启用；技能按 disabled == true 判定停用。
    /// </summary>
    public static IReadOnlyList<NativeAgentExtensionDto> ParseNativeAgentExtensions(
        JsonElement el,
        bool pluginsMode)
    {
        if (!TryReadParityArray(el, out var arrayEl))
        {
            return Array.Empty<NativeAgentExtensionDto>();
        }

        var result = new List<NativeAgentExtensionDto>();
        foreach (var item in arrayEl.EnumerateArray())
        {
            if (item.ValueKind != JsonValueKind.Object) continue;

            var rawId = FirstNonEmptyParity(
                ReadParityScalarString(item, "id"),
                ReadParityScalarString(item, "pluginId"));
            var slug = ReadString(item, "slug");
            var package = FirstNonEmptyParity(
                ReadString(item, "package"),
                ReadString(item, "packageName"));
            var rawName = ReadString(item, "name");
            var resolvedName = FirstNonEmptyParity(rawName, package, slug, rawId);
            var resolvedId = pluginsMode
                ? FirstNonEmptyParity(rawId, package, resolvedName)
                : FirstNonEmptyParity(rawId, slug, resolvedName);
            if (string.IsNullOrEmpty(resolvedId)) continue;

            var version = ReadParityScalarString(item, "version");
            var description = FirstNonEmptyParity(
                ReadString(item, "description"),
                ReadString(item, "summary"));
            var source = FirstNonEmptyParity(
                ReadString(item, "source"),
                ReadString(item, "origin"));
            var enabled = pluginsMode
                ? ReadBool(item, "enabled")
                : !ReadBool(item, "disabled");

            result.Add(new NativeAgentExtensionDto(
                Id: resolvedId,
                Name: resolvedName,
                Version: version,
                Description: description,
                Source: source,
                Slug: slug,
                Package: package,
                Enabled: enabled,
                Uninstallable: ReadBool(item, "uninstallable")));
        }
        return result;
    }

    // ── 后台任务日志追踪 ────────────────────────────────────────────────────

    /// <summary>构造 getTaskLogContent 参数字典。</summary>
    public static Dictionary<string, object?> BuildGetTaskLogContentArgs(
        string taskId,
        int page = 1,
        int pageSize = 200)
        => new()
        {
            ["taskId"] = taskId.Trim(),
            ["page"] = page > 0 ? page : 1,
            ["pageSize"] = pageSize > 0 ? pageSize : 200,
        };

    /// <summary>按任务编号拉取后台任务实时日志与状态。</summary>
    public static async Task<JsonElement?> GetTaskLogContentAsync(
        string taskId,
        int page = 1,
        int pageSize = 200)
        => await InvokeJsonAsync(
            "getTaskLogContent",
            BuildGetTaskLogContentArgs(taskId, page, pageSize));

    /// <summary>解析任务日志内容响应。</summary>
    public static NativeTaskLogContentDto ParseTaskLogContent(JsonElement el)
    {
        if (el.ValueKind != JsonValueKind.Object)
        {
            return new NativeTaskLogContentDto(
                Lines: Array.Empty<string>(),
                TaskStatus: "",
                TotalLines: 0,
                End: false,
                LoadError: "Invalid task log response");
        }

        var lines = new List<string>();
        if (el.TryGetProperty("lines", out var linesEl) &&
            linesEl.ValueKind == JsonValueKind.Array)
        {
            foreach (var entry in linesEl.EnumerateArray())
            {
                if (entry.ValueKind == JsonValueKind.String)
                {
                    lines.Add(entry.GetString() ?? "");
                }
            }
        }

        return new NativeTaskLogContentDto(
            Lines: lines,
            TaskStatus: ReadString(el, "taskStatus"),
            TotalLines: ReadInt(el, "totalLines"),
            End: ReadBool(el, "end"),
            LoadError: ReadString(el, "loadError"));
    }

    /// <summary>读取 Hermes 智能体聊天会话列表。</summary>
    public static async Task<JsonElement?> GetNativeHermesSessionsAsync(int agentId)
        => await InvokeJsonAsync(
            "harmonyCompute/getNativeHermesSessions",
            new Dictionary<string, object?> { ["agentId"] = agentId });

    /// <summary>解析 Hermes 聊天会话列表。</summary>
    public static IReadOnlyList<NativeHermesSessionDto> ParseNativeHermesSessions(JsonElement el)
    {
        if (!TryReadParityArray(el, out var arrayEl))
        {
            return Array.Empty<NativeHermesSessionDto>();
        }

        var result = new List<NativeHermesSessionDto>();
        foreach (var item in arrayEl.EnumerateArray())
        {
            if (item.ValueKind != JsonValueKind.Object) continue;
            var id = ReadParityScalarString(item, "id");
            if (string.IsNullOrEmpty(id)) continue;
            result.Add(new NativeHermesSessionDto(
                Id: id,
                Title: ReadString(item, "title"),
                Model: ReadString(item, "model"),
                Source: ReadString(item, "source"),
                LastActive: ReadString(item, "lastActive"),
                UpdatedAt: ReadString(item, "updatedAt"),
                MessageCount: ReadInt(item, "messageCount")));
        }
        return result;
    }

    /// <summary>构造 renameNativeHermesSession 参数字典。</summary>
    public static Dictionary<string, object?> BuildRenameNativeHermesSessionArgs(
        int agentId,
        string id,
        string title)
        => new()
        {
            ["agentId"] = agentId,
            ["id"] = id.Trim(),
            ["title"] = title.Trim(),
        };

    /// <summary>重命名 Hermes 聊天会话。</summary>
    public static async Task<JsonElement?> RenameNativeHermesSessionAsync(
        int agentId,
        string id,
        string title)
        => await InvokeJsonAsync(
            "harmonyCompute/renameNativeHermesSession",
            BuildRenameNativeHermesSessionArgs(agentId, id, title));

    /// <summary>构造 deleteNativeHermesSession 参数字典。</summary>
    public static Dictionary<string, object?> BuildDeleteNativeHermesSessionArgs(
        int agentId,
        string id)
        => new()
        {
            ["agentId"] = agentId,
            ["id"] = id.Trim(),
        };

    /// <summary>删除 Hermes 聊天会话。</summary>
    public static async Task<JsonElement?> DeleteNativeHermesSessionAsync(
        int agentId,
        string id)
        => await InvokeJsonAsync(
            "harmonyCompute/deleteNativeHermesSession",
            BuildDeleteNativeHermesSessionArgs(agentId, id));

    // ── Ollama 域名绑定回读 ─────────────────────────────────────────────────

    /// <summary>构造 getNativeOllamaBinding 参数字典（服务端键名为 appInstallID）。</summary>
    public static Dictionary<string, object?> BuildNativeOllamaBindingArgs(int appInstallId)
        => new()
        {
            ["appInstallID"] = appInstallId,
        };

    /// <summary>读取指定 Ollama 安装实例的当前绑定域名信息。</summary>
    public static async Task<JsonElement?> GetNativeOllamaBindingAsync(int appInstallId)
        => await InvokeJsonAsync(
            "getNativeOllamaBinding",
            BuildNativeOllamaBindingArgs(appInstallId));

    /// <summary>解析 Ollama 绑定域名响应。</summary>
    public static NativeOllamaBindingDto ParseNativeOllamaBinding(JsonElement el)
    {
        if (el.ValueKind != JsonValueKind.Object)
        {
            return new NativeOllamaBindingDto(
                Domain: "",
                SslId: null,
                WebsiteId: null,
                AllowIps: "",
                ConnUrl: "");
        }

        var sslId = ReadNullableInt(el, "sslID") ?? ReadNullableInt(el, "sslId");
        var websiteId = ReadNullableInt(el, "websiteID") ?? ReadNullableInt(el, "websiteId");
        var connUrl = FirstNonEmptyParity(
            ReadString(el, "connUrl"),
            ReadString(el, "connURL"));

        return new NativeOllamaBindingDto(
            Domain: ReadString(el, "domain"),
            SslId: sslId,
            WebsiteId: websiteId,
            AllowIps: ReadParityAllowIps(el),
            ConnUrl: connUrl);
    }

    // ── Parity 局部 JSON 解析辅助 ───────────────────────────────────────────

    private static bool TryReadParityArray(JsonElement el, out JsonElement arrayEl)
    {
        if (el.ValueKind == JsonValueKind.Array)
        {
            arrayEl = el;
            return true;
        }
        if (el.ValueKind == JsonValueKind.Object &&
            el.TryGetProperty("items", out var items) &&
            items.ValueKind == JsonValueKind.Array)
        {
            arrayEl = items;
            return true;
        }
        arrayEl = default;
        return false;
    }

    private static string ReadParityScalarString(JsonElement obj, string key)
    {
        if (!obj.TryGetProperty(key, out var prop))
        {
            return "";
        }
        return prop.ValueKind switch
        {
            JsonValueKind.String => prop.GetString() ?? "",
            JsonValueKind.Number => prop.GetRawText(),
            _ => "",
        };
    }

    private static string FirstNonEmptyParity(params string[] values)
    {
        foreach (var value in values)
        {
            if (!string.IsNullOrEmpty(value))
            {
                return value;
            }
        }
        return "";
    }

    private static string ReadParityAllowIps(JsonElement obj)
    {
        if (TryReadParityAllowIpsProperty(obj, "allowIPs", out var allowIps)) return allowIps;
        if (TryReadParityAllowIpsProperty(obj, "allowIps", out allowIps)) return allowIps;
        if (TryReadParityAllowIpsProperty(obj, "ipList", out allowIps)) return allowIps;
        return "";
    }

    private static bool TryReadParityAllowIpsProperty(
        JsonElement obj,
        string key,
        out string result)
    {
        if (!obj.TryGetProperty(key, out var prop))
        {
            result = "";
            return false;
        }
        if (prop.ValueKind == JsonValueKind.String)
        {
            result = prop.GetString() ?? "";
            return true;
        }
        if (prop.ValueKind == JsonValueKind.Array)
        {
            var items = new List<string>();
            foreach (var item in prop.EnumerateArray())
            {
                if (item.ValueKind == JsonValueKind.String)
                {
                    var text = item.GetString()?.Trim();
                    if (!string.IsNullOrEmpty(text))
                    {
                        items.Add(text);
                    }
                }
            }
            // 1Panel 服务端 HandleIPList 按换行切分，多条 IP/CIDR 必须保持换行分隔。
            result = string.Join("\n", items);
            return true;
        }
        result = "";
        return false;
    }
}
