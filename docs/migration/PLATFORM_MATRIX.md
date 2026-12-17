# 平台差异

[迁移对账](FEATURE_MATRIX.md)

按实际后端区分共享 Flutter、原生 Core 与本地 SQLite。源码可达性不保证各端运行结果。

## IMPLEMENTED（86）

- [A01-01](areas/A01.md) 打开牌组页后加载牌组树、计数并显示树节点 — Dart由Flutter承载页面；Android额外处理生命周期、后台备份与设备入口
- [A01-02](areas/A01.md) 展示父子牌组、层级缩进、展开/折叠 — Android节点呈现依赖原生列表布局；Dart以Flutter组件构建
- [A01-03](areas/A01.md) 展开/折叠状态切换并重新计算可见节点 — Android列表适配器与Flutter局部状态更新机制不同
- [A01-04](areas/A01.md) 从牌组行直接进入学习 — Android可通过Activity/Intent导航；Flutter由应用路由/回调完成
- [A01-05](areas/A01.md) 牌组上下文菜单提供管理动作并按牌组类型区分选项 — Android菜单是原生上下文菜单；Flutter以弹层呈现，菜单顺序和可用性须与平台规范对齐
- [A01-06](areas/A01.md) 新建普通牌组及创建子牌组 — Android创建对话框及键盘行为为原生；Dart使用Flutter表单
- [A01-07](areas/A01.md) 重命名牌组 — 平台输入对话框与键盘确认差异
- [A01-08](areas/A01.md) 删除牌组，确认影响范围并支持撤销/重做 — Android确认Dialog及系统返回行为与Flutter弹窗不同
- [A01-09](areas/A01.md) 按名称过滤牌组并清除查询 — Flutter 本地显示过滤，不写数据库
- [A01-10](areas/A01.md) 牌组描述查看和编辑 — Android可复用WebView/原生弹窗；Flutter编辑器渲染方式不同
- [A01-11](areas/A01.md) 普通牌组选项打开、编辑并保存 — 页面布局和选项控件遵循各平台UI；底层设置格式共享
- [A01-12](areas/A01.md) 过滤牌组管理：重建、清空、编辑条件/选项 — Android过滤牌组选项独立Fragment；Dart用专用Flutter编辑器
- [A01-13](areas/A01.md) 自定义学习入口、标签/限制/提前复习/遗忘卡/预览新卡等动作 — Android把部分选项置于Study Options子页；Flutter在deck picker上以动作表单调用服务
- [A01-14](areas/A01.md) 浏览或导出指定牌组 — Android文件分享与Flutter文件提供器不同
- [A02-05](areas/A02.md) 从牌组解除埋藏 — 共享菜单仅在 hasBuried 时出现，祝贺页入口见 A02-04
- [A02-06](areas/A02.md) 通过自定义学习菜单选择按卡片状态或标签 — Core 请求交给调度器；SQLite 本地创建 filtered deck
- [A02-07](areas/A02.md) 标签/卡片状态自定义：选择新卡、到期卡、复习卡、全部卡并设数量 — Core 传 `CustomStudyRequest_Cram.kind/cardLimit`；SQLite 搜索条件构造 filtered deck
- [A02-08](areas/A02.md) 标签模式包含/排除标签、选择卡片状态，校验数量及标签上限 — Core defaults 返回 include/exclude 标志；SQLite `projectTagsDialogInitialization` 只用 collection/deck tags 初始化
- [A02-09](areas/A02.md) 提前学习未来若干天的复习卡（review ahead） — SQLite 在 custom_study_review_ahead_request.dart:19 设置 reschedule 为 true
- [A02-10](areas/A02.md) 学习最近遗忘的卡片，可设回溯天数 — 原生交由 scheduler；Dart Core 服务/SQLite filtered deck 双路径
- [A02-11](areas/A02.md) 预览过去 N 天加入的新卡 — Core scheduler 服务与 SQLite filtered deck 各自实现
- [A02-12](areas/A02.md) 调整今日新卡额度 — Core 读 defaults 并发 delta；SQLite 从 storage 取默认并增加额度
- [A02-13](areas/A02.md) 今日复习上限扩展 — Core `reviewLimitDelta`，SQLite `_storage.extendCustomStudyLimits(reviewDelta)`
- [A02-14](areas/A02.md) 自定义学习标签筛选前查询标签和默认限制 — Dart Core 从 service defaults 取 tags、counts；SQLite 从 tags/deck storage 投影
- [A02-15](areas/A02.md) 取消或无匹配卡时不误创建/开始空 session — 原生空态来自 scheduler；SQLite 建 filtered deck 时 `allowEmpty: false`
- [A03-01](areas/A03.md) 从牌组列表按 deck id 打开普通牌组选项 — Android 由原生页面承载选项；Dart picker 与编辑器在 Flutter 内
- [A03-02](areas/A03.md) 从复习器打开当前牌组选项 — 共享 Flutter 回调，按牌组类型分流
- [A03-03](areas/A03.md) 载入预设当前值、默认值、每日限制及牌组覆盖 — Dart 将 Core/SQLite 数据组装为编辑器值；Android 原生页面使用自身桥接
- [A03-04](areas/A03.md) 编辑新卡每日上限、收集优先级、排序、学习步骤、毕业间隔与新卡/复习混排 — Flutter 有字段模型/展示顺序；Android 2.25.3 页面不采用同一 Flutter 控件
- [A03-05](areas/A03.md) 编辑复习每日上限、复习排序/混排、最大间隔、ease 与间隔乘数 — Flutter 字段投影与 Android WebView 页面实现不同
- [A03-06](areas/A03.md) 编辑遗忘步骤、最小遗忘间隔、leech 阈值及动作 — Flutter 按配置字段展示遗忘区；Android 页面走原生资源/桥接
- [A03-07](areas/A03.md) 编辑埋 bury 规则、每日上限继承、计时器与回答行为 — Flutter 模型覆盖多项行为字段；Android 控件和默认值随版本/平台变化
- [A03-08](areas/A03.md) 设置 FSRS 启用、期望保留率与参数 — Flutter 实现 FSRS 训练、参数搜索/写入流程；旧版 Android 页面为单独实现
- [A03-09](areas/A03.md) 运行 FSRS 模拟、历史评估/健康检查并显示结果 — Flutter 将对话框/评估交互纳入应用层；Core/SQLite 执行计算
- [A03-10](areas/A03.md) 恢复字段默认值、区分预设默认与当前牌组覆写 — Dart 值对象同时携带 default/current；默认值重置和覆盖继承需由宿主保存逻辑调用
- [A03-13](areas/A03.md) 生成当前预设的 FSRS 训练筛选提示，排除暂停卡 — Dart 对预设名的反斜杠和引号转义；Android 版本的搜索 UI/查询不同
- [A03-14](areas/A03.md) 对预设 FSRS 参数执行优化后保存配置并处理不可用/无效目标 — Flutter 检查普通牌组、config 存在及可执行状态，再委托 SQLite storage
- [A03-15](areas/A03.md) 筛选牌组构建选项：搜索条件、顺序、限制、延迟、重建/清空 — Android 使用 Fragment/ViewModel；Flutter repository 组装筛选配置并调用 storage/Core
- [A03-16](areas/A03.md) 筛选牌组查询验证、空查询及错误时禁止/恢复构建 — Android 状态机/错误呈现与 Dart 模型不同
- [A03-17](areas/A03.md) 保存自定义调度脚本原文 — 共用编辑器，保存和执行分别验证
- [A03-18](areas/A03.md) 未保存修改退出确认 — 系统返回与页面退出都需确认
- [A04-01](areas/A04.md) 进入复习器、展示当前卡与队列计数 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-02](areas/A04.md) 答案显示、评分选择与提交 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-03](areas/A04.md) 新卡进入学习步进、Again/Hard/Good/Easy 选择 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-04](areas/A04.md) 学习卡日内步进及到期卡优先 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-05](areas/A04.md) 学习步进毕业并转为复习卡 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-06](areas/A04.md) 复习失败进入重新学习（lapse）、再毕业 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-07](areas/A04.md) 日内（分钟）学习与跨日（天）学习间隔边界 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-08](areas/A04.md) 学习日截止时间及今日剩余/完成计数 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-09](areas/A04.md) 学习/新卡每日上限及牌组限制 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-10](areas/A04.md) 新卡、学习、复习主队列顺序及 learn-ahead — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-11](areas/A04.md) 兄弟卡埋藏（bury siblings）及手动埋藏 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-12](areas/A04.md) leech 阈值触发、标记或暂停 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-13](areas/A04.md) 撤销评分、还原卡片状态和队列位置 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-14](areas/A04.md) 撤销埋藏/暂停等最近复习操作 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-15](areas/A04.md) FSRS 参数、复习评分及下一次间隔 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-16](areas/A04.md) SQLite/collection 持久化与 queue rebuild — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A04-17](areas/A04.md) 生产控制器与测试替身的边界 — 共享 Flutter 复习器。Core RPC 和 SQLite 本地存储分别处理调度，需对照结果
- [A05-01](areas/A05.md) 牌组选项开关 FSRS 并保存配置 — Android 为 WebView 页面，Dart 使用 Flutter 表单；均由 Core 保存
- [A05-02](areas/A05.md) 设置全局及牌组期望保留率 — Dart 表单分全局/牌组 retention 标签；Android 页面布局不同
- [A05-03](areas/A05.md) 编辑参数向量并校验参数合法性 — Dart 保留文本编辑及参数搜索字段；底层校验一致
- [A05-04](areas/A05.md) 重新读取当前预设已保存的 FSRS 参数 — Dart 暴露当前预设参数计算；未确认 Android 各预设动作等价
- [A05-05](areas/A05.md) 选择忽略日期及训练数据范围 — UI 搜索/日期控件的交互需逐项核对
- [A05-06](areas/A05.md) 用复习记录优化 FSRS 参数 — Dart 显示训练进度并提供取消回调；Android 展示方式不同
- [A05-07](areas/A05.md) 评估旧版 FSRS 参数 — Dart 显示 collection evaluation 结果
- [A05-08](areas/A05.md) 模拟单次 FSRS 复习计划 — Dart 用独立对话框；Android 入口嵌于牌组选项页面
- [A05-09](areas/A05.md) 按不同参数比较未来复习工作量 — Dart 设置模拟日数及参数；上限/展示文案需比对
- [A05-10](areas/A05.md) 计算最佳期望保留率 — Core 在调用前后检查取消，本地传入进度与取消回调。筛选牌组不可用
- [A05-11](areas/A05.md) 模拟器回填牌组选项草稿 — 共享回调，回填本身不写集合
- [A05-12](areas/A05.md) 勾选 FSRS 配置变更后的重排 — 两端均将是否重排作为明确选项
- [A05-13](areas/A05.md) 浏览器展示 FSRS 难度、稳定度、可提取性 — 均提供浏览器列；排序/空值显示需比对
- [A05-17](areas/A05.md) Core 读取旧版参数兼容 — 仅说明 Core 读取回填，不能推出本地存储永久迁移
- [A06-01](areas/A06.md) 从普通牌组创建筛选牌组并提交名称 — Android 表单 Fragment；Dart 在牌组上下文菜单中打开编辑器
- [A06-02](areas/A06.md) 第一搜索条件、卡数上限和排序 — 排序选项由后端标签提供；Flutter 表单本地显示
- [A06-03](areas/A06.md) 可选第二搜索条件、上限与排序 — 两端均支持额外搜索项；需确认禁用后旧值如何处理
- [A06-04](areas/A06.md) 筛选卡片是否重排程及再次延迟选项 — Dart 显式提供重排程与各答案延迟项；Android 表单同属筛选牌组配置
- [A06-05](areas/A06.md) 构建筛选牌组：按配置选择符合条件卡片 — Android ViewModel 直接调 collection；Dart 同时有 Core 与 SQLite 传输路径
- [A06-06](areas/A06.md) 预览近期新增卡 — Android dialog 的选项布局与 Dart 自定义学习表单不同
- [A06-07](areas/A06.md) 重建已有筛选牌组 — Dart 依 Core 服务或 SQLite 分支执行；Android 由筛选配置页动作触发
- [A06-08](areas/A06.md) 清空筛选牌组：卡片返回原牌组 — Core 由 service 执行，SQLite 走 storage；均按 deck ID 清空
- [A06-09](areas/A06.md) 零匹配时的构建及允许空筛选牌组选项 — Android 与 Dart 均公开 allow-empty 配置；仍需验证零匹配时 UI 反馈一致
- [A06-10](areas/A06.md) 编辑现有筛选牌组配置 — Android 从筛选牌组选项页进入；Dart 从上下文菜单进入
- [A06-11](areas/A06.md) 删除筛选牌组 — 删除确认及牌组删除的后端副作用由各端现有牌组流程负责
- [A06-12](areas/A06.md) 搜索范围排除其他筛选牌组并避免重复抽卡 — Android ViewModel 显式生成排除筛选牌组条件；Dart 查询组合委托 backend
- [A06-13](areas/A06.md) 单独预览新卡、复习提前、遗忘卡 custom study 变体 — 两端有 custom study 变体；特定表单字段/默认值并非完全同构
- [A06-14](areas/A06.md) 构建失败、空输入和重复操作的反馈 — 共享页面，后端错误和重复操作仍须行为测试

## PARTIAL（9）

- [A02-01](areas/A02.md) 在牌组概览查看新卡、待复习、学习中数量并进入学习选项 — 原生以 Activity/Fragment 承载概览和选项；Dart 单屏路由内展示牌组及动作
- [A02-02](areas/A02.md) 从牌组数量/学习按钮打开选项，并开始学习 — 原生手机 Activity、平板侧栏；Dart 路由进入 Reviewer
- [A02-03](areas/A02.md) 选项页显示正常、空队列及祝贺状态 — 原生分别渲染 Empty/Congrats；Dart状态和空队列反馈由牌组屏/学习入口组合
- [A02-04](areas/A02.md) 祝贺页继续自定义学习或返回牌组 — 原生祝贺按钮可直接启动自定义学习；Dart从牌组菜单进入，祝贺页布局未一一对应
- [A03-11](areas/A03.md) 创建预设、另存为新预设、重命名和删除预设 — 仅定位到当前预设编辑，未见创建、复制、改名、删除入口
- [A03-12](areas/A03.md) 将牌组切换到另一预设并查看当前预设关联牌组 — 当前预设可读，未定位切换和列出关联牌组的控件。训练查询不能代替切换
- [A05-14](areas/A05.md) 手动改到期日时限制 FSRS 排程 — SQLite 不支持的带记忆状态卡会触发 BrowserSchedulingLimit.fsrs，不能泛化为 Core 一律拒绝
- [A05-15](areas/A05.md) 浏览器批量手动评分限制 — SQLite 不支持时报告 FSRS 限制。RESCHEDULE_NOTE 是改期命令，不能证明改评分
- [A05-16](areas/A05.md) 统计中查看 FSRS 记忆相关数据 — 稳定度、难度及可提取性等图表要求 Core，本地统计覆盖有限
