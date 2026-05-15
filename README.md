# 可撕日历 APP

可撕日历是一款 iOS 日历应用，核心体验不是单纯查日期，而是每天亲手撕掉今天的日历页，用接近纸质日历本的方式记录日子、纪念日和生活节奏。

当前版本以 SwiftUI + SwiftData 实现，主线已经从“单本日历付费”调整为“会员解锁完整功能 + 兑换码解锁”。

## 当前状态

- 今日页：支持每日撕页、撕页动效、完成态反馈、漏撕后的补撕权限控制。
- 日历页：支持月视图、年视图、今日跳转、月份跳转、已撕状态、节假日/调休/周末休标签。
- 我的页：支持会员状态、兑换码入口、主题中心、纪念日中心、提醒设置、App 图标切换和设置页。
- 会员体系：使用 StoreKit 2 自动续费订阅配置，包含月会员、年会员和兑换码解锁路径。
- 本地文字助手：支持添加、查询、删除、修改、置顶纪念日，也支持日期计算、倒计时、节假日和黄历查询。
- 内容数据：内置 2024...2026 中国节假日、黄历数据和每日一句，离线即可渲染。
- 安全加固：已处理会员过期权限、兑换码测试码、文本助手确认动作、纪念日删除确认和持久化失败降级保护。

## 核心产品规则

- 基础用户可使用每日撕页的核心体验。
- 会员用户可使用完整功能，包括补撕、纪念日、主题、App 图标、本地文字助手等高级能力。
- 兑换码成功后按会员态解锁完整功能。
- 只能撕到今天，不能预撕未来日期。
- 过往页面可查看，不可重复撕。
- 会员权限按当前日期判断，过期后不再保留高级权限。

## 本地文字助手

文字助手是当前版本的重要新增能力，入口在 App 内以弹窗形式打开，并受会员权限保护。

已支持的指令类型包括：

- 纪念日：添加、查询、搜索、删除、清空、改日期、改名称、置顶、取消置顶。
- 日期查询：查星期、节假日、下一个节假日、本周调休、全年假期天数。
- 日期计算：距离某天还有几天、某天过去多少天、两个日期相差几天、某天前后 N 天、今年还剩几天。
- 黄历查询：查询某日宜忌、查询本月/下月适合结婚/搬家/开业/出行的日子。

所有写入类动作都需要本地确认；会员状态在确认时会再次校验，避免权限变化后继续执行受保护操作。

## 技术栈

- iOS 17+
- Swift 6
- SwiftUI
- SwiftData
- StoreKit 2
- XcodeGen 项目配置：`project.yml`
- 单元测试：`Tests/TearOffCalendarTests`

## 项目结构

```text
App/                    App 入口、依赖容器、路由、偏好设置、StoreKit 配置
Features/               今日、日历、我的、本地文字助手等页面
Domain/                 模型、服务、会员权限、撕页流程、文字助手解析与执行
Data/                   内置节假日、黄历、每日一句等生成数据
Shared/                 通用 UI、主题、日期工具
Tests/                  单元测试
docs/                   PRD、计划、架构、测试、安全报告和视觉原型
Scripts/                构建、测试、数据更新脚本
```

## 开发命令

本机 `xcode-select` 可能指向 Command Line Tools，项目脚本会显式使用完整 Xcode：

```sh
Scripts/build-ios.sh
Scripts/test-ios.sh
```

如果要让 Xcode 插件和全局命令也稳定工作，需要把系统开发目录切到完整 Xcode：

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

## 验证状态

当前本地验证：

- 全量单元测试：116 个通过，0 失败
- 测试命令：`Scripts/test-ios.sh`

最近一次 Release 构建记录：

- Release 构建：通过
- 记录文档：[安全优化执行报告](docs/security/security-hardening-execution-2026-05-15.md)

常用验证命令：

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild test \
  -project TearOffCalendar.xcodeproj \
  -scheme TearOffCalendar \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild build \
  -project TearOffCalendar.xcodeproj \
  -scheme TearOffCalendar \
  -configuration Release \
  -destination 'generic/platform=iOS Simulator'
```

## 日历数据

中国法定节假日数据来自 [holiday-cn](https://github.com/NateScarlet/holiday-cn)，当前冻结到本地 `2024...2026`，用于离线稳定渲染。

黄历数据来自 [6tail/lunar-python](https://github.com/6tail/lunar-python)，当前冻结到本地 `2024...2026`，用于离线展示干支、每日宜忌、冲煞、彭祖百忌、吉神凶煞、方位、胎神、纳音、星宿和黄道黑道等信息。`6tail/lunar-python` 和节假日数据源均为 MIT License，发布前需要在 App 的关于页保留数据来源和 license attribution。

更新节假日数据：

```sh
Scripts/update_holidays.py 2024 2025 2026 2027
```

更新黄历数据：

```sh
python3 -m pip install lunar_python
Scripts/update_almanac.py 2024 2025 2026
```

如果本机 Python 证书链未配置导致 TLS 校验失败，可临时加 `--insecure`，但只建议在可信网络下使用。

## 关键文档

- [MVP PRD](docs/prd/tear-off-calendar-mvp-prd.md)
- [会员制改版说明](docs/prd/membership-revision-dev-spec.md)
- [MVP 实施计划](docs/plan/tear-off-calendar-mvp-implementation-plan.md)
- [会员改版实施清单](docs/plan/membership-revision-implementation-checklist.md)
- [技术基线](docs/architecture/mvp-technical-baseline.md)
- [安全扫描报告](docs/security/codebase-security-scan-2026-05-15.md)
- [安全优化执行报告](docs/security/security-hardening-execution-2026-05-15.md)
