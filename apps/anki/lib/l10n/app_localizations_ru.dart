// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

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
  String get reviewerBack => 'Назад';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'Начать';

  @override
  String get tryAgain => 'Попробовать снова';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'Коллекция не открылась';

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
  String get collectionDefaultDeck => 'По умолчанию';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Простая (с обратной карточкой)';

  @override
  String get collectionBasicOptionalReversed =>
      'Простая (с обратной по выбору)';

  @override
  String get collectionCloze => 'Задание с пропусками';

  @override
  String get collectionFront => 'Front';

  @override
  String get collectionBack => 'Оборот';

  @override
  String get collectionAddReverse => 'Добавить обратную';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Дополнение оборота';

  @override
  String get collectionComments => 'Комментарии';

  @override
  String get collectionCardOne => 'Карточка 1';

  @override
  String get collectionCardTwo => 'Карточка 2';

  @override
  String get collectionImageOcclusion => 'Скрытие части изображений';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Изображение';

  @override
  String get collectionHeader => 'Заголовок';

  @override
  String get collectionToggleMasks => 'Переключить маски';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Настройки';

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
  String get preferencesGeneral => 'Общие';

  @override
  String get preferencesTheme => 'Тема';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Светлая';

  @override
  String get preferencesThemeDark => 'Тёмная';

  @override
  String get preferencesLanguage => 'Язык';

  @override
  String get preferencesLanguageSystem => 'Как в системе';

  @override
  String get preferencesAccessibility => 'Специальные возможности';

  @override
  String get preferencesBrowser => 'Список карточек';

  @override
  String get preferencesBrowserFontSize => 'Масштаб шрифта в списке карточек';

  @override
  String get preferencesShowBrowserMediaFilenames => 'Показывать имена файлов';

  @override
  String get preferencesControls => 'Управление';

  @override
  String get preferencesGestures => 'Включить жесты';

  @override
  String get preferencesGesturesSummary =>
      'Назначает жесты действиям вроде ответа и правки';

  @override
  String get preferencesReviewer => 'Экран обучения';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Показать кнопки ответа';

  @override
  String get preferencesHideHardAndEasy => 'Скрывать кнопки «Трудно» и «Легко»';

  @override
  String get preferencesCenterVertically => 'Выравнивать по центру';

  @override
  String get preferencesAnswerButtonPosition => 'Положение кнопок ответа';

  @override
  String get preferencesPositionTop => 'Сверху';

  @override
  String get preferencesPositionBottom => 'Снизу';

  @override
  String get preferencesPositionHidden => 'Нет';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9 зон касания';

  @override
  String get preferencesCornerGesturesSummary =>
      'Разрешить сенсорные жесты в углах экрана';

  @override
  String get preferencesSwipeSensitivity => 'Чувствительность смахивания';

  @override
  String get preferencesDoubleTapTimeout => 'Интервал двойного нажатия';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Профили';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Добавить профиль';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Добавить';

  @override
  String get deckPickerAdd => 'Добавить';

  @override
  String get save => 'Сохранить';

  @override
  String get cardTemplateEditorTitle => 'Типы карточек';

  @override
  String get cardTemplate => 'Шаблон';

  @override
  String get cardTemplateFrontTab => 'Вопрос';

  @override
  String get cardTemplateBackTab => 'Ответ';

  @override
  String get cardTemplateStylingTab => 'Таблица стилей';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Вставить поле';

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
  String get cardTemplateQuestion => 'Шаблон лица';

  @override
  String get cardTemplateAnswer => 'Шаблон оборота';

  @override
  String get cardTemplateCss => 'Таблица стилей';

  @override
  String get cardTemplateSaved => 'Изменения сохранены.';

  @override
  String get cardTemplateDiscardTitle => 'Отменить изменения?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Не сохранять';

  @override
  String get editCardTemplates => 'Править карточки';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Отменить';

  @override
  String get deckPickerCancel => 'Отменить';

  @override
  String get rename => 'Переименовать';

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
  String get close => 'Закрыть';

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
  String get deckPickerTitle => 'Колоды';

  @override
  String get deckPickerSyncAccount => 'Учётная запись синхронизации';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Колоды';

  @override
  String get searchDecks => 'Найти колоду';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Закрыть';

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
  String get addReminder => 'Добавить напоминание';

  @override
  String get editReminder => 'Редактировать напоминания о повторении';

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
  String get addDeckReminder => 'Добавить напоминание';

  @override
  String get addAllDecksReminder => 'Добавить напоминание';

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
  String get checkDatabase => 'Проверить базу данных';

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
  String get databaseCheckProgressTitle => 'Проверить базу данных';

  @override
  String get databaseCheckStageIntegrity => 'Коллекция проверяется...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Карточки проверяются...';

  @override
  String get databaseCheckStageNotes => 'Записи проверяются...';

  @override
  String get databaseCheckStageHistory => 'История проверяется...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'База данных перестроена и оптимизирована.';

  @override
  String get databaseCheckCorrupt =>
      'Файл коллекции повреждён. Пожалуйста, восстановите из автоматической резервной копии.';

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
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Исправлено $count карточек с неправильными свойствами.',
      many: 'Исправлено $count карточек с неправильными свойствами.',
      few: 'Исправлены $count карточки с неправильными свойствами.',
      one: 'Исправлена $count карточка с неправильными свойствами.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавлено время последнего повторения к $count карточкам.',
      many: 'Добавлено время последнего повторения к $count карточкам.',
      few: 'Добавлено время последнего повторения к $count карточкам.',
      one: 'Добавлено время последнего повторения к $count карточке.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалено $count карточек с отсутствующей записью.',
      many: 'Удалено $count карточек с отсутствующей записью.',
      few: 'Удалены $count карточки с отсутствующей записью.',
      one: 'Удалена $count карточка с отсутствующей записью.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Исправлено $count отсутствующих колод.',
      many: 'Исправлено $count отсутствующих колод.',
      few: 'Исправлены $count отсутствующие колоды.',
      one: 'Исправлена $count отсутствующая колода.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Исправлено $count записей с неверным числом полей.',
      many: 'Исправлено $count записей с неверным числом полей.',
      few: 'Исправлены $count записи с неверным числом полей.',
      one: 'Исправлена $count запись с неверным числом полей.',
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
      other: 'Удалено $count карточек с продублированным шаблоном.',
      many: 'Удалено $count карточек с продублированным шаблоном.',
      few: 'Удалены $count карточки с продублированным шаблоном.',
      one: 'Удалена $count карточка с продублированным шаблоном.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалено $count карточек с отсутствующим шаблоном.',
      many: 'Удалено $count карточек с отсутствующим шаблоном.',
      few: 'Удалены $count карточки с отсутствующим шаблоном.',
      one: 'Удалена $count карточка с отсутствующим шаблоном.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Исправлено $count карточек с неправильными свойствами.',
      many: 'Исправлено $count карточек с неправильными свойствами.',
      few: 'Исправлены $count карточки с неправильными свойствами.',
      one: 'Исправлена $count карточка с неправильными свойствами.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Исправлено $count записей с недопустимыми символами utf8.',
      many: 'Исправлено $count записей с недопустимыми символами utf8.',
      few: 'Исправлены $count записи с недопустимыми символами utf8.',
      one: 'Исправлена $count запись с недопустимыми символами utf8.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Исправлено $count объектов с метками времени из будущего.',
      many: 'Исправлено $count объектов с метками времени из будущего.',
      few: 'Исправлены $count объекта с метками времени из будущего.',
      one: 'Исправлен $count объект с метками времени из будущего.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Статистика';

  @override
  String get statisticsDecks => 'Колоды';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Воспользуйтесь Проверкой базы данных, затем попробуйте снова.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Учить';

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
  String get newCards => 'Новые';

  @override
  String get learningCards => 'Изучение';

  @override
  String get reviewCards => 'К просмотру';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Скачать колоды';

  @override
  String get createDeck => 'Создать колоду';

  @override
  String get createFilteredDeck => 'Создать фильтрованную колоду';

  @override
  String get create => 'Создать';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Новое название:';

  @override
  String get deckNameExists => 'Название уже существует';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Сначала просмотренные давно';

  @override
  String get filteredDeckOrderRandom => 'В случайном порядке';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Увеличивающиеся интервалы';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Сокращающиеся интервалы';

  @override
  String get filteredDeckOrderLapses => 'Самые забываемые';

  @override
  String get filteredDeckOrderAdded => 'В порядке добавления';

  @override
  String get filteredDeckOrderDue => 'К просмотру';

  @override
  String get filteredDeckOrderReverseAdded => 'Сначала последние добавленные';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'По возрастанию вспоминаемости';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'По убыванию вспоминаемости';

  @override
  String get filteredDeckOrderRelativeOverdueness =>
      'Относительная просроченность';

  @override
  String get filter => 'Фильтр';

  @override
  String get search => 'Поиск';

  @override
  String get limitTo => 'Ограничить до';

  @override
  String get cardsSelectedBy => 'карт, выбранных';

  @override
  String get orderAdded => 'В порядке добавления';

  @override
  String get orderDue => 'По расписанию повторения';

  @override
  String get orderRandom => 'В случайном порядке';

  @override
  String get enableSecondFilter => 'Активировать второй фильтр';

  @override
  String get secondSearch => 'Фильтр 2';

  @override
  String get secondLimit => 'Ограничить до';

  @override
  String get options => 'Параметры';

  @override
  String get rescheduleCards =>
      'Перепланировать карточки на основе моих ответов в этой колоде';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Создать/обновить эту колоду, даже если она пуста';

  @override
  String get build => 'Создать';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Добавить запись';

  @override
  String get browseCards => 'Показать список';

  @override
  String get rebuildFilteredDeck => 'Перестроить';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Переименовать колоду';

  @override
  String get createSubdeck => 'Создать подколоду';

  @override
  String get deckOptions => 'Параметры колоды';

  @override
  String get deckOptionsNewLimit => 'Новых карточек в день';

  @override
  String get deckOptionsReviewLimit => 'Максимум повторяемых в день';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Новых карточек в день';

  @override
  String get deckOptionsReviewDeckLimit => 'Максимум повторяемых в день';

  @override
  String get deckOptionsNewTodayLimit => 'Новых карточек в день';

  @override
  String get deckOptionsReviewTodayLimit => 'Максимум повторяемых в день';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Лимит повторений не влияет на новые';

  @override
  String get deckOptionsApplyAllParentLimits => 'Лимиты начинаются сверху';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Желаемое усвоение';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Игнорировать карточки, повторенные до';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Если дата выбрана, то карточки, повторенные до указанной даты, не будут использованы для оптимизации параметров FSRS.\nЭто может быть полезно, если вы импортировали чужие данные или изменили ваш метод выбора кнопок ответа.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Перепланировать карточки при изменениях';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'В зависимости от значения желаемого усвоения, это может привести к тому,\nчто большое количество карточек станет подлежащими просмотру, поэтому\nне рекомендуется использовать эту опцию при переходе с SM2. Используйте эту опцию\nосторожно, так как она добавит информацию о повторении к каждой из ваших карточек\nи увеличит размер вашей коллекции.';

  @override
  String get deckOptionsLearningStepsTitle => 'Шаги изучения';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Один или более интервалов, разделённых пробелами. Первый будет назначен, когда вы нажмёте `Снова` на новой карточке (по умолчанию 1 минута). Нажатие `Хорошо` назначит карточке следующий интервал (по умолчанию 10 минут). Когда карточка пройдёт все шаги, она станет повторяемой и появится в другой день. Интервалы обычно задаются в минутах (например, `1m`) или днях (`2d`), но их можно также задавать в часах (`1h`) и секундах (`30s`).';

  @override
  String get deckOptionsLearningStepsRevert => 'Сбросить параметр';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Интервал перевода не должен быть короче последнего шага изучаемых.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Интервал перевода';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Интервал лёгких';

  @override
  String get deckOptionsGraduatingIntervalRevert => 'Сбросить параметр';

  @override
  String get deckOptionsBurySiblingsTitle => 'Откладывание';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Связанные — это карточки одной записи (прямая и обратная, карточки с пропусками в одном и тот же тесте).\n\nКогда опция отключена, несколько карточек одно записи могут быть показаны в один день. Если она включена, Anki будет *откладывать* связанные до следующего дня. Опция позволяет выбрать, что делать с остальными связанными после ответа на одну из них.\n\nПри использовании планировщика V3 перенесённые на другой день тоже откладываются. Перенесённые — те, у которых шаг изучаемой больше одного дня.';

  @override
  String get deckOptionsBurySiblingsRevert => 'Сбросить параметр';

  @override
  String get deckOptionsBuryNew => 'Откладывать новые связанные до завтра';

  @override
  String get deckOptionsBuryNewDescription =>
      'Откладывать связанные новые карточки до следующего дня';

  @override
  String get deckOptionsBuryReviews =>
      'Откладывать повторяемые связанные до завтра';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Откладывать повторение связанных карточек до следующего дня';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Откладывать связанные изучаемые, которые переносятся';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Будут ли другие `изучаемые` карточки той же записи с интервалом больше 1 дня отложены до следующего дня.';

  @override
  String get deckOptionsAudioTitle => 'Звук';

  @override
  String get deckOptionsAudioRevert => 'Сбросить параметр';

  @override
  String get deckOptionsDisableAutoplay =>
      'Не воспроизводить звук автоматически';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Если включена, Anki не будет автоматически воспроизводить звук.\nЗвук можно воспроизвести вручную нажав на иконку или на кнопку \"Воспроизвести снова\".';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Пропускать вопрос при воспроизведении ответа';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Будет ли озвучиваться вопрос, если включено повторное произведение при просмотре ответа';

  @override
  String get deckOptionsTimerTitle => 'Таймер';

  @override
  String get deckOptionsTimerRevert => 'Сбросить параметр';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'Максимум секунд для ответа';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Максимум секунд для одного ответа. Если время ответа больше этого значения (например, если вы отошли от компьютера), то записанным временем будет заданный максимум.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki планирует более эффективно, когда вопросы короткие.';

  @override
  String get deckOptionsShowAnswerTimer => 'Показывать время ответа';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Показывать при изучении секундомер, который засекает, сколько времени уходит у вас на ответ.';

  @override
  String get deckOptionsStopTimerOnAnswer => 'Остановить таймер при ответе';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Останавливать ли экранный таймер при появлении ответа.\nЭто не влияет на статистику.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Интервал лёгких не должен быть короче интервала перевода.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Когда включён FSRS, шаги длиннее 1 дня не рекомендуются.';

  @override
  String get deckOptionsLapsesTitle => 'забытых';

  @override
  String get deckOptionsRelearningSteps => 'Шаги переучивания';

  @override
  String get deckOptionsMinimumLapseInterval => 'Минимальный интервал';

  @override
  String get deckOptionsLeechThreshold => 'Порог для приставучих';

  @override
  String get deckOptionsLeechAction => 'Что делать с приставучими';

  @override
  String get deckOptionsLeechSuspendCard => 'Исключить карточку';

  @override
  String get deckOptionsLeechTagOnly => 'Только пометить';

  @override
  String get deckOptionsLapseSettingsRevert => 'Сбросить параметр';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Когда включён FSRS, шаги длиннее 1 дня не рекомендуются.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Минимальный интервал забытых не должен быть короче последнего шага переучиваемых.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Порядок добавления';

  @override
  String get deckOptionsNewCardOrderDue => 'Последовательный (сначала старые)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Случайный';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'С планировщиком V3 лучше оставить последовательный и\nвместо этого настроить порядок отбора новых карточек.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Лёгкие Дни';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Понедельник';

  @override
  String get deckOptionsEasyDayTuesday => 'Вторник';

  @override
  String get deckOptionsEasyDayWednesday => 'Среда';

  @override
  String get deckOptionsEasyDayThursday => 'Четверг';

  @override
  String get deckOptionsEasyDayFriday => 'Пятница';

  @override
  String get deckOptionsEasyDaySaturday => 'Суббота';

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
  String get deckOptionsEasyDaySunday => 'Воскресенье';

  @override
  String get deckOptionsEasyDayMinimum => 'Минимальный';

  @override
  String get deckOptionsEasyDayReduced => 'Сниженный';

  @override
  String get deckOptionsEasyDayNormal => 'Обычный';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Хотя бы один день должен быть \'Обычный\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Существующие повторы не будут перенесены, если в настройках FSRS не включен параметр \'Перепланировать карточки при изменениях\'.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Конфигурация';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Эта колода';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Оптимизировать все конфигурации';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Оптимизировать все конфигурации';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Оптимизировать параметры FSRS';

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
      other: '$percent% от $reviews повторений',
      many: '$percent% от $reviews повторений',
      few: '$percent% от $reviews повторений',
      one: '$percent% от $reviews повторения',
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
    return 'Оптимизация конфигурации $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews повторений',
      many: '$reviews повторений',
      few: '$reviews повторения',
      one: '$reviews повторение',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Оптимизировать параметры FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Параметры FSRS';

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
      'Указанные параметры FSRS недействительны. Оставьте поле для параметров пустым, чтобы использовать параметры по умолчанию.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Проверка работоспособности при оптимизации';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Повторить';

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
      'В настоящее время параметры FSRS, вероятно, оптимальны.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Повторений не обнаружено. Проверьте, что этот пакетный профиль назначен всем колодам и подколодам, которые вы хотите оптимизировать, затем попробуйте еще раз.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'FSRS хорошо адаптирован к вашей памяти.';

  @override
  String get deckOptionsFsrsBadFit =>
      'FSRS сложно предсказать вашу память. Рекомендации:\n\n- Приостановите или переформулируйте приставучие.\n- Используйте кнопки ответов последовательно. Помните, что «Сложно» — это проходной балл, а не провальный.\n- Поймите, прежде чем запоминать.\n\nЕсли вы будете следовать этим рекомендациям, производительность, как правило, улучшится в течение следующих нескольких месяцев.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Оценить';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Отменить';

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
      'Повторений не обнаружено. Проверьте, что этот пакетный профиль назначен всем колодам и подколодам, которые вы хотите оптимизировать, затем попробуйте еще раз.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Недостаточно повторений для выполнения данной операции.';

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
  String get deckQuestionAction => 'Действие для вопроса';

  @override
  String get deckAnswerAction => 'Действие для ответа';

  @override
  String get deckSecondsToShowQuestion => 'Время отображения вопроса (секунды)';

  @override
  String get deckSecondsToShowAnswer => 'Время отображения ответа (секунды)';

  @override
  String get deckWaitForAudio => 'Ждать аудио';

  @override
  String get deckAutoAdvanceShowAnswer => 'Показать ответ';

  @override
  String get deckAutoAdvanceShowReminder => 'Показать напоминание';

  @override
  String get deckAutoAdvanceBuryCard => 'Отложить карточку';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Ответить «снова»';

  @override
  String get deckAutoAdvanceAnswerGood => 'Ответить «хорошо»';

  @override
  String get deckAutoAdvanceAnswerHard => 'Ответить «трудно»';

  @override
  String get deckOptionsDiscardTitle => 'Отменить изменения?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Сбросить';

  @override
  String get customStudy => 'Учить ещё';

  @override
  String get exportDeck => 'Экспортировать колоду';

  @override
  String get exportDialogTitle => 'Экспортировать колоду';

  @override
  String get exportFormat => 'Формат экспорта';

  @override
  String get exportScope => 'Колоды';

  @override
  String get allDecks => 'Все колоды';

  @override
  String get exportCollection => 'Пакет коллекции Anki';

  @override
  String get exportApkg => 'Пакет колод Anki';

  @override
  String get exportNotes => 'Записи в текст';

  @override
  String get exportCards => 'Карточки в текст';

  @override
  String get export => 'Экспортировать';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Импортировать';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Файл импортируется...';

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
  String get exportReadyTitle => 'Экспорт готов';

  @override
  String get exportSave => 'Сохранить';

  @override
  String get exportShare => 'Поделиться';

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
  String get includeScheduling => 'Вместе с расписанием';

  @override
  String get includeDeckConfigs => 'Включить конфигурации колод';

  @override
  String get includeMedia => 'Вместе с медиафайлами';

  @override
  String get includeLegacy => 'С поддержкой старых версий Anki';

  @override
  String get includeHtml => 'Вместе с HTML и ссылками на медиафайлы';

  @override
  String get includeTags => 'Вместе с метками';

  @override
  String get includeDeckName => 'Вместе с названием колоды';

  @override
  String get includeNotetypeName => 'Вместе с названием типа записи';

  @override
  String get includeGuid => 'Вместе с уникальным ID';

  @override
  String get unbury => 'Вернуть/Включить';

  @override
  String get createShortcut => 'Создать ярлык';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Ваш домашний экран не позволяет AnkiDroid добавлять ярлыки';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Ошибка при добавлении ярлыка: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Изменить описание';

  @override
  String get deckDescriptionLabel => 'Описание';

  @override
  String get deckDescriptionMarkdown => 'Форматировать в Markdown';

  @override
  String get deckDescriptionSaved => 'Описание обновлено';

  @override
  String get deckDescriptionDiscardTitle => 'Отменить изменения?';

  @override
  String get deckDescriptionDiscardMessage => 'Отменить изменения?';

  @override
  String get deckDescriptionDiscard => 'Сбросить';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Удалить колоду';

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
  String get browserSearchHint => 'Искать';

  @override
  String get browserManageColumns => 'Настроить столбцы';

  @override
  String get browserColumnOptions => 'Настроить столбцы';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Исключить столбец';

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
  String get browserHistoryAllCards => 'Все карточки';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'Узнать больше';

  @override
  String get browserHistoryShowLess => 'Свернуть';

  @override
  String get browserHistoryClear => 'Очистить историю';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Вся коллекция';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Колоды';

  @override
  String get browserFilterNoteTypes => 'Типы записей';

  @override
  String get browserFilterTags => 'Метки';

  @override
  String get browserFilterFlags => 'Флажки';

  @override
  String get browserFilterCardStates => 'Состояние карточки';

  @override
  String get browserFilterFlagNone => 'Без флажка';

  @override
  String get browserFilterFlagRed => 'Красный';

  @override
  String get browserFilterFlagOrange => 'Оранжевый';

  @override
  String get browserFilterFlagGreen => 'Зеленый';

  @override
  String get browserFilterFlagBlue => 'Синий';

  @override
  String get browserFilterFlagPink => 'Розовый';

  @override
  String get browserFilterFlagTurquoise => 'Бирюзовый';

  @override
  String get browserFilterFlagPurple => 'Фиолетовый';

  @override
  String get browserFilterCardStateNew => 'Новые';

  @override
  String get browserFilterCardStateLearning => 'Изучение';

  @override
  String get browserFilterCardStateReview => 'Повторяемая';

  @override
  String get browserFilterCardStateBuried => 'Отложена';

  @override
  String get browserFilterCardStateSuspended => 'Исключена';

  @override
  String get browserSaveSearch => 'Сохранить поисковый запрос';

  @override
  String get browserSavedSearches => 'Мои поисковые запросы';

  @override
  String get browserSavedSearchName => 'Название запроса';

  @override
  String get browserSavedSearchDuplicate => 'Такое название уже существует';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Вопрос';

  @override
  String get browserColumnAnswer => 'Ответ';

  @override
  String get browserColumnSortField => 'Поле сортировки';

  @override
  String get browserColumnDeck => 'Колода';

  @override
  String get browserColumnTags => 'Метки';

  @override
  String get browserColumnCards => 'Карточки';

  @override
  String get browserColumnCardType => 'Тип карточки';

  @override
  String get browserColumnNoteType => 'Тип записи';

  @override
  String get browserColumnDue => 'К просмотру';

  @override
  String get browserColumnEase => 'Лёгкость';

  @override
  String get browserColumnAverageEase => 'Средняя лёгкость';

  @override
  String get browserColumnCardModified => 'Карточка изменена';

  @override
  String get browserColumnCreated => 'Создана';

  @override
  String get browserColumnNoteModified => 'Запись изменена';

  @override
  String get browserColumnInterval => 'Интервал';

  @override
  String get browserColumnAverageInterval => 'Средний интервал';

  @override
  String get browserColumnLapses => 'Забыто';

  @override
  String get browserColumnReviews => 'Просмотр';

  @override
  String get browserColumnFsrsDifficulty => 'Сложность';

  @override
  String get browserColumnFsrsRetrievability => 'Вспоминаемость';

  @override
  String get browserColumnFsrsStability => 'Стабильность';

  @override
  String get browserColumnOriginalPosition => 'Позиция';

  @override
  String get browserDueFiltered => '(фильтрованные)';

  @override
  String get browserNew => 'Новые';

  @override
  String browserDueNew(int count) {
    return 'Новая № $count';
  }

  @override
  String get browserLearning => '(изучение)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount секунда';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count секунд',
      many: '$count секунд',
      few: '$count секунды',
      one: '$count секунда',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount минута';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count минут',
      many: '$count минут',
      few: '$count минуты',
      one: '$count минута',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount час';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count часов',
      many: '$count часов',
      few: '$count часа',
      one: '$count час',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount день';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count дней',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount месяц';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count месяцев',
      many: '$count месяцев',
      few: '$count месяца',
      one: '$count месяц',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount год';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count лет',
      many: '$count лет',
      few: '$count года',
      one: '$count год',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Карточки или записи';

  @override
  String get browserModeCards => 'Карточки';

  @override
  String get browserModeNotes => 'Записи';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Учить';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Время вопроса истекло';

  @override
  String get reviewerAnswerReminder => 'Время ответа истекло';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Показать ответ';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Записать';

  @override
  String get reviewerStopVoiceRecording => 'Стоп';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Играть';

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
  String get reviewerAgain => 'Снова';

  @override
  String get reviewerHard => 'Трудно';

  @override
  String get reviewerGood => 'Хорошо';

  @override
  String get reviewerEasy => 'Легко';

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
  String get reviewerTimeboxTitle => 'Достигнут лимит учебного блока';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps карточек изучено за $duration',
      many: '$reps карточек изучено за $duration',
      few: '$reps карточки изучены за $duration',
      one: '$reps карточка изучена за $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes минут',
      many: '$minutes минут',
      few: '$minutes минуты',
      one: '$minutes минуту',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Продолжить';

  @override
  String get reviewerTimeboxFinish => 'Завершить';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'Попробовать снова';

  @override
  String get browserPreviewMark => 'Отметить – снять';

  @override
  String get browserPreviewFlag => 'Флажок';

  @override
  String get browserPreviewEdit => 'Править запись';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Без флажка';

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
  String get browserPreviewPrevious => 'Назад';

  @override
  String get browserPreviewNext => 'Далее';

  @override
  String get browserPreviewShowAnswer => 'Показать ответ';

  @override
  String get browserPreviewBackSideOnly => 'Включить только заднюю сторону';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current из $total';
  }

  @override
  String get browserPreview => 'Предпросмотр';

  @override
  String get browserEdit => 'Редактировать';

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
    return 'Отменено: $action';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Отменить - $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Повторить $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return 'Отменено: $action';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Повторить $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Отменить';

  @override
  String get browserRedoBulkAction => 'Вернуть';

  @override
  String get browserSuspend => 'Исключить';

  @override
  String get browserBury => 'Отложить';

  @override
  String get browserDelete => 'Удалить';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Выберите тип сортировки';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Включённые';

  @override
  String get browserSortOtherSection => 'Доступные';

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
  String get noteEditorTitle => 'Править запись';

  @override
  String get noteEditorAddTitle => 'Добавить запись';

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
  String get noteEditorSaving => 'Запись сохраняется';

  @override
  String get noteEditorSaved => 'Запись сохранена';

  @override
  String get noteEditorManageTypes => 'Править типы записей';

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
  String get noteEditorTags => 'Метки';

  @override
  String get noteEditorEditTags => 'Редактировать метки';

  @override
  String get noteEditorAddTag => 'Добавить метку';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Метка уже существует';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Отобрать по меткам';

  @override
  String get noteEditorDeck => 'Колода';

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
  String get noteEditorNoteType => 'Тип записи';

  @override
  String get noteEditorChooseDeck => 'Выбрать колоду';

  @override
  String get noteEditorFilterDecks => 'Найти колоду';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Первое поле пусто.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Невозможно добавить. Либо вы не добавили ни одного скрытия, либо первое поле пусто.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Задание с пропусками работают только в типе записи с пропусками';

  @override
  String get noteEditorFieldNotCloze =>
      '\"Пробелы\" может использоваться только для полей с фильтром \"Заполнить пробелы\". Обычно это первое поле.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Готово';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Колода удаляется…';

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
  String get undoDeckDeletion => 'Отменить';

  @override
  String get redoDeckDeletion => 'Вернуть';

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
  String get undoDeckUnbury => 'Отменить';

  @override
  String get redoDeckUnbury => 'Вернуть';

  @override
  String get customStudyCardStateOrTag =>
      'Учить по состоянию карточки или по метке';

  @override
  String get customStudyNewCardsOnly => 'Только новые карточки';

  @override
  String get customStudyDueCardsOnly => 'Только карточки к просмотру';

  @override
  String get customStudyReviewCardsRandom =>
      'Все повторяемые карточки в случайном порядке';

  @override
  String get customStudyAllCardsRandom =>
      'Все карточки в случайном порядке (без перепланирования)';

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
  String get reviewAhead => 'Повторить с опережением';

  @override
  String get reviewAheadDays => 'Повторить с опережением';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Повторить забытые карточки';

  @override
  String get forgottenCardsDays => 'Повторить карточки забыты за последние';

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
  String get previewNewCards => 'Предпросмотр новых карточек';

  @override
  String get previewNewCardsDays =>
      'Предпросмотр новых карточек, добавленных за последние';

  @override
  String get increaseTodaysNewLimit => 'Добавить новых карточек на сегодня';

  @override
  String get increaseTodaysReviewLimit => 'Добавить повторяемых на сегодня';

  @override
  String availableNewCards(String countString) {
    return 'Доступно новых: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Доступно повторяемых: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count в подколодах)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards => 'Нет карточек, подходящих под запрос.';

  @override
  String get day => 'день';

  @override
  String get days => 'дней';

  @override
  String get fsrsSimulatorTitle =>
      'Симулятор FSRS (Гибкого графика интервальных повторений) (пробный)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS симулятор желаемого удержания (экспериментальный)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Число дней для симуляции';

  @override
  String get fsrsSimulatorExtraCards =>
      'Дополнительные новые карточки для тестирования';

  @override
  String get fsrsSimulatorDesiredRetention => 'Желаемое усвоение';

  @override
  String get fsrsSimulatorAdvanced => 'Расширенные настройки';

  @override
  String get fsrsSimulatorMaxInterval => 'Максимальный интервал';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Лимит повторений не влияет на новые';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Исключить приставучии';

  @override
  String get fsrsSimulatorLeechThreshold => 'Порог для приставучих';

  @override
  String get fsrsSimulatorSmooth => 'Плавный график';

  @override
  String get fsrsSimulatorEasyDays => 'Лёгкие Дни';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Протестировать';

  @override
  String get fsrsSimulatorClearLast => 'Удалить последнюю симуляцию';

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
  String get fsrsSimulatorTime => 'Повторяли в день';

  @override
  String get fsrsSimulatorMemorized => 'Выученo';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Настоящее усвоение';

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
  String get fsrsSimulatorReviewOrder => 'Порядок повторяемых';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Вычислить минимальное рекомендуемое усвоение';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Вычислить минимальное рекомендуемое усвоение';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Итерация $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Минимальное рекомендуемое усвоение: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Ваше значение желаемого усвоения ниже оптимального. Рекомендуется увеличить его.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Не удалось вычислить минимальное рекомендуемое усвоение';

  @override
  String get fsrsReviewOrderDay => 'По сроку, потом случайный';

  @override
  String get fsrsReviewOrderDayThenDeck => 'По сроку, потом по колоде';

  @override
  String get fsrsReviewOrderDeckThenDay => 'По колоде, потом по сроку';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'По возрастанию интервалов';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'По убыванию интервалов';

  @override
  String get fsrsReviewOrderEaseAscending => 'По возрастанию лёгкости';

  @override
  String get fsrsReviewOrderEaseDescending => 'По убыванию лёгкости';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'По возрастанию вспоминаемости';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'По убыванию вспоминаемости';

  @override
  String get fsrsReviewOrderRandom => 'Случайный';

  @override
  String get deckOptionsDisplayOrderTitle => 'Порядок показа';

  @override
  String get deckOptionsNewGatherPriority => 'Порядок отбора новых';

  @override
  String get deckOptionsGatherDeck => 'По колоде';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'По колоде, потом случайный';

  @override
  String get deckOptionsGatherLowestPosition => 'По возрастанию № позиции';

  @override
  String get deckOptionsGatherHighestPosition => 'По убыванию № позиции';

  @override
  String get deckOptionsGatherRandomNotes => 'Случайные записи';

  @override
  String get deckOptionsGatherRandomCards => 'Случайные карточки';

  @override
  String get deckOptionsNewCardSortOrder => 'Порядок новых';

  @override
  String get deckOptionsSortTemplateThenGather => 'По типу карточки';

  @override
  String get deckOptionsSortGather => 'По порядку отбора';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'По типу карточки, потом случайный';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Случайная запись, затем тип карточки';

  @override
  String get deckOptionsSortRandom => 'Случайный';

  @override
  String get deckOptionsNewReviewMix => 'Порядок новых (к повторяемым)';

  @override
  String get deckOptionsInterdayLearningMix => 'Порядок перенесённых';

  @override
  String get deckOptionsMixWithReviews => 'Перемешать с повторяемыми';

  @override
  String get deckOptionsMixAfterReviews => 'Показывать после повторяемых';

  @override
  String get deckOptionsMixBeforeReviews => 'Показывать до повторяемых';

  @override
  String get deckOptionsReviewOrder => 'Порядок повторяемых';

  @override
  String get deckOptionsReviewDueDateThenRandom => 'По сроку, потом случайный';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'По сроку, потом по колоде';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'По колоде, потом по сроку';

  @override
  String get deckOptionsReviewIntervalsAscending => 'По возрастанию интервалов';

  @override
  String get deckOptionsReviewIntervalsDescending => 'По убыванию интервалов';

  @override
  String get deckOptionsReviewEaseAscending => 'По возрастанию лёгкости';

  @override
  String get deckOptionsReviewEaseDescending => 'По убыванию лёгкости';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'По возрастанию сложности';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'По убыванию сложности';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'По возрастанию вспоминаемости';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'По убыванию вспоминаемости';

  @override
  String get deckOptionsReviewRelativeOverdueness =>
      'Относительная просроченность';

  @override
  String get deckOptionsReviewRandom => 'Случайный';

  @override
  String get deckOptionsReviewAdded => 'В порядке добавления';

  @override
  String get deckOptionsReviewReverseAdded => 'Сначала последние добавленные';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Расширенные';

  @override
  String get deckOptionsAdvancedRevert => 'Сбросить параметр';

  @override
  String get deckOptionsCustomScheduling => 'Особое планирование';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Влияет на всю коллекцию. Используйте на свой страх и риск!';

  @override
  String get deckOptionsMaximumInterval => 'Максимальный интервал';

  @override
  String get deckOptionsHistoricalRetention => 'Историческое усвоение';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Когда часть вашей истории повторений отсутствует, FSRS необходимо заполнить пробелы.\nПо умолчанию FSRS предполагает, что когда вы делали эти старые повторения, вы помнили 90% материала.\nЕсли ваш старый уровень усвоения был значительно выше или ниже 90%, измените это значение,\nчтобы FSRS мог более точно заполнить недостающие повторения.\n\nВаша история повторений может быть неполной по двум причинам:\n1. Вы использовали опцию \"Игнорировать карточки, повторенные до\".\n2. Вы удалили информацию о повторениях, чтобы освободить место, или импортировали материал из\nдругой программы интервального повторения.\n\nПоследнее случается довольно редко, поэтому, если вы не использовали первый вариант, вам, вероятно,\nне нужно менять значение исторического усвоения.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Максимум дней до следующего показа повторяемых. По достижении этого лимита `Трудно`, `Хорошо` и `Легко` будут назначать одинаковые интервалы. Чем меньше число, тем больше будет ваша учебная нагрузка.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Максимальный интервал не рекомендуется устанавливать менее 6 месяцев (180 дней).';

  @override
  String get deckOptionsStartingEase => 'Начальная лёгкость';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Множитель лёгкости для новых карточек. По умолчанию `Хорошо` увеличивает интервал повторения в 2,5 раза.';

  @override
  String get deckOptionsEasyBonus => 'Множитель для «Легко»';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Дополнительный множитель для интервала повторяемой карточки, когда вы нажимаете `Легко`.';

  @override
  String get deckOptionsIntervalModifier => 'Модификатор интервала';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Этот множитель применяется ко всем повторяемым карточкам. С его помощью планировщик Anki можно сделать менее или более агрессивным.\nОзнакомьтесь с руководством до того, как изменять его.';

  @override
  String get deckOptionsHardInterval => 'Интервал для «Трудно»';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Множитель для интервала повторяемой карточки при нажатии `Трудно`.';

  @override
  String get deckOptionsNewInterval => 'Новый интервал';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Множитель для интервала повторяемой карточки при нажатии `Снова`.';

  @override
  String get noteEditorSave => 'Сохранить';

  @override
  String get noteEditorCancel => 'Отменить';

  @override
  String get noteEditorAdd => 'Добавить';

  @override
  String get noteEditorDone => 'Подтвердить';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Карточка';

  @override
  String get cardInfoCardId => 'ID карточки';

  @override
  String get cardInfoNoteId => 'ID записи';

  @override
  String get cardInfoDeck => 'Колода';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Интервал';

  @override
  String get cardInfoReviews => 'Просмотр';

  @override
  String get cardInfoLapses => 'Забыта';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Метки';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Добавлено';

  @override
  String get cardInfoFirstReview => 'Первое повторение';

  @override
  String get cardInfoLatestReview => 'Последнее повторение';

  @override
  String get cardInfoDueDate => 'К просмотру';

  @override
  String get cardInfoStatsInterval => 'Интервал';

  @override
  String get cardInfoEase => 'Лёгкость';

  @override
  String get cardInfoStatsReviews => 'Повторено';

  @override
  String get cardInfoStatsLapses => 'Забыта';

  @override
  String get cardInfoAverageTime => 'Среднее время ответа';

  @override
  String get cardInfoTotalTime => 'Общее время';

  @override
  String get cardInfoStatsType => 'Тип карточки';

  @override
  String get cardInfoNotetype => 'Тип записи';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Оценка';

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
  String get mediaCheck => 'Проверить медиафайлы';

  @override
  String get mediaCheckLoading => 'Медиафайлы проверяются…';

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
  String get mediaCheckDeleteUnused => 'Удалить неиспользуемые';

  @override
  String get mediaCheckConfirmTrash => 'Удалить неиспользуемые медиафайлы?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Восстановить удалённые';

  @override
  String get mediaCheckEmptyTrash => 'Очистить корзину';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Добавить метку';

  @override
  String get mediaCheckMissingTag => 'missing-media';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Проверить медиафайлы';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Сегодня';

  @override
  String get statisticsYesterday => 'Вчера';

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
  String get statisticsEaseGraph => 'Кнопки ответа';

  @override
  String get statisticsDifficultyGraph => 'Сложность';

  @override
  String get statisticsRetrievabilityGraph => 'Вспоминаемость';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Стабильность';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Диапазон';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Ежедневная нагрузка';

  @override
  String get statisticsGraphBacklog => 'Отставание';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Вчера';

  @override
  String get statisticsPeriodWeek => 'На прошлой неделе';

  @override
  String get statisticsPeriodMonth => 'В прошлом месяце';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'В прошлом году';

  @override
  String get statisticsPeriodAllTime => 'За всё время';

  @override
  String get statisticsTypeLearning => 'Изучение';

  @override
  String get statisticsTypeRelearning => 'Переучиваемая';

  @override
  String get statisticsTypeYoung => 'Свежеизученная';

  @override
  String get statisticsTypeMature => 'Давно изученная';

  @override
  String get statisticsTypeFiltered => 'Отфильтрованные';

  @override
  String get statisticsHoursTotal => 'Всего';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Вспомнено';

  @override
  String get statisticsRetentionFailed => 'Забыто';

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
  String get statisticsSavePdf => 'Сохранить в формате PDF';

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
  String get statisticsPrintAverage => 'В среднем';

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
  String get statisticsPrintYes => 'Да';

  @override
  String get statisticsPrintNo => 'Нет';

  @override
  String get emptyCardsTitle => 'Пустые карточки';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Нет пустых карточек.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Удалить пустые карточки';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Удаление...';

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
