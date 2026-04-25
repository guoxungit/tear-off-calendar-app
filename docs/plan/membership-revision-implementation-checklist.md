# 会员制改版实现清单

> 基于：`/Users/guozhaoqi/Desktop/可撕日历APP会员制改版开发清单.md`  
> 目标：把当前工程从“日历本商业化 + 活动兑换”切换到“15 天试用 + 会员解锁全部功能”

## 0. 当前代码现状

当前工程仍存在以下与新版方向冲突的实现：

- 底部 Tab 仍有 `日历本`
- 仍保留 [`Features/Books/BooksRootView.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Books/BooksRootView.swift)
- 仍保留 `CalendarBook` / `BookLibraryService` / `PurchaseStore`
- `StoreKit` 仍是主题本购买模型，不是会员订阅模型
- `UserCalendarState` 仍包含 `completedPageCount` / `activityBookProgress`
- 今日页、日历页、我的页的权限判断还没有统一收敛到会员权限服务

这次改版的关键不是“追加会员页”，而是把旧商业模型从导航、数据、权限、埋点里拆干净。

## 1. 实施原则

- 所有权限判断统一走 `MembershipAccessService`
- 兑换码不是第三类用户，只是 `membershipSource`
- 主题能力如果保留，只能降级为会员权益，不再参与购买
- 旧字段可以短期兼容读取，但不能继续驱动业务权限
- 先完成“删旧入口 + 立新权限模型”，再接 UI 和订阅

## 2. P0：先拆旧模型，再立新骨架

### 2.1 导航和页面收缩

- [x] 将底部 Tab 从 `今日 / 日历 / 日历本 / 我的` 改为 `今日 / 日历 / 我的`
- [x] 从 [`App/AppRouter.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/App/AppRouter.swift) 删除 `books` tab 路由
- [x] 从 [`App/AppRootView.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/App/AppRootView.swift) 移除 `BooksRootView` 分支
- [x] 从用户可见入口移除“日历本”“商城”“活动本兑换”“恢复主题购买”等文案和按钮
- [x] 物理删除或先下线 [`Features/Books/BooksRootView.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Books/BooksRootView.swift)

### 2.2 新会员数据模型

- [x] 新增 `MembershipSource`
- [x] 新增 `MembershipEntitlement`
- [x] 新增 `TrialState`
- [x] 在 `App` 或 `Domain/Models` 下增加持久化承载模型
- [x] 明确本地缓存字段：`hasAccess / source / startAt / expireAt / lastVerifiedAt / firstLaunchAt / trialExpireAt`

建议新增文件：

- [x] `Domain/Models/MembershipEntitlement.swift`
- [x] `Domain/Models/TrialState.swift`

### 2.3 新权限服务

- [x] 新增 `MembershipAccessService`
- [x] 输出统一方法：
  - `hasFullAccess()`
  - `isTrialActive()`
  - `canUseTodayTear()`
  - `canUseCalendarView()`
  - `canUseAnniversary()`
  - `canUseEnhancedDateContent()`
  - `canUseCatchUpTear()`
  - `shouldShowPaywall(for:)`
- [x] 替换散落在页面和服务里的旧判断

建议新增文件：

- [x] `Domain/Services/MembershipAccessService.swift`

### 2.4 App 依赖注入重排

- [x] 在 [`App/AppDependencies.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/App/AppDependencies.swift) 注入会员相关服务
- [x] 评估 `BookLibraryService` 是否直接删除，或降级改名为 `ThemeAppearanceService`
- [x] 将 `PurchaseStore` 重构为 `MembershipStore`

## 3. P0：15 天试用先跑通

### 3.1 试用状态持久化

- [x] 首次启动写入 `firstLaunchAt`
- [x] 固定 `trialDays = 15`
- [x] 计算 `trialExpireAt`
- [x] 暴露“剩余试用天数”“是否已过期”

建议修改：

- [x] [`App/AppPreferencesStore.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/App/AppPreferencesStore.swift)
- [x] 或新建独立 `TrialStore`
已采用 `AppPreferencesStore` 承载试用状态，不再单独拆 `TrialStore`。

### 3.2 今日页权限切层

- [x] 非会员 15 天内：只保留基础撕页
- [x] 非会员 15 天后：锁定撕页，点击撕页区域弹会员页
- [x] 会员：展示完整日期内容 + 补撕 + 主倒数日

直接改造文件：

- [x] [`Features/Today/TodayRootView.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Today/TodayRootView.swift)
- [x] [`Domain/Services/TearFlowService.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/Domain/Services/TearFlowService.swift)
- [x] [`Domain/Services/DayContentService.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/Domain/Services/DayContentService.swift)

### 3.3 我的页试用态

- [x] 非会员 15 天内显示“剩余 X 天”
- [x] 非会员 15 天后显示“免费体验已结束”
- [x] 会员显示有效期或兑换来源

直接改造文件：

- [x] [`Features/Profile/ProfileRootView.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/ProfileRootView.swift)

## 4. P0：会员页和入口闭环

### 4.1 新建会员页

- [x] 新增 `MembershipPaywallView`
- [x] 展示价值说明
- [x] 展示权益列表
- [x] 展示月会员 / 年会员
- [x] 默认高亮年会员
- [x] 展示兑换码入口
- [x] 展示恢复购买
- [x] 展示协议/隐私/自动续费说明

建议新增文件：

- [x] `Features/Profile/MembershipPaywallView.swift`

### 4.2 全局入口打通

- [x] 我的页会员卡进入会员页
- [x] 今日页锁定态进入会员页
- [x] 日历页锁定态进入会员页
- [x] 功能点击拦截进入会员页
- [x] 兑换失败引导重新进入会员页

建议修改：

- [x] [`App/AppRouter.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/App/AppRouter.swift)
- [x] [`App/AppSheetContainer.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/App/AppSheetContainer.swift)

## 5. P1：日历页和纪念日改为会员能力

### 5.1 日历页

- [x] 非会员一律展示锁定态
- [x] 锁定态提供“开通会员”“输入兑换码”
- [x] 会员正常使用月视图/年视图/历史日期

直接改造文件：

- [x] [`Features/Calendar/CalendarRootView.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Calendar/CalendarRootView.swift)

### 5.2 纪念日

- [x] 非会员不可使用纪念日管理
- [x] 非会员点击入口进入会员页
- [x] 会员可新增、编辑、删除纪念日

直接改造文件：

- [x] [`Features/Profile/AnniversaryCenterView.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/AnniversaryCenterView.swift)

## 6. P1：订阅和兑换码服务重构

### 6.1 PurchaseStore -> MembershipStore

- [x] 把 [`Domain/Services/PurchaseStore.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/Domain/Services/PurchaseStore.swift) 重构为 `MembershipStore`
- [x] 商品从“主题本”改为：
  - `membership_monthly`
  - `membership_yearly`
- [x] 支持：
  - `prepare()`
  - `purchase(plan:)`
  - `restoreMembership()`
  - `refreshEntitlement()`

### 6.2 StoreKit 配置更新

- [x] 删除旧主题本商品
- [x] 更新 [`App/StoreKit/TearOffCalendar.storekit`](/Users/guozhaoqi/Codex/可撕日历%20APP/App/StoreKit/TearOffCalendar.storekit) 为双订阅商品
- [x] 保证 scheme 继续正确绑定 StoreKit Config

### 6.3 兑换码

- [x] 新增 `RedeemCodeService`
- [x] 先支持 Mock
- [x] 预留服务端接口切换
- [x] 兑换成功后直接刷新 `MembershipEntitlement`
- [x] 错误提示覆盖：
  - 无效
  - 已使用
  - 已过期
  - 网络异常
  - 未知错误

建议新增文件：

- [x] `Domain/Services/RedeemCodeService.swift`
- [x] `Features/Profile/RedeemCodeView.swift`

## 7. P1：删除旧奖励系统和旧权限依据

### 7.1 旧字段退役

- [x] 从权限判断里移除 `completedPageCount`
- [x] 从权限判断里移除 `activityBookProgress`
- [x] 从权限判断里移除 `CalendarBook.isUnlocked`
- [x] 从权限判断里移除 `CalendarBook.isPurchased`

### 7.2 旧服务退役

- [x] 删除 `BookLibraryService.rewardStatus`
- [x] 删除 `redeemRewardBook`
- [x] 删除活动本兑换逻辑
- [x] 删除“90 页奖励”文案和页面模块

### 7.3 主题能力二选一

方案 A：保留主题

- [x] `BookLibraryService` 改名为 `ThemeAppearanceService`
- [x] 主题入口移动到“我的 -> 外观主题”
- [x] 非会员点击会员主题时弹会员页

方案 B：彻底移除主题

- [ ] 删除 `CalendarBook` 相关业务层
- [ ] 删除主题切换 UI
- [ ] 回到单一默认视觉

建议：

- [x] 先选定 A 或 B，再开始重构，避免半删半留
已按方案 A 落地。

## 8. P2：迁移、埋点、回归

### 8.1 数据迁移

- [x] 老字段仍存在时不崩溃
- [x] 旧购买用户补偿会员权益
- [x] 启动时刷新会员状态
- [x] 本地缓存会员状态，避免离线闪退或空态

建议新增：

- [x] `Domain/Services/MembershipMigrationService.swift`

### 8.2 埋点改造

- [x] 删除旧日历本购买和活动本埋点
- [x] 新增：
  - `trial_start`
  - `trial_expired`
  - `paywall_view`
  - `paywall_click_monthly`
  - `paywall_click_yearly`
  - `membership_purchase_success`
  - `membership_purchase_fail`
  - `restore_purchase_click`
  - `restore_purchase_success`
  - `redeem_code_entry_click`
  - `redeem_code_submit`
  - `redeem_code_success`
  - `redeem_code_fail`
  - `feature_locked_trigger`

建议修改：

- [x] [`App/AppPreferencesStore.swift`](/Users/guozhaoqi/Codex/可撕日历%20APP/App/AppPreferencesStore.swift) 现有本地事件记录能力

### 8.3 测试

- [x] 新增试用期边界测试
- [x] 新增会员权限矩阵测试
- [x] 新增订阅恢复测试
- [x] 新增兑换码错误分支测试
- [x] 新增“第 16 天锁定撕页”测试
- [x] 新增“非会员不能补撕/不能进日历页/不能管理纪念日”测试

建议新增测试文件：

- [x] `Tests/TearOffCalendarTests/MembershipAccessServiceTests.swift`
- [x] `Tests/TearOffCalendarTests/TrialStateTests.swift`
- [x] `Tests/TearOffCalendarTests/MembershipStoreTests.swift`
- [x] `Tests/TearOffCalendarTests/RedeemCodeServiceTests.swift`

## 9. 建议实施顺序

1. 先删 `日历本 Tab` 和可见入口，避免新旧模型并存
2. 建 `MembershipEntitlement + TrialState + MembershipAccessService`
3. 让今日页先跑通“15 天试用 / 第 16 天锁定”
4. 接入 `MembershipPaywallView`
5. 改我的页会员中心
6. 改日历页锁定态
7. 将 `PurchaseStore` 重构为 `MembershipStore`
8. 接兑换码
9. 清掉旧奖励系统和旧字段依赖
10. 做迁移、埋点和回归测试

## 10. 我建议的首批落地切片

### Slice 1：先拆旧入口

- [x] 去掉 `Books` tab
- [x] 去掉所有“日历本购买/兑换”可见入口
- [x] 保持项目可编译

### Slice 2：建立会员权限骨架

- [x] 新增会员/试用模型
- [x] 新增 `MembershipAccessService`
- [x] 今日页先按试用/会员/锁定三态跑通

### Slice 3：会员页 + 我的页

- [x] 加会员页
- [x] 我的页显示会员状态、剩余试用天数、兑换码入口

### Slice 4：订阅和兑换码

- [x] StoreKit 改成月/年会员
- [x] 兑换码闭环

### Slice 5：清旧系统和做迁移

- [x] 删除旧奖励字段依赖
- [x] 数据迁移补偿
- [x] 完整回归测试
