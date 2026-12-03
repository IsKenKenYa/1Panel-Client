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
| 客户端方法总数（含 `buildApiPath` 与 `data:`） | 986 |
| 完成比对 | 227 |
| 跳过（请求体为列表、字符串、经变量传递，或端点不在上游 Go 代码里） | 757 |
| 基线内待修 | 19 |

## 待修清单

「外部调用方」是 `lib/api/v2` 之外出现该方法名的次数，用于判断是否仍在业务路径里。

| 客户端 | 方法 | 端点 | 缺少的必填字段 | 外部调用方 | 初步判定 |
| --- | --- | --- | --- | --- | --- |
| `file_v2` | `convertFileLog` | `/files/convert/log` | `page`、`pageSize` | 0 | 无调用方，优先删除或补齐 |
| `container_v2` | `updateDockerIpv6Option` | `/containers/ipv6option/update` | `ip6Tables` | 0 | 已处理（I-108）：确认只有一处服务包装、没有任何业务调用方，方法与包装一并删除 |
| `container_v2` | `buildImage` | `/containers/image/build` | `from`、`name` | 7 | 模型字段整体不符，需要重写 |
| `container_v2` | `loadImage` | `/containers/image/load` | `paths` | 8 | 模型用 `filePath`，上游要 `paths` 数组 |
| `container_v2` | `pushImage` | `/containers/image/push` | `repoID`、`tagName`、`name` | 8 | 模型字段整体不符 |
| `container_v2` | `saveImage` | `/containers/image/save` | `tagName`、`path`、`name` | 9 | 模型字段整体不符 |
| `container_v2` | `tagImage` | `/containers/image/tag` | `sourceID`、`tags` | 9 | 模型字段整体不符 |
| `toolbox_v2` | `updateDeviceConf` | `/toolbox/device/update/conf` | `key` | 3 | 已处理（I-78）：模型改为 `{key, value}`，主机名、DNS、NTP 三项按各自键名逐条提交；交换分区移出该表单 |
| `toolbox_v2` | `updateDeviceSwap` | `/toolbox/device/update/swap` | `path` | 3 | 已处理（I-79）：请求体改为 `SwapHelper{path, size, used, isNew, taskID}`，界面按条目编辑大小，新建条目可填路径 |
| `toolbox_v2` | `updateFail2ban` | `/toolbox/fail2ban/update` | `key` | 3 | 已处理（I-77）：模型改为 `{key, value}`，服务按变更项逐条提交，启停改走 `operate` |
| `user_v2` | `login` | `/core/auth/login` | `name`、`language` | 7 | 已核实为旧实现：整个 `user_v2.dart` 在 `lib/` 里没有引用，且它用的 `/users/current` 在上游 Go 路由里不存在（上游只有 `/core/auth/current`） |
| `user_v2` | `mfaLogin` | `/core/auth/mfalogin` | `sessionId`、`code` | 7 | 同上 |
| `ai_v2` | `verifyAgentAccount` | `/ai/accounts/verify` | `apiType` | 1 | 需补齐字段 |
| `database_v2` | `deleteDatabase` | `/databases/del` | `type`、`database` | 9 | 已处理（I-75）：改为按类型分派到三个删除端点，请求体带 `id`、`type`、`database` |
| `backup_account_v2` | `backupSystemData` | `/backups/backup` | `type` | 2 | 需补齐字段 |
| `backup_account_v2` | `recoverSystemData` | `/backups/recover` | `downloadAccountID`、`type` | 2 | 需补齐字段 |
| `backup_account_v2` | `recoverSystemDataFromUpload` | `/backups/recover/byupload` | `downloadAccountID`、`type` | 1 | 需补齐字段 |
| `backup_account_v2` | `downloadBackupRecord` | `/backups/record/download` | `downloadAccountID`、`fileDir`、`fileName` | 3 | 需补齐字段 |
| `backup_account_v2` | `searchBackupRecords` | `/backups/record/search` | `type`、`page`、`pageSize` | 3 | 需补齐字段 |
| `docker_v2` | `buildImage` | `/containers/image/build` | `from`、`name` | 7 | 与 `container_v2` 同一模型，一并修 |
| `docker_v2` | `loadImage` | `/containers/image/load` | `paths` | 8 | 同上 |
| `docker_v2` | `saveImage` | `/containers/image/save` | `tagName`、`path`、`name` | 9 | 同上 |
| `docker_v2` | `tagImage` | `/containers/image/tag` | `sourceID`、`tags` | 9 | 同上 |
| `docker_v2` | `pushImage` | `/containers/image/push` | `repoID`、`tagName`、`name` | 8 | 同上 |

镜像相关 5 组（`container_v2` 与 `docker_v2` 各一份）合计 10 条，全部来自同一批模型类（`container_image_models.dart` 的 `ImageBuild`、`ImageLoad`、`ImageSave`、`ImageTag`、`ImagePush`）。这些模型的字段与上游 `dto/image.go` 的结构体属于两套不同定义，按原样发出去会被上游的 `validate:"required"` 拦下。

## 修复顺序

| 批次 | 范围 | 前置条件 | 状态 |
| --- | --- | --- | --- |
| 第一批 | 镜像 5 组模型按 `dto/image.go` 重写，`container_v2` 与 `docker_v2` 同步 | 需要确认编排页现有表单字段与上游字段的对应关系 | 待核对 |
| 第二批 | 删除 `user_v2.dart` 与 `user_models.dart`（后者只被它引用，13 个类是孤立模型） | `lib/api/v2/user_v2.dart` 有在途改动，等提交后再删 | 等待 |
| 第三批 | `backup_account_v2` 5 个方法补齐 `type`、`downloadAccountID` 等字段 | 需要确认备份页面的参数来源 | 待核对 |
| 第四批 | `toolbox_v2` 3 个方法与 `database_v2`、`ai_v2` 各 1 个方法补齐字段 | 无 | 待核对 |
| 第五批 | `file_v2.convertFileLog` 删除或补齐 | 确认无调用方 | 待核对 |

## 守卫

`check_api_request_bodies.dart` 比对基线，新增漏字段的方法直接失败并打印缺少字段与外部调用方数量；已修复的条目提示从基线移除。脚本已接入 CI 架构守卫与本地 `unit` 门禁。

反向验证方式：把基线里任意一行删掉，脚本会以「缺少 …」退出 1。
