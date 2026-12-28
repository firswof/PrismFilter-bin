# PrismFilter Lua 脚本接口文档

本文档是 PrismFilter 内置 Lua 过滤脚本的**完整接口参考与开发指南**，面向两类读者：想在 Lua 里实现界面（页签）表达不了的过滤逻辑的**用户**，以及需要准确检索接口契约的 **AI 助手**。程序内已固化 75 个 PF/PFH 工具函数（用户模板只含接口声明速查，不含实现），文档中的示例可直接复制使用。

> **事实来源**：引擎契约以 `libs/filterengine/include/filterengine/luahooks.hpp` 为准；75 个 PF/PFH 函数以 `lua/pf_infra.lua` 为单一来源（构建期加密为 `lua/pf_infra_enc.inc`，由 `LuaInfra.cpp` 在用户脚本前/后两阶段注册）；用户模板 `PrisLuaEditor.cpp::kDefaultScript`（与 `tests/pf_skeleton.lua` 同源）只含接口声明速查与规则区。本文所有函数签名、字段口径、基位约定均与上述来源一致。

---

<a id="guide"></a>

## 读者指引：按你的目标选路径

| 你的目标 | 推荐阅读路径 |
|---|---|
| **不会编程，想让 AI 帮我写规则** | 先看[用 AI 帮你写 Lua 过滤规则](LUA_AI_GUIDE.md)：优先让 AI Agent 直接读本文档并写规则；只用网页聊天 AI 时才复制附录模板，之后按指引贴进骨架规则区 |
| **只想加一两条简单规则** | [第 1 章](#ch1)（5 分钟跑通）→ 到 [第 7 章](#ch7)挑一个示例改参数，直接用 |
| **想系统掌握、写复杂脚本** | 按 1 → 8 顺序通读；重点精读第 2 章（执行模型）与第 3 章（全局输入） |
| **只想查某个函数的签名和参数** | 直接跳 [第 5 章](#ch5)（PF）/ [第 6 章](#ch6)（PFH）；每章开头有速查表，每个函数按「用途 / 参数 / 返回 / 示例」固定格式书写 |
| **脚本不生效 / 结果不对，要排错** | 直接看[第 8 章](#ch8)，逐条对照 |
| **AI / 自动化检索** | 先读下方「术语速览」对齐口径；第 3 章有 feat 28 字段全表；第 5/6 章函数速查表可一次性枚举全部接口；所有数组 1-based、函数名大小写敏感 |

<a id="glossary"></a>

## 术语速览（通俗口径）

| 术语 | 通俗解释 |
|---|---|
| 放行 / 拒绝 | `red_check` 返回 `true` = 这注号码保留进结果；`false` = 丢弃 |
| 谓词 | 只做判断、不改任何东西的函数；同样的输入永远得到同样的结果 |
| 遗漏 | 某号码连续多少期没开出（上期刚开出 = 0） |
| 热号 / 冷号 | 遗漏 ≤ 5 / ≥ 15 的号码（程序固定口径） |
| 重号 / 邻号 | 与上期开出相同的号码 / 与上期号码相差 1 的号码 |
| 快照 | 写死在脚本里的一份数据副本；方案自带，不依赖程序当前状态 |
| AC 值 | 6 个号码两两之差中"不同差值的个数 − 5"，衡量号码散乱程度 |
| 1-based | 数组第一个元素的下标是 1（Lua 标准习惯），不是 0 |

## 目录（点击标题 / 函数名直达）

> 目录按「入门 → 核心契约 → 函数参考 → 实战与排错」四层递进。小标题、每个函数、每个示例、每条陷阱都可直接点击跳到正文；函数较多，另附两张紧凑索引表，一行能定位多个函数。

**导航**

- [读者指引：按你的目标选路径](#guide)
- [术语速览（通俗口径）](#glossary)

**第一部分 · 入门**

1. [第一步：5 分钟跑通](#ch1)
   - [1.1 最简脚本](#ch1-1)
   - [1.2 脚本怎么进方案](#ch1-2)
   - [1.3 两个快捷入口](#ch1-3)
2. [执行模型：脚本何时、如何被调用](#ch2)

**第二部分 · 核心契约**

3. [全局输入：`red` / `feat` / `PF_SNAPSHOT`](#ch3)
   - [3.1 `red` —— 本注 6 个红球](#ch3-1)
   - [3.2 `feat` —— 28 个特征字段](#ch3-2)
   - [3.3 `PF_SNAPSHOT` —— 方案内嵌的全量历史](#ch3-3)
4. [索引基位约定（务必先读）](#ch4)

**第三部分 · 函数参考**

5. [`PF` 工具库（39 个）](#ch5)
   - [5.0 函数速查表](#ch5-0)
   - [5.1 基础判定（8 个）](#ch5-1)
   - [5.2 数组 / 表通用（19 个）](#ch5-2)
   - [5.3 标量值判定（6 个）](#ch5-3)
   - [5.4 号码 / 位次关系（6 个）](#ch5-4)

   **PF 函数索引**（点函数名直达定义；斜杠表示同一个标题下合并说明的几个函数）

   | 基础判定（8） | 数组 / 表（19） | 标量判定（6） | 号码 / 位次（6） |
   |---|---|---|---|
   | [countIn](#fn-pf-countin) | [total / average](#fn-pf-total) | [inSet / notInSet](#fn-pf-inset) | [posOf](#fn-pf-posof) |
   | [posIn / posNotIn](#fn-pf-posin) | [minOf / maxOf](#fn-pf-minof) | [oneOf](#fn-pf-oneof) | [adjacent](#fn-pf-adjacent) |
   | [allIn](#fn-pf-allin) | [countIf](#fn-pf-countif) | [between](#fn-pf-between) | [consecRuns](#fn-pf-consecruns) |
   | [equ / like](#fn-pf-equ) | [indexOf](#fn-pf-indexof) | [inRanges / notInRanges](#fn-pf-inranges) | [gaps](#fn-pf-gaps) |
   | [cnt](#fn-pf-cnt) | [distinct / uniqCount](#fn-pf-distinct) | | [tailGroups](#fn-pf-tailgroups) |
   | [sameLine](#fn-pf-sameline) | [sortCopy](#fn-pf-sortcopy) | | [zoneOf](#fn-pf-zoneof) |
   | | [any / all / none](#fn-pf-any) | | |
   | | [map / filter](#fn-pf-map) | | |
   | | [equAny / likeAny](#fn-pf-equany) | | |
   | | [key / keySet / keyHit](#fn-pf-key) | | |

6. [`PFH` 历史缓存（15 个）](#ch6)
   - [6.0 函数速查表](#ch6-0)
   - [6.1 历史可用性（1 个）](#ch6-1)
   - [6.2 上期信息（3 个）](#ch6-2)
   - [6.3 遗漏与冷热（5 个）](#ch6-3)
   - [6.4 与上期的关系（2 个）](#ch6-4)
   - [6.5 历史特征值（4 个）](#ch6-5)

   **PFH 函数索引**（`field` 的合法取值见 6.5 正文）

   | 可用性 / 上期 | 遗漏与冷热 | 与上期关系 | 历史特征值 |
   |---|---|---|---|
   | [exists](#fn-pfh-exists) | [omit](#fn-pfh-omit) | [repeatCount / neighborCount](#fn-pfh-repeatcount) | [valueSet](#fn-pfh-valueset) |
   | [prevRed / prevSum / prevBlue](#fn-pfh-prevred) | [hotSet / coldSet](#fn-pfh-hotset) | | [inRecent / notInRecent](#fn-pfh-inrecent) |
   | | [hotCount / coldCount](#fn-pfh-hotcount) | | [freq](#fn-pfh-freq) |

**第四部分 · 实战与排错**

7. [综合实战示例](#ch7)
   - [示例 1：离散和值 + 多区间 + 排除集合](#ex1)
   - [示例 2：历史动态杀号（和值 / 区间比 / 和值尾不重复）](#ex2)
   - [示例 3：冷热 + 与上期关系（Lua 独有能力）](#ex3)
   - [示例 4：形态组合（连号 / 同列三连 / 区域比 / 最大邻距）](#ex4)
   - [示例 5：胆码 + 逐位 + 尾数（综合）](#ex5)
   - [示例 6：直接读更早的历史（超出 PFH 101 期窗口）](#ex6)
8. [常见陷阱与排错](#ch8)
   - [8.1 Lua 5.5 与 5.1 的差异](#ch8-1)
   - [8.2 `step[1]` 是占位值，不是下标 0](#ch8-2)
   - [8.3 不要长期持有 `red` / `feat` 引用，不要修改它们](#ch8-3)
   - [8.4 脚本必须无状态](#ch8-4)
   - [8.5 `indexOf` / `posOf` 找不到返回 `nil`](#ch8-5)
   - [8.6 `PF.sum` / `PF.odd` / `PF.ac` 是占位，不是函数](#ch8-6)
   - [8.7 历史条件必须考虑无历史场景](#ch8-7)
   - [8.8 性能：便宜条件放前面](#ch8-8)
   - [8.9 运行期报错会拒绝该注并汇总](#ch8-9)
   - [8.10 语法检查](#ch8-10)

**附录**

- [feat 与页签的同口径映射](#appendix)
---

<a id="ch1"></a>

## 1. 第一步：5 分钟跑通

> 本章目标：用最小改动让一个 Lua 规则真正跑起来。不需要理解全部契约。

<a id="ch1-1"></a>

### 1.1 最简脚本

进入「Lua 脚本」页，点「插入过滤骨架」，然后把 `red_check` 改成：

```lua
function red_check(red, feat)
    if feat.sum < 60 or feat.sum > 139 then return false end
    return true
end
```

点「启用」→ 开始计算。这个脚本的含义：**和值不在 60~139 的组合全部拒绝**。

- `return true` = 放行该注；`return false` = 拒绝该注。
- 骨架里 `PF.*` / `PFH.*` 函数与底部调用入口（同步 `red`/`feat`）已写好，**你通常只需要改 `red_check` 的函数体**。

<a id="ch1-2"></a>

### 1.2 脚本怎么进方案

Lua 脚本保存在**方案文件**里（不是独立 `.lua` 文件）：

- 你在编辑器里写脚本 → 保存方案 → 脚本（含内嵌历史快照）随方案一起存；
- 换机器、清空「历史数据」页、保存方案时不勾选「打包历史」，脚本及其历史数据都不受影响——历史已内嵌在脚本头部的 `PF_SNAPSHOT`，方案自包含、可复现。

<a id="ch1-3"></a>

### 1.3 两个快捷入口

| 入口 | 作用 | 何时用 |
|---|---|---|
| **插入过滤骨架** | 写入带当前全量历史的骨架：PF/PFH 全部函数 + 带示例的 `red_check` | 从零手写规则 |
| **按历史生成过滤** | 根据当前历史一键生成完整脚本：冷热号列表 + 近期形态杀号条件，逐项带通过率注解 | 想要一个能直接跑的"高覆盖率"起点，再改参数 |

> 惯例：**能用页签（特征约束 / 逐位约束 / 号码集合）表达的约束留在页签**（C++ 实现快一个数量级）；Lua 负责页签表达不了的部分——离散集合、多区间、历史动态、跨期比较、任意统计量。

**编辑器手感**：`Tab` / `Shift+Tab` 对光标所在行或框选的多行加 / 减一级缩进（4 空格），整块算一次撤销；`Home` / `End` 跳当前行行首 / 行尾，`Ctrl+Home` / `Ctrl+End` 跳全文首 / 尾，只移动光标、不引起页面跳转；`Ctrl+/`（或工具栏、右键菜单的「注释/取消注释」）对光标所在行或框选的多行批量加、去行首 `-- `，缩进保留、空行跳过，整块算一次撤销；`Ctrl+Z` / `Ctrl+Y` 撤销重做，语法校验只做编译检查、不执行脚本（发现错误会跳到出错行并把焦点交回编辑区，可直接用方向键移动光标）；载入脚本、插入过滤骨架、按历史生成过滤换入新文本后，光标与选区回到脚本开头。

---

<a id="ch2"></a>

## 2. 执行模型：脚本何时、如何被调用

> 一句话：**脚本加载一次，然后每个号码组合来"问"一次能不能通过**。理解下表 7 条规则，就能避开绝大多数"结果不对"的困惑：

| 契约 | 说明 |
|---|---|
| **加载一次** | 每个工作线程持有独立的 `lua_State`，构造时 `luaL_dostring(script)` **执行一次**：顶层 `PF_SNAPSHOT` 建表、PF/PFH 函数定义、`PFH` 缓存预计算都只做一次。 |
| **每注一次** | 之后引擎对每个通过其它约束的 6 红组合调用一次 `red_check(red, feat)`。百万级组合 = 百万次调用，所以函数体要尽量便宜。 |
| **多线程并发** | 启用 Lua 时多线程并行，每线程**各自加载一份脚本副本**。脚本必须是**无状态谓词**：不要跨调用累计变量、不要依赖调用顺序、不要用模块级计数器。 |
| **表原地复用** | `red` / `feat` 两张表在调用间**原地更新**，不是每次新建。可以读，但**不要把引用长期保存到别处**（见 [陷阱 8.3](#ch8-3)）。 |
| **蓝球不参与** | `red_check` 阶段 `feat.blue` 等蓝球字段**恒为 0**，蓝球由蓝球页的点选集合与特征约束独立判定。不要用蓝球字段做判断。 |
| **错误即拒绝** | 语法错误 → 启动/启用时报错（有行号）；运行期脚本报错 → 引擎记一次错误并**拒绝该注**，不会让坏组合漏出。错误次数会在界面汇总。 |
| **顶层预算 / 取消** | 顶层加载有指令预算（防死循环）；计算中点"停止"会中止脚本执行。不要在顶层写重计算。 |

**性能原则**：把最可能拒绝、最便宜的条件写在 `red_check` 最前面（`return false` 越早越好）。例如先判 `feat.sum` 范围，再做历史集合查询。

---

<a id="ch3"></a>

## 3. 全局输入：`red` / `feat` / `PF_SNAPSHOT`

> 脚本能拿到的全部数据就这三样：本注的 6 个红球（`red`）、28 个特征值（`feat`）、方案内嵌的全量开奖历史（`PF_SNAPSHOT`）。本节给出精确口径。

<a id="ch3-1"></a>

### 3.1 `red` —— 本注 6 个红球

```lua
-- red[1] < red[2] < ... < red[6]，均为 1..33 的整数
-- 例：red = {3, 4, 10, 13, 16, 25}
local minBall = red[1]   -- 最小号
local maxBall = red[6]   -- 最大号
```

`red` 同时是全局值和 `red_check` 的第一个参数，二者指向同一张表；用参数写法更清晰。

<a id="ch3-2"></a>

### 3.2 `feat` —— 28 个特征字段

`feat` 是界面「特征约束」页与「逐位约束」页**全部参数的同口径镜像**——引擎和界面用同一份计算，脚本里看到的值与 C++ 过滤器完全一致。

**红球标量（18 个）**

| 字段 | 含义 | 口径 / 取值 |
|---|---|---|
| `sum` | 和值 | 6 红之和 |
| `odd` | 奇数个数 | 0..6 |
| `big` | 大号个数 | 号码 > 16（即 17..33） |
| `prime` | 质数个数 | 1 不计为质数 |
| `ac` | AC 值 | 不同两两差数 − 5 |
| `span` | 跨度 | `max_num - min_num` |
| `series` | 最长连号 | 无连号 = 1 |
| `series_group` | 连号组数 | 相邻差为 1 的段数 |
| `max_gap` | 最大相邻间距 | `step[2..6]` 的最大值 |
| `same_tail` | 最大同尾组大小 | 同尾号最多的那组个数 |
| `tail_kinds` | 尾数种类 | 0..6 |
| `sum_tail` | 和值尾数 | `sum % 10` |
| `fib` | 斐波那契号数个数 | 1,2,3,5,8,13,21 |
| `square` | 平方号数个数 | 1,4,9,16,25 |
| `discrete_g` | 离散度 G | `Σ(均值−号码)²` 截断取整 |
| `entropy` | 尾数分布熵 | 0~2.585 浮点；界面显示值 = 此值 × 1000 |
| `min_num` | 组合最小号码 | = `red[1]` |
| `max_num` | 组合最大号码 | = `red[6]` |

**蓝球标量（5 个，`red_check` 中恒 0）**：`blue`、`blue_odd`、`blue_big`（≥9）、`blue_prime`、`blue_tail`。

**数组（5 个，均 1-based）**

| 字段 | 含义 |
|---|---|
| `zone[1..3]` | 一区(1-11) / 二区(12-22) / 三区(23-33) 的号码个数 |
| `step[1..6]` | `step[1]=0`（占位）；`step[k]=red[k]−red[k−1]`（k=2..6） |
| `tail[1..6]` | 各位号码的个位尾数 |
| `s012[1..6]` | 各位号码 `mod 3`（012 路） |
| `sodd[1..6]` | 各位奇偶（1=奇，0=偶） |

<a id="ch3-3"></a>

### 3.3 `PF_SNAPSHOT` —— 方案内嵌的全量历史

```lua
-- 1-based，新→旧；PF_SNAPSHOT[1] 是最新已开期，[2..] 依次更旧
-- 每项 = {issue=期号, blue=蓝球, red={6 个升序红球}}
-- 例：
-- PF_SNAPSHOT = {
--   {issue=2026069, blue=8, red={12,14,16,17,18,32}},
--   {issue=2026068, blue=3, red={2,9,11,20,25,31}},
--   ...
-- }
```

- **随脚本保存**，引擎不注入任何历史全局；无历史时是空表 `{}`（不是 `nil`）。
- 判空：`if #PF_SNAPSHOT == 0 then ... end`。
- 取最近 N 期：`PF_SNAPSHOT[1]` 到 `PF_SNAPSHOT[N]`；更早历史按索引继续读，不受 `PFH` 的 101 期窗口限制。
- `blue` 字段是真实蓝球值，但 Lua 不参与蓝球判定，一般不用它。
- `issue` 是期号（整数），`red` 是 6 个升序红球数组（1-based）。

> **PFH 缓存**：`PFH.*` 在脚本加载期从 `PF_SNAPSHOT` 最近 101 期预计算出只读缓存（遗漏 / 重号 / 邻号 / 历史特征值），运行期只做轻量查询。用 `PFH` 函数远比你手写遍历快且不易错，详见 [第 6 节](#ch6)。

---

<a id="ch4"></a>

## 4. 索引基位约定（务必先读）

> 本节只有两条硬规则：**数组一律从 1 开始数**；**有两个特殊的"0"不是下标**。记住即可，出错时回来查。

本脚本**所有数组一律 1-based**（下标从 1 起，与 Lua 标准库 / `#` / `ipairs` 一致）：

- `red[1..6]`、`feat.zone[1..3]`、`step` / `tail` / `s012` / `sodd[1..6]`
- `PF_SNAPSHOT[i].red[1..6]`、`PF_SNAPSHOT[1..N]`
- `PF` 工具库返回的数组（`gaps` / `distinct` / `sortCopy` / `map` / `filter` 等）都从 1 开始
- `PF.indexOf` / `PF.posOf` 找不到返回 **`nil`**（不是 0，0 不作下标哨兵）

**两处易混淆的「0」都不是下标，而是值 / 键**：

| 位置 | 含义 |
|---|---|
| `feat.step[1]` 的 0 | **占位值**：第 1 位无前位可减，实际位距在 `step[2]..step[6]` |
| `PF.tailGroups()` 的 `g[0]..g[9]` | **尾数值作 hash key**；组内号码数组仍是 1-based |

> 例如 `PF.tailGroups()` 返回的 `g[0]` 是"尾数为 0 的那些号码"的列表，不是第 0 个元素；判空用 `if g[0] and #g[0] >= 3 then ...`。

---

<a id="ch5"></a>

## 5. `PF` 工具库（45 个）

按用途分四组。所有函数已内置于骨架，直接调用即可；每个示例都可复制进 `red_check`。

<a id="ch5-0"></a>

### 5.0 函数速查表

| 函数 | 一句话用途 |
|---|---|
| `PF.countIn(sets)` | 胆码命中数（本注与集合的交集大小） |
| `PF.posIn(pos, sets)` / `PF.posNotIn` | 第 pos 位是否（不）在集合中 |
| `PF.allIn(sets)` | 6 红是否全部落在集合内 |
| `PF.equ(a, b)` / `PF.like(a, b)` | 两数组相等（顺序敏感 / 无关）；**一次性比对**，批量排除形态请用下行 `keySet` / `keyHit` |
| `PF.cnt(num, value)` | 数组中等于某值的个数 |
| `PF.sameLine()` | 是否有同列三连号（按 11 个一行排列，同列即 r、r+11、r+22，如 1/12/23） |
| `PF.total(t)` / `PF.average(t)` | 数组求和 / 平均（求和用 total，不是 PF.sum） |
| `PF.minOf(t)` / `PF.maxOf(t)` | 数组最小 / 最大值 |
| `PF.countIf(t, pred)` | 按条件计数 |
| `PF.indexOf(t, value)` | 首次出现位置（找不到返回 nil） |
| `PF.distinct(t)` / `PF.uniqCount(t)` | 去重数组 / 不同值个数 |
| `PF.sortCopy(t)` | 升序副本（不改原表） |
| `PF.any` / `PF.all` / `PF.none` | 存在 / 全部 / 全不满足某条件 |
| `PF.map(t, fn)` / `PF.filter(t, pred)` | 逐元素变换 / 筛选，均返回新数组 |
| `PF.equAny(t, sets)` / `PF.likeAny(t, sets)` | 与多个候选数组任一匹配 |
| `PF.key(t, ordered)` / `PF.keySet(patterns, ordered)` / `PF.keyHit(set, t, ordered)` | 形态匹配快路径：预编译 key 集合 + 零分配查表 |
| `PF.inSet(v, set)` / `PF.notInSet` | 值在离散集合中（界面做不到） |
| `PF.oneOf(v, ...)` | 值是若干候选之一（变参简写） |
| `PF.between(v, lo, hi)` | 闭区间判断 |
| `PF.inRanges(v, rs)` / `PF.notInRanges` | 多区间并集（界面做不到） |
| `PF.posOf(v)` | 号码在第几位（不在则 nil） |
| `PF.adjacent(a, b)` | 两号码是否相邻（差 1） |
| `PF.consecRuns()` | 连号段列表 {{起始号, 段长}, ...} |
| `PF.gaps()` | 5 个邻距（等价 step[2..6] 但下标从 1 起） |
| `PF.tailGroups()` | 按尾数分组的 hash 表 |
| `PF.zoneOf(v)` | 号码属于哪个区（1/2/3） |

<a id="ch5-1"></a>

### 5.1 基础判定（8 个）

<a id="fn-pf-countin"></a>

#### `PF.countIn(sets)` —— 本注与集合的交集大小

- **用途**：统计 `sets` 中有几个号码出现在本注红球里（胆码命中数）。
- **参数**：`sets` = 号码数组，如 `{3,4,10,13,16,25}`。
- **返回**：命中个数（0..#sets）。
- **示例**：

```lua
if PF.countIn({3, 4, 10, 13, 16, 25}) > 3 then return false end  -- 胆码最多中 3 个
```

<a id="fn-pf-posin"></a>

#### `PF.posIn(pos, sets)` / `PF.posNotIn(pos, sets)` —— 指定位号码是否在集合中

- **用途**：判断第 `pos` 位红球是否落在（或不落在）`sets` 中。
- **参数**：`pos` = 1..6；`sets` = 号码数组。
- **返回**：`true` / `false`。
- **示例**：

```lua
if PF.posIn(1, {1,2,3,4,5}) then return false end       -- 第 1 位不得是 1~5
if PF.posNotIn(6, {31,32,33}) then return false end     -- 第 6 位必须是 31/32/33
```

<a id="fn-pf-allin"></a>

#### `PF.allIn(sets)` —— 本注是否全部落在集合中

- **用途**：6 个红球是否都在 `sets` 里（等价于 `PF.countIn(sets) == 6`）。
- **返回**：`true` / `false`。
- **示例**：`if PF.allIn({1,2,3,4,5,6,7,8}) then return false end`

<a id="fn-pf-equ"></a>

#### `PF.equ(a, b)` / `PF.like(a, b)` —— 两数组相等 / 排序后相等

- **用途**：`equ` 逐元素比较（顺序敏感）；`like` 排序后比较（无视顺序）。
- **返回**：`true` / `false`。
- **示例**：

```lua
if PF.equ(feat.zone, {6,0,0}) then return false end     -- 排除全在一区的形态
if PF.like(feat.tail, {1,2,3,4,5,6}) then return false end  -- 尾数组合与近期形态无序相同则拒绝
```

- **性能提示**：这两个函数是"一次性比对"。`PF.like` 单次约 3 µs（复制两张表 + 两次 `table.sort`），放进 `red_check` 对多个候选循环比对时是乘法级开销——20 个候选实测约 60 µs/注，全空间 110 万注要几十秒。要排除"一批形态"请改用 [`PF.keySet` / `PF.keyHit`](#fn-pf-key)（约 0.1 µs/注，语义完全等价）；只有候选一两个、数组长度不是 6、或元素超出 `0..127` 时才直接调本函数。

<a id="fn-pf-cnt"></a>

#### `PF.cnt(num, value)` —— 数组中等于某值的个数

- **用途**：`num` 传 `feat.tail` / `feat.s012` / `feat.zone` 等，统计其中等于 `value` 的元素个数。
- **返回**：个数。
- **示例**：

```lua
if PF.cnt(feat.zone, 2) ~= 2 then return false end      -- 恰好三区各 2 个（2/2/2）
if PF.cnt(feat.tail, 9) >= 3 then return false end      -- 尾数 9 出现 3 次以上则拒绝
```

<a id="fn-pf-sameline"></a>

#### `PF.sameLine()` —— 是否有同列三连号

- **用途**：检查本注是否含"每 11 个为一行"排列下的同列三连号（即 r、r+11、r+22，如 1/12/23）。
- **返回**：`true` / `false`。
- **示例**：`if feat.series == 1 and PF.sameLine() == false then return false end`

<a id="ch5-2"></a>

### 5.2 数组 / 表通用（19 个）

适用于 `feat.tail` / `feat.s012` / `feat.zone` / `feat.step` / `feat.sodd` 及任意数组。

<a id="fn-pf-total"></a>

#### `PF.total(t)` / `PF.average(t)` —— 求和 / 平均

- **用途**：数组求和与算术平均。注意 `PF.sum` 是保留占位（不是函数），**求和一律用 `PF.total`**。
- **返回**：和（数字，空数组 0）/ 平均值（浮点，空数组 0）。
- **示例**：

```lua
if PF.total(feat.tail) > 40 then return false end       -- 尾数之和超过 40 则拒绝
if PF.average(PF.gaps()) > 6 then return false end      -- 平均邻距 > 6 则拒绝（跨度最大 32，平均最大 6.4）
```

<a id="fn-pf-minof"></a>

#### `PF.minOf(t)` / `PF.maxOf(t)` —— 最小值 / 最大值

- **返回**：最小 / 最大值；**空数组返回 `nil`**（使用前建议先判断 `#t > 0`）。
- **示例**：`if PF.maxOf(feat.step) > 15 then return false end`

<a id="fn-pf-countif"></a>

#### `PF.countIf(t, pred)` —— 按条件计数

- **参数**：`pred` = `function(v) return true/false end`。
- **返回**：满足条件的元素个数。
- **示例**：

```lua
if PF.countIf(feat.tail, function(v) return v >= 5 end) > 2 then return false end
-- 尾数 ≥5 的位置超过 2 个则拒绝（界面无法表达"≥5 的个数"）
```

<a id="fn-pf-indexof"></a>

#### `PF.indexOf(t, value)` —— 查找首次位置

- **返回**：1-based 下标；**找不到返回 `nil`**。
- **示例**：

```lua
local p = PF.indexOf(feat.tail, 0)
if p and p <= 2 then return false end   -- 尾数 0 出现在前两位则拒绝；务必先判 p 非 nil
```

<a id="fn-pf-distinct"></a>

#### `PF.distinct(t)` / `PF.uniqCount(t)` —— 去重 / 不同值个数

- **返回**：`distinct` = 去重后的新数组（不改原表，保持首次出现顺序）；`uniqCount` = 不同值的个数。
- **示例**：

```lua
local tails = PF.distinct(feat.tail)   -- 本注出现过的尾数列表
if PF.uniqCount(feat.s012) < 2 then return false end   -- 012 路种类不足 2 种则拒绝
```

<a id="fn-pf-sortcopy"></a>

#### `PF.sortCopy(t)` —— 排序副本

- **返回**：升序新数组，不改动原表（`PF.like` 内部即用此法）。
- **示例**：`local sorted = PF.sortCopy(feat.tail)`

<a id="fn-pf-any"></a>

#### `PF.any(t, pred)` / `PF.all(t, pred)` / `PF.none(t, pred)` —— 存在 / 全部 / 全不满足

- **返回**：`true` / `false`。
- **示例**：

```lua
if PF.any(feat.zone, function(v) return v >= 4 end) then return false end  -- 任一区 ≥4 个则拒绝
if PF.all(feat.tail, function(v) return v <= 5 end) then return false end  -- 所有尾数 ≤5 则拒绝
if PF.none(feat.s012, function(v) return v == 0 end) then return false end -- 没有 0 路则拒绝
```

<a id="fn-pf-map"></a>

#### `PF.map(t, fn)` / `PF.filter(t, pred)` —— 映射 / 过滤

- **参数**：`fn` = `function(v) return newValue end`；`pred` = 判定函数。
- **返回**：新数组（`map` 逐元素变换；`filter` 保留满足条件的元素）。
- **示例**：

```lua
local bigTails = PF.filter(feat.tail, function(v) return v >= 5 end)
if #bigTails > 2 then return false end                  -- 大尾数超过 2 个则拒绝
local doubled = PF.map(feat.zone, function(v) return v * 2 end)
```

<a id="fn-pf-equany"></a>

#### `PF.equAny(t, sets)` / `PF.likeAny(t, sets)` —— 与多候选任一匹配

- **用途**：等价于多个 `PF.equ(...) or PF.equ(...)`，但用一张候选表；`likeAny` 用 `like` 口径（无视顺序）。
- **参数**：`sets` = 候选数组的数组，如 `{{1,2,3},{4,5,6}}`。
- **返回**：`true` = 与任一候选匹配。
- **示例**：

```lua
if PF.likeAny(feat.tail, {{1,2,3,4,5,6},{0,1,2,3,4,5}}) then return false end
-- 尾数组合与这两个近期形态无序相同则拒绝（"按历史生成过滤"的典型手法）
```

- **性能提示**：内部是逐个候选循环调用 `PF.equ` / `PF.like`，候选一多代价就上来（20 个候选的 `likeAny` 实测约 60 µs/注，全空间 110 万注要几十秒）。`feat.tail` / `step` / `s012` / `sodd` 这类 6 元形态请改用 [`PF.keySet` + `PF.keyHit`](#fn-pf-key)（约 0.1 µs/注，语义等价）；本函数保留给长度不是 6、或元素超出 `0..127` 的数组。

<a id="fn-pf-key"></a>

#### `PF.key(t, ordered)` / `PF.keySet(patterns, ordered)` / `PF.keyHit(set, t, ordered)` —— 形态匹配快路径

- **用途**：把一批"要排除的形态"在**脚本加载期**预编译成整数 key 集合，运行期只做一次零分配查表。语义与 `PF.like`（无序）/ `PF.equ`（有序）完全一致，但避免了 `PF.like` 每次调用新建两张表 + 两次 `table.sort` 的开销——百万级组合下快一个数量级。**"按历史生成过滤"的尾号 / 邻差排除已采用本方案。**
- **参数**：
  - `t` = 数组：长度 6（如 `feat.tail`、`feat.step`）走快路径；其它长度（如 `feat.zone` 的 3 元素）自动回退通用编码，稍慢但语义一致。
  - `patterns` = 候选数组的数组，如 `{{1,2,3,4,5,6},{2,3,4,5,6,7}}`。
  - `ordered` = `false`（默认，先排序再编码，等价 `PF.like` 无视顺序）/ `true`（按原顺序编码，等价 `PF.equ` 顺序敏感）。
  - `set` = `PF.keySet` 返回的集合。
- **返回**：`PF.key` 返回整数 key；`PF.keySet` 返回集合；`PF.keyHit` 返回 `true` = 命中任一形态。
- **值域限制**：数组元素须为 `0..127` 的整数（编码 = 长度前缀 + 128 进制累加，6 元素最大约 45 bit，Lua 5.5 整数安全；不同长度互不碰撞）。`feat.tail` / `step` / `s012` / `sodd` / `zone` 均在此范围；超出请用 `PF.like` / `PF.equ`。
- **重要**：`PF.keySet` **必须在脚本顶层构建一次**（加载期），不要放进 `red_check`——否则每次调用重建集合反而更慢。
- **速度**：程序在加载脚本前注册原生编码器，`PF.keySet` / `PF.keyHit` 自动改走 C 实现（单次约 60 ns，纯 Lua 版约 170 ns），编码与 `PF.key` 逐位一致；外部 `lua.exe` / 其它宿主没有该原生函数时自动退回纯 Lua，语义不变。手写脚本无需任何改动。
- **示例**：

```lua
-- 顶层：加载期预编译（只做一次）
local recentTail = PF.keySet({ {1,2,3,4,5,6}, {2,3,4,5,6,7} })
local zones = PF.keySet({ {6,0,0}, {0,6,0} }, true)   -- 顺序敏感，等价 PF.equ（zone 为 3 元素，走通用回退）

function red_check(red, feat)
    if PF.keyHit(recentTail, feat.tail) then return false end       -- 等价逐条 PF.like(feat.tail, ...)
    if PF.keyHit(zones, feat.zone, true) then return false end       -- 等价逐条 PF.equ(feat.zone, ...)
    return true
end
```

- **何时用**：**只要形态是"一批候选"，就优先用它**。实测对照（`lua.exe` 5.4，同一解释器）：20 个候选逐一 `PF.like` 未命中路径约 **60 µs/注**，`PF.keyHit` 查 20 项集合约 **0.1 µs/注**（宿主内原生编码器；纯 Lua 约 0.2 µs），差数百倍。只有候选一两个、或数组长度不是 6、或元素超出 `0..127` 时，才直接写 `PF.like` / `PF.equ`。

<a id="ch5-3"></a>

### 5.3 标量值判定（6 个）

核心用途：**界面只能选单个连续区间，这些函数可选任意离散值 / 多区间**。

<a id="fn-pf-inset"></a>

#### `PF.inSet(value, set)` / `PF.notInSet(value, set)` —— 值在集合中 / 不在

- **参数**：`set` 可以是数组 `{99,104,122}`，也可以是 hash 表 `{[99]=true,...}`（`inSet` 会先查数组再查 `set[value]`）。
- **返回**：`true` / `false`（`notInSet` 取反）。
- **示例**：

```lua
if not PF.inSet(feat.sum, {99,104,122}) then return false end  -- 和值只保留 99/104/122
if PF.notInSet(feat.sum_tail, {0,9}) then return false end     -- 和值尾只保留 0/9（不在集合则拒绝）
```

<a id="fn-pf-oneof"></a>

#### `PF.oneOf(value, ...)` —— 值是否为若干候选之一

- **用途**：`inSet` 的变参简写，不用写花括号。
- **示例**：`if not PF.oneOf(feat.span, 17, 19, 22) then return false end`

<a id="fn-pf-between"></a>

#### `PF.between(value, lo, hi)` —— 闭区间判断

- **返回**：`lo <= value <= hi`（含两端）。
- **示例**：`if not PF.between(feat.sum, 90, 120) then return false end`

<a id="fn-pf-inranges"></a>

#### `PF.inRanges(value, ranges)` / `PF.notInRanges(value, ranges)` —— 多区间并集 / 其反

- **参数**：`ranges` = `{{lo1,hi1},{lo2,hi2},...}`。
- **返回**：`true` = 命中任一段。
- **示例**：

```lua
if not PF.inRanges(feat.sum, {{70,90},{110,130}}) then return false end
-- 和值须落在 70~90 或 110~130 两段之一（界面做不到）
```

<a id="ch5-4"></a>

### 5.4 号码 / 位次关系（6 个）

基于当前全局 `red`（本注 6 红）。

<a id="fn-pf-posof"></a>

#### `PF.posOf(v)` —— 号码在第几位

- **返回**：位次 1..6；**不在本注中返回 `nil`**（与数字比较恒 false，无需额外判空）。
- **示例**：`if PF.posOf(33) == 6 then return false end`

<a id="fn-pf-adjacent"></a>

#### `PF.adjacent(a, b)` —— 两号码是否相邻

- **返回**：差 1 为 `true`。
- **示例**：`if PF.adjacent(red[1], red[2]) then return false end`

<a id="fn-pf-consecruns"></a>

#### `PF.consecRuns()` —— 连号段列表

- **返回**：`{{起始号, 段长}, ...}`，只返回段长 ≥2 的段。
- **示例**：

```lua
-- red={11,12,13,20,21,30} → {{11,3},{20,2}}
if #PF.consecRuns() >= 2 then return false end   -- 两组及以上连号则拒绝
```

<a id="fn-pf-gaps"></a>

#### `PF.gaps()` —— 邻距数组

- **返回**：5 个元素的数组 `{red2-red1, red3-red2, ..., red6-red5}`，等价 `feat.step[2..6]` 但下标从 1 开始更好用。
- **示例**：`if PF.maxOf(PF.gaps()) > 15 then return false end`

<a id="fn-pf-tailgroups"></a>

#### `PF.tailGroups()` —— 同尾号分组

- **返回**：hash 表 `{[尾数]={该尾的号码...}}`。
- **示例**：

```lua
local g = PF.tailGroups()
if g[0] and #g[0] >= 3 then return false end
-- g[0] 的 0 是尾数值作键、非下标；组内号码数组仍 1-based。尾数 0 的号码 ≥3 个则拒绝
```

<a id="fn-pf-zoneof"></a>

#### `PF.zoneOf(v)` —— 号码属于哪个区

- **返回**：1（1-11）/ 2（12-22）/ 3（23-33）。
- **示例**：`if PF.zoneOf(red[6]) ~= 3 then return false end`

---

<a id="ch6"></a>

## 6. `PFH` 历史缓存（30 个）

> 这是 Lua 相对界面**最有价值的能力**：遗漏、冷热、重号、邻号、"和值最近 20 期出现过就不要"——这些界面完全做不到，`PFH` 一行搞定。

<a id="ch6-0"></a>

### 6.0 函数速查表

| 函数 | 一句话用途 | 无历史时返回 |
|---|---|---|
| `PFH.exists()` | 是否有历史数据 | `false` |
| `PFH.prevRed()` | 上期 6 红数组 | `nil` |
| `PFH.prevSum()` / `PFH.prevBlue()` | 上期和值 / 蓝球 | `0` |
| `PFH.omit(v)` | 号码 v 的遗漏期数 | `0` |
| `PFH.hotSet(m)` / `PFH.coldSet(m)` | 热号 / 冷号号码数组 | `{}` |
| `PFH.hotCount()` / `PFH.coldCount()` | 本注中热号 / 冷号个数 | `0` |
| `PFH.repeatCount()` / `PFH.neighborCount()` | 与上期重号 / 邻号个数 | `0` |
| `PFH.valueSet(field, n)` | 最近 n 期某特征的取值集合 | `{}` |
| `PFH.inRecent(f, n, v)` / `PFH.notInRecent` | 当前值是否 / 不在近期集合中 | `false` / `true` |
| `PFH.freq(field, value, n)` | 最近 n 期某值出现次数 | `0` |

`PFH` 在脚本加载期从 `PF_SNAPSHOT` **最近 101 期**预计算只读缓存；运行期只做轻量查询。

> **判空说明**：无历史数据时 `PFH.exists() = false`，所有 `PFH` 查询返回安全默认值（0 / 空表 / `false` / `true`），不会报错。但注意 `PFH.notInRecent` 无历史时恒为 `true`——若把它直接写成「命中即拒绝」的拦截条件，会把全部注拒绝；这类写法须加 `PFH.exists()` 守卫（见 5.3 与第 8 章示例）。

<a id="ch6-1"></a>

### 6.1 历史可用性（1 个）

<a id="fn-pfh-exists"></a>

#### `PFH.exists()` —— 是否有历史数据

- **返回**：`true` = 有历史上下文；`false` = 无。
- **示例**：`if PFH.exists() and PFH.repeatCount() <= 1 then return false end`

<a id="ch6-2"></a>

### 6.2 上期信息（3 个）

<a id="fn-pfh-prevred"></a>

#### `PFH.prevRed()` / `PFH.prevSum()` / `PFH.prevBlue()`

- **返回**：上期 6 红数组（无历史 = `nil`）/ 上期和值（无历史 = 0）/ 上期蓝球（无历史 = 0）。
- **示例**：

```lua
if PFH.exists() and feat.sum > PFH.prevSum() then return false end        -- 本期和值不得超过上期
if PFH.exists() and feat.sum > PFH.prevSum() + 30 then return false end   -- 本期和值高出上期 30 以上则拒绝
```

<a id="ch6-3"></a>

### 6.3 遗漏与冷热（5 个）

<a id="fn-pfh-omit"></a>

#### `PFH.omit(v)` —— 号码遗漏期数

- **口径**：距上次开出隔了多少期（上期开出 = 0；缓存窗口内从未出现 = 窗口期数，最多 101）。
- **示例**：`if PFH.exists() and PFH.omit(red[1]) >= 10 then return false end`（最小号遗漏已达 10 期以上则拒绝）

<a id="fn-pfh-hotset"></a>

#### `PFH.hotSet(maxOmit)` / `PFH.coldSet(minOmit)` —— 热号 / 冷号集合

- **口径**：热号 = 遗漏 ≤ `maxOmit`（默认 5）；冷号 = 遗漏 ≥ `minOmit`（默认 15）。
- **返回**：号码数组；无历史返回 `{}`。
- **示例**：

```lua
if PFH.exists() and PF.any(red, function(v) return PF.inSet(v, PFH.coldSet()) end) then return false end
-- 本注含任一冷号（遗漏≥15）则拒绝
if PFH.exists() and PF.any(red, function(v) return PF.inSet(v, PFH.hotSet()) end) then return false end
-- 本注含任一热号（遗漏≤5）则拒绝
```

<a id="fn-pfh-hotcount"></a>

#### `PFH.hotCount()` / `PFH.coldCount()` —— 本注中的热号 / 冷号个数

- **口径**：阈值同引擎（≤5 / ≥15）；读全局 `red`；无历史返回 0。
- **示例**：`if PFH.exists() and PFH.hotCount() >= 2 then return false end`

<a id="ch6-4"></a>

### 6.4 与上期的关系（2 个）

<a id="fn-pfh-repeatcount"></a>

#### `PFH.repeatCount()` / `PFH.neighborCount()` —— 与上期重号数 / 邻号数

- **口径**：重号 = 两期都开出的号码个数；邻号 = 与上期号码相差 ±1 的个数。
- **返回**：个数；无历史返回 0。
- **示例**：

```lua
if PFH.exists() and PFH.repeatCount() <= 1 then return false end     -- 与上期重号须 ≥2
if PFH.exists() and PFH.neighborCount() <= 2 then return false end   -- 邻号须 ≥3
```

<a id="ch6-5"></a>

### 6.5 历史特征值（4 个）

<a id="fn-pfh-valueset"></a>

#### `PFH.valueSet(field, n)` —— 最近 n 期某特征的所有取值集合

- **参数**：`field`（见下表）；`n` = 最近多少期（省略或超过上限均按缓存窗口，最多 101 期）。
- **返回**：hash 表 `{[值]=true,...}`；无历史返回 `{}`。
- **示例**：`local recentSums = PFH.valueSet('sum', 20)`

<a id="fn-pfh-inrecent"></a>

#### `PFH.inRecent(field, n, value)` / `PFH.notInRecent(field, n, value)` —— 当前值是否 / 不在近期集合中

- **参数**：`value` 省略时自动取 `feat[field]`（仅 `sum` / `sum_tail` / `span` / `odd` / `big` / `prime` 可省略）；`zone1` / `zone2` / `zone3` **必须显式传第三参**（如 `feat.zone[1]`）。
- **返回**：`true` / `false`；无历史时 `inRecent=false`、`notInRecent=true`（**注意**：此时 `notInRecent` 做拦截会把全部注拒绝，必须加 `PFH.exists()` 守卫）。
- **示例**：

```lua
-- 和值在最近 20 期出现过 → 拒绝（只保留近 20 期未出现的和值）
if PFH.exists() and PFH.inRecent('sum', 20) then return false end
-- 和值在最近 20 期从未出现 → 拒绝（只保留近 20 期出现过的和值）
if PFH.exists() and PFH.notInRecent('sum', 20) then return false end
if PFH.exists() and PFH.inRecent('zone1', 20, feat.zone[1]) then return false end
```

<a id="fn-pfh-freq"></a>

#### `PFH.freq(field, value, n)` —— 最近 n 期某值出现次数

- **返回**：出现次数；无历史返回 0。
- **示例**：`if PFH.exists() and PFH.freq('sum_tail', feat.sum_tail, 20) > 1 then return false end`（本注和值尾在最近 20 期出现超过 1 次则拒绝）

**`field` 可用值**（`valueSet` / `inRecent` / `notInRecent` / `freq` 通用）：

| field | 含义 | field | 含义 |
|---|---|---|---|
| `sum` | 和值 | `big` | 大号个数 |
| `sum_tail` | 和值尾 | `prime` | 质数个数 |
| `span` | 跨度 | `zone1` | 一区个数 |
| `odd` | 奇数个数 | `zone2` | 二区个数 |
| | | `zone3` | 三区个数 |

> `zone1` / `zone2` / `zone3` 在 `feat` 里没有同名字段（是 `feat.zone[1..3]`），所以 `inRecent('zone1', 20, feat.zone[1])` 的第三参不能省略。

---

<a id="ch7"></a>

## 7. 综合实战示例

> 6 个覆盖不同能力的完整场景，从简单到进阶：**挑一个最接近需求的，整段复制进骨架的 `red_check`，改数字就能用**：

```lua
function red_check(red, feat)
    -- 把示例放到这里（用 return false 拒绝）
    return true
end
```

<a id="ex1"></a>

### 示例 1：离散和值 + 多区间 + 排除集合（界面做不到）

```lua
-- 和值只保留 99 / 104 / 122 三个离散值
if not PF.inSet(feat.sum, {99, 104, 122}) then return false end
-- 跨度必须在 17 或 19 或 22
if not PF.oneOf(feat.span, 17, 19, 22) then return false end
-- 和值尾只保留 0 或 9（不在集合则拒绝）
if PF.notInSet(feat.sum_tail, {0, 9}) then return false end
-- 尾数种类至少 4 种
if PF.uniqCount(feat.tail) < 4 then return false end
```

<a id="ex2"></a>

### 示例 2：历史动态杀号（和值 / 区间比 / 和值尾不重复）

```lua
if not PFH.exists() then return true end  -- 无历史时不做历史条件（直接放行）
-- 和值在最近 20 期出现过 → 拒绝（只保留近 20 期未出现的和值）
if PFH.inRecent('sum', 20) then return false end
-- 一区个数在最近 20 期出现过 → 拒绝
if PFH.inRecent('zone1', 20, feat.zone[1]) then return false end
-- 本注和值尾在最近 20 期出现超过 1 次 → 拒绝
if PFH.freq('sum_tail', feat.sum_tail, 20) > 1 then return false end
```

<a id="ex3"></a>

### 示例 3：冷热 + 与上期关系（Lua 独有能力）

```lua
if not PFH.exists() then return true end
-- 与上期重号至少 2 个、邻号至多 2 个
if PFH.repeatCount() < 2 then return false end
if PFH.neighborCount() > 2 then return false end
-- 本注热号（遗漏≤5）不超过 1 个
if PFH.hotCount() >= 2 then return false end
-- 本注最小号遗漏不足 10 期 → 拒绝（要求最小号是冷号）
if PFH.omit(red[1]) < 10 then return false end
-- 不含冷号（遗漏≥15）——注意 inSet 的第二参是数组
if PF.any(red, function(v) return PF.inSet(v, PFH.coldSet()) end) then return false end
```

<a id="ex4"></a>

### 示例 4：形态组合（连号 / 同列三连 / 区域比 / 最大邻距）

```lua
-- 最多一组连号，且最长连号不超过 3
if feat.series > 3 or feat.series_group >= 2 then return false end
-- 无普通连号时也不允许同列三连号（r、r+11、r+22，如 1/12/23）
if feat.series == 1 and PF.sameLine() == false then return false end
-- 区间比不能是历史罕见形态 {6,0,0} / {0,6,0}
if PF.likeAny(feat.zone, {{6,0,0}, {0,6,0}}) then return false end
-- 最大邻距不超过 15
if feat.max_gap > 15 then return false end
```

<a id="ex5"></a>

### 示例 5：胆码 + 逐位 + 尾数（综合）

```lua
-- 胆码 {3,4,10,13,16,25} 最多中 3 个
if PF.countIn({3,4,10,13,16,25}) > 3 then return false end
-- 第 1 位不得是 1~16 的小号；第 6 位必须是 31/32/33
if PF.posIn(1, {1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16}) then return false end
if PF.posNotIn(6, {31,32,33}) then return false end
-- 尾数 0 的号码不超过 2 个（g[0] 的 0 是尾数值作键）
local g = PF.tailGroups()
if g[0] and #g[0] > 2 then return false end
-- 尾数 ≥5 的位置不超过 2 个
if PF.countIf(feat.tail, function(v) return v >= 5 end) > 2 then return false end
```

<a id="ex6"></a>

### 示例 6：直接读更早的历史（超出 PFH 101 期窗口）

```lua
-- PFH 只缓存最近 101 期；更早的历史直接按 1-based 下标读 PF_SNAPSHOT
if #PF_SNAPSHOT >= 300 then
    local old = PF_SNAPSHOT[300]                 -- 第 300 新的已开期
    local oldMin = old.red[1]
    if feat.min_num < oldMin - 5 then return false end
end
-- 遍历最近 5 期，拒绝与本注完全相同的历史组合。
-- 【放脚本顶层】先把这 5 期预编译成 key 集合（只建一次）：
local RECENT_RED_SET = PF.keySet({
    PF_SNAPSHOT[1].red, PF_SNAPSHOT[2].red, PF_SNAPSHOT[3].red,
    PF_SNAPSHOT[4].red, PF_SNAPSHOT[5].red,
})
-- 【写在 red_check 内】一次查表：等价「逐期 PF.like(red, PF_SNAPSHOT[i].red)」，但快数百倍
if PF.keyHit(RECENT_RED_SET, red) then return false end
-- 反例（能跑但慢，5 次 PF.like ≈ 15 µs/注，全空间十几秒）：
-- for i = 1, math.min(5, #PF_SNAPSHOT) do
--     if PF.like(red, PF_SNAPSHOT[i].red) then return false end
-- end
```

---

<a id="ch8"></a>

## 8. 常见陷阱与排错

> 结果不对、报错、脚本"没生效"？按 8.1 → 8.10 逐条对照，每条都给出错误写法与正确写法。

<a id="ch8-1"></a>

### 8.1 Lua 5.5 与 5.1 的差异

程序内置 Lua 5.5，外部测试可用 Lua 5.4。`loadstring` 在 5.4/5.5 已移除，脚本里用 `loadstring or load` 兼容写法（骨架已做兼容处理，一般无需你操心）。

<a id="ch8-2"></a>

### 8.2 `step[1]` 是占位值，不是下标 0

`feat.step[1]` 恒为 0（第 1 位没有前位可减），实际位距在 `step[2]..step[6]`。若要遍历邻距，用 `PF.gaps()`（返回 5 个元素、下标从 1 开始）更直观。

<a id="ch8-3"></a>

### 8.3 不要长期持有 `red` / `feat` 引用，不要修改它们

`red` / `feat` 是引擎原地复用的常驻表：

```lua
-- 错误：把引用存到模块级变量，下一次调用内容已被引擎改写
local saved = red    -- 错误：saved 会在后续调用中"变形"
-- 错误：在 red_check 里修改 red / feat 字段（未定义行为）
red[1] = 1           -- 不要这样做
feat.sum = 999       -- 不要这样做
```

需要保留数组内容时用 `PF.sortCopy(t)` / `PF.distinct(t)` / `PF.filter(t, pred)` 等返回**新数组**的函数。

<a id="ch8-4"></a>

### 8.4 脚本必须无状态

多线程并发调用同一脚本的多份副本，且每注都调用 `red_check`：

```lua
-- 错误：跨调用累计
local callCount = 0
function red_check(red, feat)
    callCount = callCount + 1       -- 各线程各自累计，结果不可复现
    return callCount % 2 == 0
end
```

规则：所有判断只依赖当次传入的 `red` / `feat` / `PFH` 缓存；不要写模块级可变状态。

<a id="ch8-5"></a>

### 8.5 `indexOf` / `posOf` 找不到返回 `nil`

```lua
-- 错误：把 nil 当 0 用（找不到时返回 nil，与 0 比较恒为 false，条件永不成立）
if PF.indexOf(feat.tail, 9) == 0 then
    return false    -- 这行永远不会执行
end
-- 正确：先判空
local p = PF.indexOf(feat.tail, 9)
if p and p <= 3 then return false end
```

<a id="ch8-6"></a>

### 8.6 `PF.sum` / `PF.odd` / `PF.ac` 是占位，不是函数

骨架底部有 `PF.ac = 0` / `PF.sum = 0` / `PF.odd = 0` 三个保留占位（历史遗留），**不要调用它们**。求和用 `PF.total(t)`，奇偶个数直接读 `feat.odd`。

<a id="ch8-7"></a>

### 8.7 历史条件必须考虑无历史场景

```lua
-- 注意：无历史时 notInRecent 恒为 true，直接做拦截会把全部注拒绝——必须加 PFH.exists() 守卫
if PFH.exists() and PFH.notInRecent('sum', 20) then return false end   -- 近 20 期没出现过 → 拒绝（只保留出现过的）
-- 若你要做"必须有历史才启用"的规则，用 PFH.exists() 显式判断
if PFH.exists() and PFH.freq('sum_tail', feat.sum_tail, 20) > 1 then return false end
```

<a id="ch8-8"></a>

### 8.8 性能：便宜条件放前面

Lua 判定比 C++ 页签慢一个数量级。把高拒绝率、低开销的条件放最前面：

```lua
function red_check(red, feat)
    if feat.sum < 60 or feat.sum > 139 then return false end  -- 最便宜，先拒
    if feat.span < 15 then return false end
    if PFH.exists() and PFH.notInRecent('sum', 20) then return false end  -- 历史查询放后面
    return true
end
```

**多形态比对用 `PF.keySet` / `PF.keyHit`**：若要对同一特征排除 N 个形态，写 N 条 `PF.like` 会每次建两张表 + 两次排序；实测 20 个候选的逐一比对约 **60 µs/注**，改成顶层预编译 key 集合、运行期一次 `keyHit` 约 **0.1 µs/注**（详见 [5.2](#fn-pf-key)）。"按历史生成过滤"生成的脚本已全量采用此方案。

**两套写法并存，按场景选**：`PF.like` / `PF.equ` / `PFH.*` 是给用户手写规则用的通用接口，值域与语义不受限制、签名保持不变；`PF.key` / `PF.keySet` / `PF.keyHit` 是形态匹配的快路径，值域限定 0..127 的整数。生成器把奇偶、012 路等"同序相同即拦截"也改成有序 `keyHit`，区间比白名单同样预编译成 3 元 key 集合——两者与原来的 `PF.equ(feat.*, {字面量})` 逐语义等价，但不再每注新建字面量表或展开十几段比较。手写脚本用老接口**结果不变**，但只要是"一批形态里任一个"的语义，建议改走 `keySet` / `keyHit`（写法见 [5.2](#fn-pf-key)），否则百万级组合下 Lua 段会从亚秒变成几十秒。

**次序怎么排（实测）**：把「成本低、拦截多」的判在前面收益有限——`red_check` 每注只跑一次，真正省时间的是少进几次后面的重条件。程序的「按历史生成过滤」实测出最快的次序是：**和值尾 → 跨度 → 区间比 → 冷热 → 奇偶 → 尾号 → 邻差 → 012 路**（全空间 1,107,568 注，同一脚本仅改次序：1.87 s vs 1.98 s）。把最便宜的区间比 `keyHit` 提到最前反而慢 2%——首个判定的取表开销抵不过短路收益，所以别机械地按单项成本排序，有条件时以实测为准。

**模板里的占位怎么写**：默认骨架（以及「按历史生成过滤」生成的脚本）的 `red_check` 内，已按界面分组列出**全部约束项的示例占位**——特征约束页 20 项、逐位约束页 5 类（位号码 / 位距 / 位尾 / 012 路 / 位奇偶）、界面做不到的条件（离散集合 / 多区间 / 历史 / 形态），每项一行注释，取消行首 `-- ` 即生效。它们排在一起不代表行序有讲究：上面的实测差距只有个位数百分比，条件写在哪一行都可以；真正要盯的是写法（`keyHit` 而不是 `like` 循环），差的是数百倍。

**历史查询的内部优化**：`PFH.repeatCount` / `PFH.neighborCount` / `PFH.freq` / `PFH.valueSet` 在脚本加载期预计算集合与分层缓存，运行期不再做 6×6 或 N 次线性扫描；`PF.sameLine` 改为零表分配的逐位比较。这些只改内部实现，参数、返回值与语义完全不变。

<a id="ch8-9"></a>

### 8.9 运行期报错会拒绝该注并汇总

如果脚本在某注上报运行时错误（如 `attempt to index a nil value`），该注被拒绝，错误只记首次并累计次数，界面会提示"共 N 次"。看到这类提示应停算、修脚本——常见原因是把 `nil` 当数组用（见 8.5）或改了 `red` / `feat`（见 8.3）。

<a id="ch8-10"></a>

### 8.10 语法检查

程序内置语法检查会给出**行号 + 中文说明**；点「启用」时会跑 P1~P6 预检（骨架通过、语法、`red_check` 存在、脚本非空等），任一失败会阻止带病脚本进入计算。外部可用 Lua 5.4 解释器做语法检查：

```bash
"D:/xcmd/lua_bin/lua.exe" -e "local f,e=loadfile('my_script.lua'); if not f then print(e) else print('SYNTAX OK') end"
```

### 8.11 组合条件与复杂场景

单条件只是起点。下面几类写法覆盖了大部分"复杂规则"，脚本模板的 `red_check` 占位区已备好同类可取消注释的版本。

**① 跨特征联动**——条件是普通 Lua 表达式，`and` / `or` / `not` 与括号可任意嵌套：

```lua
-- 跨度大 且 和值贴两端（两个特征互相约束）
if feat.span >= 25 and (feat.sum < 70 or feat.sum > 130) then return false end
-- 和值尾与跨度必须同奇偶
if (feat.sum_tail - feat.span) % 2 ~= 0 then return false end
```

**② 动态阈值**——阈值不必写死，可以直接以历史为基准：

```lua
-- 和值较上期变动超过 45 就不要
if PFH.exists() and math.abs(feat.sum - PFH.prevSum()) > 45 then return false end
```

**③ 分组计数**——把 `zone` / `tail` 这类特征数组当数组用：

```lua
-- 至少两个区各有 2 个以上（界面只能逐区给区间，表达不了"至少两区"）
if PF.countIf(feat.zone, function(v) return v >= 2 end) < 2 then return false end
-- 尾数 9 出现 2 次以上
if PF.countIf(feat.tail, function(v) return v == 9 end) > 1 then return false end
```

**④ 顶层预编译形态集合**——`keySet` 必须放**脚本顶层**（函数外，加载期只跑一次）。写进 `red_check` 会每注重建集合，比 `PF.like` 循环还慢：

```lua
-- ===== 脚本顶层（red_check 之外）=====
-- 区间比白名单：只保留这几种分布形态
local ZONE_OK = PF.keySet({ {1,2,3}, {2,2,2}, {3,3,0} }, true)

-- 近 20 期 (和值尾, 跨度) 组合（跨度 = 最大号 − 最小号）
local TS = {}
for i = 1, math.min(20, #PF_SNAPSHOT) do
    local r = PF_SNAPSHOT[i].red
    TS[i] = { PF.total(r) % 10, r[6] - r[1] }
end
local TS_SET = PF.keySet(TS, true)

-- ===== red_check 内（每注一次查表）=====
if not PF.keyHit(ZONE_OK, feat.zone, true) then return false end
if PF.keyHit(TS_SET, {feat.sum_tail, feat.span}, true) then return false end
```

**⑤ 条件开关**——把反复调的规则挂个布尔，改 `true` / `false` 即可整组启停：

```lua
local USE_HIST = true
if USE_HIST and PFH.exists() and PFH.neighborCount() > 2 then return false end
```

**⑥ 量某条规则杀多少注**——注释掉它跑一次、放开再跑一次，两次「终检」注数之差就是它的贡献；多条规则互相重叠时，差值会小于单条独立杀伤，属正常。

> **关于行序**：条件谁先谁后对总耗时只有个位数百分比的影响（全空间实测 1.98 s vs 1.87 s），可以按可读性排；真正拉开差距的是写法（`keyHit` vs `like` 循环，差数百倍）。

---

<a id="appendix"></a>

## 附录：feat 与页签的同口径映射

`feat` 的字段与界面约束页一一对应，因此**页签能表达的 Lua 也能表达**；Lua 额外提供页签表达不了的能力。

| 页签参数 | Lua 写法 |
|---|---|
| 特征约束 · 和值 | `feat.sum >= lo and feat.sum <= hi` |
| 特征约束 · 跨度 | `feat.span >= lo and feat.span <= hi` |
| 特征约束 · 奇数个数 / 大号个数 / AC / 质数 | `feat.odd` / `feat.big` / `feat.ac` / `feat.prime` |
| 特征约束 · 最长连号 / 连号组数 | `feat.series` / `feat.series_group` |
| 特征约束 · 最大邻距 / 最大同尾组 | `feat.max_gap` / `feat.same_tail` |
| 特征约束 · 和值尾 / 尾数种类 | `feat.sum_tail` / `feat.tail_kinds` |
| 特征约束 · 斐波那契 / 平方 / 离散度 G / 尾数熵 | `feat.fib` / `feat.square` / `feat.discrete_g` / `feat.entropy × 1000` |
| 特征约束 · 号码范围 | `feat.min_num >= lo and feat.max_num <= hi` |
| 特征约束 · 区间比（各区个数） | `feat.zone[1]` / `feat.zone[2]` / `feat.zone[3]` |
| 逐位约束 · 第 k 位号码 | `red[k]`（k=1..6） |
| 逐位约束 · 位距 / 位尾 / 012 路 / 位奇偶 | `feat.step[k]` / `feat.tail[k]` / `feat.s012[k]` / `feat.sodd[k]` |

**Lua 独有能力**（页签完全没有）：离散值集合 `PF.inSet` / `PF.oneOf`、多区间并集 `PF.inRanges`、历史动态 `PFH.notInRecent` / `PFH.freq`、遗漏 `PFH.omit`、冷热 `PFH.hotSet` / `PFH.coldSet`、重号邻号 `PFH.repeatCount` / `PFH.neighborCount`、任意数组统计 `PF.countIf` / `PF.map` / `PF.filter` 等。即使通过「编辑 → 禁用所有约束」关掉全部页签约束，只靠 Lua 也能独立完成过滤。

---

## 附录 B：扩展 21 个 API（与 `lua/pf_infra.lua` 同源）

程序内固化的 75 个 PF/PFH 函数中，下列 21 个为扩展接口；四段式说明（用途 / 参数 / 返回 / 示例）与原库同源，
按函数名排序，可直接照抄进 `red_check` 或顶层。`PFH.*` 均读最近 101 期加载期缓存，无历史时先判 `PFH.exists()`。

### PF.maskCount / PF.maskHitAll / PF.maskHitNone

```lua
PF.maskCount(mask) / PF.maskHitAll(mask) / PF.maskHitNone(mask) —— 掩码与本注的交集数 / 全含 / 全不含
  用途：运行期用位运算统计本注命中给定号码集合的个数，等价于 PF.countIn(sets) 但无循环。
  参数：mask = PF.maskOf 的返回值（或手写的 33-bit 整数）；读全局 red
  返回：maskCount = 命中个数（0..6）；maskHitAll = 6 红全在集合内；maskHitNone = 无一命中
  示例：-- if PF.maskCount(M) == 0 then return false end  本注至少命中该集合 1 个号
```

### PF.maskOf

```lua
PF.maskOf(sets) —— 把号码数组编码成 33-bit 整数掩码
  用途：把界面「命中/互斥条目」的一行号码集合写成常量，运行期一次位运算统计命中数，
        比 PF.countIn 的 6×N 嵌套循环快，适合多条目集合条件。
  参数：sets = 号码数组（1..33）
  返回：整数掩码（bit (v-1) 置位）；空数组返回 0
  示例：-- 顶层：local M = PF.maskOf({3,4,10,13,16,25})
        -- red_check：if PF.maskCount(M) > 3 then return false end
```

### PF.zoneInWhitelist / PF.zoneWhitelist

```lua
PF.zoneWhitelist(patterns) / PF.zoneInWhitelist(set) —— 区间比白名单一行写法
  用途：「只保留 {2,2,2} / {3,2,1} / {2,1,3} 等区间分布」是高频需求，
        但 PF.keySet/keyHit 必须两次都传 true，漏一次就永远查不中；本组封装掉这个坑。
  参数：patterns = 三区个数数组的表，如 {{2,2,2},{3,2,1}}；set = PF.zoneWhitelist 的返回值
  返回：zoneWhitelist = hash 集合；zoneInWhitelist = 本注区间比是否在白名单内
  示例：-- 顶层：local ZONE_OK = PF.zoneWhitelist({{2,2,2},{3,2,1},{2,1,3}})
        -- red_check：if not PF.zoneInWhitelist(ZONE_OK) then return false end
PFH_EXT_END
```

### PFH.avgOf

```lua
PFH.avgOf(field, n) —— 最近 n 期某特征的平均值
  用途：把「近期均值」作为动态阈值参考。
  参数：field = 同 PFH.valueSet 的字段名；n = 期数（省略/超上限按缓存窗口，最多 101 期）
  返回：平均值（数字）；无历史或 n<=0 返回 0。
        注意：若某期该字段缺失按 0 计入分母，与 PFH.stat 跳过缺失值不同；
        合法字段名每期均有值，两者结果一致。
  示例：-- if PFH.exists() and feat.span < PFH.avgOf('span', 20) - 5 then return false end
        （跨度低于近 20 期均值减 5 则拒绝）
```

### PFH.consecOpen

```lua
PFH.consecOpen(v) —— 号码 v 最近连续开出的期数（连出；与 omit「连续未开」对偶）
  用途：识别近期连续热出的号码，如「最小号已连开 3 期则拒绝」。
  参数：v = 红球号码 1..33
  口径：从最新期起连续多少期都开出 v（最新一期开出 = 1；最新一期未开出 = 0），
        读加载期缓存窗口 PFH._seq（最多 101 期），在加载期预计算，运行期 O(1) 查表。
  返回：连续开出期数；无历史或号码不在 1..33 返回 0
  示例：-- if PFH.exists() and PFH.consecOpen(red[1]) >= 3 then return false end
```

### PFH.fallRun / PFH.riseRun

```lua
PFH.riseRun(field) / PFH.fallRun(field) —— 从最新期往回数的连升 / 连降期数
  用途：「连升多期后杀高值」这类趋势条件。
  参数：field = 同 PFH.valueSet 的字段名（无 n，固定扫缓存窗口至首次不满足）
  口径：历史序列按新→旧排列，riseRun 要求「新期 > 旧期」、fallRun 要求「新期 < 旧期」，
        遇到相等或反向立即停止；riseRun('sum') == 3 表示和值最近连续 3 期一期比一期高。
  返回：连续期数（数字，0 = 最新一对不满足方向）；无历史或字段不存在返回 0
  示例：-- if PFH.exists() and PFH.riseRun('sum') >= 3 and feat.sum > PFH.prevSum() then return false end
```

### PFH.maxOf / PFH.minOf

```lua
PFH.maxOf(field, n) / PFH.minOf(field, n) —— 最近 n 期某特征的最大 / 最小值
  用途：动态边界参考，等价 PFH.stat(field, n).max / .min。
  参数：field = 同 PFH.valueSet 的字段名；n = 期数（省略/超上限按缓存窗口，最多 101 期）
  返回：极值（数字）；无历史、n<=0 或字段不存在返回 0
  示例：-- if PFH.exists() and feat.sum > PFH.maxOf('sum', 30) then return false end
        （和值超过近 30 期最大和值则拒绝）
```

### PFH.maxRepeatIn

```lua
PFH.maxRepeatIn(n) —— 本注与近 n 期任意一期的最大重号数
  用途：repeatCount()（仅上期）的窗口推广，如「与近 5 期任何一期重号达 4 个就杀」。
  参数：n = 期数（省略 = 5，超上限按缓存窗口最多 101 期）；读全局 red
  返回：最大重号数（0~6）；无历史返回 0
  性能：近 n 期号码集合在加载期预计算（PFH._recentRedSets），运行期只读查表 O(n×6)，无临时表分配
  示例：-- if PFH.exists() and PFH.maxRepeatIn(5) >= 4 then return false end
```

### PFH.omitMax

```lua
PFH.omitMax() —— 当前遗漏最大的号码与遗漏值
  用途：冷号细节，比 coldSet 更进一步：最大遗漏是多少、落在哪个号。
  参数：无（读加载期遗漏缓存 PFH._omit）
  返回：两个值「号码, 遗漏期数」；同遗漏取号码较小者；无历史返回 0, 0
  示例：-- local bv, bo = PFH.omitMax()  （bv = 号码，bo = 遗漏期数）
PFH_INIT_BEGIN
遗漏：seq[1]=最新已开期，当期开出=0；样本内从未出现=#seq
历史特征值序列（新→旧）：只算整数特征（无需熵；log2 在 5.4 已移除）
重号 / 邻号查询的加载期预计算集合（只读）：避免运行期每注 6x6 线性扫描。
_prevSet = 上期号码集合；_prevAdj = 上期号码 ±1 的集合。
历史值集合 / 频率的分层缓存：field -> 有效期数 -> 值 -> 结果，
取代原字符串拼接键，运行期固定 field/n/value 时 O(1) 命中。
近 n 期红球号码集合（只读）：maxRepeatIn 运行期只查表，不每注构造临时集合。
号码 v 从最新期起连续开出的期数（只读）：seq[1]=最新已开期，运行期 O(1) 查表。
PFH_INIT_END
PF_EXT_END
```

### PFH.omitRank / PFH.omitSorted

```lua
PFH.omitSorted() / PFH.omitRank(v) —— 号码按遗漏降序（最冷在前）/ 某号遗漏排名
  用途：取「当前最冷的 K 个号」「某号是否位列最冷 10」这类界面与现有 PFH 都做不到的条件。
  参数：v = 红球号码 1..33
  返回：omitSorted = 33 个号码的数组（同遗漏按号码升序）；omitRank = 1..33；无历史返回 {} / 0
  示例：-- if PFH.exists() and PFH.omitRank(red[1]) <= 10 then return false end
```

### PFH.recentHit

```lua
PFH.recentHit(field, n, t, ordered) —— 本注形态是否命中最近 n 期任一形态
  用途：red_check 里一行搞定，ordered 默认按字段语义自动选（tail/gap=false，其余=true）。
  参数：field = 同 recentPatternSet；n = 期数；t = 本注形态（如 feat.tail）；
        ordered = 省略时按字段自动选，显式传 true/false 可覆盖。
  返回：true = 命中近期形态（通常 return false 拦截）；无历史恒 false。
  示例：-- if PFH.exists() and PFH.recentHit('tail', 20, feat.tail) then return false end
        -- if PFH.exists() and PFH.recentHit('sodd', 4, feat.sodd) then return false end
```

### PFH.recentPatternSet

```lua
PFH.recentPatternSet(field, n, ordered) —— 最近 n 期某数组形态的集合
  用途：把「近 N 期尾号 / 邻差 / 012 路 / 奇偶 / 区间比 / 位距」排除写成一行，
        加载期建一次集合、运行期一次查表，等价于手写 PF.keySet(...) 循环。
  参数：field = 历史形态字段，与查询时的本注形态 t 一一对应：
        'tail'  → feat.tail（6 元尾数，0..9）
        'step'  → feat.step（6 元位距，首位恒 0）
        'gap'   → PF.gaps()（5 元邻距；feat 中无 gap 字段，须用 PF.gaps()）
        's012'  → feat.s012（6 元 012 路）
        'sodd'  → feat.sodd（6 元奇偶）
        'zone'  → feat.zone（3 元三区个数）
        n = 最近多少期（省略/超上限按 PFH 缓存窗口，最多 101 期；
            与 PFH.valueSet/stat/avgOf 口径一致，均读同一份 101 期加载期缓存）
        ordered = true 顺序敏感 / false（默认）无视顺序；
                  建集合与查表必须一致，建议直接用 PFH.recentHit 自动选定
  返回：hash 表（整数 key → true），交给 PF.keyHit 查表；无历史返回空表 {}
  示例：-- 顶层：local T = PFH.recentPatternSet('tail', 20)
        -- red_check：if PF.keyHit(T, feat.tail) then return false end
  注意：元素须为 0..127 的整数（同 PF.key 铁律）；直接用 PFH.recentHit 可避免 ordered 写错。
```

### PFH.stat

```lua
PFH.stat(field, n) —— 最近 n 期某特征的最小/最大/均值/中位数/P10/P90
  用途：把「和值不得高于近 20 期均值 + 10」「跨度取近 50 期常见区间」写成动态条件。
  参数：field = 'sum' | 'sum_tail' | 'span' | 'odd' | 'big' | 'prime' | 'zone1' | 'zone2' | 'zone3'
        n = 最近多少期（省略/超上限按缓存窗口 101 期）
  返回：{min=, max=, avg=, med=, p10=, p90=, count=}；无历史或无该字段返回 nil。
        分位数按最近秩取值（不插值）；缓存按 field+窗口期数复用，调换同样参数零开销
  示例：-- local s = PFH.exists() and PFH.stat('sum', 20)
        -- if s and feat.sum > s.avg + 15 then return false end
```

### PFH.tempCount / PFH.tempSet

```lua
PFH.tempSet() / PFH.tempCount() —— 温号集合（遗漏 6~14）/ 本注温号个数
  用途：与既有 PFH.hotSet(≤5) / PFH.coldSet(≥15) 组成完整热/温/冷三桶，
        与「按历史生成过滤」脚本的三桶口径一致，不必在每个脚本里重写分桶表。
  参数：无（读全局 red）
  返回：tempSet = 号码数组；tempCount = 个数；无历史返回 {} / 0
  示例：-- if PFH.exists() and PFH.tempCount() < 2 then return false end
```
