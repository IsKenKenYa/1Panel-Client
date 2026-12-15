# 重复端点清单

> 记录日期：2026-12-04（迭代 I-110）
> 守卫：`test/scripts/check_duplicate_endpoints.dart`，基线 `test/scripts/duplicate_endpoint_baseline.txt`
> 复现命令：`dart run test/scripts/check_duplicate_endpoints.dart`

## 判定口径

扫描 `lib/api/v2/*.dart`，提取每个 `buildApiPath('…')` 的路径。同一个路径出现在两个及以上客户端文件里，计为一条重复端点。基线只允许下调，新出现的重复会被门禁拦下。

当前状态：**0 个端点重复**，基线为空。按原因分四类。I-111 删除编排相关的 6 个重复端点（79 → 73），I-112 删除日志客户端的 5 个跨模块端点（73 → 68），I-114 删除分组客户端的 3 个重复端点（68 → 65），I-115 删除进程客户端的 4 个 supervisor 重复端点（65 → 61），I-116 删除分组客户端里属于定时任务、文件、网站模块的 3 个端点（61 → 58），I-119 删除容器客户端的 1 个卷删除端点（58 → 57），后续批次继续下调；I-168 删除 `setting_v2` 里归备份模块的 `/backups/del` 与归仪表盘的 `/dashboard/base/os`（43 → 41）；I-178 删除 `app_v2` 里与 `ai_v2` 重复的配对批准端点（41 → 40）；I-204 删除 `ssh_v2` 里的 `/settings/ssh`（39 → 38）；I-210 删除 `ssl_v2` 里的三个系统证书端点，归设置客户端唯一持有（38 → 35）；I-211 删除终端客户端的两个设置端点和升级客户端整个文件，重复端点 35 降到 30；I-212 删除设置客户端的应用商店配置两方法，归应用客户端唯一持有（30 → 28）；I-213 删除文件客户端的七个容器文件端点，归容器客户端唯一持有（28 → 21）；I-214 删除未适配的用户客户端与其模型文件，认证生命周期副本随客户端一起移除（21 → 17）；I-215 删除定时任务客户端的告警任务列表方法与命令客户端的四个脚本方法，分别归告警客户端与脚本库客户端（17 → 14）；I-217 删除设置客户端的两个监控设置方法，归监控客户端唯一持有（14 → 12）；I-218 删除 AI 客户端的 GPU 选项与检索方法，AI GPU 页面与原生读通道改用监控仓库（12 → 10）；I-219 设置客户端的四个本地 SSH 连接方法与 SSH 客户端里重复的 fail2ban 方法删除，分别归 SSH 客户端与工具箱客户端（10 → 6）；I-220 删除设置客户端的备份选项方法与文件客户端的备份文件检索方法，归备份模块唯一持有（6 → 4）；I-221 删除文件客户端的系统日志文件列表方法、命令客户端的脚本选项方法与认证客户端的登录设置方法，分别归日志客户端、定时任务客户端与设置客户端（4 → 0）。

## 一、历史遗留的重复实现

| 端点 | 客户端 | 说明 |
| --- | --- | --- |
| `/core/auth/captcha`、`/core/auth/login`、`/core/auth/logout`、`/core/auth/mfalogin` | `auth_v2` 与 `user_v2` | `user_v2` 是旧认证实现，在 `lib/` 里没有引用，等待删除（受在途改动阻塞） |
| `/core/auth/setting` | `auth_v2`、`setting_v2`、`user_v2` | 三处各写一份，随 `user_v2` 删除减为两处 |

这一类应当直接删除旧实现，不做兼容。

## 二、聚合型客户端多写了别的模块的端点

| 客户端 | 多写的端点 | 更合适的归属 |
| --- | --- | --- |
| `setting_v2` | `/core/settings/ssl/*`、`/hosts/monitor/setting*`、`/settings/ssh/*`、`/core/settings/terminal/*`、`/core/settings/upgrade*`、`/core/settings/apps/store/*`、`/dashboard/base/os`、`/backups/del`、`/backups/options` | 分别归 `ssl_v2`、`monitor_v2`、`ssh_v2`、`terminal_v2`、`update_v2`、`app_v2`、`dashboard_v2`、`backup_account_v2` |
| `file_v2` | `/containers/files/*`、`/containers/daemonjson/file`、`/logs/system/files`、`/backups/search/files`、`/files/user/group` | 容器内文件归 `container_v2`，系统日志文件归 `logs_v2`，备份目录搜索归 `backup_account_v2` |

这一类要改调用方，工作量比第一类大，按模块分批处理。

## 三、跨模块复用的端点

| 端点组 | 客户端 | 说明 |
| --- | --- | --- |
| `/containers/image*`（9 个） | `container_v2` 与 `docker_v2` | 两端都有调用方，归属见 T-B27 |
| `/containers/network*`（3 个） | `container_v2` 与 `docker_v2` | 同上，卷删除端点已在 I-119 归 `docker_v2` |
| `/core/script/*`（3 个） | `command_v2` 与 `script_library_v2` | 命令库与脚本库共享脚本端点 |
| `/cronjobs/script/options` | `command_v2` 与 `cronjob_v2` | 定时任务里的脚本选择 |
| `/alert/cronjob/list` | `alert_v2` 与 `cronjob_v2` | 告警里的定时任务列表 |
| `/toolbox/fail2ban/operate/sshd` | `ssh_v2` 与 `toolbox_v2` | Fail2ban 操作 SSH 服务 |
| `/websites/batch/group` | `system_group_v2` 与 `website_v2` | 网站分组批处理 |
| `/ai/gpu/*` | `ai_v2` 与 `monitor_v2` | GPU 选项与监控 |
| `/ai/agents/channel/pairing/approve` | `ai_v2` 与 `app_v2` | 渠道配对 |

这一类要判断是「端点本身跨模块」还是「写错了客户端」，前者保留并加注释，后者删除。

## 四、同名不同语义

`/groups/search` 在 `system_group_v2` 与 `website_group_v2` 里各有一份，路径相同但传入的 `type` 不同：系统侧用于 agent 分组搜索，网站侧固定传 `website` 并自行按 `type` 过滤返回项。I-114 在两处客户端写了注释说明差异，并从基线移除了 `/groups`、`/groups/del`、`/groups/update` 三条（这三条在网站客户端只做转发、没有调用方，已删除）。剩下的 `/groups/search` 属于「已说明的多套实现」，保留在基线里作为跨模块共用的登记项。

## 处理顺序

| 顺序 | 类别 | 预计减少 |
| --- | --- | --- |
| 1 | 历史遗留（等 `user_v2` 删除） | 5 个 |
| 2 | 同名不同语义（已说明并保留 1 条） | 已完成 |
| 3 | 聚合型客户端（按模块分批改调用方） | 约 40 个 |
| 4 | 跨模块复用（逐条判断保留或删除） | 剩余 |

处理思路与归属决策记录在 `architecture_decisions.md` 的 AD-13，任务登记为 T-B28。

## 已处理

| 迭代 | 端点 | 处理方式 |
| --- | --- | --- |
| I-111 | `/containers/compose`、`/containers/compose/search`、`/containers/compose/operate`、`/containers/compose/env`、`/containers/compose/update`、`/containers/compose/test` | 容器客户端一侧删除，端点归 `compose_v2`；容器模块的「新建 Compose」改由仓库取编排客户端；`/containers/compose/pin` 没有调用方，一并删除 |
| I-112 | `/containers/clean/log`、`/containers/compose/clean/log`、`/containers/logoption/update`、`/containers/search/log`、`/cronjobs/records/log` | 日志客户端里这 5 个方法没有业务调用方（只有路由用例），删除后端点归各自的容器与定时任务客户端 |
| I-114 | `/groups`、`/groups/del`、`/groups/update` | 网站分组客户端里这 3 个方法只做转发、没有调用方，删除后端点归 `SystemGroupV2Api` 的 agent 分组方法；同时删除 `SystemGroupV2Api` 里 4 个只转发的别名方法，并在两处客户端注释说明 `/groups/search` 的相同路径用法 |
| I-115 | `/hosts/tool/supervisor/process`、`/hosts/tool/supervisor/process/file`、`/runtimes/supervisor/process`、`/runtimes/supervisor/process/file` | 进程客户端里这 4 个端点的方法返回 `Response<void>`、没有调用方，删除后宿主机版本归 `host_tool_v2`、运行时版本归 `runtime_v2`，两边都有强类型返回 |
| I-116 | `/cronjobs/group/update`、`/files/user/group`、`/websites/batch/group` | 分组客户端里这 3 个端点属于定时任务、文件、网站模块，方法没有调用方；删除后端点归 `cronjob_v2`、`file_v2`、`website_v2` 中已有的实现 |
| I-119 | `/containers/volume/del` | 容器客户端的 `deleteVolume` 没有调用方，端点归 `docker_v2`；同轮还删除了容器客户端另外 7 个无调用方方法与主机工具客户端 2 个无调用方方法 |

## 维护规则

1. 基线只允许下调；数量下降时脚本会打印可下调项。
2. 新增重复必须失败：要么改到唯一客户端，要么登记在 `test/scripts/duplicate_endpoint_exclusions.txt` 并写清原因。
3. 登记前先确认两条路径确实指向同一个上游端点；路径相同但语义不同的，应加注释并单独登记。

## 跨模块共用端点

`/groups/search` 由 `system_group_v2.dart` 与 `website_group_v2.dart` 各自实现：系统分组使用类型化请求模型，网站分组需要分页与按类型过滤，请求模型与响应处理各不相同。该端点登记在 `test/scripts/duplicate_endpoint_exclusions.txt`，守卫读取后不计入重复数量。
