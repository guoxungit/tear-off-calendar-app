# 可撕日历 APP

可撕日历是一款面向喜欢仪式感和审美的年轻用户的 iOS 日历产品。核心体验不是“查日期”，而是“每天亲手撕掉今天”，让用户从数字产品里获得纸质日历本的情绪体验。

## 产品目标

- 建立每日打开和撕页习惯
- 验证用户是否愿意为日历本主题付费
- 用轻量中国日历信息增强内容价值，而不做成工具堆叠

## MVP 范围

- 今日撕页首页与首次撕页引导
- 漏撕后的连续补撕
- 公历、星期、农历、节气、传统节日和简版黄历
- 每日一句与 1 个主倒数日/纪念日
- 月视图、年视图和已撕归档
- 日历本选择页，包含免费本、付费主题本和活动兑换本

## 核心规则

- 只能撕到今天，不能预撕未来
- 漏撕后允许连续补撕
- 过往页面可查看，不可重复撕
- 奖励按累计完成页数计算，不按连续签到计算
- 活动本只能兑换，付费本可购买，两者完全分轨

## 文档

- [MVP PRD](docs/prd/tear-off-calendar-mvp-prd.md)
- [MVP 实施计划](docs/plan/tear-off-calendar-mvp-implementation-plan.md)
- [技术基线](docs/architecture/mvp-technical-baseline.md)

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
