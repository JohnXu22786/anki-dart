# 验证依据

[迁移对账](FEATURE_MATRIX.md)

本轮核对源码和现有测试。没有运行记录的测试名仅作复测入口，不能证明行为已通过。

## IMPLEMENTED（25）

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

## PARTIAL（4）

- [A02-01](areas/A02.md) 在牌组概览查看新卡、待复习、学习中数量并进入学习选项 — deck_picker_screen_test.dart 覆盖牌组操作，未见独立概览流验证
- [A02-02](areas/A02.md) 从牌组数量/学习按钮打开选项，并开始学习 — deck_picker_screen_test.dart 覆盖牌组操作，未见独立概览流验证
- [A02-03](areas/A02.md) 选项页显示正常、空队列及祝贺状态 — deck_picker_screen_test.dart 覆盖牌组操作，未见独立概览流验证
- [A02-04](areas/A02.md) 祝贺页继续自定义学习或返回牌组 — deck_picker_screen_test.dart 覆盖牌组操作，未见独立概览流验证
