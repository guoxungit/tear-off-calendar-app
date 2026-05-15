# 可撕日历 APP 全仓库安全扫描报告

扫描日期：2026-05-15  
扫描范围：`/Users/guozhaoqi/Codex/可撕日历 APP` 整个代码库  
扫描方式：Codex Security 分阶段扫描，使用子代理分区审查；主流程完成威胁建模、发现、验证、攻击路径分析和覆盖闭环。

## 结论

本仓库目前是本地优先的 SwiftUI/SwiftData 单用户 iOS App，没有服务端、WebView、远程 API、动态代码执行、命令执行、文件上传、SQL 拼接或敏感系统权限残留。因此没有发现 RCE、SSRF、SQL 注入、XSS、跨租户越权这类高危远程漏洞。

真正需要处理的是会员权益和本地数据完整性：会员有效期没有参与授权判断、测试兑换码会直接授予会员、旧日历本迁移可能把本地旧字段转换成永久会员、文字助手确认流程缺少二次授权/二次确认。这些问题如果进入发布版本，会影响付费功能边界和用户本地纪念日数据。

## Findings

### Finding 1: 会员有效期没有参与授权判断，过期权益仍可能解锁会员功能

- Priority: P2
- Severity: medium
- Confidence: high
- CWE: CWE-863 Incorrect Authorization
- Affected lines:
  - `Domain/Models/MembershipEntitlement.swift:18`
  - `Domain/Services/MembershipAccessService.swift:40`
  - `Domain/Services/ThemeAppearanceService.swift:30`
  - `Domain/Services/ThemeAppearanceService.swift:56`

#### Summary

`MembershipEntitlement` 包含 `expireAt` 和 `lastVerifiedAt`，但 `isActive` 只返回 `hasAccess`。所有会员门禁最终都依赖这个布尔值，导致只要本地 entitlement 写过 `hasAccess: true`，即使 `expireAt` 已经过期，也会继续被当成有效会员。

影响面包括补撕、纪念日、文字助手、主题/App 图标等会员功能。兑换码路径会写入有限期 entitlement，StoreKit 恢复路径也会写入 expiration date，因此这个根因会放大多个入口的授权问题。

#### Validation

- [x] 入口确认：`RedeemCodeService` 和 `MembershipStore` 都会生成带 `expireAt` 的 `MembershipEntitlement`。
- [x] 根因确认：`MembershipEntitlement.isActive` 忽略 `expireAt`。
- [x] 授权链确认：`MembershipAccessService.hasFullAccess` 只调用 `isActive`。
- [x] Sink 确认：`ThemeAppearanceService.selectBook`、文字助手和纪念日入口都使用会员快照判断功能可用性。
- [ ] 动态测试：`xcodebuild test` 被现有测试编译错误阻断，未执行到运行期断言。

证据：现有 `MembershipAccessServiceTests.testMemberHasFullAccess` 只覆盖未过期会员，没有覆盖“`hasAccess == true` 但 `expireAt < now`”的场景。

#### Attack Path

1. 用户通过兑换码、订阅恢复、旧数据迁移或本地偏好恢复得到 `hasAccess: true` 的会员快照。
2. 该快照即使包含已过期的 `expireAt`，`isActive` 仍返回 `true`。
3. 会员门禁调用 `hasFullAccess` 或 `canUseTextAssistant/canUseAnniversary/canUseCatchUpTear`。
4. App 放行会员功能，用户继续使用过期权益。

#### Severity Analysis

这是付费功能授权绕过，但当前 App 没有服务端和跨用户边界，攻击影响主要是同一设备上的会员权益错误放行，因此定为 medium / P2。

#### Remediation

把会员有效性判断集中到一个带当前日期的 API，例如 `isActive(on:)`，至少检查：

- `hasAccess == true`
- `expireAt == nil || expireAt >= currentDate`
- 对订阅来源优先以 StoreKit 当前权益刷新结果为准

新增测试：过期兑换码、过期订阅快照、无过期 legacy compensation、未来过期日期。

### Finding 2: 本地测试兑换码在 UI 和服务中硬编码，提交后可直接授予会员

- Priority: P2
- Severity: medium
- Confidence: high
- CWE: CWE-798 Use of Hard-coded Credentials, CWE-489 Active Debug Code
- Affected lines:
  - `Domain/Services/RedeemCodeService.swift:51`
  - `Domain/Services/RedeemCodeService.swift:79`
  - `Domain/Services/RedeemCodeService.swift:90`
  - `Features/Profile/RedeemCodeView.swift:32`
  - `Features/Profile/RedeemCodeView.swift:81`
  - `Features/Profile/RedeemCodeView.swift:135`

#### Summary

`RedeemCodeService` 默认内置 `WELCOME-365`、`SPRING-GIFT`、`MONTH-30`，并且 `RedeemCodeView` 在页面里明文展示这些“本地测试码”。用户输入这些码后，服务会直接创建 `hasAccess: true` 的会员 entitlement 并写入 `AppPreferencesStore`。

如果该逻辑进入发布包，任何用户都可以不经过购买直接获得会员期限。

#### Validation

- [x] source：兑换码输入框接受用户输入。
- [x] control：默认有效码在 app 代码中硬编码。
- [x] disclosure：UI 明文展示成功测试码。
- [x] sink：兑换成功后调用 `updateMembershipEntitlement`。
- [ ] 动态测试：测试编译被现有 `ModelContainer` 导入错误阻断。

#### Attack Path

1. 用户打开兑换码页。
2. 页面直接提示 `WELCOME-365`、`SPRING-GIFT`、`MONTH-30`。
3. 用户提交任一测试码。
4. App 写入会员 entitlement，放行会员功能。

#### Severity Analysis

这是直接的付费功能绕过。因为当前代码注释和 UI 标明“本地测试码”，且没有服务端生产兑换体系，按 medium / P2 处理。

#### Remediation

发布版本不要包含默认有效码和“本地测试码” UI。最小修复：

- Debug 环境才注入 mock codes。
- Release 环境必须走服务端或 App Store Offer Code / signed code 校验。
- 事件日志只记录脱敏 code id，不记录完整兑换码。

### Finding 3: 旧日历本迁移会把本地 `isUnlocked/isPurchased` 转换成永久会员

- Priority: P2
- Severity: medium
- Confidence: medium-high
- CWE: CWE-863 Incorrect Authorization, CWE-840 Business Logic Error
- Affected lines:
  - `Domain/Services/MembershipMigrationService.swift:33`
  - `Domain/Services/MembershipMigrationService.swift:35`
  - `Domain/Services/MembershipMigrationService.swift:42`
  - `Domain/Models/CalendarBook.swift:14`
  - `Domain/Models/CalendarBook.swift:15`

#### Summary

迁移逻辑读取所有 `CalendarBook`，只要发现非免费书 `isPurchased || isUnlocked`，就授予 `legacyCompensation` 会员，并且 `expireAt: nil`。这个判断没有区分真实购买、活动兑换、临时解锁或本地污染数据，也没有 StoreKit 收据/交易复核。

#### Validation

- [x] source：`CalendarBook.isUnlocked/isPurchased` 是本地 SwiftData 可持久化字段。
- [x] root control：迁移只检查非免费书和两个本地布尔字段。
- [x] sink：写入 `hasAccess: true` 且 `expireAt: nil`。
- [x] existing test：`MembershipMigrationServiceTests` 已证明任一 purchased theme 会授予 compensation。
- [ ] 动态测试：未新增 PoC 测试，当前测试编译失败阻断整体 test run。

#### Attack Path

1. App 启动时执行 `migrateIfNeeded`。
2. 本地 SwiftData 中存在非免费书，且 `isUnlocked` 或 `isPurchased` 为 true。
3. 迁移逻辑不验证来源，直接授予永久会员。
4. 后续会员门禁用该 entitlement 放行所有会员功能。

#### Severity Analysis

如果这是一次有意的历史购买补偿，业务上可能接受；但当前实现会把“活动/临时/污染的本地解锁状态”也提升为永久会员。因为攻击者主要是本机用户或被污染的本地数据，定为 medium / P2。

#### Remediation

迁移时不要用 `isUnlocked` 作为购买证据。建议：

- 只认可明确的历史购买来源字段或 StoreKit 交易记录。
- 对活动本、兑换本、临时解锁本排除。
- 给 legacy compensation 设置可追踪来源和迁移审计事件。
- 加测试覆盖 `isUnlocked == true && isPurchased == false` 不应授予永久会员，除非产品明确要求。

### Finding 4: 文字助手确认阶段没有重新检查会员门禁

- Priority: P3
- Severity: low
- Confidence: medium
- CWE: CWE-862 Missing Authorization
- Affected lines:
  - `Features/TextAssistant/TextAssistantSheet.swift:525`
  - `Features/TextAssistant/TextAssistantSheet.swift:561`
  - `Domain/TextAssistant/TextAssistantExecutor.swift:270`
  - `Domain/TextAssistant/AnniversaryRepository.swift:17`
  - `Domain/TextAssistant/AnniversaryRepository.swift:84`
  - `Domain/TextAssistant/AnniversaryRepository.swift:169`

#### Summary

`sendCommand(_:)` 在发送文字指令时检查 `canUseTextAssistant`，但 `confirm(_:)` 直接执行 pending action，没有再次检查会员状态。用户在仍有权限时生成确认卡片后，如果会员状态失效，再点击确认仍可能完成添加、删除、修改或置顶操作。

#### Validation

- [x] source：本地文字输入生成 `TextAssistantPendingAction`。
- [x] broken control：`confirm(_:)` 不读取最新会员快照。
- [x] sink：`TextAssistantExecutor.confirm` 调用 repository 写 SwiftData。
- [x] counterevidence：正常 UI 入口的发送阶段有会员门禁。
- [ ] 动态测试：未执行到 UI race/状态切换 PoC。

#### Attack Path

1. 用户有会员时输入删除/修改纪念日指令。
2. App 生成 pending confirmation。
3. 会员状态在确认前过期、被刷新为空或被撤销。
4. 用户点击确认，`executor.confirm` 仍执行 SwiftData 写操作。

#### Severity Analysis

这是同一用户本地功能门禁缺口，窗口较窄，没有跨用户或远程影响，因此定为 low / P3。但它暴露了一个架构问题：执行层没有权限参数，未来新增入口可能直接调用 executor。

#### Remediation

在 `confirm(_:)` 中重新检查 `canUseTextAssistant`；更稳妥的是让执行层显式接收 `MembershipAccessSnapshot` 或把 destructive action 执行封装在带权限检查的 service 中。

### Finding 5: 文字助手多匹配删除/编辑把“选择目标”当成最终确认

- Priority: P3
- Severity: low
- Confidence: high
- CWE: CWE-841 Improper Enforcement of Behavioral Workflow
- Affected lines:
  - `Features/TextAssistant/TextAssistantSheet.swift:339`
  - `Features/TextAssistant/TextAssistantSheet.swift:368`
  - `Domain/TextAssistant/TextAssistantExecutor.swift:283`
  - `Domain/TextAssistant/TextAssistantExecutor.swift:297`
  - `Domain/TextAssistant/TextAssistantExecutor.swift:305`
  - `Domain/TextAssistant/TextAssistantExecutor.swift:313`

#### Summary

单一目标的删除/编辑会展示取消/确认按钮；但多匹配时，用户点击候选项会直接执行删除、改名、改日期、置顶或取消置顶。按钮文案是“删除”或“选择”，没有最终确认步骤。

#### Validation

- [x] source：用户输入可匹配多个纪念日。
- [x] control：多匹配路径返回选择列表。
- [x] sink：点击候选直接调用具体 `confirm`。
- [x] impact：本地纪念日可能被误删或误改。

#### Attack Path

1. 用户输入模糊删除/修改指令，例如“删除生日”。
2. App 找到多个候选。
3. 用户点击某个候选，以为只是选择目标。
4. App 立即执行破坏性操作。

#### Severity Analysis

这是本地数据完整性/误操作风险，不是远程攻击漏洞，因此定为 low / P3。

#### Remediation

多匹配路径应拆成两步：先选择目标，再展示与单一目标一致的“取消/确认”卡片。删除全部、删除单个、改名、改日期应统一确认模型。

## Coverage Closure

| Area | Disposition | Evidence |
|---|---|---|
| StoreKit purchase verification | suppressed | `MembershipStore.purchase` 只接受 `.verified(transaction)`；未验证交易直接失败。 |
| StoreKit restore expired records | suppressed | `Transaction.currentEntitlements` 只处理当前 verified entitlement；但最终仍受 Finding 1 的本地有效期判断影响。 |
| AnniversaryCenterView self gate | suppressed / hardening recommended | 当前 `router.showAnniversaryCenter()` 调用点在 Profile、Today、Calendar 中均有上游 `canUseAnniversary` 或只在会员分支显示；没有 deep link 或外部路由证据。建议 View 内也做防御式门禁。 |
| Today tear flow repeat/future page | suppressed | UI 无用户可控日期输入；`TearFlowService` 有重复 dayKey 和未来 pageDate 检查。系统时间前移属于本地时间完整性产品风险。 |
| SwiftData persistent failure fallback | deferred hardening | `AppModelContainerFactory` 会 fallback 到内存容器并继续进入可写 UI。当前是本地可用性/数据完整性风险，不是远程安全漏洞；建议发布前决定是否改为只读/恢复模式。 |
| Static JSON/generated almanac/quotes | suppressed | 资源名硬编码，来自 bundle；无网络、动态执行、文件写入或用户可控 URL。 |
| Info.plist permissions | not applicable | 未发现麦克风、语音识别、相册、定位、日历等敏感权限声明残留。 |
| Query/SQL/command/network sinks | not applicable | 全仓库搜索未发现 URLSession、Process、eval、SQL 拼接、WebView、远程接口等高危 sink。 |

## Verification

已尝试执行：

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test -project TearOffCalendar.xcodeproj -scheme TearOffCalendar -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.0'
```

结果：测试未通过，原因是现有测试代码编译失败：

```text
Tests/TearOffCalendarTests/TextAssistantAlmanacTests.swift:244:52: error: cannot find type 'ModelContainer' in scope
```

这看起来是测试文件缺少 `import SwiftData`，不是本次扫描修改造成。本次报告的验证以静态代码追踪、现有测试证据和子代理逐文件审查为主。

## Reviewed Coverage

已由主流程和子代理逐行审查或补充搜索覆盖：

- App 启动、路由、持久化、Info.plist
- 会员、兑换码、StoreKit、迁移、主题服务
- 文字助手解析、执行、确认、纪念日 repository
- Today、Calendar、Profile、Paywall、Reminder、Settings、Theme、Anniversary 页面
- Domain models、日期工具、Shared UI
- 静态节假日/黄历/每日一句数据读取

未发现高危远程攻击面。下一步最值得先修的是 Finding 1，因为它是多个会员门禁共享的根因。
