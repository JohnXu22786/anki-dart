# 平台差异

[迁移对账](FEATURE_MATRIX.md)

按实际后端区分共享 Flutter、原生 Core 与本地 SQLite。源码可达性不保证各端运行结果。

## IMPLEMENTED（14）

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
