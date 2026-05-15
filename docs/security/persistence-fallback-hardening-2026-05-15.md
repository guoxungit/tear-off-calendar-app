# 持久化 Fallback 安全优化报告 - 2026-05-15

## 结论

本轮已在 `codex/persistence-fallback-hardening-2026-05-15` 分支完成持久化 fallback 安全优化。

当 SwiftData 持久化容器创建失败、应用只能退回内存容器时，应用现在会进入“只读保护模式”，不再展示可写主界面，避免用户继续撕页、添加纪念日、切换主题或执行本地助手写入后误以为数据已保存。

## 风险来源

原逻辑在持久化容器创建失败时会退回 `isStoredInMemoryOnly: true` 的内存容器，并继续进入主应用流程。这样用户仍然可以执行写操作，但数据只存在于本次进程内，重启后会丢失。

安全边界应为：

- 持久化可用：正常进入主界面并允许写入。
- 仅内存 fallback 可用：展示明确错误状态，阻断写入口。
- 持久化和 fallback 都失败：保持原有 fatal error，避免应用在不可用状态下继续运行。

## 已完成修改

### 1. 容器结果携带存储模式

涉及文件：

- `App/AppModelContainerFactory.swift`

处理内容：

- 新增 `AppModelContainerStorageMode`：
  - `.persistent`
  - `.volatileReadOnly`
- `AppModelContainerResult` 增加 `storageMode` 和 `allowsUserWrites`。
- fallback 成功时返回 `.volatileReadOnly`。
- warning 文案改为明确的“只读保护模式”。
- 抽出 `makeContainer(isStoredInMemoryOnly:)`，方便测试模拟 persistent 失败。

### 2. App 根视图阻断 fallback 写入口

涉及文件：

- `App/AppRootView.swift`
- `App/TearOffCalendarApp.swift`

处理内容：

- `TearOffCalendarApp` 将 `allowsUserWrites` 传入 `AppRootView`。
- `AppRootView` 在 `allowsPersistentWrites == false` 时展示“数据存储异常”页面。
- 只读保护模式下不进入今日、日历、我的主界面。
- 只读保护模式下不执行 bootstrap、会员迁移、StoreKit entitlement 刷新等写相关启动流程。
- 只保留日期刷新，避免无关写入。

### 3. 增加回归测试

涉及文件：

- `Tests/TearOffCalendarTests/CalendarFoundationTests.swift`

新增测试：

- `testModelContainerFactoryMarksFallbackAsReadOnly`

覆盖内容：

- 模拟 persistent container 创建失败。
- 验证 fallback 成功后 storage mode 是 `.volatileReadOnly`。
- 验证 `allowsUserWrites == false`。
- 验证 warning 文案包含“只读保护模式”。

## 验证命令

### 针对性测试

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test -project TearOffCalendar.xcodeproj -scheme TearOffCalendar -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.0' -only-testing:TearOffCalendarTests/CalendarFoundationTests
```

结果：通过，9 个测试，0 失败。

### 全量测试

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test -project TearOffCalendar.xcodeproj -scheme TearOffCalendar -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.0'
```

结果：通过，116 个测试，0 失败。

### Release 构建

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild build -project TearOffCalendar.xcodeproj -scheme TearOffCalendar -configuration Release -destination 'generic/platform=iOS Simulator'
```

结果：通过。

## 剩余建议

当前实现选择了最保守的安全策略：fallback 时阻断主界面。后续如果希望用户仍可浏览已有数据，需要再设计一个真正的只读数据展示模式，但这要求所有写入口都支持统一禁用状态，范围会明显扩大。

