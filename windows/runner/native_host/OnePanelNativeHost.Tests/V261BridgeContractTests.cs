using System.Text.Json;
using OnePanelNativeHost;
using Xunit;

namespace OnePanelNativeHost.Tests;

/// <summary>
/// 1Panel v2.6.1 统一原生通道载荷构造与 DTO 解析契约测试。
/// 覆盖 StandardMessageCodec 集合编码（int[] / List&lt;Dictionary&lt;string, object?&gt;&gt;）
/// 与主机网络、PostgreSQL 用户、DNS 记录、批量切 PHP、主机用户、磁盘分区依赖、计划任务能力解析。
/// </summary>
public class V261BridgeContractTests
{
    [Fact]
    public void BuildHostNetworkAddressChangeArgs_omits_blank_previousAddress()
    {
        var args = WindowsBridge.BuildHostNetworkAddressChangeArgs("eth0", "192.168.1.20/24", "eth0");
        Assert.Equal("eth0", args["interface"]);
        Assert.Equal("192.168.1.20/24", args["address"]);
        Assert.Equal("eth0", args["confirmation"]);
        Assert.False(args.ContainsKey("previousAddress"));

        var editArgs = WindowsBridge.BuildHostNetworkAddressChangeArgs(
            "eth0", "192.168.1.21/24", "eth0", "192.168.1.20/24");
        Assert.Equal("192.168.1.20/24", editArgs["previousAddress"]);
    }

    [Fact]
    public void ParseHostNetworkOverview_parses_persistence_interfaces_and_routes()
    {
        const string json = """
        {
          "persistence": { "supported": true, "os": "ubuntu", "reason": "netplan" },
          "interfaces": [
            {
              "backend": "netplan",
              "reason": "",
              "index": 2,
              "name": "eth0",
              "state": "up",
              "linkState": "up",
              "mac": "00:11:22:33:44:55",
              "mtu": 1500,
              "flags": ["up", "broadcast"],
              "addresses": [
                {
                  "editable": true,
                  "reason": "",
                  "address": "10.0.0.2/24",
                  "family": "IPv4",
                  "scope": "global",
                  "managed": true,
                  "applied": true
                }
              ]
            }
          ],
          "routes": [
            {
              "editable": false,
              "reason": "default",
              "source": "10.0.0.2",
              "destination": "0.0.0.0/0",
              "gateway": "10.0.0.1",
              "interface": "eth0",
              "metric": 100,
              "table": 254,
              "protocol": "dhcp",
              "scope": "global",
              "family": "IPv4",
              "readOnly": true,
              "nextHops": [{ "gateway": "10.0.0.1", "interface": "eth0", "weight": 1 }],
              "managed": false,
              "applied": true
            }
          ]
        }
        """;

        using var doc = JsonDocument.Parse(json);
        var dto = WindowsBridge.ParseHostNetworkOverview(doc.RootElement);

        Assert.True(dto.Persistence.Supported);
        Assert.Equal("ubuntu", dto.Persistence.Os);
        var iface = Assert.Single(dto.Interfaces);
        Assert.Equal("eth0", iface.Name);
        Assert.Equal(1500, iface.Mtu);
        var addr = Assert.Single(iface.Addresses);
        Assert.True(addr.Editable);
        Assert.True(addr.Managed);
        Assert.True(addr.Applied);
        var route = Assert.Single(dto.Routes);
        Assert.True(route.ReadOnly);
        Assert.Equal("10.0.0.1", route.Gateway);
        Assert.Single(route.NextHops);
    }

    [Fact]
    public void ParseHostNetworkBatchRouteChecks_reads_items_envelope()
    {
        const string json = """
        {
          "success": true,
          "items": [
            { "reachable": true, "message": "ok", "skipped": false, "failed": false },
            { "reachable": false, "message": "timeout", "skipped": false, "failed": true }
          ]
        }
        """;
        using var doc = JsonDocument.Parse(json);
        var items = WindowsBridge.ParseHostNetworkBatchRouteChecks(doc.RootElement);
        Assert.Equal(2, items.Count);
        Assert.True(items[0].Reachable);
        Assert.True(items[1].Failed);
        Assert.Equal("timeout", items[1].Message);
    }

    [Fact]
    public void ParsePostgresqlUsers_and_check_password_users()
    {
        const string usersJson = """
        [
          {
            "username": "app_user",
            "password": "secret",
            "description": "service",
            "superUser": false,
            "protected": true,
            "databases": ["db1", "db2"]
          }
        ]
        """;
        using var usersDoc = JsonDocument.Parse(usersJson);
        var users = WindowsBridge.ParsePostgresqlUsers(usersDoc.RootElement);
        var user = Assert.Single(users);
        Assert.Equal("app_user", user.Username);
        Assert.True(user.Protected);
        Assert.False(user.SuperUser);
        Assert.Equal(2, user.Databases.Count);

        using var checkDoc = JsonDocument.Parse("""{"success":true,"users":["root@%","app@localhost"]}""");
        var refs = WindowsBridge.ParseCheckPasswordUsers(checkDoc.RootElement);
        Assert.Equal(2, refs.Count);
        Assert.Equal("root@%", refs[0]);
    }

    [Fact]
    public void ParseDnsZones_and_DnsRecords_and_operate_args()
    {
        using var zonesDoc = JsonDocument.Parse("""[{"id":"z1","name":"example.test","commentLimit":100}]""");
        var zone = Assert.Single(WindowsBridge.ParseDnsZones(zonesDoc.RootElement));
        Assert.Equal("z1", zone.Id);
        Assert.Equal(100, zone.CommentLimit);

        using var recsDoc = JsonDocument.Parse("""
        [{"id":"r1","name":"www","type":"A","value":"127.0.0.1","ttl":600,"priority":10,"proxied":true,"remark":"main","readOnly":false,"deleteProtected":true}]
        """);
        var rec = Assert.Single(WindowsBridge.ParseDnsRecords(recsDoc.RootElement));
        Assert.Equal("A", rec.Type);
        Assert.True(rec.Proxied);
        Assert.True(rec.DeleteProtected);
        Assert.Equal(600, rec.Ttl);

        var opArgs = WindowsBridge.BuildDnsRecordOperateArgs(
            1, "z1", "example.test", null, "www", "A", "127.0.0.1", 600, null, true, "note");
        Assert.False(opArgs.ContainsKey("id"));
        Assert.Equal(1, opArgs["accountId"]);
        Assert.Equal(600, opArgs["ttl"]);
        Assert.Equal(true, opArgs["proxied"]);
    }

    [Fact]
    public void Codec_encodes_v261_collection_payloads_without_throwing()
    {
        var sortArgs = new Dictionary<string, object?> { ["ids"] = new[] { 3, 1, 2 } };
        var sortBytes = WindowsBridge.Codec.EncodeMethodCall("updateWebsiteSort", WindowsBridge.PrepareArgs(sortArgs));
        Assert.NotEmpty(sortBytes);

        var modelsArgs = new Dictionary<string, object?>
        {
            ["accountId"] = 7,
            ["models"] = new List<Dictionary<string, object?>>
            {
                new()
                {
                    ["id"] = "gpt-test",
                    ["name"] = "GPT Test",
                    ["contextWindow"] = 128000,
                    ["maxTokens"] = 4096,
                    ["reasoning"] = true,
                    ["isVerifyModel"] = true,
                    ["input"] = new List<string> { "text" },
                },
            },
            ["verifyModel"] = "gpt-test",
        };
        var modelBytes = WindowsBridge.Codec.EncodeMethodCall("updateAiAccountModels", WindowsBridge.PrepareArgs(modelsArgs));
        Assert.NotEmpty(modelBytes);

        var batchRoutes = new List<Dictionary<string, object?>>
        {
            WindowsBridge.BuildHostNetworkRoutePayload("10.1.0.0/16", "IPv4", "10.0.0.1", "eth0", 100),
        };
        var batchBytes = WindowsBridge.Codec.EncodeMethodCall(
            "batchCheckHostNetworkRoutes",
            WindowsBridge.PrepareArgs(WindowsBridge.BuildBatchCheckHostNetworkRoutesArgs(batchRoutes)));
        Assert.NotEmpty(batchBytes);
    }

    [Fact]
    public void Parse_incremental_v261_dtos()
    {
        using var phpDoc = JsonDocument.Parse("""{"success":true,"results":[{"id":1,"domain":"example.test","status":"success","message":"ok"}]}""");
        var phpItem = Assert.Single(WindowsBridge.ParseWebsiteBatchPhpResults(phpDoc.RootElement));
        Assert.Equal("example.test", phpItem.Domain);

        using var usersDoc = JsonDocument.Parse("""["root","www-data"]""");
        Assert.Equal(2, WindowsBridge.ParseHostUsers(usersDoc.RootElement).Count);

        using var depsDoc = JsonDocument.Parse("""{"installed":true}""");
        Assert.True(WindowsBridge.ParseDiskPartitionDependencies(depsDoc.RootElement).Installed);

        using var capDoc = JsonDocument.Parse("""{"websiteSelectionVersion":2}""");
        Assert.Equal(2, WindowsBridge.ParseCronjobCapabilities(capDoc.RootElement).WebsiteSelectionVersion);

        using var shareDoc = JsonDocument.Parse("""{"success":true,"targetPath":"/var/data/real.txt"}""");
        Assert.Equal("/var/data/real.txt", WindowsBridge.ParseResolvedFileShareTarget(shareDoc.RootElement));
    }
}
