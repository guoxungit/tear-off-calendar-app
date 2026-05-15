# 安全优化执行报告 - 2026-05-15

## 结论

本轮已在 `codex/security-hardening-2026-05-15` 分支完成第一批安全优化，重点处理会员权限失效绕过、兑换码测试数据暴露、本地助手二次确认绕过、纪念日删除确认不足、旧版迁移误授权等问题。

验证结果：

- 受影响测试：32 个通过，0 失败
- 全量测试：115 个通过，0 失败
- Release 构建：通过

## 已完成清单

### 1. 会员过期后不再保持高级权限

涉及文件：

- `Domain/Models/MembershipEntitlement.swift`
- `Domain/Services/MembershipAccessService.swift`
- `Domain/Services/ThemeAppearanceService.swift`
- `Features/Profile/ProfileRootView.swift`
- `Features/Profile/ThemeCenterView.swift`

处理内容：

- `MembershipEntitlement` 增加按日期判断的 `isActive(on:calendar:)`。
- 权限服务统一使用 `snapshot.currentDate` 判断会员是否有效。
- 主题中心、我的页不再直接用旧的 `entitlement.isActive` 展示会员状态。
- 过期会员无法使用补撕、纪念日、文本助手和高级主题。

新增验证：

- `testExpiredMemberDoesNotHaveFullAccess`
- `testExpiredMemberCannotSelectPremiumTheme`

### 2. 旧版主题迁移不再把普通解锁误判为付费会员

涉及文件：

- `Domain/Services/MembershipMigrationService.swift`

处理内容：

- 迁移补偿只认可非免费主题的 `isPurchased == true`。
- 不再把 `isUnlocked == true` 当作历史购买凭据。
- 迁移前使用日期感知的会员有效性判断。

新增验证：

- `testUnlockedOnlyLegacyThemeDoesNotGrantCompensationMembership`

### 3. 兑换码测试码只保留在 DEBUG

涉及文件：

- `Domain/Services/RedeemCodeService.swift`
- `Features/Profile/RedeemCodeView.swift`

处理内容：

- 默认本地测试兑换码使用 `#if DEBUG` 包裹。
- Release 默认兑换码配置为空。
- 兑换码页面的“本地测试码”说明只在 DEBUG 构建展示。
- 兑换成功埋点不再记录完整兑换码。

新增验证：

- `testRedeemRejectsWhenNoCodesAreConfigured`
- Release 构建通过，确认条件编译路径可编译。

### 4. 文本助手确认动作增加权限二次校验

涉及文件：

- `Domain/TextAssistant/TextAssistantExecutor.swift`
- `Domain/TextAssistant/TextAssistantModels.swift`
- `Features/TextAssistant/TextAssistantSheet.swift`

处理内容：

- `confirm` 增加 `canPerformProtectedAction` 校验。
- 用户输入到确认之间如果会员状态失效，确认动作会被拒绝。
- 新增 `unauthorized` 错误文案。

新增验证：

- `testConfirmThrowsWhenProtectedActionIsUnauthorized`

### 5. 文本助手多匹配选择不再直接执行破坏性操作

涉及文件：

- `Domain/TextAssistant/TextAssistantExecutor.swift`
- `Features/TextAssistant/TextAssistantSheet.swift`

处理内容：

- 多个纪念日匹配时，用户选择目标后会进入具体确认卡片。
- 删除、改日期、改标题、置顶、取消置顶都不会在“选择目标”时直接写入数据。

新增验证：

- `testChoosingDeleteTargetReturnsConfirmationBeforeDeleting`

### 6. 纪念日中心增加防御性会员门禁和删除确认

涉及文件：

- `Features/Profile/AnniversaryCenterView.swift`

处理内容：

- 页面内增加会员状态校验，非会员进入时只展示锁定态。
- 新增、编辑、保存、删除都增加本地权限防守。
- 删除纪念日前增加系统确认弹窗。
- 非会员点击开通会员入口会跳转会员页。

## 验证命令

### 受影响测试

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test -project TearOffCalendar.xcodeproj -scheme TearOffCalendar -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.0' -only-testing:TearOffCalendarTests/MembershipAccessServiceTests -only-testing:TearOffCalendarTests/ThemeAppearanceServiceTests -only-testing:TearOffCalendarTests/MembershipMigrationServiceTests -only-testing:TearOffCalendarTests/RedeemCodeServiceTests -only-testing:TearOffCalendarTests/TextAssistantExecutorTests
```

结果：通过，32 个测试，0 失败。

### 全量测试

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test -project TearOffCalendar.xcodeproj -scheme TearOffCalendar -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.0'
```

结果：通过，115 个测试，0 失败。

### Release 构建

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild build -project TearOffCalendar.xcodeproj -scheme TearOffCalendar -configuration Release -destination 'generic/platform=iOS Simulator'
```

结果：通过。

## 未完成/建议下一步

### P2. 持久化失败降级模式继续收敛

当前扫描报告中提到的 SwiftData 持久化 fallback 仍建议继续处理。这个改动会影响应用启动链路、写入入口和全局错误状态，范围比本轮权限修复更大，建议单独作为下一步任务执行：

- 启动时标记当前是否处于临时内存容器。
- 临时容器模式下禁用会造成用户误以为已保存的写操作。
- 在今日页、纪念日、主题、会员入口展示明确的持久化异常提示。
- 增加容器创建失败的回归测试或启动集成验证。

### P2. 兑换码后端接入策略

当前仅完成“本地测试码不进 Release 默认配置”的收敛。正式上线前仍需要：

- 将兑换码校验迁移到服务端。
- 本地只保存已兑换状态和 entitlement 快照。
- 失败原因不要泄露兑换码是否存在、是否过期的内部细节，除非产品上明确需要。

