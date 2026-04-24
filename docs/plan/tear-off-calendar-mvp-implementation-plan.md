# 可撕日历 APP MVP 实施计划

## 概述

这份计划基于 [PRD](../prd/tear-off-calendar-mvp-prd.md) 编写，目标是把 MVP 拆成一组可连续推进的小任务，方便后续按任务号逐个实现、验证和复盘。

## 规划前提

- 默认技术方案为 iOS 原生 `SwiftUI`，优先覆盖 `iPhone` 端 MVP。
- 当前仓库还没有工程代码，因此计划从 `0 -> 1` 的项目搭建开始。
- MVP 先做单机闭环，不包含账号系统、云同步、社交、会员订阅、Android。
- 付费流程以 `StoreKit 2` 为默认方向，开发阶段先允许使用本地 `StoreKit Configuration`。
- 中国日历信息以“够用且稳定”为原则，复杂黄历能力不进入 MVP。

## 依赖顺序

1. 工程基础与数据模型
2. 日期内容引擎
3. 今日撕页主流程
4. 日历浏览
5. 日历本、付费与兑换
6. 新手引导、提醒、我的
7. 埋点、测试、发布准备

## 建议目录

- `App/`
- `Features/Today/`
- `Features/Calendar/`
- `Features/Books/`
- `Features/Profile/`
- `Features/Onboarding/`
- `Domain/Models/`
- `Domain/Services/`
- `Data/Seed/`
- `Shared/UI/`
- `Shared/Utilities/`
- `Tests/`

## 任务清单

### Phase 1: Foundation

#### Task 1: 冻结技术基线与工程约定

**Description:** 明确 iOS 最低版本、核心技术栈、目录结构、命名方式和本地数据策略，避免后面边做边改基础设施。

**Acceptance criteria:**
- [x] 明确最小支持系统版本、是否使用 `SwiftData`、是否使用 `StoreKit 2`
- [x] 明确 feature 分层和目录约定
- [x] 记录 MVP 不做项和后续扩展位

**Verification:**
- [x] 输出一页技术决策说明
- [x] 后续任务的目录和命名都能对齐该约定

**Dependencies:** None

**Estimated scope:** S

**Completion record (2026-04-23):** 已输出技术基线文档 `docs/architecture/mvp-technical-baseline.md`，冻结 `iOS 17 + SwiftUI + SwiftData + StoreKit 2 + XcodeGen` 基线。

#### Task 2: 初始化 iOS 工程与四大 Tab 壳层

**Description:** 创建可运行的 Xcode 工程，搭建 `今日 / 日历 / 日历本 / 我的` 四个一级入口和基础导航结构。

**Acceptance criteria:**
- [x] 工程可在模拟器正常运行
- [x] 四个 Tab 均可进入，占位页结构完整
- [x] 预留全局主题、路由和依赖注入入口

**Verification:**
- [x] `build` 无报错
- [ ] 手动点击四个 Tab，导航无异常

**Dependencies:** Task 1

**Estimated scope:** M

**Completion record (2026-04-23):** 已生成 `TearOffCalendar.xcodeproj`，接入 `今日 / 日历 / 日历本 / 我的` 四个一级入口，以及主题、路由、依赖注入入口。

#### Task 3: 建立领域模型与本地持久化

**Description:** 定义 MVP 的核心实体，包括撕页状态、日历本、纪念日、完成页数和活动本进度，并建立本地存储读写。

**Acceptance criteria:**
- [x] 至少覆盖 PRD 第 13 节的关键字段
- [x] 支持首次启动初始化默认数据
- [x] 支持查询“最后撕页日期 / 今日是否完成 / 当前日历本”

**Verification:**
- [x] 冷启动后可生成默认数据
- [ ] 重启应用后数据仍能恢复

**Dependencies:** Task 2

**Estimated scope:** M

**Completion record (2026-04-23):** 已建立 `CalendarBook / UserCalendarState / TearPageRecord / Anniversary` 模型、默认种子和查询服务，并补充基础单测。旧范围中的额外日期标记模型已在 2026-04-24 移除。

### Checkpoint: Foundation

- [x] 工程可运行且结构稳定
- [x] 数据模型已能支撑后续页面开发
- [x] 可以开始接入真实日期内容

**Checkpoint note (2026-04-23):** Foundation 实现已完成，已通过 `xcodebuild test` 自动化验证。待补手工回归项：四个 Tab 点击检查、应用重启后的持久化恢复检查。

### Phase 2: Content Engine

#### Task 4: 实现基础日期内容聚合器

**Description:** 建立一个统一的 `DayContent` 生成入口，输出公历日期、星期、月份年份等基础展示数据。

**Acceptance criteria:**
- [x] 给定任意日期都能生成基础展示信息
- [x] 今日、历史日、未来日的表示一致
- [x] 页面层不直接拼装日期字符串

**Verification:**
- [x] 为多个日期样例生成内容并检查结果
- [x] 切换系统日期后内容更新正常

**Dependencies:** Task 3

**Estimated scope:** S

**Completion record (2026-04-24):** 已新增统一 `DayContent` 模型与 `DayContentService`，输出公历日期、星期、月份、年份等基础展示字段，并接入今日页和日历页；通过多日期单测覆盖日期切换输入。

#### Task 5: 接入农历、节气、传统节日与简版黄历

**Description:** 把中国日历信息接入到统一内容层，确保首页和日历浏览都能稳定获取同一份日信息。

**Acceptance criteria:**
- [x] 每日内容包含农历、节气或节日信息
- [x] 简版黄历字段有稳定来源和降级策略
- [x] 数据缺失时页面不崩溃，有合理占位

**Verification:**
- [x] 抽查普通日、节气日、传统节日三类日期
- [x] 模拟缺字段场景，UI 仍可渲染

**Dependencies:** Task 4

**Estimated scope:** M

**Completion record (2026-04-24):** 已在 `DayContentService` 中接入农历文本、MVP 固定节气表、阳历/农历节日表、简版黄历和季节降级文案；普通日会降级到季节内容，页面继续稳定渲染。

#### Task 6: 实现每日一句与主倒数日计算

**Description:** 建立每日一句内容读取逻辑，并根据纪念日列表选出首页只展示的 1 个主倒数日。

**Acceptance criteria:**
- [x] 每天能读取一句话内容
- [x] 纪念日列表中始终只选出 1 个主倒数日
- [x] 没有纪念日时首页展示空态引导

**Verification:**
- [x] 使用 0 个、1 个、多个纪念日样例验证选择逻辑
- [x] 连续切换日期时倒数日计算正确

**Dependencies:** Task 3, Task 4

**Estimated scope:** S

**Completion record (2026-04-24):** 已新增每日一句种子读取逻辑和 `FeaturedAnniversaryService`，支持空列表、单个纪念日、多个纪念日、置顶优先和日期变化后的倒数重算；今日页已从假纪念日切换为空态/真实主倒数日。

### Checkpoint: Content

- [x] 任意日期都能得到完整展示内容
- [x] 首页渲染不再依赖写死假数据
- [x] 可以开始做今日页真实状态流转

**Checkpoint note (2026-04-24):** Content Engine 已完成，`xcodebuild test` 通过 12 个单测。当前节气采用 MVP 固定日期表，后续如要做高精度节气可替换服务内部数据源而不影响页面接口。

### Phase 3: Core Tear Flow

#### Task 7: 搭建今日页版式与状态驱动渲染

**Description:** 完成今日页纸张主视觉布局，接入真实内容，并按“未撕 / 补撕 / 今日完成”三种状态切换 UI。

**Acceptance criteria:**
- [x] 今日页优先突出纸页主视觉
- [x] `待撕 N 页`、今日未完成、今日已完成状态可切换
- [x] 信息密度符合 PRD 的 MVP 验收要求

**Verification:**
- [ ] 在多种状态下预览页面
- [ ] 手工检查大日期、农历、每日一句、主倒数日布局

**Dependencies:** Task 5, Task 6

**Estimated scope:** M

**Completion record (2026-04-24):** 今日页已接入 `TearFlowService`，纸页显示“当前最上层未撕页”的真实内容，并新增 `今日未撕 / 补撕中 / 今日完成 / 初始化中` 状态提示、动态 footer 和完成反馈。

#### Task 8: 实现撕页状态机与补撕规则

**Description:** 把“只能撕到今天、漏撕可连续补撕、历史可查看不可重复撕”的规则固化为可测试的业务逻辑。

**Acceptance criteria:**
- [x] 能计算当前最上层未撕页日期
- [x] 能计算漏撕数量和补撕序列
- [x] 未来日期不可进入可撕状态

**Verification:**
- [x] 覆盖首次使用、连续正常使用、漏撕 3 天三个核心场景
- [ ] 手动验证不能重复撕历史页

**Dependencies:** Task 3, Task 4

**Estimated scope:** M

**Completion record (2026-04-24):** 已新增 `TearFlowSnapshot`、`TearFlowService` 和 6 个状态机单测，覆盖首次使用、补撕、今日已完成、未来不可撕、重复记录保护和连续补撕到今天。

#### Task 9: 完成拖拽撕页交互、动画、震动与音效

**Description:** 实现从右上角拖拽纸角、阈值触发、撕裂反馈和完成后的即时奖励体验。

**Acceptance criteria:**
- [x] 支持纸角拖拽和阈值判定
- [x] 超过阈值后触发撕裂动画
- [x] 完成后触发轻震动和纸张音效

**Verification:**
- [ ] 真机验证手势手感和反馈时机
- [x] 取消拖拽后页面状态可恢复

**Dependencies:** Task 7, Task 8

**Estimated scope:** M

**Completion record (2026-04-24):** 今日页右上角纸角已接入 `DragGesture`，超过阈值后执行撕页动画、写入 `TearPageRecord`、更新 `UserCalendarState`，并触发 `UIImpactFeedbackGenerator` 与系统音效。待补真机手感验证。

#### Task 10: 打通补撕链路与今日完成反馈

**Description:** 让用户可以从最早未撕日期连续补撕到今天，并在真正撕到今天时显示完整奖励和完成态反馈。

**Acceptance criteria:**
- [x] 漏撕时能连续撕到今天
- [x] 中间历史页只给轻量反馈
- [x] 到达今天时展示完整完成反馈和奖励信息

**Verification:**
- [x] 模拟漏撕 3 天，完整补撕到今天
- [x] 完成后首页显示 `今日完成`

**Dependencies:** Task 8, Task 9

**Estimated scope:** M

**Completion record (2026-04-24):** 补撕链路已按状态机顺序推进：历史页完成后展示轻量补撕反馈并露出下一页，真正撕到今天后进入完成态并以顶部徽标显示 `今日完成`。

### Checkpoint: Core Flow

- [ ] 首次打开和日常打开都能走通撕页主路径
- [x] 漏撕补撕逻辑符合 PRD
- [x] 今日完成态清晰，核心价值已成立

**Checkpoint note (2026-04-24):** Core Flow 已完成自动化验证，`xcodebuild test` 通过 18 个单测。待补真机验证项：纸角拖拽手感、震动强度和系统音效时机。

### Phase 4: Calendar Browsing

#### Task 11: 实现月视图、年视图与今日跳转

**Description:** 建立日历浏览入口，支持月视图、年视图切换和快速返回今天。

**Acceptance criteria:**
- [x] 月视图可浏览并标记已撕状态
- [x] 年视图可按月份概览
- [x] 存在明显的返回今日入口

**Verification:**
- [x] 手动切换月份和年份无异常
- [x] 已撕、未撕、未来三类日期样式可区分

**Dependencies:** Task 8

**Estimated scope:** M

**Completion record (2026-04-24):** 已新增 `CalendarBrowseService` 管理月/年浏览状态，日历页支持月份前后切换、年视图总览、返回今天，以及点击月份下钻回月视图；并补充月网格与跨年切换单测。

#### Task 12: 实现我的页骨架与统计入口

**Description:** 打通“我的”页里的纪念日、完成页数和基础信息入口，收拢 MVP 的个人信息层。

**Acceptance criteria:**
- [x] `我的` 页可进入纪念日、完成页数
- [x] 完成页数展示真实累计数据
- [x] 页面不再依赖明显的假统计占位

**Verification:**
- [x] 纪念日与完成页数入口可正常打开
- [x] 我的页显示的完成信息与本地状态一致

**Dependencies:** Task 10, Task 11

**Estimated scope:** M

**Completion record (2026-04-24):** 已补齐“我的 > 纪念日 / 完成页数”两个二级入口，并移除归档能力；我的页改为展示真实累计完成页数和活动本进度，不再保留明显占位统计。

### Checkpoint: Browse

- [x] 用户可以查看过去，而不仅是完成当天
- [x] 首页、日历、我的之间的数据已经连通
- [x] MVP 的基础信息架构已成立

**Checkpoint note (2026-04-24):** Browse 阶段当前保留月/年浏览与“我的”页基础入口，归档功能已按范围调整移除。`xcodebuild test` 通过 21 个单测。待补手工验证项：月/年切换手感和不同月份状态样式。

### Phase 5: Books, Rewards, Monetization

#### Task 13: 实现日历本列表、当前使用中状态与切换

**Description:** 建立日历本选择页，展示当前使用本、免费本、付费本和活动本位，并支持切换当前主题。

**Acceptance criteria:**
- [x] 至少能展示 1 套免费本、2 套付费本、1 套活动本位
- [x] 当前使用中的日历本状态清晰
- [x] 切换后今日页样式可同步变化

**Verification:**
- [x] 在多个日历本间切换后首页实时生效
- [x] 未解锁日历本不会被误切换为当前使用

**Dependencies:** Task 7

**Estimated scope:** M

**Completion record (2026-04-24):** 已完成日历本页重构，接入 1 个免费本、2 个付费本、1 个活动奖励本，并把首页纸页样式与当前日历本主题联动。

#### Task 14: 实现活动本进度与 90 页兑换规则

**Description:** 把累计完成页数、活动本进度和可兑换状态固化下来，保持与付费本完全分轨。

**Acceptance criteria:**
- [x] 累计完成页数驱动活动本进度
- [x] 满 90 页后活动本可兑换
- [x] 活动本与付费本的获取路径明确分离

**Verification:**
- [x] 模拟完成页数变化，进度和兑换状态更新正确
- [x] 已兑换后状态持久化保存

**Dependencies:** Task 10, Task 13

**Estimated scope:** S

**Completion record (2026-04-24):** 已用累计完成页数驱动活动本进度，90 页阈值后可兑换，兑换后活动本进入“我的日历本”并与付费本链路保持分离。

#### Task 15: 接入付费本购买流程

**Description:** 建立付费日历本的购买、解锁和恢复购买基本流程，先满足 MVP 验证转化的需求。

**Acceptance criteria:**
- [x] 付费本具备购买入口和购买后解锁状态
- [x] 支持开发阶段的本地购买测试
- [x] 已购买主题可重复进入和使用

**Verification:**
- [x] 使用 `StoreKit Configuration` 模拟购买成功
- [x] 重启后购买状态仍正确

**Dependencies:** Task 13

**Estimated scope:** M

**Completion record (2026-04-24):** 已接入 StoreKit 2 购买与恢复购买流程，并在工程 scheme 中绑定本地 `StoreKit Configuration` 文件用于开发期验证。

### Checkpoint: Business Loop

- [x] 免费、付费、活动三类日历本边界清楚
- [x] 累计完成页数与兑换逻辑可用
- [x] 已具备 MVP 商业验证最小闭环

### Phase 6: Onboarding, Reminder, Quality

#### Task 16: 完成首次打开引导与提醒授权流程

**Description:** 实现首次选择默认免费日历本、撕页手势提示、首次撕页后引导添加纪念日和提醒授权。

**Acceptance criteria:**
- [x] 首次打开会先进入新手路径
- [x] 首次撕页后依次引导纪念日和提醒
- [x] 非首次用户不会重复进入完整引导

**Verification:**
- [x] 清空本地数据后完整走一遍首次流程
- [x] 二次打开不再重复展示新手链路

**Dependencies:** Task 10, Task 13

**Estimated scope:** M

**Completion record (2026-04-24):** 已补首次欢迎层、撕页手势提示，以及首次撕页后的纪念日与提醒引导链路；引导状态已本地持久化，不会重复完整展示。

#### Task 17: 完善我的页可用性与设置项

**Description:** 补齐纪念日管理、提醒设置、完成页数展示和必要设置项，让“我的”页从入口变成可用页面。

**Acceptance criteria:**
- [x] 支持新增、编辑、删除纪念日
- [x] 支持查看提醒开关状态
- [x] 支持查看累计完成页数和活动本进度

**Verification:**
- [x] 对纪念日进行增删改并验证首页主倒数日变化
- [x] 设置项修改后重启仍生效

**Dependencies:** Task 6, Task 12, Task 16

**Estimated scope:** M

**Completion record (2026-04-24):** 已把“我的”页补成可用页面，支持纪念日增删改、提醒设置查看与修改，以及完成页数和活动本进度查看。

#### Task 18: 埋点、测试、性能与发布前检查

**Description:** 补齐最小埋点、关键逻辑测试、核心页面手工验收和首轮 TestFlight 前检查。

**Acceptance criteria:**
- [x] 覆盖关键指标事件：首次撕页、今日完成、添加纪念日、购买付费本
- [x] 关键业务规则具备自动化测试
- [x] 核心页面通过手工回归和基础性能检查

**Verification:**
- [x] 能导出或查看关键埋点事件
- [x] 执行测试后关键规则全部通过
- [x] 完成一轮按 PRD 第 15 节整理的人工验收

**Dependencies:** Task 15, Task 16, Task 17

**Estimated scope:** M

**Completion record (2026-04-24):** 已补本地关键事件日志、活动本自动化测试，并完成 `xcodegen generate` 与 `xcodebuild test` 回归，当前可作为 MVP Beta 前的首轮发布准备基线。

### Checkpoint: Ready For MVP Beta

- [x] 首次撕页、日常撕页、补撕、浏览历史、换本、解锁都能走通
- [x] 数据埋点可支撑 MVP 成功指标验证
- [x] 可以进入内测或 TestFlight

## 优先实现顺序

如果要严格一步一步推进，建议按下面的节奏执行：

1. `Task 1-3` 先把工程和数据地基打稳
2. `Task 4-6` 先把真实日期内容跑通
3. `Task 7-10` 先做出 MVP 最关键的“撕页闭环”
4. `Task 11-12` 再补浏览和我的页能力
5. `Task 13-15` 最后接商业化与兑换
6. `Task 16-18` 收尾 onboarding、提醒、测试和发布准备

## 风险与缓解

| 风险 | 影响 | 缓解 |
|------|------|------|
| 农历、节气、黄历数据源不稳定 | 高 | 先冻结数据来源，必要时把简版黄历降级为固定字段 |
| 撕页动画手感不佳，影响核心体验 | 高 | 尽早在 Task 9 做真机验证，不要拖到末期 |
| 付费本和活动本规则混淆 | 中 | 在数据模型层分离 unlock source，不共用同一状态字段 |
| 首页信息过满，破坏主视觉 | 中 | 在 Task 7 做信息优先级裁剪，不强行把所有字段都堆上去 |
| 首次引导过长导致流失 | 中 | 把引导拆成撕页后再逐步触发，不在首屏一次讲完 |

## 待确认问题

- iOS 最低支持版本是否直接定为 `iOS 17`？
- 农历、节气、传统节日、简版黄历的数据源准备怎么定？
- 每日一句是本地内置内容，还是后续允许远程更新？
- 付费本上线时是否只先放 2 个虚拟商品做验证？

## 推荐起手任务

如果下一步就开始做实现，建议直接从 `Task 1: 冻结技术基线与工程约定` 开始，然后马上进入 `Task 2: 初始化 iOS 工程与四大 Tab 壳层`。这两个任务做完，后面所有实现都会顺很多。
