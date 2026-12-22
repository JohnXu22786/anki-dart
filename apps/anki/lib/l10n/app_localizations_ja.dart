// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get displayImportInvalid => 'Invalid value';

  @override
  String get displayImportDuplicate => 'Duplicate setting';

  @override
  String get displayImportKeep => 'Keep current setting';

  @override
  String get noteMediaRecovery =>
      'Images are stored separately. If you discard this edit, check for unused files in Media Check before removing anything.';

  @override
  String get htmlPasteFailed =>
      'Cannot paste HTML. Allow clipboard access or copy HTML source (up to 1 MiB, local images only).';

  @override
  String get displayUnknownKeys => 'Unknown settings';

  @override
  String get displaySkippedKeys => 'Invalid, duplicate or already configured';

  @override
  String get reviewResetProgress => 'Reset progress';

  @override
  String get controlsBuryNote => 'Bury note';

  @override
  String get controlsShowHint => 'Show hint';

  @override
  String get controlsAllHints => 'Show all hints';

  @override
  String get controlsPageUp => 'Page up';

  @override
  String get controlsPageDown => 'Page down';

  @override
  String get displayHeading => 'Reading and display';

  @override
  String get displayCard => 'Card text size';

  @override
  String get displayImage => 'Image size';

  @override
  String get displayButtons => 'Answer button size';

  @override
  String get displayAwake => 'Keep screen on during review';

  @override
  String get displayAwakeHelp =>
      'Only while the review is visible. Device and browser power settings may override this.';

  @override
  String get displayUnavailable =>
      'This device could not change the screen wake lock.';

  @override
  String get displayDefault => 'Reset to 100%';

  @override
  String get controlsFlip => 'Flip current card';

  @override
  String get controlsCapture => 'Press a key (A–Z, 1–7 or F5)';

  @override
  String get controlsUnsupported =>
      'Unsupported action. Only listed commands are available. Script commands are disabled.';

  @override
  String get controlsTitle => 'Review and preview controls';

  @override
  String get controlsHelp =>
      'Custom shortcuts replace the same input on both sides. Reset restores previous bindings. Enable gestures separately for review.';

  @override
  String get controlsReset => 'Reset shortcuts and toolbar';

  @override
  String get controlsToolbar => 'Quick actions';

  @override
  String get controlsMark => 'Toggle mark';

  @override
  String get controlsUndo => 'Undo review';

  @override
  String get controlsRedo => 'Redo review';

  @override
  String get controlsBury => 'Bury card';

  @override
  String get controlsSuspendNote => 'Suspend note';

  @override
  String get controlsSuspend => 'Suspend card';

  @override
  String get controlsLeft => 'Swipe left';

  @override
  String get controlsRight => 'Swipe right';

  @override
  String get controlsDouble => 'Double tap';

  @override
  String get controlsOriginal => 'Use original binding';

  @override
  String get controlsReplace => 'Replace this shortcut on both sides?';

  @override
  String get controlsApply => 'Replace';

  @override
  String get controlsReplay => 'Replay first audio track';

  @override
  String get boardWidth => 'Stroke width';

  @override
  String get boardPosition => 'Toolbar position';

  @override
  String get boardLeft => 'Left';

  @override
  String get boardRight => 'Right';

  @override
  String get boardOpen => 'Whiteboard';

  @override
  String get boardHide => 'Hide whiteboard';

  @override
  String get boardPen => 'Pen color';

  @override
  String get boardErase => 'Eraser';

  @override
  String get boardUndo => 'Undo stroke';

  @override
  String get boardRedo => 'Redo stroke';

  @override
  String get boardClear => 'Clear whiteboard';

  @override
  String get boardStylus => 'Stylus only';

  @override
  String get boardSave => 'Save drawing as PNG';

  @override
  String get boardFailed => 'Could not save the drawing.';

  @override
  String get boardBlue => 'Blue';

  @override
  String get boardRed => 'Red';

  @override
  String get boardGreen => 'Green';

  @override
  String get sharedOpenFailed => 'Could not open the browser.';

  @override
  String get sharedDownloadHelp =>
      'Download a shared deck in your browser, then select the saved .apkg file here.';

  @override
  String get maskRectangle => 'Rectangle';

  @override
  String get maskPolygonHelp =>
      'Tap at least three corners in order, then save.';

  @override
  String get maskTransform => 'Transform image';

  @override
  String get maskClockwise => 'Rotate clockwise';

  @override
  String get maskHorizontal => 'Flip horizontally';

  @override
  String get maskVertical => 'Flip vertically';

  @override
  String get maskTrim => 'Crop to all masks';

  @override
  String get maskEdit => 'Edit masks';

  @override
  String get maskNext => 'Next mask';

  @override
  String get maskResize => 'Resize mask';

  @override
  String get maskUndo => 'Undo';

  @override
  String get maskRedo => 'Redo';

  @override
  String get maskEllipse => 'Ellipse';

  @override
  String get maskPolygon => 'Polygon';

  @override
  String get maskText => 'Text';

  @override
  String get maskGroup => 'Card group';

  @override
  String get maskError =>
      'Select a readable image and supported masks. The draft was left unchanged.';

  @override
  String get templateLocate => 'Show template error';

  @override
  String get templateRenderFailed =>
      'Preview unavailable. Check the sample note and template support.';

  @override
  String get templateLive => 'Live preview';

  @override
  String get templateSyntax =>
      'Check the highlighted template tag and its matching delimiter.';

  @override
  String get reviewerBack => '前へ';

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
  String get collectionOpenFailed => 'コレクションを開けませんでした';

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
  String get backupWebSummary => 'Browser-local collection snapshots';

  @override
  String get portableNotice =>
      'Unencrypted backups include media. Restore .ankibackup (128 MiB) or schema 18 .colpkg (64 MiB, 16 MiB per media file). Restoring replaces the entire profile collection and media.';

  @override
  String get csvPreviewTitle => 'Import CSV';

  @override
  String get csvPreviewDelimiter => 'Delimiter';

  @override
  String get csvPreviewTab => 'Tab';

  @override
  String get csvPreviewComma => 'Comma';

  @override
  String get csvPreviewSemicolon => 'Semicolon';

  @override
  String get csvPreviewPipe => 'Pipe';

  @override
  String get csvPreviewColon => 'Colon';

  @override
  String get csvPreviewSpace => 'Space';

  @override
  String csvPreviewPreviewError(Object error) {
    return 'Could not preview this delimiter: $error';
  }

  @override
  String get csvPreviewDuplicates => 'Duplicate notes';

  @override
  String get csvPreviewUpdate => 'Update existing notes';

  @override
  String get csvPreviewKeep => 'Keep existing notes';

  @override
  String get csvPreviewDuplicate => 'Import as duplicates';

  @override
  String get csvPreviewDeckId => 'Destination deck ID';

  @override
  String get csvPreviewNoteTypeId => 'Note type ID';

  @override
  String get csvPreviewFields => 'Field columns (1-based, comma separated)';

  @override
  String get csvPreviewUnmapped => 'Use 0 for an unmapped field.';

  @override
  String get csvPreviewSubmit => 'Import';

  @override
  String get csvDeckColumn => 'Deck (per row)';

  @override
  String get csvTypeColumn => 'Note type (per row)';

  @override
  String csvColumns(String labels) {
    return 'Columns: $labels';
  }

  @override
  String csvDestinationError(int row) {
    return 'Check the deck, note type and field mapping for CSV row $row.';
  }

  @override
  String get coreReplaceTitle => 'Replace collection?';

  @override
  String get coreReplaceWarning =>
      'This replaces the active collection. Wait for Anki Core to finish. If the import fails, some media files may already have changed.';

  @override
  String get coreReplaceAction => 'Replace';

  @override
  String get packageUnsupported => 'This device cannot import Anki packages.';

  @override
  String get restoreCollectionHint =>
      'To replace the collection, open Backup history and choose Restore from file.';

  @override
  String importDeckConflict(int row, String deck) {
    return 'Row $row targets $deck. Remove the conflicting deck override in the card template before importing.';
  }

  @override
  String get packageRecovery =>
      'The collection is closed. Reload when browser storage is available to reopen it.';

  @override
  String get packageLimitCards =>
      'APKG limit: 200,000 cards. Reduce the count or split the export.';

  @override
  String get packageLimitNotes =>
      'APKG limit: 100,000 notes. Reduce the count or split the export.';

  @override
  String get packageLimitDecks =>
      'APKG limit: 10,000 decks. Reduce the count or split the export.';

  @override
  String get packageLimitTypes =>
      'APKG limit: 100 note types. Reduce the count or split the export.';

  @override
  String get packageLimitTags =>
      'APKG limit: 500,000 tags. Reduce the count or split the export.';

  @override
  String get packageLimitNoteTags =>
      'APKG limit: 10,000 tags per note. Reduce the count or split the export.';

  @override
  String get packageLimitFields =>
      'APKG limit: 200 fields and 200 templates across the entire package. Reduce the count or split the export.';

  @override
  String get packageEntries =>
      'Packages support 2,048 entries, including up to 2,044 media files in modern packages. Reduce the media count or use a portable backup.';

  @override
  String get packageCapacity =>
      'Check available browser storage. The limits are 64 MiB for packages, 16 MiB per package media file and 128 MiB for portable backups.';

  @override
  String get packageScheduling =>
      'Restore a full COLPKG to keep scheduling and history, or export the deck without scheduling.';

  @override
  String get packageDecks =>
      'Create matching normal decks before importing. Cards of one note must stay in one deck.';

  @override
  String get packageTypes =>
      'Create matching note types with the same field order and templates before importing.';

  @override
  String get packageInvalid =>
      'Check the backup format and integrity. Only schema 18 packages are supported.';

  @override
  String get packageConflict =>
      'Package media would overwrite an existing file. Resolve the name conflict and try again.';

  @override
  String get packageSize => 'APKG files are limited to 64 MiB.';

  @override
  String get downloadColpkg => 'Download Anki collection (.colpkg)';

  @override
  String get portableDownload => 'Download with media';

  @override
  String get portableImport => 'Restore from file';

  @override
  String get portableReplace =>
      'Replace this profile’s collection and media? Unsaved changes will be lost. Only open a trusted backup.';

  @override
  String get backupWebNotice =>
      'Snapshots stay in this browser profile. Regular snapshots omit media. Browser storage limits apply. Download a backup with media and keep it outside this browser.';

  @override
  String get backupCreateNow => 'Create backup now';

  @override
  String get backupHistoryEmpty => 'No backups found for this profile.';

  @override
  String backupHistoryLoadFailed(Object error) {
    return 'Could not load backups: $error';
  }

  @override
  String get backupCreated => 'Backup created';

  @override
  String get backupSkipped =>
      'No backup was created; the latest backup is still current.';

  @override
  String backupCreateFailed(Object error) {
    return 'Could not create backup: $error';
  }

  @override
  String get backupRestoreConfirmTitle => 'Restore backup?';

  @override
  String backupRestoreConfirmBody(Object date, Object name) {
    return 'Restore $name from $date? This no-media backup replaces the collection\'s current data.';
  }

  @override
  String get backupRestoreAction => 'Restore';

  @override
  String get backupRestoreSuccess => 'Backup restored';

  @override
  String backupRestoreFailed(Object error) {
    return 'Could not restore backup: $error';
  }

  @override
  String backupFileSize(Object date, Object size) {
    return '$size · $date';
  }

  @override
  String get collectionDefaultDeck => 'デフォルト';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => '基本 (裏表反転カード付き)';

  @override
  String get collectionBasicOptionalReversed => '基本 (裏表反転カード追加可能)';

  @override
  String get collectionCloze => '穴埋め問題';

  @override
  String get collectionFront => '表面';

  @override
  String get collectionBack => '裏面';

  @override
  String get collectionAddReverse => '任意の入力で反転カード追加';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => '裏面追記';

  @override
  String get collectionComments => 'コメント';

  @override
  String get collectionCardOne => 'カード 1';

  @override
  String get collectionCardTwo => 'カード 2';

  @override
  String get collectionImageOcclusion => '画像穴埋め問題';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => '画像';

  @override
  String get collectionHeader => 'ヘッダー';

  @override
  String get collectionToggleMasks => '他マスクの 表示 / 非表示 を切り替え';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => '設定';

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
  String get preferencesGeneral => '全般';

  @override
  String get preferencesTheme => 'テーマ';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'ライトブルー';

  @override
  String get preferencesThemeDark => 'ダークグレー';

  @override
  String get preferencesLanguage => '言語';

  @override
  String get preferencesLanguageSystem => 'システム言語';

  @override
  String get preferencesAccessibility => 'アクセシビリティ';

  @override
  String get preferencesBrowser => 'AnkiDroid検索';

  @override
  String get preferencesBrowserFontSize => 'カードブラウザのフォントサイズ';

  @override
  String get preferencesShowBrowserMediaFilenames => 'リストにファイル名も表示';

  @override
  String get preferencesControls => '操作';

  @override
  String get preferencesGestures => 'ジェスチャーを有効にする';

  @override
  String get preferencesGesturesSummary => '回答やカード編集などの操作にジェスチャーを割り当てます';

  @override
  String get preferencesReviewer => '学習画面';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => '解答表示ボタン・回答ボタンを表示';

  @override
  String get preferencesHideHardAndEasy => '「難しい」ボタンと「簡単」ボタンを隠す';

  @override
  String get preferencesCenterVertically => '上下方向の中央寄せ';

  @override
  String get preferencesAnswerButtonPosition => '解答表示ボタン・回答ボタンの位置';

  @override
  String get preferencesPositionTop => 'カードの上側';

  @override
  String get preferencesPositionBottom => 'カードの下側';

  @override
  String get preferencesPositionHidden => '表示しない';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'タップを９種類にする';

  @override
  String get preferencesCornerGesturesSummary =>
      'カード画面内を縦３ × 横３の９エリアに区別して各エリアにタップジェスチャーを割り当てられます';

  @override
  String get preferencesSwipeSensitivity => 'スワイプ感度';

  @override
  String get preferencesDoubleTapTimeout => '連続タップの最短間隔';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'プロファイル';

  @override
  String get switchProfileTitle => 'プロファイルを切り替える';

  @override
  String get addProfile => 'プロファイルを追加';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => '追加';

  @override
  String get deckPickerAdd => '追加';

  @override
  String get save => '保存';

  @override
  String get cardTemplateEditorTitle => 'カードタイプ';

  @override
  String get cardTemplate => 'テンプレート';

  @override
  String get cardTemplateFrontTab => '表面';

  @override
  String get cardTemplateBackTab => '裏面';

  @override
  String get cardTemplateStylingTab => 'スタイル';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'フィールドを挿入';

  @override
  String get cardTemplateRestoreStock => 'Restore stock templates';

  @override
  String get cardTemplateRestoreStockConfirm =>
      'Restore the original stock templates?';

  @override
  String get previewMediaUnavailable => 'Some media cannot be played here.';

  @override
  String get reviewScriptUnavailable =>
      'Card scripts do not run during review.';

  @override
  String get previewScriptWarning =>
      'This preview runs JavaScript and may load external content. Only open content you trust.';

  @override
  String get previewAllowScript => 'Run this preview';

  @override
  String get templateOverrides => 'Deck and browser formats';

  @override
  String get templateTarget => 'Deck for new cards';

  @override
  String get templateBrowserHelp =>
      'Browser only. Leave a side blank to use the regular template.';

  @override
  String get cardTemplateQuestion => '表面のテンプレート';

  @override
  String get cardTemplateAnswer => '裏面のテンプレート';

  @override
  String get cardTemplateCss => 'スタイル';

  @override
  String get cardTemplateSaved => '変更を保存しました。';

  @override
  String get cardTemplateDiscardTitle => '変更を破棄しますか？';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => '破棄';

  @override
  String get editCardTemplates => 'カードを編集';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'キャンセル';

  @override
  String get deckPickerCancel => 'キャンセル';

  @override
  String get rename => '名前を変更';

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
  String get close => '閉じる';

  @override
  String get bridgeHint =>
      'Same-origin snapshot bridge. This replaces entire collections and media without merging changes. Use a separate bridge for each profile.';

  @override
  String get bridgeUpload => 'Upload snapshot';

  @override
  String get bridgeDownload => 'Download snapshot';

  @override
  String get bridgeToken => 'Bridge access token';

  @override
  String get bridgeOverwrite =>
      'Send this collection and its media to the bridge and replace its current snapshot?';

  @override
  String get bridgeReplace =>
      'Back up this profile locally, then replace its collection and media with the downloaded snapshot?';

  @override
  String get bridgeDone => 'Snapshot transfer completed.';

  @override
  String get bridgeFailed =>
      'Transfer could not be verified. Check the token, storage and remote version before retrying.';

  @override
  String get privateSyncSaved =>
      'A session is saved. Sync to connect, or forget it to change servers.';

  @override
  String get privateSyncTitle => 'Self-hosted sync';

  @override
  String get privateSyncHint =>
      'Enter a server you trust. Do not enter AnkiWeb credentials. Full transfers require a local backup.';

  @override
  String get privateSyncServer => 'Server URL';

  @override
  String get privateSyncBackupFailed => 'Backup failed. No transfer started.';

  @override
  String get deckPickerTitle => 'デッキ';

  @override
  String get deckPickerSyncAccount => 'アカウントの設定と同期';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'デッキ';

  @override
  String get searchDecks => 'デッキ名を検索';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => '閉じる';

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
  String get addReminder => 'リマインダーを追加';

  @override
  String get editReminder => '学習リマインダーを編集';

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
  String get addDeckReminder => 'リマインダーを追加';

  @override
  String get addAllDecksReminder => 'リマインダーを追加';

  @override
  String get reminderSavedScheduled =>
      'Reminder saved. Delivery depends on the notification settings shown here.';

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
  String get reviewReminderWebUnavailable =>
      'Keep this tab open and allow browser notifications. Reminders are checked when you return.';

  @override
  String get reviewReminderLinuxUnavailable =>
      'Reminders are checked while the app is open and when you return. The system must allow notifications.';

  @override
  String get studyHistory =>
      'Estimated removals from automatic backups. Manual and legacy copies are protected. Actual results depend on the next backup date.';

  @override
  String get studyDelete => 'Delete listed automatic snapshots';

  @override
  String get studyDeleteWarning =>
      'This permanently deletes only the listed automatic snapshots. The latest automatic snapshot will be checked again.';

  @override
  String get studySettings => 'Study and backup settings';

  @override
  String get studyRollover => 'Start of day (local hour, 0–23)';

  @override
  String get studyAhead => 'Learn ahead (seconds)';

  @override
  String get studyLimit => 'Session time limit (seconds, 0 disables)';

  @override
  String get studyInterval => 'Minimum backup interval (minutes)';

  @override
  String get studyDaily => 'Daily backups to keep';

  @override
  String get studyWeekly => 'Weekly backups to keep';

  @override
  String get studyMonthly => 'Monthly backups to keep';

  @override
  String get studyWebHours => 'Automatic snapshot interval (hours, 0 disables)';

  @override
  String get studyWebDays => 'Review snapshots older than (days)';

  @override
  String get studyWebHelp =>
      'Browser snapshots run when opening the collection. The retention preview excludes manual backups and protects the newest automatic snapshot. Nothing is deleted automatically.';

  @override
  String get studyPrune => 'Allow automatic cleanup for this profile';

  @override
  String get studyCoreHelp =>
      'Only automatic backups made with cleanup enabled are eligible. Core applies the limits on a later backup while enabled. With cleanup off, copies accumulate and use disk space.';

  @override
  String get studyPreview => 'Preview backup retention';

  @override
  String get studyConfirm => 'Confirm change';

  @override
  String get studyEmpty => 'No automatic snapshots are eligible.';

  @override
  String get studyClock =>
      'Day boundaries follow collection scheduling. Time limits apply to the next review session.';

  @override
  String get reviewReminderWindowsUnavailable =>
      'Reminders are checked while the app is open and when you return. The system must allow notifications.';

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
  String get checkDatabase => 'データベースをチェック';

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
  String get databaseCheckProgressTitle => 'データベースをチェック';

  @override
  String get databaseCheckStageIntegrity => 'コレクションをチェック中...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'カードをチェック中...';

  @override
  String get databaseCheckStageNotes => 'ノートをチェック中...';

  @override
  String get databaseCheckStageHistory => '履歴をチェック中...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'データベースを再構築し最適化しました。';

  @override
  String get databaseCheckCorrupt => 'コレクションが壊れています。マニュアルをご覧ください。';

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
    return '無効なプロパティを持っている$count枚のカードを修正しました。';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    return '以前学習した$count枚のカードの情報を整理・補完（直近の学習日時の情報を、学習履歴を参照してカードに直接記録）しました。';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    return 'ノートのないカードを$count枚削除しました。';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '見つからないデッキを$count個修正しました。',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '正しくないフィールド数をもつ$count個のノートを修正しました。',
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
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'テンプレートのないカードを$count枚削除しました。',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    return 'テンプレートがない$count枚のカードを削除しました。';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '無効なプロパティをもつ$count個のエントリーを修正しました。',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '無効なutf8の文字が含まれる$count個のノートを修正しました。',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '未来の日時のタイムスタンプを持つ$count個のオブジェクトを修正しました。',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => '統計';

  @override
  String get statisticsDecks => 'デッキ';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      '「ツール」→「データベースをチェック」機能を使用した後、再度お試しください。';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => '学習開始';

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
  String get newCards => '新規';

  @override
  String get learningCards => '習得中';

  @override
  String get reviewCards => '期日到来済';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => '共有デッキをダウンロード';

  @override
  String get createDeck => 'デッキを作成';

  @override
  String get createFilteredDeck => 'フィルターデッキを作成';

  @override
  String get create => '作成';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => '新しい名前:';

  @override
  String get deckNameExists => 'この名前のデッキがすでに存在します';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => '前回表示日時が古い順';

  @override
  String get filteredDeckOrderRandom => 'ランダム';

  @override
  String get filteredDeckOrderIntervalsAscending => '間隔が小さい順';

  @override
  String get filteredDeckOrderIntervalsDescending => '間隔が大きい順';

  @override
  String get filteredDeckOrderLapses => '復習での忘却回数が多い順';

  @override
  String get filteredDeckOrderAdded => '追加した順';

  @override
  String get filteredDeckOrderDue => '期日到来済';

  @override
  String get filteredDeckOrderReverseAdded => '追加日時が新しい順（「追加した順」の逆順）';

  @override
  String get filteredDeckOrderRetrievabilityAscending => '正答可能性が低い順';

  @override
  String get filteredDeckOrderRetrievabilityDescending => '正答可能性が高い順';

  @override
  String get filteredDeckOrderRelativeOverdueness => '期日超過の割合が大きい順';

  @override
  String get filter => 'フィルター';

  @override
  String get search => '検索';

  @override
  String get limitTo => '最大';

  @override
  String get cardsSelectedBy => '枚を、次の順に抜き出す:';

  @override
  String get orderAdded => '追加した順';

  @override
  String get orderDue => '復習期日が古い順';

  @override
  String get orderRandom => 'ランダム';

  @override
  String get enableSecondFilter => '２つめのフィルターを有効にする';

  @override
  String get secondSearch => 'フィルター２';

  @override
  String get secondLimit => '最大';

  @override
  String get options => 'オプション';

  @override
  String get rescheduleCards => 'このフィルターデッキでの回答に基づいて、カードをスケジュールし直す';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'このデッキが空でも作成/更新';

  @override
  String get build => '作成';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'ノートの追加';

  @override
  String get browseCards => 'カードをブラウザで表示';

  @override
  String get rebuildFilteredDeck => '再構築';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'デッキ名の変更';

  @override
  String get createSubdeck => 'サブデッキを作成';

  @override
  String get deckOptions => 'デッキオプション';

  @override
  String get deckOptionsNewLimit => '一日の新規カード導入枚数の上限';

  @override
  String get deckOptionsReviewLimit => '一日の復習枚数の上限';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => '一日の新規カード導入枚数の上限';

  @override
  String get deckOptionsReviewDeckLimit => '一日の復習枚数の上限';

  @override
  String get deckOptionsNewTodayLimit => '一日の新規カード導入枚数の上限';

  @override
  String get deckOptionsReviewTodayLimit => '一日の復習枚数の上限';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit => '復習枚数の上限に関係なく新規カードを導入する';

  @override
  String get deckOptionsApplyAllParentLimits => '上限をメインデッキから適用';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => '目標正答率';

  @override
  String get deckOptionsIgnoreBeforeDate => '指定日より前の復習を無視';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'このオプションがオンの場合、FSRSパラメータ値を最適化する際、指定日より前に復習したことのあるカードを無視します。\n\nこの設定は、インポートしたデッキに他の人の復習履歴が含まれている場合や、あなたが回答ボタンを選ぶ際の方針が以前と今とでは異なるという場合に適しています。';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange => 'パラメータ変更の際に既存のスケジュールも変更';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      '目標正答率によっては、各カードの復習間隔が大幅に短縮され、大量のカードが復習期日に到達済みになる（＝現在の課題が急増する）可能性があるため、初めてSM2スケジューラーからFSRSに切り替える際にこのオプションをオンにすることはおすすめしません。\n\nまた、このオプションを使用するたびに、カード情報に変更履歴が追加され、コレクションのサイズが増加するため、頻繁な使用もおすすめしません。';

  @override
  String get deckOptionsLearningStepsTitle => '習得ステップ';

  @override
  String get deckOptionsLearningStepsDescription =>
      '１個以上のステップ（※）を、各ステップの間に半角スペースをはさんで入力します。\n\n※ステップ：前の学習から一定の間隔をあけた習得学習（または再習得学習）のスケジュール。例えば「`10m`」は、「前の学習から10分（minutes）経過してから表示する」という意味。\n\n新規カードがあらかじめ最初のステップにある状態から習得学習を開始します。この最初のステップの間隔は、新規カードまたは習得中カードの学習で「`もう一度`」ボタンを押した場合に使用されます。デフォルトでは1分となっています。\n\n最初のステップで「`正解`」ボタンを押すと、2番目のステップに進みます。デフォルトではこのステップの間隔は10分となっており、10分経過後にカードが再び表示されるようスケジュールが組まれます。\n\nすべてのステップで`正解`すると、そのカードは`復習カード`となり、別の日に復習のため表示されるようスケジュールが組まれます。\n\nステップの間隔は、分（例：`1m`）や日数（例：`2d`）で指定するのが一般的ですが、時間（例：`1h`）や秒（例：`30s`）で指定することも可能です。';

  @override
  String get deckOptionsLearningStepsRevert => 'この設定をデフォルトに戻す';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      '習得ステップ修了後の最初の復習間隔は、最後の習得ステップの間隔より長くする（少なくとも同じにする）ことをお勧めします。';

  @override
  String get deckOptionsGraduatingIntervalGood => '習得ステップ修了後の最初の復習間隔（日）';

  @override
  String get deckOptionsGraduatingIntervalEasy => '「簡単」と回答後の最初の復習間隔（日）';

  @override
  String get deckOptionsGraduatingIntervalRevert => 'この設定をデフォルトに戻す';

  @override
  String get deckOptionsBurySiblingsTitle => '兄弟カードの非表示';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Siblings are other cards from the same note (eg forward/reverse cards, or\nother cloze deletions from the same text).\n\nWhen this option is off, multiple cards from the same note may be seen on the same\nday. When enabled, Anki will automatically *bury* siblings, hiding them until the next\nday. This option allows you to choose which kinds of cards may be buried when you answer\none of their siblings.\n\nWhen using the V3 scheduler, interday learning cards can also be buried. Interday\nlearning cards are cards with a current learning step of one or more days.';

  @override
  String get deckOptionsBurySiblingsRevert => 'この設定をデフォルトに戻す';

  @override
  String get deckOptionsBuryNew => '兄弟関係の新規カードを同じ日に表示しない';

  @override
  String get deckOptionsBuryNewDescription => '関連する新規カードを今日は非表示にする';

  @override
  String get deckOptionsBuryReviews => '兄弟関係の復習カードを同じ日に表示しない';

  @override
  String get deckOptionsBuryReviewsDescription => '関連する復習カードを今日は非表示にする';

  @override
  String get deckOptionsBuryInterdayLearning =>
      '兄弟関係の習得中カードで、ステップが日をまたいでいる場合は、同じ日に表示しない';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      '学習したカードと兄弟関係のカード（※）があり、そのカードが`習得中`カードである場合、そのカードの現時点のステップの間隔が日をまたいでいる場合（つまり、ステップの間隔が比較的大きいので、学習タイミングを遅らせる影響が比較的小さい場合）は、同じ日には表示を行わず、翌日から表示を再開します。\n\n※ 兄弟関係のカード：同じノートから作られたカード。例えば、裏表反転カード。';

  @override
  String get deckOptionsAudioTitle => '音声';

  @override
  String get deckOptionsAudioRevert => 'この設定をデフォルトに戻す';

  @override
  String get deckOptionsDisableAutoplay => '音声を自動再生しない';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'このオプションがオンの場合、カードの質問側・解答側それぞれを表示したタイミングでの音声の自動再生を行いません。この場合でも、メニューボタンで「音声を再生」アクションを選択すれば、自由なタイミングで音声を再生することができます。';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      '解答側を表示後の「音声を再生」アクションでは、質問側を再生しない';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'カードの解答側（裏面）をすでに表示した後に「音声を再生」アクションを選択した場合に、質問側（表面）の音声ファイルも再生するのかどうかを設定します。';

  @override
  String get deckOptionsTimerTitle => 'タイマー';

  @override
  String get deckOptionsTimerRevert => 'この設定をデフォルトに戻す';

  @override
  String get deckOptionsMaximumAnswerSeconds => '最長回答秒数';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'カード学習に要した時間として記録する１件の回答の最長秒数。\n\nこの秒数を超えた場合（例えば、カード学習の途中でスクリーンから離れた場合など）、ここで設定した最長秒数がそのカードの回答に要した時間として記録されます。\n\n「回答タイマーを表示する」オプションがオンの場合、この秒数に達するとタイマーのカウントアップが停止します。';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      '回答時間を短く保つほうが、効率的な学習スケジュール作成に役立ちます。';

  @override
  String get deckOptionsShowAnswerTimer => '回答タイマーを表示する';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'カード学習画面に、表示中のカードの回答秒数をカウントするタイマーを表示します。';

  @override
  String get deckOptionsStopTimerOnAnswer => '解答を表示したときに、タイマーのカウントを停止する';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      '解答側を表示した時点でタイマーのカウントアップを停止するか、それとも続行するかを設定します。\nこの設定はあくまでタイマーのカウント表示についてのものであり、カードへの回答秒数についての統計には影響しません。つまり、タイマーのカウントアップを停止した場合でも、その後、回答ボタンを押すまでの秒数は引き続き計測されます。';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      '「簡単」と回答後の最初の復習間隔は、習得ステップ修了後の最初の復習間隔より長くする（少なくとも同じにする）ことをお勧めします。';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'FSRSオプションがオンの場合、1日以上の間隔のステップは推奨されません。';

  @override
  String get deckOptionsLapsesTitle => '回';

  @override
  String get deckOptionsRelearningSteps => '再習得ステップ';

  @override
  String get deckOptionsMinimumLapseInterval => '復習再開時の復習間隔の下限（日）';

  @override
  String get deckOptionsLeechThreshold => '苦戦カードと判定する、復習での忘却回数';

  @override
  String get deckOptionsLeechAction => '苦戦カードへの処置';

  @override
  String get deckOptionsLeechSuspendCard => 'カードを休止';

  @override
  String get deckOptionsLeechTagOnly => 'タグを付けるだけ';

  @override
  String get deckOptionsLapseSettingsRevert => 'この設定をデフォルトに戻す';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'FSRSオプションがオンの場合、1日以上の間隔のステップは推奨されません。';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      '復習再開時の復習間隔の下限は、最後の再習得ステップの間隔より長くする（少なくとも同じにする）ことをお勧めします。';

  @override
  String get deckOptionsNewCardOrderTitle => '配置順序';

  @override
  String get deckOptionsNewCardOrderDue => '追加順';

  @override
  String get deckOptionsNewCardOrderRandom => 'ランダム';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      '現在ご利用中のV3スケジューラーでは、この設定を「追加順」のままにして、代わりに、「表示順序」カテゴリーの「新規カードを集める順序」オプションで順序を設定することをお勧めします。';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => '負担軽減日';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => '月曜日';

  @override
  String get deckOptionsEasyDayTuesday => '火曜日';

  @override
  String get deckOptionsEasyDayWednesday => '水曜日';

  @override
  String get deckOptionsEasyDayThursday => '木曜日';

  @override
  String get deckOptionsEasyDayFriday => '金曜日';

  @override
  String get deckOptionsEasyDaySaturday => '土曜日';

  @override
  String get incomingTitle => 'Open shared content?';

  @override
  String get incomingPaste => 'Paste table';

  @override
  String get incomingText => 'Paste tab-separated fields, one note per line.';

  @override
  String get incomingHint =>
      'Drop one deck or table here, or use Import to select a file.';

  @override
  String get incomingInvalid =>
      'Use one APKG, COLPKG, CSV, TSV or TXT file, or paste a table.';

  @override
  String get deckOptionsEasyDaySunday => '日曜日';

  @override
  String get deckOptionsEasyDayMinimum => '最小限';

  @override
  String get deckOptionsEasyDayReduced => '少なめ';

  @override
  String get deckOptionsEasyDayNormal => '標準';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      '少なくともどれか一つの曜日で「標準」を選択してください。（そうしないと、相対的に他の曜日の負担を軽くすることができません。）';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'FSRSについてのオプション「パラメータ変更の際に既存のスケジュールも変更」がオンになっていない場合、各カードの、すでに予定済みの期日は変更（再スケジュール）されません。';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'プリセット';

  @override
  String get deckOptionsFsrsThisDeckTab => 'このデッキ';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'すべてのﾌﾟﾘｾｯﾄで最適化して保存';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => 'すべてのﾌﾟﾘｾｯﾄで最適化して保存';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'FSRSパラメータ値を最適化';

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
      other: '復習履歴$reviews件の$percent%を読み込みました...',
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
    return '$total個中$current個目のプリセットを最適化しています...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews枚',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'FSRSパラメータ値を最適化';

  @override
  String get deckOptionsFsrsParameters => 'FSRSパラメータ';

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
  String get deckOptionsFsrsInvalidValues =>
      '入力されているFSRSパラメータが無効です。 デフォルトのパラメータを使用するには、空欄のままにしてください。';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck => '最適化を実行する際にFSRSパラメータの信頼性もチェック';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => '再試行';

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
  String get deckOptionsFsrsParamsOptimal =>
      'FSRSパラメータは、今のところ、このままの値が最適であると思われます。';

  @override
  String get deckOptionsFsrsNoReviews =>
      '該当する復習が見つかりません。今回FSRSパラメータを最適化したいデッキ（サブデッキを含む）すべてがこのプリセットを使用していることを確認してから、操作をやり直してください。';

  @override
  String get deckOptionsFsrsGoodFit =>
      '現在のFSRSパラメータは、あなた個人の記憶の推移に合わせて適切に調整されていると思われます。これは、あなた個人の記憶のこれまでの推移について、信頼性の高いデータが蓄積されていると判断されるためです。';

  @override
  String get deckOptionsFsrsBadFit =>
      'FSRSは今のところ、あなた個人の記憶の今後の推移について、信頼性の高い予測を行うことが困難です。これは、あなた個人の記憶のこれまでの推移について、信頼性の高いデータが蓄積されていると判断できないためです。\n\n【推奨事項】\n・カードの復習を始める前に、そのカードの内容を理解（習得）する。（カードの内容を理解（習得）していないうちは、そのカードの復習を始めない。）\n・回答ボタンを選択する際は、一貫した基準によって選択する。\n・回答「難しい」は、「正しい答えを思い出せたが、思い出すのが難しかった」場合に選択する。正しい答えを思い出せなかった場合には「難しい」ではなく「もう一度」を選択する。\n・「leech」（苦戦、習得困難）タグの付いたカードは、より記憶しやすい内容に改善するか、休止する\n\nこれらの推奨事項を行うと、通常は数か月後には、より信頼性の高いFSRSパラメータを利用できるようになります。';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => '評価';

  @override
  String get deckOptionsFsrsLegacyCancel => 'キャンセル';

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
      '該当する復習が見つかりません。今回FSRSパラメータを最適化したいデッキ（サブデッキを含む）すべてがこのプリセットを使用していることを確認してから、操作をやり直してください。';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData => 'この操作を行うために十分な数の復習履歴がありません。';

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
  String get deckQuestionAction => '質問表示時間経過後の自動アクション';

  @override
  String get deckAnswerAction => '解答表示時間経過後の自動アクション';

  @override
  String get deckSecondsToShowQuestion => '質問表示時間（秒）';

  @override
  String get deckSecondsToShowAnswer => '解答表示時間（秒）';

  @override
  String get deckWaitForAudio => '音声再生終了を待つ';

  @override
  String get deckAutoAdvanceShowAnswer => '解答を表示';

  @override
  String get deckAutoAdvanceShowReminder => 'リマインダーを表示';

  @override
  String get deckAutoAdvanceBuryCard => 'カードを今日は非表示';

  @override
  String get deckAutoAdvanceAnswerAgain => '回答 (もう一度)';

  @override
  String get deckAutoAdvanceAnswerGood => '回答 (正解)';

  @override
  String get deckAutoAdvanceAnswerHard => '回答 (難しい)';

  @override
  String get deckOptionsDiscardTitle => '変更を破棄しますか？';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => '破棄';

  @override
  String get customStudy => 'カスタム学習';

  @override
  String get exportDeck => 'デッキをエクスポート';

  @override
  String get exportDialogTitle => 'デッキをエクスポート';

  @override
  String get exportFormat => 'ファイルの形式';

  @override
  String get exportScope => 'デッキ';

  @override
  String get allDecks => 'すべてのデッキ';

  @override
  String get exportCollection => 'Anki コレクションパッケージ';

  @override
  String get exportApkg => 'Anki デッキパッケージ';

  @override
  String get exportNotes => 'テキストファイル形式のノート';

  @override
  String get exportCards => 'テキストファイル形式のカード';

  @override
  String get export => 'エクスポート';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'インポート';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'ファイルをインポート中...';

  @override
  String importComplete(String summary) {
    return 'Import complete: $summary';
  }

  @override
  String get collectionImportCommittedUnavailable =>
      'Import finished, but the collection could not reopen. Reopen it without importing again.';

  @override
  String get collectionImportReopen => 'Reopen collection';

  @override
  String get collectionImportReopenFailed =>
      'The imported collection still could not open. You can try reopening it again without importing.';

  @override
  String get importFailed =>
      'The file could not be imported. Check the file and try again.';

  @override
  String get importRetry => 'Choose file again';

  @override
  String get exportReadyTitle => 'エクスポートの準備完了';

  @override
  String get exportSave => '保存';

  @override
  String get exportShare => '共有';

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
  String get includeScheduling => 'スケジュール情報を含める';

  @override
  String get includeDeckConfigs => 'デッキのプリセットを含める';

  @override
  String get includeMedia => 'メディアファイルを含める';

  @override
  String get includeLegacy => 'Ankiの古いバージョンをサポート（処理時間およびデータサイズが増加）';

  @override
  String get includeHtml => 'HTMLとメディアの参照を含める';

  @override
  String get includeTags => 'タグを含める';

  @override
  String get includeDeckName => 'デッキ名を含める';

  @override
  String get includeNotetypeName => 'ノートタイプ名を含める';

  @override
  String get includeGuid => 'ユニークIDを含める';

  @override
  String get unbury => '非表示解除 / 休止解除';

  @override
  String get createShortcut => 'ショートカットを作成';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported => 'ホーム画面へのショートカットの追加が許可されませんでした';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'ショートカット追加のエラー: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'デッキ説明文を編集';

  @override
  String get deckDescriptionLabel => 'デッキ説明文';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => '説明を更新しました';

  @override
  String get deckDescriptionDiscardTitle => '変更を破棄しますか？';

  @override
  String get deckDescriptionDiscardMessage => '変更を破棄しますか？';

  @override
  String get deckDescriptionDiscard => '破棄';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'デッキを削除';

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
  String get browserSearchHint => '検索';

  @override
  String get browserManageColumns => 'リストの列を管理';

  @override
  String get browserColumnOptions => 'リストの列を管理';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'この列をブラウザのリストから除外';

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
  String get browserHistoryAllCards => 'すべて';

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
  String get browserHistoryClear => '検索した項目の履歴をすべて削除';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'コレクション全体';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'デッキ';

  @override
  String get browserFilterNoteTypes => 'ノートタイプ';

  @override
  String get browserFilterTags => 'タグ';

  @override
  String get browserFilterFlags => 'フラグ';

  @override
  String get browserFilterCardStates => 'カードの状態';

  @override
  String get browserFilterFlagNone => 'フラグなし';

  @override
  String get browserFilterFlagRed => 'レッド';

  @override
  String get browserFilterFlagOrange => 'オレンジ';

  @override
  String get browserFilterFlagGreen => 'グリーン';

  @override
  String get browserFilterFlagBlue => 'ブルー';

  @override
  String get browserFilterFlagPink => 'ピンク';

  @override
  String get browserFilterFlagTurquoise => 'ターコイズ';

  @override
  String get browserFilterFlagPurple => 'パープル';

  @override
  String get browserFilterCardStateNew => '新規';

  @override
  String get browserFilterCardStateLearning => '習得中';

  @override
  String get browserFilterCardStateReview => '復習';

  @override
  String get browserFilterCardStateBuried => '今日は非表示';

  @override
  String get browserFilterCardStateSuspended => '休止中';

  @override
  String get browserSaveSearch => '現在の検索条件を保存';

  @override
  String get browserSavedSearches => 'マイ検索条件';

  @override
  String get browserSavedSearchName => '現在の検索条件に付ける名前';

  @override
  String get browserSavedSearchDuplicate => '同じ名前がすでに存在します';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => '表面';

  @override
  String get browserColumnAnswer => '裏面';

  @override
  String get browserColumnSortField => 'ソートフィールド';

  @override
  String get browserColumnDeck => 'デッキ';

  @override
  String get browserColumnTags => 'タグ';

  @override
  String get browserColumnCards => 'カード';

  @override
  String get browserColumnCardType => 'カードタイプ';

  @override
  String get browserColumnNoteType => 'ノートタイプ';

  @override
  String get browserColumnDue => '期日到来済';

  @override
  String get browserColumnEase => '易しさ';

  @override
  String get browserColumnAverageEase => '易しさの平均値';

  @override
  String get browserColumnCardModified => 'カード更新日時';

  @override
  String get browserColumnCreated => 'ノート作成日時';

  @override
  String get browserColumnNoteModified => 'ノート更新日時';

  @override
  String get browserColumnInterval => '復習間隔';

  @override
  String get browserColumnAverageInterval => '復習間隔の平均';

  @override
  String get browserColumnLapses => '復習での忘却';

  @override
  String get browserColumnReviews => '学習画面';

  @override
  String get browserColumnFsrsDifficulty => '難度';

  @override
  String get browserColumnFsrsRetrievability => '正答可能性';

  @override
  String get browserColumnFsrsStability => '安定度';

  @override
  String get browserColumnOriginalPosition => '位置';

  @override
  String get browserDueFiltered => '(フィルター)';

  @override
  String get browserNew => '新規';

  @override
  String browserDueNew(int count) {
    return '新規#$count';
  }

  @override
  String get browserLearning => '(習得中)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount second';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count秒',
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
      other: '$count分',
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
      other: '$count時間',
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
      other: '$count日',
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
      other: '$countか月',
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
      other: '$count年',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'テーブル表示を切り替える（カード / ノート）';

  @override
  String get browserModeCards => 'カード';

  @override
  String get browserModeNotes => 'ノート';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => '学習開始';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => '質問表示時間が経過しました';

  @override
  String get reviewerAnswerReminder => '回答する時間になりました';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => '解答を表示';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => '録音';

  @override
  String get reviewerStopVoiceRecording => '停止';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => '再生';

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
  String get reviewerAgain => 'もう一度';

  @override
  String get reviewerHard => '難しい';

  @override
  String get reviewerGood => '正解';

  @override
  String get reviewerEasy => '簡単';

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
  String get reviewerTimeboxTitle => 'タイムボックスの時間です';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$durationで$reps枚のカードを学習しました',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes分',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => '続行';

  @override
  String get reviewerTimeboxFinish => '終了';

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
  String get browserPreviewMark => 'マークを付ける / 取りはずす';

  @override
  String get browserPreviewFlag => 'フラグを付ける / 取りはずす';

  @override
  String get browserPreviewEdit => 'ノートを編集';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'フラグなし';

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
  String get browserPreviewPrevious => '前へ';

  @override
  String get browserPreviewNext => '次へ';

  @override
  String get browserPreviewShowAnswer => '解答を表示';

  @override
  String get browserPreviewBackSideOnly => '背面（解答表示後の画面）のみに切り替え';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get browserPreview => 'プレビュー';

  @override
  String get browserEdit => '編集';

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
    return '$action を元に戻しました';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return '$action を元に戻す';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '$action をやり直す';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action を元に戻しました';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '$action をやり直す';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => '元に戻す';

  @override
  String get browserRedoBulkAction => 'やり直す';

  @override
  String get browserSuspend => '休止';

  @override
  String get browserBury => '今日は非表示';

  @override
  String get browserDelete => '削除';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => '表示順の選択';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => '使用中';

  @override
  String get browserSortOtherSection => '使用可能';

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
  String get editToolbar => 'Formatting toolbar';

  @override
  String get editBold => 'Bold';

  @override
  String get editItalic => 'Italic';

  @override
  String get editUnderline => 'Underline';

  @override
  String get controlsUndoFormatting => 'Undo formatting';

  @override
  String get noteEditorSticky => 'Keep this field for the next note';

  @override
  String get noteEditorTitle => 'ノートを編集';

  @override
  String get noteEditorAddTitle => 'ノートを追加';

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
  String get noteEditorSaving => 'ノートを保存しています';

  @override
  String get noteEditorSaved => 'ノートを保存しました';

  @override
  String get noteEditorManageTypes => 'ノートタイプを管理';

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
  String get noteEditorTags => 'タグ';

  @override
  String get noteEditorEditTags => 'タグを編集';

  @override
  String get noteEditorAddTag => 'タグを追加';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'この名前のタグがすでに存在します';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'タグを検索';

  @override
  String get noteEditorDeck => 'デッキ';

  @override
  String get mappingUnavailable =>
      'Changing an existing note type requires a native Anki Core collection.';

  @override
  String get mappingNone => 'No source';

  @override
  String get mappingFields => 'Fields';

  @override
  String get mappingCards => 'Card templates';

  @override
  String get mappingInvalid =>
      'Map the first field and use each source at most once.';

  @override
  String get mappingLoss =>
      'I understand that fields or cards and their history may be lost.';

  @override
  String get noteEditorNoteType => 'ノートタイプ';

  @override
  String get noteEditorChooseDeck => 'デッキを選択';

  @override
  String get noteEditorFilterDecks => 'デッキ名を検索';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => '最初のフィールドが空欄です。';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'ノートを追加できませんでした。画像上にマスクを一つも追加していないか、最初のフィールドが空です。';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      '穴埋め問題箇所を示す文字列は、穴埋め問題型のノートタイプでのみ機能します';

  @override
  String get noteEditorFieldNotCloze =>
      '穴埋め問題機能は「cloze:」（穴埋め問題）フィルターを使用しているフィールドでのみ使用できます。多くの場合、最初のフィールドがそれに該当します。';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => '完了';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'デッキを削除しています…';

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
  String get undoDeckDeletion => '元に戻す';

  @override
  String get redoDeckDeletion => 'やり直す';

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
  String get undoDeckUnbury => '元に戻す';

  @override
  String get redoDeckUnbury => 'やり直す';

  @override
  String get customStudyCardStateOrTag => 'カードの状態やタグを選んで学習する';

  @override
  String get customStudyNewCardsOnly => '新規カードのみ';

  @override
  String get customStudyDueCardsOnly => '課題 (期日・予定時刻が到来済み) のカードのみ';

  @override
  String get customStudyReviewCardsRandom => 'すべての復習カード（ランダムな順に抜き出す）';

  @override
  String get customStudyAllCardsRandom =>
      'すべてのカード（ランダムな順に抜き出す。回答は今後のスケジュールに影響なし）';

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
  String get reviewAhead => '先取りして復習する';

  @override
  String get reviewAheadDays => '先取りする日数';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => '忘却したカードを復習する';

  @override
  String get forgottenCardsDays => 'もう一度と回答したカードを復習: 直近';

  @override
  String get editCopy => 'Duplicate as new note';

  @override
  String get editCase => 'Change selected text';

  @override
  String get editUpper => 'Uppercase';

  @override
  String get editLower => 'Lowercase';

  @override
  String get editRevert => 'Undo case change';

  @override
  String get editSelect => 'Select plain text outside markup or media first.';

  @override
  String get batchMove => 'Move to deck';

  @override
  String get batchReorder => 'New card starting position';

  @override
  String get batchRemoveTag => 'Remove tag and child tags';

  @override
  String get batchResetWarning =>
      'Reset counts and progress and log this change?';

  @override
  String get batchExport => 'Export selected notes (JSON, no media)';

  @override
  String get batchDue => 'Set due date';

  @override
  String get batchGrade => 'Grade now';

  @override
  String get batchReplace => 'Find and replace';

  @override
  String get batchSearch => 'Find literal text (case sensitive)';

  @override
  String get batchTarget => 'Replace with';

  @override
  String get batchDays => 'Days from today (0–36500)';

  @override
  String get batchScope => 'Affected cards';

  @override
  String get batchNotes => 'Matching notes';

  @override
  String get batchReview => 'Preview changes';

  @override
  String get batchCommit => 'Apply changes';

  @override
  String get batchCore =>
      'Scheduling selected cards requires Anki Core. Open the collection on desktop or mobile.';

  @override
  String get batchHistory =>
      'Grading writes review history and changes scheduling.';

  @override
  String get batchLiteral =>
      'All fields, including HTML and media references. Other cards of matching notes may change.';

  @override
  String get previewNewCards => '新規カードをプレビューする';

  @override
  String get previewNewCardsDays => '新規カードのプレビュー: 追加日が過去';

  @override
  String get increaseTodaysNewLimit => '今日の新規カードの上限を上げる';

  @override
  String get increaseTodaysReviewLimit => '今日の復習カードの上限を上げる';

  @override
  String availableNewCards(String countString) {
    return '上乗せ可能な新規カード: $countString枚';
  }

  @override
  String availableReviewCards(String countString) {
    return '上乗せ可能な復習カード: $countString枚';
  }

  @override
  String inSubdecks(int count) {
    return '(サブデッキ内には$count)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards => '指定した条件に一致するカードはありませんでした。';

  @override
  String get day => 'day';

  @override
  String get days => '日後';

  @override
  String get fsrsSimulatorTitle => 'FSRSシミュレータ（実験的機能）';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen => '目標正答率ｺｽﾊﾟ比較ｼﾐｭﾚｰﾀ（実験的機能）';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => '学習予定期間（日）';

  @override
  String get fsrsSimulatorExtraCards => '新規カード追加枚数';

  @override
  String get fsrsSimulatorDesiredRetention => '目標正答率';

  @override
  String get fsrsSimulatorAdvanced => '高度な設定';

  @override
  String get fsrsSimulatorMaxInterval => '復習間隔の上限（日）';

  @override
  String get fsrsSimulatorIgnoreReviewLimit => '復習枚数の上限に関係なく新規カードを導入する';

  @override
  String get fsrsSimulatorSuspendLeeches => '「leech」（苦戦、習得困難）タグの付いたカードを休止する';

  @override
  String get fsrsSimulatorLeechThreshold => '苦戦カードと判定する、復習での忘却回数';

  @override
  String get fsrsSimulatorSmooth => 'グラフをスムーズにする';

  @override
  String get fsrsSimulatorEasyDays => '負担軽減日';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'ｼﾐｭﾚｰﾄ';

  @override
  String get fsrsSimulatorClearLast => '直近のｼﾐｭﾚｰﾄ結果を消去';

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
  String get fsrsSimulatorTime => '各日の学習時間';

  @override
  String get fsrsSimulatorMemorized => '記憶維持';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => '正答率';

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
  String get fsrsSimulatorReviewOrder => '復習カードを並べる順序';

  @override
  String get fsrsSimulatorOptimalRetention => '有益な目標正答率の下限を推定';

  @override
  String get fsrsSimulatorComputeOptimalRetention => '有益な目標正答率の下限を推定';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return '反復: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return '有益な目標正答率の下限: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      '現在、この値よりも低い値が「目標正答率」として設定されています。「目標正答率」をこの値以上に変更することをおすすめします。';

  @override
  String get fsrsSimulatorRetentionFailed => '有益な目標正答率の下限を推定できませんでした';

  @override
  String get fsrsReviewOrderDay => '期日超過日数が多い順→同日数はランダム';

  @override
  String get fsrsReviewOrderDayThenDeck => '期日超過日数が多い順→同日数はデッキの並び順';

  @override
  String get fsrsReviewOrderDeckThenDay => 'デッキ並び順→デッキ内は期日超過日数多い順';

  @override
  String get fsrsReviewOrderIntervalsAscending => '復習間隔が短い順';

  @override
  String get fsrsReviewOrderIntervalsDescending => '復習間隔が長い順';

  @override
  String get fsrsReviewOrderEaseAscending => '易しさが低い順';

  @override
  String get fsrsReviewOrderEaseDescending => '易しさが高い順';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => '正答可能性が低い順';

  @override
  String get fsrsReviewOrderRetrievabilityDescending => '正答可能性が高い順';

  @override
  String get fsrsReviewOrderRandom => 'ランダム（カード単位）';

  @override
  String get deckOptionsDisplayOrderTitle => '表示順序';

  @override
  String get deckOptionsNewGatherPriority => '新規カードを集める順序';

  @override
  String get deckOptionsGatherDeck => 'デッキの並び順（上から）';

  @override
  String get deckOptionsGatherDeckThenRandomNotes => 'デッキの並び順（上から）→ランダム（ノート単位）';

  @override
  String get deckOptionsGatherLowestPosition => '位置（新規カード番号）の昇順';

  @override
  String get deckOptionsGatherHighestPosition => '位置（新規カード番号）の降順';

  @override
  String get deckOptionsGatherRandomNotes => 'ランダム（ノート単位）';

  @override
  String get deckOptionsGatherRandomCards => 'ランダム（カード単位）';

  @override
  String get deckOptionsNewCardSortOrder => '集めた新規カードを並べる順序';

  @override
  String get deckOptionsSortTemplateThenGather => 'カードタイプ順';

  @override
  String get deckOptionsSortGather => '集めたときの順序';

  @override
  String get deckOptionsSortTemplateThenRandom => 'カードタイプ順→ランダム';

  @override
  String get deckOptionsSortRandomNoteThenTemplate => 'ランダム（ノート単位）→カードタイプ順';

  @override
  String get deckOptionsSortRandom => 'ランダム（カード単位）';

  @override
  String get deckOptionsNewReviewMix => '新規カード表示のタイミング';

  @override
  String get deckOptionsInterdayLearningMix =>
      '日をまたいだステップの習得中（再習得中）カード表示のタイミング';

  @override
  String get deckOptionsMixWithReviews => '復習と混ぜる';

  @override
  String get deckOptionsMixAfterReviews => '復習の後に表示';

  @override
  String get deckOptionsMixBeforeReviews => '復習の前に表示';

  @override
  String get deckOptionsReviewOrder => '復習カードを並べる順序';

  @override
  String get deckOptionsReviewDueDateThenRandom => '期日超過日数が多い順→同日数はランダム';

  @override
  String get deckOptionsReviewDueDateThenDeck => '期日超過日数が多い順→同日数はデッキの並び順';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'デッキ並び順→デッキ内は期日超過日数多い順';

  @override
  String get deckOptionsReviewIntervalsAscending => '復習間隔が短い順';

  @override
  String get deckOptionsReviewIntervalsDescending => '復習間隔が長い順';

  @override
  String get deckOptionsReviewEaseAscending => '易しさが低い順';

  @override
  String get deckOptionsReviewEaseDescending => '易しさが高い順';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => '難度が低い順';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => '難度が高い順';

  @override
  String get deckOptionsReviewRetrievabilityAscending => '正答可能性が低い順';

  @override
  String get deckOptionsReviewRetrievabilityDescending => '正答可能性が高い順';

  @override
  String get deckOptionsReviewRelativeOverdueness => '期日超過の割合が大きい順';

  @override
  String get deckOptionsReviewRandom => 'ランダム（カード単位）';

  @override
  String get deckOptionsReviewAdded => '追加した順';

  @override
  String get deckOptionsReviewReverseAdded => '追加日時が新しい順（「追加した順」の逆順）';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => '高度な設定';

  @override
  String get deckOptionsAdvancedRevert => 'この設定をデフォルトに戻す';

  @override
  String get deckOptionsCustomScheduling => 'カスタムスケジューリング';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'この設定はコレクション全体に一括で適用されます。ご自身の責任でご使用ください！';

  @override
  String get deckOptionsMaximumInterval => '復習間隔の上限（日）';

  @override
  String get deckOptionsHistoricalRetention => '履歴欠落期間の推定正答率';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      '復習履歴の一部が欠落している場合、FSRSはその部分を仮のデータで補足する必要があります。デフォルトでは、その期間の復習の正答率は90％だったと仮定します。もし、実際の正答率は90%とはかなり異なっていた（もっと高かった、またはもっと低かった）と思う場合は、このオプションの値を調整することで、その欠落部分をより実際に近いデータで補足することができます。\n\n復習履歴の一部が欠落する理由としては、次の２つが考えられます。\n\n(1) 「`指定日より前の復習を無視`」オプションによって復習履歴の一部を無視している\n\n(2) デバイスの空き容量を確保するために復習履歴を削除したか、別のSRSプログラムからデータをインポートしたことがある\n\n(2) は非常にまれなケースなので、(1) が該当していない場合は、おそらくこのオプションの値を調整する必要はないでしょう。';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      '復習カードが再び表示されるまでの日数の最大値。\n\n設定した上限に達した場合、そのカードの「`難しい`」「`正解`」「`簡単`」のいずれのボタンでも同じ日数が表示されることがあります。\n\nここでの設定日数を短くするほど、学習負荷がかかります。';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      '復習間隔の上限は、6か月（＝180日）以上の値にすることをおすすめします。';

  @override
  String get deckOptionsStartingEase => '復習開始時の「易しさ」〔復習間隔の前回比〕（倍）';

  @override
  String get deckOptionsStartingEaseDescription =>
      '習得ステップを修了した際にカードに設定される、復習間隔の広がり方を定める乗数。「易しさ」の初期値。\n\nデフォルトの値2.50の場合、習得ステップ修了後の最初の復習で「正解」と回答すると、そのカードの次の復習までの間隔は、その時の復習までの間隔の2.5倍となります。';

  @override
  String get deckOptionsEasyBonus => '復習で「簡単」と回答した場合のボーナス〔「正解」比〕（倍）';

  @override
  String get deckOptionsEasyBonusDescription =>
      '復習カードに「簡単」と回答した場合に、そのカードの復習間隔に追加して適用される乗数。';

  @override
  String get deckOptionsIntervalModifier => '復習間隔の一括調整（倍）';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'ここで設定する乗数はすべての復習に適用され、Ankiのスケジューリングの間隔をお好みに合わせて微調整することができます。この設定を変更する際にはマニュアルをご確認ください。';

  @override
  String get deckOptionsHardInterval => '復習で「難しい」と回答した場合の間隔〔前回比〕（倍）';

  @override
  String get deckOptionsHardIntervalDescription =>
      '復習カードに「難しい」と回答した場合に、復習間隔に適用される乗数。';

  @override
  String get deckOptionsNewInterval => '復習再開後の復習間隔〔前回復習比〕（倍）';

  @override
  String get deckOptionsNewIntervalDescription =>
      '復習カードに「もう一度」と回答した場合に、復習間隔に対して適用される乗数。';

  @override
  String get noteEditorSave => '保存';

  @override
  String get noteEditorCancel => 'キャンセル';

  @override
  String get noteEditorAdd => '追加';

  @override
  String get noteEditorDone => '確認';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'カード';

  @override
  String get cardInfoCardId => 'カード ID';

  @override
  String get cardInfoNoteId => 'ノート ID';

  @override
  String get cardInfoDeck => 'デッキ';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => '間隔';

  @override
  String get cardInfoReviews => '学習画面';

  @override
  String get cardInfoLapses => '復習での忘却回数';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'タグ';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'カード作成日';

  @override
  String get cardInfoFirstReview => '最初の学習日';

  @override
  String get cardInfoLatestReview => '直近の学習日';

  @override
  String get cardInfoDueDate => '期日';

  @override
  String get cardInfoStatsInterval => '間隔';

  @override
  String get cardInfoEase => '易しさ';

  @override
  String get cardInfoStatsReviews => '学習回数';

  @override
  String get cardInfoStatsLapses => '復習での忘却回数';

  @override
  String get cardInfoAverageTime => '平均回答時間';

  @override
  String get cardInfoTotalTime => '合計時間';

  @override
  String get cardInfoStatsType => 'カードタイプ';

  @override
  String get cardInfoNotetype => 'ノートタイプ';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => '評価';

  @override
  String get reviewReminderIosUnavailable =>
      'Daily alerts for all decks can run in the background. Deck and review conditions are checked while the app is open.';

  @override
  String get reminderRetryAfterTime =>
      'A reminder already ran today. Retry after the new reminder time to start tomorrow.';

  @override
  String get reviewReminderMacosUnavailable =>
      'Daily alerts for all decks can run in the background. Deck and review conditions are checked while the app is open.';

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
  String get mediaCheck => 'メディアをチェック';

  @override
  String get mediaCheckLoading => 'メディアをチェックしています…';

  @override
  String get mediaCheckFailed => 'Media Check could not be loaded.';

  @override
  String get mediaCheckUnavailable =>
      'Media checks are not available in this version. Use Anki on desktop or mobile to check for missing or unused files.';

  @override
  String get mediaCheckDynamicReferences => 'Unresolved media references';

  @override
  String get mediaCheckNoDynamic => 'No unresolved media references.';

  @override
  String get localNoCards => 'No matching cards.';

  @override
  String get localNoReviews => 'No reviews in this period.';

  @override
  String get mediaRestoreConflicts =>
      'Restore skips files with an existing or pending import of the same name. Those files stay in the trash.';

  @override
  String mediaTrashSelected(int count) {
    return 'Move the selected files to trash ($count)?';
  }

  @override
  String get mediaCheckLocalLimitations =>
      'Check static note, template and CSS references. Select files to move to recoverable trash. Unresolved references disable moves. Restore keeps existing files and skips name conflicts.';

  @override
  String get statisticsLocalLimitations =>
      'Local card counts and review history use the selected deck and search. The date range applies to reviews.';

  @override
  String get mediaCheckMissing => 'Missing files';

  @override
  String get mediaCheckUnused => 'Unused files';

  @override
  String get mediaCheckNoMissing => 'No missing media files.';

  @override
  String get mediaCheckNoUnused => 'No unused media files.';

  @override
  String get mediaCheckDeleteUnused => '使用なしﾌｧｲﾙを削除';

  @override
  String get mediaCheckConfirmTrash => 'どのカードにも使用されていないメディアファイルを削除します。よろしいですか？';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => '削除したファイルを復元する';

  @override
  String get mediaCheckEmptyTrash => 'ごみ箱を空にする';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => '欠落ﾌｧｲﾙ名記載ﾉｰﾄにﾀｸﾞ';

  @override
  String get mediaCheckMissingTag => 'missing-media';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'メディアをチェック';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => '今日';

  @override
  String get statisticsYesterday => '昨日';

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
  String get statisticsEaseGraph => '解答表示ボタン・回答ボタン';

  @override
  String get statisticsDifficultyGraph => '難度';

  @override
  String get statisticsRetrievabilityGraph => '正答可能性';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => '安定度';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => '範囲';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => '現在の負荷';

  @override
  String get statisticsGraphBacklog => '延滞込み';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => '昨日';

  @override
  String get statisticsPeriodWeek => '直近1週間';

  @override
  String get statisticsPeriodMonth => '直近1か月';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => '直近1年';

  @override
  String get statisticsPeriodAllTime => '全期間';

  @override
  String get statisticsTypeLearning => '習得中';

  @override
  String get statisticsTypeRelearning => '再習得中';

  @override
  String get statisticsTypeYoung => '復習 [未習熟期]';

  @override
  String get statisticsTypeMature => '復習 [習熟期]';

  @override
  String get statisticsTypeFiltered => 'フィルター抽出';

  @override
  String get statisticsHoursTotal => '合計';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => '回答成功';

  @override
  String get statisticsRetentionFailed => '回答失敗';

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
  String get statisticsSavePdf => 'PDFで保存';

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
  String get statisticsPrintYes => 'はい';

  @override
  String get statisticsPrintNo => 'いいえ';

  @override
  String get emptyCardsTitle => '白紙カード';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => '白紙カードはありません。';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => '白紙カードを削除';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => '削除中...';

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
