# 功能模块目录模板

> 记录日期：2026-12-06（迭代 I-255）
> 守卫：`test/scripts/check_directory_layout.dart`（顶层目录）与本文（模块内部布局）
> 关联任务：`docs/development/governance_backlog.md` 的 T-B02

## 适用范围

`lib/features/<module>/` 下的功能模块。模板只约束模块内部**职责分层与目录命名**，不要求所有模块拥有相同的文件数量。

## 标准四级

模块达到两个及以上业务文件时，按职责放入以下目录：

| 目录 | 职责 | 典型内容 |
| --- | --- | --- |
| `pages/` | 页面入口与子页面 | `<module>_page.dart` 之外的二级页面、表单页、详情页 |
| `providers/` | 状态层（ChangeNotifier） | 页面状态、列表状态、表单状态；一个业务概念一个 Provider |
| `services/` | 业务规则与数据加工 | 调用仓库、组织请求参数、错误转换；不持有界面状态 |
| `widgets/` | 模块内复用组件 | 卡片、工具条、对话框；只在本模块使用 |
| `models/` | 模块私有界面模型 | 只服务本模块页面的组合模型；跨模块共享的实体放 `lib/data/models/` |

模块根目录只保留：

- 模块入口页 `<module>_page.dart`（单页模块可以直接放根目录）；
- 模块级常量或装配文件；
- 不超过一个的模块级 Provider 文件（历史布局保留时登记例外）。

## 规模规则

| 条件 | 处理 |
| --- | --- |
| 模块只有一个页面文件 | 允许根目录单文件，不强制创建 `pages/` 与 `providers/` |
| 同一职责达到 2 个文件 | 必须建立对应子目录 |
| Provider 超过 500 行 | 按业务概念拆分到 `providers/` 下多个文件 |
| 页面超过 800 行 | 拆出 `widgets/` 组件与 `services/` 逻辑 |
| 单个文件超过 1500 行 | 阻断，必须按职责分文件 |

## 依赖方向

```text
pages -> providers -> services -> lib/data/repositories -> lib/api/v2
```

- 页面不得直接调用 `lib/api/v2`，也不得直接持有 Repository。
- Provider 不直接调用 API 客户端；通过 Service 或 Repository。
- 模块之间只通过 `lib/data/models`、`lib/shared` 或公开 Provider 交互，禁止跨模块 import `pages/` 或 `widgets/`。

## 现有例外

以下模块在模板定义前已经形成不同布局，按批次迁移，不在一次改动里强行重组：

| 模块 | 现状 | 处理 |
| --- | --- | --- |
| `shell` | 无 `pages/`，壳页面位于 `lib/features/shell/` 根目录与 `widgets/` | 桌面壳与导航组件归 shell 模块，保留现状 |
| `monitoring` / `security` / `server` | 只有 `widgets/` | 组件被其他模块复用，保留现状 |
| `onboarding` | 无子目录 | 单页流程，允许根目录文件 |
| `ai` | Provider 在 `pages/` 与 `providers/` 并存 | 后续批次统一到 `providers/` |
| `settings` | 页面分散在 `lib/features/settings/` 根目录 | 后续批次按页面拆分到 `pages/` |

## 检查方式

- 顶层目录由 `check_directory_layout.dart` 拦截。
- 模块内部布局由 `review` 时按本文逐项核对；新增目录必须先在本表补充职责说明。
- 迁移模块时同步更新 `architecture_map.md` 的目录说明，不做纯搬迁。
