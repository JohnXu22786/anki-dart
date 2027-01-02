# V13 B 执行清单

基线：`c4d1923ce513649ddee49f9f400804ffecde6d14`；上游 AnkiDroid 2.25.3 `d9bf072f814a0c37d30a694192593b31ff2df875`。这是现有 V13 的执行视图，不是新一轮审计。309 IMPLEMENTED 与 2 项新增 IMPLEMENTED 将逐项实测；123 PARTIAL 与 2 项新增 PARTIAL，以及 17 原始 MISSING 先复查是否已接通，再补齐并同样实测。基线 VERIFIED=0。下列方框仅代表行为关闭，不代表源码阅读。外部约束必须附原因/依赖/替代方案，不能以不适用消掉条目。

## 分组、依赖及预期 PR

P00 是本计划 PR。每组按下方逐 ID 形成独立 PR，预期命名 `v13-b/<Axx-xx>-<行为>`，既有实现只交实际测试、必要修复和证据。只将相互不可分的实现与对应测试放在同一 PR，避免积压；依赖指受影响路径，不阻止独立验证及预研。

|组|优先级|范围|领域|先决|关键验收|
|---|---|---|---|---|---|
|S01|P0|集合维护、撤销与抢救|A20|P00|先确认/取消及空间警告，再修复/撤销；抢救写新文件，不覆盖损坏原件，以坏库副本重复打开检查。|
|S02|P0|备份、恢复及用户配置|A21|P00|profile 隔离；取消、空间不足、恢复安全备份与失败回滚；重启比对 DB、媒体和调度。|
|S03|P0|包导入/导出及文本解析|A17 A18|S02|同集合往返 APKG/COLPKG；CSV/TSV 编码、重复记录、部分读失败，核对导入计数、无半写，打开导出产物。|
|S04|P0|媒体、回收站及数据一致性|A19 A24|S01 S02|媒体引用/恢复、删除后撤销；并发、异常、错误私密性、键盘和语义树，各平台验证文件/数据库。|
|S05|P1|笔记类型、字段、模板结构迁移|A13|S01 S02|先复制/重命名，再新增、重排、删除字段与排序字段；建立含两模板及调度历史的样本，检查序号、卡片 ID、撤销、重启。|
|S06|P1|牌组、配置、排程、筛选与 FSRS|A01 A02 A03 A04 A05 A06|S01|父子牌组、跨日、FSRS 开关、筛选重建、队列有/空、连续学习，比较 due、统计、revlog/undo；固定时间种子。|
|S07|P1|浏览搜索、批量修改、笔记与 IO|A10 A11 A12 A15|S05|精确核对搜索/列/选区和批量事务，笔记变化跨页、遮挡和撤销在保存及重开一致。|
|S08|P1|渲染、脚本、复习、输入和音频|A14 A07 A08 A09|S05 S06|在真实卡片正反面运行脚本并点击/评分一次；权限拒绝、取消、不支持呈现真实状态；音频/控制器按宿主验证。|
|S09|P2|统计与卡片信息|A16|S06 S07|有/无学习记录、过滤、时区切日、导航，图和实际集合相符。|
|S10|P1|设置、生命周期、提醒及系统入口|A22 A23|S02；通知可先做|核对全部 246 设置节点；授权/拒绝、后台/冷启动、稍后 5 分钟或 1 小时真实重投递；从界面保存重启复查。|
|S11|P2|反向审计与平台回归|所有领域|逐域并行，最终汇总|回查 626 上游及 16 Core 记录、资源菜单/intent/快捷键和实际回调。新增分配该领域未使用后缀，绝不改旧 ID；跨域依赖互链。|

## 验证、评审和合并

1. 每项链接到分表同 ID 的上游文件/符号、Dart 入口/目标/调用链、平台差异和已有测试。发给 Coding 的工单先解析实际路径；前端明确页面入口、布局、按钮/快捷键、焦点、空/加载/失败/成功、取消和往返、窄屏及宽屏，不将数据层可调用视为用户可用。
2. 建立隔离 profile：正常、小/空、损坏、大集合；所需样本保留文件哈希/ID、媒体、调度、历史数据，绝不使用用户集合。逐项运行分表指定用户路径，对后台 I/O 做真实写入与新进程或重新打开后的读回。非写入型验证选择、导航、副作用或权限，不杜撰持久化要求。数据库共享逻辑跑 Core 和 SQLite 对应路径；浏览器用真实浏览器和独立 IndexedDB profile。
3. 每项列 Android/iOS/Windows/macOS/Linux/Web 的实际结果、宿主/版本、运行命令、fixture、断言与证据地址。共享测试可复用，但不代表所有宿主；有系统插件、文件、通知、录音等宿主行为须实测或记明待测。平台未配好先用现有 CI 或继续独立项。Web 限制必须落实可行路径和代码注释、条件与未来接入方案。
4. Luna Medium 实现/测试 → Astra Medium 独立评审（列问题与证据）→ 有问题由 Luna High 返工重测 → 仍失败主 Agent 修复。主 Agent 复核用户路径、失败安全、六端边界。更新对等的领域分表、FEATURE_MATRIX、REMAINING_GAPS、PLATFORM_MATRIX、VERIFICATION；EXCLUSIONS 没有新增确认排除时不伪造改动。关闭项补证据/打勾后提交 PR。合并后由主 Agent 回读 main SHA，在 PR 和证据记录中回填合并 SHA、检查/产物和文档计数；单一平台通过不计整体 VERIFIED。
5. 逐域对照上游和运行证据识别只有后端实现、没有用户入口、假返回、条件分支失效、菜单缺项；新增唯一 ID 进入上述所有索引。未获许可不连接官方服务器；翻译、外部部署、新 CI 基础设施不在本期实施。规划或测试名不是完成证据。

## 逐项清单（基线快照加反查新增；状态以分表为准）

### S01 集合维护、撤销与抢救

- [ ] [A20-01](areas/A20.md) 从牌组页维护菜单启动数据库检查并确认操作 · PARTIAL · 双 SQLite 文件测试覆盖确认、取消及切换配置；损坏文件与原生 Core 修复验收仍待补齐
- [ ] [A20-02](areas/A20.md) 检查前按磁盘空间状态警告用户 · PARTIAL · 双 SQLite 文件测试覆盖容量警告和取消；Android 模拟器验证当前 Core 资料库的实际读取，Linux 实测同卷容量及独立 SQLite 文件锁保护。仍需其他原生平台、Android Dart SQLite、实体设备及实际低空间验收；Web 配额不等同于同卷容量
- [ ] [A20-03](areas/A20.md) 检查期间显示阶段及进度，完成后汇报 · IMPLEMENTED · 在大型集合上验证Core与SQLite进度阶段及完成时机
- [ ] [A20-04](areas/A20.md) 执行 SQLite 完整性、优化及卡片/笔记/历史扫描 · IMPLEMENTED · 分别用 Core 与 SQLite 集合构造损坏/正常样本并比对报告和持久结果
- [ ] [A20-05](areas/A20.md) 修复损坏项并呈现Core问题或SQLite修复计数 · PARTIAL · Linux 已验证 SQLite 新卡位置与复习间隔修复、重开和重复检查；其余 SQLite 修复类别、实际 Core 结果和其他平台仍待验证
- [ ] [A20-06](areas/A20.md) 检查失败或完整性异常时提示用户重试/采取修复步骤 · IMPLEMENTED · 注入完整性异常、通用后端错误，验证信息可理解且集合仍可重新打开
- [ ] [A20-07](areas/A20.md) 查找空卡并按笔记分组呈现可删除结果 · IMPLEMENTED · 有空/无空、跨模板及媒体引用场景验证分组与列表
- [ ] [A20-08](areas/A20.md) 空卡报告为空时给出无结果状态 · IMPLEMENTED · 分别验证空结果显示、笔记链接定位和返回后的报告刷新
- [ ] [A20-09](areas/A20.md) 删除报告中的空卡，并可选择保留无有效卡的笔记 · IMPLEMENTED · 在两个后端验证删除后卡片/笔记持久状态及错误恢复
- [ ] [A20-10](areas/A20.md) 删除空卡后提供撤销入口并在完成页报告删除数 · PARTIAL · SQLite 删除提示提供只绑定本次操作的撤销，隔离测试核对关闭重开后的数据；Core 仍只报告删除数；隔离测试证实标签与步号不足以绑定本次删除，待接入并验收能绑定本次删除的原生撤销；重做入口待明确
- [ ] [A20-11](areas/A20.md) 展示当前撤销可用状态和历史动作 · PARTIAL · 明确两端差异并验证各类操作反馈时机、禁用状态和动作可达性 Merged [#617](https://github.com/JohnXu22786/anki-dart/pull/617): the SQLite maintenance menu displays the current Undo/Redo heads without invoking them. 当时 Core 状态、明确空态/不可用及可操作历史尚未接入；以下仅更新局部实际验收。 普通维护菜单只读显示当前 SQLite 撤销/重做头及真实 Core GetUndoStatus 非空原文标签（非上下文缓存），明确加载中、成功空栈与不可用；无可操作的历史按钮，现有上下文 SnackBar 动作不变。SQLite 保留同步实时归属检查及本地化标签。Core 捕获实际 profile/后端/生命周期/advisory epoch/就绪状态及集合路径，排队前、独占回调路径等待后、实际 RPC 及回执后、显示前核对当前归属和菜单请求；过期 A→B→A、同 profile 重开、关闭弹窗、旧 compact owner 及失效结果拒绝使用。关闭菜单时历史状态订阅遇到生命周期变化只失效旧视图，不额外发 DeckTree/GetUndoStatus 或更新上下文缓存；真实新菜单同可见 profile 获得当前实际 owner 的只读快照，一次 GetUndoStatus，不信任旧集合凭据。新 profile/repository 等待成功的实际牌组加载再显示；保留全宽弹窗绑定新可见 profile 与紧凑弹窗过期拒绝，非交互语义。 [#697](https://github.com/JohnXu22786/anki-dart/pull/697) [正式 CI 52792652150](https://github.com/JohnXu22786/anki-dart/actions/runs/52792652150) App 163409623902 与 [同头 push 52792640776](https://github.com/JohnXu22786/anki-dart/actions/runs/52792640776) App 163409586903：analyzer clean，各 1560 通过/2 跳过。实际 Native Core 三个具名用例通过：真实创建/改名、原有撤销/重做及实际名称、非空头/成功空栈/注入 GetUndoStatus 失败区别；真实路径等待、排队旧 owner、持有回执、同 profile 重开与 A/B 隔离；12 表 live/cold 及媒体字节/mtime 不变；实际维护弹窗字面 label、无菜单时真实 owner 生命周期历史订阅 0 额外 RPC、重新打开仅 1 GetUndoStatus、原上下文缓存不变。两个 wire 补充用例通过（全宽/紧凑、loading/empty/unavailable、实际 owner 切换、关闭后迟到拒绝、无菜单 epoch 变化 0 RPC）；原真实 SQLite 具名用例及同 owner 直接改名后的实时状态、原上下文撤销/重做及冷开通过。两轮 App 均通过先前失败的 Native A20 弹窗、Native A01 搜索及三项 COLPKG 真路径，四种 COLPKG 组合均通过。正式 Web 163409623230 三引擎 A01/A19 具名标记及生命周期、SQLite 基线通过，不等于 Web 撤销菜单此功能验收。正式 Linux/Windows/macOS 各原生 Core 14 及一般验收 10；8 个 package 通过。合并前正式 13 成功/1 失败/1 运行中（Android APK 已构建安装、一般验收加载时 VM service 消失，0 项一般验收运行；iOS 运行中）；同头 push 12 成功/1 失败/2 排队（Android 模拟器一般验收 10 实际通过；Web 旧 A01 restored parent 断言失败；iOS/macOS 排队）。未宣称任一整轮 15/15、Apple 或 Android 实体设备此功能实测。 仍为 PARTIAL：只证明当前撤销/重做头的只读显示和明确空态/不可用，不授予具体历史操作的身份或原子 mutation lease，不新增通用 Undo/Redo 或历史动作；已准入 RPC 后的操作绑定并非此功能。可操作历史、各类操作反馈时机和动作可达性全量验收、三个新状态的译文（窄英语回退）及各平台实际用户路径仍待完成；Web/宿主/模拟器一般基线不可替代此功能逐项实测。
- [ ] [A20-12](areas/A20.md) 撤销/重做最近集合操作 · IMPLEMENTED · 验证具体操作的数据往返和Snackbar期限内外的动作可达性
- [ ] [A20-13](areas/A20.md) 浏览器笔记修改及集合操作的撤销/重做 · IMPLEMENTED · 逐一验证浏览器编辑触发的菜单可用性、撤销重做及切换集合时状态失效
- [ ] [A20-14](areas/A20.md) 复习回答和复习后操作使用集合历史回退并刷新队列 · IMPLEMENTED · 验证复习队列结束、撤销后卡片恢复、再次回答及重做后队列位置
- [ ] [A20-15](areas/A20.md) 防止过期空卡报告删除新的/已变化卡片 · IMPLEMENTED · 在报告加载后增删卡再确认删除，验证两路径均拒绝过期报告且无部分删除
- [ ] [A20-16](areas/A20.md) 本地空卡删除事务 · IMPLEMENTED · 注入中途失败并核对笔记和卡片均未部分写入
- [ ] [A20-17](areas/A20.md) 本地修复提交与失败回滚 · IMPLEMENTED · 补齐Core与SQLite真实集合的UI到持久层验收，确认未连接provider及模拟实现不误报生产支持 固定 Core e64c6b1a 的 dbcheck.rs、fix_ivl.sql、revlog/fix_props.sql 源码语义对照（非本次 Core runtime）。新增真实 Native SQLite 3.54.1 / sqlite3.dart 3.9.1 `database_check_physical_receipt_actual_test.dart` 6/6：独立 A/B 实体 schema18 文件与实际目录媒体、stock Basic/自定义类型、合法笔记卡片与复习记录、全12业务表及 schema/stat1、storage class/HEX/相邻 REAL 位、冷读 quick_check。健康零修复保原实际 Undo/Redo 两头；正常仅修指定 card ivl/mod/usn、revlog ivl、col.scm，准确计数、实际第二次冷重开零修复；后段真实 revlog SQL trigger 在早期 card 更新后 ABORT，原错误/整事务回滚/原历史真实回放，移除仅测试 trigger 后重新成功；真实早期更新后取消，rollback flush 的原 raw/history 先于排队实际 Undo，保原数据与媒体。区分 optimize 阶段 ack 失败（尚未进入修复事务）与实际 COMMIT 后单次 driver flush ack 注入：后者实际 generic StateError 原对象重抛，但 SQL 已提交、旧 Undo/Redo 失效，独立冷读仍为修复后数据，显式重新检查零修复且新操作可回放；不能把该异常当回滚，不宣称磁盘或真实 Web flush 故障。两独立数据库的 raw12/schema/stat1、独立冷读及两侧媒体字节和 mtime 均严格验证。原唯一多余 import 的严格 analyzer 红已单行消歧，非产品红；真实离线 Dart 3.13.7 严格格式120/0、fatal analyzer clean、6/6 定向（日志 SHA256 ca68025c117c46cecc4094d933f473e344571440600eb403435f442232cc2468）、adapter 全704/704（107.915 s，SHA256 442ea0d64467624b7cf5107fc58e5decf26072db32a9887a3535b0e16e9dba71）、16续验步骤 exit0、实际 native exe/Web JS 编译、3个JS/Node、987有界及来源校验。仅为真实 SQLite 持久层 scoped 实证；未验证实际 UI Retry 是错或已修复，未验真 Core 与 SQLite UI 到持久层全链及未连接 provider/模拟实现不误报，真实平台端仍待，原 IMPLEMENTED 不勾选；最终普通仓库检查以实际结果为准。
- [ ] [A20-18](areas/A20.md) 无法通过完整性检查时抢救损坏集合 · MISSING · 仅用损坏副本验证抢救、保留原文件和失败时的恢复提示

### S02 备份、恢复及用户配置

- [ ] [A21-01](areas/A21.md) 查看备份历史并读取快照列表 · IMPLEMENTED · 分别在Android和浏览器检查列表、空态、损坏条目和跨重启持久性
- [ ] [A21-02](areas/A21.md) 用户手动创建即时备份 · IMPLEMENTED · 在目标平台创建后检查文件、时间戳和恢复可读性
- [ ] [A21-03](areas/A21.md) 打开集合时自动备份并受最小间隔控制 · IMPLEMENTED · 实测新旧集合打开、间隔未到及磁盘满时行为
- [ ] [A21-04](areas/A21.md) 自动备份保留预览与清理候选筛选 · IMPLEMENTED · 验证自动/手动/旧格式备份保护以及最新自动备份保护规则，并核对清理后的目录
- [ ] [A21-05](areas/A21.md) 恢复选中历史备份并确认覆盖当前集合 · IMPLEMENTED · 在有未保存修改时确认替换提示、恢复后重载数据库和媒体
- [ ] [A21-06](areas/A21.md) 导出便携式 `.ankibackup`，包含媒体 · PARTIAL · 下载后在另一profile导入，核对数据库和媒体完整性与取消路径
- [ ] [A21-07](areas/A21.md) 导入便携备份或完整集合包并恢复 · IMPLEMENTED · 跨平台实测边界文件、格式错误、配额不足、取消确认及恢复前后数据；确认媒体包限制一致
- [ ] [A21-08](areas/A21.md) 下载保留调度与历史的 `.colpkg` · IMPLEMENTED · 检查下载文件可由目标平台导入并保留调度/复习记录
- [ ] [A21-09](areas/A21.md) 桥接外部备份并处理版本确认 · IMPLEMENTED · 验证兼容版本、取消和导入失败时旧集合不变
- [ ] [A21-10](areas/A21.md) Web恢复前备份当前代并在打开失败时回滚 · IMPLEMENTED · 在浏览器注入打开失败、事务中断和刷新，确认旧代仍可恢复
- [ ] [A21-11](areas/A21.md) 配置文件首次初始化、默认配置及完成引导标记 · IMPLEMENTED · 清除应用数据后逐平台验证默认profile、引导完成标记和重启恢复
- [ ] [A21-12](areas/A21.md) 创建和重命名配置文件并持久化活动项 · IMPLEMENTED · 新建多个profile后重启，验证名称、集合和媒体互相隔离
- [ ] [A21-13](areas/A21.md) 切换活动配置前执行安全检查并持久化选择 · IMPLEMENTED · 验证学习/写入中阻止切换、成功切换后集合内容和活动profile标记一致
- [ ] [A21-14](areas/A21.md) 持久化配置文件元数据并读取旧版记录 · IMPLEMENTED · 用旧版真实状态样本启动和回写，确认记录转换、崩溃恢复与数据不丢失
- [ ] [A21-15](areas/A21.md) 恢复失败回退与普通启动的边界 · PARTIAL · 普通 Web 启动遇到已缺失的明确活动代时显示恢复提示和重试，不回退至空默认库；恢复试用路径不变。尚未验证已存在但损坏的活动代恢复、外部并发清除、其他平台的恢复或全部升级路径
- [ ] [A21-16](areas/A21.md) 处理迁移/恢复中途失败，避免半写状态冒充成功 · PARTIAL · 仍需验证关闭浏览器后重开、旧存储升级、其他故障点和原生后端；页面刷新不等于进程或设备重启
- [ ] [A21-17](areas/A21.md) 旧版 Dart 集合交由 Core 前保留副本 · IMPLEMENTED · 旧库带 WAL、已有残缺副本和空间不足时检查原文件及可恢复性
- [x] [A21-18](areas/A21.md) 旧集合结构升级 · VERIFIED · 覆盖各受支持版本，核对字段、调度、标签及失败回滚；固定 Core `e64c6b1a` 迁移语义独立数据 oracle；真实本地 SQLite 26/26（六版本×双 mode、6故障回滚、8非法版本拒绝/修复）、完整 adapter694/694、Schema16/16、严格格式/分析、native/JS/Node smoke 与来源校验通过。物理 schema、字段/调度/标签/媒体及独立冷重开详见对应分表；非实际 Core runtime 差分或全宿主专项验证，最终仓库门以本 PR 实际检查为准。

### S03 包导入/导出及文本解析

- [ ] [A17-01](areas/A17.md) 从文件选择器选择 APKG 并开始导入 · IMPLEMENTED · 在Android、Web各选真实APKG并确认进度、结果和重载后集合内容
- [ ] [A17-02](areas/A17.md) 识别扩展名并拒绝不支持文件 · IMPLEMENTED · 验证大小写扩展名、无扩展名和错后缀文件的用户提示
- [ ] [A17-03](areas/A17.md) APKG调度/复习历史导入前征求用户同意 · PARTIAL · 各宿主以含调度的包实测同意/拒绝两条路径；确认拒绝不写入且调度确实按选择保留
- [ ] [A17-04](areas/A17.md) Core APKG 导入并汇总新增、更新数量 · IMPLEMENTED · 用含新增、重复及更新笔记的APKG对照Core日志和页面汇总
- [ ] [A17-05](areas/A17.md) APKG牌组冲突、类型不兼容、文件/条目和数量上限失败 · PARTIAL · 分别验证容器版本、数据库版本、重复 GUID 与文件冲突；新增受限 Legacy2 schema 11 主库只读投影：仅无媒体、无HTML标记/LaTeX/声音引用的纯文本、无调度历史、英文 stock Basic 普通单牌组（可含独立 Default 壳）、空的目标普通牌组、目标库全新 GUID；不导入 compatibility dummy，schema 18 原路径保留。真实 Dart/SQLite 验证使用独立只读回调打开实际解码主库，未扩张原生驱动能力或实测应用导入入口；固定 Core e64c6b1a 源码派生样本不等于真实 Core 导入。 `apkg_import_legacy_primary_actual_test.dart` 旧主线本地真实 37/37、adapter 全 735/735；正式 #728 合并后的主线 e8ed0f28 重新隔离实跑 37/37、adapter 全 741/741，strict format 与 analyzer、Native/JS 编译和原有 Node/987/provenance 通过；真实容器/版本、空和非空非法条目、类型/字段/模板/触发器及数量边界、全库 GUID 冲突、归一化形成媒体引用（NFC 开关）、目的牌组与配置/模板并发变更、旧集合关闭、真实第二条 SQL 写入失败整事务回滚、提交后 flush 失败保留已提交结果且不重放，源包/目标拒绝时原件、媒体、历史和独立冷读核对。 仍待真实 Core/Android 与其他宿主实际导入、系统选择器、实际 Web 只读及媒体能力/原子文件冲突、含调度/复杂类型/多源牌组/一般 Legacy2 的完整兼容；本轮不关闭原 criterion。
- [ ] [A17-06](areas/A17.md) APKG输入体积限制与安全检查 · IMPLEMENTED · 在边界尺寸及恶意压缩包样本验证限制、清理暂存文件和错误提示
- [ ] [A17-07](areas/A17.md) 恢复COLPKG前明确说明替换整个集合并要求同意 · IMPLEMENTED · 在Core宿主验证取消无副作用、确认后全量替换；Web显示恢复不可用说明
- [ ] [A17-08](areas/A17.md) 导入COLPKG关闭集合、导入包与媒体并重新打开 · PARTIAL · 已实测取消与坏包拒绝；成功导入后若首次重开失败，可从牌组页重新打开而无需再次选包或导入，支持重试和同资料库页面重进；切换资料库后不会提供旧重开操作。成功替换见 [A17-09](areas/A17.md)；实际原生重开故障、导入写入中断与完整媒体目录一致性仍待验证
- [ ] [A17-09](areas/A17.md) COLPKG内调度、复习历史、配置与媒体恢复 · PARTIAL · 已验证含媒体的 Core 导出包通过实际牌组页替换、独立重开与所选状态恢复；其余字段、配置、媒体与平台边界见 [VERIFICATION](VERIFICATION.md)
- [ ] [A17-10](areas/A17.md) 选择导出格式、范围和格式相关选项 · IMPLEMENTED · 对照格式、全牌组/单牌组范围和每种选项的可见性及默认值实测
- [ ] [A17-11](areas/A17.md) APKG导出牌组并选择调度、牌组配置、媒体及旧格式 · IMPLEMENTED · 导出各选项组合，重新导入并核实调度/配置/媒体及旧格式兼容
- [ ] [A17-12](areas/A17.md) APKG导出按牌组范围限制内容 · IMPLEMENTED · 导出父牌组、子牌组和全体牌组，检查实际包内牌组边界是否与AnkiDroid一致
- [ ] [A17-13](areas/A17.md) 导出COLPKG并配置是否含媒体及旧格式 · PARTIAL · Linux CI 已通过四组合恢复和导出后源集合可写验证；其余平台同组合待验收，系统交付另见 A17-14
- [ ] [A17-14](areas/A17.md) 文件导出交付和取消 · PARTIAL · 各目标平台验证取消、权限拒绝、同名文件和下载落盘；失败时应保留活动集合并显示可恢复错误 Deferred: pending export ownership and safe recovery are not ready. Resume when an integrated candidate can verify profile switches, exact dialog ownership, and Save/Cancel without losing an export.
- [ ] [A17-15](areas/A17.md) 导入导出异常后恢复集合服务并刷新页面状态 · IMPLEMENTED · 注入导入/导出失败与重开失败，核实页面状态、undo缓存及用户提示
- [ ] [A17-16](areas/A17.md) Web 从备份历史下载或恢复 COLPKG · IMPLEMENTED · 验证取消、超限、配额不足及恢复后的媒体和历史
- [ ] [A18-01](areas/A18.md) 从牌组页选择 CSV、TSV、TXT 并进入导入 · IMPLEMENTED · 在 Android、Web 实际选择三种扩展名并确认入口和字节流
- [ ] [A18-02](areas/A18.md) 推断分隔符、解析记录及引号转义 · IMPLEMENTED · 对逗号/制表符、引号转义、嵌入换行跨后端比较
- [ ] [A18-03](areas/A18.md) 指令或用户选项指定 delimiter · IMPLEMENTED · 验证逗号、TAB、分号、竖线、冒号、空格及无效指令反馈
- [ ] [A18-04](areas/A18.md) 限制本地文件大小、行数和列数并提示解析错误 · IMPLEMENTED · 验收边界及超限错误可读性；补Core与本地错误差异记录
- [ ] [A18-05](areas/A18.md) 预览列并把列映射到所选笔记类型字段 · IMPLEMENTED · 用实际集合验证重排、跳过字段、空列及提交结果
- [ ] [A18-06](areas/A18.md) 通过文件指令映射 deck、notetype、tags、guid 等特殊列 · IMPLEMENTED · 逐项对照锁定Core支持指令；实际导入验证各指令列
- [ ] [A18-07](areas/A18.md) 为行指定牌组并检查不可用/冲突目标 · PARTIAL · [#619](https://github.com/JohnXu22786/anki-dart/pull/619) 本地预览和独占事务均校验逐行目标；双牌组重开和陈旧目标不写入已实测。Core 的 CSV 解析规则仍独立；未验证所有宿主、原因反馈细分或 Core 的目标冲突行为。
- [ ] [A18-08](areas/A18.md) 指定导入目标牌组与默认笔记类型 · IMPLEMENTED · 实际选择不同目标牌组和类型后检查新增笔记归属
- [ ] [A18-09](areas/A18.md) 按行notetype列解析异构类型笔记 · PARTIAL · Web 已实测异构类型持久化与非法末行拒绝，本地真实 SQLite 已实测旧资料库确认不写入。仍待实测超出 Web 安全整数范围的真实导入、其他宿主及 Core 差异；本地整批拒绝与 Core 可跳过不等同
- [ ] [A18-10](areas/A18.md) 对重复笔记按更新、保留或复制策略处理 · PARTIAL · 对GUID匹配、无GUID及三策略逐个做实际数据库验证 固定 Core `e64c6b1a` `rslib/src/import_export/text/import.rs` 及 `notes_types_checksums_decks.sql` 源码对照（非 Core runtime 差分）。实际本地 CSV parser→metadata/batch→公开 SQLite `importNotesAtomically`：显式 GUID 全库二进制精确判定，唯一同类型及允许原牌组时 UPDATE 更新映射字段、PRESERVE/DUPLICATE 保留，未见显式 GUID 三策略均添加且保来源 GUID；无 GUID 按完整首字段比较及 scope 处理，DUPLICATE 才分配独立新身份。筛选卡按 odid 非零否则 did 判定原牌组，更新不动既有卡片/复习历史；多目标/跨类型或选定原牌组范围外一律安全拒绝，不等同 Core 可能多目标更新或跨范围匹配。源显式 GUID 预留、同批实际索引、调用方确认集合冻结及真实事务回滚，私有 APKG 路径不变。 旧真实首测38项19通过/19失败（日志 SHA256 `03ad99192d024567a0657348c4e3be27da908429afca99e02896612edb6b1c84`）：显式 GUID DUPLICATE 错误复制或丢原身份、全局歧义/跨类型与牌组及同批越界未拒、筛选原牌组错加。修复后实际原生 SQLite 3.54.1（sqlite3.dart 3.9.1 官方资产）/Dart 3.13.7，`csv_duplicate_physical_actual_test.dart` 53/53（日志 SHA256 `7962e0ee10138757160ec6762bc17d9a278fed47c791c584f21a6653ba16cb0e`），两独立磁盘集合 A/B 的真实 UTF-8 CSV 字节、独立 schema/raw12 与存储类型/HEX/REAL 位、实际新 note11/card18 字段和顺序、新旧 GUID/ID、卡片/revlog/graves、原字段/标签、媒体 bytes/mtime、真正冷重开/quick_check。具名覆盖两种身份 × 三策略、同批重复/大小写/混合空列、全局冲突拒绝、原牌组及混合兄弟卡、实际晚触发器回滚、并发等待及变更确认集合、提交后回执失败不重放；真实新物理用例逐条核对源 CSV 字节不变。三组32行各实际 trace 唯一全库 GUID 批量键查询，EXPLAIN 均一次 `SCAN n` 和 `SEARCH g USING PRIMARY KEY (guid=?)` 及 `USE TEMP B-TREE FOR GROUP BY`，未增持久索引；实际同名他有 TEMP 拒绝与 sentinel 不变、成功/拒绝无自有 TEMP 残留。旧 `add_note_operation_test.dart` 两处矛盾契约狭义纠正并加强断言，33/33；完整 adapter794/794（349.319 s，日志 SHA256 `df9ae2dcd62cb4e6b8279aea62f4aa58fe35329bed96f77d6ddd682a38076fbe`），原 #729 APKG 37具名同集保留；20 本地步骤 exit0，包括严格格式123/0、fatal analyze、65 原锁 archive/4540 实际 payload/73 解析路径、原564叶与锁不变、同次独立无外网 namespace/真实 JIT native asset、原生 exe/Web JS 编译、3 个 JS/Node 与额外本地 regex Node861+126（987）及来源校验。 真实随机正常分配互斥已验，未构造随机或校验和碰撞；无现成的异文本同校验和物理 fixture，保留残余。尚待同一真实 Core runtime 对照、真实 Flutter 三策略/匹配范围及系统选文件、各宿主/Web 持久化和完整 preserved/错误反馈（A18-12 原状态与验收不变）；非本项实际 UI/Core/实体设备通过。最终仓库门以本 PR 实际检查为准；保留 PARTIAL。
- [ ] [A18-11](areas/A18.md) 保留HTML或将字段按纯文本导入 · IMPLEMENTED · 导入带标签内容，核对源字段、预览及卡片渲染
- [ ] [A18-12](areas/A18.md) 取消预览或提交导入，显示进度、完成和失败结果 · IMPLEMENTED · 集成验证取消无写入、失败回滚、进度和失败后可重试
- [ ] [A18-13](areas/A18.md) 导出笔记为分隔文本 · IMPLEMENTED · 同一集合对照两后端字段、转义、HTML及牌组范围
- [ ] [A18-14](areas/A18.md) 导出卡片文本 · IMPLEMENTED · 从实际牌组导出卡片并核对列、排序和限量
- [ ] [A18-15](areas/A18.md) 生成分隔文本并正确转义分隔符、引号和换行 · IMPLEMENTED · 用含逗号、引号、多行字段样本验证导出后再导入无损
- [ ] [A18-16](areas/A18.md) 选择保存或分享导出文件 · IMPLEMENTED · 真机验证文件名、取消保存、下载和分享目标
- [ ] [A18-17](areas/A18.md) 导入及导出文本编码、BOM与非UTF-8内容 · PARTIAL · 验证UTF-8、BOM、非UTF-8样本并记录各路径接受范围；[#665](https://github.com/JohnXu22786/anki-dart/pull/665) 本地严格 UTF-8、单个文件起始 BOM、字段内 U+FEFF 与精确文本往返已实测，明确拒绝非 UTF-8、重复起始 BOM、NUL 和 malformed UTF-8；仍需实际 Core 导入解码接受范围、Web 同一编码矩阵、目标设备系统选文件及 Apple 验收。其他直接 SQL 文本读取路径未据此验证。
- [ ] [A18-18](areas/A18.md) 文本导出中的媒体引用 · IMPLEMENTED · 同笔记分别以 HTML 和纯文本导出，核对图片及音频引用

### S04 媒体、回收站及数据一致性

- [ ] [A19-01](areas/A19.md) 打开媒体检查并取得缺失、未使用数量及 Core 报告 · IMPLEMENTED · 对照真实集合验证Core返回字段、空报告及大报告渲染
- [ ] [A19-02](areas/A19.md) 重试检查及展示加载、失败/不可用状态 · IMPLEMENTED · 实机核对重试、集合关闭时不可用提示及异常后恢复
- [ ] [A19-03](areas/A19.md) 标记含缺失媒体的笔记 · IMPLEMENTED · 验证标签已存在、笔记在扫描后改变时不会错误标记，并核对撤销行为
- [ ] [A19-04](areas/A19.md) 展示缺失文件和空结果 · IMPLEMENTED · 用缺失/齐全媒体样例核对文件名与计数，并验证HTML报告内容
- [ ] [A19-05](areas/A19.md) 展示未使用文件并选择要移入回收站的文件 · IMPLEMENTED · 对照Core结果与本地边界样例，确认动态引用时本地选择禁用
- [ ] [A19-06](areas/A19.md) 从模板字段展开常见媒体引用 · PARTIAL · 已验证受支持条件的仅报告路径；继续覆盖动态/未知模板及平台行为，不放宽清理保护。
- [ ] [A19-07](areas/A19.md) 从笔记、模板、CSS收集静态引用并阻止不确定结果的删除 · PARTIAL · 用脚本、条件模板、HTML属性和CSS URL真实样例确认不确定项完整，保留“未知不可删”限制
- [ ] [A19-08](areas/A19.md) 确认后将全部未使用文件放入可恢复回收站 · IMPLEMENTED · 验证确认取消无副作用、引用变化拒绝操作、成功后重检和文件仍可恢复
- [ ] [A19-09](areas/A19.md) 本地移动前检查快照稳定性与安全条件 · IMPLEMENTED · 并发改笔记/换profile/媒体版本后验证失败被拒且不会移动被引用文件
- [ ] [A19-10](areas/A19.md) 查看回收站、恢复其中媒体并处理同名冲突 · IMPLEMENTED · 验证部分冲突恢复、跳过项仍在trash以及成功后报告刷新
- [ ] [A19-11](areas/A19.md) 检视回收站文件后确认永久清空 · IMPLEMENTED · 验证取消、成功、失败和失败后剩余文件明细；确认不可逆操作提示
- [ ] [A19-12](areas/A19.md) 将缺失媒体笔记标记动作反馈给用户 · IMPLEMENTED · 注入标签API错误和空缺失列表，确认按钮状态、错误反馈及重试
- [ ] [A19-13](areas/A19.md) 安全校验编辑器媒体文件名并插入图片引用 · IMPLEMENTED · 核实AnkiDroid对应上传实现与路径拒绝行为；验证路径穿越、无效名和写入失败清理
- [ ] [A19-14](areas/A19.md) 读取Core媒体文件并安全处理平台文件句柄 · PARTIAL · Linux Flutter 测试覆盖 worker 退出、缺失/取消和真实文件读取。仍需验证 Windows 等其他宿主的原生读取与结束、实际 Core 卡片媒体入口及仍未解决的底层 I/O 停滞；Web 不支持 Core 文件读取。
- [ ] [A19-15](areas/A19.md) 在编辑器中暂存新媒体并在操作结束清理临时文件 · PARTIAL · Web 非 Core 普通图片专项已实测；原生 Core/遮挡图以及发布后笔记未提交的孤立媒体回收仍未完成。
- [ ] [A19-16](areas/A19.md) 创建/恢复媒体备份及导出含媒体集合包 · PARTIAL · 按平台分别创建、列出并恢复no-media与含媒体备份，证明媒体是否随包恢复、覆盖行为和失败后的集合状态
- [ ] [A19-17](areas/A19.md) 检查时修复非法文件名及引用 · PARTIAL · 使用非法名与重名样本，确认修复后笔记引用有效且无覆盖
- [ ] [A24-01](areas/A24.md) 复习会话加载/自动推进失败时保存错误并允许恢复 · IMPLEMENTED · 以失败后端模拟加载/推进错误，核验用户反馈、重试与卡片位置
- [ ] [A24-02](areas/A24.md) 答题提交前失败可重试，提交后失败不重复评分 · IMPLEMENTED · 分别注入提交前失败、提交后 flush 失败和取下一张失败，核验前者可重新评分，后两者只恢复写出或读取，最终只记一次评分
- [ ] [A24-03](areas/A24.md) 快速重复答题不产生重复提交或队列/统计偏差 · PARTIAL · 已覆盖真实 Core 的普通卡评分响应丢失后界面重试；还需验证其他 Core 情形、Web、设备输入与统计页。现有用例不证明内部定时回调进入特定分支。
- [ ] [A24-04](areas/A24.md) 离开复习会话时释放焦点、滚动、音频和视频资源 · IMPLEMENTED · 循环进入退出及播放中离页，检查订阅、播放器和焦点资源无残留
- [ ] [A24-05](areas/A24.md) 复习计时器提供本地化屏幕阅读器语义且不抢焦点 · IMPLEMENTED · TalkBack/VoiceOver验收计时内容、更新频率及焦点保持
- [ ] [A24-06](areas/A24.md) 复习键盘焦点可达且快捷键不会重复触发 · IMPLEMENTED · 键盘操作显示答案、评分、撤销及离页，核验焦点指示和动作次数
- [ ] [A24-07](areas/A24.md) 卡片浏览退出时清理搜索、焦点及滚动控制器 · IMPLEMENTED · 重复打开/退出浏览器并检查控制器、监听器及查询状态生命周期
- [ ] [A24-08](areas/A24.md) 卡片浏览失败展示可理解反馈并允许恢复 · PARTIAL · 对查询、编辑、删除及关闭集合失败逐路径注入错误，检查提示、重试和数据状态
- [ ] [A24-09](areas/A24.md) 大型卡片集合的列表加载和滚动开销可控 · PARTIAL · 固定大集合记录首屏时间、滚动帧时、内存、查询次数；按证据确认批量取行或分页需求
- [ ] [A24-10](areas/A24.md) 浏览器编辑/删除及批量动作保持卡片与笔记一致 · PARTIAL · 故障注入批量更新/删除，核验卡片、笔记、模板及撤销后全部一致
- [ ] [A24-11](areas/A24.md) 牌组列表刷新与增删改计数一致 · IMPLEMENTED · 创建、重命名、移动、删除后重载并对照树节点及新卡/到期/总数
- [ ] [A24-12](areas/A24.md) 删除牌组后的撤销/重做维持存储与可见树一致 · PARTIAL · 在真实 Core 和 Web 后端分别走适用的删除、撤销、重做与重启入口，核对牌组树、计数、卡片和复习记录；当前未验证进程重启或各平台真机。
- [ ] [A24-13](areas/A24.md) 屏幕异步响应过期或页面销毁后不覆盖新状态 · PARTIAL · 延迟加载/答题响应，先离页或切换牌组再放行，验证无旧状态覆盖、通知异常及资源泄漏
- [ ] [A24-14](areas/A24.md) 大字体/窄屏下复习、浏览和牌组管理仍可操作 · PARTIAL · 组合系统最大字体、旋转和 RTL，核对各端焦点、滚动及主要操作均可达
- [ ] [A24-15](areas/A24.md) 牌组、浏览和模板编辑控件具备可访问语义和操作名称 · PARTIAL · 核验标签、角色、顺序、焦点及按钮操作；用TalkBack/VoiceOver遍历屏幕并补齐未覆盖交互
- [ ] [A24-16](areas/A24.md) 异步搜索与选择变化不展示过期卡片结果 · PARTIAL · 已测 Flutter 控件中迟到的历史操作不会覆盖新搜索、换控制器后选中的行或新牌组；还需使用真实后端验证快速连续查询、切换牌组和选区保留。
- [ ] [A24-17](areas/A24.md) 错误上报保留诊断信息且不泄露卡片私密内容 · PARTIAL · 检查错误报告字段及日志脱敏规则，注入含敏感字段错误并确认用户仍获可行动反馈

### S05 笔记类型、字段、模板结构迁移

- [ ] [A13-01](areas/A13.md) 从编辑器管理笔记类型并刷新 · PARTIAL · 提供实际管理屏和路由/端口注入；验证列表、空态及动作后刷新
- [ ] [A13-02](areas/A13.md) 新增内置基础、填空及图像遮挡类型 · PARTIAL · 核验本地入口可用性提示，补齐本地写入和重载
- [ ] [A13-03](areas/A13.md) 删除笔记类型 · PARTIAL · 删除前列出影响范围，验证取消和失败均不改动数据
- [ ] [A13-04](areas/A13.md) 将修改过的内置类型恢复为原始定义 · PARTIAL · 核验本地入口可用性提示，补齐本地写入和重载
- [ ] [A13-05](areas/A13.md) 通过笔记编辑器把现有笔记转换到另一类型 · IMPLEMENTED · 验证Core及SQLite真实集合转换、撤销状态与保存失败处理
- [ ] [A13-06](areas/A13.md) 按字段名初始化转换映射并允许用户调整目标字段映射 · IMPLEMENTED · 验证跨不同字段数、重名字段及手动映射在两种存储实现中的实际结果
- [ ] [A13-07](areas/A13.md) 转换时映射或丢弃卡片模板并处理有损转换资格 · PARTIAL · 验证Core/SQLite实际转换后卡片去留、字段内容以及事务失败回滚
- [ ] [A13-08](areas/A13.md) 编辑卡片正面、背面、样式及预览 · IMPLEMENTED · 在Core与SQLite集合验证模板格式和CSS保存、预览错误与重载一致
- [ ] [A13-09](areas/A13.md) 新增卡片模板并保持模板来源序号 · IMPLEMENTED · 验证新增后保存和重开模板顺序
- [ ] [A13-10](areas/A13.md) 删除模板并确认损失 · PARTIAL · 验证孤儿卡检测、确认后Core/SQLite卡片处置
- [ ] [A13-11](areas/A13.md) 重命名模板并保存卡片名称/序号关系 · PARTIAL · 本地文件 SQLite 编辑器改名及关库重开已验证；仍需 Core、Web 和实际宿主操作证据。
- [ ] [A13-12](areas/A13.md) 调整模板顺序并将旧模板序号映射到新序号 · IMPLEMENTED · 在两种集合存储中验证已有卡片关联、序号变化和撤销/重开
- [ ] [A13-13](areas/A13.md) 填空类型约束字段、模板结构及卡片生成 · IMPLEMENTED · 覆盖非法模板限制、无cloze标记及多个序号在Core实际生成的卡片数
- [ ] [A13-14](areas/A13.md) 模板内插入字段名，并按笔记类型字段生成可选项 · PARTIAL · 核验填空类型的插入限制，确认允许的字段与光标位置；[#669](https://github.com/JohnXu22786/anki-dart/pull/669) 本地 SQLite 非图像遮挡 Cloze 仅在真实拥有者、单模板 ord 0、有效有序字段时允许插入字段标记；原普通模板插入行为及结构操作限制保留，捕获的草稿/光标/模板目标不可跨配置或旧租约使用。仍需核验原生 Core、图像遮挡、特殊字段选项、实际 Web 与设备模板插入路径及光标位置；不宣称所有类型等价。
- [ ] [A13-15](areas/A13.md) 模板保存时检测并发变更 · IMPLEMENTED · 从另一个入口修改后保存旧草稿，验证安全拒绝
- [ ] [A13-16](areas/A13.md) 复制或重命名笔记类型并处理冲突 · PARTIAL · [#621](https://github.com/JohnXu22786/anki-dart/pull/621) 原生 Core 复制已接入且实测；[#681](https://github.com/JohnXu22786/anki-dart/pull/681) 已接入并实测配置可证明安全的单模板普通/Cloze 原生 Core 重命名；复杂/自定义字段模板配置、图片遮挡类型重命名及本地 SQLite/Web 生产 port 和界面操作仍待补齐，保留重复名称检查、模板字段复制及旧笔记不变的验收条件，验证各宿主冷重开。
- [ ] [A13-17](areas/A13.md) 批量删除选中的多个笔记类型 · PARTIAL · 若要保持功能一致，提供多选和部分失败反馈并验证部分删除情况
- [ ] [A13-18](areas/A13.md) 为模板设置目标牌组覆盖 · IMPLEMENTED · Core/SQLite验证选定牌组覆盖、重载和无效牌组拒绝
- [ ] [A13-19](areas/A13.md) 编辑浏览器正反面模板呈现 · IMPLEMENTED · 修改两面并检查浏览器预览和学习卡面分别生效
- [ ] [A13-20](areas/A13.md) 模板新增、删除并行时调整临时序号偏移 · IMPLEMENTED · 用新增+删除+重排组合的存量模板验证卡片ordinal映射与数据保持
- [ ] [A13-21](areas/A13.md) 新增字段 · MISSING · 同名或非法名拒绝，旧笔记获得空字段；暂缓：新增字段会改变笔记字段结构；当前普通编辑、重复/转换和草稿媒体保存尚不能对所有原字段身份及过期编辑提供一致的事务内保护。恢复条件：在同一资料库及类型的完整字段快照下，验证新增前后字段身份、旧草稿保存/媒体发布前拒绝过期结构，保留现有字段值和未保存草稿，覆盖真实 SQLite 中途失败、撤销/重做及冷重开，不引入新的图像遮挡结构或媒体写入风险。
- [ ] [A13-22](areas/A13.md) 删除字段 · MISSING · 禁止删最后一个字段，提示数据损失并验证模板引用
- [ ] [A13-23](areas/A13.md) 改字段名 · MISSING · 检查所有模板引用和笔记数据。 [#713](https://github.com/JohnXu22786/anki-dart/pull/713) 普通 SQLite 模板编辑器保存防误写前置能力已合并 `b2b09ef38e910f6b91fe433faf2032fddf5fbbc1`：加载时绑定不可变真实文档、类型及完整 raw notetypes/fields/templates 与 typed 数据、实际 storage/profile/生命周期/发行者及路由；真实独占队列和 SQLite 写锁准入后重验，首次写及事务提交前精确校验原类型字段未变、请求的模板映射及格式、预期 raw/typed 后像，拒绝无凭证、过期、外来或已失效操作；同 owner 真回读返回新文档，不经动态通用重载覆盖新页面。无改动保存保留原始行与 redo；丢失未确认提交使回执失效，只允许显式只读重载，不重放；原普通格式/模板新增、移动、删除、卡片对应关系及 Undo/Redo、本地 Cloze/Sort 与库存恢复保留。该修复不包含字段重命名。 test-only head `03ea4651` 的双 App（正式 job 164196685012、push job 164196662752）各 1663 通过/5 失败/2 跳过，确认同控制器旧文档、排队同 profile 生命周期切换、独立 profile 重用类型 ID、真实脏编辑器 Save 四类误写；实际原始行/历史变更，两正常模板与库存恢复正控通过，第五个路由用例在点击前超时，未证旧路由误写。产品 v3 `cd6082ae4873285b00d4cf58d45b905a5e39f1c3` 双 App（正式 164225010197、push 164224987853）各 1674 通过/3 失败/2 跳过，新 15/16 实际通过，四类旧误写已关闭；丢回执用例真实完成提交、拒绝重放、显式重载及新 Save，到关闭后 fixture 回调读已关闭数据库失败，未完成最后冷读；另外两旧 Widget 为初次挂载等待超时及后续框架状态错误，未证产品语义回归。仅两测试文件返工后的 v4 head `853f0041f28728cc6303e6214c0de85adc07ce9d` 与正式 preview `31d93d0027653ee9a36edf8b712d4f7504ddbc22` 同树；[正式 App](https://github.com/JohnXu22786/anki-dart/actions/runs/53040411614/job/164238209662) 与 [push App](https://github.com/JohnXu22786/anki-dart/actions/runs/53040407122/job/164238195097) 各严格静态检查无问题、1677 通过/2 跳过。实际新 16/16 和旧两项模板 rename/结构持久化 Widget 均通过：四种真实旧误写拒绝、同 profile/独立 profile A→B→A 和真实覆盖路由、脏草稿保留、真实 raw12/媒体/历史/独立冷读不变；真实普通编辑/新增移动删除、Undo/Redo、库存恢复、无改动保持 redo、无凭证/外来发行者、一次实际提交丢失 driver flush 响应、旧凭证拒绝、显式重载及新 Save 后真实关闭与独立冷 raw12/媒体；两种非 canonical config 拒绝、真实 trigger collateral 回滚、读锁释放失败保留 primary 并使 owner 失效、本地 Cloze 与 Sort 后普通保存正控。 v4 [正式](https://github.com/JohnXu22786/anki-dart/actions/runs/53040411614) 12/15、[push](https://github.com/JohnXu22786/anki-dart/actions/runs/53040407122) 13/15 合并时绿色，两轮 Apple 项仍排队；[正式 adapter](https://github.com/JohnXu22786/anki-dart/actions/runs/53040411614/job/164238209736) 与 [push adapter](https://github.com/JohnXu22786/anki-dart/actions/runs/53040407122/job/164238195558) 各 113 files 格式零变化、静态无问题、638 通过。[正式 Linux](https://github.com/JohnXu22786/anki-dart/actions/runs/53040411614/job/164238209586)/[Windows](https://github.com/JohnXu22786/anki-dart/actions/runs/53040411614/job/164238209562)、[push Linux](https://github.com/JohnXu22786/anki-dart/actions/runs/53040407122/job/164238195660)/[Windows](https://github.com/JohnXu22786/anki-dart/actions/runs/53040407122/job/164238195982) 各真实 Native Core 87 和一般验收 11 通过，[push Android](https://github.com/JohnXu22786/anki-dart/actions/runs/53040407122/job/164238195355) 11 实际通过；[正式 Android](https://github.com/JohnXu22786/anki-dart/actions/runs/53040411614/job/164238209569) APK 实际构建安装后 QEMU invalid color buffer、getVersion Service connection disposed，未进入验收（0 项通过），保留真实失败。[正式 Web](https://github.com/JohnXu22786/anki-dart/actions/runs/53040411614/job/164238209804) 与 [push Web](https://github.com/JohnXu22786/anki-dart/actions/runs/53040407122/job/164238195640) Chromium/Firefox/WebKit 各实际 A01/A11、4 项 A19 和 SQLite 8 项基线，pageErrors=[]；之前正式 v2 与 push v3 的单侧 WebKit A11 列表未出现真实失败仍为历史证据，v4 未改 A11 脚本，不宣称其原因已解决。8 package 实际绿色。未宣称 Apple、全目标设备及 Web 的本功能实测，或原字段重命名验收。 仍待原字段重命名真实入口、所有模板引用（正/反面、browser、条件及过滤器等）和草稿/普通新旧及媒体笔记写入的字段身份与过期保护、类型级历史 ABA、实际名称变更的事务和持久化/Undo/Redo、Core/SQLite/Web/目标设备完整验证；此次不涵盖任意全库 schema trigger 的副作用。不能以普通模板 Save、模板名称 rename 或安全前置能力代替字段名称 rename，不据此关闭原条目。 [#716](https://github.com/JohnXu22786/anki-dart/pull/716) 普通 SQLite 已有笔记保存防误写前置能力已合并 `562a538ea8804bfea109a453dbf03912175fb75f`：在真实 storage/profile/生命周期/当前路由绑定不可变原文档、笔记身份、类型和有序字段及精确 typed/raw 原值，实际队列后独占事务重验、真实变更前及提交前保证回执，拒绝无有效、外来、旧换型/历史或已失效凭证；不回退无绑定写入。无改动保留 redo；未确认提交使旧回执失效，仅显式重开，不重放。真实 SQLite changeset 及逆向链逐段核对完整行、REAL 位值及关联行效果，避免模型字符串投影损失；保留原兼容合并策略，不把同笔记转换身份 ABA 与无关复习等同。已证不安全但可读的旧结构保留查看/复制/取消而无普通保存权限，TEMP shadow 不提供文档或权限。 #716 test-only head `11f5b2896e4852956e27a3e8e6cbc9073ade035f` 双 App job 164276137640/164276123346 各 1677 通过/4 失败/2 跳过，三项实际旧误写为 Basic→字段名相同但类型不同的 reversed Basic、Basic→Cloze、转换→Undo→Redo→Undo 恢复原物理状态后旧编辑器实际 Save；原 raw/历史改变，第三项并丢失 redo。第四项新鲜正控因公告节点计数 fixture 在最终物理回读前失败，并非第四个已证产品缺陷。产品 v3 `ce29dcd10876a4bd13c71d62a5eeda93b304407a` 静态/编译失败（双 App、adapter、Native/Web 相关原始日志），尚无运行验收。v4 `3b3cf8eb1f7acfb08f8c9d9c9c4e8ca5915a8fdb` 双 App job 164312181709/164312166302 各 1711 通过/1 失败/2 跳过，34/35 新专项实际通过；IO 真实 typed 只读对照通过、顶部 mask 与底部 Save 同时就绪的 lazy fixture 超时，未到真实 Save。仅测试修正后的 v5 head `ee8ea83f78f668f69c31cfd65e7eff4196152bff`、正式预览 `910df50b22aee05a36640c388d352283ede7db8d` 同树，[正式 App](https://github.com/JohnXu22786/anki-dart/actions/runs/53065705529/job/164321097970) / [push App](https://github.com/JohnXu22786/anki-dart/actions/runs/53065700420/job/164321080657) 各严格静态无问题、1712 通过/2 跳过，35/35 新专项及旧基线实际通过。三项原误写均真实零写拒绝、脏草稿和历史保持，新鲜正常一次保存；精确 raw12/关联卡片和 revlog/媒体/独立物理冷读，REAL→REAL/INTEGER/TEXT 完整 Undo/Redo、兼容合并及新旧模式边界、晚段冲突真实先施行再整体回滚及可重试，标签父路径/4096 标签、两真实连接外部提交 ABA 及持锁竞争、真实覆盖路由、未确认持久化不可重放、8 个可读不安全结构、2 个真实 TEMP shadow 拒绝及恢复正控；IO 实际五字段及 mask 顶部可见、Save 未挂载，实际滚动至底部 mask 未挂载、Save 真正可用，一次实际原特殊 Save 与完整后像/历史/媒体/冷读通过，未新增 IO 普通保存权限。 #716 [正式](https://github.com/JohnXu22786/anki-dart/actions/runs/53065705529) / [push](https://github.com/JohnXu22786/anki-dart/actions/runs/53065700420) 合并时各 13/15 绿色、零失败，iOS/macOS 均排队无结果；双 adapter job 164321097957/164321080740 各 113 files 格式零变化、静态无问题、638 通过，双 Linux 164321097640/164321080710、双 Windows 164321097864/164321080687 各实际 Native Core 87 与一般验收 11，双 Android job 164321097921/164321080565 各真实一般验收 11，双 Web job 164321098004/164321080320 各 Chromium/Firefox/WebKit 真实 A01/A11 与 SQLite 8 项基线 true、pageErrors=[]，8 package 通过。平台基线不能代替字段重命名或全设备本功能实测；未宣称 Apple 或合成 #709 新版本已验证。 #716 仅普通 SQLite 已有笔记的安全前置范围，实际字段重命名及完整模板 AST/引用改写、类型级字段结构/历史 ABA、新笔记和媒体草稿字段身份、Core/Reviewer/IO/设备/Web 同等防护及最终持久化验收尚未完成，未关闭原 MISSING。
- [ ] [A13-24](areas/A13.md) 重排字段 · MISSING · 验证字段值随顺序迁移，保留排序依据
- [ ] [A13-25](areas/A13.md) 修改排序字段 · PARTIAL · [#650 实际 Flutter app tests](https://github.com/JohnXu22786/anki-dart/actions/runs/51729164795/job/159913880121)（1441 通过、2 跳过）：四项真实文件 SQLite/Widget 测试覆盖修改排序字段后派生 sfld、浏览器排序与冷重开、保留草稿及原字段数据、精确 Undo/Redo、畸形和过期元数据拒绝、同资料库生命周期替换及未确认持久化不可重放。 修改后验证已有笔记排序和浏览器显示；仍需 Core、Web 和目标设备上的同等操作、持久化及排序验证。 普通 Core 模板保存绑定加载时的完整类型 wire、实际后端、资料库/生命周期、路由及编辑文档；同一现有独占队列先比较真实类型、校验旧模板映射及牌组，再提交一次 UpdateNotetype 与同 owner 回读。无有效、过期或外来回执拒绝写入；响应丢失或未确认写入使旧回执失效，须显式只读重载，不自动重放；SQLite、本地 Cloze、库存恢复路径保留。 [#703](https://github.com/JohnXu22786/anki-dart/pull/703) 合并 `9d88d39d41d0f9dd896c29ed4ca4e7fa207dc723`；[同头 v5 push App 163583155217](https://github.com/JohnXu22786/anki-dart/actions/runs/52843591856/job/163583155217) 1575 通过/2 跳过，含 1 个真实 Native Core 回执用例、4 个 Wire 及 3 个 Widget 用例：真实普通模板新增/移动/删除、CSS/浏览器模板与牌组覆盖、Basic/Cloze，拒绝失效/外来回执及实际资料库 ABA，持有确认/回执期间换路由，未确认已提交响应不可重放、显式重载；真实 12 表与媒体、独立冷重开、Undo/Redo 及另一个 profile 隔离。 v5 同头 push [Linux](https://github.com/JohnXu22786/anki-dart/actions/runs/52843591856/job/163583155580)/[Windows](https://github.com/JohnXu22786/anki-dart/actions/runs/52843591856/job/163583155461) 各原生 Core 15 及一般验收 11，[Web](https://github.com/JohnXu22786/anki-dart/actions/runs/52843591856/job/163583155169) Chromium/Firefox/WebKit 的 A01/A11、4 项 A19 与 SQLite 等通用基线通过，8 package 绿色；[旧 v4 正式 Android](https://github.com/JohnXu22786/anki-dart/actions/runs/52839656128/job/163569783434) 使用同一生产及 Native 测试源码，一般验收 11 通过，并非 v5 或实体设备本功能实测。合并前 [v5 正式 App](https://github.com/JohnXu22786/anki-dart/actions/runs/52843600563/job/163583185431) HTTP 502 未运行测试，v5 [正式 Android](https://github.com/JohnXu22786/anki-dart/actions/runs/52843600563/job/163583185857) DDS 及 [push Android](https://github.com/JohnXu22786/anki-dart/actions/runs/52843591856/job/163583154711) VM service 消失均未运行一般验收，正式 Web 运行中，iOS/macOS 排队；未宣称任一整轮全绿、Apple 或最新合成 main 的新 CI。平台基线不能替代排序字段专项验收。 修改后验证已有笔记排序和浏览器显示；仍需 Core、Web 和目标设备上的同等操作、持久化及排序验证。[#706](https://github.com/JohnXu22786/anki-dart/pull/706) 仅 Native Core 前置特征测试，合并 `02a73269039e344d33c64df3011d560ebbbae00b`，v5 head `bb8444a490e7d85930837e6feb5ab3ce2cabb633`、正式预览 `37a6c358e50bb7e45f60b0a8a4faf3f6a11c5482` 同树。 [push App](https://github.com/JohnXu22786/anki-dart/actions/runs/52983454498/job/164048027117) 与 [正式 App](https://github.com/JohnXu22786/anki-dart/actions/runs/52983461829/job/164048051003) 各严格静态检查无问题、1604 通过/2 跳过。真实外部 SQLite 写进程两次 BEGIN 返回 BUSY(5)，关闭后真实写入并回滚；同运行时等待的写入在持有独占队列时 0 次、释放后 1 次。Basic/Cloze 各一次真实仅排序字段 UpdateNotetype，完整 raw12、原字段/标签/宽 ID/孤立笔记、Core StripHtml/派生 sfld/首字段校验值、其他类型、媒体、Undo/Redo 与独立冷重开通过。直接 Core 搜索保留孤立笔记；未过滤实际控制器切换笔记模式与直接孤立笔记行均返回 service29/method7、status2 INVALID_INPUT（需 Check Database），不删除笔记、不修复或重放；仅正常显示查询显式排除该唯一孤立笔记，Basic/Cloze 的笔记/卡片模式升降序、有效宽 ID 和字段内容真实控制器验证通过，合法浏览模式偏好之外的 raw12 保持。14 个独立畸形原始数据用例通过，其中 UTF-8 与存储类型实际 typed 读取拒绝，其余 12 与物理 preimage 不等价；未发修改、物理数据保留。 [#706 push](https://github.com/JohnXu22786/anki-dart/actions/runs/52983454498) 合并时 15/15 通过，[正式](https://github.com/JohnXu22786/anki-dart/actions/runs/52983461829) 13/15 通过、iOS/macOS 排队；push [Linux](https://github.com/JohnXu22786/anki-dart/actions/runs/52983454498/job/164048027394)、[Windows](https://github.com/JohnXu22786/anki-dart/actions/runs/52983454498/job/164048027569)、[macOS](https://github.com/JohnXu22786/anki-dart/actions/runs/52983454498/job/164048027507) 各真实原生 Core 31 及一般验收 11；push [Android](https://github.com/JohnXu22786/anki-dart/actions/runs/52983454498/job/164048027329)、[iOS](https://github.com/JohnXu22786/anki-dart/actions/runs/52983454498/job/164048027576) 各一般验收 11；[Web](https://github.com/JohnXu22786/anki-dart/actions/runs/52983454498/job/164048027593) 三浏览器 A01/A11、4 项 A19、SQLite 通用基线 8 项实际通过且 pageErrors=[]，8 package 通过。该测试仅证实固定 Core 的前置能力，不是生产 Sort field 入口、设备或 Web 本功能、屏幕级孤立笔记选择错误恢复的验收。 [#711](https://github.com/JohnXu22786/anki-dart/pull/711) 接入生产 Core 排序字段安全子集：英文 canonical Basic/Cloze（两字段一模板），以原共享 Sort field 菜单及同 owner 不可变回执绑定真实 Core 连接；同一独占队列完整 raw12/type wire/严格 UTF-8、保守 Unicode 16 NFC、完整目标笔记及实际 SQLite 3.49.2/source-id/builtin 验证，单次仅修改 sortFieldIdx 的 UpdateNotetype 与同 owner 精确回读。支持实际 TEXT 与可证明精确 INTEGER（含 signed64 极值、2^53.0 及邻近可精确转换整数），其他类型真实 REAL 字节保持；原 SQLite 路径、普通模板保存及本地 Cloze/库存恢复不变。当前/新目标值真实 REAL、未知引擎、无卡孤立笔记及其他不安全 preimage 在派发前拒绝，保留原数据；操作可在派发前取消，实际已派发未确认使旧 Save/Sort 回执失效，只能显式重载，不重放。 [#711](https://github.com/JohnXu22786/anki-dart/pull/711) 合并 `f61b787b95e13996171d147137fcadeb2cf9fe5c`，v7 head `0d28d8ea70af00fd188c4348b094c93a63784886`、正式预览 `2cbcdff5052d886dc03df370ba59c7c3fb2b00e8` 同树。 [正式 App](https://github.com/JohnXu22786/anki-dart/actions/runs/53017791757/job/164163183797) 与 [push App](https://github.com/JohnXu22786/anki-dart/actions/runs/53017787178/job/164163166118) 各严格静态检查无问题、1661 通过/2 跳过。真实生产 Basic/Cloze 安全范围单次更新、原字段/标签/宽 ID/派生值/其他类型与五个精确无关 REAL、raw12/媒体/独立物理冷重开/Undo/Redo、另一 profile、实际浏览器卡片与笔记两模式升降序及普通 Save 不覆盖新排序；实际 Widget 确认/取消/脏草稿/真实路由及同 ID owner ABA/未确认响应重载、独占外部及运行时竞争、零重放；16 个旧/新 REAL 边界零 Update 拒绝、3 个真实 Core 响应上的未知引擎/内置函数故障注入拒绝（并非安装不同引擎）、2 个真实界面 REAL 拒绝提示、25 个原数据负控、6 个 schema 检查含 benign TEMP 正控、Unicode 16 单元均通过。 同头 [正式 Linux](https://github.com/JohnXu22786/anki-dart/actions/runs/53017791757/job/164163183720)/[push Linux](https://github.com/JohnXu22786/anki-dart/actions/runs/53017787178/job/164163166539) 与 [正式 Windows](https://github.com/JohnXu22786/anki-dart/actions/runs/53017791757/job/164163183348)/[push Windows](https://github.com/JohnXu22786/anki-dart/actions/runs/53017787178/job/164163166501) 各原生 Core 87 及一般验收 11；[正式 Web](https://github.com/JohnXu22786/anki-dart/actions/runs/53017791757/job/164163183869)/[push Web](https://github.com/JohnXu22786/anki-dart/actions/runs/53017787178/job/164163166393) Chromium/Firefox/WebKit 各 A01/A11、4 项 A19、8 项 SQLite 基线实际通过且 pageErrors=[]；[push Android](https://github.com/JohnXu22786/anki-dart/actions/runs/53017787178/job/164163166675) 一般验收 11 通过，[正式 Android](https://github.com/JohnXu22786/anki-dart/actions/runs/53017791757/job/164163183773) APK 构建/安装后模拟器 ColorBuffer/DDS 启动失败，0 项测试，不构成本功能结果。合并时 [正式](https://github.com/JohnXu22786/anki-dart/actions/runs/53017791757) 12/15 绿色、[push](https://github.com/JohnXu22786/anki-dart/actions/runs/53017787178) 13/15 绿色，8 package 绿色、iOS/macOS 两项均排队；未宣称任一整轮全绿或 Apple/实体设备/Web 本功能实测。 v6 实际 [Linux](https://github.com/JohnXu22786/anki-dart/actions/runs/53014236323/job/164151319611)、[Windows](https://github.com/JohnXu22786/anki-dart/actions/runs/53014236323/job/164151320009) 和 [push App](https://github.com/JohnXu22786/anki-dart/actions/runs/53014229363/job/164151296633) 在真实 Core Redo 后发现两处目标派生 sfld 精度损失：1.0000000000000002 从 REAL 3FF0000000000001 变为 INTEGER 1，负 π 从 REAL C00921FB54442D18 变为 C00921FB54442D11；原字段及 checksum 未变。固定 Core e64c6b1a 的 storage/note/get.sql 将 sfld CAST AS TEXT，notes/undo.rs 捕获反向栈时读取该字符串，重绑 INTEGER affinity 不能保证 REAL 无损；旧值与新值双向均须保护。v7 保守双向真实 REAL 零写拒绝，单独 stock 缺陷特征测试真实复现已知损失；该特征测试通过不代表原全域 REAL 验收通过。 当前仅安全子集实测通过；全域 REAL 无损 Undo/Redo 仍须固定 Core 内部 typed sort field 无损存储及重打包、独立全精度专项复验；未证复杂/custom 类型、Unicode 16 Maybe/不规范旧数据、未知引擎、无卡孤立笔记与屏幕级错误恢复、资源超限、全量字段结构管理和真实各目标设备/Web 本功能路径仍未完成，不据此关闭本条。
- [ ] [A13-26](areas/A13.md) 字段语言提示 · PARTIAL · [#645 实际 Flutter app tests](https://github.com/JohnXu22786/anki-dart/actions/runs/51666734053/job/159708918289)（1432 通过、2 跳过）：本地 SQLite 旧版字段 metadata 读取投影和普通编辑器输入提示、焦点/类型切换与模板恢复已实测，未改写原字段配置。仍需字段语言提示配置及持久写入入口、实际 AnkiDroid 导入与重开、Core/Web 和目标设备输入法行为验收；不得以共享 Widget 测试替代实际 IME。

### S06 牌组、配置、排程、筛选与 FSRS

- [ ] [A01-01](areas/A01.md) 打开牌组页后加载牌组树、计数并显示树节点 · IMPLEMENTED · 在目标平台验证空集合、重新载入及计数刷新时机
- [ ] [A01-02](areas/A01.md) 展示父子牌组、层级缩进、展开/折叠 · IMPLEMENTED · 验证长层级、收起父级后的子项可见性及屏幕阅读器顺序
- [x] [A01-03](areas/A01.md) 展开/折叠状态切换并重新计算可见节点 · VERIFIED · 集成验证快速连续点击、重载后展开状态保存策略 [#709](https://github.com/JohnXu22786/anki-dart/pull/709) 双后端八具名实测、五真实原生宿主及三浏览器精确逐次反转/冷重开，旧产品树正式 15/15（macOS/iOS/Android 各一次单项恢复）；合并 main 6721e5642f7e32a65035beb00575eb8982eaea86，#720 CI 保留且不声称新组合 workflow 实测。
- [ ] [A01-04](areas/A01.md) 从牌组行直接进入学习 · IMPLEMENTED · 在Android、桌面及Web确认选中高亮、学习目标与返回状态
- [ ] [A01-05](areas/A01.md) 牌组上下文菜单提供管理动作并按牌组类型区分选项 · IMPLEMENTED · 对照所有普通/过滤牌组菜单逐项验收选项、禁用态和无障碍标签
- [ ] [A01-06](areas/A01.md) 新建普通牌组及创建子牌组 · IMPLEMENTED · 验证重名、非法名称和保存后树刷新
- [ ] [A01-07](areas/A01.md) 重命名牌组 · IMPLEMENTED · 测试空名、重名、取消与子牌组名称传播
- [ ] [A01-08](areas/A01.md) 删除牌组，确认影响范围并支持撤销/重做 · IMPLEMENTED · 验证删除含卡牌/子牌组时的确认文案、撤销恢复树与计数
- [x] [A01-09](areas/A01.md) 按名称过滤牌组并清除查询 · VERIFIED · 验证子项命中时的父路径和清空后折叠状态 [#684](https://github.com/JohnXu22786/anki-dart/pull/684) 具名五原生宿主及三浏览器实测通过；正式 Android 取消，由同头 push 实测补证。
- [ ] [A01-10](areas/A01.md) 牌组描述查看和编辑 · IMPLEMENTED · 验证Markdown/HTML渲染、安全过滤、保存取消及跨设备同步
- [ ] [A01-11](areas/A01.md) 普通牌组选项打开、编辑并保存 · IMPLEMENTED · 按字段逐项对照AnkiDroid及Core默认值，验证继承/保存/取消并记录缺项
- [ ] [A01-12](areas/A01.md) 过滤牌组管理：重建、清空、编辑条件/选项 · IMPLEMENTED · 实测多过滤条件、重建/清空及关闭后卡片回归；核对上游菜单完整性
- [ ] [A01-13](areas/A01.md) 自定义学习入口、标签/限制/提前复习/遗忘卡/预览新卡等动作 · IMPLEMENTED · 对照AnkiDroid全部自定义学习模式逐项确认默认值、构建条件及Study Options返回行为
- [ ] [A01-14](areas/A01.md) 浏览或导出指定牌组 · IMPLEMENTED · 验证目标含子牌组的包含规则、导出取消及Android/Web文件交付
- [ ] [A02-01](areas/A02.md) 在牌组概览查看新卡、待复习、学习中数量并进入学习选项 · PARTIAL · 手工确认牌组计数刷新与 AnkiDroid 在空/有卡两态一致
- [ ] [A02-02](areas/A02.md) 从牌组数量/学习按钮打开选项，并开始学习 · PARTIAL · 端到端核对选中牌组、学习队列及返回概览恢复
- [ ] [A02-03](areas/A02.md) 选项页显示正常、空队列及祝贺状态 · PARTIAL · 验证学习后回到概览时空态/计数更新与原生语义相同
- [ ] [A02-04](areas/A02.md) 祝贺页继续自定义学习或返回牌组 · PARTIAL · 明确 Dart 完成态是否需提供显式“自定义学习”主按钮，并做返回路径验收。 [#707](https://github.com/JohnXu22786/anki-dart/pull/707) 完成态主按钮已实现，双后端实际额度/标签与取消/返回、新 Reviewer、owner/ABA 和事务回执通过；正式与同头 push App 各 1588 通过/2 跳过，adapter 各 638 通过，13 具名；合并时双方 13/15，Apple 未终态。新完成态实际提交已验证额度与标签两类；仍需六模式逐项真实确认/无匹配及各目标宿主（含 Web 持久化、Apple、移动实体设备）实际返回路径验收；未知 Core 丢失响应不作跨进程因果归属，不自动重放，不能以平台通用基线或现有六菜单显示代替全量专项。A02-04 保持 PARTIAL。
- [ ] [A02-05](areas/A02.md) 从牌组解除埋藏 · IMPLEMENTED · 混合手动和兄弟埋藏卡验证作用范围及刷新
- [ ] [A02-06](areas/A02.md) 通过自定义学习菜单选择按卡片状态或标签 · IMPLEMENTED · 对照原生菜单确认标签/卡片状态入口可达且新建 session 后正确打开
- [ ] [A02-07](areas/A02.md) 标签/卡片状态自定义：选择新卡、到期卡、复习卡、全部卡并设数量 · IMPLEMENTED · 按四种 kind 分别对照 Anki Core 搜索/排序结果，补集成验证
- [ ] [A02-08](areas/A02.md) 标签模式包含/排除标签、选择卡片状态，校验数量及标签上限 · IMPLEMENTED · 核实 SQLite 已选择标签默认值和 include/exclude 是否能持久化；与原生逐项验收
- [ ] [A02-09](areas/A02.md) 提前学习未来若干天的复习卡（review ahead） · IMPLEMENTED · 验证日数边界及回答后重新排程
- [ ] [A02-10](areas/A02.md) 学习最近遗忘的卡片，可设回溯天数 · IMPLEMENTED · 覆盖日期范围边界、无结果提示和 filtered session 内卡片范围
- [ ] [A02-11](areas/A02.md) 预览过去 N 天加入的新卡 · IMPLEMENTED · 构造昨天和窗口外加入的卡，核验筛选、排序及预览后排程
- [ ] [A02-12](areas/A02.md) 调整今日新卡额度 · IMPLEMENTED · 测试增加后选项计数刷新、子牌组可用数量以及负向/溢出输入处理
- [ ] [A02-13](areas/A02.md) 今日复习上限扩展 · IMPLEMENTED · 核对 review 上限独立于新卡、包含子牌组且退出后队列刷新
- [ ] [A02-14](areas/A02.md) 自定义学习标签筛选前查询标签和默认限制 · IMPLEMENTED · 相同 collection fixture 在两后端核对默认值、子牌组数和已选标签一致性
- [ ] [A02-15](areas/A02.md) 取消或无匹配卡时不误创建/开始空 session · IMPLEMENTED · 验证每个模式空结果提示、取消不写入 collection、现有 Custom Study Session 不被意外覆盖
- [ ] [A03-01](areas/A03.md) 从牌组列表按 deck id 打开普通牌组选项 · IMPLEMENTED · 核对保存后重新打开的牌组 ID 与值
- [ ] [A03-02](areas/A03.md) 从复习器打开当前牌组选项 · IMPLEMENTED · 验证撤销后旧回调失效和返回复习器的状态
- [ ] [A03-03](areas/A03.md) 载入预设当前值、默认值、每日限制及牌组覆盖 · IMPLEMENTED · 对照 2.25.3 各字段读值及当前牌组 override 的来源和值域
- [ ] [A03-04](areas/A03.md) 编辑新卡每日上限、收集优先级、排序、学习步骤、毕业间隔与新卡/复习混排 · IMPLEMENTED · 逐项核对 UI 控件、验证和值保存到 Core 配置
- [ ] [A03-05](areas/A03.md) 编辑复习每日上限、复习排序/混排、最大间隔、ease 与间隔乘数 · IMPLEMENTED · 逐字段比较原生页面、Flutter 字段和 Core proto 映射并执行端到端保存
- [ ] [A03-06](areas/A03.md) 编辑遗忘步骤、最小遗忘间隔、leech 阈值及动作 · IMPLEMENTED · 核实每种 Leech action、步骤输入及存储往返，补 UI 验收
- [ ] [A03-07](areas/A03.md) 编辑埋 bury 规则、每日上限继承、计时器与回答行为 · IMPLEMENTED · 对照 Android 2.25.3 可见项与 Flutter 控件逐项确认启用/保存和复习效果
- [ ] [A03-08](areas/A03.md) 设置 FSRS 启用、期望保留率与参数 · IMPLEMENTED · 使用固定集合核验期望保留率、参数与当前预设绑定及优化的后端结果
- [ ] [A03-09](areas/A03.md) 运行 FSRS 模拟、历史评估/健康检查并显示结果 · IMPLEMENTED · 用真实集合覆盖样本不足、中断、成功结果及 FSRS 健康检查开关
- [ ] [A03-10](areas/A03.md) 恢复字段默认值、区分预设默认与当前牌组覆写 · IMPLEMENTED · 验证重置单字段、重置全预设、保存牌组覆写的实际差异，并与 Android 行为比对
- [ ] [A03-11](areas/A03.md) 创建预设、另存为新预设、重命名和删除预设 · PARTIAL · 补齐生命周期菜单并验证取消与删除时关联牌组处理
- [ ] [A03-12](areas/A03.md) 将牌组切换到另一预设并查看当前预设关联牌组 · PARTIAL · [#646 实际 Linux Flutter 测试](https://github.com/JohnXu22786/anki-dart/actions/runs/51721265244/job/159888248158)（1437 通过、2 跳过）：真实 SQLite 普通牌组选项显示当前预设和准确关联牌组列表/数量，宽 ID、名称、父子牌组、过滤牌组排除、当前牌组标记；取消及只读列表数据不变，原选项保存后仍可用且只更新原预设；同资料库生命周期及跨资料库过期操作拒绝，冷重开验证；实际 Widget 错误重试/异常空结果/不可用区分。仍需实现切换预设、保存精确 deck config id 并验证筛选牌组不误入、原生 Core 关联列表及各端真实操作；未实测 Web 该功能或 Apple 宿主。
- [ ] [A03-13](areas/A03.md) 生成当前预设的 FSRS 训练筛选提示，排除暂停卡 · IMPLEMENTED · 使用含引号、反斜杠及暂停对象的真实集合验证结果
- [ ] [A03-14](areas/A03.md) 对预设 FSRS 参数执行优化后保存配置并处理不可用/无效目标 · IMPLEMENTED · 需对筛选牌组、缺失配置、保存失败与优化中断做集合级验证
- [ ] [A03-15](areas/A03.md) 筛选牌组构建选项：搜索条件、顺序、限制、延迟、重建/清空 · IMPLEMENTED · 与上游每个字段逐项对照并用真实集合验证构建、重建和清空结果
- [ ] [A03-16](areas/A03.md) 筛选牌组查询验证、空查询及错误时禁止/恢复构建 · IMPLEMENTED · 列出两边边界值差异，确认空/非法查询不会意外改动原牌组 固定 Core `e64c6b1a` 的 `rslib/src/scheduler/filtered/mod.rs`、`rslib/src/storage/card/filtered.rs` 与 AnkiDroid `d9bf072f` ViewModel/测试源码逐项对照（非新增 Core/Android runtime）：空串/空白是合法搜索，Dart 规范化为 `deck:*`、仅选未暂停/未埋藏且不在其他筛选牌组的合格卡；`allowEmpty` 控制零匹配能否构建，不是空串语法许可。Core 直接调用归一化所有 term、最多执行前2项，零或3项以上并非 Dart 一致的显式拒绝；Core proto limit 为 uint32，Dart repository 与 SQLite adapter 执行非负 Kotlin Int 上限 2147483647，零限额合法零匹配；Core 名称归一化/冲突后缀与 Dart adapter 的空名及归一化大小写冲突拒绝不同。Android ViewModel 构建前仅检名称/数字等，完整查询错误由真实后端返回，不能据此推定跨端 UI 恢复。新增 `packages/anki_collection_sqlite/test/filtered_deck_query_atomicity_actual_test.dart` 6项真实 SQLite storage 回归（本项无生产改动）：前置非法 grammar/term/名称/limit/target 零写；新建和既有非空牌组的零匹配拒绝完整回滚；有效第一 term 实际迁移后第二 term 的真实 `re:[` SQLite UDF 异常，native UPDATE observer 实见旧成员归还及第一张卡移动后整体回滚（observer 不代表所有写）；空/空白与1/2147483647限额精确顺序、零限额与 allowEmpty=true、显式修正重建/清空正控。实际生成 note/card 的精确 ID 与整表、其它筛选牌组及暂停/手动与姐妹埋藏控制、同 owner 既有 undo/redo 保全和实际 redo/undo，前置拒绝 counter 不动与进入事务失败 counter+1 分开；暖及关闭后独立冷读 raw12 存储类型/HEX/REAL 位、精确许可 metadata/curDeck、quick_check、媒体字节/mtime 均核验。真实 Dart 3.13.7，官方 sqlite3.dart 3.9.1 原生库 SQLite 3.54.1，私有65锁定依赖/4540 payload/73配置及实际 hook/runtime 资产 SHA256 `0a65852703763619a7a34633b4959b3b86c4103804a4dfe4e8b27b5de1c0647b`，无外网；定向6/6（22.035s），完整adapter 668/668（115.646s，raw SHA256 `20d776599e1ad64068e29599b36a37cd43231fe6e68ec60186f07bd01a58d1de`），strict format/analyze、native exe 编译、JS/Node（含861正则项）及 provenance 真实通过（编译非设备运行）。最终普通 App/Web 仓库 gate 待本 PR 实证，不预写成功。本地无法运行真实 Flutter（完整 SDK 容量/runner受许可 loopback 独立阻塞），真正用户入口错误展现/恢复、跨端 Core runtime/设备仍待，A03-16 保持 IMPLEMENTED [ ]、原 criterion 不变。
- [ ] [A03-17](areas/A03.md) 保存自定义调度脚本原文 · IMPLEMENTED · 比较两后端重开后脚本原文，另查执行支持
- [ ] [A03-18](areas/A03.md) 未保存修改退出确认 · IMPLEMENTED · 验证取消退出保留输入，确认放弃后重开值不变
- [ ] [A04-01](areas/A04.md) 进入复习器、展示当前卡与队列计数 · IMPLEMENTED · 用真实 collection fixture 证明首次取卡、计数刷新及空队列；记录固定牌组和队列断言
- [ ] [A04-02](areas/A04.md) 答案显示、评分选择与提交 · IMPLEMENTED · 集成断言答题后卡片状态、revlog、下一卡与评分按钮间隔一致
- [ ] [A04-03](areas/A04.md) 新卡进入学习步进、Again/Hard/Good/Easy 选择 · IMPLEMENTED · 对每个 rating 固定 preset/时钟，验证 new→learning、step 与 due，再以 Dart 到 Core fixture 证明传值
- [ ] [A04-04](areas/A04.md) 学习卡日内步进及到期卡优先 · IMPLEMENTED · 真 collection 测试分别构造三种队列，确认 learn-ahead 不越过 main 且 due-now 优先
- [ ] [A04-05](areas/A04.md) 学习步进毕业并转为复习卡 · IMPLEMENTED · 用 fixed clock 覆盖毕业及跨学习日，检查 card type、interval、due 与复习队列入列
- [ ] [A04-06](areas/A04.md) 复习失败进入重新学习（lapse）、再毕业 · IMPLEMENTED · 构造 review 卡按 Again，核验 lapse/revlog、relearning step、到期及再次毕业完整链路
- [ ] [A04-07](areas/A04.md) 日内（分钟）学习与跨日（天）学习间隔边界 · IMPLEMENTED · 固定时区和 cutoff 前后时钟，覆盖学习卡归属日、due 与今日计数变化
- [ ] [A04-08](areas/A04.md) 学习日截止时间及今日剩余/完成计数 · IMPLEMENTED · 在真实复习器 fixture 检验 cutoff 跨越前后 deck counts 和 queue counts
- [ ] [A04-09](areas/A04.md) 学习/新卡每日上限及牌组限制 · IMPLEMENTED · 为新卡/学习/复习及父子牌组分别设置上限，验证队列数量和优先顺序
- [ ] [A04-10](areas/A04.md) 新卡、学习、复习主队列顺序及 learn-ahead · IMPLEMENTED · 集成测试传入含重复/已答卡队列并断言真实显示次序
- [ ] [A04-11](areas/A04.md) 兄弟卡埋藏（bury siblings）及手动埋藏 · IMPLEMENTED · 用同 note 两张卡操作 card/note bury，检查 sibling 与次日 unbury 状态
- [ ] [A04-12](areas/A04.md) leech 阈值触发、标记或暂停 · IMPLEMENTED · 配置 threshold/action，lapse 到阈值后检查 tag、suspended 状态和 UI 提示一致
- [ ] [A04-13](areas/A04.md) 撤销评分、还原卡片状态和队列位置 · IMPLEMENTED · 从真实 screen 答题后撤销，核对 card/revlog/due/队列和重做栈
- [ ] [A04-14](areas/A04.md) 撤销埋藏/暂停等最近复习操作 · IMPLEMENTED · 分别执行 bury、suspend、answer 后撤销，断言真实卡片 flags 和 queue eligibility
- [ ] [A04-15](areas/A04.md) FSRS 参数、复习评分及下一次间隔 · IMPLEMENTED · 固定参数与卡片历史，核验 Dart rating 到 Core answer 输入以及 Core 返回 interval；不要在 UI 重实现算法
- [ ] [A04-16](areas/A04.md) SQLite/collection 持久化与 queue rebuild · IMPLEMENTED · 用关闭/重开 collection fixture 检查答题、lapse、bury 后卡状态和重新构建队列一致
- [ ] [A04-17](areas/A04.md) 生产控制器与测试替身的边界 · IMPLEMENTED · 反向追查所有 screen action 到 service RPC；增加真实 collection fixture；对无 RPC 的 mocks 明确只作单元测试，不作 parity 证明
- [ ] [A05-01](areas/A05.md) 牌组选项开关 FSRS 并保存配置 · IMPLEMENTED · 对照启停后重开牌组选项回显及旧卡排程结果
- [ ] [A05-02](areas/A05.md) 设置全局及牌组期望保留率 · IMPLEMENTED · 核验上下界、非法输入、保存重载和继承优先级
- [ ] [A05-03](areas/A05.md) 编辑参数向量并校验参数合法性 · IMPLEMENTED · 用错误长度、非数值及越界向量逐端验证错误提示与不落盘
- [ ] [A05-04](areas/A05.md) 重新读取当前预设已保存的 FSRS 参数 · IMPLEMENTED · 对照 Android 的恢复默认/预设选项，确认每项写入及重开读回
- [ ] [A05-05](areas/A05.md) 选择忽略日期及训练数据范围 · IMPLEMENTED · 核验日期筛选对 revlog 样本的影响、默认值和时区边界
- [ ] [A05-06](areas/A05.md) 用复习记录优化 FSRS 参数 · IMPLEMENTED · 逐端确认样本不足、进度取消、优化失败和参数保存后读回
- [ ] [A05-07](areas/A05.md) 评估旧版 FSRS 参数 · IMPLEMENTED · 执行该测试并对照旧参数/新参数评价定义及无历史数据提示
- [ ] [A05-08](areas/A05.md) 模拟单次 FSRS 复习计划 · IMPLEMENTED · 定向执行测试，并核对输入区间、错误状态和图表数据
- [ ] [A05-09](areas/A05.md) 按不同参数比较未来复习工作量 · IMPLEMENTED · 对比两端计算窗口、卡片筛选、每日计数及结果图表
- [ ] [A05-10](areas/A05.md) 计算最佳期望保留率 · IMPLEMENTED · 核对搜索边界、停止条件、数据不足及推荐值写回行为
- [ ] [A05-11](areas/A05.md) 模拟器回填牌组选项草稿 · IMPLEMENTED · 检查取消不写入、确认后持久化并重开回显
- [ ] [A05-12](areas/A05.md) 勾选 FSRS 配置变更后的重排 · IMPLEMENTED · 以测试集合验证勾选/不勾选对到期日及复习日志的影响范围
- [ ] [A05-13](areas/A05.md) 浏览器展示 FSRS 难度、稳定度、可提取性 · IMPLEMENTED · 在无 FSRS memory state 卡片及 cards/notes 模式分别确认显示、排序
- [ ] [A05-14](areas/A05.md) 手动改到期日时限制 FSRS 排程 · PARTIAL · 逐项验证单卡/批量 set due 在 FSRS 下的允许范围、提示和记忆状态更新
- [ ] [A05-15](areas/A05.md) 浏览器批量手动评分限制 · PARTIAL · 分别在两后端尝试批量评分并核对 revlog、稳定度和到期日
- [ ] [A05-16](areas/A05.md) 统计中查看 FSRS 记忆相关数据 · PARTIAL · 对同一集合逐图比对，确认不支持时给出明确提示
- [ ] [A05-17](areas/A05.md) Core 读取旧版参数兼容 · IMPLEMENTED · 以含 v4/v5 参数的 collection fixtures 验证升级后保留值和 sched version
- [ ] [A06-01](areas/A06.md) 从普通牌组创建筛选牌组并提交名称 · IMPLEMENTED · 人工新建并重开牌组，确认名称及配置保存
- [ ] [A06-02](areas/A06.md) 第一搜索条件、卡数上限和排序 · IMPLEMENTED · 对不同搜索及排序配置构建牌组并核对卡片顺序
- [ ] [A06-03](areas/A06.md) 可选第二搜索条件、上限与排序 · IMPLEMENTED · 启用、禁用第二条件并实测候选集与优先级
- [ ] [A06-04](areas/A06.md) 筛选卡片是否重排程及再次延迟选项 · IMPLEMENTED · 分别测试重排程开关和三个答案延迟的实际到期日
- [ ] [A06-05](areas/A06.md) 构建筛选牌组：按配置选择符合条件卡片 · IMPLEMENTED · 在 Core 与 SQLite 后端分别构建并对照查询结果
- [ ] [A06-06](areas/A06.md) 预览近期新增卡 · IMPLEMENTED · 手工验证天数边界、重复预览及卡片重复选择行为
- [ ] [A06-07](areas/A06.md) 重建已有筛选牌组 · IMPLEMENTED · 重建前后核对匹配卡片及已有筛选牌组身份保持
- [ ] [A06-08](areas/A06.md) 清空筛选牌组：卡片返回原牌组 · IMPLEMENTED · 手工确认卡片回到原牌组且调度状态符合重排程配置
- [ ] [A06-09](areas/A06.md) 零匹配时的构建及允许空筛选牌组选项 · IMPLEMENTED · 分别关闭/开启允许空并实测零匹配构建及反馈
- [ ] [A06-10](areas/A06.md) 编辑现有筛选牌组配置 · IMPLEMENTED · 编辑后保存并重开，逐字段检查配置未丢失
- [ ] [A06-11](areas/A06.md) 删除筛选牌组 · IMPLEMENTED · 确认删除筛选牌组后卡片归属与普通牌组删除语义一致
- [ ] [A06-12](areas/A06.md) 搜索范围排除其他筛选牌组并避免重复抽卡 · IMPLEMENTED · 构造卡片已在另一筛选牌组的集合，确认不重复命中
- [ ] [A06-13](areas/A06.md) 单独预览新卡、复习提前、遗忘卡 custom study 变体 · IMPLEMENTED · 逐变体核对 Android 默认值、Dart 请求和生成的搜索条件
- [ ] [A06-14](areas/A06.md) 构建失败、空输入和重复操作的反馈 · IMPLEMENTED · 注入构建失败及快速重复操作，核实反馈、重试和集合不变量

### S07 浏览搜索、批量修改、笔记与 IO

- [ ] [A10-01](areas/A10.md) 从复习器进入浏览器、提交查询并呈现匹配卡片 · IMPLEMENTED · 在Android与Flutter实际集合各提交普通词和限定词，核对请求、结果及错误回显
- [ ] [A10-02](areas/A10.md) 空查询代表全库；未限定文本搜索字段内容 · PARTIAL · 对空集合、全字段内容及字段可见性，在Core与SQLite结果集逐一对齐
- [ ] [A10-03](areas/A10.md) 空格隐式 AND、显式 `and`/`or`、括号分组、前置 `-` 否定 · IMPLEMENTED · 对照Core测试补测混合优先级、嵌套否定及错误位置，再验UI错误呈现
- [x] [A10-04](areas/A10.md) 引号短语、部分引号限定值与转义 · VERIFIED · 将Core `parser.rs` 转义/引号测试逐项对照Dart：尾反斜杠、空引号、空格、冒号、括号、连字符；差异补齐并加对应测试。 固定 Core `e64c6b1a` `parser.rs` 原用例逐项与 Dart 对照，含尾反斜杠、空引号、ASCII/U+3000 空格、冒号、括号、连字符及奇偶反斜杠、部分引号和特殊值模式；新增 `official_vectors_test.dart` 四项精确 AST/错误类别及 payload 测试（测试叶 `95f1cb11043629fdb1edd5e55d1312999af7307a`），未改生产解析器。独立实际本地 Dart 3.13.7，52 个原锁 hosted 依赖及 54 个真实解析路径完整核验、158 源文件与 3846 个缓存文件前后精确，独立无外网且未启 loopback 的 namespace 不变；原锁不变。严格 format（11 文件零变化）、analyze、离线 enforce-lockfile、JS compile smoke（256191 B）、原编译产物实际 Node v24.24.0 执行 exit 0（无输出，独立无外网 namespace 前后不变）及来源校验通过；原 17 + 新 4 共 21/21 实际测试通过，Dart 子进程 exit 0（14.279 s，原日志 SHA256 `aedd9b7b9968cf95a5981d966588634652a79d2286d780f0d3f52d547ae41845`）；外层颜色标记文本匹配非零并非测试失败。Core 对内部转义空格的 `UnknownEscape.provided` 可能包含后续查询全文（固定 Core/nom8 源码证据）；Dart 保留较小的单反斜杠 payload，新增合成哨兵用例验证拒绝类别一致且不复制后续查询，引用原 `remaining` 行为未改。该额外诊断差异明确保留；不是所有 Core payload 逐字相等，也不是跨后端 SQL 或全平台 UI 证明。旧同解析器/原测试叶的正式 job 164391387568 和 push job 164391369304 各实际 17 通过、格式/静态检查通过；不将旧 CI 当新四项证据。提交前本地 21/21，最终仓库门以本 PR 实际检查为准；本项原 parser 验收已本地完成，VERIFIED 仅随最终正常合并生效。
- [ ] [A10-05](areas/A10.md) 冒号语法分派、大小写关键字及未知键作为字段名搜索 · PARTIAL · 比较未知限定符、冒号转义、字段名大小写及不存在字段在两后端行为
- [ ] [A10-06](areas/A10.md) `deck:` 牌组名、`did:` 指定牌组ID（含过滤牌组卡片）、`mid:` 笔记类型ID · PARTIAL · 验证同名、层级名、空格牌组名、ID列表与filtered deck；逐项确认Core/SQLite结果一致
- [ ] [A10-07](areas/A10.md) `note:` 笔记类型名称、`card:` 卡片模板序号/名称 · IMPLEMENTED · 用重名/不存在名称、多模板、序号0/1验证错误与匹配结果
- [ ] [A10-08](areas/A10.md) `tag:` 普通标签，`tag:re:`正则，`tag:nc:`去组合符标签 · IMPLEMENTED · 对大小写、层级标签、组合字符及非法regex验证Core/SQLite运行时结果
- [ ] [A10-09](areas/A10.md) `re:` 未限定正则；`nc:` 不区分组合符；`sc:` 忽略填空删除标记；`w:` 单词边界 · PARTIAL · 对照Core parser及sqlwriter测试全集，覆盖regex转义/非法模式、NFC、cloze、word-boundary及字段可见性 固定 Core `e64c6b1a` parser/sqlwriter/text/storage 与 regex 1.11.2 源码对照，非新增 Core runtime。原真实 CRLF 0/2（`(?mR)^$` 对 CRLF 中间误匹配及 lone CR/LF 漏匹配；原诊断 SHA256 `f72ca21f7ed890f2b770e5a435defa023f88a3bc8ffa705d44594422f89cbeaf`）；另原真实 2/5 暴露 Rust 合法冗余 ASCII 逃逸 `%` 及 astral surrogate 内部 `\B` 错误，两引擎27项诊断各8错暴露固定 `\xNN` 游标跳字。现修 CRLF 行边界不跨内部 CRLF、合法 ASCII 转义、局部 Unicode scalar 位置保护与固定 hex 游标，保留绝对锚、模式/范围/非法正则限制。真实 pinned Dart 3.13.7：parser24/24、SQL80/80（含空/全部排除字段受限恒假及否定/组合）；SQLite 3.54.1 官方 sqlite3.dart 3.9.1 native asset 与实际生产注册函数，组合定向28/28、全662/662（127.3426 s，日志 SHA256 `1f39e2d1fbfe38c90f988e6e8dce1f6d2ad49593635e2ed62558fa0f1ba8a91b`），同生产 helper JS/Node 有界861项。实际 Basic/Cloze、NFC/NFD历史存储、配置/隐藏字段、明确命名字段/全部字段别名、重音/字边界、cloze文本非提示、非法模式→新合法查询、Cards/Notes精确ID、真实等待队列 owner ABA/close、暖冷重开、raw12存储类型/HEX/REAL 位、quick_check、媒体字节与mtime及历史保持。历史非规范行仅为隔离旧数据fixture，不称编辑器可直接保存。三个包 strict format/analyze、真实 JS+Node/provenance 及 adapter native exe 编译通过（非新 Native Core/设备运行）。此前 App SQLite 新 typed 浏览器入口及6偏好+3真实owner/Widget测试候选在本地仅真实 Dart语法/局部格式校验，未执行本地 Flutter analyzer/Widget；SDK+依赖/产物容量与正常 runner 的受许可 loopback 两项独立阻塞。随后 #723 旧基线正式 App 1730 通过、2 跳过，9项真实具名App测试及Web三浏览器通过，非本次修复的新App/浏览器实证。固定 regex 1.11.2、regex-syntax 0.8.6 实际源码：`Regex::new` 默认 octal 关闭，数字反斜杠逃逸拒绝，`\<`/`\>` 与 braced start/end 同 Unicode/ASCII HIR，字符类内为非法断言。真实原生产定向19旧通过、4新增失败（日志 SHA256 `2d3ed3a00c9152eafaf44d45ddf6f4952e2bd24ae0e2a8e66384bb24aec70b5b`）：方向断言被拒、实际普通及字段/标签注册函数错误，显式 `\0` 查询未报错；三真实物理测试均到最终聚合失败断言，原 raw12/cold/媒体/历史断言已过。测试候选早期多余括号在源审中移除，实际 analyzer 的 Tag import 歧义及后续 formatter 子进程成功后的外层记录路径错误均独立留证，不算产品红。现仅在实际活跃逃逸及字符类原词法阶段拒绝数值反斜杠逃逸，方向别名复用 scoped Unicode/ASCII word class 和 scalar 位置守卫；真实 literal 奇偶反斜杠、有效 NUL hex、类内非法断言、verbose 注释数字及原非法 backreference 控制均保留。真实固定本地续验16步全 exit0，strict formatter119文件0改变、fatal analyzer clean；定向23/23（旧19+新4），完整 adapter698/698（104.939 s，日志 SHA256 `420b480cf4ee28f79c6e0e117a9d2b0604a9ab326840297be11637754ab43930`），Node256 MiB有界861旧+126新=987项，实际 native exe/Web JS编译、另3个JS/Node及来源校验通过。四新增真实 helper/三注册 UDF 与 field ordinal、NFC true/false 下 Cards/Notes/statistics、全排除字段和显式别名、非法→合法重试；空可见集合恒假不调用UDF，不宣称无目标时主动拒绝非法模式；暖/冷实际物理 raw12、quick_check、媒体字节/mtime与历史保持。实际隔离离线官方锁、SQLite asset与来源核验，无本次本地Flutter App/真实浏览器。另未合并 #726 的独立 WebKit 基线真红（日志 SHA256 前缀 `f8e581c1`，原controls disconnected/current=false，未到第2组完整physical）仍HOLD，不是本次新正则的通过或失败，不免除最终实际仓库门。原 raw hex 元字符及其它非法/完整regex等价、其它consumer、真实用户UI/设备及 Core runtime仍待，A10-09 保持 PARTIAL；最终本候选普通检查以实际结果为准。
- [x] [A10-10](areas/A10.md) `*` 通配符及转义通配字符；名称匹配规则 · VERIFIED · 精确对照Core wildcard转换，测前缀/后缀/多星号/下划线/转义星号及Unicode，记录每类字段差异 固定 Core `e64c6b1a` `rslib/src/text.rs` wildcard 转换及 `search/sqlwriter.rs` 各字段分支逐项源码对照（非新增 Core runtime）。普通文本 LIKE 包含匹配，命名字段值按完整字段及连续可匹配字段范围，命名字段的 `*`、`_*`、`*_` 不合并相邻范围；`*` 可匹配空字段，`_*`/`*_` 至少一个字符；全部字段别名另用 regexp_fields；字段名 exact 用完整 Unicode case fold，glob/名称正则沿 Core regex 简单折叠；牌组名层级与筛选牌组原归属 odid、笔记类型/模板名称 exact 与 glob、模板序号、标签非空白边界/层级各自验收，不将所有类别当一种 regex。前/后/多星、下划线、转义反斜杠奇偶、字面星/下划线/百分号/点、Unicode astral/组合字符/NFC、全折叠及大小写、字段/卡片序号和 Notes 去重均有精确正负匹配。真实本地 Dart 3.13.7：新增 `wildcard_parity_test.dart` 8 项，SQL 全包 67/67；新增 `wildcard_actual_test.dart` 7 项，实际锁定 sqlite3.dart 3.9.1 原生库 SQLite 3.54.1 与生产注册函数，真实 Cards/Notes 精确 ID、暖/冷重开、12 表存储类型和字段字节/REAL 位、媒体字节与 mtime、quick_check 保持，含真实筛选牌组原归属和不同字段/模板/标签独立控制。旧 SQL 62/2 实证暴露完整折叠与字段范围空分隔符错误，旧实际 adapter 5/2 发现 astral surrogate 内部空锚误匹配及测试漏列普通 😀 的真实 J 命中；修复后 regex 原 4+新 2 与 wildcard 7 定向 13/13，完整 adapter 647/647（119.006 s，日志 SHA256 `2344e34de5ca0af7bf952b25ea5a960f80740f76a48451a25eea8767011e61e4`）。独立无外网 namespace、真实离线锁与官方 native asset SHA 核验；两包 strict format/analyze、JS 编译、实际 Node smoke 与来源校验通过；adapter 原生 exe 编译通过（未将编译当运行）。Browser 默认上下文与实际 statistics 的 NFC/隐藏字段区别见 A10-25；不把 statistics 当实际 Browser UI。A10-09 保留独立 CRLF 锚差异。原 criterion 本地实证完成；最终常规 App/Web 仓库门以本 PR 实际结果为准，当前 Flutter SDK 容量不足未在本地跑 App，未声称新 Core runtime、全平台 UI 或实体设备验收；VERIFIED 仅随正常最终合并生效。
- [ ] [A10-11](areas/A10.md) `added:`/`edited:`/`introduced:` 天数，`rated:`/`resched:` 评分与手动重排 · IMPLEMENTED · 对0天、评分按钮及手动重排、跨日边界用固定时钟比对Core和SQLite
- [ ] [A10-12](areas/A10.md) `is:` 状态限定：new/review/learn/due/buried/buried-manually/buried-sibling/suspended · IMPLEMENTED · 构造每种队列/埋藏/暂停卡并比对命中，覆盖无效状态报错
- [ ] [A10-13](areas/A10.md) `flag:0..7` 与非法旗标输入 · IMPLEMENTED · 验证0–7、越界/非数字、结果与行色图例
- [ ] [A10-14](areas/A10.md) `prop:` 属性比较：ivl/due/reps/lapses/ease/pos/rated/resched/s/d/r、`cdn:`/`cds:` · IMPLEMENTED · 对`< <= = != >= >`、负due/rated/resched、浮点边界、自定义数据缺值和转义逐属性验算
- [ ] [A10-15](areas/A10.md) `cid:`/`nid:` ID列表，`dupe:`重复笔记查询，`has-cd:`自定义数据存在 · PARTIAL · 验证空/非法/大ID、重复字段规范化、缺失custom data以及Core/SQLite结果。[#699](https://github.com/JohnXu22786/anki-dart/pull/699) 仅新增实测、未改生产：真实 Native Core/SQLite 两端 Cards/Notes 的23个正例、8个错误（含 Unicode Nd 通过解析但 SQL 失败）、3个 dupe 规范化对照；相邻 >2^53 的精确 ID、卡片 signed-max、笔记 signed-max−1、前导零/重复/溢出/缺失，has-cd 对象/序列、JSON null 与缺失/大小写/转义/畸形数据；实际 Browser 空查询→单 ID→选择（真实批量/编辑入口可见）→非法查询清除旧行及入口→合法查询恢复未选中；两独立物理集合、12表及媒体 SHA/mtime、冷重开一致；未覆盖实际 Web/Apple 该功能用户路径、在途旧搜索 receipt/全部 ABA、额外序列/Unicode 畸形边界及完整平台对照，保持 PARTIAL 未勾选。
- [ ] [A10-16](areas/A10.md) `preset:` 牌组选项预设名搜索；转义和未知语法错误 · PARTIAL · 验证存在/缺失preset、冒号空值、坏数值/日期/regex及错误文本回显；避免把无效语法静默降级
- [ ] [A10-17](areas/A10.md) 查询排序、列排序及选中牌组过滤联动 · IMPLEMENTED · 核对每个可选排序方向、并列稳定性、切换牌组保留查询与重载行为
- [ ] [A10-18](areas/A10.md) 保存搜索、历史选择和编辑后再次提交 · IMPLEMENTED · 在设备重启后验证新增、重名、删除、回填编辑与直接应用历史项
- [ ] [A10-19](areas/A10.md) 高级字段搜索插入器生成字段查询 · PARTIAL · 逐项验字段、精确/空/非空/regex选项生成的查询，插入后提交并与Android对照
- [ ] [A10-20](areas/A10.md) 浏览器打开、结果操作、预览/编辑及返回路径 · IMPLEMENTED · 对空结果、查询错误、预览后返回、编辑后刷新及批量操作做平台集成验收
- [ ] [A10-21](areas/A10.md) 本地浏览器 preset: · IMPLEMENTED · [#620](https://github.com/JohnXu22786/anki-dart/pull/620) 建两个预设，比较普通及筛选牌组原始 did 的命中；Cards/Notes、未知及带引号名称、空预设、否定/分组和冷重开已在 Linux SQLite 实测；仍待 Web 等宿主及 Core 对照。
- [ ] [A10-22](areas/A10.md) 本地浏览器 dupe: · IMPLEMENTED · [#630](https://github.com/JohnXu22786/anki-dart/pull/630) 为同一类型制作两个首字段相同的笔记，比较重复结果；Linux SQLite 已验 HTML/媒体文件名、规范化开关、校验和碰撞排除、异类型及非首字段排除、Cards/Notes、引号/否定/分组、修改后刷新及冷重开不变；仍待 Web 等宿主和 Core 逐项对照。
- [ ] [A10-23](areas/A10.md) 本地浏览器 指定字段 Front: · IMPLEMENTED · [#636](https://github.com/JohnXu22786/anki-dart/pull/636) 跨两种字段顺序搜索同名字段并与所有字段通配比较；Linux SQLite 已验 Cards/Notes、同名不同序号、大小写/通配、未知字段、空/非空、正则/去组合符、否定分组、牌组筛选、编辑后刷新、旧资料库响应拒绝与冷重开；仍待 Web 等宿主及 Core 对照。
- [ ] [A10-24](areas/A10.md) 本地浏览器 deck:current · IMPLEMENTED · [#628](https://github.com/JohnXu22786/anki-dart/pull/628) 选中非默认牌组后核验父子路径；本地 Cards/Notes 的实际父子、独立筛选、引号/否定/分组、筛选牌原始归属、切换和改名及冷重开已验，仍待 Web 等宿主及 Core 对照。
- [ ] [A10-25](areas/A10.md) 本地浏览器 普通文本重音及字段可见性 · PARTIAL · 配置忽略重音并排除某字段后比较匹配 ID 原实际 Browser-default 编译镜像缺 normalizeNoteText/textSearchContext/regexFieldsByNotetype，`sc:` 异常、重音/隐藏字段与实际 statistics 有差异，非成功。当前真实 storage `executeSearchWithCollectionContext` 复用 statistics 当下配置：NFC、ignoreAccents、实际可见 field/sort ordinals、cloze type、null与显式空范围区分；空/全排除字段安全恒假，明确命名字段与全部字段别名各自语义，不回退全字段。真实 SQLite 两配置、Cards/Notes精确ID/真实字段及配置变化、NOT/AND/OR、错误后合法重试、实际 held owner ABA/close 与 sort prepare 失效、暖冷raw12/媒体/历史，见 A10-09 真实662/662及SQL80/80。仅同连接 Dart operation queue，不宣称跨连接SQLite snapshot。App controller source 在history前捕获真实 owner/epoch、合法先排 mode/sort/deck 于实际admission读取，同owner历史按提交顺序、旧rows不覆盖当前，实际 queue admission/await后/SQL和结果守卫；同owner已派发偏好写不能事后回滚。Core RPC 原样。9项新增App测试源码及三叶真实Dart语法/局部格式通过，未运行Flutter analyzer/Widget（SDK容量及真实runner两独立阻塞）；不把统计路径或独立存储API当用户Browser验收。`hasCardsMatchingSearch`等其他consumer、实际用户入口/设备与完整原判据仍待验证，A10-25 保持 PARTIAL。
- [ ] [A11-01](areas/A11.md) 输入搜索语句并执行浏览器查询，展示卡片/笔记结果 · IMPLEMENTED · 用实际活动集合验证查询、卡/笔记行模式和错误/空结果呈现
- [ ] [A11-02](areas/A11.md) 按标签、旗标、卡片状态、笔记类型等过滤结果 · IMPLEMENTED · 分别以实际标签、旗标、状态和笔记类型验证选中/清除及搜索条件组合
- [ ] [A11-03](areas/A11.md) 选择牌组范围并与用户查询组合 · IMPLEMENTED · 验证“全部牌组”与指定牌组、子牌组和带OR查询的范围语义
- [ ] [A11-04](areas/A11.md) 查看/选择最近搜索并清空搜索输入 · IMPLEMENTED · Android、桌面/Web分别确认重启恢复、重复项次序与清空行为
- [x] [A11-05](areas/A11.md) 将搜索命名保存、读取和删除 · VERIFIED · 真实验证添加同名、改名策略、删除取消、重开恢复及跨后端持久化；实际原生 Core/SQLite 使用集合 config savedFilters；命名保存、重复同名拒绝（区分大小写）、按名应用与提交、删除取消和确认、真实冷重开；捕获 owner/epoch 与一次性显示快照，过时或并发改动拒绝，已提交但回执不确定时阻止重复写直到显式读回；畸形配置只读兼容且严格写入拒绝，不覆盖原始字节。 [#687](https://github.com/JohnXu22786/anki-dart/pull/687) [正式 CI 52506172419](https://github.com/JohnXu22786/anki-dart/actions/runs/52506172419) App 162440264367 与 [同头 push 52506167038](https://github.com/JohnXu22786/anki-dart/actions/runs/52506167038) App 162440246012：analyzer clean，1530通过/2跳过；`browser_saved_searches_actual_test.dart` 两个具名实际 Core/SQLite Browser 路径验证同 profile ABA、跨 profile、Core 同 backend 导出导致旧视图失效、物理12表与媒体冷重开，SQLite RAISE(FAIL) 触发器回滚及 caller-owned transaction 保留；正式13项非 Apple 检查通过（Android 原生9、一般集成10），push Android 在集成0前 VmServiceDisappearedException，不视作具名功能回归或通过；当前 iOS/macOS 合并时排队，旧同 donor 正式 52496675362 15/15含 Apple 通过，非本次具名宿主验收。 [#690 既有证据](https://github.com/JohnXu22786/anki-dart/pull/690)。 [#691](https://github.com/JohnXu22786/anki-dart/pull/691) 补完原宿主验收；上游 d9bf072f 中 SaveBrowserSearchDialogFragment、SavedBrowserSearchesDialogFragment 与 SavedSearches：非空名称及查询、保存时去查询首尾空白、名称区分大小写且拒绝同名，按确切名称删除。上游无独立改名动作；改名策略为另名保存（旧名仍存在）后确认删除旧名，取消保留两项，不缩减原验收。实际稳定双后端 App：[#691 正式 CI 52811238011](https://github.com/JohnXu22786/anki-dart/actions/runs/52811238011) App 163473247248 与 [同头 push 52811225959](https://github.com/JohnXu22786/anki-dart/actions/runs/52811225959) App 163473204046 各 analyzer clean、1565通过/2跳过，实际 Native Core/SQLite Browser 命名搜索及失败原子性、caller-owned transaction、明确回执/不确定回执禁止重放、owner/epoch/ABA、畸形 BLOB 保留用例均通过。窄屏及键盘/放大字体的名称查询及三动作完整可访问、宽屏、只读恢复禁用删除与真实回执丢失后物理读回均实测。原生 Core 实际具名 A11-05 流程（integration_test/platform_acceptance_journey_test.dart）：push Android 163473203841、iOS 163473203989、macOS 163473204162、Linux 163473204231、Windows 163473204399 均通过，正式除 macOS 排队外其余四宿主同具名流程通过；iOS 实际手势在小视口连续覆盖结果、Apply 不提交且原两行可达，Submit 仅第二行。真实双 profile、跨 owner/ABA 的旧确认回调拒绝及关闭重开；集合 config savedFilters、其他物理12表与媒体不变（仅许可的保存映射及 col.mod 单调变化）。正式 Web 163473245505 与 push Web 163473203924 的 Chromium/Firefox/WebKit 逐引擎独立顺序、另名保存、同名拒绝、Apply 与 Submit、取消及确认删除、真实页面销毁未确认保存拒写、实际 IndexedDB 冷重开/双 profile 持久化，独立只读导出 SQLite 12表/config/media 验证和 pageErrors=[] 均通过；同 head 15/15 push，合并时正式 14/15、macOS 163473246094 尚排队，由同 head 已完成实际 macOS push 补证。真实宿主与模拟器、浏览器，不声称移动实体设备实测。验收源 head 00bf9ae866cb6e573e8dc51468cc082e27372484、正式预览 056e919d1929483db10281b87b600c73a396bd73，tree 45e05b85f52cbc0245fc624ec976cb6c5fbb4ea8；正常 squash 到 main 7c666c9bb08dc98b1f31634eba5cde455d7076a5，原四个验收 donor 字节不变，基线新增独立 A10 测试/文档七路径，不声称新组合树已执行上述 CI。原验收条件不变，完成真实添加同名、改名策略、删除取消、冷重开和跨后端持久化。
- [ ] [A11-06](areas/A11.md) 更换排序字段/方向并重查结果 · IMPLEMENTED · 逐个可排序列核验升/降序、无排序、笔记模式和重新打开恢复
- [ ] [A11-07](areas/A11.md) 开关可见列 · IMPLEMENTED · 验证应用后重开保持，未见一键恢复默认
- [ ] [A11-08](areas/A11.md) 调整列顺序 · IMPLEMENTED · 验证首末边界、取消与应用后重开
- [ ] [A11-09](areas/A11.md) 按已选行执行批量动作；查询变化时裁剪无效选择 · IMPLEMENTED · 验证搜索切换、隐藏行、跨页及全选范围；明确屏幕上的全选是可见结果还是所有匹配记录
- [ ] [A11-10](areas/A11.md) 批量暂停/恢复所选卡片 · IMPLEMENTED · 用Core集合验证暂停、恢复混合状态、撤销和结果刷新
- [ ] [A11-11](areas/A11.md) 批量埋藏/解除埋藏所选卡片 · IMPLEMENTED · 按今日/明日及混合选中状态验证埋藏/解除、刷新和撤销
- [ ] [A11-12](areas/A11.md) 删除选中卡片所属笔记 · PARTIAL · [#657 实际 Flutter app tests](https://github.com/JohnXu22786/anki-dart/actions/runs/51811765964/job/160178180354)（1466 通过、2 跳过）：实际 SQLite 与原生 Core 浏览器确认显示所选笔记及兄弟卡影响范围，取消、陈旧选择拒绝、删除和冷重开；SQLite 精确删除凭据的撤销/重做、队列中更新的历史头及同资料库 ABA 拒绝、保留原始数据和 keyed/legacy graves；Core 单次删除及当前通用 Undo/Redo 完成后权威状态、保留孤立 revlog、实际 graves 和返回丢失不重复提交。 显示笔记和兄弟卡影响范围，取消不得写入，确认后验证撤销；仍需各目标设备及实际 Web 路径验收，Core 通用撤销标签与步号不能证明特定删除身份（见 A20-10），未实现严格绑定该删除的 Core 撤销凭据。
- [ ] [A11-13](areas/A11.md) 批量添加/移除 marked 标记 · IMPLEMENTED · 验证大小写既存marked标签、混合标记选择、其它tag保留、撤销及Core持久化
- [ ] [A11-14](areas/A11.md) 批量设置旗标/清除旗标 · IMPLEMENTED · 逐旗标核验设定/清除、混合选择、排序/显示刷新及撤销
- [ ] [A11-15](areas/A11.md) 批量编辑标签 · IMPLEMENTED · 核对批量增删标签时混合选择的保留和撤销
- [ ] [A11-16](areas/A11.md) 批量移动到另一牌组 · IMPLEMENTED · 在预览后删除目标牌组并验证安全拒绝
- [ ] [A11-17](areas/A11.md) 对选中卡片重新定位学习顺序 · IMPLEMENTED · 实际Core集合验证仅新卡限制、边界值、取消不写入、执行后排序及undo
- [ ] [A11-18](areas/A11.md) 经 _batch 的操作可取消，删除例外见 A11-12 · IMPLEMENTED · 对18项操作逐一注入取消、无选择和部分失败，验证无副作用/正确撤销与用户反馈
- [ ] [A11-19](areas/A11.md) 转换笔记类型 · IMPLEMENTED · 核对字段和模板映射、取消及转换前后卡片数
- [ ] [A11-20](areas/A11.md) 重置进度 · IMPLEMENTED · 验证重置与撤销后的排程
- [ ] [A11-21](areas/A11.md) 批量改期 · PARTIAL · 检查越界天数、埋藏和筛选牌组
- [ ] [A11-22](areas/A11.md) 批量评分 · PARTIAL · 检查 FSRS 开启后的拒绝分支和撤销
- [ ] [A11-23](areas/A11.md) 文本替换 · PARTIAL · 分别验证有选择与无选择时的影响范围
- [ ] [A11-24](areas/A11.md) 导出选择范围 · PARTIAL · 同笔记选一张及多张卡，核对格式、范围和去重
- [ ] [A12-01](areas/A12.md) 从牌组/浏览器/复习上下文打开新笔记编辑器并加载默认草稿 · IMPLEMENTED · 在各入口确认牌组、调用方及草稿字段正确，旋转/恢复不丢数据
- [ ] [A12-02](areas/A12.md) 编辑已有笔记并加载字段、标签 · IMPLEMENTED · 用真实Core及SQLite各打开已有笔记，核对字段顺序、标签和返回状态
- [ ] [A12-03](areas/A12.md) 新建笔记时选择笔记类型并按类型重建字段草稿 · IMPLEMENTED · 覆盖 Basic、Cloze、自定义字段类型和切换后保留规则，确认字段不串位
- [ ] [A12-04](areas/A12.md) 从已有笔记复制内容作为新笔记草稿 · IMPLEMENTED · 验证复制后字段/标签继承、牌组选择及保存生成新ID而非覆盖原笔记
- [ ] [A12-05](areas/A12.md) 编辑字段文本并保存已有笔记 · IMPLEMENTED · 用真实集合保存后重开验证字段、标签、排序及持久化；验证重复点击不会重复写入
- [ ] [A12-06](areas/A12.md) 新建笔记时检查必填/可生成卡片字段并处理空字段 · IMPLEMENTED · 覆盖空首字段、无卡片、无效cloze和image occlusion各分支及用户确认后的行为
- [ ] [A12-07](areas/A12.md) 选择牌组后新建笔记并保存到目标牌组 · IMPLEMENTED · 实测更改目标牌组后保存，并验证浏览器/复习入口的默认牌组及取消行为
- [ ] [A12-08](areas/A12.md) 新增或移除笔记标签并保存所选标签 · IMPLEMENTED · 覆盖新增、移除、层级选择、大小写/重复标签和保存重开
- [ ] [A12-09](areas/A12.md) 添加笔记时保留设为 sticky 的字段，并允许切换字段 sticky 状态 · PARTIAL · 连续新增两条笔记并重启/切换类型，确认sticky索引和值的继承规则及保存时机
- [ ] [A12-10](areas/A12.md) 粘贴HTML或富文本时保留允许的格式并清理危险/不支持标签 · IMPLEMENTED · 实测浏览器、Office等HTML剪贴来源，确认样式、链接、表格和危险内容过滤
- [ ] [A12-11](areas/A12.md) 从剪贴板粘贴图像或HTML中图像并写入媒体字段 · PARTIAL · 分别验证HTML `<img>`、剪贴板bitmap、URI受限、媒体重名和取消粘贴的端到端结果
- [ ] [A12-12](areas/A12.md) 选择图片插入字段并在保存时物化媒体文件/引用 · IMPLEMENTED · 验证媒体写入、重名、取消/失败清理及笔记撤销后无孤儿媒体
- [ ] [A12-13](areas/A12.md) 对所选文本应用粗体、斜体、下划线等格式 · IMPLEMENTED · 真机验证多行/跨已有HTML标签选择，确认插入标记有效且光标位置正确
- [ ] [A12-14](areas/A12.md) 在字段选中文本后插入 cloze 标记并检查生成卡片 · PARTIAL · 提供同号和递增编号操作，验证多处挖空生成卡片；[#639](https://github.com/JohnXu22786/anki-dart/pull/639) 共享编辑器已接入菜单及工具栏安全选区操作，Linux SQLite 实测保存生成两种序号、取消与冷重开；仍待嵌套/更多标记兼容、原生快捷键与非填空类型警告，以及实际 Core/Web 等宿主验收。
- [ ] [A12-15](areas/A12.md) 为编辑操作提供撤销并在保存或切换字段后维持正确状态 · PARTIAL · 验证连续格式化、键入后撤销、字段切换、保存后撤销状态清空和系统返回未保存提示
- [ ] [A12-16](areas/A12.md) 插入、修改和移除图片遮挡笔记的遮挡、图像及辅助字段 · PARTIAL · 逐项确认遮挡画布入口、字段映射、编辑旧IO笔记及生成卡片行为；确认缺失入口前不判MISSING
- [ ] [A12-17](areas/A12.md) 离开编辑器前识别未保存修改并在适当时机丢弃临时媒体 · PARTIAL · 编辑后分别用系统返回和取消，核验提示与暂存图片清理；普通非 IO 字段/标签以实际加载及成功保存后的不可变基线判脏，逐项原样撤回可恢复干净状态；sticky 继承干净、有效复制草稿为脏。工具栏/页尾取消和系统返回统一当前归属/路由的弃稿确认；取消弹窗保留输入及私有暂存图片，脏草稿须明确弃稿才退出；旧确认不能退出新归属，重新确认仅退出捕获的旧路由并释放其本地内存，不向新集合清理。普通未提交 Save 在传输准入及验证/物化等待后首次写前重新核验实际 owner、content、draft、port、generation；同 ID 不授予跨集合写入权，旧回执不清理/重载/退出新归属且拒绝重试。阻止脏已有笔记的破坏性类型移除/恢复，不新增媒体删除或自动保存。 [#695](https://github.com/JohnXu22786/anki-dart/pull/695) [正式 CI 52571881228](https://github.com/JohnXu22786/anki-dart/actions/runs/52571881228) App 162665833254 及 [同头 push 52571871487](https://github.com/JohnXu22786/anki-dart/actions/runs/52571871487) App 162665798346：analyzer clean，各 1555 通过/2 跳过。实际 Widget 工具栏/页尾/系统返回、字段撤回、标签、sticky、复制草稿、旧确认、持有验证/保存回执与过期重试、脏类型操作、覆盖路由等；真实 SQLite 同 port A→B 同笔记 ID，含直接 Save 和私有暂存图片两路径拒写，12 表及媒体字节/mtime、发布及移入垃圾次数均为 0、冷重开数据不变；实际 Native Core 复制取消回归。正式 Web 162665833011 Chromium/Firefox/WebKit 四个 A19 具名路径及生命周期/SQLite 通过，真实保留/确认弃稿、同名冲突、嵌套复制保留父草稿、NFC 文件名、保存和冷开媒体均覆盖。正式 Linux/Windows 各 Core 14/一般验收 10、Android 一般验收 10、iOS 模拟器 10 通过；同头 push macOS Core 14/一般验收 10 通过；8 个 package 检查通过。正式 14/15（macOS 取消），push 14/15（已有 A01 Firefox 失败），未宣称任一整轮 15/15。 仍为 PARTIAL：原始字段逐字比较属保守处理，待核实上游换行归一化、IO/已提交待恢复工作流、进程重建/草稿恢复、不同 OS 原生返回/预测性手势与过渡、过期自定义嵌入回调、已准入 RPC 内途中归属变化的完整事务安全；一般宿主/模拟器验收不是实体设备此功能的逐项证明。
- [ ] [A12-18](areas/A12.md) 新笔记重复检测与提示 · PARTIAL · 同首字段重复时验证警示、继续保存和取消；本地 SQLite 与原生 Core 普通非 IO 新笔记同类型首字段重复的实时非阻塞警示已接入，保留原保存验证和取消路径；绑定当前 profile、collection owner、lifecycle、SQLite epoch/Core advisory epoch 与有序字段 ID/元数据，旧请求及 IME composing 不显示旧警示；Core 在独占集合 lease 内读取实际笔记类型和 NoteFieldsCheck，集合替换/恢复/同步入队即失效；上游同款字段高亮和翻译、IO 及实际设备/Web 此功能仍待验收；PR #673，formal 51962296943，App job 160658081356（1499 passed / 2 skipped）：实际 SQLite 新笔记重复警示、取消不写、继续保存一次、Basic/Cloze 选择、模板返回、真实同 profile ABA/跨 profile 隔离、12 表及媒体冷重开验证；实际首字段 NFC/HTML/媒体名/校验和及同类型区分，受控 Widget 最新请求/IME/未知错误/保存和类型管理元数据刷新均通过；Linux 构建及一般 Core 14/验收 8、Android 两 APK 与一般验收 8、macOS Anki.app 构建及一般 Core 14/验收 8、Windows/Web/adapter 625 等 14 项检查通过，iOS 合并验收时排队，随后取消，未验证，未宣称 #673 已验收原生 Core 实时重复警示或实际设备/Web 此功能；PR #675，formal 52123357159，App job 161173106676（1504 passed / 2 skipped，analyzer clean）：实际原生 Core 新笔记重复警示（NFC/HTML/媒体名、同类型区分、Basic/Cloze、字段 ID/元数据及模板返回），取消不写、继续保存一次、真实同 profile ABA 和跨 profile 同 ID 隔离，12 表及媒体冷重开；实际同 backend COLPKG 导出和导入期间 held/queued 旧 advisory 拒绝、未获准请求不发 NoteFieldsCheck、当前集合重新读取和源/对照物理数据验证，生命周期重叠、恢复失败及重试、离线同步/abort 调用顺序测试通过，原 SQLite 和 Widget 回归通过；Linux 构建及原生 14/一般验收 8、Android 两 APK 与一般验收、Windows/Web、adapter 625 等 13 项非 Apple 检查通过，iOS/macOS 合并验收时排队；未宣称真实网络同步、设备/Web 此功能、上游高亮/翻译或 IO 验收
- [ ] [A15-01](areas/A15.md) 从笔记编辑器打开图像遮挡编辑器，加载图像和遮挡字段 · PARTIAL · 用 `<img alt="x" src="a.png">` 和规范标记分别重开，核验原图及遮挡一致
- [ ] [A15-02](areas/A15.md) 矩形遮挡的创建、拖动、缩放、删除和边界约束 · IMPLEMENTED · 设备验收矩形创建/拖动/缩放及触及图像四边时不越界
- [ ] [A15-03](areas/A15.md) 椭圆遮挡的绘制、移动和调整大小 · IMPLEMENTED · 用同一图像在两端创建椭圆，核对保存后位置、尺寸与揭示效果
- [ ] [A15-04](areas/A15.md) 多边形遮挡逐点创建、撤销点、校验并完成 · IMPLEMENTED · 验证不足三点、共线点、边缘点及取消；对照上游确认点序和多边形命中一致
- [ ] [A15-05](areas/A15.md) 添加和编辑文字标签遮挡，限制标签字符并自动适配边界 · IMPLEMENTED · 多平台逐字检查标签保存后宽高、截断和遮挡揭示范围；确认超长输入给出可恢复反馈
- [ ] [A15-06](areas/A15.md) 对同编号遮挡分组，并拆分单个遮挡编号 · IMPLEMENTED · 用同组两处遮挡检查卡片生成与拆分后编号；核对分组、重编号和删除行为
- [ ] [A15-07](areas/A15.md) 旋转、镜像、反转及按遮挡范围裁剪原图并同步遮挡锚点 · IMPLEMENTED · 对四种变换分别验证像素朝向、锚点位置、裁剪范围和撤销恢复；测试失败时确认不会部分写入
- [ ] [A15-08](areas/A15.md) 读取标准遮挡标记的受支持子集 · PARTIAL · 用AnkiDroid历史样本、桌面生成样本和Dart往返样本交叉解析；对未知属性/版本变体记录兼容策略
- [ ] [A15-09](areas/A15.md) 拒绝畸形、不有限、越界、未知形状或不安全文本字段 · IMPLEMENTED · 与AnkiDroid比较拒绝条件；对畸形旧字段确认提示可理解、取消后原内容无损
- [ ] [A15-10](areas/A15.md) 编辑期间撤销/重做、取消不保存并恢复上一次状态 · IMPLEMENTED · 在Android返回键、Flutter返回键和取消按钮分别编辑后离开，确认原字段、原媒体均未被覆盖
- [ ] [A15-11](areas/A15.md) 确认后将遮挡标记及变换后媒体暂存到笔记字段并保存 · IMPLEMENTED · 新建及编辑各走一次真实集合保存，关闭重开验证标记、图像和卡片一致；检查重复保存及失败重试
- [ ] [A15-12](areas/A15.md) 新建遮挡笔记需有图像和遮挡；编辑已有图像时保持来源字段关系 · IMPLEMENTED · 验证空图、空遮挡、字段改动、牌组切换及保存异常；成功后恢复原牌组并确认重试不会重复建note
- [ ] [A15-13](areas/A15.md) 从相册/文件等入口提供图像并保留图片遮挡新增所需媒体 · PARTIAL · 分别在普通上传和变换后取消，核验孤立文件与共享引用
- [ ] [A15-14](areas/A15.md) SVG、动画或不支持图像格式导入时保持可预期兼容 · PARTIAL · 重开上游 SVG 笔记并变换。用多帧和超大图验证初次打开与变换失败后保护原文件
- [ ] [A15-15](areas/A15.md) 保存成功后刷新笔记内容；失败时保留可重试草稿并展示错误 · IMPLEMENTED · 注入媒体和Core保存失败，确认草稿不丢且重试幂等；保存成功后退出重开确认刷新字段

### S08 渲染、脚本、复习、输入和音频

- [ ] [A07-01](areas/A07.md) 复习页展示当前卡片正反面并显式翻到答案 · IMPLEMENTED · 两端逐模板验收答案显示、返回题面及加载错误恢复
- [ ] [A07-02](areas/A07.md) 评分并提交当前复习卡，推进队列 · IMPLEMENTED · 在Core和SQLite宿主验证四档评分、队列耗尽和提交失败重试
- [ ] [A07-03](areas/A07.md) 从工具栏和卡片菜单触发复习操作 · IMPLEMENTED · 对照工具栏溢出与卡片菜单，验证小屏、键盘和无障碍均可访问全部操作
- [ ] [A07-04](areas/A07.md) 埋藏当前卡，稍后或次日重新进入队列 · IMPLEMENTED · 验证学习卡与复习卡的当日埋藏边界、重启及下次队列恢复
- [ ] [A07-05](areas/A07.md) 埋藏当前笔记的所有相关卡片 · IMPLEMENTED · 用含多张卡的笔记验证全卡埋藏、可用性提示及队列刷新
- [ ] [A07-06](areas/A07.md) 暂停当前卡或当前笔记并从复习队列移除 · IMPLEMENTED · 验证暂停/恢复标记在重开集合和同步后保留，检查同笔记所有卡的范围
- [ ] [A07-07](areas/A07.md) 给卡片设置、切换或清除颜色旗标 · IMPLEMENTED · 验证实际持久化、重新载入旗标颜色及连续快捷键切换
- [ ] [A07-08](areas/A07.md) 标记/取消标记当前笔记 · IMPLEMENTED · 实测标记写入笔记、返回后星标刷新，确认卡片间共享笔记标记
- [ ] [A07-09](areas/A07.md) 撤销最近一次复习/卡片操作并恢复正确队列位置 · IMPLEMENTED · 验证回答、旗标、埋藏、暂停后撤销及队列已结束时恢复卡片
- [ ] [A07-10](areas/A07.md) 打开/关闭答案计时显示并暂停、恢复计时 · IMPLEMENTED · 验证后台、锁屏、切换应用后计时是否按偏好暂停并保持正确累计值
- [ ] [A07-11](areas/A07.md) 输入题目要求的文字答案并展示比对 · IMPLEMENTED · 比较多答案、标点/大小写和编辑返回时输入保留；输入行为及音频细节归A08/09
- [ ] [A07-12](areas/A07.md) 自动显示答案、自动评分或自动转到下一张卡 · IMPLEMENTED · 分别验收自动答题开关、切卡取消、前后台切换及媒体等待；媒体播放本身归A08/09
- [ ] [A07-13](areas/A07.md) 离开卡片编辑器返回时恢复当前题面、队列和计时 · IMPLEMENTED · 验证编辑返回及进程重建分别恢复卡面、输入状态、答案计时与队列位置
- [ ] [A07-14](areas/A07.md) 结束复习、重新载入下一卡或从错误状态重试 · IMPLEMENTED · 注入队列为空、collection切换、服务失败及页面dispose竞态，确认不会提交旧卡或泄漏计时器
- [ ] [A07-15](areas/A07.md) 处理卡面链接：音频分流、卡内锚点及确认后的受限外链导航 · PARTIAL · 明确支持的链接协议与目标行为，逐类验证外部链接、卡内锚点及未知scheme的处理策略。音频播放细节归 A09 [#685](https://github.com/JohnXu22786/anki-dart/pull/685) 真正接通共享卡面限定锚点、确认外链及拒绝路径；原生Core/SQLite实际App证据通过，整机/真实浏览器/完整上游行为仍待验收。
- [ ] [A07-16](areas/A07.md) 恢复复习检查点 · PARTIAL · 补问题面恢复并验证切换配置后旧检查点失效 Deferred: the question-side restoration candidate does not yet prove that stale runtime checkpoints are rejected after a profile or backend replacement, including switching away and back to the same profile. A legitimate persisted checkpoint must still resume on a normal cold start; an interrupted grade must not be submitted twice. Resume with actual question and answer restoration, owner-switch/replacement, normal cold reopen and in-flight grade cases; confirm queue and review-log persistence on the disposable collection.
- [ ] [A07-17](areas/A07.md) 重做上一步 · IMPLEMENTED · 撤销后重做并检查队列位置
- [ ] [A07-18](areas/A07.md) 重置进度 · IMPLEMENTED · 验证确认、取消和不支持的卡片提示
- [ ] [A07-19](areas/A07.md) 改到期日 · PARTIAL · 覆盖 FSRS、筛选和埋藏卡，不支持时数据不得变化
- [ ] [A07-20](areas/A07.md) 删除 · IMPLEMENTED · 核对受影响卡数和撤销
- [ ] [A07-21](areas/A07.md) 编辑标签 · IMPLEMENTED · 返回后刷新笔记和同胞卡
- [ ] [A07-22](areas/A07.md) 新增笔记 · IMPLEMENTED · 校验目标牌组和取消返回
- [ ] [A07-23](areas/A07.md) 当前牌组选项 · IMPLEMENTED · 修改后验证队列重载
- [ ] [A07-24](areas/A07.md) 当前及上一张卡片信息 · IMPLEMENTED · 首卡不能查看上一张，回答后核对 ID
- [ ] [A08-01](areas/A08.md) 点击显示答案 · IMPLEMENTED · 设备上核验触摸/键盘显示答案且不误触编辑框
- [ ] [A08-02](areas/A08.md) 回答 Again、Hard、Good、Easy · IMPLEMENTED · 对照四个按钮、快捷键和调度结果做真机验收
- [ ] [A08-03](areas/A08.md) 撤销、重做复习动作 · IMPLEMENTED · Core持久化后验证连续撤销/重做与反馈
- [ ] [A08-04](areas/A08.md) 编辑、标记、埋藏卡片/笔记、暂停、删除 · IMPLEMENTED · 逐项验证生产路由、确认取消和Core结果
- [ ] [A08-05](areas/A08.md) 播放媒体、退出、翻页、卡片信息及标签 · IMPLEMENTED · 在移动端、桌面分别确认边界卡片与退出语义
- [ ] [A08-06](areas/A08.md) 旗标颜色切换、取消旗标 · IMPLEMENTED · 覆盖全部颜色、重复切换及无当前卡状态
- [ ] [A08-07](areas/A08.md) 手势绑定映射到复习命令 · PARTIAL · 验证导入绑定与手动改绑分别可用，补齐缺失输入项及冲突提示
- [ ] [A08-08](areas/A08.md) 用户快捷键绑定、默认值及冲突处理 · PARTIAL · 验证导入绑定与手动改绑分别可用，补齐缺失输入项及冲突提示
- [ ] [A08-09](areas/A08.md) 屏幕答案按钮及其间隔提示 · IMPLEMENTED · 验证窄屏、隐藏按钮偏好、可访问标签及真实提交
- [ ] [A08-10](areas/A08.md) 九个用户动作槽位可被配置为工具栏动作并绑定快捷键 · PARTIAL · 验证导入绑定与手动改绑分别可用，补齐缺失输入项及冲突提示
- [ ] [A08-11](areas/A08.md) 四点/九点屏幕点击、双击和摇动等手势识别 · PARTIAL · 对照触摸区域、双击开关、灵敏度并做设备事件验收；逐项标记无平台采集的手势为不可用
- [ ] [A08-12](areas/A08.md) 左右/上下滑动依据方向与灵敏度触发映射命令 · IMPLEMENTED · 实机测四方向阈值、滚动冲突、选中文字状态及偏好极值
- [ ] [A08-13](areas/A08.md) 设置复习手势启用、九点角触控和滑动灵敏度 · IMPLEMENTED · 核验持久化、默认值/范围、重启后生效及关闭手势后的命令抑制
- [ ] [A08-14](areas/A08.md) 可配置键盘快捷键、冲突替换及恢复默认 · PARTIAL · [#653 实际 Flutter app tests](https://github.com/JohnXu22786/anki-dart/actions/runs/51793264949/job/160119320033)（1454 通过、2 跳过）：十项实际测试覆盖新增快捷键的 Android 编码映射、实际设置捕获与冲突替换、持久化/恢复默认、失败重试和四种跨页面排队保存边界、过期弹层/资料库拒绝、白板和编辑焦点保护；真实 SQLite 小键盘快捷键仅一次 Easy 评分及冷重开。 验证导入绑定与手动改绑分别可用，补齐缺失输入项及冲突提示；仍需完整导入/手动组合键、手势、冲突提示及各目标设备实际硬件输入验收。
- [ ] [A08-15](areas/A08.md) 鼠标滚轮/按键及方向键操作复习器 · PARTIAL · 桌面逐项核验方向键、滚轮、鼠标按钮及浏览器保留键，记录默认绑定
- [ ] [A08-16](areas/A08.md) 手柄按键映射与可配置绑定 · PARTIAL · 对目标平台逐键连接手柄验证A/B/X/Y及其余键；明确哪些键无映射，必要时补平台映射与测试
- [ ] [A08-17](areas/A08.md) 预览器左右滑动、前后切换和键盘导航 · IMPLEMENTED · 验证边界禁用、滑动方向、实体按钮和返回浏览器焦点
- [ ] [A08-18](areas/A08.md) 录音与保存按键 · PARTIAL · 从实际按键和工具栏分别核验录音与保存按键
- [ ] [A08-19](areas/A08.md) 白板命令 · PARTIAL · 从实际按键和工具栏分别核验白板命令
- [ ] [A08-20](areas/A08.md) 单条及全部提示 · IMPLEMENTED · 从实际按键和工具栏分别核验单条及全部提示
- [ ] [A08-21](areas/A08.md) 新增及改期 · IMPLEMENTED · 从实际按键和工具栏分别核验新增及改期
- [ ] [A08-22](areas/A08.md) 上一张卡信息 · IMPLEMENTED · 从实际按键和工具栏分别核验上一张卡信息
- [ ] [A08-23](areas/A08.md) 自动推进开关 · IMPLEMENTED · 从实际按键和工具栏分别核验自动推进开关
- [ ] [A09-01](areas/A09.md) 切换白板并按父牌组保留可见状态 · PARTIAL · 切换父子牌组及重启后验证可见状态隔离与恢复；[#643](https://github.com/JohnXu22786/anki-dart/pull/643) 已接入按资料库和所选学习牌组保存可见状态，本地 SQLite 父子/过滤牌组、冷重开及恢复等待期间误操作保护已实测。仍待实际 Core/Web、各设备/进程重启验收；白板启用与可见状态的独立语义及其他白板操作另验。
- [ ] [A09-02](areas/A09.md) 白板触控笔画输入、绘制与撤销历史 · IMPLEMENTED · Android设备验证触控/手写笔坐标、旋转与缩放
- [ ] [A09-03](areas/A09.md) 白板选择画笔颜色/粗细等工具状态 · IMPLEMENTED · 对照上游工具选项验证颜色预览、选中态及可访问性
- [ ] [A09-04](areas/A09.md) 清除白板、切换橡皮擦及绘图中命令限制 · IMPLEMENTED · 验证有/无笔画、绘画中点按答案和擦除的完整状态矩阵
- [ ] [A09-05](areas/A09.md) 导出白板图片 · IMPLEMENTED · 核对文件类型、颜色、背景和保存取消，记录格式差异是否接受；[#663](https://github.com/JohnXu22786/anki-dart/pull/663) 默认 JPEG95 与上游格式对齐，另保留显式透明 PNG，实际测试已覆盖共享导出编码、像素、取消/重试及资料库保护；仍待各目标宿主实际系统文件交付、Android/Apple/Web 白板导出和格式差异专项验收。
- [ ] [A09-06](areas/A09.md) 每张卡清除白板笔画、答面/换卡生命周期 · IMPLEMENTED · 连续答题验证问题侧清空及答面保留/清空策略符合预期
- [ ] [A09-07](areas/A09.md) 显示卡片上的音频播放按钮及隐藏偏好 · IMPLEMENTED · 验证偏好重启保留、隐藏链接时HTML原生音频标签行为
- [ ] [A09-08](areas/A09.md) 播放问题/答面音频及重播当前可见侧 · IMPLEMENTED · 真机确认焦点、快速重播、错误提示与耳机/扬声器切换
- [ ] [A09-09](areas/A09.md) 播放卡片字段内 `[sound:]` 媒体及 HTML 播放链接 · IMPLEMENTED · 实测多个媒体、缺失文件、链接点击及答面页面更新
- [ ] [A09-10](areas/A09.md) 自动播放及答面重播问题音频策略 · IMPLEMENTED · 对照自动播放设置验证翻面、恢复及多轨顺序
- [ ] [A09-11](areas/A09.md) 录制当前卡片个人语音、停止并保存临时录音 · IMPLEMENTED · 真机检验权限允许后录制、停止、文件存在及可播放
- [ ] [A09-12](areas/A09.md) 请求麦克风权限、拒绝时保持安全状态 · IMPLEMENTED · Android/iOS拒绝、永久拒绝、撤销权限后验证提示和恢复路径
- [ ] [A09-13](areas/A09.md) 录音回放、重新录制/丢弃及卡片更换时清理 · IMPLEMENTED · 验证录音可回放、重录替换、换卡/离开复习时释放资源且不误播旧卡
- [ ] [A09-14](areas/A09.md) 按卡片 TTS 标记解析文本与语言并合并播放 · IMPLEMENTED · 用Android/iOS引擎验证多段顺序、语言标签、空文本及不可用引擎
- [ ] [A09-15](areas/A09.md) 选择/筛选TTS语音、预览并播放 · PARTIAL · 接入选择和试听，验证无声音及切换引擎的错误处理 Deferred: the local voice picker candidate can preview a fallback voice if the selected voice disappears and does not yet prove that closing or replacing the review route stops its own playback without affecting an unrelated route. Resume with exact voice identity, isolated preview/stop, actual picker/search/copy, unavailable/error states and platform capability tests.
- [ ] [A09-16](areas/A09.md) 录音资源停止和释放 · IMPLEMENTED · 验证切后台、来电和离开复习器时停止播放及文件清理
- [ ] [A14-01](areas/A14.md) 学习正面由当前卡片模板生成并显示 · IMPLEMENTED · 在 Android、iOS、Web 实测 front template、字体和纵向滚动
- [ ] [A14-02](areas/A14.md) 显示答案面并切换正反面 · IMPLEMENTED · 核实答案面脚本链接与连续翻面在各宿主的行为
- [ ] [A14-03](areas/A14.md) 浏览器问题列按当前笔记卡片模板生成 · IMPLEMENTED · 用含多模板、媒体及空字段笔记验证问题列与学习面一致
- [ ] [A14-04](areas/A14.md) 浏览器答案列及预览刷新 · IMPLEMENTED · 比较切换卡片/编辑后答案列与Reviewer输出
- [ ] [A14-05](areas/A14.md) 按 Core 模板语法处理字段替换、条件、cloze 与模板错误 · IMPLEMENTED · 加入Core渲染样例验证条件字段、cloze和缺字段错误映射
- [ ] [A14-06](areas/A14.md) 应用字段过滤器：text、cloze、cloze-only、hint · PARTIAL · 以同一集合逐后端验证数学填空和图像遮挡卡可学习
- [ ] [A14-07](areas/A14.md) 输入答案过滤及比对 · PARTIAL · 实测组合过滤器、忽略大小写/标点规则与键盘提交
- [ ] [A14-08](areas/A14.md) 日文 furigana、kana、kanji 字段标记处理 · IMPLEMENTED · 用ruby与括号变体在Android及桌面核验读音显示
- [ ] [A14-09](areas/A14.md) TTS 过滤器为字段生成语音标记 · IMPLEMENTED · 验证语言、声音缺失及失败回退行为
- [ ] [A14-10](areas/A14.md) 卡片 CSS、主题类及视口尺寸应用于HTML · IMPLEMENTED · 跨平台验收自定义字体、媒体查询、深色主题和窄屏溢出
- [ ] [A14-11](areas/A14.md) 内嵌图片、音频及视频媒体展示/播放 · IMPLEMENTED · 验证本地媒体、缺失资源、多个音频及视频控制
- [ ] [A14-12](areas/A14.md) 经用户许可运行预览脚本，并限制能调用的宿主命令 · IMPLEMENTED · 验证拒绝、换面重新授权、过期令牌、未知 URL 和脚本导航
- [ ] [A14-13](areas/A14.md) 卡片脚本与 AnkiDroidJsAPI 方法可调用性 · PARTIAL · 若需兼容，逐项实现Dart host handler并补行为测试；否则用户文档明确这些卡片脚本API在预览中不可用
- [ ] [A14-14](areas/A14.md) 音频链接偏好及答案面评分控件显示 · IMPLEMENTED · 对照真实音频链接与答案模板，检查按钮隐藏后快捷键/触控仍可用
- [ ] [A14-15](areas/A14.md) 安全处理脚本、data URL 和未知协议链接 · PARTIAL · 安全审查协议白名单、外链/iframe/data URL及脚本注入，再对各平台做导航测试
- [ ] [A14-16](areas/A14.md) 编辑器未提交卡片的模板即时预览 · IMPLEMENTED · 修改字段/模板后核验预览更新、错误和保存后结果一致
- [ ] [A14-17](areas/A14.md) 卡片脚本 API · 握手及计数 · MISSING · 按权限逐项定义可调用范围、失败返回和版本握手，验证未授权模板不能读写集合或启动设备功能。 暂缓：固定上游 9 项 Promise API 中仅 3 个计数已具真实当前数据来源；init 仅有静态协议模型、未接入实际握手；现 Reviewer 无可证真实只读 ETA/4 个 nextTime 来源，固定 Core DescribeNextStates 可能更新 rollover/UTC offset 配置，不能当作无写入读取。现有脚本协议模型没有实际 Reviewer 方法入口；预览 Web iframe 的 allow-scripts opaque sandbox/CSP 不能证明任意脚本无法自导航及外传；Native WebView 的现有 JS/navigation/channel 也不足以证明无外部请求、设备权限和导航，暂不启用任意脚本。 恢复条件：先证明无宿主 RPC、无集合/设备访问、无外部请求及安全导航的逐文档/面用户授权隔离 renderer，且真实 owner/路由/卡片/面切换与 ABA 不复用；验证真实版本与失败 envelope、3 项真实计数及真实 ETA/nextTime 来源，Native/Core、SQLite 与 Web 三浏览器的实际用例须证明未授权及已失效 owner/卡片/面/路由/ABA 不执行或返回数据、不发生任何集合写入或设备调用，原 raw12/媒体/历史不变。不得以静态占位符、假握手、估算值或预览导航代替原 API。
- [ ] [A14-18](areas/A14.md) 卡片脚本 API · 评分前操作 · MISSING · 按权限逐项定义可调用范围、失败返回和版本握手，验证未授权模板不能读写集合或启动设备功能
- [ ] [A14-19](areas/A14.md) 卡片脚本 API · 卡片和牌组数据 · MISSING · 按权限逐项定义可调用范围、失败返回和版本握手，验证未授权模板不能读写集合或启动设备功能
- [ ] [A14-20](areas/A14.md) 卡片脚本 API · 语音合成 · MISSING · 按权限逐项定义可调用范围、失败返回和版本握手，验证未授权模板不能读写集合或启动设备功能
- [ ] [A14-21](areas/A14.md) 卡片脚本 API · 查询与界面 · MISSING · 按权限逐项定义可调用范围、失败返回和版本握手，验证未授权模板不能读写集合或启动设备功能
- [ ] [A14-22](areas/A14.md) 卡片脚本 API · 翻面与评分 · MISSING · 按权限逐项定义可调用范围、失败返回和版本握手，验证未授权模板不能读写集合或启动设备功能
- [ ] [A14-23](areas/A14.md) 卡片脚本 API · 标签与语音识别 · MISSING · 按权限逐项定义可调用范围、失败返回和版本握手，验证未授权模板不能读写集合或启动设备功能

### S09 统计与卡片信息

- [ ] [A16-01](areas/A16.md) 打开集合统计页并加载报表 · IMPLEMENTED · 在 Android 与各 Dart 平台以实际集合核对报表打开、返回及刷新
- [ ] [A16-02](areas/A16.md) 今日回答数和正确率 · IMPLEMENTED · 用同一集合与跨日边界对照Android、Core及SQLite摘要
- [ ] [A16-03](areas/A16.md) 查看牌数图并按活跃/暂停/搁置卡片分组 · IMPLEMENTED · 覆盖新卡、学习中、暂停、搁置和分隔非活跃卡偏好
- [ ] [A16-04](areas/A16.md) 查看新增卡片图 · IMPLEMENTED · [#631](https://github.com/JohnXu22786/anki-dart/pull/631) 验证新增区间和筛选牌组；本地 SQLite 已实现实际新增日桶，Linux 测试覆盖跨日边界、筛选牌组与原始归属、非活跃卡、日期范围独立以及冷重开，仍需各端与同一集合 Core 对照。
- [ ] [A16-05](areas/A16.md) 查看未来到期图 · IMPLEMENTED · [#638](https://github.com/JohnXu22786/anki-dart/pull/638) 建立本地等价计算或对不支持路径显示明确限制，并核对学习/复习队列；Linux SQLite 已验学习/复习及筛选队列原始到期日、跨日秒数、非活跃卡、积压、日期范围独立及重开，仍待各端和同一集合 Core 对照。
- [ ] [A16-06](areas/A16.md) 查看间隔分布图 · IMPLEMENTED · [#625](https://github.com/JohnXu22786/anki-dart/pull/625) Core 不可用时现有本地间隔图已接通；长短、零天、筛选及冷重开已实测，仍需在 Web 等宿主和同集合 Core 对照中核验桶边界，保留错误与空态验收。
- [ ] [A16-07](areas/A16.md) 查看稳定性、难度及可检索性图 · PARTIAL · Core不可用时明确逐图缺失；以不同FSRS参数核对值与空数据处理；本地 SQLite 同一次选卡扫描读取实际持久化 FSRS s/d，不从易度或间隔估算；严格 canonical TEXT/UTF-8、BOM、可选字段、重复及非有限值检查，未知不计作零样本。稳定性按 Core f32 四舍五入饱和 u32 天数，难度归一化 f32 百分比桶及中位数，已知空图保留且 proto3 零平均字段省略；异常按图隔离，原易度及其他报告字段序列化字节不变。真实 DeckPicker → Statistics 本地空及非空页面显示天数、百分比、中位数，区别空与不可用；可检索性明确需要 Core，不新增跳转/导出/打印动作，原 Core 展示路径保留。 [#701](https://github.com/JohnXu22786/anki-dart/pull/701) [正式 App 163551554166](https://github.com/JohnXu22786/anki-dart/actions/runs/52834279727/job/163551554166) 与 [同头 push App 163551515219](https://github.com/JohnXu22786/anki-dart/actions/runs/52834268690/job/163551515219) 均 analyzer clean、1571 通过/2 跳过；`statistics_fsrs_graph_actual_test.dart` 四个具名实测覆盖精确 f32/零字段 wire、SQLite 实际物理集合宽 ID/父子及筛选牌组/非活跃状态/日期范围独立/畸形数据与 owner ABA、实际 DeckPicker 本地图表及 owner 过期、真实 pinned Native Core 与 SQLite 同一物理种子及两种真实 FSRS 参数逐桶/中位数/空与零完整消息对照、12 表与媒体冷重开不变。旧易度回归通过。正式及同头 push 均 13/15 成功（8 package、App、Linux/Windows/Android、Web 三浏览器通用基线），合并时 iOS/macOS 均排队，未声称 Apple 或各平台图表专项实测。 仍需本地可检索性真实 FSRS 计算、不确定非 canonical 序列/格式语义及 Web 与各目标宿主实际图表路径/上游完整等价性；平台基线非图表专项验收，A16-07 保持 PARTIAL。
- [ ] [A16-08](areas/A16.md) 每日复习次数及耗时 · PARTIAL · 跨日、学习日切换、牌组筛选和长区间对照AnkiDroid；[#679](https://github.com/JohnXu22786/anki-dart/pull/679) 正式 CI 52167622009：App 1515 通过、2 跳过，分析通过，实际 pinned Core 与 SQLite 同一合法历史对照每日次数及毫秒耗时，4 AM 非午夜学习日、边界前后、父子牌组及过滤牌组原归属、7/31/365 日及全部历史下界、12 张表与媒体冷重开无写入；真实本地页面验证按日选择、五类统计、0 与缺失/错误区别、窄屏大字、最早日期懒加载、owner ABA；`statistics_media_repository_test.dart` 固定时间边界通过。 仍需完整 AnkiDroid 对照、未来/无效复习记录策略差异、每周聚合、设备和 Web 实际图表及跨平台完整验收。
- [ ] [A16-09](areas/A16.md) 按小时和回答按钮统计 · IMPLEMENTED · [#641](https://github.com/JohnXu22786/anki-dart/pull/641) 本地 SQLite 已接入小时与答题按钮图，实测 30/90/365 天与全部历史、当前偏移、有符号边界、牌组过滤、异常小时数据只使小时图不可用而保留其余统计；用多时区与不同按钮 revlog 对照同一真实 Core 集合，并验收 Web 等宿主用户路径。
- [ ] [A16-10](areas/A16.md) 按牌组搜索并切换时间跨度过滤统计 · IMPLEMENTED · 验证子牌组、标签/复杂搜索、空结果及时间跨度边界与Android一致
- [ ] [A16-11](areas/A16.md) 调整并保存统计图偏好 · PARTIAL · 核对周起始日保存和本地不可用提示；本地 SQLite 现有统计入口绑定当前 profile/admission，周起始日和积压显示采用按 profile 隔离的设备本地偏好，严格读取、保存回读、错误/重试、旧 owner/ABA 防护；仅改变图表显示，不重新查询或修改集合；本地 inactive count 分离仍不可用，Core 路径不变；PR #671，formal 51932472128，App job 160564390201（1496 passed / 2 skipped）：实际 DeckPicker→Statistics 路由、周起始日选择/积压显示、保存回读与错误/不确定提交、同 profile ABA/跨 profile 隔离、12 表冷重开及图表原始报告不变；SharedPreferencesAsync 使用 in-memory platform 后端与新实例回读，非 OS 进程重启持久化；Linux 构建和一般 Core 14/验收 8、Android 两 APK 与一般验收 8、Windows/Web 三浏览器/adapter 625 等 13 项非 Apple 检查通过，Apple 排队；未核验 Core 偏好功能、OS 原生偏好持久化或设备/Web 的此功能
- [ ] [A16-12](areas/A16.md) 打印/导出统计报表为PDF · PARTIAL · 在Android、桌面和Web验证纸张分页、中文字体、取消及保存目标
- [ ] [A16-13](areas/A16.md) 从学习或浏览入口打开当前卡片信息 · IMPLEMENTED · 真机验证学习、浏览器两种来源、返回位置及无当前卡状态
- [ ] [A16-14](areas/A16.md) 展示卡片/笔记字段、模板及调度信息 · PARTIAL · 对照AnkiDroid卡片信息全部字段、模板/调度状态、缺卡及已删除笔记；[#667](https://github.com/JohnXu22786/anki-dart/pull/667) 本地 SQLite 浏览器实际卡片详情补充有序字段、模板（含 c2）、过滤牌组原始牌组/预设、原始位置与原始到期日区分、已存 FSRS 稳定性/难度及原始自定义数据；同配置 ABA/切换配置使旧详情失效。仍需 AnkiDroid 全字段对照、Core 与实际 Web 卡片详情、设备验收以及计算型 FSRS 回忆概率；既有 Core 路径保持原样，未证明其只读或字段等价。
- [ ] [A16-15](areas/A16.md) 查看单卡复习日志及每次回答详情 · IMPLEMENTED · 用学习、复习、重学、过滤牌组样本核对排序、类型、间隔、耗时与时区
- [ ] [A16-16](areas/A16.md) 仅卡片模式单选可查看卡片信息 · IMPLEMENTED · 分别验证零选、单选、多选和笔记模式
- [ ] [A16-17](areas/A16.md) 统计筛选、范围和本地/Core支持能力之间保持数据语义一致 · PARTIAL · 以同一集合比较所有图、牌组过滤、天数/日界；给出缺图提示或补全实现后再关闭
- [ ] [A16-18](areas/A16.md) 记忆保持率 · IMPLEMENTED · [#655 实际 Flutter app tests](https://github.com/JohnXu22786/anki-dart/actions/runs/51736380930/job/159936881097)（1444 通过、2 跳过）：三项实际测试验证原始毫秒下界及六时间段、真实文件 SQLite 父/子/过滤/对照牌组各自筛选、31→7→365 天范围、年轻/成熟成功失败四桶、七表与冷重开序列化结果不变、Widget 加载/错误/已知零和缺能力区分。 核对相同时间窗、无数据和非零桶值；仍需同一真实 Core 集合逐桶对照、Web 和各目标设备实际图表验收；iOS 未运行。
- [ ] [A16-19](areas/A16.md) 易度分布 · IMPLEMENTED · [#649 实际 Linux Flutter 测试](https://github.com/JohnXu22786/anki-dart/actions/runs/51713172436/job/159861906706)（1435 通过、2 跳过）：原始 u16 易度桶和 f32 中位数、真实临时 SQLite 父子/筛选牌组、非活跃卡、按实际卡片记忆状态排除 FSRS、日期范围独立、冷重开数据不变；异常有效易度输入仅令该图不可用，其他图表完整 proto/序列化字节不变，同资料库生命周期过期查询拒绝，Widget 核验筛选、已知空、不可用与加载/错误。仍需同一真实 Core 集合逐桶对照、相同时间窗/无数据/非零桶值及 Web 和各目标宿主实际图表验收；Apple 未运行完成；FSRS 难度统计另见 A16-07，不据此开放图表跳转、打印或 PDF。
- [ ] [A16-20](areas/A16.md) 复习日历 · IMPLEMENTED · [#661 实际 Flutter app tests](https://github.com/JohnXu22786/anki-dart/actions/runs/51821820860/job/160210305972)（1471 通过、2 跳过）：五项新增测试覆盖按同一调度快照的学习日日历日期和跨年/DST、窄屏大字体、零值/缺能力/错误、84 日分页及范围重置；真实文件 SQLite 父/子/过滤/对照牌组、7/31/365 日与独立全部日历历史、学习日边界、同资料库 ABA 与切换资料库后旧读取/导航拒绝、冷重开及七表/原报表字节不变。已有 Core 日历行为测试亦通过。 核对相同时间窗、无数据和非零桶值；仍需同一真实 Core 集合逐日对照、实际 DeckPicker 完整用户入口及 Web 和各目标设备实际图表验收；本地未开放日历跳转、周起始持久化、打印或 PDF。
- [ ] [A16-21](areas/A16.md) 查看上一张卡片信息 · IMPLEMENTED · 验证首张、撤销后和切换牌组后目标 ID
- [ ] [A16-22](areas/A16.md) 统计图跳转搜索结果 · IMPLEMENTED · 核验牌组、时间和分桶条件合并后的命中数

### S10 设置、生命周期、提醒及系统入口

- [ ] [A22-01](areas/A22.md) 打开设置、按分组浏览并搜索偏好 · PARTIAL · 对 `preference_headers.xml` 全分组逐项核对；仅将明确平台专有项目列为排除，补齐缺组及可达性验证
- [ ] [A22-02](areas/A22.md) 修改主题（跟随系统/亮/暗）和应用语言 · IMPLEMENTED · 实机切换三种主题及语言，重启后核实显示与设置持久化
- [ ] [A22-03](areas/A22.md) 控制复习器答题按钮显示、Hard/Easy 隐藏、答案按钮位置及顶栏 · IMPLEMENTED · 在答题前/答题后及不同按钮位置实测可见性、顺序、无障碍焦点
- [ ] [A22-04](areas/A22.md) 配置点按/角落手势、滑动灵敏度及双击超时 · IMPLEMENTED · 设备实测四点/九点、边界灵敏度、双击超时及屏幕阅读器冲突
- [ ] [A22-05](areas/A22.md) 显示或隐藏复习器音频播放按钮 · IMPLEMENTED · 分别在 Core/SQLite collection 实测偏好存储、重载后的控件和媒体播放；确认切换 collection 不串值
- [ ] [A22-06](areas/A22.md) 设置复习页垂直居中和屏幕常亮 · IMPLEMENTED · Android熄屏/旋转实测；逐平台确认 wakelock 插件支持与失败退化行为
- [ ] [A22-07](areas/A22.md) 调整卡片、图片与答题按钮缩放 · PARTIAL · [#627 实际 Flutter app tests](https://github.com/JohnXu22786/anki-dart/actions/runs/51801877456/job/160146718275)（1458 通过、2 跳过）：实际 Settings/XML 验证三种独立缩放上下限、非步进合法原值、当前键优先、取消/应用及新 SharedPreferencesAsync 和重建页面回读；实际 Reviewer 最大/最小缩放、窄屏双倍系统字体、图片平面 3×/0.5× 变换及最大横向可触达拖动、拖动不提前翻面/评分、可点击答题仅记录一次。 覆盖上述上下限、重启回读及窄屏大字体布局，确保合法原值可保留；仍需实际进程重启后的物理偏好回读及各目标设备实际显示和输入验收。
- [ ] [A22-08](areas/A22.md) 导入显示偏好并预览兼容键 · PARTIAL · 导入各项原生上下限并回读，核验预览和实际值一致、未知项及取消不改原值
- [ ] [A22-09](areas/A22.md) 配置卡片浏览器字体大小及媒体文件名显示 · IMPLEMENTED · 在浏览器页验证字体边界、文件名开关、刷新及持久化，并核对桌面/移动布局
- [ ] [A22-10](areas/A22.md) 设置学习日切换、提前学习/折叠时间及复习时间限制 · PARTIAL · 对照 XML 默认值/范围及 Core 默认值；实测跨日切换、超时结束与调度效果
- [ ] [A22-11](areas/A22.md) 管理自动备份频率/保留份数及本地备份清理 · PARTIAL · 核实所有 XML 备份键、默认及 Core/SQLite映射；实际生成多份备份验证保留与删除边界；Core 最小间隔编辑范围 5–99999 分钟，原始显示值不静默钳位；原有非零日/周/月边界不变。四项 Core 备份偏好仅写 backups 子消息，实际独占 Get/Set/Get 比对完整已显示配额及完整读回；绑定后端、集合路径、profile、生命周期与 advisory epoch，旧对话框/覆盖路由、过时或漂移配额拒写；回执丢失后阻止重放，要求同 owner 显式只读重载。保留清理启用确认及完整配额验证，不确定时阻止启用/预览，允许同 owner/path 停止已启用清理；不新增删除或修剪路径。 [#689](https://github.com/JohnXu22786/anki-dart/pull/689) [正式 CI 52512094140](https://github.com/JohnXu22786/anki-dart/actions/runs/52512094140) App 162460126409 与 [同头 push 52512085350](https://github.com/JohnXu22786/anki-dart/actions/runs/52512085350) App 162460097270：analyzer clean，各 1536 通过/2 跳过；`core_backup_preferences_test.dart` 三项实际 Native Core FFI 与三项 host wire/Flutter widget 用例均通过：默认配额 30/12/10/9、5/99999 边界及非法值、仅 backups 的请求和其他偏好不变、完整配额漂移、实际提交后响应丢失不重试、物理冷重开与其他表/媒体不变、同 profile ABA/跨 profile/正常同步失效、实际对话框取消/替换/覆盖及清理开关安全。原 host wire 测试另确认历史区间外值仍显示，不冒充物理 Core 证据。两轮 Linux/Windows 实际 Core 集成 14 项及一般集成 10 项通过，8 个 package gates 通过；同头 push Android 原生9、一般集成10、Web Chromium/Firefox/WebKit 及 SQLite smoke 均通过；正式 Android 集成在 0 项时 registerService: (-32000) Service connection disposed，正式 Web 因 A01 Firefox 父节点 locator 失败；保留失败记录而非标绿，不视为具名 A22 设备/Web 验收。iOS/macOS 合并时排队。 原验收条件不变；仍待 XML 的零值/上限、Core 与 SQLite/Web 策略对账、真实自动调度与日历保留、生效时真实有效包的物理存留/删除边界及畸形时间戳或符号链接安全保护；各平台具名 A22 流程仍待验证，不标 VERIFIED。；既有原生 opt-in 自动清理结构门禁：在 force:false/prune:true 的独占 Core CreateBackup 请求前全量即时枚举 automatic 目录（不依赖预览或过滤后的 history），按 pinned Core e64c6b1 backup.rs 与 Chrono 0.4.41 解析器保守覆盖数值文件名，拒绝非标准/非法 Gregorian 日期、当地 DST 缺口、非正年份、闰秒、非补零和 Rust Unicode 空白候选；核实 nofollow 的 backup/automatic 直接所属目录和普通非空、可读文件，读取前后复核类型/边界/大小/mtime。发现风险时抛错并走原自动备份失败提示，0 Core 传输调用，不改原字节、名称、mtime，绝不转 protected 或改清理 flag；无关 export/manual/其他扩展名忽略，正常路径及原手动/受保护备份保持不变。 [#693](https://github.com/JohnXu22786/anki-dart/pull/693) [正式 CI 52522943209](https://github.com/JohnXu22786/anki-dart/actions/runs/52522943209) App 162496709390：analyzer clean，1542通过/2跳过；`automatic_backup_directory_guard_test.dart` 五项真实临时 filesystem/生产 flow + transport 计数及一项真实 Native Core FFI genuine 自动备份包/风险阻断/冷重开均通过。正式宿主用例验证原请求及手动/受保护路由、非法/非标准数值名称、DST 条件分支、外链/断链/目录/FIFO/目录链接/零字节/不可读文件拒绝且物理保留，真实 Core 包和集合冷读保留；本地指定 TZ=America/New_York 额外实测 DST 缺口分支及5项通过，原有备份/策略/flow 回归61项通过。正式 Linux 162496709241、Windows 162496709454 各 Core14/一般集成10通过，Android 162496709327 原生9/一般集成10通过，正式与同头 push 合计8个 package gate 成功；[同头 push 52522936627](https://github.com/JohnXu22786/anki-dart/actions/runs/52522936627) Web 162496687402 lifecycle、Chromium/Firefox/WebKit SQLite smoke 均通过且 pageErrors=[]，正式 Web 162496709323 的 A01 Firefox restored parent locator 失败如实保留；合并时 push App 162496687582 运行中，iOS/macOS 排队，未据此声称全部 CI 绿或具名设备/Web A22 验收。 结构校验不等价于包完整性：非空但实质损坏的 colpkg、外部进程并发替换（TOCTOU）、硬链接/Windows reparse 与原生平台特殊类型行为仍需验证；未引入零值、改变原日历/保留/删除规则或宣称 Core、SQLite/Web 策略等价。真正有效包全量物理验证、自动调度和存留/删除边界及原验收全部仍适用，保持 PARTIAL 未勾选。
- [ ] [A22-12](areas/A22.md) 固定工具栏操作及配置用户槽位 · IMPLEMENTED · 重启后核对固定操作和九个用户槽位的目标
- [ ] [A22-13](areas/A22.md) 复习器键盘快捷键与自定义工具栏按钮 · PARTIAL · 按 A08 的键表验证导入、改绑及恢复默认
- [ ] [A22-14](areas/A22.md) 开发者调试与实验项 · PARTIAL · 对照附录逐键核验，保留平台调试与用户功能的区别
- [ ] [A22-15](areas/A22.md) 通知、复习提醒、同步端点/凭据及备份目录等系统级偏好 · PARTIAL · 按文件和键逐项反向追踪到页面、服务、权限及测试；明确未移植项的状态和关闭条件
- [ ] [A22-16](areas/A22.md) 旧键读取及替代设置迁移 · PARTIAL · 对旧键缺失、冲突及无效类型确认回退顺序和重开值
- [ ] [A22-17](areas/A22.md) 从牌组页手动启动普通同步并显示完成或失败结果 · IMPLEMENTED · 真实手动同步用户路径和结果/持久化未验证；在许可的隔离回环端点测试原生 Core；Web 需明确不可用且不改数据
- [ ] [A22-18](areas/A22.md) 全量同步冲突时选择保留本地或远端并二次确认覆盖 · PARTIAL · FULL_SYNC 冲突不得默认覆盖；隔离双集合检查选择、二次确认/取消、备份、调度及媒体一致性
- [ ] [A22-19](areas/A22.md) 显示媒体同步进度并允许取消或恢复查看 · PARTIAL · 真实大媒体进度、停止、重开恢复和哈希未验；核对后台/通知差异及部分文件安全
- [ ] [A22-20](areas/A22.md) 全量下载覆盖本地前安全备份当前集合并等待完成 · IMPLEMENTED · 实际同步调用的备份先后顺序、失败安全回滚和可读快照未验；不得混淆服务器备份，核实 Core 不含媒体
- [ ] [A23-01](areas/A23.md) 从牌组菜单进入提醒管理，并区分全局与指定牌组范围 · IMPLEMENTED · 在Android与非Android确认入口、牌组上下文和返回后刷新一致
- [ ] [A23-02](areas/A23.md) 创建、编辑、删除、启停提醒并持久化 · IMPLEMENTED · 对照迁移/重启后的启停与删除结果，并验收UI错误提示
- [ ] [A23-03](areas/A23.md) 提醒时间按本地时区每日触发，跨夏令时保持墙钟时间 · PARTIAL · 验证连续七天及夏令时切换时每个启用日按时提醒且只触发一次
- [ ] [A23-04](areas/A23.md) Android定时响铃时读取最新牌组到期数并按提醒条件决定是否通知 · IMPLEMENTED · Android设备验收锁屏后台触发、集合忙时重试以及通知决策
- [ ] [A23-05](areas/A23.md) 按全局或指定牌组范围计算待复习数，牌组已删除时不错误通知 · IMPLEMENTED · 覆盖嵌套牌组、已删牌组和过滤牌组的实机验收
- [ ] [A23-06](areas/A23.md) 阈值、当天已复习抑制条件控制提醒资格 · IMPLEMENTED · 实测阈值边界、当天已复习与跨日后发送
- [ ] [A23-07](areas/A23.md) 通知权限请求及拒绝/不支持时保留配置并展示原因 · IMPLEMENTED · Android 13+通知权限、精确闹钟拒绝/恢复均需设备验证
- [ ] [A23-08](areas/A23.md) Android取消旧闹钟后再授权和重排，避免旧时刻误触发 · IMPLEMENTED · 设备上快速编辑时间并拒绝权限，确认旧时间不再触发
- [ ] [A23-09](areas/A23.md) 重启、系统时区变更或应用恢复时重建/协调已存闹钟 · PARTIAL · 核对AndroidManifest接收器、厂商省电策略及重启后实机恢复
- [ ] [A23-10](areas/A23.md) 前台恢复时检查需在前台执行的提醒，并避免同一天重复评估 · IMPLEMENTED · 真机验证resume、跨午夜及重复resume不重复发送
- [ ] [A23-11](areas/A23.md) 修改时区后刷新IANA本地时区并协调日程 · IMPLEMENTED · 在运行中切换时区并验证原闹钟取消、新本地时刻生效
- [ ] [A23-12](areas/A23.md) 通知点击后切换配置并打开牌组列表 · IMPLEMENTED · 验证冷启动、重复投递、被删除的配置、非法 ID 和切换被阻止
- [ ] [A23-13](areas/A23.md) 每日触发只处理当前计划代次及具体发生时刻，防止旧回调重复通知 · IMPLEMENTED · 实测编辑/删除后旧闹钟回调及系统重复投递
- [ ] [A23-14](areas/A23.md) 仅当profile/集合有效时评估，后台集合忙或失败则不发送错误提醒 · IMPLEMENTED · 设备验证profile切换、集合关闭/忙和Core失败时无误报且可重试
- [ ] [A23-15](areas/A23.md) 牌组范围提醒可在牌组操作中发起，保存后保持范围一致 · IMPLEMENTED · 分别从普通牌组、子牌组进入并校验范围和重启恢复后的目标
- [ ] [A23-16](areas/A23.md) 桌面、Web等缺少原生定时能力时明确告知提醒仅前台可用或不支持 · PARTIAL · 每个支持target分别确认可用性文案、前台回访行为及完全不可用时保存提示
- [ ] [A23-17](areas/A23.md) Apple 无条件与条件提醒 · PARTIAL · 测试前后台切换、跨时区和当天重复抑制，验证条件提醒限制提示
- [ ] [A23-18](areas/A23.md) 通知操作中稍后 5 分钟或 1 小时再提醒 · PARTIAL · 核验两种延迟各补发一次、不改变日程，停用或删除后取消补发；Android 通知新增 5 分钟/1 小时操作，经独立持久化一次性 token、alarm 和 generation 进行准入及消费，不改变常规日程和当天投递标记；对编辑、停用、删除和旧 owner 失效，重试及启动重协调保留原到期边界，当前 profile、规则及集合 epoch 校验；同一提醒只允许一个待补发，新常规通知不替换已有待补发，其余平台通知动作仍待接入；PR #677，formal 52142630276，App job 161234897050（1510 passed / 2 skipped，analyzer clean）：实际 SQLite/Core 复习资格、同 profile ABA、同 backend COLPKG 消耗式导出期间旧回调拒绝和冷重开、真实 12 表及媒体、规则 mutation 和 adapter 标记不变测试通过；Android job 161234897080 API35 两次 APK 构建，原生 instrumentation 9 项通过（含 6 项 snooze 状态及真实 OS NotificationManager、不可变 PendingIntent send、5/60 分钟绝对 due、独立闹钟、早到/重放、失败、取消、重协调受控时钟验证），Flutter 9 项通过（真实 profile DB 路径及 native bridge 未登记 token 拒绝、常规投递标记不变，另 8 项一般验收）；Linux/Windows 各 14 项原生及 8 项一般验收、Web、adapter 625 等 13 项非 Apple 检查通过，iOS/macOS 合并验收时排队；正向 OS→实际 Dart timed callback→补发通知的组合端到端、实际等待 5/60 分钟、普通进程死亡/系统重启/force-stop 各场景、实体设备、其他平台、翻译及完整上游多操作一致性仍待验收；原生正向 OS 测试采用受控 evaluator，真实 SQLite/Core Dart 资格与 Android 负向 bridge 分别验收，未宣称完整一致

