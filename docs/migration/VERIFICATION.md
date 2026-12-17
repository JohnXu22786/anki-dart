# 验证依据

[迁移对账](FEATURE_MATRIX.md)

本轮核对源码和现有测试。没有运行记录的测试名仅作复测入口，不能证明行为已通过。

## IMPLEMENTED（14）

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
