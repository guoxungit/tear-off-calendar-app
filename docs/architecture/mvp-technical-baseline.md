# 可撕日历 MVP 技术基线

## 目标

在 MVP 阶段先把 iPhone 端“今日撕页 + 本地数据闭环”跑通，优先保证结构稳定、数据可演进、后续任务不返工基础设施。

## 冻结决策

| 主题 | 决策 | 原因 |
| --- | --- | --- |
| 最低系统版本 | `iOS 17.0` | `SwiftData` 自 `iOS 17` 可用，能显著降低本地持久化和查询样板代码 |
| UI 技术栈 | `SwiftUI` + `TabView` + `NavigationStack` | 对 MVP 的四大 Tab 和状态驱动页面足够直接，后续动画与手势也可继续沿用 |
| 本地存储 | `SwiftData` | MVP 为单机闭环，本地模型与查询足够覆盖；后续若接云同步可在 repository 层扩展 |
| 支付能力 | `StoreKit 2` | 与 iOS 17 基线一致，后续可先接本地 `StoreKit Configuration` 再接真商品 |
| 工程生成 | `XcodeGen` 维护工程描述，生成 `xcodeproj` | 避免手写工程文件，便于后续增 target、tests、配置时保持可读性 |
| 语言/命名 | `Swift 6`，类型 PascalCase，文件名与主类型一致 | 保持工程一致性，便于后续多 feature 扩展 |

## 目录约定

- `App/`: App 入口、路由、依赖注入、工程级配置
- `Features/Today/`: 今日页与撕页主流程
- `Features/Calendar/`: 月视图、年视图、归档浏览
- `Features/Books/`: 日历本商城、当前使用中、活动本入口
- `Features/Profile/`: 纪念日、收藏日、完成页数、设置
- `Domain/Models/`: 核心实体与值类型
- `Domain/Services/`: 日期、状态查询、业务服务
- `Data/Seed/`: 默认数据、静态种子
- `Shared/UI/`: 通用 UI 组件与主题
- `Shared/Utilities/`: 与业务无关的轻量工具
- `Tests/`: 单元测试

## 数据策略

MVP 使用单用户、本地优先的数据模型。核心持久化实体先冻结为：

- `UserCalendarState`: 当前选择日历本、起始追踪日期、最后撕页日期、累计完成页数、活动本进度
- `CalendarBook`: 免费本、付费本、活动本的目录与解锁状态
- `TearPageRecord`: 每个已撕日期的唯一记录，作为后续补撕和归档的基础
- `Anniversary`: 纪念日列表
- `FavoriteDay`: 收藏日期列表

派生状态如“未撕页数量”“今日是否已完成”“当前日历本”统一通过查询服务计算，不把冗余状态散落到 View 层。

## MVP 不做项

- 账号体系与云同步
- Android、iPad 特化、Apple Watch
- 完整日程管理
- 深度黄历择吉
- 自动续费会员
- 社交、社区、UGC

## 预留扩展位

- 通过 `AppDependencies` 注入服务，后续可替换为内容引擎、StoreKit 服务、提醒服务
- 通过 `AppRouter` 承载跨 Tab 导航和深链跳转
- 通过 `CalendarBook.kind` 与进度字段区分免费本、付费本、活动本
- `TearPageRecord` 为后续补撕链路、归档页、奖励统计提供唯一事实来源

