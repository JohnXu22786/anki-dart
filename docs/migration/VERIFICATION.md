# 验证依据

[迁移对账](FEATURE_MATRIX.md)

本轮核对源码和现有测试。没有运行记录的测试名仅作复测入口，不能证明行为已通过。

## IMPLEMENTED（86）

- [A01-01](areas/A01.md) 打开牌组页后加载牌组树、计数并显示树节点 — `test/deck_picker_load_deck_list_test.dart`、`test/deck_picker_previous_version_test.dart`覆盖纯Dart顺序/投影；未验证原生生命周期集成
- [A01-02](areas/A01.md) 展示父子牌组、层级缩进、展开/折叠 — `test/deck_picker_expand_toggle_effects_test.dart`、`packages/anki_collection_sqlite/test/deck_tree_test.dart`；不覆盖像素/无障碍树
- [A01-03](areas/A01.md) 展开/折叠状态切换并重新计算可见节点 — `test/deck_picker_expand_toggle_effects_test.dart`验证状态效果；repository/真实UI链路未由该测试覆盖
- [A01-04](areas/A01.md) 从牌组行直接进入学习 — `test/deck_picker_selection_effects_test.dart`及screen中的repository接口；纯效果测试不能证明导航宿主已连接
- [A01-05](areas/A01.md) 牌组上下文菜单提供管理动作并按牌组类型区分选项 — deck_picker_screen_test.dart 菜单交互，未验证系统接收动作
- [A01-06](areas/A01.md) 新建普通牌组及创建子牌组 — `test/deck_picker_load_deck_list_test.dart`不覆盖创建；SQLite `deck_tree_test.dart`验证树结构，不验证创建链路
- [A01-07](areas/A01.md) 重命名牌组 — Screen/repository接口可追踪；未确认专用端到端测试
- [A01-08](areas/A01.md) 删除牌组，确认影响范围并支持撤销/重做 — `test/deck_picker_delete_deck_plan_test.dart`及`test/deck_picker_delete_selected_deck_callbacks_test.dart`；仍未覆盖真实Core持久化；未覆盖Core删除持久化和级联影响
- [A01-09](areas/A01.md) 按名称过滤牌组并清除查询 — deck_picker_screen_test.dart 页面测试，待验证层级匹配
- [A01-10](areas/A01.md) 牌组描述查看和编辑 — deck_picker_screen_test.dart:1985 用替身验证加载、两字段保存和刷新
- [A01-11](areas/A01.md) 普通牌组选项打开、编辑并保存 — `test/backend_deck_options_raw_test.dart`、`test/deck_options_destination_test.dart`及编辑器相关测试验证局部映射；不等同与AnkiDroid全字段一致
- [A01-12](areas/A01.md) 过滤牌组管理：重建、清空、编辑条件/选项 — `test/filtered_deck_excluded_search_plan_test.dart`、`test/deck_picker_filtered_deck_operation_plan_test.dart`覆盖计划逻辑；UI/Core集成未证实
- [A01-13](areas/A01.md) 自定义学习入口、标签/限制/提前复习/遗忘卡/预览新卡等动作 — `test/custom_study_search_test.dart`、`test/custom_study_forgotten_cards_test.dart`及`test/custom_study_card_state_test.dart`只覆盖搜索/状态等局部逻辑
- [A01-14](areas/A01.md) 浏览或导出指定牌组 — `test/deck_picker_export_deck_request_test.dart`及导出映射测试；未覆盖所有设备文件系统
- [A02-05](areas/A02.md) 从牌组解除埋藏 — deck_picker_screen_test.dart:2668、2716 撤销、重做和失败
- [A02-06](areas/A02.md) 通过自定义学习菜单选择按卡片状态或标签 — `deck_picker_screen_test.dart` 自定义学习表单/请求断言（约 3686 行）；未执行
- [A02-07](areas/A02.md) 标签/卡片状态自定义：选择新卡、到期卡、复习卡、全部卡并设数量 — `deck_picker_screen_test.dart` 验证 `CustomStudyTagsRequest.state/cardLimit`；后端单测未核
- [A02-08](areas/A02.md) 标签模式包含/排除标签、选择卡片状态，校验数量及标签上限 — `deck_picker_screen_test.dart` 断言 includedTags；静态证据，不代表 Core 与 SQLite 表现同等
- [A02-09](areas/A02.md) 提前学习未来若干天的复习卡（review ahead） — custom_study_review_ahead_request_test.dart 请求测试
- [A02-10](areas/A02.md) 学习最近遗忘的卡片，可设回溯天数 — `deck_picker_screen_test.dart` provider fake 有 forgotten methods；具体服务结果未测
- [A02-11](areas/A02.md) 预览过去 N 天加入的新卡 — `deck_picker_screen_test.dart` fake provider 可观察调用；未运行及未测真实 Core
- [A02-12](areas/A02.md) 调整今日新卡额度 — deck_picker_screen_test.dart:3815、3889 额度请求与表单，未运行
- [A02-13](areas/A02.md) 今日复习上限扩展 — `deck_picker_screen_test.dart` fake repository 校验请求 delta；未运行
- [A02-14](areas/A02.md) 自定义学习标签筛选前查询标签和默认限制 — `deck_picker_screen_test.dart` fake provider 覆盖表单交互；无实际 SQLite/Core 同数据对照
- [A02-15](areas/A02.md) 取消或无匹配卡时不误创建/开始空 session — `deck_picker_screen_test.dart` 校验对话框请求/取消；没有空结果集成证明
- [A03-01](areas/A03.md) 从牌组列表按 deck id 打开普通牌组选项 — `apps/anki/test/deck_options_editor_test.dart` 是编辑状态测试，不覆盖导航/真实页面
- [A03-02](areas/A03.md) 从复习器打开当前牌组选项 — `reviewer_screen_test.dart` 覆盖菜单回调存在性，不验证保存
- [A03-03](areas/A03.md) 载入预设当前值、默认值、每日限制及牌组覆盖 — `apps/anki/test/deck_options_editor_test.dart` 覆盖编辑器状态，非真实集合往返
- [A03-04](areas/A03.md) 编辑新卡每日上限、收集优先级、排序、学习步骤、毕业间隔与新卡/复习混排 — `test/deck_options_display_order_test.dart` 覆盖次序投影，未覆盖全部数值编辑/保存
- [A03-05](areas/A03.md) 编辑复习每日上限、复习排序/混排、最大间隔、ease 与间隔乘数 — `apps/anki/test/deck_options_editor_test.dart` 不证明真实 Core 保存
- [A03-06](areas/A03.md) 编辑遗忘步骤、最小遗忘间隔、leech 阈值及动作 — `test/deck_options_lapse_test.dart` 覆盖局部遗忘选项，不代表全部页面路径
- [A03-07](areas/A03.md) 编辑埋 bury 规则、每日上限继承、计时器与回答行为 — `apps/anki/test/deck_options_editor_test.dart` 为局部状态证据，未测实际复习效果
- [A03-08](areas/A03.md) 设置 FSRS 启用、期望保留率与参数 — deck_options_editor_test.dart:262 草稿和回调，未运行真实集合
- [A03-09](areas/A03.md) 运行 FSRS 模拟、历史评估/健康检查并显示结果 — 未运行测试；静态可见请求、结果模型，不等价于实际计算验证
- [A03-10](areas/A03.md) 恢复字段默认值、区分预设默认与当前牌组覆写 — deck_options_editor_test.dart:355 草稿和回调，未运行真实集合
- [A03-13](areas/A03.md) 生成当前预设的 FSRS 训练筛选提示，排除暂停卡 — deck_options_editor_test.dart:1593 检查放弃搜索草稿，未证明可浏览命中结果
- [A03-14](areas/A03.md) 对预设 FSRS 参数执行优化后保存配置并处理不可用/无效目标 — deck_options_editor_test.dart:898 草稿和回调，未运行真实集合
- [A03-15](areas/A03.md) 筛选牌组构建选项：搜索条件、顺序、限制、延迟、重建/清空 — `FilteredDeckOptionsViewModelTest.kt` 覆盖 Android 状态路径；Dart `filtered_deck_options_validation_test.dart` 覆盖校验投影，非端到端
- [A03-16](areas/A03.md) 筛选牌组查询验证、空查询及错误时禁止/恢复构建 — 上游 `AnkiDroid/src/test/java/com/ichi2/anki/filtered/FilteredDeckOptionsViewModelTest.kt`；Dart `test/filtered_deck_options_validation_test.dart`，均不代表跨端 UI 同步
- [A03-17](areas/A03.md) 保存自定义调度脚本原文 — deck_options_editor_test.dart:519 编辑与恢复
- [A03-18](areas/A03.md) 未保存修改退出确认 — deck_options_editor_test.dart:719 历史保留率草稿
- [A04-01](areas/A04.md) 进入复习器、展示当前卡与队列计数 — `apps/anki/test/reviewer_screen_test.dart` 覆盖会话控制器；未作为真实 Core collection 集成测试
- [A04-02](areas/A04.md) 答案显示、评分选择与提交 — `reviewer_screen_test.dart`、Core `scheduler/answering/mod.rs` 内测试；Dart action 单测不验证持久化
- [A04-03](areas/A04.md) 新卡进入学习步进、Again/Hard/Good/Easy 选择 — card_answer_apply_test.dart:155、191、336 和 learning_card_scheduling_states_test.dart:53、101、162，未运行
- [A04-04](areas/A04.md) 学习卡日内步进及到期卡优先 — 尚未找到该 helper 的专属测试文件；无跨 Core 顺序测试
- [A04-05](areas/A04.md) 学习步进毕业并转为复习卡 — card_answer_apply_test.dart:155、191、336 和 learning_card_scheduling_states_test.dart:53、101、162，未运行
- [A04-06](areas/A04.md) 复习失败进入重新学习（lapse）、再毕业 — card_answer_apply_test.dart:155、191、336 和 learning_card_scheduling_states_test.dart:53、101、162，未运行
- [A04-07](areas/A04.md) 日内（分钟）学习与跨日（天）学习间隔边界 — card_scheduling_states_dispatch_test.dart、answer_timing_snapshot_test.dart 为本地调度参考，未核验两后端等价
- [A04-08](areas/A04.md) 学习日截止时间及今日剩余/完成计数 — `android_home_widgets.dart` `SchedTimingTodayResponse.fromBuffer` 是 widgets 解析证据，不覆盖 reviewer 计数
- [A04-09](areas/A04.md) 学习/新卡每日上限及牌组限制 — card_scheduling_states_dispatch_test.dart、answer_timing_snapshot_test.dart 为本地调度参考，未核验两后端等价
- [A04-10](areas/A04.md) 新卡、学习、复习主队列顺序及 learn-ahead — `reviewer_screen_test.dart`；未确认队列 helper fixture；未覆盖真实 RPC 排序
- [A04-11](areas/A04.md) 兄弟卡埋藏（bury siblings）及手动埋藏 — card_scheduling_states_dispatch_test.dart、answer_timing_snapshot_test.dart 为本地调度参考，未核验两后端等价
- [A04-12](areas/A04.md) leech 阈值触发、标记或暂停 — card_scheduling_states_dispatch_test.dart、answer_timing_snapshot_test.dart 为本地调度参考，未核验两后端等价
- [A04-13](areas/A04.md) 撤销评分、还原卡片状态和队列位置 — Core `scheduler/queue/undo.rs` `undo` tests 覆盖队列变更恢复；`reviewer_screen_test.dart` 不证明数据库恢复
- [A04-14](areas/A04.md) 撤销埋藏/暂停等最近复习操作 — 未确认 Dart collection action 与 Core undo 的端到端测试
- [A04-15](areas/A04.md) FSRS 参数、复习评分及下一次间隔 — Core scheduler answering/FSRS tests 验算法；无 Dart 侧复刻测试属预期
- [A04-16](areas/A04.md) SQLite/collection 持久化与 queue rebuild — card_scheduling_states_dispatch_test.dart、answer_timing_snapshot_test.dart 为本地调度参考，未核验两后端等价
- [A04-17](areas/A04.md) 生产控制器与测试替身的边界 — 已有 `reviewer_screen_test.dart` screen tests；mocks/fixtures 不等同 backend_models/SQLite 集成覆盖。本轮未运行测试
- [A05-01](areas/A05.md) 牌组选项开关 FSRS 并保存配置 — 静态追踪；未运行
- [A05-02](areas/A05.md) 设置全局及牌组期望保留率 — 静态追踪；未运行
- [A05-03](areas/A05.md) 编辑参数向量并校验参数合法性 — 静态追踪；未运行
- [A05-04](areas/A05.md) 重新读取当前预设已保存的 FSRS 参数 — 静态追踪；未运行
- [A05-05](areas/A05.md) 选择忽略日期及训练数据范围 — 静态追踪；未运行
- [A05-06](areas/A05.md) 用复习记录优化 FSRS 参数 — `fsrs_legacy_evaluate_ui_test.dart` 非此路径；优化专项未运行
- [A05-07](areas/A05.md) 评估旧版 FSRS 参数 — `fsrs_legacy_evaluate_ui_test.dart` 存在，未执行；名字覆盖范围需核实
- [A05-08](areas/A05.md) 模拟单次 FSRS 复习计划 — `fsrs_simulator_dialog_test.dart` 存在，未执行
- [A05-09](areas/A05.md) 按不同参数比较未来复习工作量 — 同 A05-08；未运行
- [A05-10](areas/A05.md) 计算最佳期望保留率 — 静态追踪；未运行
- [A05-11](areas/A05.md) 模拟器回填牌组选项草稿 — `fsrs_simulator_dialog_test.dart` 存在，未执行
- [A05-12](areas/A05.md) 勾选 FSRS 配置变更后的重排 — 静态追踪；未运行
- [A05-13](areas/A05.md) 浏览器展示 FSRS 难度、稳定度、可提取性 — 静态追踪；未运行
- [A05-17](areas/A05.md) Core 读取旧版参数兼容 — 静态检索 `fsrs_params_4/5/6` 迁移逻辑；未运行迁移测试
- [A06-01](areas/A06.md) 从普通牌组创建筛选牌组并提交名称 — `apps/anki/test/deck_picker_screen_test.dart`；仅覆盖 screen 行为，非端到端持久化
- [A06-02](areas/A06.md) 第一搜索条件、卡数上限和排序 — `test/filtered_deck_options_validation_test.dart`；输入校验测试不证明查询结果顺序
- [A06-03](areas/A06.md) 可选第二搜索条件、上限与排序 — `test/filtered_deck_options_validation_test.dart`；静态覆盖不足以确认两条件优先级
- [A06-04](areas/A06.md) 筛选卡片是否重排程及再次延迟选项 — `test/filtered_deck_options_validation_test.dart`；无真实复习后排程验证
- [A06-05](areas/A06.md) 构建筛选牌组：按配置选择符合条件卡片 — `test/filtered_deck_build_outcome_test.dart`、`test/filtered_deck_backend_conversion_test.dart`；不是平台 UI 集成测试
- [A06-06](areas/A06.md) 预览近期新增卡 — `apps/anki/test/custom_study_preview_new_cards_request_test.dart`、`test/custom_study_preview_new_cards_test.dart`；仅请求构造
- [A06-07](areas/A06.md) 重建已有筛选牌组 — `test/deck_picker_filtered_deck_operation_plan_test.dart`、`test/filtered_deck_build_outcome_test.dart`；未覆盖真实集合副作用
- [A06-08](areas/A06.md) 清空筛选牌组：卡片返回原牌组 — `test/deck_picker_filtered_deck_operation_plan_test.dart`；计划测试不等同存储集成证据
- [A06-09](areas/A06.md) 零匹配时的构建及允许空筛选牌组选项 — `test/filtered_deck_build_outcome_test.dart`；结果模型测试不能证明真实集合 UI
- [A06-10](areas/A06.md) 编辑现有筛选牌组配置 — `apps/anki/test/deck_picker_screen_test.dart`；未验证旧配置往返完整性
- [A06-11](areas/A06.md) 删除筛选牌组 — `test/deck_picker_delete_deck_plan_test.dart`；计划单测不验证卡片归属副作用
- [A06-12](areas/A06.md) 搜索范围排除其他筛选牌组并避免重复抽卡 — `test/filtered_deck_excluded_search_plan_test.dart`；计划层证据，不覆盖 Core 查询执行
- [A06-13](areas/A06.md) 单独预览新卡、复习提前、遗忘卡 custom study 变体 — `test/custom_study_review_ahead_test.dart`、`test/custom_study_forgotten_cards_test.dart`；算法/请求测试，不是端到端对照
- [A06-14](areas/A06.md) 构建失败、空输入和重复操作的反馈 — `apps/anki/test/deck_picker_screen_test.dart`；mock/UI 测试未证明失败后数据一致性

## PARTIAL（9）

- [A02-01](areas/A02.md) 在牌组概览查看新卡、待复习、学习中数量并进入学习选项 — deck_picker_screen_test.dart 覆盖牌组操作，未见独立概览流验证
- [A02-02](areas/A02.md) 从牌组数量/学习按钮打开选项，并开始学习 — deck_picker_screen_test.dart 覆盖牌组操作，未见独立概览流验证
- [A02-03](areas/A02.md) 选项页显示正常、空队列及祝贺状态 — deck_picker_screen_test.dart 覆盖牌组操作，未见独立概览流验证
- [A02-04](areas/A02.md) 祝贺页继续自定义学习或返回牌组 — deck_picker_screen_test.dart 覆盖牌组操作，未见独立概览流验证
- [A03-11](areas/A03.md) 创建预设、另存为新预设、重命名和删除预设 — 没有发现覆盖上述四种实际预设生命周期的测试
- [A03-12](areas/A03.md) 将牌组切换到另一预设并查看当前预设关联牌组 — 无该切换操作的实际页面/数据库测试证据
- [A05-14](areas/A05.md) 手动改到期日时限制 FSRS 排程 — 静态追踪；未运行
- [A05-15](areas/A05.md) 浏览器批量手动评分限制 — 静态追踪；未运行
- [A05-16](areas/A05.md) 统计中查看 FSRS 记忆相关数据 — 静态检索；未运行
