using System.Text;
using System.Text.Json;
using OnePanelNativeHost;
using Xunit;

namespace OnePanelNativeHost.Tests;

/// <summary>
/// WindowsBridgeParity 通道参数构造、StandardMethodCodec 编码与 DTO 解析约定测试。
/// 覆盖通行密钥与面板会话、文件多媒体预览、AI 智能体子页以及 Ollama 域名绑定回读。
/// </summary>
public class ParityBridgeContractTests
{
    // ── 通行密钥与面板会话 ──────────────────────────────────────────────────

    [Fact]
    public void BuildNativePasskeyStateArgs_defaults_and_encodes_method_call()
    {
        var defaultArgs = WindowsBridge.BuildNativePasskeyStateArgs();
        var defaultEntry = Assert.Single(defaultArgs);
        Assert.Equal("refreshCaptcha", defaultEntry.Key);
        Assert.Equal(false, defaultEntry.Value);

        var refreshArgs = WindowsBridge.BuildNativePasskeyStateArgs(refreshCaptcha: true);
        var refreshEntry = Assert.Single(refreshArgs);
        Assert.Equal("refreshCaptcha", refreshEntry.Key);
        Assert.Equal(true, refreshEntry.Value);

        var encodedDefault = WindowsBridge.Codec.EncodeMethodCall(
            "getNativePasskeyState",
            WindowsBridge.PrepareArgs(defaultArgs));
        AssertEncodedContainsUtf8(encodedDefault, "getNativePasskeyState");
        AssertEncodedContainsUtf8(encodedDefault, "refreshCaptcha");

        var encodedRefresh = WindowsBridge.Codec.EncodeMethodCall(
            "getNativePasskeyState",
            WindowsBridge.PrepareArgs(refreshArgs));
        AssertEncodedContainsUtf8(encodedRefresh, "getNativePasskeyState");
        AssertEncodedContainsUtf8(encodedRefresh, "refreshCaptcha");
    }

    [Fact]
    public void BuildSignInNativePanelPasswordArgs_preserves_password_whitespace_and_trims_other_fields()
    {
        var minimalArgs = WindowsBridge.BuildSignInNativePanelPasswordArgs(
            username: "  admin  ",
            password: "  p@ss word  ",
            captcha: "   ",
            captchaId: "",
            entranceCode: "\t");

        Assert.Equal(3, minimalArgs.Count);
        Assert.Equal("admin", minimalArgs["username"]);
        Assert.Equal("  p@ss word  ", minimalArgs["password"]);
        Assert.Equal(false, minimalArgs["confirmUntrusted"]);
        Assert.False(minimalArgs.ContainsKey("captcha"));
        Assert.False(minimalArgs.ContainsKey("captchaId"));
        Assert.False(minimalArgs.ContainsKey("entranceCode"));

        var fullArgs = WindowsBridge.BuildSignInNativePanelPasswordArgs(
            username: " ops ",
            password: "\tsecret-pass ",
            captcha: " 1234 ",
            captchaId: " cap-9 ",
            entranceCode: " /gate ",
            confirmUntrusted: true);

        Assert.Equal(6, fullArgs.Count);
        Assert.Equal("ops", fullArgs["username"]);
        Assert.Equal("\tsecret-pass ", fullArgs["password"]);
        Assert.Equal("1234", fullArgs["captcha"]);
        Assert.Equal("cap-9", fullArgs["captchaId"]);
        Assert.Equal("/gate", fullArgs["entranceCode"]);
        Assert.Equal(true, fullArgs["confirmUntrusted"]);

        var encoded = WindowsBridge.Codec.EncodeMethodCall(
            "signInNativePanelPassword",
            WindowsBridge.PrepareArgs(fullArgs));
        AssertEncodedContainsUtf8(encoded, "signInNativePanelPassword");
        AssertEncodedContainsUtf8(encoded, "confirmUntrusted");
        AssertEncodedContainsUtf8(encoded, "entranceCode");
    }

    [Fact]
    public void BuildVerifyNativePanelMfaArgs_trims_code_and_omits_blank_optional_fields()
    {
        var minimalArgs = WindowsBridge.BuildVerifyNativePanelMfaArgs(
            code: " 654321 ",
            sessionId: "   ",
            entranceCode: null);

        Assert.Single(minimalArgs);
        Assert.Equal("654321", minimalArgs["code"]);
        Assert.False(minimalArgs.ContainsKey("sessionId"));
        Assert.False(minimalArgs.ContainsKey("entranceCode"));

        var fullArgs = WindowsBridge.BuildVerifyNativePanelMfaArgs(
            code: " 654321 ",
            sessionId: " sess-7 ",
            entranceCode: " /ent ");

        Assert.Equal(3, fullArgs.Count);
        Assert.Equal("654321", fullArgs["code"]);
        Assert.Equal("sess-7", fullArgs["sessionId"]);
        Assert.Equal("/ent", fullArgs["entranceCode"]);

        var encoded = WindowsBridge.Codec.EncodeMethodCall(
            "verifyNativePanelMfa",
            WindowsBridge.PrepareArgs(fullArgs));
        AssertEncodedContainsUtf8(encoded, "verifyNativePanelMfa");
        AssertEncodedContainsUtf8(encoded, "sessionId");
    }

    [Fact]
    public void BuildSignInNativeWithPasskeyArgs_handles_confirmUntrusted_and_optional_entranceCode()
    {
        var defaultArgs = WindowsBridge.BuildSignInNativeWithPasskeyArgs();
        Assert.Single(defaultArgs);
        Assert.Equal(false, defaultArgs["confirmUntrusted"]);
        Assert.False(defaultArgs.ContainsKey("entranceCode"));

        var blankEntranceArgs = WindowsBridge.BuildSignInNativeWithPasskeyArgs(
            confirmUntrusted: true,
            entranceCode: "   ");
        Assert.Single(blankEntranceArgs);
        Assert.Equal(true, blankEntranceArgs["confirmUntrusted"]);
        Assert.False(blankEntranceArgs.ContainsKey("entranceCode"));

        var fullArgs = WindowsBridge.BuildSignInNativeWithPasskeyArgs(
            confirmUntrusted: true,
            entranceCode: " /panel ");
        Assert.Equal(2, fullArgs.Count);
        Assert.Equal(true, fullArgs["confirmUntrusted"]);
        Assert.Equal("/panel", fullArgs["entranceCode"]);

        var encoded = WindowsBridge.Codec.EncodeMethodCall(
            "signInNativeWithPasskey",
            WindowsBridge.PrepareArgs(fullArgs));
        AssertEncodedContainsUtf8(encoded, "signInNativeWithPasskey");
        AssertEncodedContainsUtf8(encoded, "entranceCode");
    }

    [Fact]
    public void BuildRegisterAndDeleteNativePasskeyArgs_trim_inputs_and_encode()
    {
        var registerArgs = WindowsBridge.BuildRegisterNativePasskeyArgs("  Workstation Key  ");
        var registerEntry = Assert.Single(registerArgs);
        Assert.Equal("name", registerEntry.Key);
        Assert.Equal("Workstation Key", registerEntry.Value);

        var deleteArgs = WindowsBridge.BuildDeleteNativePasskeyArgs("  pk-42  ");
        var deleteEntry = Assert.Single(deleteArgs);
        Assert.Equal("id", deleteEntry.Key);
        Assert.Equal("pk-42", deleteEntry.Value);

        var registerEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "registerNativePasskey",
            WindowsBridge.PrepareArgs(registerArgs));
        AssertEncodedContainsUtf8(registerEncoded, "registerNativePasskey");
        AssertEncodedContainsUtf8(registerEncoded, "Workstation Key");

        var deleteEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "deleteNativePasskey",
            WindowsBridge.PrepareArgs(deleteArgs));
        AssertEncodedContainsUtf8(deleteEncoded, "deleteNativePasskey");
        AssertEncodedContainsUtf8(deleteEncoded, "pk-42");
    }

    [Fact]
    public void ParseNativePasskeyState_parses_all_24_fields_with_numeric_and_string_scalars()
    {
        const string numericScalarsJson = """
        {
          "serverId": 101,
          "serverName": "prod-node",
          "serverUrl": "https://panel.example.test",
          "securityEntrance": "/entrance",
          "isOnePanel": true,
          "isHttps": true,
          "isTrustedHttps": false,
          "sessionSupported": true,
          "passkeySetting": true,
          "passkeySupported": true,
          "passkeyLoginAvailable": false,
          "canRegisterPasskey": true,
          "availabilityReason": "untrusted_cert",
          "issueCode": "TLS_UNTRUSTED",
          "needsCaptcha": true,
          "captchaId": 8899,
          "captchaImage": "data:image/png;base64,TEST_TOKEN",
          "sessionActive": true,
          "mfaRequired": true,
          "mfaPendingSessionId": 7744,
          "userName": "admin",
          "mfaEnabled": true,
          "mfaInterval": 30,
          "passkeysSupported": true,
          "passkeyLoadError": "list failed",
          "passkeys": [
            {
              "id": 9001,
              "name": "Hardware Key",
              "createdAt": "2026-12-01T08:00:00Z",
              "lastUsedAt": "2026-12-20T09:30:00Z"
            },
            "ignored-non-object",
            {
              "id": "pk-str-2",
              "name": "Windows Hello",
              "createdAt": "2026-12-10T10:00:00Z",
              "lastUsedAt": ""
            }
          ]
        }
        """;

        using var numericDoc = JsonDocument.Parse(numericScalarsJson);
        var dto = WindowsBridge.ParseNativePasskeyState(numericDoc.RootElement);

        Assert.Equal("101", dto.ServerId);
        Assert.Equal("prod-node", dto.ServerName);
        Assert.Equal("https://panel.example.test", dto.ServerUrl);
        Assert.Equal("/entrance", dto.SecurityEntrance);
        Assert.True(dto.IsOnePanel);
        Assert.True(dto.IsHttps);
        Assert.False(dto.IsTrustedHttps);
        Assert.True(dto.SessionSupported);
        Assert.True(dto.PasskeySetting);
        Assert.True(dto.PasskeySupported);
        Assert.False(dto.PasskeyLoginAvailable);
        Assert.True(dto.CanRegisterPasskey);
        Assert.Equal("untrusted_cert", dto.AvailabilityReason);
        Assert.Equal("TLS_UNTRUSTED", dto.IssueCode);
        Assert.True(dto.NeedsCaptcha);
        Assert.Equal("8899", dto.CaptchaId);
        Assert.Equal("data:image/png;base64,TEST_TOKEN", dto.CaptchaImage);
        Assert.True(dto.SessionActive);
        Assert.True(dto.MfaRequired);
        Assert.Equal("7744", dto.MfaPendingSessionId);
        Assert.Equal("admin", dto.UserName);
        Assert.True(dto.MfaEnabled);
        Assert.Equal(30, dto.MfaInterval);
        Assert.True(dto.PasskeysSupported);
        Assert.Equal("list failed", dto.PasskeyLoadError);

        Assert.Equal(2, dto.Passkeys.Count);
        Assert.Equal("9001", dto.Passkeys[0].Id);
        Assert.Equal("Hardware Key", dto.Passkeys[0].Name);
        Assert.Equal("2026-12-01T08:00:00Z", dto.Passkeys[0].CreatedAt);
        Assert.Equal("2026-12-20T09:30:00Z", dto.Passkeys[0].LastUsedAt);
        Assert.Equal("pk-str-2", dto.Passkeys[1].Id);
        Assert.Equal("Windows Hello", dto.Passkeys[1].Name);
        Assert.Equal("2026-12-10T10:00:00Z", dto.Passkeys[1].CreatedAt);
        Assert.Equal("", dto.Passkeys[1].LastUsedAt);

        const string stringScalarsJson = """
        {
          "serverId": "srv-alpha",
          "captchaId": "cap-alpha",
          "mfaPendingSessionId": "mfa-sess-alpha",
          "mfaInterval": "60",
          "passkeyLoginAvailable": true,
          "passkeysSupported": false,
          "passkeys": []
        }
        """;

        using var stringDoc = JsonDocument.Parse(stringScalarsJson);
        var stringDto = WindowsBridge.ParseNativePasskeyState(stringDoc.RootElement);
        Assert.Equal("srv-alpha", stringDto.ServerId);
        Assert.Equal("cap-alpha", stringDto.CaptchaId);
        Assert.Equal("mfa-sess-alpha", stringDto.MfaPendingSessionId);
        Assert.Equal(60, stringDto.MfaInterval);
        Assert.True(stringDto.PasskeyLoginAvailable);
        Assert.False(stringDto.PasskeysSupported);
        Assert.Equal("", stringDto.PasskeyLoadError);
        Assert.Empty(stringDto.Passkeys);
    }

    [Fact]
    public void ParseNativePasskeyState_returns_empty_defaults_for_non_object_json()
    {
        using var arrayDoc = JsonDocument.Parse("[]");
        var dto = WindowsBridge.ParseNativePasskeyState(arrayDoc.RootElement);

        Assert.Equal("", dto.ServerId);
        Assert.Equal("", dto.ServerName);
        Assert.Equal("", dto.ServerUrl);
        Assert.Equal("", dto.SecurityEntrance);
        Assert.False(dto.IsOnePanel);
        Assert.False(dto.IsHttps);
        Assert.False(dto.IsTrustedHttps);
        Assert.False(dto.SessionSupported);
        Assert.False(dto.PasskeySetting);
        Assert.False(dto.PasskeySupported);
        Assert.False(dto.PasskeyLoginAvailable);
        Assert.False(dto.CanRegisterPasskey);
        Assert.Equal("", dto.AvailabilityReason);
        Assert.Equal("", dto.IssueCode);
        Assert.False(dto.NeedsCaptcha);
        Assert.Equal("", dto.CaptchaId);
        Assert.Equal("", dto.CaptchaImage);
        Assert.False(dto.SessionActive);
        Assert.False(dto.MfaRequired);
        Assert.Equal("", dto.MfaPendingSessionId);
        Assert.Equal("", dto.UserName);
        Assert.False(dto.MfaEnabled);
        Assert.Equal(0, dto.MfaInterval);
        Assert.True(dto.PasskeysSupported);
        Assert.Equal("", dto.PasskeyLoadError);
        Assert.Empty(dto.Passkeys);
    }

    // ── 文件多媒体预览 ──────────────────────────────────────────────────────

    [Fact]
    public void BuildNativeFilePreviewArgs_and_ReleaseArgs_preserve_fields_and_encode()
    {
        var previewArgs = WindowsBridge.BuildNativeFilePreviewArgs(
            path: "/var/data/report.pdf",
            name: "report.pdf",
            session: "sess-preview-1");

        Assert.Equal(3, previewArgs.Count);
        Assert.Equal("/var/data/report.pdf", previewArgs["path"]);
        Assert.Equal("report.pdf", previewArgs["name"]);
        Assert.Equal("sess-preview-1", previewArgs["session"]);

        var releaseArgs = WindowsBridge.BuildReleaseNativeFilePreviewArgs("sess-preview-1");
        var releaseEntry = Assert.Single(releaseArgs);
        Assert.Equal("session", releaseEntry.Key);
        Assert.Equal("sess-preview-1", releaseEntry.Value);

        var previewEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "getNativeFilePreview",
            WindowsBridge.PrepareArgs(previewArgs));
        AssertEncodedContainsUtf8(previewEncoded, "getNativeFilePreview");
        AssertEncodedContainsUtf8(previewEncoded, "/var/data/report.pdf");
        AssertEncodedContainsUtf8(previewEncoded, "sess-preview-1");

        var releaseEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "releaseNativeFilePreview",
            WindowsBridge.PrepareArgs(releaseArgs));
        AssertEncodedContainsUtf8(releaseEncoded, "releaseNativeFilePreview");
        AssertEncodedContainsUtf8(releaseEncoded, "sess-preview-1");
    }

    [Fact]
    public void ParseNativeFilePreview_parses_binary_media_and_text_payloads()
    {
        const string pdfJson = """
        {
          "kind": "pdf",
          "localPath": "C:\\cache\\preview\\report.pdf",
          "fileName": "report.pdf",
          "size": 2048576,
          "content": ""
        }
        """;
        using var pdfDoc = JsonDocument.Parse(pdfJson);
        var pdfDto = WindowsBridge.ParseNativeFilePreview(pdfDoc.RootElement);
        Assert.Equal("pdf", pdfDto.Kind);
        Assert.Equal("C:\\cache\\preview\\report.pdf", pdfDto.LocalPath);
        Assert.Equal("report.pdf", pdfDto.FileName);
        Assert.Equal(2048576L, pdfDto.Size);
        Assert.Equal("", pdfDto.Content);

        const string imageJson = """
        {
          "kind": "image",
          "localPath": "C:\\cache\\preview\\diagram.png",
          "fileName": "diagram.png",
          "size": 4096
        }
        """;
        using var imageDoc = JsonDocument.Parse(imageJson);
        var imageDto = WindowsBridge.ParseNativeFilePreview(imageDoc.RootElement);
        Assert.Equal("image", imageDto.Kind);
        Assert.Equal("C:\\cache\\preview\\diagram.png", imageDto.LocalPath);
        Assert.Equal("diagram.png", imageDto.FileName);
        Assert.Equal(4096L, imageDto.Size);
        Assert.Equal("", imageDto.Content);

        const string markdownJson = """
        {
          "kind": "markdown",
          "localPath": null,
          "fileName": "README.md",
          "size": 128,
          "content": "# Title\nBody text"
        }
        """;
        using var markdownDoc = JsonDocument.Parse(markdownJson);
        var markdownDto = WindowsBridge.ParseNativeFilePreview(markdownDoc.RootElement);
        Assert.Equal("markdown", markdownDto.Kind);
        Assert.Null(markdownDto.LocalPath);
        Assert.Equal("README.md", markdownDto.FileName);
        Assert.Equal(128L, markdownDto.Size);
        Assert.Equal("# Title\nBody text", markdownDto.Content);
    }

    [Fact]
    public void ParseNativeFilePreview_returns_empty_defaults_for_non_object_json()
    {
        using var arrayDoc = JsonDocument.Parse("[]");
        var arrayDto = WindowsBridge.ParseNativeFilePreview(arrayDoc.RootElement);
        Assert.Equal("", arrayDto.Kind);
        Assert.Null(arrayDto.LocalPath);
        Assert.Equal("", arrayDto.FileName);
        Assert.Equal(0L, arrayDto.Size);
        Assert.Equal("", arrayDto.Content);

        using var nullDoc = JsonDocument.Parse("null");
        var nullDto = WindowsBridge.ParseNativeFilePreview(nullDoc.RootElement);
        Assert.Equal("", nullDto.Kind);
        Assert.Null(nullDto.LocalPath);
        Assert.Equal("", nullDto.FileName);
        Assert.Equal(0L, nullDto.Size);
        Assert.Equal("", nullDto.Content);
    }

    // ── AI 智能体子页（渠道、插件、技能、Hermes 会话） ──────────────────────

    [Fact]
    public void BuildNativeAgentChannelsArgs_includes_optional_agentType()
    {
        var withoutType = WindowsBridge.BuildNativeAgentChannelsArgs(7);
        var single = Assert.Single(withoutType);
        Assert.Equal("agentId", single.Key);
        Assert.Equal(7, single.Value);

        var withType = WindowsBridge.BuildNativeAgentChannelsArgs(7, " openclaw ");
        Assert.Equal(2, withType.Count);
        Assert.Equal(7, withType["agentId"]);
        Assert.Equal("openclaw", withType["agentType"]);
    }

    [Fact]
    public void ParseNativeAgentChannels_supports_plain_array_items_wrapper_and_skips_missing_type()
    {
        const string plainArrayJson = """
        [
          { "type": "telegram", "enabled": true, "dmPolicy": "pairing", "accountId": "bot-main" },
          { "type": "discord", "enabled": false, "dmPolicy": "allowlist", "accountId": 42, "unavailable": true, "error": "upstream timeout" },
          { "enabled": true, "dmPolicy": "open", "accountId": "missing-type" },
          { "type": "", "enabled": true, "dmPolicy": "open", "accountId": "blank-type" },
          123
        ]
        """;
        using var plainDoc = JsonDocument.Parse(plainArrayJson);
        var plainItems = WindowsBridge.ParseNativeAgentChannels(plainDoc.RootElement);

        Assert.Equal(2, plainItems.Count);
        Assert.Equal("telegram", plainItems[0].Type);
        Assert.True(plainItems[0].Enabled);
        Assert.Equal("pairing", plainItems[0].DmPolicy);
        Assert.Equal("bot-main", plainItems[0].AccountId);
        Assert.False(plainItems[0].Unavailable);
        Assert.Equal("", plainItems[0].Error);

        Assert.Equal("discord", plainItems[1].Type);
        Assert.False(plainItems[1].Enabled);
        Assert.Equal("allowlist", plainItems[1].DmPolicy);
        Assert.Equal("42", plainItems[1].AccountId);
        Assert.True(plainItems[1].Unavailable);
        Assert.Equal("upstream timeout", plainItems[1].Error);

        const string wrappedJson = """
        {
          "items": [
            { "type": "slack", "enabled": true, "dmPolicy": "open", "accountId": "ws-1" },
            { "type": "" }
          ]
        }
        """;
        using var wrappedDoc = JsonDocument.Parse(wrappedJson);
        var wrappedItem = Assert.Single(WindowsBridge.ParseNativeAgentChannels(wrappedDoc.RootElement));
        Assert.Equal("slack", wrappedItem.Type);
        Assert.True(wrappedItem.Enabled);
        Assert.Equal("open", wrappedItem.DmPolicy);
        Assert.Equal("ws-1", wrappedItem.AccountId);

        using var invalidDoc = JsonDocument.Parse("""{"other": []}""");
        Assert.Empty(WindowsBridge.ParseNativeAgentChannels(invalidDoc.RootElement));
    }

    [Fact]
    public void BuildApproveNativeAgentChannelPairingArgs_handles_optional_accountId()
    {
        var withoutAccount = WindowsBridge.BuildApproveNativeAgentChannelPairingArgs(
            agentId: 7,
            channelType: " telegram ",
            code: " PAIR-01 ");
        Assert.Equal(3, withoutAccount.Count);
        Assert.Equal(7, withoutAccount["agentId"]);
        Assert.Equal("telegram", withoutAccount["channelType"]);
        Assert.Equal("PAIR-01", withoutAccount["code"]);
        Assert.False(withoutAccount.ContainsKey("accountId"));

        var blankAccount = WindowsBridge.BuildApproveNativeAgentChannelPairingArgs(
            agentId: 7,
            channelType: "telegram",
            code: "PAIR-01",
            accountId: "   ");
        Assert.False(blankAccount.ContainsKey("accountId"));

        var withAccount = WindowsBridge.BuildApproveNativeAgentChannelPairingArgs(
            agentId: 7,
            channelType: " telegram ",
            code: " PAIR-01 ",
            accountId: " acct-9 ");
        Assert.Equal(4, withAccount.Count);
        Assert.Equal("acct-9", withAccount["accountId"]);

        var encoded = WindowsBridge.Codec.EncodeMethodCall(
            "harmonyCompute/approveNativeAgentChannelPairing",
            WindowsBridge.PrepareArgs(withAccount));
        AssertEncodedContainsUtf8(encoded, "harmonyCompute/approveNativeAgentChannelPairing");
        AssertEncodedContainsUtf8(encoded, "acct-9");
    }

    [Fact]
    public void BuildNativeAgentPluginArgs_preserve_keys_default_limit_and_uppercase_taskID()
    {
        var searchDefault = WindowsBridge.BuildSearchNativeAgentPluginsArgs(3, "  web  ");
        Assert.Equal(3, searchDefault["agentId"]);
        Assert.Equal("web", searchDefault["keyword"]);
        Assert.Equal(20, searchDefault["limit"]);

        var searchCustom = WindowsBridge.BuildSearchNativeAgentPluginsArgs(3, "web", limit: 50);
        Assert.Equal(50, searchCustom["limit"]);

        var searchZero = WindowsBridge.BuildSearchNativeAgentPluginsArgs(3, "web", limit: 0);
        Assert.Equal(20, searchZero["limit"]);

        var searchNegative = WindowsBridge.BuildSearchNativeAgentPluginsArgs(3, "web", limit: -5);
        Assert.Equal(20, searchNegative["limit"]);

        var installArgs = WindowsBridge.BuildInstallNativeAgentPluginArgs(
            agentId: 3,
            package: " @scope/pkg ",
            version: " 1.2.0 ",
            taskId: " task-001 ");
        Assert.Equal(4, installArgs.Count);
        Assert.Equal(3, installArgs["agentId"]);
        Assert.Equal("@scope/pkg", installArgs["package"]);
        Assert.Equal("1.2.0", installArgs["version"]);
        Assert.True(installArgs.ContainsKey("taskID"));
        Assert.False(installArgs.ContainsKey("taskId"));
        Assert.Equal("task-001", installArgs["taskID"]);

        var operateArgs = WindowsBridge.BuildOperateNativeAgentPluginArgs(
            agentId: 3,
            pluginId: " plg-1 ",
            operate: " upgrade ",
            taskId: " task-002 ");
        Assert.Equal(4, operateArgs.Count);
        Assert.Equal(3, operateArgs["agentId"]);
        Assert.Equal("plg-1", operateArgs["pluginId"]);
        Assert.Equal("upgrade", operateArgs["operate"]);
        Assert.True(operateArgs.ContainsKey("taskID"));
        Assert.False(operateArgs.ContainsKey("taskId"));
        Assert.Equal("task-002", operateArgs["taskID"]);

        var searchEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "searchNativeAgentPlugins",
            WindowsBridge.PrepareArgs(searchCustom));
        AssertEncodedContainsUtf8(searchEncoded, "searchNativeAgentPlugins");

        var installEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "installNativeAgentPlugin",
            WindowsBridge.PrepareArgs(installArgs));
        AssertEncodedContainsUtf8(installEncoded, "installNativeAgentPlugin");
        AssertEncodedContainsUtf8(installEncoded, "taskID");

        var operateEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "operateNativeAgentPlugin",
            WindowsBridge.PrepareArgs(operateArgs));
        AssertEncodedContainsUtf8(operateEncoded, "operateNativeAgentPlugin");
        AssertEncodedContainsUtf8(operateEncoded, "taskID");
    }

    [Fact]
    public void BuildNativeAgentSkillArgs_preserve_keys_and_uppercase_taskID()
    {
        var searchArgs = WindowsBridge.BuildSearchNativeAgentSkillsArgs(5, " official ", " deploy ");
        Assert.Equal(3, searchArgs.Count);
        Assert.Equal(5, searchArgs["agentId"]);
        Assert.Equal("official", searchArgs["source"]);
        Assert.Equal("deploy", searchArgs["keyword"]);

        var toggleEnableArgs = WindowsBridge.BuildToggleNativeAgentSkillArgs(5, " docker-ops ", enabled: true);
        Assert.Equal(3, toggleEnableArgs.Count);
        Assert.Equal(5, toggleEnableArgs["agentId"]);
        Assert.Equal("docker-ops", toggleEnableArgs["name"]);
        Assert.Equal(true, toggleEnableArgs["enabled"]);

        var toggleDisableArgs = WindowsBridge.BuildToggleNativeAgentSkillArgs(5, " docker-ops ", enabled: false);
        Assert.Equal(false, toggleDisableArgs["enabled"]);

        var installArgs = WindowsBridge.BuildInstallNativeAgentSkillArgs(
            agentId: 5,
            source: " registry ",
            slug: " ops/skill-a ",
            taskId: " task-s1 ");
        Assert.Equal(4, installArgs.Count);
        Assert.Equal(5, installArgs["agentId"]);
        Assert.Equal("registry", installArgs["source"]);
        Assert.Equal("ops/skill-a", installArgs["slug"]);
        Assert.True(installArgs.ContainsKey("taskID"));
        Assert.False(installArgs.ContainsKey("taskId"));
        Assert.Equal("task-s1", installArgs["taskID"]);

        var uninstallArgs = WindowsBridge.BuildUninstallNativeAgentSkillArgs(5, " docker-ops ");
        Assert.Equal(2, uninstallArgs.Count);
        Assert.Equal(5, uninstallArgs["agentId"]);
        Assert.Equal("docker-ops", uninstallArgs["name"]);

        var searchEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "searchNativeAgentSkills",
            WindowsBridge.PrepareArgs(searchArgs));
        AssertEncodedContainsUtf8(searchEncoded, "searchNativeAgentSkills");

        var toggleEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "toggleNativeAgentSkill",
            WindowsBridge.PrepareArgs(toggleEnableArgs));
        AssertEncodedContainsUtf8(toggleEncoded, "toggleNativeAgentSkill");

        var installEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "installNativeAgentSkill",
            WindowsBridge.PrepareArgs(installArgs));
        AssertEncodedContainsUtf8(installEncoded, "installNativeAgentSkill");
        AssertEncodedContainsUtf8(installEncoded, "taskID");

        var uninstallEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "uninstallNativeAgentSkill",
            WindowsBridge.PrepareArgs(uninstallArgs));
        AssertEncodedContainsUtf8(uninstallEncoded, "uninstallNativeAgentSkill");
    }

    [Fact]
    public void ParseNativeAgentExtensions_handles_plugin_enabled_skill_disabled_and_id_fallbacks()
    {
        const string pluginsJson = """
        {
          "items": [
            {
              "pluginId": 101,
              "packageName": "pkg-alpha",
              "summary": "Alpha summary",
              "origin": "marketplace",
              "version": 2,
              "enabled": true
            },
            {
              "package": "pkg-beta",
              "name": "Beta Plugin",
              "description": "Beta desc",
              "source": "local",
              "version": "1.0.3",
              "enabled": false
            },
            {
              "slug": "slug-only",
              "disabled": false
            },
            {
              "name": "NameOnly",
              "enabled": true
            },
            {},
            "ignored"
          ]
        }
        """;
        using var pluginsDoc = JsonDocument.Parse(pluginsJson);
        var plugins = WindowsBridge.ParseNativeAgentExtensions(pluginsDoc.RootElement, pluginsMode: true);

        Assert.Equal(4, plugins.Count);

        Assert.Equal("101", plugins[0].Id);
        Assert.Equal("pkg-alpha", plugins[0].Name);
        Assert.Equal("pkg-alpha", plugins[0].Package);
        Assert.Equal("Alpha summary", plugins[0].Description);
        Assert.Equal("marketplace", plugins[0].Source);
        Assert.Equal("2", plugins[0].Version);
        Assert.True(plugins[0].Enabled);

        Assert.Equal("pkg-beta", plugins[1].Id);
        Assert.Equal("Beta Plugin", plugins[1].Name);
        Assert.Equal("pkg-beta", plugins[1].Package);
        Assert.Equal("Beta desc", plugins[1].Description);
        Assert.Equal("local", plugins[1].Source);
        Assert.Equal("1.0.3", plugins[1].Version);
        Assert.False(plugins[1].Enabled);

        Assert.Equal("slug-only", plugins[2].Id);
        Assert.Equal("slug-only", plugins[2].Name);
        Assert.Equal("slug-only", plugins[2].Slug);
        Assert.False(plugins[2].Enabled);

        Assert.Equal("NameOnly", plugins[3].Id);
        Assert.Equal("NameOnly", plugins[3].Name);
        Assert.True(plugins[3].Enabled);

        const string skillsJson = """
        [
          {
            "id": "sk-1",
            "name": "Skill One",
            "slug": "skill-one",
            "disabled": true,
            "uninstallable": true
          },
          {
            "slug": "skill-two",
            "package": "pkg-two",
            "name": "Skill Two",
            "disabled": false
          },
          {
            "name": "Skill Three"
          },
          {}
        ]
        """;
        using var skillsDoc = JsonDocument.Parse(skillsJson);
        var skills = WindowsBridge.ParseNativeAgentExtensions(skillsDoc.RootElement, pluginsMode: false);

        Assert.Equal(3, skills.Count);

        Assert.Equal("sk-1", skills[0].Id);
        Assert.Equal("Skill One", skills[0].Name);
        Assert.Equal("skill-one", skills[0].Slug);
        Assert.False(skills[0].Enabled);
        Assert.True(skills[0].Uninstallable);

        Assert.Equal("skill-two", skills[1].Id);
        Assert.Equal("Skill Two", skills[1].Name);
        Assert.Equal("pkg-two", skills[1].Package);
        Assert.True(skills[1].Enabled);
        Assert.False(skills[1].Uninstallable);

        Assert.Equal("Skill Three", skills[2].Id);
        Assert.Equal("Skill Three", skills[2].Name);
        Assert.True(skills[2].Enabled);
        Assert.False(skills[2].Uninstallable);

        using var invalidDoc = JsonDocument.Parse("{}");
        Assert.Empty(WindowsBridge.ParseNativeAgentExtensions(invalidDoc.RootElement, pluginsMode: true));
        Assert.Empty(WindowsBridge.ParseNativeAgentExtensions(invalidDoc.RootElement, pluginsMode: false));
    }

    [Fact]
    public void BuildGetTaskLogContentArgs_and_ParseTaskLogContent_handle_lines_and_status()
    {
        var args = WindowsBridge.BuildGetTaskLogContentArgs(" task-99 ", page: 0, pageSize: -1);
        Assert.Equal("task-99", args["taskId"]);
        Assert.Equal(1, args["page"]);
        Assert.Equal(200, args["pageSize"]);

        var encoded = WindowsBridge.Codec.EncodeMethodCall(
            "getTaskLogContent",
            WindowsBridge.PrepareArgs(args));
        AssertEncodedContainsUtf8(encoded, "getTaskLogContent");
        AssertEncodedContainsUtf8(encoded, "task-99");

        const string logJson = """
        {
          "lines": ["Pulling skill...", "Installed successfully"],
          "taskStatus": "Success",
          "totalLines": 2,
          "end": true
        }
        """;
        using var logDoc = JsonDocument.Parse(logJson);
        var dto = WindowsBridge.ParseTaskLogContent(logDoc.RootElement);
        Assert.Equal(2, dto.Lines.Count);
        Assert.Equal("Pulling skill...", dto.Lines[0]);
        Assert.Equal("Success", dto.TaskStatus);
        Assert.Equal(2, dto.TotalLines);
        Assert.True(dto.End);
        Assert.Equal("", dto.LoadError);

        const string errJson = """
        {
          "lines": [],
          "taskStatus": "",
          "totalLines": 0,
          "end": false,
          "loadError": "network timeout"
        }
        """;
        using var errDoc = JsonDocument.Parse(errJson);
        var errDto = WindowsBridge.ParseTaskLogContent(errDoc.RootElement);
        Assert.Equal("network timeout", errDto.LoadError);
        Assert.Empty(errDto.Lines);
    }

    [Fact]
    public void ParseNativeHermesSessions_supports_array_and_items_wrapper_and_skips_missing_id()
    {
        const string arrayJson = """
        [
          {
            "id": 99,
            "title": "Cluster Audit",
            "model": "model-a",
            "source": "web",
            "lastActive": "2026-12-24T08:00:00Z",
            "updatedAt": "2026-12-24T08:05:00Z",
            "messageCount": 14
          },
          {
            "id": "hs-2",
            "title": "Nightly Check",
            "model": "model-b",
            "source": "cli",
            "lastActive": "2026-12-23T22:00:00Z",
            "updatedAt": "2026-12-23T22:10:00Z",
            "messageCount": "7"
          },
          {
            "title": "Missing Id"
          },
          "non-object"
        ]
        """;
        using var arrayDoc = JsonDocument.Parse(arrayJson);
        var sessions = WindowsBridge.ParseNativeHermesSessions(arrayDoc.RootElement);

        Assert.Equal(2, sessions.Count);
        Assert.Equal("99", sessions[0].Id);
        Assert.Equal("Cluster Audit", sessions[0].Title);
        Assert.Equal("model-a", sessions[0].Model);
        Assert.Equal("web", sessions[0].Source);
        Assert.Equal("2026-12-24T08:00:00Z", sessions[0].LastActive);
        Assert.Equal("2026-12-24T08:05:00Z", sessions[0].UpdatedAt);
        Assert.Equal(14, sessions[0].MessageCount);

        Assert.Equal("hs-2", sessions[1].Id);
        Assert.Equal("Nightly Check", sessions[1].Title);
        Assert.Equal(7, sessions[1].MessageCount);

        const string wrappedJson = """
        {
          "items": [
            {
              "id": "hs-wrap",
              "title": "Wrapped Session",
              "model": "model-c",
              "source": "native",
              "lastActive": "2026-12-24T10:00:00Z",
              "updatedAt": "2026-12-24T10:01:00Z",
              "messageCount": 3
            }
          ]
        }
        """;
        using var wrappedDoc = JsonDocument.Parse(wrappedJson);
        var wrapped = Assert.Single(WindowsBridge.ParseNativeHermesSessions(wrappedDoc.RootElement));
        Assert.Equal("hs-wrap", wrapped.Id);
        Assert.Equal("Wrapped Session", wrapped.Title);
        Assert.Equal(3, wrapped.MessageCount);

        using var invalidDoc = JsonDocument.Parse("{}");
        Assert.Empty(WindowsBridge.ParseNativeHermesSessions(invalidDoc.RootElement));
    }

    [Fact]
    public void BuildRenameAndDeleteNativeHermesSessionArgs_trim_inputs_and_encode()
    {
        var renameArgs = WindowsBridge.BuildRenameNativeHermesSessionArgs(
            agentId: 9,
            id: " hs-1 ",
            title: " Deploy Runbook ");
        Assert.Equal(3, renameArgs.Count);
        Assert.Equal(9, renameArgs["agentId"]);
        Assert.Equal("hs-1", renameArgs["id"]);
        Assert.Equal("Deploy Runbook", renameArgs["title"]);

        var deleteArgs = WindowsBridge.BuildDeleteNativeHermesSessionArgs(
            agentId: 9,
            id: " hs-1 ");
        Assert.Equal(2, deleteArgs.Count);
        Assert.Equal(9, deleteArgs["agentId"]);
        Assert.Equal("hs-1", deleteArgs["id"]);

        var renameEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "harmonyCompute/renameNativeHermesSession",
            WindowsBridge.PrepareArgs(renameArgs));
        AssertEncodedContainsUtf8(renameEncoded, "harmonyCompute/renameNativeHermesSession");
        AssertEncodedContainsUtf8(renameEncoded, "Deploy Runbook");

        var deleteEncoded = WindowsBridge.Codec.EncodeMethodCall(
            "harmonyCompute/deleteNativeHermesSession",
            WindowsBridge.PrepareArgs(deleteArgs));
        AssertEncodedContainsUtf8(deleteEncoded, "harmonyCompute/deleteNativeHermesSession");
        AssertEncodedContainsUtf8(deleteEncoded, "hs-1");
    }

    // ── Ollama 域名绑定回读 ─────────────────────────────────────────────────

    [Fact]
    public void BuildNativeOllamaBindingArgs_uses_uppercase_appInstallID_and_encodes()
    {
        var args = WindowsBridge.BuildNativeOllamaBindingArgs(42);
        var entry = Assert.Single(args);
        Assert.Equal("appInstallID", entry.Key);
        Assert.False(args.ContainsKey("appInstallId"));
        Assert.Equal(42, entry.Value);

        var encoded = WindowsBridge.Codec.EncodeMethodCall(
            "getNativeOllamaBinding",
            WindowsBridge.PrepareArgs(args));
        AssertEncodedContainsUtf8(encoded, "getNativeOllamaBinding");
        AssertEncodedContainsUtf8(encoded, "appInstallID");
    }

    [Fact]
    public void ParseNativeOllamaBinding_handles_case_variants_and_allowIps_string_and_array()
    {
        const string uppercaseKeysJson = """
        {
          "domain": "ollama.example.test",
          "sslID": 12,
          "websiteID": 34,
          "allowIPs": "127.0.0.1, 10.0.0.0/24",
          "connUrl": "https://ollama.example.test"
        }
        """;
        using var upperDoc = JsonDocument.Parse(uppercaseKeysJson);
        var upperDto = WindowsBridge.ParseNativeOllamaBinding(upperDoc.RootElement);
        Assert.Equal("ollama.example.test", upperDto.Domain);
        Assert.Equal(12, upperDto.SslId);
        Assert.Equal(34, upperDto.WebsiteId);
        Assert.Equal("127.0.0.1, 10.0.0.0/24", upperDto.AllowIps);
        Assert.Equal("https://ollama.example.test", upperDto.ConnUrl);

        const string camelCaseAndArrayJson = """
        {
          "domain": "llm.example.test",
          "sslId": 56,
          "websiteId": 78,
          "allowIps": [" 127.0.0.1 ", "", "  ", "192.168.1.10", 999],
          "connURL": "http://127.0.0.1:11434"
        }
        """;
        using var camelDoc = JsonDocument.Parse(camelCaseAndArrayJson);
        var camelDto = WindowsBridge.ParseNativeOllamaBinding(camelDoc.RootElement);
        Assert.Equal("llm.example.test", camelDto.Domain);
        Assert.Equal(56, camelDto.SslId);
        Assert.Equal(78, camelDto.WebsiteId);
        Assert.Equal("127.0.0.1\n192.168.1.10", camelDto.AllowIps);
        Assert.Equal("http://127.0.0.1:11434", camelDto.ConnUrl);

        const string allowIpsArrayJson = """
        {
          "domain": "edge.example.test",
          "allowIPs": ["127.0.0.1", "10.0.0.2"]
        }
        """;
        using var allowIpsArrayDoc = JsonDocument.Parse(allowIpsArrayJson);
        var allowIpsArrayDto = WindowsBridge.ParseNativeOllamaBinding(allowIpsArrayDoc.RootElement);
        Assert.Equal("edge.example.test", allowIpsArrayDto.Domain);
        Assert.Null(allowIpsArrayDto.SslId);
        Assert.Null(allowIpsArrayDto.WebsiteId);
        Assert.Equal("127.0.0.1\n10.0.0.2", allowIpsArrayDto.AllowIps);
        Assert.Equal("", allowIpsArrayDto.ConnUrl);

        const string ipListArrayJson = """
        {
          "domain": "local.example.test",
          "ipList": ["127.0.0.1", "10.0.0.1"]
        }
        """;
        using var ipListArrayDoc = JsonDocument.Parse(ipListArrayJson);
        var ipListArrayDto = WindowsBridge.ParseNativeOllamaBinding(ipListArrayDoc.RootElement);
        Assert.Equal("127.0.0.1\n10.0.0.1", ipListArrayDto.AllowIps);

        const string ipListStringJson = """
        {
          "domain": "local.example.test",
          "ipList": "127.0.0.1"
        }
        """;
        using var ipListStringDoc = JsonDocument.Parse(ipListStringJson);
        var ipListStringDto = WindowsBridge.ParseNativeOllamaBinding(ipListStringDoc.RootElement);
        Assert.Equal("127.0.0.1", ipListStringDto.AllowIps);
    }

    [Fact]
    public void ParseNativeOllamaBinding_returns_empty_defaults_for_non_object_json()
    {
        using var arrayDoc = JsonDocument.Parse("[]");
        var arrayDto = WindowsBridge.ParseNativeOllamaBinding(arrayDoc.RootElement);
        Assert.Equal("", arrayDto.Domain);
        Assert.Null(arrayDto.SslId);
        Assert.Null(arrayDto.WebsiteId);
        Assert.Equal("", arrayDto.AllowIps);
        Assert.Equal("", arrayDto.ConnUrl);

        using var nullDoc = JsonDocument.Parse("null");
        var nullDto = WindowsBridge.ParseNativeOllamaBinding(nullDoc.RootElement);
        Assert.Equal("", nullDto.Domain);
        Assert.Null(nullDto.SslId);
        Assert.Null(nullDto.WebsiteId);
        Assert.Equal("", nullDto.AllowIps);
        Assert.Equal("", nullDto.ConnUrl);
    }

    private static void AssertEncodedContainsUtf8(byte[] encoded, string token)
    {
        Assert.NotEmpty(encoded);
        ReadOnlySpan<byte> haystack = encoded;
        ReadOnlySpan<byte> needle = Encoding.UTF8.GetBytes(token);
        Assert.True(
            haystack.IndexOf(needle) >= 0,
            $"Encoded MethodCall payload should contain '{token}'.");
    }
}
