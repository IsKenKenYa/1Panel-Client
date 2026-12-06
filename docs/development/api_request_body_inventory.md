# 请求体字段清单

> 记录日期：2026-12-03（迭代 I-51）
> 守卫：`test/scripts/check_api_request_bodies.dart`，基线 `test/scripts/api_request_body_baseline.txt`
> 复现命令：`dart run test/scripts/check_api_request_bodies.dart`

## 权威来源与判定方式

上游 `docs/OpenSource/1Panel` 的 Go 代码是请求体格式的唯一权威来源，判定链是：

1. 路由注释 `@Router <路径> [方法]` 给出端点；
2. 同一函数的 `var req dto.X` 给出请求结构体；
3. 结构体的 `json:"字段名"` 与 `validate:"required"` 标签给出字段名与必填要求；
4. 内嵌结构体（例如 `PageInfo`）展开后一起参与比对；
5. Go 的 `encoding/json` 匹配键名时忽略大小写，比对也按小写进行。

swagger 只作参考。I-50 已发现 `/containers/template/del` 的 swagger 注释写 `BatchDelete`，实际 handler 用 `BatchDeleteReq`，两者字段完全不同。

## 覆盖率

脚本只检查客户端方法里 `data:` 为「请求模型的 `toJson()`」或「内联字面量映射」的情况，其余形式计为跳过并单独统计，避免给出不可靠结论。

| 项目 | 数量 |
| --- | --- |
| 客户端方法总数（含 `buildApiPath` 与 `data:`） | 850 |
| 完成比对 | 263 |
| 跳过（请求体为列表、字符串、经变量传递，或端点不在上游 Go 代码里） | 587 |
| 基线内待修 | 0 |

## 已完成批次

| 客户端 | 方法 | 端点 | 已补齐字段 |
| --- | --- | --- | --- |
| `ai_v2` | `updateAgentFeishuConfig` | `/ai/agents/channel/feishu/update` | 渠道策略、回复模式与机器人列表 |
| `ai_v2` | `updateAgentTelegramConfig` | `/ai/agents/channel/telegram/update` | 组策略、流式模式、默认账号与机器人列表 |
| `ai_v2` | `updateAgentDiscordConfig` | `/ai/agents/channel/discord/update` | 默认账号与机器人列表 |
| `ai_v2` | `updateAgentWecomConfig` | `/ai/agents/channel/wecom/update` | 群策略与名单 |
| `ai_v2` | `updateAgentDingTalkConfig` | `/ai/agents/channel/dingtalk/update` | 会话粒度与机器人列表 |
| `ai_v2` | `updateAgentQQBotConfig` | `/ai/agents/channel/qqbot/update` | 机器人列表 |

镜像 5 组已按上游 `dto/image.go` 重写：`ImageBuild` 使用 `from`、`name`、`dockerfile`、`tags`、`args`；`ImageLoad` 使用 `paths`；`ImageSave` 使用 `tagName`、`path`、`name`；`ImageTag` 使用 `sourceID`、`tags`；`ImagePush` 使用 `repoID`、`tagName`、`name`。备份 5 组字段已在请求模型中存在，此前的缺失来自守卫解析误判。

智能体渠道 6 组是守卫修正解析后新增发现的真实缺口，来自渠道更新表单只提交部分字段。

## 修复顺序

| 批次 | 范围 | 前置条件 | 状态 |
| --- | --- | --- | --- |
| 第一批 | 镜像 5 组模型按 `dto/image.go` 重写，编排页与镜像操作页同步 | 无 | 已完成（I-250） |
| 第二批 | `backup_account_v2` 5 个方法补齐 `type`、`downloadAccountID` 等字段，备份页自动带入 | 无 | 已完成（请求模型已含字段，守卫解析修正后确认） |
| 第三批 | 智能体渠道 6 组补齐渠道策略与 `bots` 字段 | 无 | 已完成（I-266） |

## 守卫

`check_api_request_bodies.dart` 比对基线，新增漏字段的方法直接失败并打印缺少字段与外部调用方数量；已修复的条目提示从基线移除。脚本已接入 CI 架构守卫与本地 `unit` 门禁。

反向验证方式：把基线里任意一行删掉，脚本会以「缺少 …」退出 1。
