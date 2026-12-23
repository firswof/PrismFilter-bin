-- ======================================================================
-- PrismFilter Lua 钩子脚本（按历史数据生成）
-- 生成时间：20261203_220220_554
-- 基准期：2026138（特征样本：最近 20 期（其中奇偶取前 4 期）；区间比样本：150 期）
-- 思路：避开近期已出现的特征形态（杀号）。条件全部集中在 red_check，
--       可整段注释/删除。
-- ----------------------------------------------------------------------
-- 过滤条件验证基线（静态快照，非实时计算）
--   数据集    ：history_list.txt，3536 期（2003001 ~ 2026138）
--   验证窗口  ：最近 200 期（2025090 ~ 2026138）
--   验证时间  ：2026-12-01
--   方法      ：滚动 walk-forward，每期仅用其之前历史生成脚本（无未来函数）
--   口径      ：通过率 = 该条件未拦截当期开奖 6 红的比例（覆盖率，越高越好）
--   整体覆盖  ：128 / 200 = 64.0%（全部条件叠加后保留池含当期开奖的比例）
--   来源      ：analysis/lua_filter_backtest_report.txt
--   注意      ：以下逐项通过率是上述固定批次的一次性实测，重新生成脚本不会更新；
--              改动过滤逻辑或换数据集后须重跑回测脚本同步报告与注释。
-- ----------------------------------------------------------------------
-- 引擎契约（与本骨架自动匹配，无需改动底部调用入口）：
--   red_check(red, feat)  必填：6 球齐时的高级过滤（每组合仅调用一次），false=拒绝该注
--   Lua 不参与蓝球：蓝球由蓝球页的点选集合与特征约束独立判定（feat 的 blue 系列恒 0）
--   red  : {n1..n6} 升序红球（1-based 数组，red[1] 最小）；全局 red 亦可直接访问
--   【索引基位】本脚本所有数组一律 1-based（下标从 1 起，与 Lua 标准库 / # / ipairs 一致）：
--     · red[1]..[6]、feat.zone[1..3] / step、tail、s012、sodd[1..6]
--     · PF_SNAPSHOT[i].red[1]..[6]（1-based；[1] 为最新已开期，脚本内嵌全量历史）
--     · PF 工具库返回的数组（gaps/distinct/sortCopy/map/filter 等）均为 1-based
--     · PF.indexOf / PF.posOf 找不到返回 nil（不是 0，0 不作下标哨兵）
--     两处易混淆的「0」不是下标，而是值 / 键：
--       · feat.step[1] 的 0 = 占位值（第 1 位无前位可减），实际位距在 step[2]..[6]
--       · PF.tailGroups() 的 g[0]..g[9] = 尾数值作 hash key，组内号码数组仍是 1-based
--   feat : {（共 28 个字段：红球标量 18 + 蓝球标量 5 + 数组 5）
--            sum=和值, odd=奇数个数, ac=AC值, span=跨度,
--            big=大号个数(号码>16), prime=质数个数(1 不计),
--            series=最长连号(无连号=1), series_group=连号组数,
--            max_gap=最大相邻间距, same_tail=最大同尾组大小,
--            tail_kinds=尾数种类, fib=斐波那契号数(1,2,3,5,8,13,21),
--            square=平方号数(1,4,9,16,25), discrete_g=离散度G(Σ(均值-号码)^2 取整),
--            entropy=尾数分布熵(log2 自然单位, 0~2.585),
--            sum_tail=和值尾数, min_num/max_num=组合最小/最大号码,
--            blue=蓝球值(恒为 0：Lua 不参与蓝球判定),
--            blue_odd/blue_big/blue_prime/blue_tail=蓝球 奇偶/大小(>=9)/质合/尾数(恒为 0),
--            zone = {一区数,二区数,三区数}      (1-11/12-22/23-33)
--            step = {0, 位2-位1差, ..., 位6-位5差} (6 位；step[1] 的 0 为占位值非下标，本位减上一位)
--            tail = {位1尾, ..., 位6尾}         (号码个位)
--            s012 = {位1 012路, ..., 位6 012路} (号码 mod 3)
--            sodd = {位1奇偶=1/0, ..., 位6奇偶}
--          }
--   覆盖度：feat 是「特征约束」页与「逐位约束」页全部参数的同口径镜像——
--     特征约束页 20 项 → sum/span/odd/zone[1..3]/big/ac/series/series_group/prime/
--       same_tail/max_gap/sum_tail/tail_kinds/fib/square/discrete_g/entropy；
--       「号码范围」= min_num >= 下限 且 max_num <= 上限（组合最小/最大号码）
--     逐位约束页 6 位 × 5 项 → 第 k 位号码 = red[k]；位距/位尾/012/位奇偶 =
--       step[k]/tail[k]/s012[k]/sodd[k]（k=1..6，step[1] 为 0 占位值）
--     界面「尾数熵(×1000)」= feat.entropy * 1000（脚本侧为 0~2.585 自然单位浮点）
--   方案内嵌历史快照（数据与脚本同在方案内；引擎不注入任何历史全局）：
--     PF_SNAPSHOT = { {issue=..., blue=..., red={位1..位6}}, ... }  全量历史，1-based，新→旧
--       [1] = 最新已开期，[2..] 依次更旧；每期 r 为 6 个升序红球
--     PFH.* 为加载期由 PF_SNAPSHOT 预计算的只读缓存（见基础设施 D 段）
--   引擎未导出字段：repeat/neighbor/hot/cold（重号/邻号/热号/冷号个数）——
--     请用 PFH 缓存或直接读 PF_SNAPSHOT 推导（引擎口径：热号=遗漏<=5，冷号=遗漏>=15）
--   其他：启用 Lua 时多线程执行（每工作线程独立 Lua 状态），脚本须无状态（勿跨调用累计）；
--         red/feat 表每次调用原地复用（勿长期持有引用）
-- ======================================================================

-- ======================================================================
-- 方案内嵌历史快照 PF_SNAPSHOT（全量，随脚本一起保存；引擎不再注入历史全局）
--   1-based，新→旧：PF_SNAPSHOT[1] = 最新已开期，[2..] 依次更旧。
--   每行 = { issue=期号, blue=蓝球, red={位1..位6} 升序红球 }，共 302 期。
--   手写规则可直接读 PF_SNAPSHOT[i].red[k]；PFH 缓存由本快照在加载期预计算。
--   历史更新后请重新点「按历史生成过滤」或「插入过滤骨架」刷新本快照。
-- ======================================================================
PF_SNAPSHOT = {
    {issue=2026138, blue=10, red={2,14,19,21,24,27}},
    {issue=2026137, blue=12, red={2,7,9,12,18,29}},
    {issue=2026136, blue=5, red={9,11,22,27,30,33}},
    {issue=2026135, blue=8, red={2,10,16,22,26,30}},
    {issue=2026134, blue=8, red={4,5,10,17,21,32}},
    {issue=2026133, blue=13, red={7,10,11,14,21,26}},
    {issue=2026132, blue=11, red={5,9,13,17,18,21}},
    {issue=2026131, blue=15, red={1,10,19,26,31,33}},
    {issue=2026130, blue=2, red={1,2,6,16,20,28}},
    {issue=2026129, blue=5, red={3,9,16,20,25,30}},
    {issue=2026128, blue=11, red={5,6,10,25,27,30}},
    {issue=2026127, blue=12, red={13,14,19,25,29,32}},
    {issue=2026126, blue=12, red={9,10,13,22,29,32}},
    {issue=2026125, blue=11, red={4,6,10,15,26,27}},
    {issue=2026124, blue=9, red={3,11,17,22,23,29}},
    {issue=2026123, blue=12, red={4,5,20,21,26,30}},
    {issue=2026122, blue=9, red={1,2,4,17,19,30}},
    {issue=2026121, blue=2, red={2,7,20,24,26,30}},
    {issue=2026120, blue=3, red={13,14,16,18,20,31}},
    {issue=2026119, blue=4, red={12,22,23,25,27,30}},
    {issue=2026118, blue=14, red={5,21,22,23,28,31}},
    {issue=2026117, blue=4, red={4,11,14,22,26,27}},
    {issue=2026116, blue=12, red={10,19,24,27,28,33}},
    {issue=2026115, blue=3, red={4,13,14,18,22,24}},
    {issue=2026114, blue=10, red={7,18,23,24,29,31}},
    {issue=2026113, blue=11, red={3,4,20,24,29,30}},
    {issue=2026112, blue=11, red={1,4,11,12,17,29}},
    {issue=2026111, blue=5, red={6,7,14,22,31,32}},
    {issue=2026110, blue=14, red={2,5,16,19,26,32}},
    {issue=2026109, blue=6, red={9,12,15,26,30,33}},
    {issue=2026108, blue=16, red={6,11,13,14,20,28}},
    {issue=2026107, blue=4, red={1,5,9,17,24,33}},
    {issue=2026106, blue=14, red={6,11,13,14,22,30}},
    {issue=2026105, blue=8, red={2,4,13,14,15,30}},
    {issue=2026104, blue=3, red={11,12,13,19,20,31}},
    {issue=2026103, blue=15, red={4,11,20,27,28,30}},
    {issue=2026102, blue=9, red={3,4,10,13,16,25}},
    {issue=2026101, blue=12, red={5,6,8,9,24,25}},
    {issue=2026100, blue=4, red={3,4,9,13,22,31}},
    {issue=2026099, blue=2, red={1,12,14,18,30,31}},
    {issue=2026098, blue=7, red={8,16,18,22,25,26}},
    {issue=2026097, blue=2, red={5,16,24,26,29,30}},
    {issue=2026096, blue=4, red={1,4,16,22,26,31}},
    {issue=2026095, blue=16, red={4,6,14,21,22,33}},
    {issue=2026094, blue=1, red={6,13,15,17,24,25}},
    {issue=2026093, blue=9, red={5,8,15,20,21,24}},
    {issue=2026092, blue=11, red={9,11,12,25,30,33}},
    {issue=2026091, blue=5, red={2,13,14,16,20,24}},
    {issue=2026090, blue=3, red={2,4,15,23,25,27}},
    {issue=2026089, blue=3, red={5,18,23,24,27,33}},
    {issue=2026088, blue=5, red={6,7,11,18,22,33}},
    {issue=2026087, blue=11, red={4,6,10,18,23,31}},
    {issue=2026086, blue=5, red={2,5,14,25,30,32}},
    {issue=2026085, blue=15, red={6,9,13,17,24,28}},
    {issue=2026084, blue=5, red={1,5,6,10,12,16}},
    {issue=2026083, blue=3, red={7,14,15,23,28,33}},
    {issue=2026082, blue=4, red={5,7,10,14,21,28}},
    {issue=2026081, blue=12, red={6,10,12,15,24,27}},
    {issue=2026080, blue=1, red={4,5,11,19,27,32}},
    {issue=2026079, blue=4, red={1,11,17,22,24,29}},
    {issue=2026078, blue=6, red={7,11,14,16,27,28}},
    {issue=2026077, blue=4, red={1,4,5,14,18,25}},
    {issue=2026076, blue=7, red={1,3,19,20,24,25}},
    {issue=2026075, blue=1, red={8,12,18,21,24,30}},
    {issue=2026074, blue=4, red={2,23,24,26,28,32}},
    {issue=2026073, blue=8, red={9,10,13,16,19,21}},
    {issue=2026072, blue=1, red={7,8,12,15,17,21}},
    {issue=2026071, blue=5, red={3,8,19,25,31,33}},
    {issue=2026070, blue=8, red={3,6,8,14,26,27}},
    {issue=2026069, blue=8, red={12,14,16,17,18,32}},
    {issue=2026068, blue=4, red={3,5,16,18,29,32}},
    {issue=2026067, blue=13, red={4,19,27,29,30,32}},
    {issue=2026066, blue=16, red={5,11,21,23,24,29}},
    {issue=2026065, blue=2, red={7,8,16,24,30,32}},
    {issue=2026064, blue=15, red={1,9,15,18,29,33}},
    {issue=2026063, blue=2, red={2,8,25,28,30,31}},
    {issue=2026062, blue=9, red={2,4,7,14,28,29}},
    {issue=2026061, blue=7, red={1,4,5,15,23,28}},
    {issue=2026060, blue=11, red={7,9,10,16,22,27}},
    {issue=2026059, blue=15, red={8,16,26,28,29,30}},
    {issue=2026058, blue=1, red={1,4,7,21,29,30}},
    {issue=2026057, blue=7, red={1,10,22,24,28,30}},
    {issue=2026056, blue=5, red={10,19,21,22,31,33}},
    {issue=2026055, blue=13, red={4,11,24,25,32,33}},
    {issue=2026054, blue=2, red={13,20,25,29,30,33}},
    {issue=2026053, blue=2, red={1,2,3,8,13,14}},
    {issue=2026052, blue=11, red={1,3,11,22,26,31}},
    {issue=2026051, blue=10, red={9,14,15,16,29,30}},
    {issue=2026050, blue=3, red={6,9,25,27,28,30}},
    {issue=2026049, blue=2, red={3,4,14,15,18,20}},
    {issue=2026048, blue=1, red={9,15,18,24,28,33}},
    {issue=2026047, blue=7, red={7,16,21,24,27,30}},
    {issue=2026046, blue=16, red={2,9,10,24,31,33}},
    {issue=2026045, blue=15, red={4,11,15,17,24,30}},
    {issue=2026044, blue=1, red={2,14,17,18,22,30}},
    {issue=2026043, blue=16, red={6,9,14,16,25,32}},
    {issue=2026042, blue=10, red={2,7,12,19,24,31}},
    {issue=2026041, blue=13, red={2,8,10,17,19,24}},
    {issue=2026040, blue=4, red={3,4,14,22,23,33}},
    {issue=2026039, blue=5, red={8,17,18,21,25,30}},
    {issue=2026038, blue=5, red={1,2,13,23,25,27}},
    {issue=2026037, blue=12, red={11,22,27,29,31,33}},
    {issue=2026036, blue=8, red={6,10,12,15,22,28}},
    {issue=2026035, blue=2, red={2,6,12,24,25,32}},
    {issue=2026034, blue=7, red={1,3,7,13,22,23}},
    {issue=2026033, blue=6, red={3,6,13,21,28,29}},
    {issue=2026032, blue=2, red={1,3,11,18,31,33}},
    {issue=2026031, blue=8, red={3,10,12,13,18,33}},
    {issue=2026030, blue=4, red={10,11,14,19,22,24}},
    {issue=2026029, blue=5, red={6,19,22,23,28,31}},
    {issue=2026028, blue=15, red={2,6,9,17,25,28}},
    {issue=2026027, blue=13, red={2,13,17,18,25,26}},
    {issue=2026026, blue=3, red={2,9,16,22,25,29}},
    {issue=2026025, blue=10, red={2,3,15,20,23,24}},
    {issue=2026024, blue=14, red={1,2,13,21,23,29}},
    {issue=2026023, blue=6, red={1,3,8,10,23,29}},
    {issue=2026022, blue=11, red={15,18,23,25,28,32}},
    {issue=2026021, blue=4, red={3,13,25,26,30,31}},
    {issue=2026020, blue=2, red={1,13,14,21,24,30}},
    {issue=2026019, blue=1, red={7,8,16,17,18,30}},
    {issue=2026018, blue=7, red={11,15,17,22,25,30}},
    {issue=2026017, blue=4, red={1,3,5,18,29,32}},
    {issue=2026016, blue=13, red={4,5,9,10,27,30}},
    {issue=2026015, blue=12, red={7,10,13,22,27,31}},
    {issue=2026014, blue=1, red={7,13,19,22,26,32}},
    {issue=2026013, blue=1, red={4,9,12,13,16,20}},
    {issue=2026012, blue=8, red={3,5,7,16,20,24}},
    {issue=2026011, blue=4, red={2,3,4,20,31,32}},
    {issue=2026010, blue=12, red={4,9,10,15,19,26}},
    {issue=2026009, blue=10, red={3,6,13,19,23,25}},
    {issue=2026008, blue=10, red={6,9,16,27,31,33}},
    {issue=2026007, blue=1, red={9,13,19,27,29,30}},
    {issue=2026006, blue=15, red={2,6,22,23,24,28}},
    {issue=2026005, blue=10, red={1,20,22,27,30,33}},
    {issue=2026004, blue=10, red={3,7,8,9,18,32}},
    {issue=2026003, blue=16, red={5,6,9,21,28,30}},
    {issue=2026002, blue=2, red={1,5,7,18,30,32}},
    {issue=2026001, blue=15, red={2,6,11,12,13,33}},
    {issue=2025151, blue=4, red={8,9,14,22,28,30}},
    {issue=2025150, blue=8, red={6,13,17,19,24,31}},
    {issue=2025149, blue=10, red={1,2,4,6,22,30}},
    {issue=2025148, blue=16, red={3,4,9,10,15,22}},
    {issue=2025147, blue=8, red={1,3,5,8,22,33}},
    {issue=2025146, blue=2, red={5,7,12,24,26,28}},
    {issue=2025145, blue=14, red={11,12,15,18,25,32}},
    {issue=2025144, blue=13, red={1,8,15,20,26,33}},
    {issue=2025143, blue=3, red={2,9,12,13,15,24}},
    {issue=2025142, blue=16, red={2,13,15,23,27,31}},
    {issue=2025141, blue=6, red={2,4,5,10,12,13}},
    {issue=2025140, blue=5, red={1,3,4,12,18,24}},
    {issue=2025139, blue=6, red={2,5,17,22,30,33}},
    {issue=2025138, blue=15, red={10,13,14,23,24,27}},
    {issue=2025137, blue=5, red={2,8,11,23,27,29}},
    {issue=2025136, blue=12, red={8,10,14,23,28,32}},
    {issue=2025135, blue=10, red={1,2,5,9,25,32}},
    {issue=2025134, blue=12, red={3,5,9,13,26,29}},
    {issue=2025133, blue=7, red={5,14,17,19,20,33}},
    {issue=2025132, blue=11, red={4,8,10,21,23,32}},
    {issue=2025131, blue=3, red={3,13,14,18,24,31}},
    {issue=2025130, blue=6, red={1,5,8,14,19,23}},
    {issue=2025129, blue=3, red={3,4,7,13,20,30}},
    {issue=2025128, blue=1, red={2,10,18,19,24,27}},
    {issue=2025127, blue=3, red={3,9,15,17,19,28}},
    {issue=2025126, blue=10, red={2,12,13,16,19,25}},
    {issue=2025125, blue=9, red={3,9,12,13,26,32}},
    {issue=2025124, blue=13, red={1,2,18,19,21,33}},
    {issue=2025123, blue=10, red={7,9,23,24,25,26}},
    {issue=2025122, blue=13, red={16,18,19,20,25,31}},
    {issue=2025121, blue=8, red={6,8,10,25,29,30}},
    {issue=2025120, blue=7, red={1,2,4,7,13,32}},
    {issue=2025119, blue=11, red={6,9,23,26,28,32}},
    {issue=2025118, blue=3, red={1,10,11,16,24,26}},
    {issue=2025117, blue=10, red={6,8,17,20,25,33}},
    {issue=2025116, blue=9, red={2,4,8,24,28,31}},
    {issue=2025115, blue=2, red={2,3,8,19,24,30}},
    {issue=2025114, blue=10, red={1,20,21,25,26,27}},
    {issue=2025113, blue=16, red={8,10,13,15,24,31}},
    {issue=2025112, blue=2, red={3,9,11,13,20,32}},
    {issue=2025111, blue=12, red={9,14,18,28,31,33}},
    {issue=2025110, blue=8, red={1,5,11,14,16,19}},
    {issue=2025109, blue=3, red={5,6,9,17,18,31}},
    {issue=2025108, blue=7, red={1,9,14,17,22,33}},
    {issue=2025107, blue=13, red={2,3,10,15,25,33}},
    {issue=2025106, blue=4, red={4,5,17,22,26,30}},
    {issue=2025105, blue=8, red={4,7,18,24,26,28}},
    {issue=2025104, blue=16, red={2,5,15,16,24,32}},
    {issue=2025103, blue=16, red={13,16,21,25,28,31}},
    {issue=2025102, blue=7, red={4,9,16,17,18,31}},
    {issue=2025101, blue=5, red={5,8,9,10,16,21}},
    {issue=2025100, blue=16, red={12,16,17,25,30,31}},
    {issue=2025099, blue=14, red={9,11,15,17,22,26}},
    {issue=2025098, blue=2, red={5,8,13,17,18,29}},
    {issue=2025097, blue=14, red={3,5,16,23,26,31}},
    {issue=2025096, blue=15, red={7,9,11,12,16,29}},
    {issue=2025095, blue=4, red={15,16,22,23,26,32}},
    {issue=2025094, blue=16, red={11,13,17,19,23,29}},
    {issue=2025093, blue=10, red={9,11,12,24,25,26}},
    {issue=2025092, blue=12, red={2,11,14,17,23,24}},
    {issue=2025091, blue=14, red={3,4,17,19,25,27}},
    {issue=2025090, blue=15, red={6,11,12,21,27,28}},
    {issue=2025089, blue=5, red={4,6,8,18,31,33}},
    {issue=2025088, blue=6, red={1,3,13,18,21,25}},
    {issue=2025087, blue=8, red={2,6,14,15,24,26}},
    {issue=2025086, blue=6, red={2,6,8,10,17,24}},
    {issue=2025085, blue=13, red={11,14,15,18,21,24}},
    {issue=2025084, blue=15, red={6,8,10,14,24,33}},
    {issue=2025083, blue=12, red={10,15,16,17,27,29}},
    {issue=2025082, blue=11, red={4,6,9,14,32,33}},
    {issue=2025081, blue=5, red={3,6,18,20,23,28}},
    {issue=2025080, blue=5, red={3,7,8,10,16,19}},
    {issue=2025079, blue=5, red={8,11,14,15,30,32}},
    {issue=2025078, blue=14, red={6,15,17,30,32,33}},
    {issue=2025077, blue=15, red={4,7,8,15,20,21}},
    {issue=2025076, blue=8, red={2,6,9,12,14,30}},
    {issue=2025075, blue=15, red={10,12,14,19,20,21}},
    {issue=2025074, blue=13, red={3,4,12,20,32,33}},
    {issue=2025073, blue=11, red={2,7,10,27,30,33}},
    {issue=2025072, blue=5, red={2,14,17,25,27,29}},
    {issue=2025071, blue=7, red={1,12,18,23,25,28}},
    {issue=2025070, blue=6, red={2,3,15,21,22,33}},
    {issue=2025069, blue=5, red={2,4,19,23,27,30}},
    {issue=2025068, blue=7, red={5,7,8,19,20,31}},
    {issue=2025067, blue=5, red={1,5,10,17,20,22}},
    {issue=2025066, blue=4, red={6,22,24,27,28,30}},
    {issue=2025065, blue=11, red={6,10,13,14,15,20}},
    {issue=2025064, blue=16, red={2,10,13,22,29,33}},
    {issue=2025063, blue=1, red={2,19,21,22,28,30}},
    {issue=2025062, blue=14, red={6,8,9,13,25,31}},
    {issue=2025061, blue=9, red={6,7,9,10,11,32}},
    {issue=2025060, blue=1, red={6,14,18,25,28,30}},
    {issue=2025059, blue=1, red={4,10,11,12,13,24}},
    {issue=2025058, blue=6, red={2,6,7,9,10,20}},
    {issue=2025057, blue=14, red={4,9,15,16,25,30}},
    {issue=2025056, blue=3, red={1,2,10,14,28,31}},
    {issue=2025055, blue=12, red={2,5,22,27,29,33}},
    {issue=2025054, blue=16, red={5,7,10,21,24,27}},
    {issue=2025053, blue=7, red={6,9,10,13,30,33}},
    {issue=2025052, blue=9, red={6,7,10,17,20,26}},
    {issue=2025051, blue=1, red={1,2,3,4,17,22}},
    {issue=2025050, blue=16, red={9,12,15,18,22,33}},
    {issue=2025049, blue=11, red={3,6,19,27,29,33}},
    {issue=2025048, blue=10, red={16,21,22,23,27,31}},
    {issue=2025047, blue=12, red={1,14,21,22,23,31}},
    {issue=2025046, blue=1, red={2,3,10,16,29,33}},
    {issue=2025045, blue=13, red={2,14,19,24,29,33}},
    {issue=2025044, blue=11, red={2,3,7,8,14,28}},
    {issue=2025043, blue=13, red={3,12,16,19,20,32}},
    {issue=2025042, blue=12, red={7,13,19,23,27,33}},
    {issue=2025041, blue=6, red={6,10,17,19,25,31}},
    {issue=2025040, blue=11, red={2,6,8,9,10,24}},
    {issue=2025039, blue=11, red={8,10,12,15,17,23}},
    {issue=2025038, blue=9, red={6,19,20,23,26,33}},
    {issue=2025037, blue=2, red={3,6,11,20,21,31}},
    {issue=2025036, blue=7, red={5,11,13,16,19,32}},
    {issue=2025035, blue=1, red={1,8,16,18,25,31}},
    {issue=2025034, blue=12, red={5,8,13,14,24,26}},
    {issue=2025033, blue=8, red={3,5,18,25,26,33}},
    {issue=2025032, blue=3, red={3,8,10,14,16,21}},
    {issue=2025031, blue=1, red={1,5,6,8,23,28}},
    {issue=2025030, blue=6, red={4,6,7,30,31,33}},
    {issue=2025029, blue=16, red={5,15,16,25,30,33}},
    {issue=2025028, blue=15, red={4,9,14,15,18,25}},
    {issue=2025027, blue=6, red={5,7,8,15,16,23}},
    {issue=2025026, blue=7, red={9,10,12,14,19,32}},
    {issue=2025025, blue=2, red={12,15,21,23,25,30}},
    {issue=2025024, blue=15, red={10,11,22,27,30,32}},
    {issue=2025023, blue=7, red={9,12,13,24,25,33}},
    {issue=2025022, blue=10, red={11,17,18,20,28,30}},
    {issue=2025021, blue=14, red={7,8,16,18,25,32}},
    {issue=2025020, blue=15, red={4,11,13,16,26,30}},
    {issue=2025019, blue=11, red={5,13,17,18,22,23}},
    {issue=2025018, blue=11, red={3,9,18,21,28,29}},
    {issue=2025017, blue=5, red={4,12,15,18,28,29}},
    {issue=2025016, blue=14, red={2,3,12,16,20,29}},
    {issue=2025015, blue=15, red={4,11,15,24,25,33}},
    {issue=2025014, blue=5, red={6,7,9,13,21,27}},
    {issue=2025013, blue=14, red={4,14,16,23,24,30}},
    {issue=2025012, blue=11, red={7,11,13,18,27,31}},
    {issue=2025011, blue=11, red={6,13,17,22,24,29}},
    {issue=2025010, blue=8, red={4,6,7,16,17,21}},
    {issue=2025009, blue=6, red={2,4,11,12,23,25}},
    {issue=2025008, blue=11, red={9,14,16,17,25,33}},
    {issue=2025007, blue=11, red={7,8,14,18,21,27}},
    {issue=2025006, blue=6, red={1,7,8,17,20,22}},
    {issue=2025005, blue=9, red={10,16,19,27,28,30}},
    {issue=2025004, blue=4, red={3,7,17,27,29,32}},
    {issue=2025003, blue=15, red={10,19,20,26,28,29}},
    {issue=2025002, blue=11, red={9,12,13,15,22,26}},
    {issue=2025001, blue=16, red={2,3,17,18,22,33}},
    {issue=2024151, blue=4, red={5,10,16,19,29,32}},
    {issue=2024150, blue=2, red={13,14,20,22,26,32}},
    {issue=2024149, blue=16, red={3,9,16,17,18,22}},
    {issue=2024148, blue=11, red={2,6,15,16,21,23}},
    {issue=2024147, blue=10, red={5,11,13,16,21,30}},
    {issue=2024146, blue=10, red={2,4,11,22,27,32}},
    {issue=2024145, blue=3, red={1,3,16,22,23,30}},
    {issue=2024144, blue=11, red={2,9,11,17,20,30}},
    {issue=2024143, blue=10, red={2,5,11,22,30,33}},
    {issue=2024142, blue=6, red={4,6,13,21,22,25}},
    {issue=2024141, blue=12, red={1,2,7,15,24,29}},
    {issue=2024140, blue=15, red={4,7,8,17,22,26}},
    {issue=2024139, blue=14, red={15,16,20,22,23,29}},
}

-- ======================================================================
-- 【基础设施】PF 工具库：通用判定函数（已内置，直接调用即可）
-- ======================================================================
PF = {}

-- 相同号码个数：sets 与红球的交集大小
function PF.countIn(sets)
    local n = 0
    for _, v in ipairs(sets) do
        for _, r in ipairs(red) do
            if v == r then n = n + 1 break end
        end
    end
    return n
end

-- 指定位置号码是否在 sets 中（pos=1..6）
function PF.posIn(pos, sets)
    for _, v in ipairs(sets) do if v == red[pos] then return true end end
    return false
end

-- 指定位置号码是否不在 sets 中
function PF.posNotIn(pos, sets) return not PF.posIn(pos, sets) end

-- 全部红球都落在 sets 内
function PF.allIn(sets) return PF.countIn(sets) == 6 end

-- 两表逐元素相等（顺序敏感）
--   【性能提示 · 先读这一段再决定用哪个】这两个函数是「一次性比对」，不是「批量匹配」。
--   单次调用看着便宜（PF.equ 约 0.1 微秒），但一旦放进 red_check 里对多个候选形态循环比对，
--   代价是乘法级的：典型场景「排除近 20 期尾号形态」= 每注 20 次 PF.like，
--   实测约 60 微秒/注（单次 PF.like 约 3 微秒，其中两次 table.sort 占主要部分），
--   全空间 110 万注单线程要跑几十秒——这是 Lua 侧最大的单项开销。
--   若你的需求是「某数组特征 等于 若干已知形态中的任一个」（排除近期形态最常见），
--   请改用本文件下方【形态匹配快路径】的 PF.keySet + PF.keyHit：语义完全一致，
--   加载期建一次集合、运行期一次查表，实测约 0.1 微秒/注，快数百倍。
--   什么时候仍然用本函数：候选只有一两个（没有循环）、数组长度不是 6、
--   或元素超出 0..127（快路径编码不支持，如和值 0..183）。
function PF.equ(a, b)
    if #a ~= #b then return false end
    for i, v in ipairs(a) do if v ~= b[i] then return false end end
    return true
end

-- 两表排序后相等（无视顺序）
--   【性能提示】同 PF.equ：单次约 3 微秒（复制两张表 + 两次 table.sort）。
--   「排除近 N 期形态」这类循环调用请用 PF.keySet(..., false) + PF.keyHit，
--   与 PF.like 语义相同、快数百倍；详细对照见下方【形态匹配快路径】注释块。
function PF.like(a, b)
    local x, y = {}, {}
    for i, v in ipairs(a) do x[i] = v end
    for i, v in ipairs(b) do y[i] = v end
    table.sort(x); table.sort(y)
    return PF.equ(x, y)
end

-- 统计 feat.num 数组中等于 value 的个数（num 传 feat.tail / feat.s012 / feat.zone 等）
function PF.cnt(num, value)
    local n = 0
    for _, v in ipairs(num) do if v == value then n = n + 1 end end
    return n
end

-- 是否有同在一条竖列上的三连号（每 11 个为一行，即 r、r+11、r+22，如 1/12/23）
function PF.sameLine()
    -- 精确版：存在 r, r+11, r+22 三个号（同列三连）。
    -- 用数值 for + 逐位比较代替 6^3 次 ipairs：语义不变、零表分配、无闭包迭代开销。
    for i = 1, 6 do
        local r = red[i]
        for j = 1, 6 do
            local s = red[j]
            if s - r == 11 then
                for k = 1, 6 do if red[k] - s == 11 then return true end end
            end
        end
    end
    return false
end

-- PF_EXT_BEGIN
-- ======================================================================
-- 【基础设施·扩展】通用判定与数据工具（不分号码/非号码，任意数组与标量皆可用）
--   设计目标：界面约束只能选「单个连续区间」，Lua 可表达离散集合、多区间并集、
--             历史动态推导等界面无法表达的条件——Lua 是可独立应战的主战场。
--   用法：以下所有函数与默认骨架、「按历史生成过滤」脚本共用同一份实现，
--         在 red_check 里直接调用即可；示例可直接复制后取消注释。
-- ======================================================================

-- ========== A. 数组/表通用工具（feat.tail/s012/zone/step/sodd 与任意数组通用） ==========

-- PF.total(t) —— 数组求和
--   用途：把数组里所有数字加起来。注意 PF.sum 是保留占位（不是函数），求和一律用 PF.total。
--   参数：t = 数字数组，如 feat.zone、{3,5,8}
--   返回：和（数字）；空数组返回 0
--   示例：-- if PF.total(feat.tail) > 40 then return false end  尾数之和超过 40 则拒绝
function PF.total(t)
    local s = 0
    for _, v in ipairs(t) do s = s + v end
    return s
end

-- PF.average(t) —— 数组平均值
--   用途：数组数字的算术平均，用于「平均邻距」之类的形态判断。
--   参数：t = 数字数组
--   返回：平均值（浮点）；空数组返回 0（不会除零出错）
--   示例：-- if PF.average(PF.gaps()) > 6 then return false end  平均邻距大于 6 则拒绝
function PF.average(t)
    local n = #t
    return n > 0 and PF.total(t) / n or 0
end

-- PF.minOf(t) / PF.maxOf(t) —— 数组最小值 / 最大值
--   用途：取数组里最小或最大的元素，等价于界面「值范围」的下限/上限，但可用于任意数组。
--   参数：t = 数字数组
--   返回：最小/最大值；空数组返回 nil（使用前建议先判断 #t > 0）
--   示例：-- if PF.maxOf(feat.step) > 15 then return false end  最大邻距超过 15 则拒绝
function PF.minOf(t)
    local m
    for _, v in ipairs(t) do if m == nil or v < m then m = v end end
    return m
end
function PF.maxOf(t)
    local m
    for _, v in ipairs(t) do if m == nil or v > m then m = v end end
    return m
end

-- PF.countIf(t, pred) —— 按条件计数
--   用途：统计数组里「满足条件的元素个数」。PF.cnt(t, v) 只能数相等，本函数可数任意条件。
--   参数：t = 数组；pred = 判定函数 function(v) return true/false end
--   返回：满足条件的个数（数字）
--   示例：-- if PF.countIf(feat.tail, function(v) return v >= 5 end) > 2 then return false end
--         （尾数 ≥5 的位置超过 2 个则拒绝——界面无法表达「≥5 的个数」）
function PF.countIf(t, pred)
    local n = 0
    for _, v in ipairs(t) do if pred(v) then n = n + 1 end end
    return n
end

-- PF.indexOf(t, value) —— 查找元素首次位置
--   用途：找某个值在数组中第一次出现的位置（第几位），用于「某尾数出现在前几位」这类位置条件。
--   参数：t = 数组；value = 要找的值
--   返回：1-based 下标（1..n）；找不到返回 nil
--   示例：-- local p = PF.indexOf(feat.tail, 0); if p and p <= 2 then return false end
--         （先判 p 非 nil；尾数 0 出现在第 1、2 位则拒绝）
function PF.indexOf(t, value)
    for i, v in ipairs(t) do if v == value then return i end end
    return nil
end

-- PF.distinct(t) —— 去重数组
--   用途：去掉数组里的重复值，保持首次出现顺序，返回新数组（不改原表）。
--   参数：t = 数组
--   返回：去重后的新数组
--   示例：-- local tails = PF.distinct(feat.tail)  得到本注出现过的尾数列表
function PF.distinct(t)
    local seen, out = {}, {}
    for _, v in ipairs(t) do
        if not seen[v] then seen[v] = true; out[#out + 1] = v end
    end
    return out
end

-- PF.uniqCount(t) —— 不同取值个数
--   用途：数组里有几种不同的值。等价于 feat.tail_kinds（尾数种类），但可用于任意数组。
--   参数：t = 数组
--   返回：不同值的个数（数字）
--   示例：-- if PF.uniqCount(feat.s012) < 2 then return false end  012 路种类不足 2 种则拒绝
function PF.uniqCount(t) return #PF.distinct(t) end

-- PF.sortCopy(t) —— 排序副本
--   用途：得到数组的升序副本，不改动原表（PF.like 内部即用此法）。
--   参数：t = 数字数组
--   返回：升序排列的新数组
--   示例：-- local sorted = PF.sortCopy(feat.tail)  （拿到排序后的尾数，便于比较形态）
function PF.sortCopy(t)
    local x = {}
    for i, v in ipairs(t) do x[i] = v end
    table.sort(x)
    return x
end

-- PF.any(t, pred) / PF.all(t, pred) / PF.none(t, pred) —— 存在 / 全部 / 全不满足
--   用途：对数组做「至少有一个」「全部」「一个都没有」三种整体判断。
--   参数：t = 数组；pred = 判定函数 function(v) return true/false end
--   返回：true / false
--   示例：-- if PF.any(feat.zone, function(v) return v >= 4 end) then return false end
--         （任一区 ≥4 个则拒绝——界面只能限制单区范围，无法表达「任一区」）
function PF.any(t, pred)
    for _, v in ipairs(t) do if pred(v) then return true end end
    return false
end
function PF.all(t, pred)
    for _, v in ipairs(t) do if not pred(v) then return false end end
    return true
end
function PF.none(t, pred) return not PF.any(t, pred) end

-- PF.map(t, fn) / PF.filter(t, pred) —— 映射 / 过滤
--   用途：map 对每个元素变换后返回新数组；filter 保留满足条件的元素返回新数组。
--   参数：t = 数组；fn = 变换函数 function(v) return newValue end；pred = 判定函数
--   返回：新数组
--   示例：-- local bigTails = PF.filter(feat.tail, function(v) return v >= 5 end)
--         -- if #bigTails > 2 then return false end   （大尾数超过 2 个则拒绝）
function PF.map(t, fn)
    local out = {}
    for i, v in ipairs(t) do out[i] = fn(v) end
    return out
end
function PF.filter(t, pred)
    local out = {}
    for _, v in ipairs(t) do if pred(v) then out[#out + 1] = v end end
    return out
end

-- PF.equAny(t, sets) / PF.likeAny(t, sets) —— 与多个候选数组任一匹配
--   用途：等价于写多个 PF.equ(...) or PF.equ(...)（或 PF.like），但只需一张候选表。
--   参数：t = 数组；sets = 候选数组的数组，如 {{1,2,3},{4,5,6}}
--   返回：true = 与任一候选匹配；false = 都不匹配
--   【性能提示】内部就是逐个候选循环调用 PF.equ / PF.like，候选一多同样慢
--     （feat.tail / feat.step / feat.s012 / feat.sodd 这类 6 元形态直接改用
--     PF.keySet(sets) + PF.keyHit(set, t) 即可，语义等价、快数百倍）。
--     本函数保留给「长度不是 6」或「元素超 0..127」的数组。
--   示例：-- if PF.likeAny(feat.tail, {{1,2,3,4,5,6},{0,1,2,3,4,5}}) then return false end
--         （尾数组合与这两个近期形态无序相同则拒绝）
--         -- 等价且更快的写法：local S = PF.keySet({...}) 放顶层，red_check 里 PF.keyHit(S, feat.tail)
function PF.equAny(t, sets)
    for _, s in ipairs(sets) do if PF.equ(t, s) then return true end end
    return false
end
function PF.likeAny(t, sets)
    for _, s in ipairs(sets) do if PF.like(t, s) then return true end end
    return false
end

-- ======================================================================
-- 【形态匹配快路径】PF.key(t, ordered) / PF.keySet(patterns, ordered) / PF.keyHit(set, t, ordered)
-- ======================================================================
-- 它解决什么问题：判断「本注的某个数组特征」是否等于「一批已知形态」中的任一个。
--   典型需求就是排除近期开奖形态——近 20 期尾号组合 / 邻差 / 012 路 / 奇偶序列。
-- 为什么不该用 PF.like / PF.equ 循环：等价写法要对每注、每个候选各比一次，
--   实测约 60 微秒/注（20 个候选），全空间 110 万注单线程要跑几十秒；
--   本方案在加载期把形态编码成整数放进哈希表，red_check 里只查一次，实测约 0.1 微秒/注。
--   「按历史生成过滤」的尾号 / 邻差 / 012 路 / 奇偶全部改用本方案，原因就在这里。
-- 语义：与 PF.like / PF.equ 完全一致（等价，不是近似）：
--   ordered=false（默认）= 先升序再编码 = PF.like，无视元素顺序；
--   ordered=true        = 按原顺序编码 = PF.equ，顺序敏感。
-- 三条铁律（违反会「更慢」或「永远查不中」，都不是风格问题）：
--   ① keySet 写在脚本顶层（加载期）执行一次；写进 red_check 等于每注重建集合，比 PF.like 还慢。
--   ② 建集合与查表的 ordered 必须一致（都为 false 或都为 true），混用永远查不中。
--   ③ 元素必须是 0..127 的整数。和值 0..183 这类超值域的量请用 PF.inSet / PF.between / PF.inRanges。
-- 限制与实现：编码 = 长度前缀 + 128 进制累加（6 元素最大约 45 bit，Lua 5.4 整数安全），
--   因此不同长度的形态互不碰撞；长度 6 走排序网络快路径，其它长度（如 feat.zone 的 3 元素）
--   走通用回退，语义不变。
-- 速度细节：程序在加载脚本前注册了原生编码器，keySet / keyHit 自动走 C 实现
--   （单次约 60 纳秒，纯 Lua 约 170 纳秒）；用外部 lua.exe 调试时没有该全局，
--   自动退回纯 Lua，语义不变、只是慢一些。手写脚本无需任何改动即可享受加速。
-- 示例一：排除近 20 期尾号形态（无序，最常用；完整写法可直接照抄）
--   -- 【脚本顶层】先从内嵌历史算出每期尾号，再一次性建集合
--   local tails = {}
--   for i = 1, math.min(20, #PF_SNAPSHOT) do
--       local r = PF_SNAPSHOT[i].red
--       tails[i] = { r[1]%10, r[2]%10, r[3]%10, r[4]%10, r[5]%10, r[6]%10 }
--   end
--   local TAIL_SET = PF.keySet(tails)      -- 20 项形态 → 整数集合
--   -- 【red_check 内】一趟查表，命中任一近期形态就杀号
--   if PF.keyHit(TAIL_SET, feat.tail) then return false end
--   （「按历史生成过滤」生成的脚本顶部就是这个写法，可直接对照）
-- 示例二：顺序有意义时必须传 true（奇偶序列 / 012 路序列 / 位距序列）
--   local ODD_SET = PF.keySet({ {0,1,1,0,0,1}, {1,0,1,1,0,0} }, true)
--   if PF.keyHit(ODD_SET, feat.sodd, true) then return false end
--   （同一组值换个顺序算不同形态；漏传 true 会把本该放行的注杀掉）
-- 示例三：非 6 元素数组同样可用（走通用回退，语义等价 PF.equ）
--   local ZONE_SET = PF.keySet({ {6,0,0}, {0,6,0} }, true)
--   if PF.keyHit(ZONE_SET, feat.zone, true) then return false end
-- 调试：PF.key 可以单独调用并返回整数。PF.key({1,2,3}) 与 PF.key({3,2,1}) 必相等，
--   与 PF.key({1,2}) / PF.key({1,2,3,4}) 必不相等——可用它手工验算集合里的 key。
function PF.key(t, ordered)
    if #t == 6 then
        local a, b, c, d, e, f = t[1], t[2], t[3], t[4], t[5], t[6]
        if not ordered then
            -- 6 元素标准排序网络（15 次比较交换）：零表分配、零字符串，结果等价 table.sort
            if a > b then a, b = b, a end
            if c > d then c, d = d, c end
            if e > f then e, f = f, e end
            if a > c then a, c = c, a end
            if b > d then b, d = d, b end
            if c > e then c, e = e, c end
            if d > f then d, f = f, d end
            if b > c then b, c = c, b end
            if d > e then d, e = e, d end
            if a > b then a, b = b, a end
            if c > d then c, d = d, c end
            if e > f then e, f = f, e end
            if b > c then b, c = c, b end
            if d > e then d, e = e, d end
            if c > d then c, d = d, c end
        end
        return ((((((6 * 128 + a) * 128 + b) * 128 + c) * 128 + d) * 128 + e) * 128 + f)
    end
    -- 通用回退：任意长度数组（同样带长度前缀，与快路径同一编码空间、互不碰撞）
    local src = ordered and t or PF.sortCopy(t)
    local k = #t
    for i = 1, #src do k = k * 128 + src[i] end
    return k
end
-- 原生编码器：宿主导入时优先使用（构建集合与运行期查表同源，不会混用两套编码）
local keyFn = rawget(_G, "__pf_key") or PF.key
-- PF.keySet(patterns, ordered) —— 加载期把一批形态编码成整数集合（每个脚本只建一次）
--   patterns = 形态数组的数组，如 { {1,2,3,4,5,6}, {0,1,2,3,4,5} }；
--   ordered  = 与 PF.key 同义：false（默认，等价 PF.like）/ true（等价 PF.equ）；
--   返回     普通 Lua 表（整数 key → true），只用来交给 PF.keyHit 查表。
--   注意：必须写在脚本顶层（加载期），写进 red_check 会每注重建集合，反而比 PF.like 慢。
--   示例：local TAIL_SET = PF.keySet({ {1,2,3,4,5,6}, {2,3,4,5,6,7} })
function PF.keySet(patterns, ordered)
    local set = {}
    for i = 1, #patterns do set[keyFn(patterns[i], ordered)] = true end
    return set
end
-- PF.keyHit(set, t, ordered) —— 运行期一次查表，等价「PF.like / PF.equ 与一批候选逐一比对」
--   set = PF.keySet 的返回值；t = 本注的数组特征（feat.tail / feat.step / feat.s012 / feat.sodd / feat.zone...）；
--   ordered 必须与建集合时一致（两边都 false 或都 true，混用永远查不中）；
--   返回 true = t 与集合中任一形态匹配（即「命中已知形态」，通常会 return false 杀号）。
--   示例：if PF.keyHit(TAIL_SET, feat.tail) then return false end
function PF.keyHit(set, t, ordered) return set[keyFn(t, ordered)] == true end

-- ========== B. 标量值判定（核心：和值只在 {99,104,122} 这类界面做不到的条件） ==========

-- PF.inSet(value, set) / PF.notInSet(value, set) —— 值是否在集合中 / 不在集合中
--   用途：判断一个标量值是否落在「离散的几个值」里。界面只能选连续区间，
--         本函数可选任意离散值，正是用户要的「和值只在 {99,104,122}」。
--   参数：value = 待判断的标量（如 feat.sum）；set = 数组 {99,104,122} 或 hash 表 {[99]=true,...}
--   返回：true / false（notInSet 为取反）
--   示例：-- if not PF.inSet(feat.sum, {99,104,122}) then return false end
--         （和值不是 99/104/122 就拒绝 → 只保留这三个和值）
--   示例：-- if PF.notInSet(feat.sum_tail, {0,9}) then return false end
--         （只保留和值尾为 0 或 9 的组合）
function PF.inSet(value, set)
    for _, x in ipairs(set) do if x == value then return true end end
    return set[value] == true
end
function PF.notInSet(value, set) return not PF.inSet(value, set) end

-- PF.oneOf(value, ...) —— 值是否为若干候选之一（变参简写）
--   用途：与 inSet 等价，但不用写花括号，候选值直接跟在后面，读起来更短。
--   参数：value = 待判断的标量；... = 任意个候选值
--   返回：true = 命中任一候选；false = 都不中
--   示例：-- if not PF.oneOf(feat.span, 17, 19, 22) then return false end
--         （跨度不是 17/19/22 就拒绝）
function PF.oneOf(value, ...)
    for i = 1, select('#', ...) do if value == select(i, ...) then return true end end
    return false
end

-- PF.between(value, lo, hi) —— 闭区间判断
--   用途：判断 lo <= value <= hi（含两端）。与界面「单连续区间」同义，
--         通常在脚本里与集合/多区间组合使用更清晰。
--   参数：value = 标量；lo = 下限；hi = 上限
--   返回：true / false
--   示例：-- if not PF.between(feat.sum, 90, 120) then return false end  和值须在 90~120
function PF.between(value, lo, hi) return value >= lo and value <= hi end

-- PF.inRanges(value, ranges) / PF.notInRanges(value, ranges) —— 多区间并集 / 其反
--   用途：允许值落在「几段互不连续的区间」中，界面只能选一段，这里可选多段。
--   参数：value = 标量；ranges = 区间数组 {{lo1,hi1},{lo2,hi2},...}
--   返回：true = 命中任一段；false = 都不中（notInRanges 取反）
--   示例：-- if not PF.inRanges(feat.sum, {{70,90},{110,130}}) then return false end
--         （和值须落在 70~90 或 110~130 两段之一）
function PF.inRanges(value, ranges)
    for _, rg in ipairs(ranges) do
        if value >= rg[1] and value <= rg[2] then return true end
    end
    return false
end
function PF.notInRanges(value, ranges) return not PF.inRanges(value, ranges) end

-- ========== C. 号码 / 位次关系（基于当前全局 red，即本注的 6 个红球） ==========

-- PF.posOf(v) —— 号码在第几位
--   用途：查某个号码在本注 red 中的位置，用于「某号不在末位」这类位次条件。
--   参数：v = 红球号码 1..33
--   返回：位次 1..6；不在本注中返回 nil
--   示例：-- if PF.posOf(33) == 6 then return false end  最大号 33 落在第 6 位则拒绝
--         （不在本注中时为 nil，与数字比较恒 false，无需额外判空）
function PF.posOf(v)
    for i, x in ipairs(red) do if x == v then return i end end
    return nil
end

-- PF.adjacent(a, b) —— 两号码是否相邻
--   用途：判断两个数是否差 1（连号的最小单元）。
--   参数：a, b = 两个号码
--   返回：true / false
--   示例：-- if PF.adjacent(red[1], red[2]) then return false end  前两号相邻则拒绝
function PF.adjacent(a, b) return a - b == 1 or b - a == 1 end

-- PF.consecRuns() —— 连号段列表
--   用途：把本注的连号拆成一段段，每段给出「起始号、长度」。只返回长度≥2 的段（单个号不算连号）。
--   参数：无（读全局 red）
--   返回：{{起始号,段长},...}；如 red={11,12,13,20,21,30} 返回 {{11,3},{20,2}}
--   示例：-- if #PF.consecRuns() >= 2 then return false end  有两组及以上连号则拒绝
function PF.consecRuns()
    local out, run = {}, 1
    local function flush(i)
        if run >= 2 then out[#out + 1] = {red[i - run + 1], run} end
    end
    for i = 2, 6 do
        if red[i] - red[i - 1] == 1 then run = run + 1
        else flush(i - 1); run = 1 end
    end
    flush(6)
    return out
end

-- PF.gaps() —— 邻距数组
--   用途：返回相邻两号的差（第1→第2、第2→第3……共 5 个），等价 feat.step[2..6]，但索引从 1 开始更好用。
--   参数：无（读全局 red）
--   返回：5 个元素的数组 {red2-red1, red3-red2, ..., red6-red5}
--   示例：-- if PF.maxOf(PF.gaps()) > 15 then return false end  最大邻距超过 15 则拒绝
function PF.gaps()
    local out = {}
    for i = 2, 6 do out[i - 1] = red[i] - red[i - 1] end
    return out
end

-- PF.tailGroups() —— 同尾号分组
--   用途：把本注按个位数（尾）分组，看哪些号同尾、各有几个。
--   参数：无（读全局 red）
--   返回：hash 表 {[尾数]={该尾的号码...}}；如 red={11,12,21} 时 [1]={11,21}, [2]={12}
--   示例：-- local g = PF.tailGroups(); if g[0] and #g[0] >= 3 then return false end
--         （g[0] 的 0 是尾数值作键、非下标；组内号码数组仍 1-based。尾数 0 的号码 3 个以上则拒绝）
function PF.tailGroups()
    local out = {}
    for _, v in ipairs(red) do
        local t = v % 10
        if not out[t] then out[t] = {} end
        out[t][#out[t] + 1] = v
    end
    return out
end

-- PF.zoneOf(v) —— 号码属于哪个区
--   用途：判断号码落在 一区(1-11)/二区(12-22)/三区(23-33)。
--   参数：v = 红球号码
--   返回：1 / 2 / 3
--   示例：-- if PF.zoneOf(red[6]) ~= 3 then return false end  最大号必须在三区
function PF.zoneOf(v)
    if v <= 11 then return 1 elseif v <= 22 then return 2 else return 3 end
end

-- ========== D. 历史上下文 PFH（加载期预计算只读缓存，界面完全无法表达） ==========
--   数据来自脚本头部内嵌的 PF_SNAPSHOT（全量开奖历史，1-based，新→旧，随方案一起保存）；
--   引擎不再注入 PF_PREV / PF_HIST。PF_SNAPSHOT[1] = 最新已开期，[2..] 依次更旧。
--   此处一次性把遗漏、重号、邻号、历史特征值预计算成只读缓存，运行期只做轻量查询。
--   【性能提示】本组函数逐注调用是常数级开销（查预计算表 / 分层缓存），可放心放进 red_check；
--   不要为了同一条件自己写「遍历 PF_SNAPSHOT 比较」的循环——那是每注 O(期数)，慢得多。
--   PFH 缓存窗口 = 最近 101 期（与原引擎上下文一致，守住顶层加载预算）；
--   更早的历史仍在 PF_SNAPSHOT 中，手写规则可直接按 1-based 下标读取任意期。
--   缓存只依赖加载期历史、不依赖任何一注，符合「每注无状态谓词」；每线程各自加载各自缓存。
--   【重要】无历史数据时 PFH.exists()=false，所有查询返回安全默认值（不报错）；
--     但 notInRecent 此时恒为 true，用它做拦截必须先用 PFH.exists() 守卫，否则会误杀全部。
PFH = {}
do
    local snap = PF_SNAPSHOT or {}
    local seq = {}
    local lim = math.min(#snap, 101)
    for i = 1, lim do
        if snap[i] and snap[i].red then seq[#seq + 1] = snap[i].red end
    end
    PFH._ready = (#seq > 0)

    -- 遗漏：seq[1]=最新已开期，当期开出=0；样本内从未出现=#seq
    local omit = {}
    for v = 1, 33 do
        local found = false
        for k, r in ipairs(seq) do
            for _, x in ipairs(r) do
                if x == v then omit[v] = k - 1; found = true; break end
            end
            if found then break end
        end
        if not found then omit[v] = #seq end
    end
    PFH._omit = omit

    -- 历史特征值序列（新→旧）：只算整数特征（无需熵；log2 在 5.4 已移除）
    local primeSet = {[2]=true,[3]=true,[5]=true,[7]=true,[11]=true,[13]=true,
                      [17]=true,[19]=true,[23]=true,[29]=true,[31]=true}
    local series = {}
    for i, r in ipairs(seq) do
        local sum, odd, big, prime = 0, 0, 0, 0
        local z1, z2, z3, mn, mx = 0, 0, 0, 99, 0
        for _, v in ipairs(r) do
            sum = sum + v
            if v % 2 == 1 then odd = odd + 1 end
            if v > 16 then big = big + 1 end
            if primeSet[v] then prime = prime + 1 end
            if v <= 11 then z1 = z1 + 1 elseif v <= 22 then z2 = z2 + 1 else z3 = z3 + 1 end
            if v < mn then mn = v end
            if v > mx then mx = v end
        end
        series[i] = {sum=sum, sum_tail=sum % 10, span=mx - mn, odd=odd, big=big,
                     prime=prime, zone1=z1, zone2=z2, zone3=z3}
    end
    PFH._series = series
    local first = snap[1]
    PFH._prev = first and first.red or nil
    PFH._prevSum = 0
    if PFH._prev then for _, v in ipairs(PFH._prev) do PFH._prevSum = PFH._prevSum + v end end
    PFH._prevBlue = first and first.blue or 0
    -- 重号 / 邻号查询的加载期预计算集合（只读）：避免运行期每注 6x6 线性扫描。
    -- _prevSet = 上期号码集合；_prevAdj = 上期号码 ±1 的集合。
    PFH._prevSet, PFH._prevAdj = {}, {}
    if PFH._prev then
        for _, v in ipairs(PFH._prev) do
            PFH._prevSet[v] = true
            PFH._prevAdj[v - 1] = true
            PFH._prevAdj[v + 1] = true
        end
    end
    -- 历史值集合 / 频率的分层缓存：field -> 有效期数 -> 值 -> 结果，
    -- 取代原字符串拼接键，运行期固定 field/n/value 时 O(1) 命中。
    PFH._setCache, PFH._freqCache = {}, {}
end

-- PFH.exists() —— 是否有历史数据
--   用途：所有 PFH 查询前先判空；无历史时查询返回默认值，通常应先判断本函数再决定是否启用历史条件。
--   参数：无
--   返回：true = 有历史上下文；false = 无（脚本可在无历史时跳过历史规则）
--   示例：-- if PFH.exists() and PFH.repeatCount() <= 1 then return false end
function PFH.exists() return PFH._ready end

-- PFH.prevRed() / PFH.prevSum() / PFH.prevBlue() —— 上期开奖信息
--   用途：取上期的红球数组、和值、蓝球，用于「和值升降」「蓝球不重」等与上期比较的条件。
--   参数：无
--   返回：prevRed = 上期 6 红数组（无历史=nil）；prevSum/prevBlue = 数字（无历史=0）
--   示例：-- if PFH.exists() and feat.sum > PFH.prevSum() then return false end
--         （本期和值不得超过上期）
function PFH.prevRed() return PFH._prev end
function PFH.prevSum() return PFH._prevSum end
function PFH.prevBlue() return PFH._prevBlue end

-- PFH.omit(v) —— 某号当前遗漏期数
--   用途：查号码 v 距上次开出隔了多少期（上期开出=0；缓存窗口内从未出现=窗口期数，最多 101）。
--         界面无「遗漏」过滤能力，这是 Lua 独有条件。
--   参数：v = 红球号码 1..33
--   返回：遗漏期数（数字）；无历史返回 0
--   示例：-- if PFH.exists() and PFH.omit(red[1]) >= 10 then return false end
--         （最小号遗漏已达 10 期以上则拒绝）
function PFH.omit(v) return PFH._omit[v] or 0 end

-- PFH.hotSet(maxOmit) / PFH.coldSet(minOmit) —— 热号 / 冷号集合
--   用途：按遗漏把号码分成热号（遗漏≤5）与冷号（遗漏≥15）两组，返回号码数组，
--         可配合 PF.inSet 做「不含冷号」「至少几个热号」等条件。引擎未把冷热导出到 Lua，由本函数补齐。
--   参数：maxOmit = 热号遗漏上限（默认 5）；minOmit = 冷号遗漏下限（默认 15）
--   返回：号码数组；无历史返回空数组 {}
--   示例：-- if PFH.exists() and PF.any(red, function(v) return PF.inSet(v, PFH.coldSet()) end) then return false end
--         （本注含任一冷号则拒绝）
--   示例：-- if PFH.exists() and PF.any(red, function(v) return PF.inSet(v, PFH.hotSet()) end) then return false end
--         （本注含任一热号则拒绝）
function PFH.hotSet(maxOmit)
    local out = {}
    if not PFH._ready then return out end
    for v = 1, 33 do if PFH._omit[v] <= (maxOmit or 5) then out[#out + 1] = v end end
    return out
end
function PFH.coldSet(minOmit)
    local out = {}
    if not PFH._ready then return out end
    for v = 1, 33 do if PFH._omit[v] >= (minOmit or 15) then out[#out + 1] = v end end
    return out
end

-- PFH.hotCount() / PFH.coldCount() —— 本注中的热号 / 冷号个数
--   用途：直接统计本注 6 红里有几个热号/冷号（阈值同引擎：≤5 / ≥15），界面无此能力。
--   参数：无（读全局 red）
--   返回：个数；无历史返回 0
--   示例：-- if PFH.exists() and PFH.hotCount() >= 2 then return false end  热号超过 1 个则拒绝
function PFH.hotCount()
    if not PFH._ready then return 0 end
    local omit, n = PFH._omit, 0
    for i = 1, 6 do if omit[red[i]] <= 5 then n = n + 1 end end
    return n
end
function PFH.coldCount()
    if not PFH._ready then return 0 end
    local omit, n = PFH._omit, 0
    for i = 1, 6 do if omit[red[i]] >= 15 then n = n + 1 end end
    return n
end

-- PFH.repeatCount() / PFH.neighborCount() —— 与上期的重号数 / 邻号数
--   用途：重号=两期都开出的号码个数；邻号=与上期号码相差 ±1 的个数。
--         引擎未导出，界面也无此过滤，由本函数补齐。
--   参数：无（读全局 red 与加载期的上期数据）
--   返回：个数；无历史返回 0
--   示例：-- if PFH.exists() and PFH.repeatCount() <= 1 then return false end  与上期重号须≥2
--   示例：-- if PFH.exists() and PFH.neighborCount() <= 2 then return false end  邻号须≥3
function PFH.repeatCount()
    if not PFH._prev then return 0 end
    local set, n = PFH._prevSet, 0
    for i = 1, 6 do if set[red[i]] then n = n + 1 end end
    return n
end
function PFH.neighborCount()
    if not PFH._prev then return 0 end
    local adj, n = PFH._prevAdj, 0
    for i = 1, 6 do if adj[red[i]] then n = n + 1 end end
    return n
end

-- PFH.valueSet(field, n) —— 最近 n 期某特征的所有取值集合
--   用途：拿到最近 n 期某特征出现过的所有值（hash 表），用于「不与近期重复」的动态杀号。
--         field 可选：sum(和值) / sum_tail(和值尾) / span(跨度) / odd(奇数个数) /
--         big(大号数) / prime(质数数) / zone1,zone2,zone3(各区个数)
--   参数：field = 上述字段名之一（字符串）；n = 最近多少期（省略/超上限均按缓存窗口，最多 101 期）
--   返回：hash 表 {[值]=true,...}；无历史返回空表
--   示例：-- local recentSums = PFH.valueSet('sum', 20)  最近 20 期出现过的和值集合
function PFH.valueSet(field, n)
    local lim = math.min(n or #PFH._series, #PFH._series)
    local byField = PFH._setCache[field]
    if not byField then byField = {}; PFH._setCache[field] = byField end
    local hit = byField[lim]
    if hit then return hit end
    local out = {}
    for i = 1, lim do
        local v = PFH._series[i][field]
        if v ~= nil then out[v] = true end
    end
    byField[lim] = out
    return out
end

-- PFH.inRecent(field, n, value) / PFH.notInRecent(field, n, value) —— 当前值是否/不在近期历史集合中
--   用途：判断本注某特征值是否（不）在最近 n 期该特征出现过的值里。
--         「和值 20 期内出现过就不保留」这类界面完全做不到的动态条件，
--         写成 PFH.inRecent('sum', 20) → 出现过即拦截。
--   参数：field = 同 valueSet 的字段名；n = 期数；value = 要判断的值
--         —— 省略 value 时自动取 feat[field]（仅 sum/sum_tail/span/odd/big/prime 可省略）；
--            zone1/zone2/zone3 必须显式传第三参，如 feat.zone[1]
--   返回：true（在近期集合中）/ false；无历史时 inRecent=false、notInRecent=true。
--         注意：无历史时 notInRecent 恒为 true，直接拿它做 return false 会把全部注拒绝，
--         必须加 PFH.exists() 守卫。
--   示例：-- if PFH.exists() and PFH.inRecent('sum', 20) then return false end
--         （和值在最近 20 期出现过 → 拒绝，只保留「近 20 期未出现的和值」）
--   示例：-- if PFH.exists() and PFH.notInRecent('sum', 20) then return false end
--         （和值在最近 20 期从未出现 → 拒绝，只保留「近 20 期出现过的和值」）
--   示例：-- if PFH.exists() and PFH.inRecent('zone1', 20, feat.zone[1]) then return false end
function PFH.inRecent(field, n, value)
    local v = value
    if v == nil then v = (feat or {})[field] end
    if v == nil then return false end
    return PFH.valueSet(field, n)[v] == true
end
function PFH.notInRecent(field, n, value) return not PFH.inRecent(field, n, value) end

-- PFH.freq(field, value, n) —— 最近 n 期某值出现次数
--   用途：统计最近 n 期里，某特征的某个值出现了几次，用于「近期高频/低频值」条件。
--   参数：field = 同 valueSet 的字段名；value = 要统计的值；n = 期数（省略/超上限均按缓存窗口，最多 101 期）
--   返回：出现次数（数字）；无历史返回 0
--   示例：-- if PFH.exists() and PFH.freq('sum_tail', feat.sum_tail, 20) > 1 then return false end
--         （本注和值尾在最近 20 期出现超过 1 次则拒绝）
function PFH.freq(field, value, n)
    if value == nil then return 0 end
    local lim = math.min(n or #PFH._series, #PFH._series)
    local byField = PFH._freqCache[field]
    if not byField then byField = {}; PFH._freqCache[field] = byField end
    local byN = byField[lim]
    if not byN then byN = {}; byField[lim] = byN end
    local c = byN[value]
    if c == nil then
        c = 0
        for i = 1, lim do if PFH._series[i][field] == value then c = c + 1 end end
        byN[value] = c
    end
    return c
end
-- PF_EXT_END
-- ==================== 常用特征快捷值（每次终检刷新） ====================
PF.ac   = 0
PF.sum  = 0
PF.odd  = 0

-- ======================================================================
-- 冷热号过滤（遗漏型分桶，静态快照）
-- 定义（与程序内冷热过滤口径一致）：
--   遗漏 = 截至基准期 2026138，该号码连续未开出的期数
--        （当期开出 = 0；样本内从未出现 = 全部期数，按冷号处理）
--   热：遗漏 <= 5        温：遗漏 6 ~ 14        冷：遗漏 >= 15
-- 计数区间 = 最近 300 期开奖组合三桶计数的滚动统计
--        （2.5%/97.5% 分位外扩，组合通过率 >= 90%）；
-- 列表为基准期静态快照：历史数据更新后请重新生成。阈值与区间均可直接修改。
-- ======================================================================
local hot_balls  = {2, 4, 5, 7, 9, 10, 11, 12, 14, 16, 17, 18, 19, 21, 22, 24, 26, 27, 29, 30, 32, 33}
local warm_balls = {1, 3, 6, 13, 15, 20, 23, 25, 28, 31}
local cold_balls = {8}
local hot_set, warm_set, cold_set = {}, {}, {}
for _, v in ipairs(hot_balls)  do hot_set[v]  = true end
for _, v in ipairs(warm_balls) do warm_set[v] = true end
for _, v in ipairs(cold_balls) do cold_set[v] = true end
-- 冷热计数区间（可改：每桶放行个数上下限）
local hot_range  = { 2, 6 }
local warm_range = { 0, 3 }
local cold_range = { 0, 2 }

-- ======================================================================
-- red_check：近期特征杀号（动态生成部分）
-- ======================================================================
function red_check(red, feat)
    PF.red, PF.feat = red, feat   -- 同步当前组合到 PF 库
    -- 冷热计数预剪枝（必要条件先判，尽早拦截）
    -- 验证通过率 热 100.0% / 温 98.5% / 冷 100.0%（近 200 期 2025090~2026138 / 2026-12-01 滚动回测）
    local hcnt, ccnt = 0, 0
    for k = 1, 6 do
        local v = red[k]
        if hot_set[v] then hcnt = hcnt + 1
        elseif cold_set[v] then ccnt = ccnt + 1 end
    end
    local wcnt = 6 - hcnt - ccnt
    if hcnt < hot_range[1] or hcnt > hot_range[2] then return false end
    if wcnt < warm_range[1] or wcnt > warm_range[2] then return false end
    if ccnt < cold_range[1] or ccnt > cold_range[2] then return false end

    -- 杀上期跨度（基准期 2026138：span=25）
    -- 验证通过率 90.5%（近 200 期 2025090~2026138 / 2026-12-01 滚动回测）
    if feat.span == 25 then return false end

    -- 杀上期和值尾（和值尾=7）
    -- 验证通过率 89.0%（近 200 期 2025090~2026138 / 2026-12-01 滚动回测）
    if feat.sum_tail == 7 then return false end

    -- 区间比白名单（样本 150 期，截止 2026138；累计覆盖 96.0%）：
    -- 未列入的区间分布直接拦截（可整段注释/删除）
    -- 验证通过率 92.5%（近 200 期 2025090~2026138 / 2026-12-01 滚动回测）
    if PF.equ(feat.zone, {2, 2, 2}) or
       PF.equ(feat.zone, {3, 2, 1}) or
       PF.equ(feat.zone, {2, 1, 3}) or
       PF.equ(feat.zone, {3, 1, 2}) or
       PF.equ(feat.zone, {1, 3, 2}) or
       PF.equ(feat.zone, {2, 3, 1}) or
       PF.equ(feat.zone, {1, 2, 3}) or
       PF.equ(feat.zone, {1, 1, 4}) or
       PF.equ(feat.zone, {2, 4, 0}) or
       PF.equ(feat.zone, {1, 4, 1}) or
       PF.equ(feat.zone, {4, 2, 0}) or
       PF.equ(feat.zone, {0, 2, 4}) or
       PF.equ(feat.zone, {2, 0, 4}) or
       PF.equ(feat.zone, {4, 0, 2}) or
       PF.equ(feat.zone, {4, 1, 1}) then
        -- pass
    else
        return false
    end

    -- 过滤近 4 期奇偶分布（与任一期同序即拦截）
    -- 验证通过率 90.5%（近 200 期 2025090~2026138 / 2026-12-01 滚动回测）
    if PF.equ(feat.sodd, {0, 0, 1, 1, 0, 1}) or
       PF.equ(feat.sodd, {0, 1, 1, 0, 0, 1}) or
       PF.equ(feat.sodd, {1, 1, 0, 1, 0, 1}) or
       PF.equ(feat.sodd, {0, 0, 0, 0, 0, 0})
    then return false end

    -- 过滤近 20 期尾号组合（无序相同即拦截）
    -- 验证通过率 99.0%（近 200 期 2025090~2026138 / 2026-12-01 滚动回测）
    if PF.like(feat.tail, {2, 4, 9, 1, 4, 7}) or
       PF.like(feat.tail, {2, 7, 9, 2, 8, 9}) or
       PF.like(feat.tail, {9, 1, 2, 7, 0, 3}) or
       PF.like(feat.tail, {2, 0, 6, 2, 6, 0}) or
       PF.like(feat.tail, {4, 5, 0, 7, 1, 2}) or
       PF.like(feat.tail, {7, 0, 1, 4, 1, 6}) or
       PF.like(feat.tail, {5, 9, 3, 7, 8, 1}) or
       PF.like(feat.tail, {1, 0, 9, 6, 1, 3}) or
       PF.like(feat.tail, {1, 2, 6, 6, 0, 8}) or
       PF.like(feat.tail, {3, 9, 6, 0, 5, 0}) or
       PF.like(feat.tail, {5, 6, 0, 5, 7, 0}) or
       PF.like(feat.tail, {3, 4, 9, 5, 9, 2}) or
       PF.like(feat.tail, {9, 0, 3, 2, 9, 2}) or
       PF.like(feat.tail, {4, 6, 0, 5, 6, 7}) or
       PF.like(feat.tail, {3, 1, 7, 2, 3, 9}) or
       PF.like(feat.tail, {4, 5, 0, 1, 6, 0}) or
       PF.like(feat.tail, {1, 2, 4, 7, 9, 0}) or
       PF.like(feat.tail, {2, 7, 0, 4, 6, 0}) or
       PF.like(feat.tail, {3, 4, 6, 8, 0, 1}) or
       PF.like(feat.tail, {2, 2, 3, 5, 7, 0})
    then return false end

    -- 过滤近 20 期邻差步长（无序相同即拦截）
    -- 验证通过率 100.0%（近 200 期 2025090~2026138 / 2026-12-01 滚动回测）
    if PF.like(feat.step, {0, 12, 5, 2, 3, 3}) or
       PF.like(feat.step, {0, 5, 2, 3, 6, 11}) or
       PF.like(feat.step, {0, 2, 11, 5, 3, 3}) or
       PF.like(feat.step, {0, 8, 6, 6, 4, 4}) or
       PF.like(feat.step, {0, 1, 5, 7, 4, 11}) or
       PF.like(feat.step, {0, 3, 1, 3, 7, 5}) or
       PF.like(feat.step, {0, 4, 4, 4, 1, 3}) or
       PF.like(feat.step, {0, 9, 9, 7, 5, 2}) or
       PF.like(feat.step, {0, 1, 4, 10, 4, 8}) or
       PF.like(feat.step, {0, 6, 7, 4, 5, 5}) or
       PF.like(feat.step, {0, 1, 4, 15, 2, 3}) or
       PF.like(feat.step, {0, 1, 5, 6, 4, 3}) or
       PF.like(feat.step, {0, 1, 3, 9, 7, 3}) or
       PF.like(feat.step, {0, 2, 4, 5, 11, 1}) or
       PF.like(feat.step, {0, 8, 6, 5, 1, 6}) or
       PF.like(feat.step, {0, 1, 15, 1, 5, 4}) or
       PF.like(feat.step, {0, 1, 2, 13, 2, 11}) or
       PF.like(feat.step, {0, 5, 13, 4, 2, 4}) or
       PF.like(feat.step, {0, 1, 2, 2, 2, 11}) or
       PF.like(feat.step, {0, 10, 1, 2, 2, 3})
    then return false end

    -- 过滤近 20 期 012 路序列（与任一期同序即拦截）
    -- 验证通过率 99.0%（近 200 期 2025090~2026138 / 2026-12-01 滚动回测）
    if PF.equ(feat.s012, {2, 2, 1, 0, 0, 0}) or
       PF.equ(feat.s012, {2, 1, 0, 0, 0, 2}) or
       PF.equ(feat.s012, {0, 2, 1, 0, 0, 0}) or
       PF.equ(feat.s012, {2, 1, 1, 1, 2, 0}) or
       PF.equ(feat.s012, {1, 2, 1, 2, 0, 2}) or
       PF.equ(feat.s012, {1, 1, 2, 2, 0, 2}) or
       PF.equ(feat.s012, {2, 0, 1, 2, 0, 0}) or
       PF.equ(feat.s012, {1, 1, 1, 2, 1, 0}) or
       PF.equ(feat.s012, {1, 2, 0, 1, 2, 1}) or
       PF.equ(feat.s012, {0, 0, 1, 2, 1, 0}) or
       PF.equ(feat.s012, {2, 0, 1, 1, 0, 0}) or
       PF.equ(feat.s012, {1, 2, 1, 1, 2, 2}) or
       PF.equ(feat.s012, {0, 1, 1, 1, 2, 2}) or
       PF.equ(feat.s012, {1, 0, 1, 0, 2, 0}) or
       PF.equ(feat.s012, {0, 2, 2, 1, 2, 2}) or
       PF.equ(feat.s012, {1, 2, 2, 0, 2, 0}) or
       PF.equ(feat.s012, {1, 2, 1, 2, 1, 0}) or
       PF.equ(feat.s012, {2, 1, 2, 0, 2, 0}) or
       PF.equ(feat.s012, {1, 2, 1, 0, 2, 1}) or
       PF.equ(feat.s012, {0, 1, 2, 1, 0, 0})
    then return false end

    return true
end

-- ======================================================================
-- 引擎调用入口（自动适配，一般无需修改）
--   引擎每注把红球与特征填入 red / feat；下面两行让 PF 库共享同一份数据，
--   所以 red[1] 与 PF.red[1] 等价，两种写法任选（勿改成两份独立的表）。
-- ======================================================================
PF.red, PF.feat = {}, {}
red, feat = PF.red, PF.feat   -- 全局写法与 PF.red / PF.feat 指向同一张表

