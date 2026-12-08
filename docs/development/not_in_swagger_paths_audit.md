# 接口定义未收录路径核对清单

> 记录日期：2026-12-09（迭代 I-268）
> 生成方式：`dart run test/scripts/report_api_coverage.dart --not-in-swagger`
> 关联任务：`governance_backlog.md` 的接口覆盖收尾项

## 计数口径

原始报告为 79 条。报告脚本此前把文件系统路径、DPanel 面板路由、GitHub 发布接口与域名占位符当成 1Panel 客户端路径。I-268 收紧路径来源：

- 跳过 `lib/data/panels`、`lib/api/github`、`lib/core/platform` 下的路径；
- 跳过 `/`、`/api/`、`/files/` 与 `/storage/` 开头的文件系统字面量。

收紧后为 60 条，下面按模块列出归属与处理批次。

## 分类与批次

| 批次 | 模块 | 条数 | 路径 | 判定 |
| --- | --- | --- | --- | --- |
| 1 | 旧版主机与防火墙回退 | 21 | `/core/hosts`、`/core/hosts/del`、`/core/hosts/info`、`/core/hosts/search`、`/core/hosts/test/byid/{}`、`/core/hosts/test/byinfo`、`/core/hosts/tree`、`/core/hosts/update`、`/core/hosts/update/group`；`/hosts/firewall/batch`、`/hosts/firewall/filter/chain/status`、`/hosts/firewall/filter/rule/batch`、`/hosts/firewall/filter/rule/operate`、`/hosts/firewall/filter/rule/search`、`/hosts/firewall/forward`、`/hosts/firewall/ip`、`/hosts/firewall/port`、`/hosts/firewall/search`、`/hosts/firewall/update/addr`、`/hosts/firewall/update/description`、`/hosts/firewall/update/port` | 旧版回退路由，保留到回退策略整体删除；调用方与新版路径一一对应 |
| 2 | 终端工作区 | 21 | `/terminal/command`、`/terminal/config`、`/terminal/font`、`/terminal/fonts`、`/terminal/sessions` 及其删除、文件、历史、输入输出、进程、重命名、调整尺寸、状态子路径；`/terminal/theme`、`/terminal/themes` | 客户端终端工作区自有协议，1Panel 接口定义只收录面板终端 WebSocket；不进入接口覆盖比对 |
| 3 | 智能体新能力 | 4 | `/ai/agents/browser/get`、`/ai/agents/browser/update`、`/ai/agents/channel/feishu/approve`、`/ai/ollama/model/sync` | 上游镜像与接口定义均未收录，按模块核对 Go 处理器；无处理器的方法删除 |
| 4 | 网站 SSL 与工具箱新能力 | 7 | `/websites/ssl/application/{}/status`、`/websites/ssl/auto-renew`、`/websites/ssl/options`、`/websites/ssl/validate`；`/toolbox/clean/data`、`/toolbox/clean/log`、`/toolbox/clean/tree` | 接口定义滞后候选，按模块核对上游路由与调用方 |
| 5 | 零散单条 | 7 | `/core/auth/demo`、`/core/auth/issafety`、`/core/auth/language`、`/files/chunkupload/stop`、`/settings/reset`、`/databases/update`、`/containers/command` | 逐条核对：认证三条为旧版登录回退；`/files/chunkupload/stop` 上游前端有调用，接口定义滞后；其余三条需要调用方与路由证据 |

## 处理顺序

| 顺序 | 内容 | 前置 |
| --- | --- | --- |
| 1 | 批次 3 与批次 5 的零散路径逐条核对 Go 路由与调用方，删除无处理器方法 | 无 |
| 2 | 批次 4 的网站 SSL 与工具箱路径核对 | 批次 1 结论 |
| 3 | 批次 1 旧版回退路径与新版路径配对，评估回退保留期 | 产品确认旧版面板支持范围 |
| 4 | 批次 2 终端工作区路径从接口覆盖比对中排除 | 无 |

## 复跑

```bash
dart run test/scripts/report_api_coverage.dart --not-in-swagger
```
