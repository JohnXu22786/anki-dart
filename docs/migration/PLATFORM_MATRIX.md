# 平台差异

[迁移对账](FEATURE_MATRIX.md)

按实际后端区分共享 Flutter、原生 Core 与本地 SQLite。源码可达性不保证各端运行结果。

## IMPLEMENTED（25）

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

## PARTIAL（4）

- [A02-01](areas/A02.md) 在牌组概览查看新卡、待复习、学习中数量并进入学习选项 — 原生以 Activity/Fragment 承载概览和选项；Dart 单屏路由内展示牌组及动作
- [A02-02](areas/A02.md) 从牌组数量/学习按钮打开选项，并开始学习 — 原生手机 Activity、平板侧栏；Dart 路由进入 Reviewer
- [A02-03](areas/A02.md) 选项页显示正常、空队列及祝贺状态 — 原生分别渲染 Empty/Congrats；Dart状态和空队列反馈由牌组屏/学习入口组合
- [A02-04](areas/A02.md) 祝贺页继续自定义学习或返回牌组 — 原生祝贺按钮可直接启动自定义学习；Dart从牌组菜单进入，祝贺页布局未一一对应
