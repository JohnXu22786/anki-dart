# AnkiDroid 迁移对账

基线为 AnkiDroid [2.25.3](https://github.com/ankidroid/Anki-Android/tree/d9bf072f814a0c37d30a694192593b31ff2df875) 与 [anki-dart V12](https://github.com/JohnXu22786/anki-dart/tree/d23f6006)。按 apps/anki/ANKIDROID_SOURCE.sha256 核对了 626 条上游记录和 16 条 Core 记录。Core 对照版本为 e64c6b1。

勾选表示已完成该领域的源码对账。功能状态单独记录。IMPLEMENTED 表示调用链已接通，仍需行为验证。PARTIAL 为已有功能受限，MISSING 为已定位缺失，BLOCKED 为有明确依赖。仅 VERIFIED 和经确认的 EXCLUDED 关闭。每个 ID 的源码位置、用户入口、调用链和验收条件见对应分表。路径可在上游 AnkiDroid/src、应用 apps/anki、根包 lib 和 packages 下按文件名与符号定位。

[待办](REMAINING_GAPS.md) · [平台](PLATFORM_MATRIX.md) · [验证](VERIFICATION.md) · [排除](EXCLUSIONS.md)

## 已对账 3 / 24 个领域，共 47 个行为条目

VERIFIED 0 · IMPLEMENTED 41 · PARTIAL 6 · MISSING 0 · BLOCKED 0 · EXCLUDED 0

- [x] [A01 牌组列表、层级、菜单及管理](areas/A01.md)（14 项）
- [x] [A02 牌组概览、学习入口及自定义学习](areas/A02.md)（15 项）
- [x] [A03 牌组选项、预设及高级配置](areas/A03.md)（18 项）
- [ ] A04 新卡、学习、复习、重新学习调度
- [ ] A05 FSRS、优化、模拟及参数管理
- [ ] A06 筛选牌组及重建、清空行为
- [ ] A07 复习器完整操作及状态恢复
- [ ] A08 手势、快捷键、按钮和控制器
- [ ] A09 白板、录音、音频及 TTS
- [ ] A10 卡片浏览器及全部搜索语法
- [ ] A11 排序、筛选、列配置和批量操作
- [ ] A12 笔记编辑、富文本及剪贴板
- [ ] A13 笔记类型、字段、模板管理
- [ ] A14 模板渲染、过滤器、CSS 和 JavaScript
- [ ] A15 图片遮挡编辑及兼容性
- [ ] A16 统计图表、报表与卡片信息
- [ ] A17 APKG、COLPKG 导入导出
- [ ] A18 CSV、TSV、TXT 导入导出
- [ ] A19 媒体管理、检查与回收站
- [ ] A20 数据库维护、检查、修复及撤销
- [ ] A21 备份、恢复、配置文件及数据迁移
- [ ] A22 全部设置、偏好及隐藏选项
- [ ] A23 本地提醒、生命周期及系统 API
- [ ] A24 异常处理、性能、数据一致性和无障碍

## 行为索引

| ID | 行为 | 状态 |
| --- | --- | --- |
| [A01-01](areas/A01.md) | 打开牌组页后加载牌组树、计数并显示树节点 | IMPLEMENTED |
| [A01-02](areas/A01.md) | 展示父子牌组、层级缩进、展开/折叠 | IMPLEMENTED |
| [A01-03](areas/A01.md) | 展开/折叠状态切换并重新计算可见节点 | IMPLEMENTED |
| [A01-04](areas/A01.md) | 从牌组行直接进入学习 | IMPLEMENTED |
| [A01-05](areas/A01.md) | 牌组上下文菜单提供管理动作并按牌组类型区分选项 | IMPLEMENTED |
| [A01-06](areas/A01.md) | 新建普通牌组及创建子牌组 | IMPLEMENTED |
| [A01-07](areas/A01.md) | 重命名牌组 | IMPLEMENTED |
| [A01-08](areas/A01.md) | 删除牌组，确认影响范围并支持撤销/重做 | IMPLEMENTED |
| [A01-09](areas/A01.md) | 按名称过滤牌组并清除查询 | IMPLEMENTED |
| [A01-10](areas/A01.md) | 牌组描述查看和编辑 | IMPLEMENTED |
| [A01-11](areas/A01.md) | 普通牌组选项打开、编辑并保存 | IMPLEMENTED |
| [A01-12](areas/A01.md) | 过滤牌组管理：重建、清空、编辑条件/选项 | IMPLEMENTED |
| [A01-13](areas/A01.md) | 自定义学习入口、标签/限制/提前复习/遗忘卡/预览新卡等动作 | IMPLEMENTED |
| [A01-14](areas/A01.md) | 浏览或导出指定牌组 | IMPLEMENTED |
| [A02-01](areas/A02.md) | 在牌组概览查看新卡、待复习、学习中数量并进入学习选项 | PARTIAL |
| [A02-02](areas/A02.md) | 从牌组数量/学习按钮打开选项，并开始学习 | PARTIAL |
| [A02-03](areas/A02.md) | 选项页显示正常、空队列及祝贺状态 | PARTIAL |
| [A02-04](areas/A02.md) | 祝贺页继续自定义学习或返回牌组 | PARTIAL |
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
| [A03-16](areas/A03.md) | 筛选牌组查询验证、空查询及错误时禁止/恢复构建 | IMPLEMENTED |
| [A03-17](areas/A03.md) | 保存自定义调度脚本原文 | IMPLEMENTED |
| [A03-18](areas/A03.md) | 未保存修改退出确认 | IMPLEMENTED |
