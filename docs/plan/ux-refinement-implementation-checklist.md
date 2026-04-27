# 可撕日历 App UX 精修开发清单

## 说明

这份清单用于把当前 UX 评审结论转成可执行开发任务。

目标不是继续加功能，而是把当前 App 从“可用的日历工具”推进到“主舞台明确、层级清楚、品牌气质统一的可撕日历产品”。

本轮优化主原则：

- 首页先强化“撕页主舞台”，再展示信息
- 日历页强化浏览层级，不做第二个首页
- 我的页强化个人状态，不做入口堆叠
- 会员页强化体验说服，不做模板式权益罗列
- 纸感是主语言，玻璃感只做辅助

---

## Phase 1：首页 Today 主舞台重构

### T1. 收缩 Today 首屏信息密度，只保留绝对主舞台

- [ ] 状态：未开始
- 优先级：P0
- 目标文件：
  - [Features/Today/TodayRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Today/TodayRootView.swift)
- 当前问题：
  - 首屏纸页同时承载日期、黄历、每日一句、纪念日，主动作被稀释。
  - 用户第一眼更像在“看信息”，不是“准备撕掉今天”。
- 修改点：
  - 纸页主体只保留：
    - 年月
    - 大日期
    - 星期
    - 农历/节气一行
    - 撕页交互提示
  - 黄历、每日一句、纪念日从纸页主体下沉到次级信息区。
  - 首屏从“信息完整”改成“动作优先”。
- 差异化说明：
  - 现在：首页像“信息日历卡”
  - 修改后：首页像“可撕纸页主舞台”
- 验收标准：
  - 用户进入首页 2 秒内能明确知道主动作是“撕页”
  - 黄历/每日一句/纪念日不再与大日期竞争首屏注意力
  - 首屏视觉重心落在大日期和撕页动作上

### T2. 明确撕页可发现性

- [ ] 状态：未开始
- 优先级：P0
- 目标文件：
  - [Features/Today/TodayRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Today/TodayRootView.swift)
- 当前问题：
  - 右上角可撕交互是存在的，但提示仍偏弱。
  - 新用户可能知道“这是日历”，却未必知道“这里可以撕”。
- 修改点：
  - 右上角撕角视觉再强化一点。
  - 增加弱提示文案，例如：
    - `从右上角轻轻撕开`
    - `亲手翻过今天`
  - 未撕状态下增加一次轻微呼吸或微动效提示。
  - 已撕状态移除提示，避免干扰。
- 差异化说明：
  - 现在：交互存在，但需要用户自己发现
  - 修改后：交互被温和引导，不需要猜
- 验收标准：
  - 首次使用用户无需教学也能发现撕页入口
  - 提示存在但不喧宾夺主
  - 已撕状态不再重复提示

### T3. 重排 Today 信息层级

- [ ] 状态：未开始
- 优先级：P0
- 目标文件：
  - [Features/Today/TodayRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Today/TodayRootView.swift)
- 当前问题：
  - 农历、黄历、金句、纪念日目前层级差异不够大。
  - 页面“都重要”，结果没有绝对主次。
- 修改点：
  - 建立三层结构：
    - 一级：日期与撕页动作
    - 二级：农历 / 节气 / 节假日
    - 三级：黄历 / 每日一句 / 纪念日
  - 黄历压缩成更轻量关键词，不要大块内容
  - 金句改成弱化模块
  - 纪念日改成提醒式，不要再像第二主卡
- 差异化说明：
  - 现在：内容齐，但主次不够清晰
  - 修改后：内容仍在，但阅读路径明确
- 验收标准：
  - 用户浏览路径自然为：日期 -> 农历/节气 -> 其他内容
  - 每一块重要性可以仅凭大小、位置、颜色判断

### T4. 优化 Today 已撕后的反馈层

- [ ] 状态：未开始
- 优先级：P1
- 目标文件：
  - [Features/Today/TodayRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Today/TodayRootView.swift)
- 当前问题：
  - 已撕完成态是有的，但情绪价值还不够强。
- 修改点：
  - 已撕后改为更明确的完成反馈。
  - 把“今日完成”状态与内容展开关联起来。
  - 让撕页后的信息区更像“今日奖励内容”，而不是原始信息堆叠。
- 差异化说明：
  - 现在：完成了，但情绪上只是状态变化
  - 修改后：完成了，会有仪式感落点
- 验收标准：
  - 用户撕页后能明确感知“今天已经被留下”
  - 完成态与未完成态有清晰情绪差异

---

## Phase 2：底部导航减法与统一

### T5. 弱化底部 Liquid Glass 导航的存在感

- [ ] 状态：未开始
- 优先级：P0
- 目标文件：
  - [Shared/UI/AppChrome.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Shared/UI/AppChrome.swift)
- 当前问题：
  - 导航栏本身存在感过强，容易比首页纸页更抢眼。
- 修改点：
  - 降低高亮块凸起感、折射感、阴影感。
  - 减弱“放大镜”效果，保留轻量选中反馈。
  - 选中态更多依靠字重、微缩放和浅底材质。
- 差异化说明：
  - 现在：导航是视觉对象
  - 修改后：导航是高级基础设施
- 验收标准：
  - 首页主视觉明显强于导航栏
  - 导航栏不再成为页面第一眼关注点

### T6. 统一导航栏与页面材质语言

- [ ] 状态：未开始
- 优先级：P1
- 目标文件：
  - [Shared/UI/AppChrome.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Shared/UI/AppChrome.swift)
- 当前问题：
  - 纸感内容区与玻璃感导航存在语言割裂。
- 修改点：
  - 导航栏材质更薄，更像系统层而不是内容层。
  - 白雾、边框、高光、阴影整体降噪。
  - 调整导航与页面底部留白关系。
- 差异化说明：
  - 现在：像两个设计体系拼接
  - 修改后：像一个产品中的两个层级
- 验收标准：
  - 导航栏与页面风格统一
  - 导航的科技感不压过纸张仪式感

---

## Phase 3：日历页 Calendar 浏览层级精修

### T7. 重做月历格子的三层信息结构

- [ ] 状态：未开始
- 优先级：P1
- 目标文件：
  - [Features/Calendar/CalendarRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Calendar/CalendarRootView.swift)
- 当前问题：
  - 已经有节假日/农历信息，但格子中的第二行仍然略拥挤。
  - 日期、节假日、完成状态之间的关系还不够像成熟日历产品。
- 修改点：
  - 固定三层层级：
    - 第一层：日期数字
    - 第二层：节假日短标或农历短字
    - 第三层：完成状态
  - 节假日短名尽量压缩到 1-2 字优先
  - 完成态符号不要与节假日标签竞争
- 差异化说明：
  - 现在：信息正确，但略像数据叠加
  - 修改后：信息一眼有秩序
- 验收标准：
  - 用户一眼能区分“公历数字”和“辅助信息”
  - 节假日、农历、完成状态不互相抢第二层

### T8. 统一今天态、选中态、节假日态的优先级

- [ ] 状态：未开始
- 优先级：P1
- 目标文件：
  - [Features/Calendar/CalendarRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Calendar/CalendarRootView.swift)
- 当前问题：
  - 今天、选中、节假日三种状态叠加时，优先关系还不够绝对。
- 修改点：
  - 明确定义状态优先级：
    - 选中 > 今天 > 节假日 > 普通日
  - 避免颜色和底色同时争抢焦点
  - 调整选中态下节假日标签的明度和底色
- 差异化说明：
  - 现在：状态能看懂，但有时互相竞争
  - 修改后：状态优先级有固定规则
- 验收标准：
  - 任意一个日期格子只会有一个“最重要状态”
  - 今天/选中/节假日不会在视觉上互相打架

### T9. 精修日历详情卡

- [ ] 状态：未开始
- 优先级：P1
- 目标文件：
  - [Features/Calendar/CalendarRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Calendar/CalendarRootView.swift)
- 当前问题：
  - 详情卡信息是完整的，但现在更像数据拼接，不够像设计后的信息板。
- 修改点：
  - 标题行固定化，例如：
    - `4月24日 星期五`
  - 次级行固定为：
    - `农历 丙午年三月初八 · 暮春`
    - 若有节假日则优先显示节假日
  - 信息标签限制在 3 个以内
  - 减少同权重标签横向堆积
- 差异化说明：
  - 现在：信息是“有的”
  - 修改后：信息是“被组织过的”
- 验收标准：
  - 详情卡阅读顺序清晰
  - 无节假日和有节假日两种情况都自然

### T10. 年视图改成纯总览，不承载细节

- [ ] 状态：未开始
- 优先级：P2
- 目标文件：
  - [Features/Calendar/CalendarRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Calendar/CalendarRootView.swift)
- 当前问题：
  - 年视图目前还是偏缩小版月历，信息价值不够纯粹。
- 修改点：
  - 保留今天高亮、月份浏览功能
  - 去掉不必要的细节干扰
  - 强化“点月进入查看”的导航作用
- 差异化说明：
  - 现在：年视图像很多小月历拼一起
  - 修改后：年视图像高效索引器
- 验收标准：
  - 用户能快速定位月份
  - 年视图不会出现过高认知负担

---

## Phase 4：我的页 Profile 重构

### T11. 把“我的”页改成状态总览页

- [ ] 状态：未开始
- 优先级：P1
- 目标文件：
  - [Features/Profile/ProfileRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/ProfileRootView.swift)
- 当前问题：
  - 当前“我的”更像功能入口集合，不像用户状态总览。
- 修改点：
  - 顶部主卡优先展示：
    - 累计撕页
    - 连续撕页
    - 会员/试用状态
  - 主题、纪念日、设置整体下沉为二级区域
  - 让“我现在进行到哪里”优先于“我还能去哪”
- 差异化说明：
  - 现在：入口页
  - 修改后：状态页
- 验收标准：
  - 用户进入“我的”第一眼先读到自己的状态
  - 不需要扫完整页才能知道会员/试用情况

### T12. 外观主题入口改成内容型预览入口

- [ ] 状态：未开始
- 优先级：P1
- 目标文件：
  - [Features/Profile/ProfileRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/ProfileRootView.swift)
  - [Features/Profile/ThemeCenterView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/ThemeCenterView.swift)
- 当前问题：
  - 当前主题入口更像设置项，不像内容选择入口。
- 修改点：
  - 增加当前主题小预览
  - 明示当前正在使用的主题
  - 非会员锁定时也要能看出主题差异，而不是只有锁
- 差异化说明：
  - 现在：列表式入口
  - 修改后：预览式入口
- 验收标准：
  - 用户看到入口就知道“这里是换风格的地方”
  - 非会员也能感知主题的吸引力

### T13. 纪念日模块更贴近“今天”

- [ ] 状态：未开始
- 优先级：P2
- 目标文件：
  - [Features/Profile/ProfileRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/ProfileRootView.swift)
- 当前问题：
  - 纪念日区域更像列表摘要，不够像“与今天有关的提醒”。
- 修改点：
  - 优先显示最近一个纪念日
  - 空状态更明确地引导创建
  - 文案从列表感改成提醒式
- 差异化说明：
  - 现在：功能模块
  - 修改后：生活提醒模块
- 验收标准：
  - 用户能感知纪念日与当前生活的关联
  - 空状态更有行动引导

---

## Phase 5：会员页 Paywall 重构

### T14. 重写会员页顶部价值表达

- [ ] 状态：未开始
- 优先级：P1
- 目标文件：
  - [Features/Profile/MembershipPaywallView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/MembershipPaywallView.swift)
- 当前问题：
  - 当前会员页是标准模板：标题 + 权益列表 + 套餐卡。
  - 功能是清楚的，但产品说服力不强。
- 修改点：
  - 顶部不再只说“解锁完整可撕日历”
  - 改成场景式价值表达，例如：
    - 不断签也能补撕
    - 保留完整农历节气体验
    - 解锁全部风格日历本
  - 把产品价值讲成人的体验，而不是系统权限
- 差异化说明：
  - 现在：功能销售页
  - 修改后：体验销售页
- 验收标准：
  - 用户看前半屏就知道会员买到的“生活体验”
  - 即使不读完整权益列表，也能明白核心价值

### T15. 压缩会员权益列表

- [ ] 状态：未开始
- 优先级：P1
- 目标文件：
  - [Features/Profile/MembershipPaywallView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/MembershipPaywallView.swift)
- 当前问题：
  - 当前权益列表过于标准化，像模板生成。
- 修改点：
  - 把权益合并成 3 组以内
  - 每组更像“用户收益”而不是“功能名词”
- 差异化说明：
  - 现在：权益列表很全
  - 修改后：权益列表更能打动人
- 验收标准：
  - 权益区在更短篇幅内说清价值
  - 页面不再有明显“订阅模板感”

### T16. 强化年会员推荐逻辑

- [ ] 状态：未开始
- 优先级：P2
- 目标文件：
  - [Features/Profile/MembershipPaywallView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/MembershipPaywallView.swift)
- 当前问题：
  - 月/年套餐卡有推荐标签，但选择说服力不够强。
- 修改点：
  - 年会员卡视觉优先级更高
  - 月会员更克制
  - 副文案更像用户感知，不只是价格换算
- 差异化说明：
  - 现在：只是“推荐”
  - 修改后：让用户自然认为“年会员更合适”
- 验收标准：
  - 年会员成为明确默认选项
  - 两个套餐卡之间主次分明

### T17. 兑换码和恢复购买降权

- [ ] 状态：未开始
- 优先级：P2
- 目标文件：
  - [Features/Profile/MembershipPaywallView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/MembershipPaywallView.swift)
- 当前问题：
  - 辅助入口与主购买动作相邻，存在注意力竞争。
- 修改点：
  - 兑换码、恢复购买视觉降权
  - 保留可达性，但减少与主 CTA 的竞争
- 差异化说明：
  - 现在：同一层区域里多任务竞争
  - 修改后：主动作更专注
- 验收标准：
  - 用户更容易把注意力放在主购买动作上

---

## Phase 6：主题页 Theme Center 精修

### T18. 让主题页真正体现“主题差异”

- [ ] 状态：未开始
- 优先级：P2
- 目标文件：
  - [Features/Profile/ThemeCenterView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/ThemeCenterView.swift)
- 当前问题：
  - 当前主题缩略图主要还是色块，无法真正传递风格差异。
- 修改点：
  - 用更接近真实主题的缩略预览
  - 不只是色值，要包含纸张、角标、排版感等识别特征
- 差异化说明：
  - 现在：主题是颜色项
  - 修改后：主题是可被想象的日历本
- 验收标准：
  - 用户不点进去也能感知主题差异
  - 主题中心具有“浏览价值”

---

## Phase 7：文案与品牌语气统一

### T19. 全局文案统一成“温柔但克制”的品牌语气

- [ ] 状态：未开始
- 优先级：P2
- 目标文件：
  - [Features/Today/TodayRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Today/TodayRootView.swift)
  - [Features/Profile/MembershipPaywallView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/MembershipPaywallView.swift)
  - [Features/Profile/ProfileRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/ProfileRootView.swift)
  - [Features/Profile/ThemeCenterView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Profile/ThemeCenterView.swift)
  - 其他状态提示相关文件
- 当前问题：
  - 有些文案已经有品牌气质，有些仍偏系统或偏运营。
- 修改点：
  - 统一成：
    - 有温度
    - 不油腻
    - 不过度营销
    - 不像系统报错
- 差异化说明：
  - 现在：同一个 app 里有几种不同口吻
  - 修改后：像同一个品牌在说话
- 验收标准：
  - 锁定文案、会员文案、空状态、成功失败提示风格统一

---

## Phase 8：视觉系统统一收尾

### T20. 明确“纸感主语言，玻璃感辅助语言”

- [ ] 状态：未开始
- 优先级：P2
- 目标文件：
  - [Shared/UI/AppTheme.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Shared/UI/AppTheme.swift)
  - [Shared/UI/AppChrome.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Shared/UI/AppChrome.swift)
  - [Features/Today/TodayRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Today/TodayRootView.swift)
  - [Features/Calendar/CalendarRootView.swift](/Users/guozhaoqi/Codex/可撕日历%20APP/Features/Calendar/CalendarRootView.swift)
- 当前问题：
  - 当前同时存在纸感、卡片感、玻璃感，多种语言还没有完全统一主次。
- 修改点：
  - 纸张、留白、轻纹理作为主语言
  - 毛玻璃、悬浮、系统材质作为辅助层
  - 减少“同一种白色圆角卡片”重复出现
- 差异化说明：
  - 现在：风格元素并存
  - 修改后：风格主次明确
- 验收标准：
  - 用户能感受到统一设计母语
  - 产品风格记忆点更稳定

---

## 推荐执行顺序

1. `T1-T4`：先收紧 Today 主舞台
2. `T5-T6`：再压低导航存在感
3. `T7-T10`：精修日历浏览层级
4. `T11-T13`：重构我的页
5. `T14-T17`：重写会员页说服逻辑
6. `T18`：提升主题页预览价值
7. `T19-T20`：统一文案与视觉系统

---

## 每阶段验收重点

### Today 验收

- [ ] 用户进入首页 2 秒内知道主动作是撕页
- [ ] 首屏信息没有压过大日期和撕页动作
- [ ] 已撕状态有明确完成反馈

### Calendar 验收

- [ ] 月历格子信息层级一眼清楚
- [ ] 今天、选中、节假日三种状态优先级明确
- [ ] 详情卡不再像数据拼接

### Profile 验收

- [ ] 我的页先展示状态，再展示入口
- [ ] 主题入口具有预览价值
- [ ] 纪念日与“今天”有更强关联

### Membership 验收

- [ ] 会员页不是标准模板感
- [ ] 用户能快速理解“为什么值得开会员”
- [ ] 主购买动作明显强于辅助入口

### Visual System 验收

- [ ] 纸感是主语言
- [ ] 玻璃感是辅助语言
- [ ] 页面之间有统一品牌气质
