# AnkiDroid 迁移对账

基线为 AnkiDroid [2.25.3](https://github.com/ankidroid/Anki-Android/tree/d9bf072f814a0c37d30a694192593b31ff2df875) 与 [anki-dart V12](https://github.com/JohnXu22786/anki-dart/tree/d23f6006)。按 apps/anki/ANKIDROID_SOURCE.sha256 核对了 626 条上游记录和 16 条 Core 记录。Core 对照版本为 e64c6b1。

勾选表示已完成该领域的源码对账。功能状态单独记录。IMPLEMENTED 表示调用链已接通，仍需行为验证。PARTIAL 为已有功能受限，MISSING 为已定位缺失，BLOCKED 为有明确依赖。仅 VERIFIED 和经确认的 EXCLUDED 关闭。每个 ID 的源码位置、用户入口、调用链和验收条件见对应分表。路径可在上游 AnkiDroid/src、应用 apps/anki、根包 lib 和 packages 下按文件名与符号定位。

[B 阶段执行清单](PHASE_B.md) · [待办](REMAINING_GAPS.md) · [平台](PLATFORM_MATRIX.md) · [验证](VERIFICATION.md) · [排除](EXCLUSIONS.md)

## 已对账 24 / 24 个领域，共 453 个行为条目

VERIFIED 6 · IMPLEMENTED 316 · PARTIAL 119 · MISSING 12 · BLOCKED 0 · EXCLUDED 0

[A10-09 / A10-25](areas/A10.md)：本地 parser24、SQL80、adapter662 与共享正则 JS861 项已实证；App 用户入口尚待真实 Flutter 和最终 App/Web 验证，两项仍 PARTIAL，状态计数不变。 A10-09 后续：上述 App 待验为当时本地阶段，#723 旧基线实际 App1730+2、9项具名及三Web通过；原方向断言/数字逃逸差异已由本次本地定向23/23、adapter698/698、Node861+126、16步真实检查修复，原完整regex/其它consumer/实际UI设备与Core runtime残余及本次最终仓库门仍待，详见 A10-09 证据。

- [x] [A01 牌组列表、层级、菜单及管理](areas/A01.md)（14 项）
- [x] [A02 牌组概览、学习入口及自定义学习](areas/A02.md)（15 项）
- [x] [A03 牌组选项、预设及高级配置](areas/A03.md)（18 项）
- [x] [A04 新卡、学习、复习、重新学习调度](areas/A04.md)（17 项）
- [x] [A05 FSRS、优化、模拟及参数管理](areas/A05.md)（17 项）
- [x] [A06 筛选牌组及重建、清空行为](areas/A06.md)（14 项）
- [x] [A07 复习器完整操作及状态恢复](areas/A07.md)（24 项）
- [x] [A08 手势、快捷键、按钮和控制器](areas/A08.md)（23 项）
- [x] [A09 白板、录音、音频及 TTS](areas/A09.md)（16 项）
- [x] [A10 卡片浏览器及全部搜索语法](areas/A10.md)（25 项）
- [x] [A11 排序、筛选、列配置和批量操作](areas/A11.md)（24 项）
- [x] [A12 笔记编辑、富文本及剪贴板](areas/A12.md)（18 项）
- [x] [A13 笔记类型、字段、模板管理](areas/A13.md)（26 项）
- [x] [A14 模板渲染、过滤器、CSS 和 JavaScript](areas/A14.md)（23 项）
- [x] [A15 图片遮挡编辑及兼容性](areas/A15.md)（15 项）
- [x] [A16 统计图表、报表与卡片信息](areas/A16.md)（22 项）
- [x] [A17 APKG、COLPKG 导入导出](areas/A17.md)（16 项）
- [x] [A18 CSV、TSV、TXT 导入导出](areas/A18.md)（18 项）
- [x] [A19 媒体管理、检查与回收站](areas/A19.md)（17 项）
- [x] [A20 数据库维护、检查、修复及撤销](areas/A20.md)（18 项）
- [x] [A21 备份、恢复、配置文件及数据迁移](areas/A21.md)（18 项）
- [x] [A22 全部设置、偏好及隐藏选项](areas/A22.md)（20 项）
- [x] [A23 本地提醒、生命周期及系统 API](areas/A23.md)（18 项）
- [x] [A24 异常处理、性能、数据一致性和无障碍](areas/A24.md)（17 项）

## 行为索引

| ID | 行为 | 状态 |
| --- | --- | --- |
| [A01-01](areas/A01.md) | 打开牌组页后加载牌组树、计数并显示树节点 | IMPLEMENTED |
| [A01-02](areas/A01.md) | 展示父子牌组、层级缩进、展开/折叠 | IMPLEMENTED |
| [A01-03](areas/A01.md) | 展开/折叠状态切换并重新计算可见节点 | VERIFIED |
| [A01-04](areas/A01.md) | 从牌组行直接进入学习 | IMPLEMENTED |
| [A01-05](areas/A01.md) | 牌组上下文菜单提供管理动作并按牌组类型区分选项 | IMPLEMENTED |
| [A01-06](areas/A01.md) | 新建普通牌组及创建子牌组 | IMPLEMENTED |
| [A01-07](areas/A01.md) | 重命名牌组 | IMPLEMENTED |
| [A01-08](areas/A01.md) | 删除牌组，确认影响范围并支持撤销/重做 | IMPLEMENTED |
| [A01-09](areas/A01.md) | 按名称过滤牌组并清除查询 | VERIFIED |
| [A01-10](areas/A01.md) | 牌组描述查看和编辑 | IMPLEMENTED |
| [A01-11](areas/A01.md) | 普通牌组选项打开、编辑并保存 | IMPLEMENTED |
| [A01-12](areas/A01.md) | 过滤牌组管理：重建、清空、编辑条件/选项 | IMPLEMENTED |
| [A01-13](areas/A01.md) | 自定义学习入口、标签/限制/提前复习/遗忘卡/预览新卡等动作 | IMPLEMENTED |
| [A01-14](areas/A01.md) | 浏览或导出指定牌组 | IMPLEMENTED |
| [A02-01](areas/A02.md) | 在牌组概览查看新卡、待复习、学习中数量并进入学习选项 | PARTIAL |
| [A02-02](areas/A02.md) | 从牌组数量/学习按钮打开选项，并开始学习 | PARTIAL |
| [A02-03](areas/A02.md) | 选项页显示正常、空队列及祝贺状态 | PARTIAL |
| [A02-04](areas/A02.md) | 祝贺页继续自定义学习或返回牌组（[#707](https://github.com/JohnXu22786/anki-dart/pull/707) 完成态主按钮已接入，实际额度/标签与返回路径验证，完整宿主六模式待验） | PARTIAL |
| [A02-05](areas/A02.md) | 从牌组解除埋藏 | IMPLEMENTED |
| [A02-06](areas/A02.md) | 通过自定义学习菜单选择按卡片状态或标签 | IMPLEMENTED |
| [A02-07](areas/A02.md) | 标签/卡片状态自定义：选择新卡、到期卡、复习卡、全部卡并设数量 | IMPLEMENTED |
| [A02-08](areas/A02.md) | 标签模式包含/排除标签、选择卡片状态，校验数量及标签上限 | IMPLEMENTED |
| [A02-09](areas/A02.md) | 提前学习未来若干天的复习卡（review ahead） | IMPLEMENTED |
| [A02-10](areas/A02.md) | 学习最近遗忘的卡片，可设回溯天数 | IMPLEMENTED |
| [A02-11](areas/A02.md) | 预览过去 N 天加入的新卡 | IMPLEMENTED |
| [A02-12](areas/A02.md) | 调整今日新卡额度 | IMPLEMENTED |
| [A02-13](areas/A02.md) | 今日复习上限扩展 | IMPLEMENTED |
| [A02-14](areas/A02.md) | 自定义学习标签筛选前查询标签和默认限制 | IMPLEMENTED |
| [A02-15](areas/A02.md) | 取消或无匹配卡时不误创建/开始空 session | IMPLEMENTED |
| [A03-01](areas/A03.md) | 从牌组列表按 deck id 打开普通牌组选项 | IMPLEMENTED |
| [A03-02](areas/A03.md) | 从复习器打开当前牌组选项 | IMPLEMENTED |
| [A03-03](areas/A03.md) | 载入预设当前值、默认值、每日限制及牌组覆盖 | IMPLEMENTED |
| [A03-04](areas/A03.md) | 编辑新卡每日上限、收集优先级、排序、学习步骤、毕业间隔与新卡/复习混排 | IMPLEMENTED |
| [A03-05](areas/A03.md) | 编辑复习每日上限、复习排序/混排、最大间隔、ease 与间隔乘数 | IMPLEMENTED |
| [A03-06](areas/A03.md) | 编辑遗忘步骤、最小遗忘间隔、leech 阈值及动作 | IMPLEMENTED |
| [A03-07](areas/A03.md) | 编辑埋 bury 规则、每日上限继承、计时器与回答行为 | IMPLEMENTED |
| [A03-08](areas/A03.md) | 设置 FSRS 启用、期望保留率与参数 | IMPLEMENTED |
| [A03-09](areas/A03.md) | 运行 FSRS 模拟、历史评估/健康检查并显示结果 | IMPLEMENTED |
| [A03-10](areas/A03.md) | 恢复字段默认值、区分预设默认与当前牌组覆写 | IMPLEMENTED |
| [A03-11](areas/A03.md) | 创建预设、另存为新预设、重命名和删除预设 | PARTIAL |
| [A03-12](areas/A03.md) | 将牌组切换到另一预设并查看当前预设关联牌组 | PARTIAL |
| [A03-13](areas/A03.md) | 生成当前预设的 FSRS 训练筛选提示，排除暂停卡 | IMPLEMENTED |
| [A03-14](areas/A03.md) | 对预设 FSRS 参数执行优化后保存配置并处理不可用/无效目标 | IMPLEMENTED |
| [A03-15](areas/A03.md) | 筛选牌组构建选项：搜索条件、顺序、限制、延迟、重建/清空 | IMPLEMENTED |
| [A03-16](areas/A03.md) | 筛选牌组查询验证、空查询及错误时禁止/恢复构建（独立 SQLite storage 数据安全6项实证、adapter 668/668；Core/Android 源码边界对照，原 UI/设备 runtime 尚待） | IMPLEMENTED |
| [A03-17](areas/A03.md) | 保存自定义调度脚本原文 | IMPLEMENTED |
| [A03-18](areas/A03.md) | 未保存修改退出确认 | IMPLEMENTED |
| [A04-01](areas/A04.md) | 进入复习器、展示当前卡与队列计数 | IMPLEMENTED |
| [A04-02](areas/A04.md) | 答案显示、评分选择与提交 | IMPLEMENTED |
| [A04-03](areas/A04.md) | 新卡进入学习步进、Again/Hard/Good/Easy 选择 | IMPLEMENTED |
| [A04-04](areas/A04.md) | 学习卡日内步进及到期卡优先 | IMPLEMENTED |
| [A04-05](areas/A04.md) | 学习步进毕业并转为复习卡 | IMPLEMENTED |
| [A04-06](areas/A04.md) | 复习失败进入重新学习（lapse）、再毕业 | IMPLEMENTED |
| [A04-07](areas/A04.md) | 日内（分钟）学习与跨日（天）学习间隔边界 | IMPLEMENTED |
| [A04-08](areas/A04.md) | 学习日截止时间及今日剩余/完成计数 | IMPLEMENTED |
| [A04-09](areas/A04.md) | 学习/新卡每日上限及牌组限制 | IMPLEMENTED |
| [A04-10](areas/A04.md) | 新卡、学习、复习主队列顺序及 learn-ahead | IMPLEMENTED |
| [A04-11](areas/A04.md) | 兄弟卡埋藏（bury siblings）及手动埋藏 | IMPLEMENTED |
| [A04-12](areas/A04.md) | leech 阈值触发、标记或暂停 | IMPLEMENTED |
| [A04-13](areas/A04.md) | 撤销评分、还原卡片状态和队列位置 | IMPLEMENTED |
| [A04-14](areas/A04.md) | 撤销埋藏/暂停等最近复习操作 | IMPLEMENTED |
| [A04-15](areas/A04.md) | FSRS 参数、复习评分及下一次间隔 | IMPLEMENTED |
| [A04-16](areas/A04.md) | SQLite/collection 持久化与 queue rebuild | IMPLEMENTED |
| [A04-17](areas/A04.md) | 生产控制器与测试替身的边界 | IMPLEMENTED |
| [A05-01](areas/A05.md) | 牌组选项开关 FSRS 并保存配置 | IMPLEMENTED |
| [A05-02](areas/A05.md) | 设置全局及牌组期望保留率 | IMPLEMENTED |
| [A05-03](areas/A05.md) | 编辑参数向量并校验参数合法性 | IMPLEMENTED |
| [A05-04](areas/A05.md) | 重新读取当前预设已保存的 FSRS 参数 | IMPLEMENTED |
| [A05-05](areas/A05.md) | 选择忽略日期及训练数据范围 | IMPLEMENTED |
| [A05-06](areas/A05.md) | 用复习记录优化 FSRS 参数 | IMPLEMENTED |
| [A05-07](areas/A05.md) | 评估旧版 FSRS 参数 | IMPLEMENTED |
| [A05-08](areas/A05.md) | 模拟单次 FSRS 复习计划 | IMPLEMENTED |
| [A05-09](areas/A05.md) | 按不同参数比较未来复习工作量 | IMPLEMENTED |
| [A05-10](areas/A05.md) | 计算最佳期望保留率 | IMPLEMENTED |
| [A05-11](areas/A05.md) | 模拟器回填牌组选项草稿 | IMPLEMENTED |
| [A05-12](areas/A05.md) | 勾选 FSRS 配置变更后的重排 | IMPLEMENTED |
| [A05-13](areas/A05.md) | 浏览器展示 FSRS 难度、稳定度、可提取性 | IMPLEMENTED |
| [A05-14](areas/A05.md) | 手动改到期日时限制 FSRS 排程 | PARTIAL |
| [A05-15](areas/A05.md) | 浏览器批量手动评分限制 | PARTIAL |
| [A05-16](areas/A05.md) | 统计中查看 FSRS 记忆相关数据 | PARTIAL |
| [A05-17](areas/A05.md) | Core 读取旧版参数兼容 | IMPLEMENTED |
| [A06-01](areas/A06.md) | 从普通牌组创建筛选牌组并提交名称 | IMPLEMENTED |
| [A06-02](areas/A06.md) | 第一搜索条件、卡数上限和排序 | IMPLEMENTED |
| [A06-03](areas/A06.md) | 可选第二搜索条件、上限与排序 | IMPLEMENTED |
| [A06-04](areas/A06.md) | 筛选卡片是否重排程及再次延迟选项 | IMPLEMENTED |
| [A06-05](areas/A06.md) | 构建筛选牌组：按配置选择符合条件卡片 | IMPLEMENTED |
| [A06-06](areas/A06.md) | 预览近期新增卡 | IMPLEMENTED |
| [A06-07](areas/A06.md) | 重建已有筛选牌组 | IMPLEMENTED |
| [A06-08](areas/A06.md) | 清空筛选牌组：卡片返回原牌组 | IMPLEMENTED |
| [A06-09](areas/A06.md) | 零匹配时的构建及允许空筛选牌组选项 | IMPLEMENTED |
| [A06-10](areas/A06.md) | 编辑现有筛选牌组配置 | IMPLEMENTED |
| [A06-11](areas/A06.md) | 删除筛选牌组 | IMPLEMENTED |
| [A06-12](areas/A06.md) | 搜索范围排除其他筛选牌组并避免重复抽卡 | IMPLEMENTED |
| [A06-13](areas/A06.md) | 单独预览新卡、复习提前、遗忘卡 custom study 变体 | IMPLEMENTED |
| [A06-14](areas/A06.md) | 构建失败、空输入和重复操作的反馈 | IMPLEMENTED |
| [A07-01](areas/A07.md) | 复习页展示当前卡片正反面并显式翻到答案 | IMPLEMENTED |
| [A07-02](areas/A07.md) | 评分并提交当前复习卡，推进队列 | IMPLEMENTED |
| [A07-03](areas/A07.md) | 从工具栏和卡片菜单触发复习操作 | IMPLEMENTED |
| [A07-04](areas/A07.md) | 埋藏当前卡，稍后或次日重新进入队列 | IMPLEMENTED |
| [A07-05](areas/A07.md) | 埋藏当前笔记的所有相关卡片 | IMPLEMENTED |
| [A07-06](areas/A07.md) | 暂停当前卡或当前笔记并从复习队列移除 | IMPLEMENTED |
| [A07-07](areas/A07.md) | 给卡片设置、切换或清除颜色旗标 | IMPLEMENTED |
| [A07-08](areas/A07.md) | 标记/取消标记当前笔记 | IMPLEMENTED |
| [A07-09](areas/A07.md) | 撤销最近一次复习/卡片操作并恢复正确队列位置 | IMPLEMENTED |
| [A07-10](areas/A07.md) | 打开/关闭答案计时显示并暂停、恢复计时 | IMPLEMENTED |
| [A07-11](areas/A07.md) | 输入题目要求的文字答案并展示比对 | IMPLEMENTED |
| [A07-12](areas/A07.md) | 自动显示答案、自动评分或自动转到下一张卡 | IMPLEMENTED |
| [A07-13](areas/A07.md) | 离开卡片编辑器返回时恢复当前题面、队列和计时 | IMPLEMENTED |
| [A07-14](areas/A07.md) | 结束复习、重新载入下一卡或从错误状态重试 | IMPLEMENTED |
| [A07-15](areas/A07.md) | 处理卡面链接：音频分流、卡内锚点及确认后的受限外链导航 | PARTIAL |
| [A07-16](areas/A07.md) | 恢复复习检查点 | PARTIAL |
| [A07-17](areas/A07.md) | 重做上一步 | IMPLEMENTED |
| [A07-18](areas/A07.md) | 重置进度 | IMPLEMENTED |
| [A07-19](areas/A07.md) | 改到期日 | PARTIAL |
| [A07-20](areas/A07.md) | 删除 | IMPLEMENTED |
| [A07-21](areas/A07.md) | 编辑标签 | IMPLEMENTED |
| [A07-22](areas/A07.md) | 新增笔记 | IMPLEMENTED |
| [A07-23](areas/A07.md) | 当前牌组选项 | IMPLEMENTED |
| [A07-24](areas/A07.md) | 当前及上一张卡片信息 | IMPLEMENTED |
| [A08-01](areas/A08.md) | 点击显示答案 | IMPLEMENTED |
| [A08-02](areas/A08.md) | 回答 Again、Hard、Good、Easy | IMPLEMENTED |
| [A08-03](areas/A08.md) | 撤销、重做复习动作 | IMPLEMENTED |
| [A08-04](areas/A08.md) | 编辑、标记、埋藏卡片/笔记、暂停、删除 | IMPLEMENTED |
| [A08-05](areas/A08.md) | 播放媒体、退出、翻页、卡片信息及标签 | IMPLEMENTED |
| [A08-06](areas/A08.md) | 旗标颜色切换、取消旗标 | IMPLEMENTED |
| [A08-07](areas/A08.md) | 手势绑定映射到复习命令 | PARTIAL |
| [A08-08](areas/A08.md) | 用户快捷键绑定、默认值及冲突处理 | PARTIAL |
| [A08-09](areas/A08.md) | 屏幕答案按钮及其间隔提示 | IMPLEMENTED |
| [A08-10](areas/A08.md) | 九个用户动作槽位可被配置为工具栏动作并绑定快捷键 | PARTIAL |
| [A08-11](areas/A08.md) | 四点/九点屏幕点击、双击和摇动等手势识别 | PARTIAL |
| [A08-12](areas/A08.md) | 左右/上下滑动依据方向与灵敏度触发映射命令 | IMPLEMENTED |
| [A08-13](areas/A08.md) | 设置复习手势启用、九点角触控和滑动灵敏度 | IMPLEMENTED |
| [A08-14](areas/A08.md) | 可配置键盘快捷键、冲突替换及恢复默认 | PARTIAL |
| [A08-15](areas/A08.md) | 鼠标滚轮/按键及方向键操作复习器 | PARTIAL |
| [A08-16](areas/A08.md) | 手柄按键映射与可配置绑定 | PARTIAL |
| [A08-17](areas/A08.md) | 预览器左右滑动、前后切换和键盘导航 | IMPLEMENTED |
| [A08-18](areas/A08.md) | 录音与保存按键 | PARTIAL |
| [A08-19](areas/A08.md) | 白板命令 | PARTIAL |
| [A08-20](areas/A08.md) | 单条及全部提示 | IMPLEMENTED |
| [A08-21](areas/A08.md) | 新增及改期 | IMPLEMENTED |
| [A08-22](areas/A08.md) | 上一张卡信息 | IMPLEMENTED |
| [A08-23](areas/A08.md) | 自动推进开关 | IMPLEMENTED |
| [A09-01](areas/A09.md) | 切换白板并按父牌组保留可见状态 | PARTIAL |
| [A09-02](areas/A09.md) | 白板触控笔画输入、绘制与撤销历史 | IMPLEMENTED |
| [A09-03](areas/A09.md) | 白板选择画笔颜色/粗细等工具状态 | IMPLEMENTED |
| [A09-04](areas/A09.md) | 清除白板、切换橡皮擦及绘图中命令限制 | IMPLEMENTED |
| [A09-05](areas/A09.md) | 导出白板图片 | IMPLEMENTED |
| [A09-06](areas/A09.md) | 每张卡清除白板笔画、答面/换卡生命周期 | IMPLEMENTED |
| [A09-07](areas/A09.md) | 显示卡片上的音频播放按钮及隐藏偏好 | IMPLEMENTED |
| [A09-08](areas/A09.md) | 播放问题/答面音频及重播当前可见侧 | IMPLEMENTED |
| [A09-09](areas/A09.md) | 播放卡片字段内 `[sound:]` 媒体及 HTML 播放链接 | IMPLEMENTED |
| [A09-10](areas/A09.md) | 自动播放及答面重播问题音频策略 | IMPLEMENTED |
| [A09-11](areas/A09.md) | 录制当前卡片个人语音、停止并保存临时录音 | IMPLEMENTED |
| [A09-12](areas/A09.md) | 请求麦克风权限、拒绝时保持安全状态 | IMPLEMENTED |
| [A09-13](areas/A09.md) | 录音回放、重新录制/丢弃及卡片更换时清理 | IMPLEMENTED |
| [A09-14](areas/A09.md) | 按卡片 TTS 标记解析文本与语言并合并播放 | IMPLEMENTED |
| [A09-15](areas/A09.md) | 选择/筛选TTS语音、预览并播放 | PARTIAL |
| [A09-16](areas/A09.md) | 录音资源停止和释放 | IMPLEMENTED |
| [A10-01](areas/A10.md) | 从复习器进入浏览器、提交查询并呈现匹配卡片 | IMPLEMENTED |
| [A10-02](areas/A10.md) | 空查询代表全库；未限定文本搜索字段内容 | PARTIAL |
| [A10-03](areas/A10.md) | 空格隐式 AND、显式 `and`/`or`、括号分组、前置 `-` 否定 | IMPLEMENTED |
| [A10-04](areas/A10.md) | 引号短语、部分引号限定值与转义（提交前本地精确对照 21/21；最终仓库门以本 PR 实际检查为准） | VERIFIED |
| [A10-05](areas/A10.md) | 冒号语法分派、大小写关键字及未知键作为字段名搜索 | PARTIAL |
| [A10-06](areas/A10.md) | `deck:` 牌组名、`did:` 指定牌组ID（含过滤牌组卡片）、`mid:` 笔记类型ID | PARTIAL |
| [A10-07](areas/A10.md) | `note:` 笔记类型名称、`card:` 卡片模板序号/名称 | IMPLEMENTED |
| [A10-08](areas/A10.md) | `tag:` 普通标签，`tag:re:`正则，`tag:nc:`去组合符标签 | IMPLEMENTED |
| [A10-09](areas/A10.md) | `re:` 未限定正则；`nc:` 不区分组合符；`sc:` 忽略填空删除标记；`w:` 单词边界 | PARTIAL |
| [A10-10](areas/A10.md) | `*` 通配符及转义通配字符；名称匹配规则 | VERIFIED |
| [A10-11](areas/A10.md) | `added:`/`edited:`/`introduced:` 天数，`rated:`/`resched:` 评分与手动重排 | IMPLEMENTED |
| [A10-12](areas/A10.md) | `is:` 状态限定：new/review/learn/due/buried/buried-manually/buried-sibling/suspended | IMPLEMENTED |
| [A10-13](areas/A10.md) | `flag:0..7` 与非法旗标输入 | IMPLEMENTED |
| [A10-14](areas/A10.md) | `prop:` 属性比较：ivl/due/reps/lapses/ease/pos/rated/resched/s/d/r、`cdn:`/`cds:` | IMPLEMENTED |
| [A10-15](areas/A10.md) | `cid:`/`nid:` ID列表，`dupe:`重复笔记查询，`has-cd:`自定义数据存在（[#699](https://github.com/JohnXu22786/anki-dart/pull/699) 局部实际对照证据） | PARTIAL |
| [A10-16](areas/A10.md) | `preset:` 牌组选项预设名搜索；转义和未知语法错误 | PARTIAL |
| [A10-17](areas/A10.md) | 查询排序、列排序及选中牌组过滤联动 | IMPLEMENTED |
| [A10-18](areas/A10.md) | 保存搜索、历史选择和编辑后再次提交 | IMPLEMENTED |
| [A10-19](areas/A10.md) | 高级字段搜索插入器生成字段查询 | PARTIAL |
| [A10-20](areas/A10.md) | 浏览器打开、结果操作、预览/编辑及返回路径 | IMPLEMENTED |
| [A10-21](areas/A10.md) | 本地浏览器 preset: | IMPLEMENTED |
| [A10-22](areas/A10.md) | 本地浏览器 dupe: | IMPLEMENTED |
| [A10-23](areas/A10.md) | 本地浏览器 指定字段 Front: | IMPLEMENTED |
| [A10-24](areas/A10.md) | 本地浏览器 deck:current | IMPLEMENTED |
| [A10-25](areas/A10.md) | 本地浏览器 普通文本重音及字段可见性 | PARTIAL |
| [A11-01](areas/A11.md) | 输入搜索语句并执行浏览器查询，展示卡片/笔记结果 | IMPLEMENTED |
| [A11-02](areas/A11.md) | 按标签、旗标、卡片状态、笔记类型等过滤结果 | IMPLEMENTED |
| [A11-03](areas/A11.md) | 选择牌组范围并与用户查询组合 | IMPLEMENTED |
| [A11-04](areas/A11.md) | 查看/选择最近搜索并清空搜索输入 | IMPLEMENTED |
| [A11-05](areas/A11.md) | 将搜索命名保存、读取和删除（[#687](https://github.com/JohnXu22786/anki-dart/pull/687)、[#691](https://github.com/JohnXu22786/anki-dart/pull/691) 双后端、五原生宿主及三浏览器具名实测） | VERIFIED |
| [A11-06](areas/A11.md) | 更换排序字段/方向并重查结果 | IMPLEMENTED |
| [A11-07](areas/A11.md) | 开关可见列 | IMPLEMENTED |
| [A11-08](areas/A11.md) | 调整列顺序 | IMPLEMENTED |
| [A11-09](areas/A11.md) | 按已选行执行批量动作；查询变化时裁剪无效选择 | IMPLEMENTED |
| [A11-10](areas/A11.md) | 批量暂停/恢复所选卡片 | IMPLEMENTED |
| [A11-11](areas/A11.md) | 批量埋藏/解除埋藏所选卡片 | IMPLEMENTED |
| [A11-12](areas/A11.md) | 删除选中卡片所属笔记 | PARTIAL |
| [A11-13](areas/A11.md) | 批量添加/移除 marked 标记 | IMPLEMENTED |
| [A11-14](areas/A11.md) | 批量设置旗标/清除旗标 | IMPLEMENTED |
| [A11-15](areas/A11.md) | 批量编辑标签 | IMPLEMENTED |
| [A11-16](areas/A11.md) | 批量移动到另一牌组 | IMPLEMENTED |
| [A11-17](areas/A11.md) | 对选中卡片重新定位学习顺序 | IMPLEMENTED |
| [A11-18](areas/A11.md) | 经 _batch 的操作可取消，删除例外见 A11-12 | IMPLEMENTED |
| [A11-19](areas/A11.md) | 转换笔记类型 | IMPLEMENTED |
| [A11-20](areas/A11.md) | 重置进度 | IMPLEMENTED |
| [A11-21](areas/A11.md) | 批量改期 | PARTIAL |
| [A11-22](areas/A11.md) | 批量评分 | PARTIAL |
| [A11-23](areas/A11.md) | 文本替换 | PARTIAL |
| [A11-24](areas/A11.md) | 导出选择范围 | PARTIAL |
| [A12-01](areas/A12.md) | 从牌组/浏览器/复习上下文打开新笔记编辑器并加载默认草稿 | IMPLEMENTED |
| [A12-02](areas/A12.md) | 编辑已有笔记并加载字段、标签 | IMPLEMENTED |
| [A12-03](areas/A12.md) | 新建笔记时选择笔记类型并按类型重建字段草稿 | IMPLEMENTED |
| [A12-04](areas/A12.md) | 从已有笔记复制内容作为新笔记草稿 | IMPLEMENTED |
| [A12-05](areas/A12.md) | 编辑字段文本并保存已有笔记 | IMPLEMENTED |
| [A12-06](areas/A12.md) | 新建笔记时检查必填/可生成卡片字段并处理空字段 | IMPLEMENTED |
| [A12-07](areas/A12.md) | 选择牌组后新建笔记并保存到目标牌组 | IMPLEMENTED |
| [A12-08](areas/A12.md) | 新增或移除笔记标签并保存所选标签 | IMPLEMENTED |
| [A12-09](areas/A12.md) | 添加笔记时保留设为 sticky 的字段，并允许切换字段 sticky 状态 | PARTIAL |
| [A12-10](areas/A12.md) | 粘贴HTML或富文本时保留允许的格式并清理危险/不支持标签 | IMPLEMENTED |
| [A12-11](areas/A12.md) | 从剪贴板粘贴图像或HTML中图像并写入媒体字段 | PARTIAL |
| [A12-12](areas/A12.md) | 选择图片插入字段并在保存时物化媒体文件/引用 | IMPLEMENTED |
| [A12-13](areas/A12.md) | 对所选文本应用粗体、斜体、下划线等格式 | IMPLEMENTED |
| [A12-14](areas/A12.md) | 在字段选中文本后插入 cloze 标记并检查生成卡片 | PARTIAL |
| [A12-15](areas/A12.md) | 为编辑操作提供撤销并在保存或切换字段后维持正确状态 | PARTIAL |
| [A12-16](areas/A12.md) | 插入、修改和移除图片遮挡笔记的遮挡、图像及辅助字段 | PARTIAL |
| [A12-17](areas/A12.md) | 离开编辑器前识别未保存修改并在适当时机丢弃临时媒体（[#695](https://github.com/JohnXu22786/anki-dart/pull/695) 局部实际证据） | PARTIAL |
| [A12-18](areas/A12.md) | 新笔记重复检测与提示 | PARTIAL |
| [A13-01](areas/A13.md) | 从编辑器管理笔记类型并刷新 | PARTIAL |
| [A13-02](areas/A13.md) | 新增内置基础、填空及图像遮挡类型 | PARTIAL |
| [A13-03](areas/A13.md) | 删除笔记类型 | PARTIAL |
| [A13-04](areas/A13.md) | 将修改过的内置类型恢复为原始定义 | PARTIAL |
| [A13-05](areas/A13.md) | 通过笔记编辑器把现有笔记转换到另一类型 | IMPLEMENTED |
| [A13-06](areas/A13.md) | 按字段名初始化转换映射并允许用户调整目标字段映射 | IMPLEMENTED |
| [A13-07](areas/A13.md) | 转换时映射或丢弃卡片模板并处理有损转换资格 | PARTIAL |
| [A13-08](areas/A13.md) | 编辑卡片正面、背面、样式及预览 | IMPLEMENTED |
| [A13-09](areas/A13.md) | 新增卡片模板并保持模板来源序号 | IMPLEMENTED |
| [A13-10](areas/A13.md) | 删除模板并确认损失 | PARTIAL |
| [A13-11](areas/A13.md) | 重命名模板并保存卡片名称/序号关系 | PARTIAL |
| [A13-12](areas/A13.md) | 调整模板顺序并将旧模板序号映射到新序号 | IMPLEMENTED |
| [A13-13](areas/A13.md) | 填空类型约束字段、模板结构及卡片生成 | IMPLEMENTED |
| [A13-14](areas/A13.md) | 模板内插入字段名，并按笔记类型字段生成可选项 | PARTIAL |
| [A13-15](areas/A13.md) | 模板保存时检测并发变更 | IMPLEMENTED |
| [A13-16](areas/A13.md) | 复制或重命名笔记类型并处理冲突 | PARTIAL |
| [A13-17](areas/A13.md) | 批量删除选中的多个笔记类型 | PARTIAL |
| [A13-18](areas/A13.md) | 为模板设置目标牌组覆盖 | IMPLEMENTED |
| [A13-19](areas/A13.md) | 编辑浏览器正反面模板呈现 | IMPLEMENTED |
| [A13-20](areas/A13.md) | 模板新增、删除并行时调整临时序号偏移 | IMPLEMENTED |
| [A13-21](areas/A13.md) | 新增字段 | MISSING |
| [A13-22](areas/A13.md) | 删除字段 | MISSING |
| [A13-23](areas/A13.md) | 改字段名（[#713](https://github.com/JohnXu22786/anki-dart/pull/713) 普通 SQLite 模板保存防误写前置能力；[#716](https://github.com/JohnXu22786/anki-dart/pull/716) 普通 SQLite 已有笔记保存防误写前置能力；实际字段重命名未接入） | MISSING |
| [A13-24](areas/A13.md) | 重排字段 | MISSING |
| [A13-25](areas/A13.md) | 修改排序字段（[#703](https://github.com/JohnXu22786/anki-dart/pull/703) 普通 Core 模板保存回执保护，[#706](https://github.com/JohnXu22786/anki-dart/pull/706) 固定 Core 排序前置测试，[#711](https://github.com/JohnXu22786/anki-dart/pull/711) 生产 Core 英文 canonical Basic/Cloze TEXT 与精确 INTEGER 安全子集；目标 REAL 双向零写拒绝，全域无损 Undo/Redo 未完成） | PARTIAL |
| [A13-26](areas/A13.md) | 字段语言提示 | PARTIAL |
| [A14-01](areas/A14.md) | 学习正面由当前卡片模板生成并显示 | IMPLEMENTED |
| [A14-02](areas/A14.md) | 显示答案面并切换正反面 | IMPLEMENTED |
| [A14-03](areas/A14.md) | 浏览器问题列按当前笔记卡片模板生成 | IMPLEMENTED |
| [A14-04](areas/A14.md) | 浏览器答案列及预览刷新 | IMPLEMENTED |
| [A14-05](areas/A14.md) | 按 Core 模板语法处理字段替换、条件、cloze 与模板错误 | IMPLEMENTED |
| [A14-06](areas/A14.md) | 应用字段过滤器：text、cloze、cloze-only、hint | PARTIAL |
| [A14-07](areas/A14.md) | 输入答案过滤及比对 | PARTIAL |
| [A14-08](areas/A14.md) | 日文 furigana、kana、kanji 字段标记处理 | IMPLEMENTED |
| [A14-09](areas/A14.md) | TTS 过滤器为字段生成语音标记 | IMPLEMENTED |
| [A14-10](areas/A14.md) | 卡片 CSS、主题类及视口尺寸应用于HTML | IMPLEMENTED |
| [A14-11](areas/A14.md) | 内嵌图片、音频及视频媒体展示/播放 | IMPLEMENTED |
| [A14-12](areas/A14.md) | 经用户许可运行预览脚本，并限制能调用的宿主命令 | IMPLEMENTED |
| [A14-13](areas/A14.md) | 卡片脚本与 AnkiDroidJsAPI 方法可调用性 | PARTIAL |
| [A14-14](areas/A14.md) | 音频链接偏好及答案面评分控件显示 | IMPLEMENTED |
| [A14-15](areas/A14.md) | 安全处理脚本、data URL 和未知协议链接 | PARTIAL |
| [A14-16](areas/A14.md) | 编辑器未提交卡片的模板即时预览 | IMPLEMENTED |
| [A14-17](areas/A14.md) | 卡片脚本 API · 握手及计数（暂缓，缺无网络/无宿主权限的实际隔离执行与 ETA/nextTime 真实来源） | MISSING |
| [A14-18](areas/A14.md) | 卡片脚本 API · 评分前操作 | MISSING |
| [A14-19](areas/A14.md) | 卡片脚本 API · 卡片和牌组数据 | MISSING |
| [A14-20](areas/A14.md) | 卡片脚本 API · 语音合成 | MISSING |
| [A14-21](areas/A14.md) | 卡片脚本 API · 查询与界面 | MISSING |
| [A14-22](areas/A14.md) | 卡片脚本 API · 翻面与评分 | MISSING |
| [A14-23](areas/A14.md) | 卡片脚本 API · 标签与语音识别 | MISSING |
| [A15-01](areas/A15.md) | 从笔记编辑器打开图像遮挡编辑器，加载图像和遮挡字段 | PARTIAL |
| [A15-02](areas/A15.md) | 矩形遮挡的创建、拖动、缩放、删除和边界约束 | IMPLEMENTED |
| [A15-03](areas/A15.md) | 椭圆遮挡的绘制、移动和调整大小 | IMPLEMENTED |
| [A15-04](areas/A15.md) | 多边形遮挡逐点创建、撤销点、校验并完成 | IMPLEMENTED |
| [A15-05](areas/A15.md) | 添加和编辑文字标签遮挡，限制标签字符并自动适配边界 | IMPLEMENTED |
| [A15-06](areas/A15.md) | 对同编号遮挡分组，并拆分单个遮挡编号 | IMPLEMENTED |
| [A15-07](areas/A15.md) | 旋转、镜像、反转及按遮挡范围裁剪原图并同步遮挡锚点 | IMPLEMENTED |
| [A15-08](areas/A15.md) | 读取标准遮挡标记的受支持子集 | PARTIAL |
| [A15-09](areas/A15.md) | 拒绝畸形、不有限、越界、未知形状或不安全文本字段 | IMPLEMENTED |
| [A15-10](areas/A15.md) | 编辑期间撤销/重做、取消不保存并恢复上一次状态 | IMPLEMENTED |
| [A15-11](areas/A15.md) | 确认后将遮挡标记及变换后媒体暂存到笔记字段并保存 | IMPLEMENTED |
| [A15-12](areas/A15.md) | 新建遮挡笔记需有图像和遮挡；编辑已有图像时保持来源字段关系 | IMPLEMENTED |
| [A15-13](areas/A15.md) | 从相册/文件等入口提供图像并保留图片遮挡新增所需媒体 | PARTIAL |
| [A15-14](areas/A15.md) | SVG、动画或不支持图像格式导入时保持可预期兼容 | PARTIAL |
| [A15-15](areas/A15.md) | 保存成功后刷新笔记内容；失败时保留可重试草稿并展示错误 | IMPLEMENTED |
| [A16-01](areas/A16.md) | 打开集合统计页并加载报表 | IMPLEMENTED |
| [A16-02](areas/A16.md) | 今日回答数和正确率 | IMPLEMENTED |
| [A16-03](areas/A16.md) | 查看牌数图并按活跃/暂停/搁置卡片分组 | IMPLEMENTED |
| [A16-04](areas/A16.md) | 查看新增卡片图 | IMPLEMENTED |
| [A16-05](areas/A16.md) | 查看未来到期图 | IMPLEMENTED |
| [A16-06](areas/A16.md) | 查看间隔分布图 | IMPLEMENTED |
| [A16-07](areas/A16.md) | 查看稳定性、难度及可检索性图（[#701](https://github.com/JohnXu22786/anki-dart/pull/701) 本地稳定性/难度实际双后端验证，可检索性仍缺） | PARTIAL |
| [A16-08](areas/A16.md) | 每日复习次数及耗时 | PARTIAL |
| [A16-09](areas/A16.md) | 按小时和回答按钮统计 | IMPLEMENTED |
| [A16-10](areas/A16.md) | 按牌组搜索并切换时间跨度过滤统计 | IMPLEMENTED |
| [A16-11](areas/A16.md) | 调整并保存统计图偏好 | PARTIAL |
| [A16-12](areas/A16.md) | 打印/导出统计报表为PDF | PARTIAL |
| [A16-13](areas/A16.md) | 从学习或浏览入口打开当前卡片信息 | IMPLEMENTED |
| [A16-14](areas/A16.md) | 展示卡片/笔记字段、模板及调度信息 | PARTIAL |
| [A16-15](areas/A16.md) | 查看单卡复习日志及每次回答详情 | IMPLEMENTED |
| [A16-16](areas/A16.md) | 仅卡片模式单选可查看卡片信息 | IMPLEMENTED |
| [A16-17](areas/A16.md) | 统计筛选、范围和本地/Core支持能力之间保持数据语义一致 | PARTIAL |
| [A16-18](areas/A16.md) | 记忆保持率 | IMPLEMENTED |
| [A16-19](areas/A16.md) | 易度分布 | IMPLEMENTED |
| [A16-20](areas/A16.md) | 复习日历 | IMPLEMENTED |
| [A16-21](areas/A16.md) | 查看上一张卡片信息 | IMPLEMENTED |
| [A16-22](areas/A16.md) | 统计图跳转搜索结果 | IMPLEMENTED |
| [A17-01](areas/A17.md) | 从文件选择器选择 APKG 并开始导入 | IMPLEMENTED |
| [A17-02](areas/A17.md) | 识别扩展名并拒绝不支持文件 | IMPLEMENTED |
| [A17-03](areas/A17.md) | APKG调度/复习历史导入前征求用户同意 | PARTIAL |
| [A17-04](areas/A17.md) | Core APKG 导入并汇总新增、更新数量 | IMPLEMENTED |
| [A17-05](areas/A17.md) | APKG牌组冲突、类型不兼容、文件/条目和数量上限失败 | PARTIAL |
| [A17-06](areas/A17.md) | APKG输入体积限制与安全检查 | IMPLEMENTED |
| [A17-07](areas/A17.md) | 恢复COLPKG前明确说明替换整个集合并要求同意 | IMPLEMENTED |
| [A17-08](areas/A17.md) | 导入COLPKG关闭集合、导入包与媒体并重新打开 | PARTIAL |
| [A17-09](areas/A17.md) | COLPKG内调度、复习历史、配置与媒体恢复 | PARTIAL |
| [A17-10](areas/A17.md) | 选择导出格式、范围和格式相关选项 | IMPLEMENTED |
| [A17-11](areas/A17.md) | APKG导出牌组并选择调度、牌组配置、媒体及旧格式 | IMPLEMENTED |
| [A17-12](areas/A17.md) | APKG导出按牌组范围限制内容 | IMPLEMENTED |
| [A17-13](areas/A17.md) | 导出COLPKG并配置是否含媒体及旧格式 | PARTIAL |
| [A17-14](areas/A17.md) | 文件导出交付和取消 | PARTIAL |
| [A17-15](areas/A17.md) | 导入导出异常后恢复集合服务并刷新页面状态 | IMPLEMENTED |
| [A17-16](areas/A17.md) | Web 从备份历史下载或恢复 COLPKG | IMPLEMENTED |
| [A18-01](areas/A18.md) | 从牌组页选择 CSV、TSV、TXT 并进入导入 | IMPLEMENTED |
| [A18-02](areas/A18.md) | 推断分隔符、解析记录及引号转义 | IMPLEMENTED |
| [A18-03](areas/A18.md) | 指令或用户选项指定 delimiter | IMPLEMENTED |
| [A18-04](areas/A18.md) | 限制本地文件大小、行数和列数并提示解析错误 | IMPLEMENTED |
| [A18-05](areas/A18.md) | 预览列并把列映射到所选笔记类型字段 | IMPLEMENTED |
| [A18-06](areas/A18.md) | 通过文件指令映射 deck、notetype、tags、guid 等特殊列 | IMPLEMENTED |
| [A18-07](areas/A18.md) | 为行指定牌组并检查不可用/冲突目标 | PARTIAL |
| [A18-08](areas/A18.md) | 指定导入目标牌组与默认笔记类型 | IMPLEMENTED |
| [A18-09](areas/A18.md) | 按行notetype列解析异构类型笔记 | PARTIAL |
| [A18-10](areas/A18.md) | 对重复笔记按更新、保留或复制策略处理（本地真实 SQLite 53/53、adapter794/794；GUID 同批及原牌组安全修复，Core/真实 UI 残余） | PARTIAL |
| [A18-11](areas/A18.md) | 保留HTML或将字段按纯文本导入 | IMPLEMENTED |
| [A18-12](areas/A18.md) | 取消预览或提交导入，显示进度、完成和失败结果 | IMPLEMENTED |
| [A18-13](areas/A18.md) | 导出笔记为分隔文本 | IMPLEMENTED |
| [A18-14](areas/A18.md) | 导出卡片文本 | IMPLEMENTED |
| [A18-15](areas/A18.md) | 生成分隔文本并正确转义分隔符、引号和换行 | IMPLEMENTED |
| [A18-16](areas/A18.md) | 选择保存或分享导出文件 | IMPLEMENTED |
| [A18-17](areas/A18.md) | 导入及导出文本编码、BOM与非UTF-8内容 | PARTIAL |
| [A18-18](areas/A18.md) | 文本导出中的媒体引用 | IMPLEMENTED |
| [A19-01](areas/A19.md) | 打开媒体检查并取得缺失、未使用数量及 Core 报告 | IMPLEMENTED |
| [A19-02](areas/A19.md) | 重试检查及展示加载、失败/不可用状态 | IMPLEMENTED |
| [A19-03](areas/A19.md) | 标记含缺失媒体的笔记 | IMPLEMENTED |
| [A19-04](areas/A19.md) | 展示缺失文件和空结果 | IMPLEMENTED |
| [A19-05](areas/A19.md) | 展示未使用文件并选择要移入回收站的文件 | IMPLEMENTED |
| [A19-06](areas/A19.md) | 从模板字段展开常见媒体引用 | PARTIAL |
| [A19-07](areas/A19.md) | 从笔记、模板、CSS收集静态引用并阻止不确定结果的删除 | PARTIAL |
| [A19-08](areas/A19.md) | 确认后将全部未使用文件放入可恢复回收站 | IMPLEMENTED |
| [A19-09](areas/A19.md) | 本地移动前检查快照稳定性与安全条件 | IMPLEMENTED |
| [A19-10](areas/A19.md) | 查看回收站、恢复其中媒体并处理同名冲突 | IMPLEMENTED |
| [A19-11](areas/A19.md) | 检视回收站文件后确认永久清空 | IMPLEMENTED |
| [A19-12](areas/A19.md) | 将缺失媒体笔记标记动作反馈给用户 | IMPLEMENTED |
| [A19-13](areas/A19.md) | 安全校验编辑器媒体文件名并插入图片引用 | IMPLEMENTED |
| [A19-14](areas/A19.md) | 读取Core媒体文件并安全处理平台文件句柄 | PARTIAL |
| [A19-15](areas/A19.md) | 在编辑器中暂存新媒体并在操作结束清理临时文件 | PARTIAL |
| [A19-16](areas/A19.md) | 创建/恢复媒体备份及导出含媒体集合包 | PARTIAL |
| [A19-17](areas/A19.md) | 检查时修复非法文件名及引用 | PARTIAL |
| [A20-01](areas/A20.md) | 从牌组页维护菜单启动数据库检查并确认操作 | PARTIAL |
| [A20-02](areas/A20.md) | 检查前按磁盘空间状态警告用户 | PARTIAL |
| [A20-03](areas/A20.md) | 检查期间显示阶段及进度，完成后汇报 | IMPLEMENTED |
| [A20-04](areas/A20.md) | 执行 SQLite 完整性、优化及卡片/笔记/历史扫描 | IMPLEMENTED |
| [A20-05](areas/A20.md) | 修复损坏项并呈现Core问题或SQLite修复计数 | PARTIAL |
| [A20-06](areas/A20.md) | 检查失败或完整性异常时提示用户重试/采取修复步骤 | IMPLEMENTED |
| [A20-07](areas/A20.md) | 查找空卡并按笔记分组呈现可删除结果 | IMPLEMENTED |
| [A20-08](areas/A20.md) | 空卡报告为空时给出无结果状态 | IMPLEMENTED |
| [A20-09](areas/A20.md) | 删除报告中的空卡，并可选择保留无有效卡的笔记 | IMPLEMENTED |
| [A20-10](areas/A20.md) | 删除空卡后提供撤销入口并在完成页报告删除数 | PARTIAL |
| [A20-11](areas/A20.md) | 展示当前撤销可用状态和历史动作（[#697](https://github.com/JohnXu22786/anki-dart/pull/697) 局部实际证据） | PARTIAL |
| [A20-12](areas/A20.md) | 撤销/重做最近集合操作 | IMPLEMENTED |
| [A20-13](areas/A20.md) | 浏览器笔记修改及集合操作的撤销/重做 | IMPLEMENTED |
| [A20-14](areas/A20.md) | 复习回答和复习后操作使用集合历史回退并刷新队列 | IMPLEMENTED |
| [A20-15](areas/A20.md) | 防止过期空卡报告删除新的/已变化卡片 | IMPLEMENTED |
| [A20-16](areas/A20.md) | 本地空卡删除事务 | IMPLEMENTED |
| [A20-17](areas/A20.md) | 本地修复提交与失败回滚（真实 SQLite 物理6/6、adapter704/704；已提交后 ack 失败非回滚，原 UI/Core 全链未验） | IMPLEMENTED |
| [A20-18](areas/A20.md) | 无法通过完整性检查时抢救损坏集合 | MISSING |
| [A21-01](areas/A21.md) | 查看备份历史并读取快照列表 | IMPLEMENTED |
| [A21-02](areas/A21.md) | 用户手动创建即时备份 | IMPLEMENTED |
| [A21-03](areas/A21.md) | 打开集合时自动备份并受最小间隔控制 | IMPLEMENTED |
| [A21-04](areas/A21.md) | 自动备份保留预览与清理候选筛选 | IMPLEMENTED |
| [A21-05](areas/A21.md) | 恢复选中历史备份并确认覆盖当前集合 | IMPLEMENTED |
| [A21-06](areas/A21.md) | 导出便携式 `.ankibackup`，包含媒体 | PARTIAL |
| [A21-07](areas/A21.md) | 导入便携备份或完整集合包并恢复 | IMPLEMENTED |
| [A21-08](areas/A21.md) | 下载保留调度与历史的 `.colpkg` | IMPLEMENTED |
| [A21-09](areas/A21.md) | 桥接外部备份并处理版本确认 | IMPLEMENTED |
| [A21-10](areas/A21.md) | Web恢复前备份当前代并在打开失败时回滚 | IMPLEMENTED |
| [A21-11](areas/A21.md) | 配置文件首次初始化、默认配置及完成引导标记 | IMPLEMENTED |
| [A21-12](areas/A21.md) | 创建和重命名配置文件并持久化活动项 | IMPLEMENTED |
| [A21-13](areas/A21.md) | 切换活动配置前执行安全检查并持久化选择 | IMPLEMENTED |
| [A21-14](areas/A21.md) | 持久化配置文件元数据并读取旧版记录 | IMPLEMENTED |
| [A21-15](areas/A21.md) | 恢复失败回退与普通启动的边界 | PARTIAL |
| [A21-16](areas/A21.md) | 处理迁移/恢复中途失败，避免半写状态冒充成功 | PARTIAL |
| [A21-17](areas/A21.md) | 旧版 Dart 集合交由 Core 前保留副本 | IMPLEMENTED |
| [A21-18](areas/A21.md) | 旧集合结构升级 | VERIFIED |
| [A22-01](areas/A22.md) | 打开设置、按分组浏览并搜索偏好 | PARTIAL |
| [A22-02](areas/A22.md) | 修改主题（跟随系统/亮/暗）和应用语言 | IMPLEMENTED |
| [A22-03](areas/A22.md) | 控制复习器答题按钮显示、Hard/Easy 隐藏、答案按钮位置及顶栏 | IMPLEMENTED |
| [A22-04](areas/A22.md) | 配置点按/角落手势、滑动灵敏度及双击超时 | IMPLEMENTED |
| [A22-05](areas/A22.md) | 显示或隐藏复习器音频播放按钮 | IMPLEMENTED |
| [A22-06](areas/A22.md) | 设置复习页垂直居中和屏幕常亮 | IMPLEMENTED |
| [A22-07](areas/A22.md) | 调整卡片、图片与答题按钮缩放 | PARTIAL |
| [A22-08](areas/A22.md) | 导入显示偏好并预览兼容键 | PARTIAL |
| [A22-09](areas/A22.md) | 配置卡片浏览器字体大小及媒体文件名显示 | IMPLEMENTED |
| [A22-10](areas/A22.md) | 设置学习日切换、提前学习/折叠时间及复习时间限制 | PARTIAL |
| [A22-11](areas/A22.md) | 管理自动备份频率/保留份数及本地备份清理（[#689](https://github.com/JohnXu22786/anki-dart/pull/689)、[#693](https://github.com/JohnXu22786/anki-dart/pull/693) 局部实际证据） | PARTIAL |
| [A22-12](areas/A22.md) | 固定工具栏操作及配置用户槽位 | IMPLEMENTED |
| [A22-13](areas/A22.md) | 复习器键盘快捷键与自定义工具栏按钮 | PARTIAL |
| [A22-14](areas/A22.md) | 开发者调试与实验项 | PARTIAL |
| [A22-15](areas/A22.md) | 通知、复习提醒、同步端点/凭据及备份目录等系统级偏好 | PARTIAL |
| [A22-16](areas/A22.md) | 旧键读取及替代设置迁移 | PARTIAL |
| [A22-17](areas/A22.md) | 从牌组页手动启动普通同步并显示完成或失败结果 | IMPLEMENTED |
| [A22-18](areas/A22.md) | 全量同步冲突时选择保留本地或远端并二次确认覆盖 | PARTIAL |
| [A22-19](areas/A22.md) | 显示媒体同步进度并允许取消或恢复查看 | PARTIAL |
| [A22-20](areas/A22.md) | 全量下载覆盖本地之前创建并等待安全备份 | IMPLEMENTED |
| [A23-01](areas/A23.md) | 从牌组菜单进入提醒管理，并区分全局与指定牌组范围 | IMPLEMENTED |
| [A23-02](areas/A23.md) | 创建、编辑、删除、启停提醒并持久化 | IMPLEMENTED |
| [A23-03](areas/A23.md) | 提醒时间按本地时区每日触发，跨夏令时保持墙钟时间 | PARTIAL |
| [A23-04](areas/A23.md) | Android定时响铃时读取最新牌组到期数并按提醒条件决定是否通知 | IMPLEMENTED |
| [A23-05](areas/A23.md) | 按全局或指定牌组范围计算待复习数，牌组已删除时不错误通知 | IMPLEMENTED |
| [A23-06](areas/A23.md) | 阈值、当天已复习抑制条件控制提醒资格 | IMPLEMENTED |
| [A23-07](areas/A23.md) | 通知权限请求及拒绝/不支持时保留配置并展示原因 | IMPLEMENTED |
| [A23-08](areas/A23.md) | Android取消旧闹钟后再授权和重排，避免旧时刻误触发 | IMPLEMENTED |
| [A23-09](areas/A23.md) | 重启、系统时区变更或应用恢复时重建/协调已存闹钟 | PARTIAL |
| [A23-10](areas/A23.md) | 前台恢复时检查需在前台执行的提醒，并避免同一天重复评估 | IMPLEMENTED |
| [A23-11](areas/A23.md) | 修改时区后刷新IANA本地时区并协调日程 | IMPLEMENTED |
| [A23-12](areas/A23.md) | 通知点击后切换配置并打开牌组列表 | IMPLEMENTED |
| [A23-13](areas/A23.md) | 每日触发只处理当前计划代次及具体发生时刻，防止旧回调重复通知 | IMPLEMENTED |
| [A23-14](areas/A23.md) | 仅当profile/集合有效时评估，后台集合忙或失败则不发送错误提醒 | IMPLEMENTED |
| [A23-15](areas/A23.md) | 牌组范围提醒可在牌组操作中发起，保存后保持范围一致 | IMPLEMENTED |
| [A23-16](areas/A23.md) | 桌面、Web等缺少原生定时能力时明确告知提醒仅前台可用或不支持 | PARTIAL |
| [A23-17](areas/A23.md) | Apple 无条件与条件提醒 | PARTIAL |
| [A23-18](areas/A23.md) | 通知操作中稍后 5 分钟或 1 小时再提醒 | PARTIAL |
| [A24-01](areas/A24.md) | 复习会话加载/自动推进失败时保存错误并允许恢复 | IMPLEMENTED |
| [A24-02](areas/A24.md) | 答题提交前失败可重试，提交后失败不重复评分 | IMPLEMENTED |
| [A24-03](areas/A24.md) | 快速重复答题不产生重复提交或队列/统计偏差 | PARTIAL |
| [A24-04](areas/A24.md) | 离开复习会话时释放焦点、滚动、音频和视频资源 | IMPLEMENTED |
| [A24-05](areas/A24.md) | 复习计时器提供本地化屏幕阅读器语义且不抢焦点 | IMPLEMENTED |
| [A24-06](areas/A24.md) | 复习键盘焦点可达且快捷键不会重复触发 | IMPLEMENTED |
| [A24-07](areas/A24.md) | 卡片浏览退出时清理搜索、焦点及滚动控制器 | IMPLEMENTED |
| [A24-08](areas/A24.md) | 卡片浏览失败展示可理解反馈并允许恢复 | PARTIAL |
| [A24-09](areas/A24.md) | 大型卡片集合的列表加载和滚动开销可控 | PARTIAL |
| [A24-10](areas/A24.md) | 浏览器编辑/删除及批量动作保持卡片与笔记一致 | PARTIAL |
| [A24-11](areas/A24.md) | 牌组列表刷新与增删改计数一致 | IMPLEMENTED |
| [A24-12](areas/A24.md) | 删除牌组后的撤销/重做维持存储与可见树一致 | PARTIAL |
| [A24-13](areas/A24.md) | 屏幕异步响应过期或页面销毁后不覆盖新状态 | PARTIAL |
| [A24-14](areas/A24.md) | 大字体/窄屏下复习、浏览和牌组管理仍可操作 | PARTIAL |
| [A24-15](areas/A24.md) | 牌组、浏览和模板编辑控件具备可访问语义和操作名称 | PARTIAL |
| [A24-16](areas/A24.md) | 异步搜索与选择变化不展示过期卡片结果 | PARTIAL |
| [A24-17](areas/A24.md) | 错误上报保留诊断信息且不泄露卡片私密内容 | PARTIAL |
