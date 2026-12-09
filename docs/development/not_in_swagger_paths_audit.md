# 接口定义未收录路径核对清单

> 记录日期：2026-12-09（迭代 I-268 归类，I-269 第一批清理）
> 生成方式：`dart run test/scripts/report_api_coverage.dart --not-in-swagger`
> 关联任务：`governance_backlog.md` 的 T-B78

## 计数口径

报告脚本收紧路径来源后，文件系统路径、DPanel 路由、GitHub 发布接口不再计入 1Panel 客户端路径。I-269 删除终端工作区整客户端与七个无路由方法后，未收录路径为 32 条。

## 未收录分类

| 批次 | 模块 | 条数 | 路径 | 判定 |
| --- | --- | --- | --- | --- |
| 1 | 旧版主机与防火墙回退 | 21 | `/core/hosts`、`/core/hosts/del`、`/core/hosts/info`、`/core/hosts/search`、`/core/hosts/test/byid/{}`、`/core/hosts/test/byinfo`、`/core/hosts/tree`、`/core/hosts/update`、`/core/hosts/update/group`；`/hosts/firewall/batch`、`/hosts/firewall/filter/chain/status`、`/hosts/firewall/filter/rule/batch`、`/hosts/firewall/filter/rule/operate`、`/hosts/firewall/filter/rule/search`、`/hosts/firewall/forward`、`/hosts/firewall/ip`、`/hosts/firewall/port`、`/hosts/firewall/search`、`/hosts/firewall/update/addr`、`/hosts/firewall/update/description`、`/hosts/firewall/update/port` | 1Panel V1 路由，无 V1 支持；按用户确认删除，保留 V2 版本内的大范围变化回退 |
| 2 | 智能体新能力 | 3 | `/ai/agents/browser/get`、`/ai/agents/browser/update`、`/ai/ollama/model/sync` | 上游镜像与接口定义均未收录；核对 Go 处理器后删除或补归类 |
| 3 | 网站 SSL 与工具箱新能力 | 7 | `/websites/ssl/application/{}/status`、`/websites/ssl/auto-renew`、`/websites/ssl/options`、`/websites/ssl/validate`；`/toolbox/clean/data`、`/toolbox/clean/log`、`/toolbox/clean/tree` | SSL 四条无上游调用方；工具箱应改为 `/toolbox/scan` 与 `/toolbox/clean` |
| 4 | 分片上传停止 | 1 | `/files/chunkupload/stop` | Go 路由与上游前端存在，接口定义滞后，保留 |

## 已删除

| 迭代 | 内容 | 条数 |
| --- | --- | --- |
| I-269 | 删除 `terminal_v2.dart`、终端模型、客户端工厂与测试；终端 REST 会话在 1Panel 源码与接口定义中不存在 | 21 |
| I-269 | 删除容器命令创建、数据库更新、系统设置重置、认证演示、安全状态、系统语言、飞书专用配对七组方法与模型 | 7 |

## 处理顺序

| 顺序 | 内容 | 前置 |
| --- | --- | --- |
| 1 | 批次 2 核对 Go 处理器，删除无路由方法及其通道接线 | 无 |
| 2 | 批次 3 的 SSL 四条核对调用方，删除无上游支持的界面入口；工具箱改为 `scan` 与 `clean` | 无 |
| 3 | 批次 1 删除 V1 主机与防火墙回退，保留 V2 版本变化回退 | 无 |

## 复跑

```bash
dart run test/scripts/report_api_coverage.dart --not-in-swagger
```
