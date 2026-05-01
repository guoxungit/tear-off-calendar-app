# 可撕日历 APP 测试报告

日期：2026-04-24
测试人：Codex
工程路径：`/Users/guozhaoqi/Codex/可撕日历 APP`
测试环境：`Xcode 26.4`，`iPhone 17 Pro Simulator (iOS 26.0)`

## 本轮测试范围

- XCTest 现有单元测试回归
- iOS 模拟器冷启动与二次启动冒烟验证
- 关键业务与 UI 状态代码审阅

## 执行结果概览

- 自动化测试：23 个执行，22 个通过，1 个失败
- 构建结果：测试目标可编译，可安装到模拟器
- 启动验证：App 可冷启动，首页与首次打开引导可正常渲染
- 阻断级崩溃：本轮未复现

## 自动化测试结果

执行命令：

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild test \
  -project TearOffCalendar.xcodeproj \
  -scheme TearOffCalendar \
  -destination 'platform=iOS Simulator,id=5D0DC363-261A-4F35-AB99-AF36D9224318'
```

结果摘要：

- `BookLibraryServiceTests`：2/2 通过
- `CalendarBrowseServiceTests`：3/3 通过
- `CalendarFoundationTests`：4 个执行，1 个失败
- `ContentEngineTests`：8/8 通过
- `TearFlowServiceTests`：6/6 通过

失败明细：

1. `CalendarFoundationTests.testSnapshotReportsCurrentBookAndTodayCompletion`
   - 现象：断言期望 `夏日浮光`，实际返回 `夏日主题`
   - 判断：更像是测试预期未同步最新种子数据，而不是运行时功能故障

## 冒烟测试结果

### 冷启动

- 卸载后重新安装并启动成功
- 首屏可正常展示
- 首次打开引导浮层可正常出现

### 二次启动

- 已有本地数据时可再次启动
- 今天页可正常渲染，无启动崩溃

## 发现的问题

### P1 阻断测试通过的问题

1. 测试预期与当前种子数据不一致
   - 文件：`Tests/TearOffCalendarTests/CalendarFoundationTests.swift`
   - 风险：导致测试套件持续红灯，掩盖真实回归

### P2 需要尽快修复的问题

1. 保存失败被静默吞掉
   - 文件：`App/AppRootView.swift`
   - 场景：首次引导点击“从今天开始”
   - 风险：用户已进入下一步，但默认本选择可能并未保存成功

2. 纪念日删除与保存失败被静默吞掉
   - 文件：`Features/Profile/AnniversaryCenterView.swift`
   - 风险：用户以为操作成功，实际数据可能未持久化

3. 活动奖励本状态文案错误
   - 文件：`Features/Books/BooksRootView.swift`
   - 现象：奖励本兑换后会显示成“免费使用中”
   - 风险：和“活动本/付费本分轨”的产品规则冲突

### P3 一致性问题

1. 倒数日计算未统一使用 `DateProvider`
   - 文件：`Features/Profile/ProfileRootView.swift`
   - 文件：`Features/Profile/AnniversaryCenterView.swift`
   - 风险：跨页面时间源不一致，不利于稳定测试和时间注入

## 当前测试缺口

- 缺少“首次打开 -> 选择默认本 -> 撕第一页”的 UI 自动化
- 缺少“活动本兑换后状态展示”的自动化断言
- 缺少“保存失败后错误反馈”的自动化覆盖
- 缺少提醒权限流转的自动化验证

## 修复建议

1. 先修复红灯测试，让自动化回到可用状态
2. 为奖励本文案补一层可单测的状态标签逻辑
3. 将保存操作从 `try?` 改为显式错误处理并反馈到界面
4. 将纪念日页面与个人中心页面的时间来源统一到 `DateProvider`
