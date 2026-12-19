using System.Text.Json;
using OnePanelNativeHost;
using Xunit;

namespace OnePanelNativeHost.Tests;

/// <summary>
/// 透明存储、脱敏诊断、快捷命令保存、脚本删除、主机诊断、应用锁/MFA 与 API 探测通道契约测试。
/// 覆盖载荷构造器键名、强类型 DTO 解析以及空/非法 JSON 分支的空安全处理。
/// </summary>
public class DiagnosticsBridgeContractTests
{
    [Fact]
    public void BuildDiagnosticBundleArgs_sets_default_format_and_optional_max_lines()
    {
        var defaultArgs = WindowsBridge.BuildDiagnosticBundleArgs();
        Assert.Equal("aiAgent", defaultArgs["format"]);
        Assert.False(defaultArgs.ContainsKey("maxLogLines"));

        var customArgs = WindowsBridge.BuildDiagnosticBundleArgs(maxLogLines: 200, format: "humanReadable");
        Assert.Equal("humanReadable", customArgs["format"]);
        Assert.Equal(200, customArgs["maxLogLines"]);

        var invalidMaxArgs = WindowsBridge.BuildDiagnosticBundleArgs(maxLogLines: 0, format: " ");
        Assert.Equal("aiAgent", invalidMaxArgs["format"]);
        Assert.False(invalidMaxArgs.ContainsKey("maxLogLines"));
    }

    [Fact]
    public void BuildSaveCommandArgs_distinguishes_create_and_update()
    {
        var createArgs = WindowsBridge.BuildSaveCommandArgs(null, "Cleanup", "rm -rf /tmp/x", groupID: 0);
        Assert.False(createArgs.ContainsKey("id"));
        Assert.Equal("Cleanup", createArgs["name"]);
        Assert.Equal("rm -rf /tmp/x", createArgs["command"]);
        Assert.Equal(0L, createArgs["groupID"]);
        Assert.Equal("command", createArgs["type"]);

        var updateArgs = WindowsBridge.BuildSaveCommandArgs(12L, "Status", "docker ps", groupID: 3L, type: "command");
        Assert.Equal(12L, updateArgs["id"]);
        Assert.Equal(3L, updateArgs["groupID"]);
    }

    [Fact]
    public void BuildDeleteScriptArgs_filters_non_positive_and_duplicate_ids()
    {
        var singleArgs = WindowsBridge.BuildDeleteScriptArgs(id: 7L);
        Assert.Equal(7L, singleArgs["id"]);
        Assert.False(singleArgs.ContainsKey("ids"));

        var batchArgs = WindowsBridge.BuildDeleteScriptArgs(ids: new long[] { 0, -1, 5, 5, 9 });
        Assert.False(batchArgs.ContainsKey("id"));
        var ids = Assert.IsType<List<long>>(batchArgs["ids"]);
        Assert.Equal(new long[] { 5, 9 }, ids);
    }

    [Fact]
    public void BuildProbePanelApiArgs_omits_blank_fields()
    {
        var emptyArgs = WindowsBridge.BuildProbePanelApiArgs();
        Assert.Empty(emptyArgs);

        var customArgs = WindowsBridge.BuildProbePanelApiArgs(
            serverId: "srv-1",
            url: "https://panel.example.test",
            apiKey: "TEST_TOKEN",
            panelType: "1panel",
            allowInsecureTls: true);
        Assert.Equal("srv-1", customArgs["serverId"]);
        Assert.Equal("https://panel.example.test", customArgs["url"]);
        Assert.Equal("TEST_TOKEN", customArgs["apiKey"]);
        Assert.Equal("1panel", customArgs["panelType"]);
        Assert.Equal(true, customArgs["allowInsecureTls"]);
    }

    [Fact]
    public void ParseStorageTransparencySummary_parses_partitions_and_details()
    {
        const string json = """
        {
          "totalBytes": 4096,
          "isWeb": false,
          "generatedAt": "2026-12-19T12:00:00Z",
          "partitions": [
            {
              "id": "credentialVault",
              "path": "Platform Secure Vault",
              "fileCount": 2,
              "totalBytes": 0,
              "clearable": false,
              "exportable": false,
              "encrypted": true,
              "includedInDiagnosticBundle": false,
              "details": { "configuredServerCount": 2, "neverExported": true }
            },
            {
              "id": "memoryQueryCache",
              "path": "RAM (in-process LRU)",
              "fileCount": 5,
              "totalBytes": 1024,
              "clearable": true,
              "exportable": false,
              "encrypted": false,
              "includedInDiagnosticBundle": false,
              "details": { "hits": 18, "misses": 6, "coalesced": 3, "hitRate": 0.75, "entries": 5 }
            },
            {
              "id": "tempAndExportCache",
              "path": "<app>/cache",
              "fileCount": 3,
              "totalBytes": 3072,
              "clearable": true,
              "exportable": false,
              "encrypted": false,
              "includedInDiagnosticBundle": false,
              "details": { "includes": ["updates", "kenpanel_preview_viewer"] }
            }
          ]
        }
        """;

        using var doc = JsonDocument.Parse(json);
        var dto = WindowsBridge.ParseStorageTransparencySummary(doc.RootElement);

        Assert.Equal(4096L, dto.TotalBytes);
        Assert.False(dto.IsWeb);
        Assert.Equal(3, dto.Partitions.Count);

        var vault = dto.Partitions[0];
        Assert.Equal("credentialVault", vault.Id);
        Assert.True(vault.Encrypted);
        Assert.False(vault.Clearable);
        Assert.False(vault.IncludedInDiagnosticBundle);
        Assert.Equal("true", vault.GetDetail("neverExported"));

        var cache = dto.Partitions[1];
        Assert.True(cache.Clearable);
        Assert.Equal("18", cache.GetDetail("hits"));
        Assert.Equal("3", cache.GetDetail("coalesced"));
        Assert.Equal("0.75", cache.GetDetail("hitRate"));

        var temp = dto.Partitions[2];
        Assert.Equal(2, temp.Includes.Count);
        Assert.Equal("updates", temp.Includes[0]);
    }

    [Fact]
    public void ParseDiagnosticSummary_and_bundle_dto_parse_valid_and_empty_inputs()
    {
        const string json = """
        {
          "latestErrorId": "ERR-1234",
          "errorCount": 1,
          "breadcrumbCount": 1,
          "maxErrors": 30,
          "maxBreadcrumbs": 50,
          "logLevel": "info",
          "levelLocked": true,
          "errors": [
            {
              "id": "ERR-1234",
              "timestamp": "2026-12-19T12:00:00Z",
              "packageName": "core.network",
              "summary": "timeout talking to panel",
              "stackFrames": ["frame1", "frame2"]
            }
          ],
          "breadcrumbs": [
            {
              "timestamp": "2026-12-19T11:59:59Z",
              "category": "nav",
              "action": "open_page",
              "detail": "/settings"
            }
          ]
        }
        """;

        using var doc = JsonDocument.Parse(json);
        var summary = WindowsBridge.ParseDiagnosticSummary(doc.RootElement);
        Assert.Equal("ERR-1234", summary.LatestErrorId);
        Assert.Equal(1, summary.ErrorCount);
        Assert.Equal(30, summary.MaxErrors);
        Assert.Equal(50, summary.MaxBreadcrumbs);
        Assert.True(summary.LevelLocked);
        var err = Assert.Single(summary.Errors);
        Assert.Equal("core.network", err.PackageName);
        Assert.Equal(2, err.StackFrames.Count);
        var crumb = Assert.Single(summary.Breadcrumbs);
        Assert.Equal("/settings", crumb.Detail);

        using var exportDoc = JsonDocument.Parse("""
        {
          "success": true,
          "wasCancelled": false,
          "privateFallbackUsed": true,
          "displayName": "diag.txt",
          "filePath": "<private>/diag.txt",
          "latestErrorId": "ERR-1234"
        }
        """);
        var exportDto = WindowsBridge.ParseDiagnosticBundleExport(exportDoc.RootElement);
        Assert.True(exportDto.Success);
        Assert.True(exportDto.PrivateFallbackUsed);
        Assert.Equal("diag.txt", exportDto.DisplayName);

        using var arrayDoc = JsonDocument.Parse("[]");
        var emptySummary = WindowsBridge.ParseDiagnosticSummary(arrayDoc.RootElement);
        Assert.Null(emptySummary.LatestErrorId);
        Assert.Empty(emptySummary.Errors);
        Assert.Empty(emptySummary.Breadcrumbs);
    }

    [Fact]
    public void ParseHostDiagnostics_handles_object_and_string_summaries()
    {
        using var objDoc = JsonDocument.Parse("""
        {
          "success": true,
          "summary": { "cpuCount": 4, "os": "linux" },
          "goroutines": "goroutine 1 [running]"
        }
        """);
        var objDto = WindowsBridge.ParseHostDiagnostics(objDoc.RootElement);
        Assert.True(objDto.Success);
        Assert.Equal("4", objDto.SummaryFields["cpuCount"]);
        Assert.Equal("linux", objDto.SummaryFields["os"]);
        Assert.Equal("goroutine 1 [running]", objDto.Goroutines);

        using var strDoc = JsonDocument.Parse("""
        {
          "success": true,
          "summary": "healthy"
        }
        """);
        var strDto = WindowsBridge.ParseHostDiagnostics(strDoc.RootElement);
        Assert.True(strDto.Success);
        Assert.Equal("healthy", strDto.SummaryText);
        Assert.Null(strDto.Goroutines);
    }

    [Fact]
    public void ParseAppLock_Mfa_and_Probe_handle_nullables_safely()
    {
        using var lockDoc = JsonDocument.Parse("""
        {
          "success": true,
          "state": {
            "enabled": true,
            "lockOnAppOpen": true,
            "lockOnProtectedModule": false,
            "relockAfterMinutes": 5,
            "protectedModuleIds": ["terminal", "files"],
            "supported": true,
            "unlocked": false
          }
        }
        """);
        var updateDto = WindowsBridge.ParseAppLockUpdateResult(lockDoc.RootElement);
        Assert.True(updateDto.Success);
        Assert.NotNull(updateDto.State);
        Assert.True(updateDto.State!.Enabled);
        Assert.Equal(5, updateDto.State.RelockAfterMinutes);
        Assert.Equal(2, updateDto.State.ProtectedModuleIds.Count);

        using var mfaDoc = JsonDocument.Parse("""
        {
          "success": true,
          "serverId": "srv-1",
          "requiresSessionLogin": true,
          "mfaEnabled": null,
          "mfaInterval": null,
          "error": "session expired"
        }
        """);
        var mfaDto = WindowsBridge.ParseMfaStatus(mfaDoc.RootElement);
        Assert.True(mfaDto.Success);
        Assert.True(mfaDto.RequiresSessionLogin);
        Assert.Null(mfaDto.MfaEnabled);
        Assert.Null(mfaDto.MfaInterval);
        Assert.Equal("session expired", mfaDto.Error);

        using var probeDoc = JsonDocument.Parse("""
        {
          "success": true,
          "error": null,
          "operatingSystem": "linux/amd64",
          "responseTimeMs": 42
        }
        """);
        var probeDto = WindowsBridge.ParsePanelApiProbeResult(probeDoc.RootElement);
        Assert.True(probeDto.Success);
        Assert.Null(probeDto.Error);
        Assert.Equal("linux/amd64", probeDto.OperatingSystem);
        Assert.Equal(42, probeDto.ResponseTimeMs);
    }

    [Fact]
    public void FormatByteSize_formats_common_units()
    {
        Assert.Equal("0 B", WindowsBridge.FormatByteSize(-10));
        Assert.Equal("512 B", WindowsBridge.FormatByteSize(512));
        Assert.Equal("2.0 KB", WindowsBridge.FormatByteSize(2048));
        Assert.Equal("1.50 MB", WindowsBridge.FormatByteSize(1572864));
    }
}
