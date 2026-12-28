# 用 AI 帮你写 Lua 过滤规则（零基础用户指引）

> **不需要会编程，也不需要通读 Lua 接口文档**。推荐用能读取本地文件夹的 **AI Agent**：
> 让它自己读本程序附带的接口文档和脚本骨架，按你的大白话想法写出筛选条件；
> 你只需把规则贴进骨架的【规则区】、点「语法校验」并试跑。
> 75 个工具函数已固化在软件里，模板里只有接口声明速查、开奖历史快照和规则区，不用你准备实现代码。

---

## 一、先分清谁做什么

| 谁 | 负责什么 | 你要不要管 |
| --- | --- | --- |
| 软件内置库 | 75 个 PF / PFH 工具函数（固化在程序内，模板中只列接口声明） | 不用管，直接调用 |
| 脚本模板 | 接口声明速查、历史快照、调用入口与规则区（约 280 行） | 只需在规则区写条件 |
| AI Agent / 外部 AI | 读懂接口契约，按你的大白话想法写几条筛选条件 | 只把想法说清楚，看不懂还可以让它逐句解释 |
| 你 | 点「插入过滤骨架」→ 把想法交给 AI → 贴进规则区 → 校验试跑 | 照着下面四步点即可 |

> 工具函数已固化在程序里，模板中没有需要保护的基础设施代码；AI 可以直接给完整脚本，
> 也可以只给规则区的条件行。按下面第 3 步贴进【规则区】最便于阅读与维护。

---

## 二、推荐方式：优先用 AI Agent（能读你电脑上的文档）

### 2.1 为什么优先用 AI Agent

接口文档 `LUA_API.md` 有上千行，逐项抄给网页聊天 AI 既费事也容易漏。
**AI Agent 能直接读取你电脑上的文档和脚本模板**：把 `docs/LUA_API.md` 与 `tests/pf_skeleton.lua`
所在文件夹交给它，它自己学完契约再写规则，你连模板都不用复制。
想弄明白某条规则在干什么，也可以直接追问它「用大白话解释这几行」，边用边学。

### 2.2 国内常见的 AI Agent 与官方入口

**第一类：能读本地文件夹的桌面 / IDE Agent（推荐）**

| 产品 | 形态 | 官方入口 | 怎么用 |
| --- | --- | --- | --- |
| **WorkBuddy** | 腾讯云 · 桌面 AI Agent | https://www.codebuddy.cn/work/ | 下载安装后新建任务，把包含接口文档的文件夹设为「工作空间」 |
| **TRAE** | 字节跳动 · AI IDE / Agent | https://www.trae.cn/ （下载：https://www.trae.cn/ide/download） | 「打开文件夹」导入本地目录，在 Agent 窗口直接提问 |
| **Kimi Work / Kimi Code** | 月之暗面 · 桌面端 / 命令行 | https://www.kimi.com/products/download 、https://www.kimi.com/code | 桌面端挂载本地文件夹；Kimi Code 在项目目录内运行 |
| **豆包工作** | 字节跳动 · 桌面 Agent | https://www.doubao.com/work （下载：https://www.doubao.com/download） | 安装电脑版并授权一个专门的工作目录 |
| **智谱清言 Work Agent** | 智谱 · PC 客户端本地项目 | https://chatglm.cn | 新建「本地运行」项目，关联本地文件夹 |
| **Qoder CN**（原通义灵码） | 阿里云 · AI 编程 IDE / 插件 | https://www.aliyun.com/product/qodercn | 打开本地工程，或用 `@workspace` 基于代码库问答 |
| **CodeGeeX** | 智谱 · IDE 插件 | https://codegeex.cn/ | 在 VS Code / JetBrains 打开文件夹，用 `@workspace` 代码库问答 |

**第二类：网页聊天式 AI（读不到你电脑上的文件，需复制第三节的模板）**

| 产品 | 官方入口 |
| --- | --- |
| DeepSeek 网页版 | https://chat.deepseek.com |
| 豆包网页版 | https://www.doubao.com |
| Kimi 网页版 | https://www.kimi.com |
| 腾讯元宝 | https://yuanbao.tencent.com |
| 智谱清言网页版 | https://chatglm.cn |

> 以上均为第三方产品，功能与权限以各自官网当前版本为准；**请只从上述官方网址下载**，
> 不要通过搜索广告或第三方下载站。本程序不依赖任何特定 AI 服务，核心计算全程在本机离线完成。
>
> **权限建议**：单独建一个文件夹，只放 `docs/LUA_API.md`、`tests/pf_skeleton.lua` 和本指引的副本，
> 只授权这个文件夹给 Agent；不要授权整个磁盘，也不要让它修改程序本体或方案文件。

### 2.3 四步操作（推荐路径）

#### 第 1 步：点「插入过滤骨架」

打开「Lua 脚本」页 → 点工具栏的 **「插入过滤骨架」**。

编辑器里会出现一份完整脚本：上方是 75 个内置函数的接口声明速查，中间是历史快照与示例，
下方是【规则区】。**不用改动声明与调用入口**，第 3 步只需把 AI 的规则贴进标记好的【规则区】。

> 如果之前已经改乱了，随时再点一次「插入过滤骨架」即可还原成干净骨架。

#### 第 2 步：把想法 + 文件夹交给 AI Agent

在 Agent 里授权上述专门的文件夹，然后把下面这段话发过去，只把「【我的想法】」换成你自己的话：

```text
我在用 PrismFilter（双色球组合过滤计算工作台）。这个文件夹里有它的 Lua 接口文档
docs/LUA_API.md 和脚本骨架 tests/pf_skeleton.lua，请先读这两份文件，弄清 red_check(red, feat)
契约、feat 字段与 PF / PFH 工具函数的准确用法，再按我的想法写筛选条件。

【我的想法】
（用大白话写，例如：和值只要在 95~125 之间；排除最近 20 期出现过的和值；
  本注里至少有一个号码是近 15 期没开过的冷号；三区分布不要 0:0:6 这种极端形态……）

【输出要求】
- 只输出【规则区】一个 lua 代码块，里面是若干条条件语句：
    if <不满足条件> then return false end
  （return false = 拒绝这一注；不写 return false 默认保留）
- 不要输出 function red_check(red, feat) 这一行，不要输出结尾的 end，
  不要重复定义 PF / PFH 工具函数（已固化在程序内）；只输出规则区即可。
- 不要输出需要放在函数外面的「顶层代码」；如果某个想法必须用到，请另起一个
  【顶层代码】代码块，并说明原因，不要混进【规则区】。
- 输出后附两三句大白话说明：每条规则在做什么、大致会保留多少注。
- 只把代码回复在对话里，不要修改文件夹里的任何文件。

【必须遵守的边界】
- 程序内置 Lua 5.5，脚本只做纯判定；禁止 io / os / dofile / loadfile / require / loadstring 等文件与系统操作。
- red / feat 是引擎原地复用的只读表，条件必须无状态，不要跨调用累计变量。
- PF.keySet 必须在顶层构建一次，规则区用 PF.keyHit；不要对几十个候选循环调用 PF.like / PF.equ。
- 用 PFH.* 写「命中即拒绝」的条件时，必须加 PFH.exists() 守卫（无历史时 notInRecent 恒为 true）。
```

**AI 回复长这样才是对的**（举例：想法是「和值 95~125，且排除近 20 期出现过的和值」）：

```lua
-- 【规则区】
if not PF.between(feat.sum, 95, 125) then return false end
if PFH.exists() and PFH.inRecent('sum', 20) then return false end
```

**如果 AI 回复里夹带了大段 `function PF.xxx` / `function PFH.xxx` 函数实现**，
那些已固化在程序内、不必重复定义；删掉函数实现后只留规则区即可，或直接回它一句
「请只给【规则区】里的 if 条件，不要重复写内置工具函数」，让它重给。

想法越具体，条件越贴合。一次说不清也没关系：先拿一版试跑，再告诉 AI「太严了 / 太宽了，注数希望控制在多少左右」，让它改条件即可。

#### 第 3 步：把规则贴进【规则区】

骨架里 `[PF_PLACEHOLDER_BEGIN]` 与 `[PF_PLACEHOLDER_END]` 两行之间就是【规则区】；中间那些灰色的 `--` 示例注释是给人看的，不生效，留着也可以。

1. 只复制 AI 回复的【规则区】代码块（里面是 `if ... then return false end` 那几行，不含说明文字）；
2. 按 **Ctrl+F** 搜 `[PF_PLACEHOLDER_END]`、回车定位到该行；
3. 点该行**行首**，按 **Ctrl+V** 粘贴——规则就插在占位标记上方、`return true` 之前。
   - 若整份替换编辑器内容，请保留脚本头部的 `PF_SNAPSHOT` 历史快照与底部调用入口；
   - 缩进不用手调（Lua 不看缩进），保持 4 空格缩进只是更易读。

| 如果…… | 怎么做 |
| --- | --- |
| 贴完「语法校验」报错 | 按红色提示定位出错行，把报错原文发给 AI 让它改 |
| 注数几乎没变、规则像没生效 | 确认规则真的贴进了 `function red_check` 内，而不是留在 `--` 注释后面 |
| 改乱了想重来 | 再点一次「插入过滤骨架」还原干净骨架，从第 2 步重来 |

> **如果 AI 额外给了【顶层代码】**：那是给「批量排除近 N 期形态」这类高级需求用的，普通想法用不到。
> 遇到时按 Ctrl+F 搜 `function red_check(red, feat)`，把【顶层代码】贴到**这一行的正上方**
> （不要贴进函数里面），再照上面的步骤贴【规则区】。拿不准就回 AI：「请改成不需要顶层代码的写法」。

#### 第 4 步：校验、试跑、看效果

1. 点 **「语法校验」**：只检查代码有没有拼写/语法错误，有错会跳到出错行并给中文提示；
2. **建议先小范围试跑**：在「特征约束」「逐位约束」页先随手设几个宽松区间，再点「开始计算」，
   看注数是否明显减少、是否变成 0，比一上来就全空间开跑更快发现问题；
3. 确认条件没写反后，清空临时区间，再点「开始计算」跑完整空间；
4. 跑完用「命中回验」看这套规则在历史开奖上的覆盖情况，再决定要不要让 AI 调整。

> **语法校验通过 ≠ 规则有效**：它只保证代码能读懂，不保证条件没写反。注数务必自己看一眼。

---

## 三、备用方式：只用网页聊天式 AI

如果只使用网页聊天式 AI（读不到本地文件），复制**附录 A** 的自包含提问模板整段发给它，
把「【我的想法】」换成自己的话、其余原样保留，即可获得同样准确的规则；之后仍按第 3、4 步粘贴与校验。

---

## 四、新手验收清单（看不懂代码也能查）

| 检查项 | 怎么判断 | 不对时怎么办 |
| --- | --- | --- |
| 语法校验通过 | 点「语法校验」后页内显示绿色「语法校验通过」 | 按红色提示定位到出错行，把报错原文发给 AI 让它改 |
| 不是 0 注 | 结果注数为 0，通常是条件写反、互相打架，或用了历史条件却没开历史 | 把「结果 0 注」发回 AI，让它检查逻辑并放宽 |
| 不是「几乎没变」 | 结果接近 110 万（仅红球）或 1772 万（红+蓝），说明条件几乎没生效 | 确认规则区真的贴进去了、没有留在注释里 |
| 历史覆盖合理 | 「命中回验」里逐期覆盖**越高越好**（开奖 6 红仍在池内） | 覆盖偏低就让 AI 放宽对应条件；注意任何过滤都不提高单注中奖概率 |
| 耗时可接受 | 全空间跑得明显变慢，多半是写了大量形态循环 | 让 AI 改用 `PF.keySet` / `PF.keyHit` 快路径（见附录 B） |

---

## 五、常见想法怎么跟 AI 说

下面这些是软件已实测的写法，供你对照 AI 给的代码是否合理（不必自己抄）：

| 你的大白话 | AI 应给出的条件 |
| --- | --- |
| 和值只在 99、104、122 这几个值里 | `PF.inSet(feat.sum, {99, 104, 122})` |
| 和值落在 95~125，且不在 100~105 | `PF.between(feat.sum, 95, 125) and PF.notInRanges(feat.sum, {{100,105}})` |
| 排除最近 20 期出现过的和值 | `PFH.exists() and PFH.inRecent('sum', 20)` |
| 本注含至少一个近 15 期未开的冷号 | `PFH.exists() and PFH.coldCount() >= 1` |
| 最小号遗漏已达 10 期以上 | `PFH.exists() and PFH.omit(red[1]) >= 10` |
| 排除近 20 期尾号形态（批量候选） | 顶层 `PF.keySet` + 规则区 `PF.keyHit`，见附录 B |

---

## 六、出问题怎么跟 AI 说（可直接复制的话术）

| 遇到的情况 | 复制发给 AI |
| --- | --- |
| AI 重复写了内置工具函数 | 「请只给【规则区】里的 if 条件，不要重复定义 PF / PFH 函数」 |
| 语法校验报错 | 「按这个报错改一下规则区，只输出修正后的规则区：`<报错原文>`」 |
| 结果 0 注 | 「这套条件跑出 0 注，请检查是否写反或互相冲突，并放宽后只输出规则区」 |
| 结果几乎没减少 | 「这套条件几乎没筛选效果，请检查是否写成恒真条件，改后只输出规则区」 |
| 跑得太慢 | 「规则里是不是循环调用了很多次 PF.like / PF.equ？请改用顶层 PF.keySet + PF.keyHit，并把顶层代码单独标注」 |
| 想调松紧 | 「现在的条件太严/太宽，希望大致保留 `<数量>` 注左右，请调整阈值后只输出规则区」 |
| 看不懂给的规则 | 「用大白话逐句解释这几条条件分别在筛什么，不要改代码」 |

---

## 七、合规与安全提醒

- **任何过滤规则都只缩小投注规模，不改变单注中奖概率，也无法预测开奖结果**；本工具仅供个人研究学习与数据娱乐，不构成购彩建议，未成年人不得购彩。
- **Lua 脚本没有沙箱**：脚本与程序一样具备完整执行能力。AI 生成的代码请自己扫一眼，尤其确认没有 `io` / `os` / 网络相关调用；**不要运行来源不明的方案或脚本**。
- 编辑器里编写、校验、保存 Lua 脚本始终免费；**让脚本参与计算需要有效授权**，未授权时点「开始计算」会提示授权引导，已保存的方案与脚本不受影响。

---

## 附录 A：网页聊天式 AI 自包含提问模板

仅在使用网页聊天式 AI 时复制本段；整段复制，只需替换「【我的想法】」，不需要对方读取本地文件。

```text
我在用 PrismFilter（双色球组合过滤计算工作台），请你帮我写一段 Lua 过滤规则。
程序里已经内置了全部工具函数、历史快照和调用入口，你只需要写「筛选条件」这几行代码。
请严格按下面的契约写，不要编造函数或字段。

【我的想法】
（用大白话写，例如：和值只要在 95~125 之间；排除最近 20 期出现过的和值；
  本注里至少有一个号码是近 15 期没开过的冷号；三区分布不要 0:0:6 这种极端形态……）

【输出格式：必须严格遵守】
- 只输出【规则区】一个代码块，里面是若干条条件语句，形式为：
    if <不满足条件> then return false end
  （return false = 拒绝这一注；不写 return false 的注释掉或跳过，默认保留）
- 不要输出 function red_check(red, feat) 这一行，不要输出结尾的 end，
  不要重复定义 PF / PFH 工具函数（已固化在程序内）；只输出规则区即可。
- 不要输出需要放在函数外面的「顶层代码」；如果某个想法必须用到，请先说明原因，
  并另起一个【顶层代码】代码块，不要混进【规则区】。
- 输出时只给代码块和两三句大白话说明（每条规则在做什么、大致会保留多少注）。

【运行模型与 Lua 边界】
- 脚本加载一次：每个工作线程各自加载一份独立副本；顶层代码在加载期执行一次，
  之后引擎对每个通过其它约束的 6 红组合调用一次 red_check(red, feat)。
- red_check 返回 true = 保留这一注，false = 拒绝这一注；不写 return 默认放行。
- red / feat 是引擎原地复用的常驻表：只读、不修改其字段、不要把引用存到模块级变量
  （下一次调用时内容已变）；需要留存数组请用 PF.sortCopy / PF.distinct / PF.filter 返回的新数组。
- Lua 5.5 语法（与 5.4 常用写法兼容）；math / string / table 等纯计算标准库可用；io / os / dofile / loadfile /
  require / loadstring 等文件与系统库禁用，规则只做纯判定，不许读写文件、访问网络。
- 运行期报错 = 拒绝该注并累计错误次数；把高拒绝率、低开销的条件写前面。

【数据契约】
- 数组一律 1-based（下标从 1 起），red[1..6] 为升序红球。
- feat 共 28 个字段：
  标量 18 项：sum 和值, odd 奇数个数, ac AC值, span 跨度, big 大号个数(>16),
    prime 质数个数(1不计), series 最长连号(无连号=1), series_group 连号组数,
    max_gap 最大相邻间距, same_tail 最大同尾组大小, tail_kinds 尾数种类,
    fib 斐波那契号数(1,2,3,5,8,13,21), square 平方号数(1,4,9,16,25),
    discrete_g 离散度G, entropy 尾数分布熵(0~2.585), sum_tail 和值尾数,
    min_num 组合最小号, max_num 组合最大号；
  蓝球 5 项：blue, blue_odd, blue_big, blue_prime, blue_tail（恒为 0，Lua 不参与蓝球判定）；
  数组 5 项：zone[3]={一区数,二区数,三区数}(1-11/12-22/23-33),
    step[6]={0,位2-位1差,...,位6-位5差}, tail[6]={位1尾..位6尾},
    s012[6]={位1 mod 3..位6 mod 3}, sodd[6]={位1奇偶(1/0)..位6奇偶}。
- 注意：feat.step[1] 的 0 是占位值，实际位距在 step[2]..[6]；遍历邻距用 PF.gaps()（1-based 5 元素）。
  PF.tailGroups() 返回的 g[0]..g[9] 是尾数值作 hash key（组内号码数组仍 1-based）；
  PF.indexOf / PF.posOf 找不到返回 nil（不是 0），PF.minOf / PF.maxOf 空数组返回 nil。
- 历史由脚本内嵌的 PF_SNAPSHOT[i]={issue,blue,red={位1..位6}} 提供（1-based，新→旧，[1] 最新已开期）；
  PFH.* 在加载期从最近 101 期预计算只读缓存。

【可用工具函数（程序已内置 75 个，以下是最常用的 54 个；完整清单见 LUA_API.md，签名与用途必须严格一致，不得编造）】
PF 组（39 个）—— 注意参数 sets 有两种含义，务必区分：
  「号码数组」= {3,4,10}；「候选数组数组」= {{1,2,3},{4,5,6}}。
  基础判定（8 个）：
    PF.countIn(sets)                  号码数组与本注 6 红的交集个数（胆码命中数）
    PF.posIn(pos, sets) / PF.posNotIn(pos, sets)   第 pos 位(1..6)是否/否落在号码数组中
    PF.allIn(sets)                    本注 6 红是否全部落在号码数组中
    PF.equ(a,b) / PF.like(a,b)        两数组相等（顺序敏感 / 排序后无视顺序），一次性比对
    PF.cnt(num, value)                数组 num 中等于 value 的元素个数
    PF.sameLine()                     是否含同列三连号（r、r+11、r+22，如 1/12/23）
  数组/表通用（19 个）：
    PF.total(t) / PF.average(t)       求和 / 平均（求和用 total，不是 PF.sum）
    PF.minOf(t) / PF.maxOf(t)         最小 / 最大（空数组返回 nil）
    PF.countIf(t, pred)               满足 pred(v) 的元素个数
    PF.indexOf(t, value)              首次出现的 1-based 位置，找不到 nil
    PF.distinct(t) / PF.uniqCount(t)  去重新数组 / 不同值个数
    PF.sortCopy(t)                    升序新数组（不改原表）
    PF.any(t,pred) / PF.all(t,pred) / PF.none(t,pred)   存在 / 全部 / 全不满足
    PF.map(t,fn) / PF.filter(t,pred)  逐元素变换 / 筛选，均返回新数组
    PF.equAny(t, sets) / PF.likeAny(t, sets)   t 与候选数组数组中任一相等（有序/无序）
    PF.key(t, ordered) / PF.keySet(patterns, ordered) / PF.keyHit(set, t, ordered)
      形态匹配快路径：ordered=false 等价 like，true 等价 equ；元素须 0..127 整数；
      keySet 必须在顶层构建一次，keyHit 返回是否命中任一形态
  标量值判定（6 个）：
    PF.inSet(v, set) / PF.notInSet(v, set)   v 在/不在离散集合（数组或 hash 表）
    PF.oneOf(v, ...)                         v 是否为若干候选之一（变参简写）
    PF.between(v, lo, hi)                    lo <= v <= hi 闭区间
    PF.inRanges(v, rs) / PF.notInRanges(v, rs)   v 落在/不落在多区间 rs={{70,90},{110,130}}
  号码/位次关系（6 个，基于当前全局 red）：
    PF.posOf(v)                      号码 v 在本注的位次 1..6，不在则 nil
    PF.adjacent(a, b)                两号码差 1
    PF.consecRuns()                  连号段列表 {{起始号, 段长}, ...}（仅段长≥2）
    PF.gaps()                        5 个邻距 {red2-red1, ..., red6-red5}
    PF.tailGroups()                  hash 表 {[尾数]={该尾的号码...}}
    PF.zoneOf(v)                     号码所属区 1(1-11)/2(12-22)/3(23-33)
  注意：PF.sum / PF.odd / PF.ac 是保留占位值 0，不是函数，不要调用。
PFH 组（常用 15 个，另 15 个扩展接口见 LUA_API.md）—— 无历史时 PFH.exists()=false，查询返回安全默认值：
    PFH.exists()                     是否有历史数据
    PFH.prevRed() / PFH.prevSum() / PFH.prevBlue()   上期 6 红数组(nil) / 和值(0) / 蓝球(0)
    PFH.omit(v)                      号码 v 遗漏期数（上期开出=0，窗口内未开=最多 101）
    PFH.hotSet(m) / PFH.coldSet(m)   热号(遗漏≤m，默认 5) / 冷号(遗漏≥m，默认 15) 号码数组
    PFH.hotCount() / PFH.coldCount() 本注中热号 / 冷号个数（默认阈值 5 / 15）
    PFH.repeatCount() / PFH.neighborCount()   与上期重号数 / 邻号数（±1）
    PFH.valueSet(field, n)           最近 n 期某特征取值集合 hash 表 {[值]=true}，最多 101 期
    PFH.inRecent(f, n, v) / PFH.notInRecent(f, n, v)
      当前取值是否/不在最近 n 期某特征值集合中；v 省略自动取 feat[f]
      （仅 sum/sum_tail/span/odd/big/prime 可省；zone1/zone2/zone3 必须显式传 feat.zone[1..3]）
    PFH.freq(field, value, n)        最近 n 期某值出现次数（注意参数顺序：value 在 n 之前）
    field 可用值（10 个）：sum, sum_tail, span, odd, big, prime, zone1, zone2, zone3
    注意：PFH.notInRecent 无历史恒为 true，做「命中即拒绝」的拦截条件必须加 PFH.exists() 守卫。

【正确写法示例（按我的想法改写，只输出这样的条件行，不要 function 头）】
  if not PF.between(feat.sum, 95, 125) then return false end
  if PFH.exists() and PFH.inRecent('sum', 20) then return false end
  if PFH.exists() and PFH.notInRecent('zone1', 20, feat.zone[1]) then return false end
  local p = PF.indexOf(feat.tail, 9); if p and p <= 2 then return false end

【规则约束】
- 只做纯判定，不要读写文件、访问网络或调用 io / os 库。
- 条件必须无状态：不要跨调用累计变量、不要依赖调用顺序、不要修改 red / feat。
- 不要对几十个候选循环调用 PF.like / PF.equ 或 PF.likeAny / PF.equAny（会慢数百倍）；
  确实需要批量形态排除时先说明，改用顶层 PF.keySet + 规则区 PF.keyHit。
```

---

## 附录 B：什么时候会用到「顶层代码」

绝大多数想法（范围、离散集合、和值/遗漏/冷热）都不需要顶层代码，按主流程走即可。
只有「批量排除最近 N 期的几十种形态」这类需求，为避免每注重复建表拖慢数百倍，才需要把
`local XXX = PF.keySet(...)` 放在 `red_check` 外面加载一次，规则区里用 `PF.keyHit(XXX, ...)` 查表。
这时让 AI 按【顶层代码】和【规则区】两段输出，照第 3 步的提示分别贴入即可。

## 附录 C：完整接口参考

需要查全部字段、函数签名与 6 个实战示例时，见 [`LUA_API.md`](LUA_API.md)；
模板里的接口声明速查与 `LUA_API.md` 均写明签名，可对照查看。
