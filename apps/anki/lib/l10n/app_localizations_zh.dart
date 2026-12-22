// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get displayImportInvalid => '无效值';

  @override
  String get displayImportDuplicate => '重复设置';

  @override
  String get displayImportKeep => '保留当前设置';

  @override
  String get noteMediaRecovery => '图片已单独保存。若放弃编辑，请先通过媒体检查确认文件未被使用，再决定是否移除。';

  @override
  String get htmlPasteFailed =>
      '无法粘贴 HTML。请允许访问剪贴板或复制 HTML 源码（最多 1 MiB，仅限本地图片）。';

  @override
  String get displayUnknownKeys => '未知设置';

  @override
  String get displaySkippedKeys => '无效、重复或已有设置';

  @override
  String get reviewResetProgress => '重置学习进度';

  @override
  String get controlsBuryNote => '埋藏笔记';

  @override
  String get controlsShowHint => '显示提示';

  @override
  String get controlsAllHints => '显示全部提示';

  @override
  String get controlsPageUp => '向上翻页';

  @override
  String get controlsPageDown => '向下翻页';

  @override
  String get displayHeading => '阅读与显示';

  @override
  String get displayCard => '卡片文字大小';

  @override
  String get displayImage => '图片大小';

  @override
  String get displayButtons => '答案按钮大小';

  @override
  String get displayAwake => '复习时保持屏幕常亮';

  @override
  String get displayAwakeHelp => '仅在复习页面可见时生效。设备或浏览器的节电设置可能限制此功能。';

  @override
  String get displayUnavailable => '此设备无法更改屏幕常亮状态。';

  @override
  String get displayDefault => '恢复为 100%';

  @override
  String get controlsFlip => '翻转当前卡片';

  @override
  String get controlsCapture => '按下按键（A–Z、1–7 或 F5）';

  @override
  String get controlsUnsupported => '不支持此操作。仅可使用列出的命令，脚本命令已禁用。';

  @override
  String get controlsTitle => '复习与预览控制';

  @override
  String get controlsHelp => '自定义快捷键会覆盖正反两面的相同输入。重置可恢复原绑定。复习手势需另行开启。';

  @override
  String get controlsReset => '重置快捷键与工具栏';

  @override
  String get controlsToolbar => '快捷操作';

  @override
  String get controlsMark => '切换标记';

  @override
  String get controlsUndo => '撤销复习';

  @override
  String get controlsRedo => '重做复习';

  @override
  String get controlsBury => '搁置卡片';

  @override
  String get controlsSuspendNote => '暂停笔记';

  @override
  String get controlsSuspend => '暂停卡片';

  @override
  String get controlsLeft => '向左滑动';

  @override
  String get controlsRight => '向右滑动';

  @override
  String get controlsDouble => '双击';

  @override
  String get controlsOriginal => '使用原绑定';

  @override
  String get controlsReplace => '替换正反两面的此快捷键？';

  @override
  String get controlsApply => '替换';

  @override
  String get controlsReplay => '重播第一段音频';

  @override
  String get boardWidth => '笔画宽度';

  @override
  String get boardPosition => '工具栏位置';

  @override
  String get boardLeft => '左侧';

  @override
  String get boardRight => '右侧';

  @override
  String get boardOpen => '白板';

  @override
  String get boardHide => '隐藏白板';

  @override
  String get boardPen => '画笔颜色';

  @override
  String get boardErase => '橡皮擦';

  @override
  String get boardUndo => '撤销绘制';

  @override
  String get boardRedo => '重做绘制';

  @override
  String get boardClear => '清空白板';

  @override
  String get boardStylus => '仅触控笔';

  @override
  String get boardSave => '保存绘图为 PNG';

  @override
  String get boardFailed => '无法保存绘图。';

  @override
  String get boardBlue => '蓝色';

  @override
  String get boardRed => '红色';

  @override
  String get boardGreen => '绿色';

  @override
  String get sharedOpenFailed => '无法打开浏览器。';

  @override
  String get sharedDownloadHelp => '请在浏览器中下载共享牌组，然后在这里选择已保存的 .apkg 文件。';

  @override
  String get maskRectangle => '矩形';

  @override
  String get maskPolygonHelp => '按顺序点击至少三个顶点，然后保存。';

  @override
  String get maskTransform => '变换图片';

  @override
  String get maskClockwise => '顺时针旋转';

  @override
  String get maskHorizontal => '水平翻转';

  @override
  String get maskVertical => '垂直翻转';

  @override
  String get maskTrim => '裁剪到所有遮罩边界';

  @override
  String get maskEdit => '编辑遮挡';

  @override
  String get maskNext => '下一个遮挡';

  @override
  String get maskResize => '调整遮挡大小';

  @override
  String get maskUndo => '撤销';

  @override
  String get maskRedo => '重做';

  @override
  String get maskEllipse => '椭圆';

  @override
  String get maskPolygon => '多边形';

  @override
  String get maskText => '文字';

  @override
  String get maskGroup => '卡片分组';

  @override
  String get maskError => '请选择可读取的图片和支持的遮挡。草稿已保留。';

  @override
  String get templateLocate => '定位模板错误';

  @override
  String get templateRenderFailed => '无法预览，请检查样本笔记及模板支持情况。';

  @override
  String get templateLive => '实时预览';

  @override
  String get templateSyntax => '请检查选中的模板标签及其配对标记。';

  @override
  String get reviewerBack => 'Back';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'Set up Anki';

  @override
  String get tryAgain => 'Try again';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'Collection could not be opened';

  @override
  String get webProfileSecureOriginRequired =>
      'Anki Web needs a secure browser origin (HTTPS or localhost) to safely open browser-local collection data. Browser storage is scoped to the exact scheme, host, and port, so opening this app at a different URL will not move your collection. Keep this origin’s site data intact until you have a migration plan; your collection remains stored in this browser profile.';

  @override
  String get webProfileLocksUnavailable =>
      'This browser does not support the tab locks Anki Web needs to protect browser-local collection data. Use a current browser on the same secure origin. Browser storage is scoped to the exact scheme, host, and port; keep this origin’s site data intact until you have a migration plan. Your collection remains stored in this browser profile.';

  @override
  String get webProfileAlreadyOpen =>
      'This profile is already open in another browser tab. Close that tab before opening this collection here.';

  @override
  String automaticBackupFailed(Object error) {
    return 'Automatic backup failed: $error';
  }

  @override
  String get backupHistoryTitle => 'Backups';

  @override
  String get backupHistorySummary => 'View and create collection backups';

  @override
  String get backupWebSummary => '浏览器本地集合快照';

  @override
  String get portableNotice =>
      '备份包含媒体且未加密。可恢复 .ankibackup（上限 128 MiB）或数据库版本 18 的 .colpkg（上限 64 MiB，单个媒体文件上限 16 MiB）。恢复将替换当前用户的整个集合和媒体。';

  @override
  String get csvPreviewTitle => '导入 CSV';

  @override
  String get csvPreviewDelimiter => '分隔符';

  @override
  String get csvPreviewTab => '制表符';

  @override
  String get csvPreviewComma => '逗号';

  @override
  String get csvPreviewSemicolon => '分号';

  @override
  String get csvPreviewPipe => '竖线';

  @override
  String get csvPreviewColon => '冒号';

  @override
  String get csvPreviewSpace => '空格';

  @override
  String csvPreviewPreviewError(Object error) {
    return '无法使用此分隔符预览：$error';
  }

  @override
  String get csvPreviewDuplicates => '重复笔记';

  @override
  String get csvPreviewUpdate => '更新现有笔记';

  @override
  String get csvPreviewKeep => '保留现有笔记';

  @override
  String get csvPreviewDuplicate => '作为重复笔记导入';

  @override
  String get csvPreviewDeckId => '目标牌组 ID';

  @override
  String get csvPreviewNoteTypeId => '笔记类型 ID';

  @override
  String get csvPreviewFields => '字段列号（从 1 开始，用逗号分隔）';

  @override
  String get csvPreviewUnmapped => '不映射的字段请填 0。';

  @override
  String get csvPreviewSubmit => '导入';

  @override
  String get csvDeckColumn => '牌组（逐行）';

  @override
  String get csvTypeColumn => '笔记类型（逐行）';

  @override
  String csvColumns(String labels) {
    return '列：$labels';
  }

  @override
  String csvDestinationError(int row) {
    return '请检查 CSV 第 $row 行的牌组、笔记类型和字段映射。';
  }

  @override
  String get coreReplaceTitle => '替换集合？';

  @override
  String get coreReplaceWarning =>
      '此操作将替换当前集合。请等待 Anki Core 完成导入。如果导入失败，部分媒体文件可能已经更改。';

  @override
  String get coreReplaceAction => '替换';

  @override
  String get packageUnsupported => '此设备不支持导入 Anki 包。';

  @override
  String get restoreCollectionHint => '如需替换集合，请打开备份历史，选择“从文件恢复”。';

  @override
  String importDeckConflict(int row, String deck) {
    return '第 $row 行的目标牌组是 $deck。请先移除卡片模板中与之冲突的指定牌组设置。';
  }

  @override
  String get packageRecovery => '原集合无法重新打开，当前已关闭。请在浏览器存储恢复可用后重新加载。';

  @override
  String get packageLimitCards => 'APKG 上限为 200,000 张卡片。请减少数量或分批导出。';

  @override
  String get packageLimitNotes => 'APKG 上限为 100,000 条笔记。请减少数量或分批导出。';

  @override
  String get packageLimitDecks => 'APKG 上限为 10,000 个牌组。请减少数量或分批导出。';

  @override
  String get packageLimitTypes => 'APKG 上限为 100 种笔记类型。请减少数量或分批导出。';

  @override
  String get packageLimitTags => 'APKG 上限为 500,000 个标签。请减少数量或分批导出。';

  @override
  String get packageLimitNoteTags => 'APKG 上限为 10,000 个标签（每条笔记）。请减少数量或分批导出。';

  @override
  String get packageLimitFields =>
      'APKG 上限为 整个包合计 200 个字段和 200 个模板。请减少数量或分批导出。';

  @override
  String get packageEntries =>
      '包内最多 2,048 个条目，新版包最多包含 2,044 个媒体文件。请减少媒体数量或使用便携备份。';

  @override
  String get packageCapacity =>
      '请检查浏览器剩余空间。集合和牌组包上限为 64 MiB，包内单个媒体文件上限为 16 MiB，便携备份上限为 128 MiB。';

  @override
  String get packageScheduling => '如需保留调度与复习历史，请恢复完整 COLPKG，或重新导出不含调度的牌组。';

  @override
  String get packageDecks => '请先创建同名普通牌组。同一笔记的卡片必须位于同一牌组。';

  @override
  String get packageTypes => '请先创建字段顺序和模板相同的同名笔记类型。';

  @override
  String get packageInvalid => '请检查备份格式和文件完整性。仅支持数据库版本 18 的集合包。';

  @override
  String get packageConflict => '包内媒体与现有文件重名，请解决冲突后重新导入。';

  @override
  String get packageSize => 'APKG 文件上限为 64 MiB。';

  @override
  String get downloadColpkg => '下载 Anki 集合 (.colpkg)';

  @override
  String get portableDownload => '下载含媒体的备份';

  @override
  String get portableImport => '从文件恢复';

  @override
  String get portableReplace => '确定替换此配置的集合和媒体吗？未保存的更改会丢失。请只使用可信备份。';

  @override
  String get backupWebNotice =>
      '快照保存在当前浏览器中，常规快照不包含媒体。浏览器存储空间有限，请另行下载包含媒体的备份并妥善保管。';

  @override
  String get backupCreateNow => '立即创建备份';

  @override
  String get backupHistoryEmpty => 'No backups found for this profile.';

  @override
  String backupHistoryLoadFailed(Object error) {
    return 'Could not load backups: $error';
  }

  @override
  String get backupCreated => '备份已创建';

  @override
  String get backupSkipped =>
      'No backup was created; the latest backup is still current.';

  @override
  String backupCreateFailed(Object error) {
    return '无法创建备份：$error';
  }

  @override
  String get backupRestoreConfirmTitle => '恢复备份？';

  @override
  String backupRestoreConfirmBody(Object date, Object name) {
    return 'Restore $name from $date? This no-media backup replaces the collection\'s current data.';
  }

  @override
  String get backupRestoreAction => '恢复';

  @override
  String get backupRestoreSuccess => '备份已恢复';

  @override
  String backupRestoreFailed(Object error) {
    return '无法恢复备份：$error';
  }

  @override
  String backupFileSize(Object date, Object size) {
    return '$size · $date';
  }

  @override
  String get collectionDefaultDeck => '系统默认';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => '问答题（附翻转卡片）';

  @override
  String get collectionBasicOptionalReversed => '问答题（可选附翻转卡片）';

  @override
  String get collectionCloze => '填空题';

  @override
  String get collectionFront => '正面';

  @override
  String get collectionBack => 'Back';

  @override
  String get collectionAddReverse => '增加翻转的卡片';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => '背面额外';

  @override
  String get collectionComments => '注释';

  @override
  String get collectionCardOne => '卡片 1';

  @override
  String get collectionCardTwo => '卡片 2';

  @override
  String get collectionImageOcclusion => 'Image Occlusion';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => '图片';

  @override
  String get collectionHeader => '标题';

  @override
  String get collectionToggleMasks => '切换遮罩';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => '设置';

  @override
  String get preferencesLoading => 'Loading preferences';

  @override
  String preferencesLoadFailed(String error) {
    return 'Preferences could not be loaded: $error';
  }

  @override
  String preferencesSaveFailed(String error) {
    return 'Preference could not be saved: $error';
  }

  @override
  String get preferencesGeneral => 'General';

  @override
  String get preferencesTheme => 'Theme';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Light';

  @override
  String get preferencesThemeDark => 'Dark';

  @override
  String get preferencesLanguage => 'Language';

  @override
  String get preferencesLanguageSystem => 'System language';

  @override
  String get preferencesAccessibility => 'Accessibility';

  @override
  String get preferencesBrowser => 'Card Browser';

  @override
  String get preferencesBrowserFontSize => 'Browser font size';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Display media filenames in Browser fields';

  @override
  String get preferencesControls => 'Controls';

  @override
  String get preferencesGestures => 'Enable gestures';

  @override
  String get preferencesGesturesSummary =>
      'Use configured touch gestures to operate the Reviewer.';

  @override
  String get preferencesReviewer => 'Study screen';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Show answer buttons';

  @override
  String get preferencesHideHardAndEasy => 'Hide Hard and Easy buttons';

  @override
  String get preferencesCenterVertically => 'Center card content vertically';

  @override
  String get preferencesAnswerButtonPosition => 'Answer button position';

  @override
  String get preferencesPositionTop => 'Top';

  @override
  String get preferencesPositionBottom => 'Bottom';

  @override
  String get preferencesPositionHidden => 'Hidden';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'Nine-point touch gestures';

  @override
  String get preferencesCornerGesturesSummary =>
      'Enable tap gestures in the corners and center of the card.';

  @override
  String get preferencesSwipeSensitivity => 'Swipe sensitivity';

  @override
  String get preferencesDoubleTapTimeout => 'Double tap time interval';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => '账户';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Add profile';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => '添加';

  @override
  String get deckPickerAdd => 'Add';

  @override
  String get save => 'Save';

  @override
  String get cardTemplateEditorTitle => 'Card types';

  @override
  String get cardTemplate => '内容模板';

  @override
  String get cardTemplateFrontTab => 'Question';

  @override
  String get cardTemplateBackTab => 'Answer';

  @override
  String get cardTemplateStylingTab => '样式';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Insert field';

  @override
  String get cardTemplateRestoreStock => 'Restore stock templates';

  @override
  String get cardTemplateRestoreStockConfirm =>
      'Restore the original stock templates?';

  @override
  String get previewMediaUnavailable => '部分媒体无法在此处播放。';

  @override
  String get reviewScriptUnavailable => '复习时不会运行卡片脚本。';

  @override
  String get previewScriptWarning => '此预览会执行 JavaScript，可能加载外部内容。请仅打开可信内容。';

  @override
  String get previewAllowScript => '运行本次预览';

  @override
  String get templateOverrides => '牌组和浏览器格式';

  @override
  String get templateTarget => '新卡片目标牌组';

  @override
  String get templateBrowserHelp => '以下格式仅用于浏览器。留空则使用常规模板。';

  @override
  String get cardTemplateQuestion => '正面内容模版';

  @override
  String get cardTemplateAnswer => '背面内容模版';

  @override
  String get cardTemplateCss => '样式';

  @override
  String get cardTemplateSaved => '更改已保存';

  @override
  String get cardTemplateDiscardTitle => '放弃更改？';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => '放弃';

  @override
  String get editCardTemplates => 'Edit cards';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Cancel';

  @override
  String get deckPickerCancel => '取消';

  @override
  String get rename => 'Rename';

  @override
  String get cardTemplateNameEmpty => 'Enter a name.';

  @override
  String get cardTemplateNameExists =>
      'A card template with this name already exists.';

  @override
  String get cardTemplateNameSame => 'Enter a different name.';

  @override
  String editProfile(String name) {
    return 'Edit profile $name';
  }

  @override
  String get profileOperationFailed => 'Profile could not be saved';

  @override
  String get profileSwitchFailed => 'Profile could not be switched';

  @override
  String get profileSwitchBlocked =>
      'Profile switching is unavailable while Anki is busy';

  @override
  String profileLoadedReminderRestoreFailed(String error) {
    return 'Profile loaded, but reminder notifications could not be restored: $error';
  }

  @override
  String profileChangedReminderReconcileFailed(String error) {
    return 'Profile changed, but reminder notifications could not be reconciled: $error';
  }

  @override
  String collectionOpenReminderReconcileFailed(
    String collectionError,
    String error,
  ) {
    return '$collectionError Reminder notifications could not be reconciled: $error';
  }

  @override
  String get reminderStorageNotConfigured =>
      'Reminder storage is not configured.';

  @override
  String get reminderDestinationInvalid =>
      'The saved reminder destination is invalid.';

  @override
  String get invalidReminderNotification => 'Invalid reminder notification.';

  @override
  String get reminderProfileUnavailable =>
      'The reminder profile is no longer available.';

  @override
  String reminderTapReadFailed(String error) {
    return 'Could not read reminder notification: $error';
  }

  @override
  String reminderProfileOpenFailed(String error) {
    return 'Could not open reminder profile: $error';
  }

  @override
  String reminderProfileOpenedRestoreFailed(String error) {
    return 'Profile opened, but reminder notifications could not be restored: $error';
  }

  @override
  String get close => 'Close';

  @override
  String get bridgeHint => '同源快照服务会整体替换集合和媒体，无法合并更改。每个资料库请使用独立服务。';

  @override
  String get bridgeUpload => '上传快照';

  @override
  String get bridgeDownload => '下载快照';

  @override
  String get bridgeToken => '快照服务访问令牌';

  @override
  String get bridgeOverwrite => '将本地集合及媒体发送到快照服务，替换其当前快照？';

  @override
  String get bridgeReplace => '先在本地备份此资料库，再用下载的快照替换集合和媒体？';

  @override
  String get bridgeDone => '快照传输完成。';

  @override
  String get bridgeFailed => '无法确认传输结果，请检查令牌、存储空间及服务器版本后重试。';

  @override
  String get privateSyncSaved => '已保存登录信息。点击同步连接服务器，或先移除账号再更换服务器。';

  @override
  String get privateSyncTitle => '自托管同步';

  @override
  String get privateSyncHint =>
      '请填写可信的自托管服务器，切勿输入 AnkiWeb 的账号密码。完整传输前会先备份本地数据。';

  @override
  String get privateSyncServer => '服务器地址';

  @override
  String get privateSyncBackupFailed => '备份失败，未开始传输。';

  @override
  String get deckPickerTitle => '牌组';

  @override
  String get deckPickerSyncAccount => 'Sync account';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable => '默认离线。同步需要自托管服务器，不支持 AnkiWeb 账号。';

  @override
  String get openDecks => '牌组';

  @override
  String get searchDecks => 'Search decks';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => '关闭';

  @override
  String get refreshDecks => 'Refresh decks';

  @override
  String editReminderAtTime(String time) {
    return 'Edit reminder at $time';
  }

  @override
  String deleteReminderAtTime(String time) {
    return 'Delete reminder at $time';
  }

  @override
  String enableReminderAtTime(String time) {
    return 'Enable reminder at $time';
  }

  @override
  String get reviewRemindersTitle => 'Review reminders';

  @override
  String get reminderTimePickerHelp => 'Choose reminder time';

  @override
  String get addReminder => 'Add reminder';

  @override
  String get editReminder => 'Edit reminder';

  @override
  String get minimumDueCards => 'Minimum due cards';

  @override
  String get reminderThresholdHelp => '0 reminds regardless of due card count';

  @override
  String get reminderThresholdInvalid =>
      'Enter a whole number of zero or more.';

  @override
  String get retryNotificationPermission => 'Try notification permission again';

  @override
  String get reviewRemindersLoadFailed => 'Could not load reminders.';

  @override
  String get allDecksScope => 'All decks';

  @override
  String deckReminderScope(String deckId, int dueCount) {
    return 'Deck $deckId · $dueCount due cards';
  }

  @override
  String get addDeckReminder => 'Add deck reminder';

  @override
  String get addAllDecksReminder => 'Add all-decks reminder';

  @override
  String get reminderSavedScheduled => '提醒已保存。投递方式取决于此处显示的通知设置。';

  @override
  String get reminderSavedPermissionDenied =>
      'Reminder saved, but Android notification or exact-alarm access is off. Enable both in system settings, then retry.';

  @override
  String reminderSavedUnsupported(String availability) {
    return 'Reminder saved. $availability';
  }

  @override
  String get reminderSavedDisabled => 'Reminder saved and disabled.';

  @override
  String reminderSchedulingFailed(String error) {
    return 'Reminder saved, but scheduling failed: $error';
  }

  @override
  String reminderPersistenceFailed(String error) {
    return 'Reminder may not have been saved: $error';
  }

  @override
  String reminderSaveFailed(String error) {
    return 'Could not save reminder: $error';
  }

  @override
  String get reminderDeleted => 'Reminder deleted.';

  @override
  String reminderDeleteSchedulingFailed(String error) {
    return 'Reminder was retained because cancellation failed. Retry the delete: $error';
  }

  @override
  String reminderDeletePersistenceFailed(String error) {
    return 'Reminder could not be deleted: $error';
  }

  @override
  String get reminderTogglePermissionDenied =>
      'Reminder saved, but notification permission was denied.';

  @override
  String reminderUpdateFailed(String error) {
    return 'Could not update reminder: $error';
  }

  @override
  String get reminderPermissionGranted =>
      'Notification permission granted. Enable or save a reminder to schedule it.';

  @override
  String get reminderPermissionDenied =>
      'Permission is still denied. Enable notifications in system settings.';

  @override
  String reminderPermissionUnsupported(String availability) {
    return '$availability';
  }

  @override
  String get reviewReminderNotificationTitle => 'Review time';

  @override
  String get reviewReminderNotificationBody =>
      'Open Anki to review your cards.';

  @override
  String get reviewReminderChannelName => 'Review reminders';

  @override
  String get reviewReminderChannelDescription =>
      'Daily reminders to review cards.';

  @override
  String get reviewReminderAvailable =>
      'Android reminders check due cards and review history when they fire.';

  @override
  String get reviewReminderWebUnavailable => '请保持网页打开并允许浏览器通知。返回网页时会检查提醒。';

  @override
  String get reviewReminderLinuxUnavailable => '应用打开和恢复时检查提醒。请允许系统通知。';

  @override
  String get studyHistory => '预计可能清理的自动备份。手动和旧版备份受保护，实际结果取决于下次备份日期。';

  @override
  String get studyDelete => '删除列出的自动快照';

  @override
  String get studyDeleteWarning => '仅永久删除列表中的自动快照。删除前将再次检查最新自动快照。';

  @override
  String get studySettings => '学习与备份设置';

  @override
  String get studyRollover => '新一天开始时间（当地小时，0–23）';

  @override
  String get studyAhead => '提前学习（秒）';

  @override
  String get studyLimit => '学习时限（秒，0 为关闭）';

  @override
  String get studyInterval => '最短备份间隔（分钟）';

  @override
  String get studyDaily => '保留的每日备份数';

  @override
  String get studyWeekly => '保留的每周备份数';

  @override
  String get studyMonthly => '保留的每月备份数';

  @override
  String get studyWebHours => '自动快照间隔（小时，0 为关闭）';

  @override
  String get studyWebDays => '待检查快照的保存天数';

  @override
  String get studyWebHelp => '浏览器在打开集合时按间隔创建快照。保留预览排除手动备份，并保护最新自动快照。不会自动删除。';

  @override
  String get studyPrune => '允许自动清理此配置的备份';

  @override
  String get studyCoreHelp =>
      '只有在开启清理期间生成的自动备份才可能被删除。开启后，Core 会在后续备份时应用保留规则。关闭后，备份将持续占用磁盘空间。';

  @override
  String get studyPreview => '预览备份保留策略';

  @override
  String get studyConfirm => '确认更改';

  @override
  String get studyEmpty => '没有符合条件的自动快照。';

  @override
  String get studyClock => '跨日时间遵循集合调度设置。学习时限从下次复习开始生效。';

  @override
  String get reviewReminderWindowsUnavailable => '应用打开和恢复时检查提醒。请允许系统通知。';

  @override
  String get reviewReminderUnavailable =>
      'Scheduled reminders are unavailable on this target.';

  @override
  String get reviewReminderUnsupportedThreshold =>
      'Reminders are saved, but alerts stay off because this app cannot evaluate due cards and review history in the background. Re-enable alerts once background collection evaluation is supported.';

  @override
  String get reviewReminderNotificationUnavailable =>
      'Notification scheduling is unavailable on this target. Reminders are saved but will not alert.';

  @override
  String get reviewReminderSchedulingUnavailable =>
      'Scheduled notifications are unavailable.';

  @override
  String retryNotificationPermissionFailed(String error) {
    return 'Could not request notification permission. Retry: $error';
  }

  @override
  String get checkDatabase => '检查数据库';

  @override
  String get databaseCheckConfirmation =>
      'Anki will check the collection database and repair problems it finds. This may take a long time.';

  @override
  String get databaseCheckCapacityReference =>
      'approximately 150 MB when the database size cannot be read';

  @override
  String databaseCheckCapacityBytes(String count) {
    return '$count bytes';
  }

  @override
  String databaseCheckCapacityInsufficient(
    String requiredSpace,
    String availableBytes,
  ) {
    return 'The database check may need $requiredSpace. Only $availableBytes bytes are available on this volume.';
  }

  @override
  String databaseCheckCapacityUnknown(String requiredSpace) {
    return 'The available space on the database volume could not be verified. The database check may need $requiredSpace.';
  }

  @override
  String get databaseCheckCapacityContinue => 'Continue anyway';

  @override
  String get databaseCheckProgressTitle => '检查数据库';

  @override
  String get databaseCheckStageIntegrity => '正在检查集合…';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => '正在检查卡片…';

  @override
  String get databaseCheckStageNotes => '正在检查笔记…';

  @override
  String get databaseCheckStageHistory => '正在检查历史…';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => '已优化重建数据库。';

  @override
  String get databaseCheckCorrupt => '集合文件已损坏。请从自动备份中恢复。';

  @override
  String databaseCheckFailed(Object error) {
    return 'Database check failed: $error';
  }

  @override
  String databaseCheckNotetypesRecovered(Object count) {
    return 'Recovered $count missing note type(s)';
  }

  @override
  String databaseCheckNewCardsFixed(Object count) {
    return 'Corrected due positions for $count new card(s)';
  }

  @override
  String databaseCheckCardPropertiesFixed(int count) {
    return '已修复 $count 条无效的卡片属性。';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    return '已为 $count 张卡片添加最后复习时间。';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    return '已删除 $count 张缺失笔记的卡片。';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    return '已修复 $count 个缺失的牌组。';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已修复 $count 条字段数量有误的笔记。',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteTagsFixed(int count) {
    return 'Normalized tags on $count note(s)';
  }

  @override
  String databaseCheckFutureNoteModificationTimesFixed(String count) {
    String _temp0 = intl.Intl.selectLogic(count, {
      '1': 'Corrected future modification times for one note',
      'other': 'Corrected future modification times for $count notes',
    });
    return '$_temp0';
  }

  @override
  String databaseCheckDuplicateCardsRemoved(int count) {
    return '已删除 $count 张内容模板重复的卡片。';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    return '已删除 $count 张缺失内容模板的卡片。';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    return '已修复 $count 张属性无效的复习卡片。';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已修复 $count 条有无效 UTF-8 字符的笔记。',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已修复 $count 个时间戳为未来的对象。',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => '统计数据';

  @override
  String get statisticsDecks => '牌组';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired => '请使用「检查数据库」功能，然后重试。';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Study';

  @override
  String studyDeck(String name) {
    return 'Study $name';
  }

  @override
  String databaseCheckMissingCardsRegenerated(int count) {
    return 'Regenerated $count missing card(s)';
  }

  @override
  String deckCounts(int newCount, int learningCount, int reviewCount) {
    return '$newCount new • $learningCount learning • $reviewCount due';
  }

  @override
  String get newCards => 'New';

  @override
  String get learningCards => '学习中';

  @override
  String get reviewCards => 'Due';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Add shared deck';

  @override
  String get createDeck => '创建牌组';

  @override
  String get createFilteredDeck => 'Create filtered deck';

  @override
  String get create => 'Create';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => '新名称：';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => '最早查看的优先';

  @override
  String get filteredDeckOrderRandom => '乱序';

  @override
  String get filteredDeckOrderIntervalsAscending => '间隔由小到大';

  @override
  String get filteredDeckOrderIntervalsDescending => '间隔由大到小';

  @override
  String get filteredDeckOrderLapses => '遗忘次数由大到小';

  @override
  String get filteredDeckOrderAdded => '按添加顺序';

  @override
  String get filteredDeckOrderDue => 'Due';

  @override
  String get filteredDeckOrderReverseAdded => '最后添加的优先';

  @override
  String get filteredDeckOrderRetrievabilityAscending => '按记忆可保留性升序';

  @override
  String get filteredDeckOrderRetrievabilityDescending => '按记忆可保留降序';

  @override
  String get filteredDeckOrderRelativeOverdueness => '按相对超期程度';

  @override
  String get filter => '筛选';

  @override
  String get search => '搜索';

  @override
  String get limitTo => '上限';

  @override
  String get cardsSelectedBy => '张卡片，选择方式';

  @override
  String get orderAdded => '按添加顺序';

  @override
  String get orderDue => '按到期顺序';

  @override
  String get orderRandom => '乱序';

  @override
  String get enableSecondFilter => '启用第 2 筛选器';

  @override
  String get secondSearch => '第 2 筛选器';

  @override
  String get secondLimit => '上限';

  @override
  String get options => 'Options';

  @override
  String get rescheduleCards => '基于此牌组的回答情况，对卡片重新排程。';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => '创建/更新此牌组，即使其为空。';

  @override
  String get build => '创建筛选牌组';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => '添加笔记';

  @override
  String get browseCards => 'Browse cards';

  @override
  String get rebuildFilteredDeck => '重建';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => '重命名牌组';

  @override
  String get createSubdeck => 'Create subdeck';

  @override
  String get deckOptions => '牌组选项';

  @override
  String get deckOptionsNewLimit => '每日新卡片的上限（张/天）';

  @override
  String get deckOptionsReviewLimit => '每日复习的上限（次/天）';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => '每日新卡片的上限（张/天）';

  @override
  String get deckOptionsReviewDeckLimit => '每日复习的上限（次/天）';

  @override
  String get deckOptionsNewTodayLimit => '每日新卡片的上限（张/天）';

  @override
  String get deckOptionsReviewTodayLimit => '每日复习的上限（次/天）';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit => '新卡片不受复习上限影响';

  @override
  String get deckOptionsApplyAllParentLimits => '使用顶层牌组的上限';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => '期望的记忆保留率';

  @override
  String get deckOptionsIgnoreBeforeDate => '忽略该日期前的复习记录';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      '设置后，优化 FSRS 参数将会忽略所给日期前复习过的卡片。\n此选项可以用于您导入了他人的排程数据，或改变了使用各回答按钮方式的情况。';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange => '更改时将卡片重新排程';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      '根据您设置的期望记忆保留率，这可能会导致大量卡片到期。因此首次从 SM-2 切换时不推荐开启该选项。\n\n请节制地使用该选项，因为启用该选项会为每一张卡片添加一条复习记录，并增加您集合的的大小。';

  @override
  String get deckOptionsLearningStepsTitle => '初学间隔';

  @override
  String get deckOptionsLearningStepsDescription =>
      '间隔之间请用空格分隔。\n第一个间隔为学习新卡时，选择「重来」后卡片再次展示的间隔时间（默认 1 分钟）。\n第二个间隔为学习新卡时，选择「良好」后进入下一阶段的间隔时间（默认 10 分钟）。\n通过所有阶段都后，卡片将转为复习卡片择日展示。间隔时间通常应设为分钟（如 5m）或天（如 2d），但亦可设为小时（如 1h）或秒（如 30s）。';

  @override
  String get deckOptionsLearningStepsRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      '毕业卡片再现间隔不应少于最后一个学习阶段的时长。';

  @override
  String get deckOptionsGraduatingIntervalGood => '「毕业」卡片再现间隔';

  @override
  String get deckOptionsGraduatingIntervalEasy => '「简单」卡片再现间隔';

  @override
  String get deckOptionsGraduatingIntervalRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsBurySiblingsTitle => '搁置';

  @override
  String get deckOptionsBurySiblingsDescription =>
      '关联卡片是指来自同一笔记的其他卡片（如正面/反面卡片、同一填空题笔记中的其他填空卡片）。\n此选项停用后，来自同一笔记的多张卡片可能会在同一日出现。\n此选项启用后，同一日内的关联卡片将被自动搁置。此选项还允许您选择回答后所搁置关联卡片的类型。\n当使用 V3 排程计划时，跨日学习卡片也可搁置。跨日学习卡片是指当前学习阶段为一天或多天的卡片。';

  @override
  String get deckOptionsBurySiblingsRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsBuryNew => '搁置新的关联卡片到次日';

  @override
  String get deckOptionsBuryNewDescription => '搁置相关新卡片到隔日';

  @override
  String get deckOptionsBuryReviews => '搁置待复习的关联卡片到次日';

  @override
  String get deckOptionsBuryReviewsDescription => '搁置相关复习到隔日';

  @override
  String get deckOptionsBuryInterdayLearning => '搁置跨日学习中的关联卡片到次日';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      '同一笔记中其他学习间隔大于 1 天的「学习中」卡片是否推迟到第二天。';

  @override
  String get deckOptionsAudioTitle => '音频';

  @override
  String get deckOptionsAudioRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsDisableAutoplay => '不自动播放音频';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      '启用后，音频将不会自动播放。\n可通过点击音频播放按钮或使用重播动作来手动播放音频。';

  @override
  String get deckOptionsSkipQuestionWhenReplaying => '重播答案时跳过问题';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      '如查看答案时进行了重播操作，是否需包含问题的音频。';

  @override
  String get deckOptionsTimerTitle => '计时器';

  @override
  String get deckOptionsTimerRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsMaximumAnswerSeconds => '回答时间记录上限（秒）';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      '单次复习可记录的最大秒数。\n若回答时间超此限制（如离开屏幕前），\n卡片的回答时长将记录为此项设置的时长。';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning => '当保持问题均简短时，排程可更有效率。';

  @override
  String get deckOptionsShowAnswerTimer => '显示屏幕计时器';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      '在学习界面上显示一个计时器，\n记录学习每张卡片所用的时间。';

  @override
  String get deckOptionsStopTimerOnAnswer => '显示答案后停止屏幕计时器';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      '显示答案后是否停止屏幕计时器。不会影响统计数据。';

  @override
  String get deckOptionsGoodIntervalAboveEasy => '「简单」卡片再现间隔不应少于毕业卡片再现间隔。';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'FSRS 启用时，不推荐设置超过一天的学习阶段间隔。';

  @override
  String get deckOptionsLapsesTitle => '遗忘次数';

  @override
  String get deckOptionsRelearningSteps => '重学间隔';

  @override
  String get deckOptionsMinimumLapseInterval => '最小间隔';

  @override
  String get deckOptionsLeechThreshold => '记忆难点（leech）阈值';

  @override
  String get deckOptionsLeechAction => '记忆难点（leech）处理';

  @override
  String get deckOptionsLeechSuspendCard => '暂停卡片';

  @override
  String get deckOptionsLeechTagOnly => '仅加标签';

  @override
  String get deckOptionsLapseSettingsRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'FSRS 启用时，不推荐设置超过一天的学习阶段间隔。';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      '最小遗忘间隔不应少于最后一个重学阶段的时长。';

  @override
  String get deckOptionsNewCardOrderTitle => '插入位置';

  @override
  String get deckOptionsNewCardOrderDue => '顺序插入（旧卡片在前）';

  @override
  String get deckOptionsNewCardOrderRandom => '随机插入';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      '使用 v3 排程算法时，建议设为「顺序插入」，并改用「展示顺序」>「新卡片抽取顺序」选项。';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => '轻松日';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => '周一';

  @override
  String get deckOptionsEasyDayTuesday => '周二';

  @override
  String get deckOptionsEasyDayWednesday => '周三';

  @override
  String get deckOptionsEasyDayThursday => '周四';

  @override
  String get deckOptionsEasyDayFriday => '周五';

  @override
  String get deckOptionsEasyDaySaturday => '周六';

  @override
  String get incomingTitle => '打开分享的内容？';

  @override
  String get incomingPaste => '粘贴表格';

  @override
  String get incomingText => '粘贴以制表符分隔的字段，每行一条笔记。';

  @override
  String get incomingHint => '将单个牌组或表格拖到此处，也可通过“导入”选择文件。';

  @override
  String get incomingInvalid => '请选择一个 APKG、COLPKG、CSV、TSV 或 TXT 文件，或粘贴表格。';

  @override
  String get deckOptionsEasyDaySunday => '周日';

  @override
  String get deckOptionsEasyDayMinimum => '最少';

  @override
  String get deckOptionsEasyDayReduced => '减少';

  @override
  String get deckOptionsEasyDayNormal => '正常';

  @override
  String get deckOptionsEasyDaysNoNormalWarning => '至少一天应设置为「正常」。';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      '需在 FSRS 设置中启用「更改时将卡片重新排程」才会将已经复习过的卡片重新排程。';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => '预设配置';

  @override
  String get deckOptionsFsrsThisDeckTab => '当前牌组';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => '优化所有预设';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => '优化所有预设';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => '优化 FSRS 参数';

  @override
  String get deckOptionsFsrsOptimizationCancelled =>
      'FSRS optimization cancelled.';

  @override
  String get deckOptionsFsrsOptimizationCancelling =>
      'Cancelling FSRS optimization…';

  @override
  String get deckOptionsFsrsOptimizationProgressLabel =>
      'FSRS optimization progress';

  @override
  String deckOptionsFsrsProgressReviews(String percent, int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews 次复习的 $percent%',
    );
    return '$_temp0';
  }

  @override
  String deckOptionsFsrsCheckingImprovement(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews reviews',
      one: '$reviews review',
    );
    return 'Checking for improvement · $_temp0';
  }

  @override
  String deckOptionsFsrsPresetProgress(int current, int total) {
    return '正在优化预设 $current/$total…';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews 次复习',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => '优化 FSRS 参数';

  @override
  String get deckOptionsFsrsParameters => 'FSRS 参数';

  @override
  String get deckOptionsFsrsParametersHint =>
      'Comma-separated values (0, 17, 19, or 21 values)';

  @override
  String get deckOptionsFsrsUnlockParameters =>
      'Unlock manual editing (activate 3 times quickly)';

  @override
  String get deckOptionsFsrsManualEditWarning =>
      'Manual FSRS parameter editing is unlocked. Changing these values can affect scheduling. Save applies them to this preset; closing the form locks editing again.';

  @override
  String get deckOptionsFsrsRelockParameters => 'Relock manual editing';

  @override
  String get deckOptionsFsrsInvalidLength =>
      'Enter 0, 17, 19, or 21 comma-separated FSRS parameters.';

  @override
  String get deckOptionsFsrsInvalidValues => '提供的 FSRS 参数无效。可以将它们留空以使用默认参数。';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck => '优化时检查健康状况';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Retry';

  @override
  String get deckOptionsFsrsComputeCancelled =>
      'FSRS parameter computation cancelled.';

  @override
  String get deckOptionsFsrsComputeCancelling =>
      'Cancelling FSRS parameter computation…';

  @override
  String get deckOptionsFsrsComputeProgressLabel =>
      'FSRS parameter computation progress';

  @override
  String get deckOptionsFsrsParamsOptimal => '当前 FSRS 参数已为最佳。';

  @override
  String get deckOptionsFsrsNoReviews =>
      '未找到复习记录。确保此预设已分配给您想要优化的所有牌组（包括子牌组），然后重试。';

  @override
  String get deckOptionsFsrsGoodFit => '健康检查：\nFSRS 已良好适配您的记忆。';

  @override
  String get deckOptionsFsrsBadFit =>
      '健康检查：\nFSRS 难以预测您的记忆规律。建议：\n\n- 暂停或重制您反复遗忘的卡片\n- 保持评分按钮使用一致性（「困难」表示通过而非失败）\n- 先理解后记忆\n\n遵循建议后，通常数月内会有改善。';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => '评估';

  @override
  String get deckOptionsFsrsLegacyCancel => '取消';

  @override
  String get deckOptionsFsrsLegacyCancelling =>
      'Cancelling legacy FSRS evaluation…';

  @override
  String get deckOptionsFsrsLegacyCancelled =>
      'Legacy FSRS evaluation cancelled.';

  @override
  String get deckOptionsFsrsLegacyProgressLabel =>
      'Legacy FSRS evaluation progress';

  @override
  String get deckOptionsFsrsLegacyNoReviews =>
      '未找到复习记录。确保此预设已分配给您想要优化的所有牌组（包括子牌组），然后重试。';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData => '复习历史记录过少，无法执行该操作。';

  @override
  String get deckOptionsFsrsLegacyFailed =>
      'Could not evaluate legacy FSRS parameters.';

  @override
  String deckOptionsFsrsLegacyResult(String logLoss, String rmse) {
    return 'Log loss: $logLoss, RMSE (bins): $rmse%. Smaller is better.';
  }

  @override
  String get deckOptionsSavedButFsrsReloadFailed =>
      'Deck options were saved, but FSRS parameters could not be reloaded.';

  @override
  String get deckOptionsInvalid =>
      'Enter whole numbers between 0 and 9999 and non-negative seconds.';

  @override
  String get deckQuestionAction => '问题面操作';

  @override
  String get deckAnswerAction => '答案面操作';

  @override
  String get deckSecondsToShowQuestion => '自动显示答案前等待秒数';

  @override
  String get deckSecondsToShowAnswer => '显示答案后自动操作前等待秒数';

  @override
  String get deckWaitForAudio => '等待音频播放完毕';

  @override
  String get deckAutoAdvanceShowAnswer => 'Show answer';

  @override
  String get deckAutoAdvanceShowReminder => '显示提醒';

  @override
  String get deckAutoAdvanceBuryCard => '搁置卡片';

  @override
  String get deckAutoAdvanceAnswerAgain => '回答「忘记」';

  @override
  String get deckAutoAdvanceAnswerGood => '回答「良好」';

  @override
  String get deckAutoAdvanceAnswerHard => '回答「困难」';

  @override
  String get deckOptionsDiscardTitle => '放弃更改？';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Discard';

  @override
  String get customStudy => '自定义学习';

  @override
  String get exportDeck => 'Export deck';

  @override
  String get exportDialogTitle => 'Export deck';

  @override
  String get exportFormat => '导出格式';

  @override
  String get exportScope => '牌组';

  @override
  String get allDecks => '所有牌组';

  @override
  String get exportCollection => 'Anki 集合文件';

  @override
  String get exportApkg => 'Anki 牌组包';

  @override
  String get exportNotes => '纯文本格式的笔记';

  @override
  String get exportCards => '纯文本格式的卡片';

  @override
  String get export => '导出';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => '导入';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => '正在导入文件…';

  @override
  String importComplete(String summary) {
    return '导入完成：$summary';
  }

  @override
  String get collectionImportCommittedUnavailable => '导入已完成，但未能重新打开资料库。无需再次导入。';

  @override
  String get collectionImportReopen => '重新打开资料库';

  @override
  String get collectionImportReopenFailed => '仍无法打开已导入的资料库。可以再次打开，无需重新导入。';

  @override
  String get importFailed => '导入失败，请检查文件后重试。';

  @override
  String get importRetry => 'Choose file again';

  @override
  String get exportReadyTitle => 'Export ready';

  @override
  String get exportSave => 'Save';

  @override
  String get exportShare => 'Share';

  @override
  String get exportDeliveryFailed => 'Could not deliver the export. Try again.';

  @override
  String get exportTooLarge =>
      'This export is too large to keep ready. Try a smaller deck.';

  @override
  String get exportPendingStoreFull =>
      'Too many exports are waiting. Finish or close a pending export and try again.';

  @override
  String get exportShareTooLarge =>
      'This export is too large to share from Linux. Use Save instead.';

  @override
  String get exportBinaryShareUnsupported =>
      'File sharing is unavailable on Linux for this export. Use Save instead.';

  @override
  String get includeScheduling => '包含学习进度信息';

  @override
  String get includeDeckConfigs => '包含牌组预设配置';

  @override
  String get includeMedia => '包含媒体文件';

  @override
  String get includeLegacy => '支持较旧的 Anki 版本（较慢/导出文件较大）';

  @override
  String get includeHtml => '包括 HTML 和引用的媒体';

  @override
  String get includeTags => '包含标签';

  @override
  String get includeDeckName => '包含牌组名称';

  @override
  String get includeNotetypeName => '包含模板名称';

  @override
  String get includeGuid => '包含唯一标识符';

  @override
  String get unbury => '取消搁置/取消暂停';

  @override
  String get createShortcut => 'Create shortcut';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Your home screen does not allow AnkiDroid to add shortcuts';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Error adding shortcut: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Edit deck description';

  @override
  String get deckDescriptionLabel => 'Description';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Deck description saved';

  @override
  String get deckDescriptionDiscardTitle => '放弃更改？';

  @override
  String get deckDescriptionDiscardMessage => '放弃更改？';

  @override
  String get deckDescriptionDiscard => 'Discard';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => '删除牌组';

  @override
  String expandDeck(String name) {
    return 'Expand $name';
  }

  @override
  String collapseDeck(String name) {
    return 'Collapse $name';
  }

  @override
  String get cardBrowserTitle => 'Browse';

  @override
  String get browserSearchHint => 'Search cards';

  @override
  String get browserManageColumns => 'Manage columns';

  @override
  String get browserColumnOptions => 'Column options';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Remove column';

  @override
  String get browserMoveColumnUp => 'Move up';

  @override
  String get browserMoveColumnDown => 'Move down';

  @override
  String get browserAdvancedFieldSearch => 'Advanced field search';

  @override
  String get browserAdvancedSearchType => 'Search type';

  @override
  String get browserAdvancedSearchField => 'Field';

  @override
  String get browserAdvancedSearchText => 'Text';

  @override
  String get browserAdvancedSearchInsert => 'Insert';

  @override
  String get browserAdvancedSearchNamedField => 'Search a named field';

  @override
  String get browserAdvancedSearchExactField =>
      'Search a named field (exact text match)';

  @override
  String get browserAdvancedSearchEmptyField => 'Notes with an empty field';

  @override
  String get browserAdvancedSearchNonEmptyField =>
      'Notes with a non-empty field';

  @override
  String get browserAdvancedSearchEitherEmptyField =>
      'Notes with a field (empty or non-empty)';

  @override
  String get browserApply => 'Apply';

  @override
  String get browserHistoryAllCards => 'All cards';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'Show more';

  @override
  String get browserHistoryShowLess => 'Show less';

  @override
  String get browserHistoryClear => 'Clear history';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => '全部集合';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => '牌组';

  @override
  String get browserFilterNoteTypes => '笔记模板';

  @override
  String get browserFilterTags => 'Tags';

  @override
  String get browserFilterFlags => 'Flags';

  @override
  String get browserFilterCardStates => '卡片状态';

  @override
  String get browserFilterFlagNone => '无旗标';

  @override
  String get browserFilterFlagRed => '红色';

  @override
  String get browserFilterFlagOrange => '橙色';

  @override
  String get browserFilterFlagGreen => '绿色';

  @override
  String get browserFilterFlagBlue => '蓝色';

  @override
  String get browserFilterFlagPink => '粉色';

  @override
  String get browserFilterFlagTurquoise => '青色';

  @override
  String get browserFilterFlagPurple => '紫色';

  @override
  String get browserFilterCardStateNew => 'New';

  @override
  String get browserFilterCardStateLearning => '学习中';

  @override
  String get browserFilterCardStateReview => '复习中';

  @override
  String get browserFilterCardStateBuried => '已搁置';

  @override
  String get browserFilterCardStateSuspended => '已暂停';

  @override
  String get browserSaveSearch => 'Save search';

  @override
  String get browserSavedSearches => 'Saved searches';

  @override
  String get browserSavedSearchName => 'Search name';

  @override
  String get browserSavedSearchDuplicate =>
      'A saved search already has that name';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Question';

  @override
  String get browserColumnAnswer => 'Answer';

  @override
  String get browserColumnSortField => '排序字段';

  @override
  String get browserColumnDeck => '牌组';

  @override
  String get browserColumnTags => 'Tags';

  @override
  String get browserColumnCards => 'Cards';

  @override
  String get browserColumnCardType => '卡片模板';

  @override
  String get browserColumnNoteType => '笔记模板';

  @override
  String get browserColumnDue => 'Due';

  @override
  String get browserColumnEase => '简易度';

  @override
  String get browserColumnAverageEase => '平均简易度';

  @override
  String get browserColumnCardModified => '卡片修改日期';

  @override
  String get browserColumnCreated => '添加日期';

  @override
  String get browserColumnNoteModified => '笔记修改日期';

  @override
  String get browserColumnInterval => '间隔';

  @override
  String get browserColumnAverageInterval => '平均间隔';

  @override
  String get browserColumnLapses => '遗忘';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => '难度';

  @override
  String get browserColumnFsrsRetrievability => '记忆可提取性';

  @override
  String get browserColumnFsrsStability => '记忆稳定期';

  @override
  String get browserColumnOriginalPosition => '所在位置';

  @override
  String get browserDueFiltered => '已筛选';

  @override
  String get browserNew => 'New';

  @override
  String browserDueNew(int count) {
    return '新卡片 #$count';
  }

  @override
  String get browserLearning => '（学习中）';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount second';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 秒',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount minute';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 分钟',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount hour';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 小时',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount day';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount month';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 个月',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount year';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 年',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => '切换显示卡片/笔记';

  @override
  String get browserModeCards => 'Cards';

  @override
  String get browserModeNotes => 'Notes';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Study';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => '问题显示已超时';

  @override
  String get reviewerAnswerReminder => '回答已超时';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Show answer';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Record voice answer';

  @override
  String get reviewerStopVoiceRecording => 'Stop voice recording';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Replay voice recording';

  @override
  String get reviewerStopVoicePlayback => 'Stop voice playback';

  @override
  String get reviewerVoiceSaved => 'Voice recording saved for this card.';

  @override
  String get reviewerVoiceSaveFailed => 'Voice recording could not be saved.';

  @override
  String get reviewerVoicePermissionDenied =>
      'Microphone permission is required to record a voice answer.';

  @override
  String get reviewerVoiceUnavailable =>
      'Voice recording is unavailable on this device.';

  @override
  String get reviewerTypeAnswerUnavailable =>
      'Typed answer checking is unavailable for this collection.';

  @override
  String get reviewerTypeAnswerFailed =>
      'Typed answer checking failed. Please try again or reveal the answer.';

  @override
  String get reviewerAudioPlay => 'Play audio';

  @override
  String get reviewerAudioStop => 'Stop audio';

  @override
  String get reviewerVideoPlay => 'Play video';

  @override
  String get reviewerVideoPause => 'Pause video';

  @override
  String get reviewerVideoMute => 'Mute video';

  @override
  String get reviewerVideoUnmute => 'Unmute video';

  @override
  String get reviewerVideoUnavailable => 'Video unavailable';

  @override
  String get reviewerAgain => 'Again';

  @override
  String get reviewerHard => 'Hard';

  @override
  String get reviewerGood => 'Good';

  @override
  String get reviewerEasy => 'Easy';

  @override
  String get reviewerNoCards => 'No cards are available to study in this deck.';

  @override
  String get reviewerCardInfoActions => 'Card information actions';

  @override
  String get reviewerPreviousCardInfo => 'Previous card info';

  @override
  String get reviewerPreviousCardInfoUnavailable => 'No card to display';

  @override
  String get reviewerActionFailed =>
      'The review action could not be completed.';

  @override
  String get reviewerTimeboxTitle => 'Timebox reached';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps cards studied in $duration',
      one: '$reps card studied in $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '$minutes minute',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Continue';

  @override
  String get reviewerTimeboxFinish => '完成';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'Try again';

  @override
  String get browserPreviewMark => '添加/移除标记';

  @override
  String get browserPreviewFlag => '旗标';

  @override
  String get browserPreviewEdit => 'Edit note';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => '无旗标';

  @override
  String get browserPreviewFlagRed => 'Red flag';

  @override
  String get browserPreviewFlagOrange => 'Orange flag';

  @override
  String get browserPreviewFlagGreen => 'Green flag';

  @override
  String get browserPreviewFlagBlue => 'Blue flag';

  @override
  String get browserPreviewFlagPink => 'Pink flag';

  @override
  String get browserPreviewFlagTurquoise => 'Turquoise flag';

  @override
  String get browserPreviewFlagPurple => 'Purple flag';

  @override
  String get browserPreviewPrevious => 'Previous card';

  @override
  String get browserPreviewNext => 'Next card';

  @override
  String get browserPreviewShowAnswer => 'Show answer';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current of $total';
  }

  @override
  String get browserPreview => 'Preview';

  @override
  String get browserEdit => '编辑';

  @override
  String get browserBulkActions => 'Actions for selected cards';

  @override
  String get browserBulkActionCompleted => 'Browser action completed';

  @override
  String get browserBulkActionUndone => 'Browser action undone';

  @override
  String get browserCollectionAction => 'collection action';

  @override
  String get collectionUndoLabelEditNote => 'edit note';

  @override
  String get collectionUndoLabelSuspendCards => 'suspend cards';

  @override
  String get collectionUndoLabelBuryCards => 'bury cards';

  @override
  String get collectionUndoLabelDeleteCards => 'delete cards';

  @override
  String get collectionUndoLabelUnburyCards => 'unbury cards';

  @override
  String get collectionUndoLabelEmptyFilteredDeck => 'empty filtered deck';

  @override
  String get collectionUndoLabelBuildFilteredDeck => 'build filtered deck';

  @override
  String get collectionUndoLabelExtendStudyLimits =>
      'extend today\'s study limits';

  @override
  String get collectionUndoLabelChangeDeckDescription =>
      'change deck description';

  @override
  String get collectionUndoLabelChangeDeckLimits => 'change deck limits';

  @override
  String get collectionUndoLabelChangeDeckOptions => 'change deck options';

  @override
  String get collectionUndoLabelCreateDeck => 'create deck';

  @override
  String get collectionUndoLabelDeleteDeck => 'delete deck';

  @override
  String get collectionUndoLabelRenameDeck => 'rename deck';

  @override
  String get collectionUndoLabelSetCardFlag => 'set card flag';

  @override
  String browserCollectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String browserCollectionOperationUndone(String action) {
    return '已撤销$action';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return '撤销$action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '恢复$action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '已撤销$action';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '恢复$action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Undo';

  @override
  String get browserRedoBulkAction => 'Redo';

  @override
  String get browserSuspend => '暂停';

  @override
  String get browserBury => '搁置';

  @override
  String get browserDelete => 'Delete';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => '全选所有结果';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Sort cards';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Active columns';

  @override
  String get browserSortOtherSection => 'Other sortable columns';

  @override
  String get browserSortUnavailableSection => 'Unavailable';

  @override
  String get browserSortUseField => 'Use Sort Field instead';

  @override
  String get browserSortCardsOnly => 'Available in Cards mode only';

  @override
  String get browserSortTextAscending => 'A to Z';

  @override
  String get browserSortTextDescending => 'Z to A';

  @override
  String get browserSortNumericAscending => 'Low to high';

  @override
  String get browserSortNumericDescending => 'High to low';

  @override
  String get browserSortDateAscending => 'Oldest first';

  @override
  String get browserSortDateDescending => 'Newest first';

  @override
  String get editToolbar => '格式工具栏';

  @override
  String get editBold => '粗体';

  @override
  String get editItalic => '斜体';

  @override
  String get editUnderline => '下划线';

  @override
  String get controlsUndoFormatting => '撤销格式更改';

  @override
  String get noteEditorSticky => '保留此字段供下条笔记使用';

  @override
  String get noteEditorTitle => 'Edit note';

  @override
  String get noteEditorAddTitle => 'Add note';

  @override
  String get noteEditorLoadError =>
      'This note could not be loaded from the active collection.';

  @override
  String get noteEditorSaveError => 'Changes could not be saved. Try again.';

  @override
  String get noteEditorInsertImage => 'Insert image';

  @override
  String get noteEditorMediaUnavailable =>
      'Image insertion requires a Core-managed collection.';

  @override
  String get noteEditorMediaInsertError =>
      'The image could not be added to the collection.';

  @override
  String get noteEditorDraftImageLimit =>
      'Too many draft images, or the images are too large. Use a smaller file or finish this draft before adding more images.';

  @override
  String get noteEditorDraftImageConflict =>
      'An image name is no longer available. Remove its image markup and insert the image again before saving.';

  @override
  String get noteEditorDraftImageUncertain =>
      'Could not confirm that an image was saved. Do not retry with the same image markup. Your edits are still here; you can remove the markup or close the editor and check the collection.';

  @override
  String get noteEditorDraftImageNoteFailure =>
      'The note save could not be confirmed. Your edits are still here. Retry saving the note without reinserting images.';

  @override
  String get noteEditorDraftImageCommittedChanged =>
      'The note was committed, but its image could not be confirmed after the media library changed. Close this editor and inspect the saved note and its image. Saving again here is disabled to avoid adding duplicates.';

  @override
  String get noteEditorDraftImageConvert =>
      'Save the note or remove its draft images before changing this note type.';

  @override
  String get noteEditorReplaceImageTitle => 'Replace image?';

  @override
  String get noteEditorReplaceImageMasks =>
      'Existing occlusion masks will remain. Recheck their alignment after replacing the image.';

  @override
  String get noteEditorContinue => 'Continue';

  @override
  String get noteEditorCommittedRetryError =>
      'The note was added, but saving it to storage failed. Retry Save before leaving.';

  @override
  String get noteEditorPendingRecoveryTitle => 'Save still pending';

  @override
  String get noteEditorPendingRecoveryMessage =>
      'This note may already be in the collection, but its save is still pending. Retry Save to resume recovery; leaving now could leave the note incomplete.';

  @override
  String get noteEditorLeaveAnyway => 'Leave anyway';

  @override
  String get noteEditorSaving => 'Saving…';

  @override
  String get noteEditorSaved => 'Saved';

  @override
  String get noteEditorManageTypes => 'Manage note types';

  @override
  String get noteEditorAddBasicType => 'Add Basic note type';

  @override
  String get noteEditorAddClozeType => 'Add Cloze note type';

  @override
  String get noteEditorAddImageOcclusionType => 'Add Image Occlusion note type';

  @override
  String get noteEditorRemoveCurrentType => 'Remove current note type';

  @override
  String get noteEditorRestoreCurrentType => 'Restore current note type';

  @override
  String get noteEditorTags => 'Tags';

  @override
  String get noteEditorEditTags => 'Edit tags';

  @override
  String get noteEditorAddTag => 'Add tag';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'This tag already exists';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filter tags';

  @override
  String get noteEditorDeck => '牌组';

  @override
  String get mappingUnavailable => '转换已有笔记的类型需要原生端 Anki Core 支持。';

  @override
  String get mappingNone => '不映射';

  @override
  String get mappingFields => '字段';

  @override
  String get mappingCards => '卡片模板';

  @override
  String get mappingInvalid => '请映射首字段，每个来源只能使用一次。';

  @override
  String get mappingLoss => '我了解此操作可能导致字段、卡片和复习历史丢失。';

  @override
  String get noteEditorNoteType => '笔记模板';

  @override
  String get noteEditorChooseDeck => '选择牌组';

  @override
  String get noteEditorFilterDecks => 'Filter decks';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => '首字段为空。';

  @override
  String get noteEditorImageOcclusionEmpty => '无法添加笔记。因为您未添加任何图片遮盖或首字段为空。';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Cloze deletions will only work on a Cloze note type';

  @override
  String get noteEditorFieldNotCloze => '仅含有「cloze:」筛选器的字段可以设置填空。一般是首字段。';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Done';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Deleting deck…';

  @override
  String deckDeletionResult(int cardsDeleted, String deckName) {
    return 'Cards deleted from $deckName: $cardsDeleted';
  }

  @override
  String deckDeletionSubdeckCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Includes $count subdecks',
      one: 'Includes 1 subdeck',
      zero: 'No subdecks',
    );
    return '$_temp0';
  }

  @override
  String get deckDeletionRegularWarning =>
      'Cards in affected regular decks will also be deleted.';

  @override
  String get deckDeletionFilteredWarning =>
      'Cards in this filtered deck will return to their original decks.';

  @override
  String get deckDeletionUndone => 'Deck deletion undone';

  @override
  String get deckDeletionRedone => 'Deck deletion redone';

  @override
  String get deckDeletionFlushWarning => 'Storage could not be synced.';

  @override
  String get undoDeckDeletion => 'Undo';

  @override
  String get redoDeckDeletion => 'Redo';

  @override
  String get unburyingDeck => 'Unburying cards…';

  @override
  String deckUnburiedResult(int cardsUnburied, String deckName) {
    return 'Cards unburied from $deckName: $cardsUnburied';
  }

  @override
  String get deckUnburyUndone => 'Deck unbury undone';

  @override
  String get deckUnburyRedone => 'Deck unbury redone';

  @override
  String get undoDeckUnbury => 'Undo';

  @override
  String get redoDeckUnbury => 'Redo';

  @override
  String get customStudyCardStateOrTag => '按卡片状态或标签学习';

  @override
  String get customStudyNewCardsOnly => '仅新卡片';

  @override
  String get customStudyDueCardsOnly => '仅到期卡片';

  @override
  String get customStudyReviewCardsRandom => '随机排列所有复习卡片';

  @override
  String get customStudyAllCardsRandom => '随机排列所有卡片（不重新排程）';

  @override
  String get customStudyCardsToStudy => 'Cards to study';

  @override
  String customStudyIncludeTag(Object tag) {
    return 'Include $tag';
  }

  @override
  String customStudyExcludeTag(Object tag) {
    return 'Exclude $tag';
  }

  @override
  String get customStudyTooManyTags => 'Select no more than 100 tags.';

  @override
  String get customStudyPositiveCount => 'Enter a positive card count.';

  @override
  String get customStudyInclude => 'Include';

  @override
  String get customStudyExclude => 'Exclude';

  @override
  String get reviewAhead => '提前复习';

  @override
  String get reviewAheadDays => '提前复习。日数：';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => '复习忘记的卡片';

  @override
  String get forgottenCardsDays => '复习近期忘记的卡片';

  @override
  String get editCopy => '复制为新笔记';

  @override
  String get editCase => '更改选中文字';

  @override
  String get editUpper => '大写';

  @override
  String get editLower => '小写';

  @override
  String get editRevert => '撤销大小写更改';

  @override
  String get editSelect => '请先选择标记或媒体引用之外的纯文本。';

  @override
  String get batchMove => '移动到牌组';

  @override
  String get batchReorder => '新卡片起始位置';

  @override
  String get batchRemoveTag => '移除标签及其子标签';

  @override
  String get batchResetWarning => '重置计数与学习进度并记录此次更改？';

  @override
  String get batchExport => '导出所选笔记（JSON，不含媒体）';

  @override
  String get batchDue => '设置到期日期';

  @override
  String get batchGrade => '立即评分';

  @override
  String get batchReplace => '查找替换';

  @override
  String get batchSearch => '查找文本（区分大小写）';

  @override
  String get batchTarget => '替换为';

  @override
  String get batchDays => '距今天数（0–36500）';

  @override
  String get batchScope => '受影响的卡片';

  @override
  String get batchNotes => '匹配的笔记';

  @override
  String get batchReview => '预览更改';

  @override
  String get batchCommit => '应用更改';

  @override
  String get batchCore => '批量调度需要 Anki Core。请在桌面或移动端打开集合。';

  @override
  String get batchHistory => '评分会写入复习历史并更改调度。';

  @override
  String get batchLiteral => '范围包括所有字段中的 HTML 和媒体引用。匹配笔记的其他卡片也可能变化。';

  @override
  String get previewNewCards => '预览新卡片';

  @override
  String get previewNewCardsDays => '预览新添加的卡片。时间：近';

  @override
  String get increaseTodaysNewLimit => '提升今日新卡片上限';

  @override
  String get increaseTodaysReviewLimit => '提升今日复习卡片上限';

  @override
  String availableNewCards(String countString) {
    return '可用的新卡片：$countString';
  }

  @override
  String availableReviewCards(String countString) {
    return '可用的复习卡片：$countString';
  }

  @override
  String inSubdecks(int count) {
    return '（子牌组中 $count 张）';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards => '没有卡片符合筛选条件。';

  @override
  String get day => 'day';

  @override
  String get days => 'days';

  @override
  String get fsrsSimulatorTitle => 'FSRS 模拟器（实验性）';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen => 'FSRS 期望记忆保留率模拟器（实验性）';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => '模拟天数';

  @override
  String get fsrsSimulatorExtraCards => '模拟中添加的新卡片数';

  @override
  String get fsrsSimulatorDesiredRetention => '期望的记忆保留率';

  @override
  String get fsrsSimulatorAdvanced => '高级设置';

  @override
  String get fsrsSimulatorMaxInterval => '复习卡片的最大间隔（天）';

  @override
  String get fsrsSimulatorIgnoreReviewLimit => '新卡片不受复习上限影响';

  @override
  String get fsrsSimulatorSuspendLeeches => '暂停记忆难点卡片';

  @override
  String get fsrsSimulatorLeechThreshold => '记忆难点（leech）阈值';

  @override
  String get fsrsSimulatorSmooth => '平滑图表';

  @override
  String get fsrsSimulatorEasyDays => '轻松日';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => '开始模拟';

  @override
  String get fsrsSimulatorClearLast => '清除上次模拟';

  @override
  String get fsrsSimulatorRunning => 'Simulation in progress…';

  @override
  String get fsrsSimulatorFailed => 'Could not run the FSRS simulation.';

  @override
  String get fsrsSimulatorRetentionError =>
      'Enter a desired retention from 70% to 99%.';

  @override
  String get fsrsSimulatorReviews => 'Reviews and new cards';

  @override
  String get fsrsSimulatorTime => '复习时间/天';

  @override
  String get fsrsSimulatorMemorized => '已记忆卡片';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => '记忆保留率';

  @override
  String get fsrsSimulatorBaseline => 'Reviewless retention baseline';

  @override
  String get fsrsSimulatorUnsavedTitle => 'Unsaved FSRS parameters';

  @override
  String get fsrsSimulatorUnsavedMessage =>
      'The simulator uses the saved preset parameters. Save or continue with the saved values.';

  @override
  String get fsrsSimulatorContinue => 'Continue with saved values';

  @override
  String get fsrsSimulatorUseOptions => 'Use these options in Deck Options';

  @override
  String get fsrsSimulatorWorkloadReviewLimitInfo =>
      'Workload comparisons simulate with a high review limit.';

  @override
  String get fsrsSimulatorReviewOrder => '复习卡片排列顺序';

  @override
  String get fsrsSimulatorOptimalRetention => '计算推荐的最小记忆保留率';

  @override
  String get fsrsSimulatorComputeOptimalRetention => '计算推荐的最小记忆保留率';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return '迭代次数：$count…';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return '推荐的最小记忆保留率：$retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      '您期望的记忆保留率低于最佳记忆保留率，建议增加。';

  @override
  String get fsrsSimulatorRetentionFailed => '无法计算出推荐的最小记忆保留率';

  @override
  String get fsrsReviewOrderDay => '先按到期日期排序，再随机排序';

  @override
  String get fsrsReviewOrderDayThenDeck => '先按到期日期排序，再按牌组排序';

  @override
  String get fsrsReviewOrderDeckThenDay => '先按牌组排序，再按到期日期排序';

  @override
  String get fsrsReviewOrderIntervalsAscending => '按间隔升序';

  @override
  String get fsrsReviewOrderIntervalsDescending => '按间隔降序';

  @override
  String get fsrsReviewOrderEaseAscending => '按简易度升序';

  @override
  String get fsrsReviewOrderEaseDescending => '按简易度降序';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => '按记忆可保留性升序';

  @override
  String get fsrsReviewOrderRetrievabilityDescending => '按记忆可保留降序';

  @override
  String get fsrsReviewOrderRandom => '随机排列';

  @override
  String get deckOptionsDisplayOrderTitle => '展示顺序';

  @override
  String get deckOptionsNewGatherPriority => '新卡片抽取顺序';

  @override
  String get deckOptionsGatherDeck => '按牌组顺序';

  @override
  String get deckOptionsGatherDeckThenRandomNotes => '按牌组顺序，再随机排列笔记';

  @override
  String get deckOptionsGatherLowestPosition => '按位置升序';

  @override
  String get deckOptionsGatherHighestPosition => '按位置降序';

  @override
  String get deckOptionsGatherRandomNotes => '随机排列笔记';

  @override
  String get deckOptionsGatherRandomCards => '随机排列卡片';

  @override
  String get deckOptionsNewCardSortOrder => '新卡片排列顺序';

  @override
  String get deckOptionsSortTemplateThenGather => '先按卡片模板，再按抽取顺序';

  @override
  String get deckOptionsSortGather => '按抽取顺序';

  @override
  String get deckOptionsSortTemplateThenRandom => '先按卡片模板顺序，再随机';

  @override
  String get deckOptionsSortRandomNoteThenTemplate => '先随机排列笔记，再按卡片模板顺序';

  @override
  String get deckOptionsSortRandom => '随机排列';

  @override
  String get deckOptionsNewReviewMix => '新学/复习的先后顺序';

  @override
  String get deckOptionsInterdayLearningMix => '跨日卡片展示顺序';

  @override
  String get deckOptionsMixWithReviews => '学新与复习混合';

  @override
  String get deckOptionsMixAfterReviews => '先复习，后学新';

  @override
  String get deckOptionsMixBeforeReviews => '先学新，后复习';

  @override
  String get deckOptionsReviewOrder => '复习卡片排列顺序';

  @override
  String get deckOptionsReviewDueDateThenRandom => '先按到期日期排序，再随机排序';

  @override
  String get deckOptionsReviewDueDateThenDeck => '先按到期日期排序，再按牌组排序';

  @override
  String get deckOptionsReviewDeckThenDueDate => '先按牌组排序，再按到期日期排序';

  @override
  String get deckOptionsReviewIntervalsAscending => '按间隔升序';

  @override
  String get deckOptionsReviewIntervalsDescending => '按间隔降序';

  @override
  String get deckOptionsReviewEaseAscending => '按简易度升序';

  @override
  String get deckOptionsReviewEaseDescending => '按简易度降序';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => '简单卡片优先';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => '困难卡片优先';

  @override
  String get deckOptionsReviewRetrievabilityAscending => '按记忆可保留性升序';

  @override
  String get deckOptionsReviewRetrievabilityDescending => '按记忆可保留降序';

  @override
  String get deckOptionsReviewRelativeOverdueness => '按相对超期程度';

  @override
  String get deckOptionsReviewRandom => '随机排列';

  @override
  String get deckOptionsReviewAdded => '按添加顺序';

  @override
  String get deckOptionsReviewReverseAdded => '最后添加的优先';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Advanced';

  @override
  String get deckOptionsAdvancedRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsCustomScheduling => '自定义排程';

  @override
  String get deckOptionsCustomSchedulingTooltip => '该设置将影响所有集合。请务必谨慎使用！';

  @override
  String get deckOptionsMaximumInterval => '复习卡片的最大间隔（天）';

  @override
  String get deckOptionsHistoricalRetention => '历史记忆保留率';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      '当您的一些复习记录缺失时，FSRS 需要填补空白。默认情况下它会假设您在进行那些旧的复习时，记住了 90% 的材料。如果您之前的记忆保留率显著高于或低于 90%，更改此选项可以使 FSRS 更好地估计缺失的复习记录。\n\n您的复习记录不完整的原因可能有两种：\n1. 您之前使用过「忽略该日期前的复习记录」选项\n2. 您之前为释放空间删除过复习日志，或者从不同的间隔重复调度算法（SRS）程序导入过材料。\n\n后者非常罕见，因此除非您使用过前一个选项，否则您可能并不需要调整此选项。';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      '复习卡片间隔的最大天数。\n当复习卡片的间隔达到此天数时，\n「困难」「良好」和「简单」的间隔将会一致。\n此间隔越短，工作量越多。';

  @override
  String get deckOptionsMaximumIntervalTooShort => '不建议设置短于 6 个月的最大间隔';

  @override
  String get deckOptionsStartingEase => '初始简易度';

  @override
  String get deckOptionsStartingEaseDescription =>
      '新卡片的初始简易度乘数。\n默认设置下，在刚学完的卡片上选择「良好」后，下次复习的间隔将为上次的 2.5 倍。';

  @override
  String get deckOptionsEasyBonus => '「简单」复习间隔乘数';

  @override
  String get deckOptionsEasyBonusDescription => '额外的乘数，用于设定复习卡片时选择「简单」后的间隔。';

  @override
  String get deckOptionsIntervalModifier => '全局间隔乘数';

  @override
  String get deckOptionsIntervalModifierDescription =>
      '此乘数应用于所有复习卡片，微调即可使 Anki 排程更加保守或激进。\n更改此选项前请务必参考帮助文档。';

  @override
  String get deckOptionsHardInterval => '「困难」复习间隔乘数';

  @override
  String get deckOptionsHardIntervalDescription => '选择「困难」后的复习间隔乘数。';

  @override
  String get deckOptionsNewInterval => '「重来」复习间隔乘数';

  @override
  String get deckOptionsNewIntervalDescription => '选择「重来」后的复习间隔乘数。';

  @override
  String get noteEditorSave => 'Save';

  @override
  String get noteEditorCancel => 'Cancel';

  @override
  String get noteEditorAdd => 'Add';

  @override
  String get noteEditorDone => 'Confirm';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => '卡片模板';

  @override
  String get cardInfoCardId => '卡片编号';

  @override
  String get cardInfoNoteId => '笔记编号';

  @override
  String get cardInfoDeck => '所属牌组';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => '间隔';

  @override
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => '遗忘次数';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Tags';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => '添加日期';

  @override
  String get cardInfoFirstReview => '首次复习日期';

  @override
  String get cardInfoLatestReview => '最后复习日期';

  @override
  String get cardInfoDueDate => '到期';

  @override
  String get cardInfoStatsInterval => '间隔';

  @override
  String get cardInfoEase => '简易度';

  @override
  String get cardInfoStatsReviews => '复习次数';

  @override
  String get cardInfoStatsLapses => '遗忘次数';

  @override
  String get cardInfoAverageTime => '平均回答用时';

  @override
  String get cardInfoTotalTime => '总计用时';

  @override
  String get cardInfoStatsType => '卡片模板';

  @override
  String get cardInfoNotetype => '笔记模板';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => '评分';

  @override
  String get reviewReminderIosUnavailable =>
      '全部牌组的无条件每日提醒可在后台运行。指定牌组和复习条件需要在应用打开时检查。';

  @override
  String get reminderRetryAfterTime => '今天已提醒过。请在新设定的时间过后重试，从明天开始提醒。';

  @override
  String get reviewReminderMacosUnavailable =>
      '全部牌组的无条件每日提醒可在后台运行。指定牌组和复习条件需要在应用打开时检查。';

  @override
  String get statisticsReport => 'Review report';

  @override
  String get statisticsAnswersToday => 'Answers today';

  @override
  String get statisticsCorrectToday => 'Correct today';

  @override
  String get statisticsNewCards => 'New cards';

  @override
  String get statisticsLearningCards => 'Learning cards';

  @override
  String get statisticsYoungCards => 'Young cards';

  @override
  String get statisticsMatureCards => 'Mature cards';

  @override
  String get statisticsReportUnavailable =>
      'Detailed statistics reports are not available in this version. Use Anki on desktop or mobile to view them.';

  @override
  String get statisticsReportFailed => 'Statistics report could not be loaded.';

  @override
  String get mediaCheck => '检查媒体文件';

  @override
  String get mediaCheckLoading => 'Checking media…';

  @override
  String get mediaCheckFailed => 'Media Check could not be loaded.';

  @override
  String get mediaCheckUnavailable =>
      'Media checks are not available in this version. Use Anki on desktop or mobile to check for missing or unused files.';

  @override
  String get mediaCheckDynamicReferences => '无法确定的媒体引用';

  @override
  String get mediaCheckNoDynamic => '没有无法确定的媒体引用。';

  @override
  String get localNoCards => '没有匹配的卡片。';

  @override
  String get localNoReviews => '所选时段内没有复习记录。';

  @override
  String get mediaRestoreConflicts => '如有同名文件或正在导入同名文件，恢复时会跳过该文件，将它留在回收站。';

  @override
  String mediaTrashSelected(int count) {
    return '将选中的 $count 个文件移至回收站？';
  }

  @override
  String get mediaCheckLocalLimitations =>
      '检查笔记、模板和 CSS 中的静态引用。勾选后可移至可恢复的回收站。存在未解析引用时禁止移动。恢复时跳过同名文件，不会覆盖。';

  @override
  String get statisticsLocalLimitations => '本地卡片数量和复习记录按牌组及搜索条件筛选。日期范围仅用于复习记录。';

  @override
  String get mediaCheckMissing => 'Missing files';

  @override
  String get mediaCheckUnused => 'Unused files';

  @override
  String get mediaCheckNoMissing => 'No missing media files.';

  @override
  String get mediaCheckNoUnused => 'No unused media files.';

  @override
  String get mediaCheckDeleteUnused => '删除未使用的文件';

  @override
  String get mediaCheckConfirmTrash => '确定删除未使用的媒体文件吗？';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => '恢复已删除';

  @override
  String get mediaCheckEmptyTrash => '清空回收站';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => '标记缺失';

  @override
  String get mediaCheckMissingTag => '缺失媒体文件';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => '检查媒体文件';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => '今天';

  @override
  String get statisticsYesterday => '昨天';

  @override
  String statisticsDaysAgo(int days) {
    return '$days days ago';
  }

  @override
  String statisticsDaysAhead(int days) {
    return 'In $days days';
  }

  @override
  String get statisticsReviewCalendarGraph => 'Reviews per day';

  @override
  String get statisticsAddedGraph => 'Cards added';

  @override
  String get statisticsIntervalsGraph => 'Intervals';

  @override
  String get statisticsEaseGraph => 'Answer buttons';

  @override
  String get statisticsDifficultyGraph => '难度';

  @override
  String get statisticsRetrievabilityGraph => '记忆可提取性';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => '记忆稳定期';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => '范围';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => '每日工作量';

  @override
  String get statisticsGraphBacklog => '积压';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => '昨天';

  @override
  String get statisticsPeriodWeek => '上周';

  @override
  String get statisticsPeriodMonth => '上个月';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => '近一年';

  @override
  String get statisticsPeriodAllTime => '全部时间';

  @override
  String get statisticsTypeLearning => '学习中';

  @override
  String get statisticsTypeRelearning => '重学中';

  @override
  String get statisticsTypeYoung => '欠熟练';

  @override
  String get statisticsTypeMature => '已熟练';

  @override
  String get statisticsTypeFiltered => '已筛选';

  @override
  String get statisticsHoursTotal => '总计';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => '通过';

  @override
  String get statisticsRetentionFailed => '失败';

  @override
  String statisticsReportDaysLabel(int days) {
    return 'Last $days days';
  }

  @override
  String get statisticsCalendarFirstDay => 'Calendar week starts';

  @override
  String get statisticsSeparateInactiveCards => 'Separate inactive cards';

  @override
  String get statisticsShowFutureBacklog => 'Show future review backlog';

  @override
  String get statisticsSunday => 'Sunday';

  @override
  String get statisticsMonday => 'Monday';

  @override
  String get statisticsTuesday => 'Tuesday';

  @override
  String get statisticsWednesday => 'Wednesday';

  @override
  String get statisticsThursday => 'Thursday';

  @override
  String get statisticsFriday => 'Friday';

  @override
  String get statisticsSaturday => 'Saturday';

  @override
  String get statisticsPreferenceSaveFailed =>
      'Could not save graph preferences.';

  @override
  String get statisticsSavePdf => '保存为 PDF';

  @override
  String get statisticsPrintFailed =>
      'Could not open the Android print dialog.';

  @override
  String get statisticsExportPdf => 'Export statistics PDF';

  @override
  String get statisticsPdfExportFailed =>
      'Could not create the statistics PDF.';

  @override
  String get statisticsGraphCardCounts => 'Card counts';

  @override
  String get statisticsPrintItem => 'Item';

  @override
  String get statisticsPrintValue => 'Value';

  @override
  String get statisticsPrintAnswers => 'Answers';

  @override
  String get statisticsPrintAnswerTime => 'Answer time (ms)';

  @override
  String get statisticsPrintMatureCorrect => 'Mature correct';

  @override
  String get statisticsPrintMatureReviewed => 'Mature reviewed';

  @override
  String get statisticsPrintEarlyReview => 'Early review';

  @override
  String get statisticsPrintSummary => 'Summary';

  @override
  String get statisticsPrintAverage => '平均';

  @override
  String get statisticsPrintSumByCard => 'Sum by card';

  @override
  String get statisticsPrintSumByNote => 'Sum by note';

  @override
  String get statisticsPrintGraphOptions => 'Graph options';

  @override
  String get statisticsPrintFsrs => 'FSRS enabled';

  @override
  String get statisticsPrintRolloverHour => 'Rollover hour';

  @override
  String statisticsPrintHour(int hour) {
    return 'Hour $hour';
  }

  @override
  String statisticsPrintButton(Object period, Object cardType, int number) {
    return '$period $cardType button $number';
  }

  @override
  String statisticsPrintRetention(
    Object period,
    Object cardType,
    Object result,
  ) {
    return '$period $cardType $result';
  }

  @override
  String get statisticsPrintYes => 'Yes';

  @override
  String get statisticsPrintNo => 'No';

  @override
  String get emptyCardsTitle => '空卡片';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => '没有空卡片。';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => '删除空卡片';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => '正在删除…';

  @override
  String get emptyCardsLoadFailed => 'Could not load empty cards.';

  @override
  String get emptyCardsDeleteFailed => 'Could not delete empty cards.';

  @override
  String get emptyCardsUndoUnavailable =>
      'This deletion can no longer be undone.';

  @override
  String get emptyCardsUndoApplied => 'The deleted cards were restored.';

  @override
  String get emptyCardsUndoPersistenceUnconfirmed =>
      'The cards were restored, but saving the changes could not be confirmed. Do not repeat Undo.';

  @override
  String get emptyCardsCollectionChanged => 'The active collection changed.';

  @override
  String get emptyCardsPersistenceUnconfirmed =>
      'The cards were deleted, but saving the changes could not be confirmed. Do not repeat the deletion.';

  @override
  String emptyCardsDeletedCount(int count) {
    return '$count empty cards deleted.';
  }

  @override
  String emptyCardsNoteSummary(String noteId, int count) {
    return 'Note $noteId: $count empty cards';
  }
}

/// The translations for Chinese, as used in China (`zh_CN`).
class AppLocalizationsZhCn extends AppLocalizationsZh {
  AppLocalizationsZhCn() : super('zh_CN');

  @override
  String get displayImportInvalid => '无效值';

  @override
  String get displayImportDuplicate => '重复设置';

  @override
  String get displayImportKeep => '保留当前设置';

  @override
  String get noteMediaRecovery => '图片已单独保存。若放弃编辑，请先通过媒体检查确认文件未被使用，再决定是否移除。';

  @override
  String get reviewResetProgress => '重置学习进度';

  @override
  String get reviewerBack => '返回';

  @override
  String get setupAnki => '开始';

  @override
  String get tryAgain => '请重试';

  @override
  String get collectionOpenFailed => '集合未打开';

  @override
  String get collectionDefaultDeck => '系统默认';

  @override
  String get collectionBasicReversed => '问答题（附翻转卡片）';

  @override
  String get collectionBasicOptionalReversed => '问答题（可选附翻转卡片）';

  @override
  String get collectionCloze => '填空题';

  @override
  String get collectionFront => '正面';

  @override
  String get collectionBack => '背面';

  @override
  String get collectionAddReverse => '增加翻转的卡片';

  @override
  String get collectionBackExtra => '背面额外';

  @override
  String get collectionComments => '注释';

  @override
  String get collectionCardOne => '卡片 1';

  @override
  String get collectionCardTwo => '卡片 2';

  @override
  String get collectionImageOcclusion => '图片遮挡';

  @override
  String get collectionImage => '图片';

  @override
  String get collectionHeader => '标题';

  @override
  String get collectionToggleMasks => '切换遮罩';

  @override
  String get preferencesTitle => '设置';

  @override
  String get preferencesGeneral => '常规';

  @override
  String get preferencesTheme => '主题';

  @override
  String get preferencesThemeLight => '亮色';

  @override
  String get preferencesThemeDark => '深色';

  @override
  String get preferencesLanguage => '语言';

  @override
  String get preferencesLanguageSystem => '系统语言';

  @override
  String get preferencesAccessibility => '无障碍功能';

  @override
  String get preferencesBrowser => '卡片浏览器';

  @override
  String get preferencesBrowserFontSize => '卡片浏览器字体缩放';

  @override
  String get preferencesShowBrowserMediaFilenames => '在卡牌浏览器中显示文件名';

  @override
  String get preferencesControls => '控制';

  @override
  String get preferencesGestures => '启用手势';

  @override
  String get preferencesGesturesSummary => '为回答或编辑卡片等动作指定手势。';

  @override
  String get preferencesReviewer => '学习界面';

  @override
  String get preferencesShowAnswerButtons => '显示回答按钮';

  @override
  String get preferencesHideHardAndEasy => '隐藏“困难”和“简单”按钮';

  @override
  String get preferencesCenterVertically => '居中对齐';

  @override
  String get preferencesAnswerButtonPosition => '显示答案按钮位置';

  @override
  String get preferencesPositionTop => '顶部';

  @override
  String get preferencesPositionBottom => '底部';

  @override
  String get preferencesPositionHidden => '无';

  @override
  String get preferencesCornerGestures => '9 点触摸';

  @override
  String get preferencesCornerGesturesSummary => '允许屏幕边缘的触摸手势';

  @override
  String get preferencesSwipeSensitivity => '滑动灵敏度';

  @override
  String get preferencesDoubleTapTimeout => '两次轻按时间间隔';

  @override
  String get profiles => '账户';

  @override
  String get switchProfileTitle => '切换配置文件';

  @override
  String get addProfile => '添加配置文件';

  @override
  String get profileName => '配置方案名称';

  @override
  String get profileNameEmptyError => '配置方案名称不能为空';

  @override
  String profileNameTooLongError(int limit) {
    return '配置文件名称长度必须是 $limit 个字符或更短';
  }

  @override
  String get add => '添加';

  @override
  String get deckPickerAdd => '添加';

  @override
  String get save => '保存';

  @override
  String get cardTemplateEditorTitle => '卡片类型';

  @override
  String get cardTemplate => '内容模板';

  @override
  String get cardTemplateFrontTab => '问题';

  @override
  String get cardTemplateBackTab => '答案';

  @override
  String get cardTemplateStylingTab => '样式';

  @override
  String get cardTemplateInsertField => '插入字段';

  @override
  String get cardTemplateQuestion => '正面内容模版';

  @override
  String get cardTemplateAnswer => '背面内容模版';

  @override
  String get cardTemplateCss => '样式';

  @override
  String get cardTemplateSaved => '更改已保存';

  @override
  String get cardTemplateDiscardTitle => '放弃更改？';

  @override
  String get discardChanges => '放弃';

  @override
  String get editCardTemplates => '编辑卡片';

  @override
  String get cardTemplateSaveUnavailable =>
      '此牌组可以保存问题、答案和样式编辑，但目前无法添加、删除或排序卡片模板、插入字段或恢复默认模板。请使用 Anki 桌面版或移动版进行这些更改。';

  @override
  String get cancel => '取消';

  @override
  String get deckPickerCancel => '取消';

  @override
  String get rename => '重命名';

  @override
  String get close => '关闭';

  @override
  String get deckPickerTitle => '牌组';

  @override
  String get deckPickerSyncAccount => '同步帐户';

  @override
  String get unavailableFeatures => '暂不可用功能';

  @override
  String get syncUnavailable => '默认离线。同步需要自托管服务器，不支持 AnkiWeb 账号。';

  @override
  String get openDecks => '牌组';

  @override
  String get searchDecks => '搜索牌组';

  @override
  String get closeSearch => '关闭';

  @override
  String get addReminder => '添加提醒';

  @override
  String get editReminder => '编辑复习提醒';

  @override
  String get addDeckReminder => '添加提醒';

  @override
  String get addAllDecksReminder => '添加提醒';

  @override
  String get checkDatabase => '检查数据库';

  @override
  String get databaseCheckProgressTitle => '检查数据库';

  @override
  String get databaseCheckStageIntegrity => '正在检查集合…';

  @override
  String get databaseCheckStageCards => '正在检查卡片…';

  @override
  String get databaseCheckStageNotes => '正在检查笔记…';

  @override
  String get databaseCheckStageHistory => '正在检查历史…';

  @override
  String get databaseCheckRebuilt => '已优化重建数据库。';

  @override
  String get databaseCheckCorrupt => '集合文件已损坏。请从自动备份中恢复。';

  @override
  String databaseCheckCardPropertiesFixed(int count) {
    return '已修复 $count 条无效的卡片属性。';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    return '已为 $count 张卡片添加最后复习时间。';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    return '已删除 $count 张缺失笔记的卡片。';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    return '已修复 $count 个缺失的牌组。';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已修复 $count 条字段数量有误的笔记。',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDuplicateCardsRemoved(int count) {
    return '已删除 $count 张内容模板重复的卡片。';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    return '已删除 $count 张缺失内容模板的卡片。';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    return '已修复 $count 张属性无效的复习卡片。';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已修复 $count 条有无效 UTF-8 字符的笔记。',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已修复 $count 个时间戳为未来的对象。',
    );
    return '$_temp0';
  }

  @override
  String get statistics => '统计数据';

  @override
  String get statisticsDecks => '牌组';

  @override
  String get browserDatabaseCheckRequired => '请使用「检查数据库」功能，然后重试。';

  @override
  String get study => '开始学习';

  @override
  String get newCards => '新卡牌';

  @override
  String get learningCards => '学习中';

  @override
  String get reviewCards => '待复习';

  @override
  String get addSharedDeck => '获取共享牌组';

  @override
  String get createDeck => '创建牌组';

  @override
  String get createFilteredDeck => '创建筛选牌组';

  @override
  String get create => '创建';

  @override
  String get newDeckName => '新名称：';

  @override
  String get deckNameExists => '名称已存在';

  @override
  String get filteredDeckOrderOldestReviewedFirst => '最早查看的优先';

  @override
  String get filteredDeckOrderRandom => '乱序';

  @override
  String get filteredDeckOrderIntervalsAscending => '间隔由小到大';

  @override
  String get filteredDeckOrderIntervalsDescending => '间隔由大到小';

  @override
  String get filteredDeckOrderLapses => '遗忘次数由大到小';

  @override
  String get filteredDeckOrderAdded => '按添加顺序';

  @override
  String get filteredDeckOrderDue => '待复习';

  @override
  String get filteredDeckOrderReverseAdded => '最后添加的优先';

  @override
  String get filteredDeckOrderRetrievabilityAscending => '按记忆可保留性升序';

  @override
  String get filteredDeckOrderRetrievabilityDescending => '按记忆可保留降序';

  @override
  String get filteredDeckOrderRelativeOverdueness => '按相对超期程度';

  @override
  String get filter => '筛选';

  @override
  String get search => '搜索';

  @override
  String get limitTo => '上限';

  @override
  String get cardsSelectedBy => '张卡片，选择方式';

  @override
  String get orderAdded => '按添加顺序';

  @override
  String get orderDue => '按到期顺序';

  @override
  String get orderRandom => '乱序';

  @override
  String get enableSecondFilter => '启用第 2 筛选器';

  @override
  String get secondSearch => '第 2 筛选器';

  @override
  String get secondLimit => '上限';

  @override
  String get options => '选项';

  @override
  String get rescheduleCards => '基于此牌组的回答情况，对卡片重新排程。';

  @override
  String get createEvenIfEmpty => '创建/更新此牌组，即使其为空。';

  @override
  String get build => '创建筛选牌组';

  @override
  String get addCard => '添加笔记';

  @override
  String get browseCards => '浏览卡片';

  @override
  String get rebuildFilteredDeck => '重建';

  @override
  String get renameDeck => '重命名牌组';

  @override
  String get createSubdeck => '创建子牌组';

  @override
  String get deckOptions => '牌组选项';

  @override
  String get deckOptionsNewLimit => '每日新卡片的上限（张/天）';

  @override
  String get deckOptionsReviewLimit => '每日复习的上限（次/天）';

  @override
  String get deckOptionsNewDeckLimit => '每日新卡片的上限（张/天）';

  @override
  String get deckOptionsReviewDeckLimit => '每日复习的上限（次/天）';

  @override
  String get deckOptionsNewTodayLimit => '每日新卡片的上限（张/天）';

  @override
  String get deckOptionsReviewTodayLimit => '每日复习的上限（次/天）';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit => '新卡片不受复习上限影响';

  @override
  String get deckOptionsApplyAllParentLimits => '使用顶层牌组的上限';

  @override
  String get deckOptionsFsrsDesiredRetention => '期望的记忆保留率';

  @override
  String get deckOptionsIgnoreBeforeDate => '忽略该日期前的复习记录';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      '设置后，优化 FSRS 参数将会忽略所给日期前复习过的卡片。\n此选项可以用于您导入了他人的排程数据，或改变了使用各回答按钮方式的情况。';

  @override
  String get deckOptionsFsrsRescheduleOnChange => '更改时将卡片重新排程';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      '根据您设置的期望记忆保留率，这可能会导致大量卡片到期。因此首次从 SM-2 切换时不推荐开启该选项。\n\n请节制地使用该选项，因为启用该选项会为每一张卡片添加一条复习记录，并增加您集合的的大小。';

  @override
  String get deckOptionsLearningStepsTitle => '初学间隔';

  @override
  String get deckOptionsLearningStepsDescription =>
      '间隔之间请用空格分隔。\n第一个间隔为学习新卡时，选择「重来」后卡片再次展示的间隔时间（默认 1 分钟）。\n第二个间隔为学习新卡时，选择「良好」后进入下一阶段的间隔时间（默认 10 分钟）。\n通过所有阶段都后，卡片将转为复习卡片择日展示。间隔时间通常应设为分钟（如 5m）或天（如 2d），但亦可设为小时（如 1h）或秒（如 30s）。';

  @override
  String get deckOptionsLearningStepsRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      '毕业卡片再现间隔不应少于最后一个学习阶段的时长。';

  @override
  String get deckOptionsGraduatingIntervalGood => '「毕业」卡片再现间隔';

  @override
  String get deckOptionsGraduatingIntervalEasy => '「简单」卡片再现间隔';

  @override
  String get deckOptionsGraduatingIntervalRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsBurySiblingsTitle => '搁置';

  @override
  String get deckOptionsBurySiblingsDescription =>
      '关联卡片是指来自同一笔记的其他卡片（如正面/反面卡片、同一填空题笔记中的其他填空卡片）。\n此选项停用后，来自同一笔记的多张卡片可能会在同一日出现。\n此选项启用后，同一日内的关联卡片将被自动搁置。此选项还允许您选择回答后所搁置关联卡片的类型。\n当使用 V3 排程计划时，跨日学习卡片也可搁置。跨日学习卡片是指当前学习阶段为一天或多天的卡片。';

  @override
  String get deckOptionsBurySiblingsRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsBuryNew => '搁置新的关联卡片到次日';

  @override
  String get deckOptionsBuryNewDescription => '搁置相关新卡片到隔日';

  @override
  String get deckOptionsBuryReviews => '搁置待复习的关联卡片到次日';

  @override
  String get deckOptionsBuryReviewsDescription => '搁置相关复习到隔日';

  @override
  String get deckOptionsBuryInterdayLearning => '搁置跨日学习中的关联卡片到次日';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      '同一笔记中其他学习间隔大于 1 天的「学习中」卡片是否推迟到第二天。';

  @override
  String get deckOptionsAudioTitle => '音频';

  @override
  String get deckOptionsAudioRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsDisableAutoplay => '不自动播放音频';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      '启用后，音频将不会自动播放。\n可通过点击音频播放按钮或使用重播动作来手动播放音频。';

  @override
  String get deckOptionsSkipQuestionWhenReplaying => '重播答案时跳过问题';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      '如查看答案时进行了重播操作，是否需包含问题的音频。';

  @override
  String get deckOptionsTimerTitle => '计时器';

  @override
  String get deckOptionsTimerRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsMaximumAnswerSeconds => '回答时间记录上限（秒）';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      '单次复习可记录的最大秒数。\n若回答时间超此限制（如离开屏幕前），\n卡片的回答时长将记录为此项设置的时长。';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning => '当保持问题均简短时，排程可更有效率。';

  @override
  String get deckOptionsShowAnswerTimer => '显示屏幕计时器';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      '在学习界面上显示一个计时器，\n记录学习每张卡片所用的时间。';

  @override
  String get deckOptionsStopTimerOnAnswer => '显示答案后停止屏幕计时器';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      '显示答案后是否停止屏幕计时器。不会影响统计数据。';

  @override
  String get deckOptionsGoodIntervalAboveEasy => '「简单」卡片再现间隔不应少于毕业卡片再现间隔。';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'FSRS 启用时，不推荐设置超过一天的学习阶段间隔。';

  @override
  String get deckOptionsLapsesTitle => '遗忘次数';

  @override
  String get deckOptionsRelearningSteps => '重学间隔';

  @override
  String get deckOptionsMinimumLapseInterval => '最小间隔';

  @override
  String get deckOptionsLeechThreshold => '记忆难点（leech）阈值';

  @override
  String get deckOptionsLeechAction => '记忆难点（leech）处理';

  @override
  String get deckOptionsLeechSuspendCard => '暂停卡片';

  @override
  String get deckOptionsLeechTagOnly => '仅加标签';

  @override
  String get deckOptionsLapseSettingsRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'FSRS 启用时，不推荐设置超过一天的学习阶段间隔。';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      '最小遗忘间隔不应少于最后一个重学阶段的时长。';

  @override
  String get deckOptionsNewCardOrderTitle => '插入位置';

  @override
  String get deckOptionsNewCardOrderDue => '顺序插入（旧卡片在前）';

  @override
  String get deckOptionsNewCardOrderRandom => '随机插入';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      '使用 v3 排程算法时，建议设为「顺序插入」，并改用「展示顺序」>「新卡片抽取顺序」选项。';

  @override
  String get deckOptionsEasyDaysTitle => '轻松日';

  @override
  String get deckOptionsEasyDayMonday => '周一';

  @override
  String get deckOptionsEasyDayTuesday => '周二';

  @override
  String get deckOptionsEasyDayWednesday => '周三';

  @override
  String get deckOptionsEasyDayThursday => '周四';

  @override
  String get deckOptionsEasyDayFriday => '周五';

  @override
  String get deckOptionsEasyDaySaturday => '周六';

  @override
  String get deckOptionsEasyDaySunday => '周日';

  @override
  String get deckOptionsEasyDayMinimum => '最少';

  @override
  String get deckOptionsEasyDayReduced => '减少';

  @override
  String get deckOptionsEasyDayNormal => '正常';

  @override
  String get deckOptionsEasyDaysNoNormalWarning => '至少一天应设置为「正常」。';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      '需在 FSRS 设置中启用「更改时将卡片重新排程」才会将已经复习过的卡片重新排程。';

  @override
  String get deckOptionsFsrsPresetTab => '预设配置';

  @override
  String get deckOptionsFsrsThisDeckTab => '当前牌组';

  @override
  String get deckOptionsFsrsOptimizeAll => '优化所有预设';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => '优化所有预设';

  @override
  String get deckOptionsFsrsUndoLabel => '优化 FSRS 参数';

  @override
  String deckOptionsFsrsProgressReviews(String percent, int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews 次复习的 $percent%',
    );
    return '$_temp0';
  }

  @override
  String deckOptionsFsrsPresetProgress(int current, int total) {
    return '正在优化预设 $current/$total…';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews 次复习',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => '优化 FSRS 参数';

  @override
  String get deckOptionsFsrsParameters => 'FSRS 参数';

  @override
  String get deckOptionsFsrsInvalidValues => '提供的 FSRS 参数无效。可以将它们留空以使用默认参数。';

  @override
  String get deckOptionsFsrsHealthCheck => '优化时检查健康状况';

  @override
  String get deckOptionsFsrsHealthCheckRetry => '重试';

  @override
  String get deckOptionsFsrsParamsOptimal => '当前 FSRS 参数已为最佳。';

  @override
  String get deckOptionsFsrsNoReviews =>
      '未找到复习记录。确保此预设已分配给您想要优化的所有牌组（包括子牌组），然后重试。';

  @override
  String get deckOptionsFsrsGoodFit => '健康检查：\nFSRS 已良好适配您的记忆。';

  @override
  String get deckOptionsFsrsBadFit =>
      '健康检查：\nFSRS 难以预测您的记忆规律。建议：\n\n- 暂停或重制您反复遗忘的卡片\n- 保持评分按钮使用一致性（「困难」表示通过而非失败）\n- 先理解后记忆\n\n遵循建议后，通常数月内会有改善。';

  @override
  String get deckOptionsFsrsLegacyEvaluate => '评估';

  @override
  String get deckOptionsFsrsLegacyCancel => '取消';

  @override
  String get deckOptionsFsrsLegacyNoReviews =>
      '未找到复习记录。确保此预设已分配给您想要优化的所有牌组（包括子牌组），然后重试。';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData => '复习历史记录过少，无法执行该操作。';

  @override
  String get deckQuestionAction => '问题面操作';

  @override
  String get deckAnswerAction => '答案面操作';

  @override
  String get deckSecondsToShowQuestion => '自动显示答案前等待秒数';

  @override
  String get deckSecondsToShowAnswer => '显示答案后自动操作前等待秒数';

  @override
  String get deckWaitForAudio => '等待音频播放完毕';

  @override
  String get deckAutoAdvanceShowAnswer => '显示答案';

  @override
  String get deckAutoAdvanceShowReminder => '显示提醒';

  @override
  String get deckAutoAdvanceBuryCard => '搁置卡片';

  @override
  String get deckAutoAdvanceAnswerAgain => '回答「忘记」';

  @override
  String get deckAutoAdvanceAnswerGood => '回答「良好」';

  @override
  String get deckAutoAdvanceAnswerHard => '回答「困难」';

  @override
  String get deckOptionsDiscardTitle => '放弃更改？';

  @override
  String get deckOptionsDiscard => '丢弃';

  @override
  String get customStudy => '自定义学习';

  @override
  String get exportDeck => '导出牌组';

  @override
  String get exportDialogTitle => '导出牌组';

  @override
  String get exportFormat => '导出格式';

  @override
  String get exportScope => '牌组';

  @override
  String get allDecks => '所有牌组';

  @override
  String get exportCollection => 'Anki 集合文件';

  @override
  String get exportApkg => 'Anki 牌组包';

  @override
  String get exportNotes => '纯文本格式的笔记';

  @override
  String get exportCards => '纯文本格式的卡片';

  @override
  String get export => '导出';

  @override
  String get importDeck => '导入';

  @override
  String get importUnavailable => '当前版本暂不支持导入牌组文件。请使用 Anki 桌面版或移动版导入此文件。';

  @override
  String get importInProgress => '正在导入文件…';

  @override
  String get exportReadyTitle => '已准备好导出';

  @override
  String get exportSave => '保存';

  @override
  String get exportShare => '分享';

  @override
  String get includeScheduling => '包含学习进度信息';

  @override
  String get includeDeckConfigs => '包含牌组预设配置';

  @override
  String get includeMedia => '包含媒体文件';

  @override
  String get includeLegacy => '支持较旧的 Anki 版本（较慢/导出文件较大）';

  @override
  String get includeHtml => '包括 HTML 和引用的媒体';

  @override
  String get includeTags => '包含标签';

  @override
  String get includeDeckName => '包含牌组名称';

  @override
  String get includeNotetypeName => '包含模板名称';

  @override
  String get includeGuid => '包含唯一标识符';

  @override
  String get unbury => '取消搁置/取消暂停';

  @override
  String get createShortcut => '创建快捷方式';

  @override
  String get deckShortcutUnsupported => '您的主屏幕不允许 AnkiDroid 添加快捷方式';

  @override
  String deckShortcutRequestFailed(String error) {
    return '添加快捷方式时出错：$error';
  }

  @override
  String get editDeckDescription => '编辑描述';

  @override
  String get deckDescriptionLabel => '描述';

  @override
  String get deckDescriptionMarkdown => '转换为 Markdown 格式';

  @override
  String get deckDescriptionSaved => '描述已更新';

  @override
  String get deckDescriptionDiscardTitle => '放弃更改？';

  @override
  String get deckDescriptionDiscardMessage => '放弃更改？';

  @override
  String get deckDescriptionDiscard => '丢弃';

  @override
  String get deleteDeck => '删除牌组';

  @override
  String get browserSearchHint => '搜索';

  @override
  String get browserManageColumns => '管理列';

  @override
  String get browserColumnOptions => '管理列';

  @override
  String get browserRemoveColumn => '排除列';

  @override
  String get browserHistoryAllCards => '所有卡片';

  @override
  String get browserHistoryShowMore => '查看更多';

  @override
  String get browserHistoryShowLess => '查看较少';

  @override
  String get browserHistoryClear => '清除历史记录';

  @override
  String get browserAllDecks => '全部集合';

  @override
  String get browserFilterDecks => '牌组';

  @override
  String get browserFilterNoteTypes => '笔记模板';

  @override
  String get browserFilterTags => '标签';

  @override
  String get browserFilterFlags => '旗标';

  @override
  String get browserFilterCardStates => '卡片状态';

  @override
  String get browserFilterFlagNone => '无旗标';

  @override
  String get browserFilterFlagRed => '红色';

  @override
  String get browserFilterFlagOrange => '橙色';

  @override
  String get browserFilterFlagGreen => '绿色';

  @override
  String get browserFilterFlagBlue => '蓝色';

  @override
  String get browserFilterFlagPink => '粉色';

  @override
  String get browserFilterFlagTurquoise => '青色';

  @override
  String get browserFilterFlagPurple => '紫色';

  @override
  String get browserFilterCardStateNew => '新卡牌';

  @override
  String get browserFilterCardStateLearning => '学习中';

  @override
  String get browserFilterCardStateReview => '复习中';

  @override
  String get browserFilterCardStateBuried => '已搁置';

  @override
  String get browserFilterCardStateSuspended => '已暂停';

  @override
  String get browserSaveSearch => '保存搜索结果';

  @override
  String get browserSavedSearches => '我的搜索';

  @override
  String get browserSavedSearchName => '当前搜索的名称';

  @override
  String get browserSavedSearchDuplicate => '名称已存在';

  @override
  String get browserColumnQuestion => '问题';

  @override
  String get browserColumnAnswer => '答案';

  @override
  String get browserColumnSortField => '排序字段';

  @override
  String get browserColumnDeck => '牌组';

  @override
  String get browserColumnTags => '标签';

  @override
  String get browserColumnCards => '卡片';

  @override
  String get browserColumnCardType => '卡片模板';

  @override
  String get browserColumnNoteType => '笔记模板';

  @override
  String get browserColumnDue => '待复习';

  @override
  String get browserColumnEase => '简易度';

  @override
  String get browserColumnAverageEase => '平均简易度';

  @override
  String get browserColumnCardModified => '卡片修改日期';

  @override
  String get browserColumnCreated => '添加日期';

  @override
  String get browserColumnNoteModified => '笔记修改日期';

  @override
  String get browserColumnInterval => '间隔';

  @override
  String get browserColumnAverageInterval => '平均间隔';

  @override
  String get browserColumnLapses => '遗忘';

  @override
  String get browserColumnReviews => '复习';

  @override
  String get browserColumnFsrsDifficulty => '难度';

  @override
  String get browserColumnFsrsRetrievability => '记忆可提取性';

  @override
  String get browserColumnFsrsStability => '记忆稳定期';

  @override
  String get browserColumnOriginalPosition => '所在位置';

  @override
  String get browserDueFiltered => '已筛选';

  @override
  String get browserNew => '新卡牌';

  @override
  String browserDueNew(int count) {
    return '新卡片 #$count';
  }

  @override
  String get browserLearning => '（学习中）';

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 秒',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 分钟',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 小时',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 个月',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 年',
    );
    return '$_temp0';
  }

  @override
  String get browserMode => '切换显示卡片/笔记';

  @override
  String get browserModeCards => '卡片';

  @override
  String get browserModeNotes => '笔记';

  @override
  String get reviewerTitle => '开始学习';

  @override
  String get reviewerQuestionReminder => '问题显示已超时';

  @override
  String get reviewerAnswerReminder => '回答已超时';

  @override
  String get reviewerShowAnswer => '显示答案';

  @override
  String get reviewerRecordVoice => '录制';

  @override
  String get reviewerStopVoiceRecording => '停止';

  @override
  String get reviewerReplayVoice => '播放';

  @override
  String get reviewerVoicePermissionDenied => '麦克风权限被拒绝。请在应用设置中授予权限。';

  @override
  String get reviewerAgain => '重来';

  @override
  String get reviewerHard => '困难';

  @override
  String get reviewerGood => '良好';

  @override
  String get reviewerEasy => '简单';

  @override
  String get reviewerTimeboxTitle => '已到达指定时间';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '在 $duration 内学习了 $reps 张卡片',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes 分钟',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => '继续';

  @override
  String get reviewerTimeboxFinish => '完成';

  @override
  String get browserPreviewRetry => '请重试';

  @override
  String get browserPreviewMark => '添加/移除标记';

  @override
  String get browserPreviewFlag => '旗标';

  @override
  String get browserPreviewEdit => '编辑笔记';

  @override
  String get browserPreviewFlagNone => '无旗标';

  @override
  String get browserPreviewPrevious => '返回';

  @override
  String get browserPreviewNext => '下一个';

  @override
  String get browserPreviewShowAnswer => '显示答案';

  @override
  String get browserPreviewBackSideOnly => '仅切换背面';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$total 中的 $current';
  }

  @override
  String get browserPreview => '预览';

  @override
  String get browserEdit => '编辑';

  @override
  String browserCollectionOperationUndone(String action) {
    return '已撤销$action';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return '撤销$action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '恢复$action';
  }

  @override
  String collectionOperationUndone(String action) {
    return '已撤销$action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '恢复$action';
  }

  @override
  String get browserUndoBulkAction => '撤销';

  @override
  String get browserRedoBulkAction => '重做';

  @override
  String get browserSuspend => '暂停';

  @override
  String get browserBury => '搁置';

  @override
  String get browserDelete => '删除';

  @override
  String get browserSort => '排序方式';

  @override
  String get browserSortNoOrdering => '不排序';

  @override
  String get browserSortActiveSection => '活动';

  @override
  String get browserSortOtherSection => '可用';

  @override
  String get browserSortUnavailableSection => '不可用';

  @override
  String get browserSortUseField => '无法排序卡片内容。使用排序字段';

  @override
  String get browserSortCardsOnly => '仅在卡片模式下可用';

  @override
  String get browserSortTextAscending => 'A-Z';

  @override
  String get browserSortNumericAscending => '从低到高';

  @override
  String get browserSortNumericDescending => '从高到低';

  @override
  String get browserSortDateAscending => '最旧在前';

  @override
  String get browserSortDateDescending => '最新在前';

  @override
  String get editToolbar => '格式工具栏';

  @override
  String get editBold => '粗体';

  @override
  String get editItalic => '斜体';

  @override
  String get editUnderline => '下划线';

  @override
  String get controlsUndoFormatting => '撤销格式更改';

  @override
  String get noteEditorSticky => '保留此字段供下条笔记使用';

  @override
  String get noteEditorTitle => '编辑笔记';

  @override
  String get noteEditorAddTitle => '添加笔记';

  @override
  String get noteEditorSaving => '保存笔记';

  @override
  String get noteEditorSaved => '已保存附注';

  @override
  String get noteEditorManageTypes => '笔记类型';

  @override
  String get noteEditorTags => '标签';

  @override
  String get noteEditorEditTags => '编辑标签​​​​​';

  @override
  String get noteEditorAddTag => '添加标签';

  @override
  String get noteEditorDuplicateTag => '标签已经存在';

  @override
  String get noteEditorFilterTags => '过滤标签';

  @override
  String get noteEditorDeck => '牌组';

  @override
  String get noteEditorNoteType => '笔记模板';

  @override
  String get noteEditorChooseDeck => '选择牌组';

  @override
  String get noteEditorFilterDecks => '搜索牌组';

  @override
  String get noteEditorFirstFieldEmpty => '首字段为空。';

  @override
  String get noteEditorImageOcclusionEmpty => '无法添加笔记。因为您未添加任何图片遮盖或首字段为空。';

  @override
  String get noteEditorNoteTypeNotCloze => '填空题只能在填空题笔记模板上使用';

  @override
  String get noteEditorFieldNotCloze => '仅含有「cloze:」筛选器的字段可以设置填空。一般是首字段。';

  @override
  String get done => '完成';

  @override
  String get deletingDeck => '删除牌组\n请稍等……';

  @override
  String get undoDeckDeletion => '撤销';

  @override
  String get redoDeckDeletion => '重做';

  @override
  String get undoDeckUnbury => '撤销';

  @override
  String get redoDeckUnbury => '重做';

  @override
  String get customStudyCardStateOrTag => '按卡片状态或标签学习';

  @override
  String get customStudyNewCardsOnly => '仅新卡片';

  @override
  String get customStudyDueCardsOnly => '仅到期卡片';

  @override
  String get customStudyReviewCardsRandom => '随机排列所有复习卡片';

  @override
  String get customStudyAllCardsRandom => '随机排列所有卡片（不重新排程）';

  @override
  String get reviewAhead => '提前复习';

  @override
  String get reviewAheadDays => '提前复习。日数：';

  @override
  String get forgottenCards => '复习忘记的卡片';

  @override
  String get forgottenCardsDays => '复习近期忘记的卡片';

  @override
  String get previewNewCards => '预览新卡片';

  @override
  String get previewNewCardsDays => '预览新添加的卡片。时间：近';

  @override
  String get increaseTodaysNewLimit => '提升今日新卡片上限';

  @override
  String get increaseTodaysReviewLimit => '提升今日复习卡片上限';

  @override
  String availableNewCards(String countString) {
    return '可用的新卡片：$countString';
  }

  @override
  String availableReviewCards(String countString) {
    return '可用的复习卡片：$countString';
  }

  @override
  String inSubdecks(int count) {
    return '（子牌组中 $count 张）';
  }

  @override
  String get ok => '确定';

  @override
  String get deckPickerOk => '确定';

  @override
  String get customStudyNoCards => '没有卡片符合筛选条件。';

  @override
  String get days => '天';

  @override
  String get fsrsSimulatorTitle => 'FSRS 模拟器（实验性）';

  @override
  String get fsrsSimulatorOpen => 'FSRS 期望记忆保留率模拟器（实验性）';

  @override
  String get fsrsSimulatorDays => '模拟天数';

  @override
  String get fsrsSimulatorExtraCards => '模拟中添加的新卡片数';

  @override
  String get fsrsSimulatorDesiredRetention => '期望的记忆保留率';

  @override
  String get fsrsSimulatorAdvanced => '高级设置';

  @override
  String get fsrsSimulatorMaxInterval => '复习卡片的最大间隔（天）';

  @override
  String get fsrsSimulatorIgnoreReviewLimit => '新卡片不受复习上限影响';

  @override
  String get fsrsSimulatorSuspendLeeches => '暂停记忆难点卡片';

  @override
  String get fsrsSimulatorLeechThreshold => '记忆难点（leech）阈值';

  @override
  String get fsrsSimulatorSmooth => '平滑图表';

  @override
  String get fsrsSimulatorEasyDays => '轻松日';

  @override
  String get fsrsSimulatorRun => '开始模拟';

  @override
  String get fsrsSimulatorClearLast => '清除上次模拟';

  @override
  String get fsrsSimulatorTime => '复习时间/天';

  @override
  String get fsrsSimulatorMemorized => '已记忆卡片';

  @override
  String get fsrsSimulatorRetentionAxis => '记忆保留率';

  @override
  String get fsrsSimulatorReviewOrder => '复习卡片排列顺序';

  @override
  String get fsrsSimulatorOptimalRetention => '计算推荐的最小记忆保留率';

  @override
  String get fsrsSimulatorComputeOptimalRetention => '计算推荐的最小记忆保留率';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return '迭代次数：$count…';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return '推荐的最小记忆保留率：$retention';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      '您期望的记忆保留率低于最佳记忆保留率，建议增加。';

  @override
  String get fsrsSimulatorRetentionFailed => '无法计算出推荐的最小记忆保留率';

  @override
  String get fsrsReviewOrderDay => '先按到期日期排序，再随机排序';

  @override
  String get fsrsReviewOrderDayThenDeck => '先按到期日期排序，再按牌组排序';

  @override
  String get fsrsReviewOrderDeckThenDay => '先按牌组排序，再按到期日期排序';

  @override
  String get fsrsReviewOrderIntervalsAscending => '按间隔升序';

  @override
  String get fsrsReviewOrderIntervalsDescending => '按间隔降序';

  @override
  String get fsrsReviewOrderEaseAscending => '按简易度升序';

  @override
  String get fsrsReviewOrderEaseDescending => '按简易度降序';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => '按记忆可保留性升序';

  @override
  String get fsrsReviewOrderRetrievabilityDescending => '按记忆可保留降序';

  @override
  String get fsrsReviewOrderRandom => '随机排列';

  @override
  String get deckOptionsDisplayOrderTitle => '展示顺序';

  @override
  String get deckOptionsNewGatherPriority => '新卡片抽取顺序';

  @override
  String get deckOptionsGatherDeck => '按牌组顺序';

  @override
  String get deckOptionsGatherDeckThenRandomNotes => '按牌组顺序，再随机排列笔记';

  @override
  String get deckOptionsGatherLowestPosition => '按位置升序';

  @override
  String get deckOptionsGatherHighestPosition => '按位置降序';

  @override
  String get deckOptionsGatherRandomNotes => '随机排列笔记';

  @override
  String get deckOptionsGatherRandomCards => '随机排列卡片';

  @override
  String get deckOptionsNewCardSortOrder => '新卡片排列顺序';

  @override
  String get deckOptionsSortTemplateThenGather => '先按卡片模板，再按抽取顺序';

  @override
  String get deckOptionsSortGather => '按抽取顺序';

  @override
  String get deckOptionsSortTemplateThenRandom => '先按卡片模板顺序，再随机';

  @override
  String get deckOptionsSortRandomNoteThenTemplate => '先随机排列笔记，再按卡片模板顺序';

  @override
  String get deckOptionsSortRandom => '随机排列';

  @override
  String get deckOptionsNewReviewMix => '新学/复习的先后顺序';

  @override
  String get deckOptionsInterdayLearningMix => '跨日卡片展示顺序';

  @override
  String get deckOptionsMixWithReviews => '学新与复习混合';

  @override
  String get deckOptionsMixAfterReviews => '先复习，后学新';

  @override
  String get deckOptionsMixBeforeReviews => '先学新，后复习';

  @override
  String get deckOptionsReviewOrder => '复习卡片排列顺序';

  @override
  String get deckOptionsReviewDueDateThenRandom => '先按到期日期排序，再随机排序';

  @override
  String get deckOptionsReviewDueDateThenDeck => '先按到期日期排序，再按牌组排序';

  @override
  String get deckOptionsReviewDeckThenDueDate => '先按牌组排序，再按到期日期排序';

  @override
  String get deckOptionsReviewIntervalsAscending => '按间隔升序';

  @override
  String get deckOptionsReviewIntervalsDescending => '按间隔降序';

  @override
  String get deckOptionsReviewEaseAscending => '按简易度升序';

  @override
  String get deckOptionsReviewEaseDescending => '按简易度降序';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => '简单卡片优先';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => '困难卡片优先';

  @override
  String get deckOptionsReviewRetrievabilityAscending => '按记忆可保留性升序';

  @override
  String get deckOptionsReviewRetrievabilityDescending => '按记忆可保留降序';

  @override
  String get deckOptionsReviewRelativeOverdueness => '按相对超期程度';

  @override
  String get deckOptionsReviewRandom => '随机排列';

  @override
  String get deckOptionsReviewAdded => '按添加顺序';

  @override
  String get deckOptionsReviewReverseAdded => '最后添加的优先';

  @override
  String get deckOptionsAdvancedTitle => '高级设置';

  @override
  String get deckOptionsAdvancedRevert => '将此设置重置为默认值。';

  @override
  String get deckOptionsCustomScheduling => '自定义排程';

  @override
  String get deckOptionsCustomSchedulingTooltip => '该设置将影响所有集合。请务必谨慎使用！';

  @override
  String get deckOptionsMaximumInterval => '复习卡片的最大间隔（天）';

  @override
  String get deckOptionsHistoricalRetention => '历史记忆保留率';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      '当您的一些复习记录缺失时，FSRS 需要填补空白。默认情况下它会假设您在进行那些旧的复习时，记住了 90% 的材料。如果您之前的记忆保留率显著高于或低于 90%，更改此选项可以使 FSRS 更好地估计缺失的复习记录。\n\n您的复习记录不完整的原因可能有两种：\n1. 您之前使用过「忽略该日期前的复习记录」选项\n2. 您之前为释放空间删除过复习日志，或者从不同的间隔重复调度算法（SRS）程序导入过材料。\n\n后者非常罕见，因此除非您使用过前一个选项，否则您可能并不需要调整此选项。';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      '复习卡片间隔的最大天数。\n当复习卡片的间隔达到此天数时，\n「困难」「良好」和「简单」的间隔将会一致。\n此间隔越短，工作量越多。';

  @override
  String get deckOptionsMaximumIntervalTooShort => '不建议设置短于 6 个月的最大间隔';

  @override
  String get deckOptionsStartingEase => '初始简易度';

  @override
  String get deckOptionsStartingEaseDescription =>
      '新卡片的初始简易度乘数。\n默认设置下，在刚学完的卡片上选择「良好」后，下次复习的间隔将为上次的 2.5 倍。';

  @override
  String get deckOptionsEasyBonus => '「简单」复习间隔乘数';

  @override
  String get deckOptionsEasyBonusDescription => '额外的乘数，用于设定复习卡片时选择「简单」后的间隔。';

  @override
  String get deckOptionsIntervalModifier => '全局间隔乘数';

  @override
  String get deckOptionsIntervalModifierDescription =>
      '此乘数应用于所有复习卡片，微调即可使 Anki 排程更加保守或激进。\n更改此选项前请务必参考帮助文档。';

  @override
  String get deckOptionsHardInterval => '「困难」复习间隔乘数';

  @override
  String get deckOptionsHardIntervalDescription => '选择「困难」后的复习间隔乘数。';

  @override
  String get deckOptionsNewInterval => '「重来」复习间隔乘数';

  @override
  String get deckOptionsNewIntervalDescription => '选择「重来」后的复习间隔乘数。';

  @override
  String get noteEditorSave => '保存';

  @override
  String get noteEditorCancel => '取消';

  @override
  String get noteEditorAdd => '添加';

  @override
  String get noteEditorDone => '确认';

  @override
  String get cardInfoCardSection => '卡片模板';

  @override
  String get cardInfoCardId => '卡片编号';

  @override
  String get cardInfoNoteId => '笔记编号';

  @override
  String get cardInfoDeck => '所属牌组';

  @override
  String get cardInfoInterval => '间隔';

  @override
  String get cardInfoReviews => '复习';

  @override
  String get cardInfoLapses => '遗忘次数';

  @override
  String get cardInfoTags => '标签';

  @override
  String get cardInfoAdded => '添加日期';

  @override
  String get cardInfoFirstReview => '首次复习日期';

  @override
  String get cardInfoLatestReview => '最后复习日期';

  @override
  String get cardInfoDueDate => '到期';

  @override
  String get cardInfoStatsInterval => '间隔';

  @override
  String get cardInfoEase => '简易度';

  @override
  String get cardInfoStatsReviews => '复习次数';

  @override
  String get cardInfoStatsLapses => '遗忘次数';

  @override
  String get cardInfoAverageTime => '平均回答用时';

  @override
  String get cardInfoTotalTime => '总计用时';

  @override
  String get cardInfoStatsType => '卡片模板';

  @override
  String get cardInfoNotetype => '笔记模板';

  @override
  String get cardInfoRating => '评分';

  @override
  String get statisticsReportUnavailable =>
      '当前版本无法查看详细统计报告。请使用 Anki 桌面版或移动版查看。';

  @override
  String get mediaCheck => '检查媒体文件';

  @override
  String get mediaCheckLoading => '正在检查媒体文件…';

  @override
  String get mediaCheckUnavailable =>
      '当前版本无法检查媒体文件。请使用 Anki 桌面版或移动版检查缺失或未使用的文件。';

  @override
  String get mediaCheckDeleteUnused => '删除未使用的文件';

  @override
  String get mediaCheckConfirmTrash => '确定删除未使用的媒体文件吗？';

  @override
  String get mediaCheckRestoreTrash => '恢复已删除';

  @override
  String get mediaCheckEmptyTrash => '清空回收站';

  @override
  String get mediaCheckTagMissing => '标记缺失';

  @override
  String get mediaCheckMissingTag => '缺失媒体文件';

  @override
  String get mediaCheckRetry => '检查媒体文件';

  @override
  String get statisticsToday => '今天';

  @override
  String get statisticsYesterday => '昨天';

  @override
  String get statisticsEaseGraph => '回答按钮';

  @override
  String get statisticsDifficultyGraph => '难度';

  @override
  String get statisticsRetrievabilityGraph => '记忆可提取性';

  @override
  String get statisticsStabilityGraph => '记忆稳定期';

  @override
  String get statisticsRangeFilter => '范围';

  @override
  String get statisticsGraphDailyLoad => '每日工作量';

  @override
  String get statisticsGraphBacklog => '积压';

  @override
  String get statisticsPeriodYesterday => '昨天';

  @override
  String get statisticsPeriodWeek => '上周';

  @override
  String get statisticsPeriodMonth => '上个月';

  @override
  String get statisticsPeriodYear => '近一年';

  @override
  String get statisticsPeriodAllTime => '全部时间';

  @override
  String get statisticsTypeLearning => '学习中';

  @override
  String get statisticsTypeRelearning => '重学中';

  @override
  String get statisticsTypeYoung => '欠熟练';

  @override
  String get statisticsTypeMature => '已熟练';

  @override
  String get statisticsTypeFiltered => '已筛选';

  @override
  String get statisticsHoursTotal => '总计';

  @override
  String get statisticsRetentionPassed => '通过';

  @override
  String get statisticsRetentionFailed => '失败';

  @override
  String get statisticsSavePdf => '保存为 PDF';

  @override
  String get statisticsPrintAverage => '平均';

  @override
  String get statisticsPrintYes => '是';

  @override
  String get statisticsPrintNo => '否';

  @override
  String get emptyCardsTitle => '空卡片';

  @override
  String get emptyCardsNotFound => '没有空卡片。';

  @override
  String get emptyCardsDelete => '删除空卡片';

  @override
  String get emptyCardsDeleting => '正在删除…';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class AppLocalizationsZhTw extends AppLocalizationsZh {
  AppLocalizationsZhTw() : super('zh_TW');

  @override
  String get displayImportInvalid => '無效值';

  @override
  String get displayImportDuplicate => '重複設定';

  @override
  String get displayImportKeep => '保留目前設定';

  @override
  String get noteMediaRecovery => '圖片已單獨儲存。若放棄編輯，請先透過媒體檢查確認檔案未被使用，再決定是否移除。';

  @override
  String get displayUnknownKeys => '未知設定';

  @override
  String get displaySkippedKeys => '無效、重複或已設定';

  @override
  String get reviewResetProgress => '重設學習進度';

  @override
  String get displayHeading => '閱讀與顯示';

  @override
  String get displayCard => '卡片文字大小';

  @override
  String get displayImage => '圖片大小';

  @override
  String get displayButtons => '答案按鈕大小';

  @override
  String get displayAwake => '複習時保持螢幕開啟';

  @override
  String get displayAwakeHelp => '僅在顯示複習畫面時生效。裝置或瀏覽器的省電設定可能限制此功能。';

  @override
  String get reviewerBack => '上一個';

  @override
  String get tryAgain => 'Try again';

  @override
  String get collectionOpenFailed => '無法打開集合';

  @override
  String get collectionDefaultDeck => '預設';

  @override
  String get collectionBasicReversed => '基本型（含反向卡片）';

  @override
  String get collectionBasicOptionalReversed => '基本型（選擇性反向卡片）';

  @override
  String get collectionCloze => '克漏字';

  @override
  String get collectionFront => '正面';

  @override
  String get collectionBack => '背面';

  @override
  String get collectionAddReverse => '加入反向卡片';

  @override
  String get collectionBackExtra => '背面額外內容';

  @override
  String get collectionComments => '註解';

  @override
  String get collectionCardOne => '卡片 1';

  @override
  String get collectionCardTwo => '卡片 2';

  @override
  String get collectionImageOcclusion => '圖像遮蔽';

  @override
  String get collectionImage => '影像';

  @override
  String get collectionHeader => '頁首';

  @override
  String get collectionToggleMasks => '切換遮罩';

  @override
  String get preferencesTitle => '偏好設定';

  @override
  String get preferencesGeneral => '一般';

  @override
  String get preferencesTheme => '主題';

  @override
  String get preferencesThemeLight => '亮色';

  @override
  String get preferencesThemeDark => '暗色';

  @override
  String get preferencesLanguage => '語言';

  @override
  String get preferencesLanguageSystem => '系統語言';

  @override
  String get preferencesAccessibility => '無障礙功能';

  @override
  String get preferencesBrowser => '瀏覽卡片';

  @override
  String get preferencesBrowserFontSize => '卡片瀏覽器字型縮放';

  @override
  String get preferencesShowBrowserMediaFilenames => '在卡片瀏覽器展示檔案名';

  @override
  String get preferencesControls => '控制';

  @override
  String get preferencesGestures => '開啟手勢';

  @override
  String get preferencesGesturesSummary => '替動作設定手勢，像是回答問題和編輯卡片。';

  @override
  String get preferencesHideHardAndEasy => '隱藏\"難\"和\"簡單\"按鈕';

  @override
  String get preferencesCenterVertically => '置中';

  @override
  String get preferencesAnswerButtonPosition => '顯示答案按鈕位置';

  @override
  String get preferencesPositionTop => '頂部';

  @override
  String get preferencesPositionBottom => '底部';

  @override
  String get preferencesPositionHidden => '無';

  @override
  String get preferencesCornerGestures => '九點邊角觸控';

  @override
  String get preferencesCornerGesturesSummary => '允許在螢幕角落進行觸控';

  @override
  String get preferencesSwipeSensitivity => '滑動靈敏度';

  @override
  String get preferencesDoubleTapTimeout => '雙擊的時間間隔';

  @override
  String get profiles => '設定檔';

  @override
  String get add => '新增';

  @override
  String get deckPickerAdd => '新增';

  @override
  String get save => '存儲';

  @override
  String get cardTemplateEditorTitle => '卡片種類';

  @override
  String get cardTemplate => '模板';

  @override
  String get cardTemplateFrontTab => '問題';

  @override
  String get cardTemplateBackTab => '答案';

  @override
  String get cardTemplateStylingTab => '樣式';

  @override
  String get cardTemplateInsertField => '插入欄位';

  @override
  String get cardTemplateQuestion => '正面模板';

  @override
  String get cardTemplateAnswer => '背面模板';

  @override
  String get cardTemplateCss => '樣式';

  @override
  String get cardTemplateSaved => '已儲存更動。';

  @override
  String get cardTemplateDiscardTitle => '要捨棄所作更動嗎？';

  @override
  String get discardChanges => '捨棄';

  @override
  String get editCardTemplates => '編輯卡片';

  @override
  String get cancel => '取消';

  @override
  String get deckPickerCancel => '取消';

  @override
  String get rename => '重新命名';

  @override
  String get close => '關閉';

  @override
  String get deckPickerTitle => '牌組';

  @override
  String get deckPickerSyncAccount => '同步帳戶';

  @override
  String get openDecks => '牌組';

  @override
  String get searchDecks => '搜尋牌組';

  @override
  String get closeSearch => '關閉';

  @override
  String get checkDatabase => '檢查資料庫';

  @override
  String get databaseCheckProgressTitle => '檢查資料庫';

  @override
  String get databaseCheckStageIntegrity => '檢查集合中...';

  @override
  String get databaseCheckStageCards => '檢查卡片中...';

  @override
  String get databaseCheckStageNotes => '檢查筆記中...';

  @override
  String get databaseCheckStageHistory => '正在檢查歷程記錄...';

  @override
  String get databaseCheckRebuilt => '已重建並最佳化資料庫。';

  @override
  String get databaseCheckCorrupt => '集合檔案已損毀。請回復自動備份。';

  @override
  String databaseCheckCardPropertiesFixed(int count) {
    return '已修正 $count 項無效的卡片屬性。';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    return '已為 $count 張卡片加上最後複習時間。';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    return '已刪除 $count 張遺失筆記的卡片。';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    return '已修正 $count 個遺失的牌組。';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已修正 $count 則欄位數量有誤的筆記。',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDuplicateCardsRemoved(int count) {
    return '已刪除 $count 張模板重複的卡片。';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    return '已刪除 $count 張遺失模板的卡片。';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    return '已修正 $count 次包含無效屬性的複習。';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已修正 $count 則帶有無效 utf8 字元的筆記。',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已修正 $count 個具有未來時間戳記的物件。',
    );
    return '$_temp0';
  }

  @override
  String get statistics => '統計資料';

  @override
  String get statisticsDecks => '牌組';

  @override
  String get browserDatabaseCheckRequired => '請執行「檢查資料庫」動作，然後再試一次。';

  @override
  String get study => '開始學習';

  @override
  String get newCards => '新增';

  @override
  String get learningCards => '學習中';

  @override
  String get reviewCards => '到期';

  @override
  String get addSharedDeck => '取得共享的牌組';

  @override
  String get createDeck => '建立牌組';

  @override
  String get createFilteredDeck => '新增篩選牌組';

  @override
  String get create => '新增';

  @override
  String get newDeckName => '新名稱：';

  @override
  String get filteredDeckOrderOldestReviewedFirst => '最早查看的優先';

  @override
  String get filteredDeckOrderRandom => '隨機';

  @override
  String get filteredDeckOrderIntervalsAscending => '間隔由小到大';

  @override
  String get filteredDeckOrderIntervalsDescending => '間隔由大到小';

  @override
  String get filteredDeckOrderLapses => '最常遺忘';

  @override
  String get filteredDeckOrderAdded => '新增順序';

  @override
  String get filteredDeckOrderDue => '到期';

  @override
  String get filteredDeckOrderReverseAdded => '最近新增優先';

  @override
  String get filteredDeckOrderRetrievabilityAscending => '留存機率遞增';

  @override
  String get filteredDeckOrderRetrievabilityDescending => '留存機率遞減';

  @override
  String get filteredDeckOrderRelativeOverdueness => '相對逾期跨度';

  @override
  String get filter => '篩選器';

  @override
  String get search => '搜尋';

  @override
  String get limitTo => '上限為';

  @override
  String get cardsSelectedBy => '張卡片，選取方式：';

  @override
  String get orderAdded => '新增順序';

  @override
  String get orderDue => '到期順序';

  @override
  String get orderRandom => '隨機';

  @override
  String get enableSecondFilter => '啟用次要篩選器';

  @override
  String get secondSearch => '篩選器 2';

  @override
  String get secondLimit => '上限為';

  @override
  String get options => '選項';

  @override
  String get rescheduleCards => '依在此牌組做出的回答重新排程卡片';

  @override
  String get createEvenIfEmpty => '空白時仍建立/更新此牌組';

  @override
  String get build => '建立';

  @override
  String get addCard => '新增筆記';

  @override
  String get browseCards => '瀏覽卡片';

  @override
  String get rebuildFilteredDeck => '重新整理';

  @override
  String get renameDeck => '重新命名牌組';

  @override
  String get createSubdeck => '建立子牌組';

  @override
  String get deckOptions => '牌組選項';

  @override
  String get deckOptionsNewLimit => '每日新卡片張數';

  @override
  String get deckOptionsReviewLimit => '每日複習上限';

  @override
  String get deckOptionsNewDeckLimit => '每日新卡片張數';

  @override
  String get deckOptionsReviewDeckLimit => '每日複習上限';

  @override
  String get deckOptionsNewTodayLimit => '每日新卡片張數';

  @override
  String get deckOptionsReviewTodayLimit => '每日複習上限';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit => '新卡片不受複習上限影響';

  @override
  String get deckOptionsApplyAllParentLimits => '套用頂層牌組上限';

  @override
  String get deckOptionsFsrsDesiredRetention => '期望留存比率';

  @override
  String get deckOptionsIgnoreBeforeDate => '複習歷程起始時間';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      '設定後，最佳化 FSRS 參數時將無視在所選日期前做出複習的卡片。此選項在你匯入了他人的排程資料，或改變了各回答按鈕的用法時，相當實用。';

  @override
  String get deckOptionsFsrsRescheduleOnChange => '更改同時重新排程卡片';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      '根據你的期望留存比率，這可能導致大量卡片到期，因此第一次從 FSRS 切換到 SM-2 時不建議使用。\n\n使用此選項會對每張卡片都加入一條複習記錄，使集合佔用更多空間，因此請勿過度使用。';

  @override
  String get deckOptionsLearningStepsTitle => '學習階段';

  @override
  String get deckOptionsLearningStepsDescription =>
      '一或多段時長，以空格分隔。第一段時長是新卡片的 `重來` 按鈕延遲，預設值為 1 分鐘。按下 `良好` 按鈕將使卡片前進到下一階段，預設值為 10 分鐘。完成所有階段後，卡片即成為複習卡，並將在未來出現。延遲時間通常使用分鐘（如 `5m`）或天（如 `2d`），但也支援小時（如 `1h`）和秒（如 `30s`）。';

  @override
  String get deckOptionsLearningStepsRevert => '回復設定為預設值？';

  @override
  String get deckOptionsLearningStepsAboveGraduating => '畢業間隔不應短於最後一個學習階段。';

  @override
  String get deckOptionsGraduatingIntervalGood => '畢業間隔';

  @override
  String get deckOptionsGraduatingIntervalEasy => '「簡單」間隔';

  @override
  String get deckOptionsGraduatingIntervalRevert => '回復設定為預設值？';

  @override
  String get deckOptionsBurySiblingsTitle => '推遲';

  @override
  String get deckOptionsBurySiblingsDescription =>
      '關聯卡片是指由同一則筆記建立的其他卡片（如正面/背面卡片，或同一則克漏字筆記的各個空格）。\n\n停用時，一則筆記的多張卡片有機會在同一天出現。啟用時，Anki 會自動*暫停*關聯卡片，直到下一天前都不會出現。此選項可讓你選擇在回答時要暫停哪些種類的卡片。\n\n使用 V3 排程器時，跨天學習卡片也可以被暫停。跨天學習卡片是指當前學習階段為一天或更多的卡片。';

  @override
  String get deckOptionsBurySiblingsRevert => '回復設定為預設值？';

  @override
  String get deckOptionsBuryNew => '推遲關聯的新卡片';

  @override
  String get deckOptionsBuryNewDescription => '明天前推遲關聯的新卡片';

  @override
  String get deckOptionsBuryReviews => '推遲關聯的複習卡';

  @override
  String get deckOptionsBuryReviewsDescription => '明天前推遲關聯的複習卡';

  @override
  String get deckOptionsBuryInterdayLearning => '推遲關聯的跨天學習卡片';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      '啟用後，暫停同一則筆記中其他 `學習中` 且間隔大於 1 天的卡片，推遲到第二天。';

  @override
  String get deckOptionsAudioTitle => '音訊';

  @override
  String get deckOptionsAudioRevert => '回復設定為預設值？';

  @override
  String get deckOptionsDisableAutoplay => '關閉音訊自動播放';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      '啟用後，Anki 不會自動播放音訊。你可以按下音訊按鈕或使用「重播」動作來手動播放。';

  @override
  String get deckOptionsSkipQuestionWhenReplaying => '重播答案時略過問題';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      '啟用後，在卡片答案面執行「重播音訊」動作時，將不會同時播放問題面上的音訊。';

  @override
  String get deckOptionsTimerTitle => '計時器';

  @override
  String get deckOptionsTimerRevert => '回復設定為預設值？';

  @override
  String get deckOptionsMaximumAnswerSeconds => '最大回答秒數';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      '記錄單次複習耗時的最大秒數。若回答超過此時間（例如可能你複習中途離開了螢幕一段時間），則耗時將被記錄為你設定的上限。';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      '請儘量保持問題簡潔，這樣 Anki 能更有效率地為你排程複習。';

  @override
  String get deckOptionsShowAnswerTimer => '顯示計時器';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      '在學習畫面顯示一個計時器，計算每張卡片的學習耗時。';

  @override
  String get deckOptionsStopTimerOnAnswer => '顯示答案後停止螢幕上的計時器';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      '顯示答案後是否停止螢幕上的計時器。不影響統計資料。';

  @override
  String get deckOptionsGoodIntervalAboveEasy => '「簡單」間隔不應短於畢業間隔。';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      '啟用 FSRS 時，不建議設定超過一天的學習階段。';

  @override
  String get deckOptionsLapsesTitle => '遺忘次數';

  @override
  String get deckOptionsRelearningSteps => '重新學習階段';

  @override
  String get deckOptionsMinimumLapseInterval => '最短間隔';

  @override
  String get deckOptionsLeechThreshold => '低效卡臨界值';

  @override
  String get deckOptionsLeechAction => '低效卡動作';

  @override
  String get deckOptionsLeechSuspendCard => '擱置卡片';

  @override
  String get deckOptionsLeechTagOnly => '僅加上標籤';

  @override
  String get deckOptionsLapseSettingsRevert => '回復設定為預設值？';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      '啟用 FSRS 時，不建議設定超過一天的學習階段。';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      '最小遺忘間隔不應短於最後一個重新學習階段。';

  @override
  String get deckOptionsNewCardOrderTitle => '插入順序';

  @override
  String get deckOptionsNewCardOrderDue => '循序（最舊的卡片在前）';

  @override
  String get deckOptionsNewCardOrderRandom => '隨機';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      '使用 V3 排程器時，建議將此選項保留為「循序」，改用「新卡片收集順序」選項。';

  @override
  String get deckOptionsEasyDaysTitle => '放鬆日';

  @override
  String get deckOptionsEasyDayMonday => '星期一';

  @override
  String get deckOptionsEasyDayTuesday => '星期二';

  @override
  String get deckOptionsEasyDayWednesday => '星期三';

  @override
  String get deckOptionsEasyDayThursday => '星期四';

  @override
  String get deckOptionsEasyDayFriday => '星期五';

  @override
  String get deckOptionsEasyDaySaturday => '星期六';

  @override
  String get deckOptionsEasyDaySunday => '星期日';

  @override
  String get deckOptionsEasyDayMinimum => '最少';

  @override
  String get deckOptionsEasyDayReduced => '減少';

  @override
  String get deckOptionsEasyDayNormal => '正常';

  @override
  String get deckOptionsEasyDaysNoNormalWarning => '至少應有一天設定為「正常」。';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      '需要在 FSRS 選項中啟用「更改同時重新排程卡片」才會重新排程現有的複習卡。';

  @override
  String get deckOptionsFsrsPresetTab => '預設組';

  @override
  String get deckOptionsFsrsThisDeckTab => '當前牌組';

  @override
  String get deckOptionsFsrsOptimizeAll => '最佳化所有預設組';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => '最佳化所有預設組';

  @override
  String get deckOptionsFsrsUndoLabel => '最佳化 FSRS 參數';

  @override
  String deckOptionsFsrsProgressReviews(String percent, int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '進度：$percent%，共 $reviews 次複習',
    );
    return '$_temp0';
  }

  @override
  String deckOptionsFsrsPresetProgress(int current, int total) {
    return '正在最佳化預設組 $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews 次複習',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => '最佳化 FSRS 參數';

  @override
  String get deckOptionsFsrsParameters => 'FSRS 參數';

  @override
  String get deckOptionsFsrsInvalidValues => '提供的 FSRS 參數無效。留空以使用預設參數。';

  @override
  String get deckOptionsFsrsHealthCheck => '最佳化時檢查健康情況';

  @override
  String get deckOptionsFsrsHealthCheckRetry => '重試';

  @override
  String get deckOptionsFsrsParamsOptimal => '當前 FSRS 參數已為最佳。';

  @override
  String get deckOptionsFsrsNoReviews =>
      '找不到複習記錄。請確保所有需要最佳化的牌組（含子牌組）都正在使用此預設組，然後再試一次。';

  @override
  String get deckOptionsFsrsGoodFit => '健康檢查：\nFSRS 可以良好地根據你的記憶情況進行調整。';

  @override
  String get deckOptionsFsrsBadFit =>
      '健康檢查：FSRS 難以根據你的記憶情況進行預測。請嘗試：\n\n- 擱置或重寫總是反覆遺忘的卡片。\n- 不頻繁改變回答按鈕的用法。注意：回答「困難」表示答題正確，請勿在答題失敗時按下。\n- 理解內容後再記憶。\n\n做到這些建議之後，一般在幾個月內就能有所改善。';

  @override
  String get deckOptionsFsrsLegacyEvaluate => '評估';

  @override
  String get deckOptionsFsrsLegacyCancel => '取消';

  @override
  String get deckOptionsFsrsLegacyNoReviews =>
      '找不到複習記錄。請確保所有需要最佳化的牌組（含子牌組）都正在使用此預設組，然後再試一次。';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData => '複習歷程過少，無法執行此動作。';

  @override
  String get deckQuestionAction => '問題面動作';

  @override
  String get deckAnswerAction => '答案面動作';

  @override
  String get deckSecondsToShowQuestion => '問題面顯示時長（秒）';

  @override
  String get deckSecondsToShowAnswer => '答案面顯示時長（秒）';

  @override
  String get deckWaitForAudio => '等待音訊播放';

  @override
  String get deckAutoAdvanceShowAnswer => '顯示答案';

  @override
  String get deckAutoAdvanceShowReminder => '顯示提醒';

  @override
  String get deckAutoAdvanceBuryCard => '推遲卡片';

  @override
  String get deckAutoAdvanceAnswerAgain => '回答「重來」';

  @override
  String get deckAutoAdvanceAnswerGood => '回答「良好」';

  @override
  String get deckAutoAdvanceAnswerHard => '回答「困難」';

  @override
  String get deckOptionsDiscardTitle => '要捨棄所作更動嗎？';

  @override
  String get deckOptionsDiscard => '捨棄';

  @override
  String get customStudy => '自訂學習';

  @override
  String get exportDeck => '匯出牌組';

  @override
  String get exportDialogTitle => '匯出牌組';

  @override
  String get exportFormat => '匯出格式';

  @override
  String get exportScope => '牌組';

  @override
  String get allDecks => '所有牌組';

  @override
  String get exportCollection => 'Anki 集合檔';

  @override
  String get exportApkg => 'Anki 牌組檔';

  @override
  String get exportNotes => '純文字筆記';

  @override
  String get exportCards => '純文字卡片';

  @override
  String get export => '匯出';

  @override
  String get importDeck => '匯入';

  @override
  String get importInProgress => '匯入檔案中...';

  @override
  String importComplete(String summary) {
    return '匯入完成：$summary';
  }

  @override
  String get importFailed => '匯入失敗，請檢查檔案後再試。';

  @override
  String get exportReadyTitle => '已準備好要匯出';

  @override
  String get exportSave => '存儲';

  @override
  String get exportShare => '分享';

  @override
  String get includeScheduling => '包含排程資訊';

  @override
  String get includeDeckConfigs => '包含牌組預設組';

  @override
  String get includeMedia => '包含媒體檔';

  @override
  String get includeLegacy => '舊版 Anki 支援（速度較慢/檔案更大）';

  @override
  String get includeHtml => '包含 HTML 和媒體引用';

  @override
  String get includeTags => '包含標籤';

  @override
  String get includeDeckName => '包含牌組名稱';

  @override
  String get includeNotetypeName => '包含卡片類型名稱';

  @override
  String get includeGuid => '包含唯一識別碼';

  @override
  String get unbury => '取消推遲/取消擱置';

  @override
  String get createShortcut => '創建捷徑';

  @override
  String get deckShortcutUnsupported => '您的主畫面不允許 AnkiDroid 新增捷徑';

  @override
  String deckShortcutRequestFailed(String error) {
    return '新增捷徑時發生錯誤：$error';
  }

  @override
  String get editDeckDescription => '編輯描述';

  @override
  String get deckDescriptionLabel => '描述';

  @override
  String get deckDescriptionSaved => '描述已更新';

  @override
  String get deckDescriptionDiscardTitle => '要捨棄所作更動嗎？';

  @override
  String get deckDescriptionDiscardMessage => '要捨棄所作更動嗎？';

  @override
  String get deckDescriptionDiscard => '捨棄';

  @override
  String get deleteDeck => '刪除牌組';

  @override
  String get browserSearchHint => '搜尋';

  @override
  String get browserHistoryAllCards => '所有卡片';

  @override
  String get browserHistoryClear => '清除歷史';

  @override
  String get browserAllDecks => '整個集合';

  @override
  String get browserFilterDecks => '牌組';

  @override
  String get browserFilterNoteTypes => '筆記類型';

  @override
  String get browserFilterTags => '標籤';

  @override
  String get browserFilterFlags => '標籤';

  @override
  String get browserFilterCardStates => '卡片狀態';

  @override
  String get browserFilterFlagNone => '沒有旗標';

  @override
  String get browserFilterFlagRed => '紅色';

  @override
  String get browserFilterFlagOrange => '橙色';

  @override
  String get browserFilterFlagGreen => '綠色';

  @override
  String get browserFilterFlagBlue => '藍色';

  @override
  String get browserFilterFlagPink => '粉紅色';

  @override
  String get browserFilterFlagTurquoise => '青綠色';

  @override
  String get browserFilterFlagPurple => '紫色';

  @override
  String get browserFilterCardStateNew => '新增';

  @override
  String get browserFilterCardStateLearning => '學習中';

  @override
  String get browserFilterCardStateReview => '複習卡';

  @override
  String get browserFilterCardStateBuried => '已推遲';

  @override
  String get browserFilterCardStateSuspended => '已擱置';

  @override
  String get browserSaveSearch => '儲存搜尋';

  @override
  String get browserSavedSearches => '我的搜尋';

  @override
  String get browserSavedSearchName => '目前搜尋的名稱';

  @override
  String get browserSavedSearchDuplicate => '名稱已存在';

  @override
  String get browserColumnQuestion => '問題';

  @override
  String get browserColumnAnswer => '答案';

  @override
  String get browserColumnSortField => '排序欄位';

  @override
  String get browserColumnDeck => '牌組';

  @override
  String get browserColumnTags => '標籤';

  @override
  String get browserColumnCards => '卡片';

  @override
  String get browserColumnCardType => '卡片類型';

  @override
  String get browserColumnNoteType => '筆記類型';

  @override
  String get browserColumnDue => '到期';

  @override
  String get browserColumnEase => '輕鬆度';

  @override
  String get browserColumnAverageEase => '平均輕鬆度';

  @override
  String get browserColumnCardModified => '卡片修改日期';

  @override
  String get browserColumnCreated => '建立日期';

  @override
  String get browserColumnNoteModified => '筆記修改日期';

  @override
  String get browserColumnInterval => '間隔';

  @override
  String get browserColumnAverageInterval => '平均間隔';

  @override
  String get browserColumnLapses => '遺忘';

  @override
  String get browserColumnReviews => '回顧';

  @override
  String get browserColumnFsrsDifficulty => '難度';

  @override
  String get browserColumnFsrsRetrievability => '留存機率';

  @override
  String get browserColumnFsrsStability => '穩固期';

  @override
  String get browserColumnOriginalPosition => '順序';

  @override
  String get browserDueFiltered => '（已篩選）';

  @override
  String get browserNew => '新增';

  @override
  String browserDueNew(int count) {
    return '新 #$count';
  }

  @override
  String get browserLearning => '（學習中）';

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 秒',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 分鐘',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 小時',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 個月',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count 年',
    );
    return '$_temp0';
  }

  @override
  String get browserMode => '切換卡片/筆記';

  @override
  String get browserModeCards => '卡片';

  @override
  String get browserModeNotes => '筆記';

  @override
  String get reviewerTitle => '開始學習';

  @override
  String get reviewerQuestionReminder => '問題經過時間';

  @override
  String get reviewerAnswerReminder => '回答經過時間';

  @override
  String get reviewerShowAnswer => '顯示答案';

  @override
  String get reviewerRecordVoice => '錄製';

  @override
  String get reviewerStopVoiceRecording => '停止';

  @override
  String get reviewerReplayVoice => '播放';

  @override
  String get reviewerAgain => '再次';

  @override
  String get reviewerHard => '難';

  @override
  String get reviewerGood => '還行';

  @override
  String get reviewerEasy => '簡單';

  @override
  String get reviewerTimeboxTitle => '達到計時器限制！';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '使用 $duration 學習共 $reps 張卡片',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes 分鐘',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => '繼續';

  @override
  String get reviewerTimeboxFinish => '完成';

  @override
  String get browserPreviewMark => '切換標記';

  @override
  String get browserPreviewFlag => '旗標';

  @override
  String get browserPreviewEdit => '編輯筆記';

  @override
  String get browserPreviewFlagNone => '沒有旗標';

  @override
  String get browserPreviewPrevious => '上一個';

  @override
  String get browserPreviewNext => '下一個';

  @override
  String get browserPreviewShowAnswer => '顯示答案';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get browserPreview => '預覽';

  @override
  String get browserEdit => '編輯';

  @override
  String browserCollectionOperationUndone(String action) {
    return '已復原$action';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return '復原$action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '重做$action';
  }

  @override
  String collectionOperationUndone(String action) {
    return '已復原$action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '重做$action';
  }

  @override
  String get browserUndoBulkAction => '復原';

  @override
  String get browserRedoBulkAction => '重做';

  @override
  String get browserSuspend => '擱置';

  @override
  String get browserBury => '推遲';

  @override
  String get browserDelete => '刪除';

  @override
  String get browserSort => '選擇顯示順序';

  @override
  String get editToolbar => '格式工具列';

  @override
  String get editBold => '粗體';

  @override
  String get editItalic => '斜體';

  @override
  String get editUnderline => '底線';

  @override
  String get controlsUndoFormatting => '復原格式變更';

  @override
  String get noteEditorSticky => '保留此欄位供下一則筆記使用';

  @override
  String get noteEditorTitle => '編輯筆記';

  @override
  String get noteEditorAddTitle => '增加筆記';

  @override
  String get noteEditorSaving => '儲存筆記中';

  @override
  String get noteEditorSaved => '筆記已儲存';

  @override
  String get noteEditorManageTypes => '管理筆記類型';

  @override
  String get noteEditorTags => '標籤';

  @override
  String get noteEditorEditTags => '編輯標籤';

  @override
  String get noteEditorAddTag => '新增標籤';

  @override
  String get noteEditorFilterTags => '篩選標籤';

  @override
  String get noteEditorDeck => '牌組';

  @override
  String get noteEditorNoteType => '筆記類型';

  @override
  String get noteEditorChooseDeck => '選取牌組';

  @override
  String get noteEditorFilterDecks => '搜尋牌組';

  @override
  String get noteEditorFirstFieldEmpty => '第一個欄位是空的。';

  @override
  String get noteEditorImageOcclusionEmpty => '無法新增。因為尚未加入遮擋或第一個欄位是空的。';

  @override
  String get noteEditorNoteTypeNotCloze => '克漏字測驗僅工作於克漏字筆記類型';

  @override
  String get noteEditorFieldNotCloze => '克漏字空格只能用於使用了「cloze:」篩選器的欄位。通常為第一個欄位。';

  @override
  String get done => '完成';

  @override
  String get deletingDeck => '刪除牌組中…\n請稍候';

  @override
  String get undoDeckDeletion => '復原';

  @override
  String get redoDeckDeletion => '重做';

  @override
  String get undoDeckUnbury => '復原';

  @override
  String get redoDeckUnbury => '重做';

  @override
  String get customStudyCardStateOrTag => '依卡片狀態或標籤來學習';

  @override
  String get customStudyNewCardsOnly => '僅新卡片';

  @override
  String get customStudyDueCardsOnly => '僅到期的卡片';

  @override
  String get customStudyReviewCardsRandom => '所有複習卡（隨機排列）';

  @override
  String get customStudyAllCardsRandom => '所有卡片（隨機排列，不重新排程）';

  @override
  String get reviewAhead => '提早複習';

  @override
  String get reviewAheadDays => '提早複習';

  @override
  String get forgottenCards => '複習遺忘的卡片';

  @override
  String get forgottenCardsDays => '遺忘時間：過去';

  @override
  String get previewNewCards => '預習新卡片';

  @override
  String get previewNewCardsDays => '新增時間：過去';

  @override
  String get increaseTodaysNewLimit => '增加今天的新卡片上限';

  @override
  String get increaseTodaysReviewLimit => '增加今天的複習卡上限';

  @override
  String availableNewCards(String countString) {
    return '可學習的新卡片數量：$countString';
  }

  @override
  String availableReviewCards(String countString) {
    return '可學習的複習卡數量：$countString';
  }

  @override
  String inSubdecks(int count) {
    return '（$count 張位於子牌組中）';
  }

  @override
  String get ok => '確定';

  @override
  String get deckPickerOk => '確定';

  @override
  String get customStudyNoCards => '沒有卡片符合你提供的標準。';

  @override
  String get days => '天';

  @override
  String get fsrsSimulatorTitle => 'FSRS 模擬器（實驗性）';

  @override
  String get fsrsSimulatorOpen => 'FSRS 期望留存比率模擬器（實驗性）';

  @override
  String get fsrsSimulatorDays => '模擬天數';

  @override
  String get fsrsSimulatorExtraCards => '模擬新增卡片數量';

  @override
  String get fsrsSimulatorDesiredRetention => '期望留存比率';

  @override
  String get fsrsSimulatorAdvanced => '進階設定';

  @override
  String get fsrsSimulatorMaxInterval => '最長間隔';

  @override
  String get fsrsSimulatorIgnoreReviewLimit => '新卡片不受複習上限影響';

  @override
  String get fsrsSimulatorSuspendLeeches => '擱置低效卡';

  @override
  String get fsrsSimulatorLeechThreshold => '低效卡臨界值';

  @override
  String get fsrsSimulatorSmooth => '平滑圖表';

  @override
  String get fsrsSimulatorEasyDays => '放鬆日';

  @override
  String get fsrsSimulatorRun => '模擬';

  @override
  String get fsrsSimulatorClearLast => '清除上一次模擬';

  @override
  String get fsrsSimulatorTime => '每日複習耗時';

  @override
  String get fsrsSimulatorMemorized => '記憶';

  @override
  String get fsrsSimulatorRetentionAxis => '留存比率';

  @override
  String get fsrsSimulatorReviewOrder => '複習卡排序順序';

  @override
  String get fsrsSimulatorOptimalRetention => '計算留存比率推薦最小值';

  @override
  String get fsrsSimulatorComputeOptimalRetention => '計算留存比率推薦最小值';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return '反覆運算次數：$count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return '留存比率推薦最小值：$retention';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      '你的期望留存比率低於最佳，建議提高數值。';

  @override
  String get fsrsSimulatorRetentionFailed => '無法計算出留存比率推薦最小值。';

  @override
  String get fsrsReviewOrderDay => '到期日期→隨機';

  @override
  String get fsrsReviewOrderDayThenDeck => '到期日期→牌組順序';

  @override
  String get fsrsReviewOrderDeckThenDay => '牌組順序→到期日期';

  @override
  String get fsrsReviewOrderIntervalsAscending => '間隔遞增';

  @override
  String get fsrsReviewOrderIntervalsDescending => '間隔遞減';

  @override
  String get fsrsReviewOrderEaseAscending => '輕鬆度遞增';

  @override
  String get fsrsReviewOrderEaseDescending => '輕鬆度遞減';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => '留存機率遞增';

  @override
  String get fsrsReviewOrderRetrievabilityDescending => '留存機率遞減';

  @override
  String get fsrsReviewOrderRandom => '隨機';

  @override
  String get deckOptionsDisplayOrderTitle => '顯示順序';

  @override
  String get deckOptionsNewGatherPriority => '新卡片收集順序';

  @override
  String get deckOptionsGatherDeck => '牌組順序';

  @override
  String get deckOptionsGatherDeckThenRandomNotes => '牌組→隨機筆記';

  @override
  String get deckOptionsGatherLowestPosition => '順序遞增';

  @override
  String get deckOptionsGatherHighestPosition => '順序遞減';

  @override
  String get deckOptionsGatherRandomNotes => '隨機筆記';

  @override
  String get deckOptionsGatherRandomCards => '隨機卡片';

  @override
  String get deckOptionsNewCardSortOrder => '新卡片排序順序';

  @override
  String get deckOptionsSortTemplateThenGather => '卡片類型→收集順序';

  @override
  String get deckOptionsSortGather => '收集順序';

  @override
  String get deckOptionsSortTemplateThenRandom => '卡片類型→隨機';

  @override
  String get deckOptionsSortRandomNoteThenTemplate => '隨機筆記→卡片類型';

  @override
  String get deckOptionsSortRandom => '隨機';

  @override
  String get deckOptionsNewReviewMix => '新卡片/複習卡順序';

  @override
  String get deckOptionsInterdayLearningMix => '跨天學習/複習卡順序';

  @override
  String get deckOptionsMixWithReviews => '與複習卡混合';

  @override
  String get deckOptionsMixAfterReviews => '先顯示複習卡';

  @override
  String get deckOptionsMixBeforeReviews => '後顯示複習卡';

  @override
  String get deckOptionsReviewOrder => '複習卡排序順序';

  @override
  String get deckOptionsReviewDueDateThenRandom => '到期日期→隨機';

  @override
  String get deckOptionsReviewDueDateThenDeck => '到期日期→牌組順序';

  @override
  String get deckOptionsReviewDeckThenDueDate => '牌組順序→到期日期';

  @override
  String get deckOptionsReviewIntervalsAscending => '間隔遞增';

  @override
  String get deckOptionsReviewIntervalsDescending => '間隔遞減';

  @override
  String get deckOptionsReviewEaseAscending => '輕鬆度遞增';

  @override
  String get deckOptionsReviewEaseDescending => '輕鬆度遞減';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => '簡單卡片優先';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => '困難卡片優先';

  @override
  String get deckOptionsReviewRetrievabilityAscending => '留存機率遞增';

  @override
  String get deckOptionsReviewRetrievabilityDescending => '留存機率遞減';

  @override
  String get deckOptionsReviewRelativeOverdueness => '相對逾期跨度';

  @override
  String get deckOptionsReviewRandom => '隨機';

  @override
  String get deckOptionsReviewAdded => '新增順序';

  @override
  String get deckOptionsReviewReverseAdded => '最近新增優先';

  @override
  String get deckOptionsAdvancedTitle => '進階設定';

  @override
  String get deckOptionsAdvancedRevert => '回復設定為預設值？';

  @override
  String get deckOptionsCustomScheduling => '自訂排程';

  @override
  String get deckOptionsCustomSchedulingTooltip => '影響整個集合。請謹慎使用！';

  @override
  String get deckOptionsMaximumInterval => '最長間隔';

  @override
  String get deckOptionsHistoricalRetention => '歷史留存比率';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      '如果你的複習歷程有部分遺失，FSRS 需要補齊這些部分。根據預設，FSRS 將假設你在記憶留存機率為 90% 時做出了這些複習。若你先前的留存比率與 90% 相差過多，則可透過調整該選項來使 FSRS 更接近遺失的複習歷程。\n\n複習歷程不完整可能是因以下兩種原因：\n1. 你使用了「複習歷程起始時間」選項。\n2. 你先前刪除了複習記錄來清理空間，或匯入了另一個間隔重複程式的內容。\n\n後者較為罕見，因此若你未使用前者，則無需調整該設定。';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      '等待複習的最大天數。複習卡達到這個上限時，按下`困難`、`良好` 和 `簡單` 後的延遲相同。此選項設定得越短，你的學習量將會越多。';

  @override
  String get deckOptionsMaximumIntervalTooShort => '最長間隔不建議設定低於 6 個月。';

  @override
  String get deckOptionsStartingEase => '起始輕鬆度';

  @override
  String get deckOptionsStartingEaseDescription =>
      '新卡片輕鬆度的起始乘數。根據預設，在一張剛學完的卡片按下 `良好` 按鈕後，下次複習前的延遲為上次的 2.5 倍。';

  @override
  String get deckOptionsEasyBonus => '「簡單」倍率';

  @override
  String get deckOptionsEasyBonusDescription => '回答 `簡單` 後，額外對複習間隔套用的乘數。';

  @override
  String get deckOptionsIntervalModifier => '間隔調節器';

  @override
  String get deckOptionsIntervalModifierDescription =>
      '此乘數套用於所有複習卡，對其稍作修改能使 Anki 排程更為保守/激進。請在更改此選項前參閱使用手冊。';

  @override
  String get deckOptionsHardInterval => '「困難」間隔';

  @override
  String get deckOptionsHardIntervalDescription => '回答 `困難` 後，對複習間隔套用的乘數。';

  @override
  String get deckOptionsNewInterval => '新間隔';

  @override
  String get deckOptionsNewIntervalDescription => '回答 `重來` 後，對複習間隔套用的乘數。';

  @override
  String get noteEditorSave => '存儲';

  @override
  String get noteEditorCancel => '取消';

  @override
  String get noteEditorAdd => '新增';

  @override
  String get noteEditorDone => '確認';

  @override
  String get cardInfoCardSection => '卡片';

  @override
  String get cardInfoCardId => '卡片 ID';

  @override
  String get cardInfoNoteId => '筆記 ID';

  @override
  String get cardInfoDeck => '牌組';

  @override
  String get cardInfoInterval => '間隔';

  @override
  String get cardInfoReviews => '回顧';

  @override
  String get cardInfoLapses => '遺忘次數';

  @override
  String get cardInfoTags => '標籤';

  @override
  String get cardInfoAdded => '新增日期';

  @override
  String get cardInfoFirstReview => '首次複習日期';

  @override
  String get cardInfoLatestReview => '最後複習日期';

  @override
  String get cardInfoDueDate => '到期日期';

  @override
  String get cardInfoStatsInterval => '間隔';

  @override
  String get cardInfoEase => '輕鬆度';

  @override
  String get cardInfoStatsReviews => '複習次數';

  @override
  String get cardInfoStatsLapses => '遺忘次數';

  @override
  String get cardInfoAverageTime => '平均回答耗時';

  @override
  String get cardInfoTotalTime => '總計耗時';

  @override
  String get cardInfoStatsType => '卡片類型';

  @override
  String get cardInfoNotetype => '筆記類型';

  @override
  String get cardInfoRating => '評等';

  @override
  String get mediaCheck => '檢查媒體檔';

  @override
  String get mediaCheckLoading => '正在檢查媒體…';

  @override
  String get mediaCheckDeleteUnused => '刪除未使用檔案';

  @override
  String get mediaCheckConfirmTrash => '要刪除未使用的媒體檔嗎？';

  @override
  String get mediaCheckRestoreTrash => '回復已刪除檔案';

  @override
  String get mediaCheckEmptyTrash => '清空垃圾桶';

  @override
  String get mediaCheckTagMissing => '為遺失媒體檔的筆記加上標籤';

  @override
  String get mediaCheckMissingTag => '媒體檔遺失';

  @override
  String get mediaCheckRetry => '檢查媒體檔';

  @override
  String get statisticsToday => '今天';

  @override
  String get statisticsYesterday => '昨天';

  @override
  String get statisticsEaseGraph => '回答按鈕';

  @override
  String get statisticsDifficultyGraph => '難度';

  @override
  String get statisticsRetrievabilityGraph => '留存機率';

  @override
  String get statisticsStabilityGraph => '穩固期';

  @override
  String get statisticsRangeFilter => '範圍';

  @override
  String get statisticsGraphDailyLoad => '每日工作量';

  @override
  String get statisticsGraphBacklog => '顯示積壓卡片';

  @override
  String get statisticsPeriodYesterday => '昨天';

  @override
  String get statisticsPeriodWeek => '上週';

  @override
  String get statisticsPeriodMonth => '上個月';

  @override
  String get statisticsPeriodYear => '上一年';

  @override
  String get statisticsPeriodAllTime => '不限時間';

  @override
  String get statisticsTypeLearning => '學習中';

  @override
  String get statisticsTypeRelearning => '重新學習中';

  @override
  String get statisticsTypeYoung => '未熟練';

  @override
  String get statisticsTypeMature => '熟練';

  @override
  String get statisticsTypeFiltered => '篩選';

  @override
  String get statisticsHoursTotal => '總計';

  @override
  String get statisticsRetentionPassed => '通過';

  @override
  String get statisticsRetentionFailed => '失敗';

  @override
  String get statisticsSavePdf => '儲存為 PDF 檔';

  @override
  String get statisticsPrintAverage => '平均';

  @override
  String get statisticsPrintYes => '是';

  @override
  String get statisticsPrintNo => '否';

  @override
  String get emptyCardsTitle => '空白卡片';

  @override
  String get emptyCardsNotFound => '沒有空白卡片。';

  @override
  String get emptyCardsDelete => '刪除空白卡片';

  @override
  String get emptyCardsDeleting => '刪除中...';
}
