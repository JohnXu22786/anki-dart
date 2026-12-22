// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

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
  String get setupAnki => 'Розпочати';

  @override
  String get tryAgain => 'Спробуйте знову';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'Колекція не відкрита';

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
  String get collectionDefaultDeck => 'Типовий';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Базовий (зі зворотною карткою)';

  @override
  String get collectionBasicOptionalReversed =>
      'Базовий (з необов\'язковою зворотною карткою)';

  @override
  String get collectionCloze => 'Закритий текст';

  @override
  String get collectionFront => 'Передня сторона';

  @override
  String get collectionBack => 'Зворотній бік';

  @override
  String get collectionAddReverse => 'Додати зворотну сторону';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Додатково';

  @override
  String get collectionComments => 'Примітки';

  @override
  String get collectionCardOne => 'Картка 1';

  @override
  String get collectionCardTwo => 'Картка 2';

  @override
  String get collectionImageOcclusion => 'Оклюзія зображення';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Зображення';

  @override
  String get collectionHeader => 'Верхній колонтитул';

  @override
  String get collectionToggleMasks => 'Перемкнути маски';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Налаштування';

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
  String get preferencesGeneral => 'Загальні';

  @override
  String get preferencesTheme => 'Тема';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Світла';

  @override
  String get preferencesThemeDark => 'Темна';

  @override
  String get preferencesLanguage => 'Мова';

  @override
  String get preferencesLanguageSystem => 'Мова системи';

  @override
  String get preferencesAccessibility => 'Доступність';

  @override
  String get preferencesBrowser => 'Переглядач карток';

  @override
  String get preferencesBrowserFontSize =>
      'Масштаб шрифту в переглядачі карток';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Показувати назви файлів у переглядачі карток';

  @override
  String get preferencesControls => 'Керування';

  @override
  String get preferencesGestures => 'Увімкнути жести';

  @override
  String get preferencesGesturesSummary =>
      'Використовувати жести для таких дій, як відповідь і редагування карток.';

  @override
  String get preferencesReviewer => 'Екран навчання';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Показувати кнопки відповідей';

  @override
  String get preferencesHideHardAndEasy =>
      'Сховати кнопки \'Важко\' і \'Легко\'';

  @override
  String get preferencesCenterVertically => 'Вирівнювання по центру';

  @override
  String get preferencesAnswerButtonPosition => 'Положення кнопок відповіді';

  @override
  String get preferencesPositionTop => 'Вгорі';

  @override
  String get preferencesPositionBottom => 'Внизу';

  @override
  String get preferencesPositionHidden => 'Немає';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9-точковий дотик';

  @override
  String get preferencesCornerGesturesSummary =>
      'Дозволити сенсорні жести в кутах екрану';

  @override
  String get preferencesSwipeSensitivity => 'Чутливість проведення пальцем';

  @override
  String get preferencesDoubleTapTimeout => 'Інтервал подвійного дотику';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Профілі';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Додати профіль';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Додати';

  @override
  String get deckPickerAdd => 'Додати';

  @override
  String get save => 'Зберегти';

  @override
  String get cardTemplateEditorTitle => 'Типи карток';

  @override
  String get cardTemplate => 'Шаблон';

  @override
  String get cardTemplateFrontTab => 'Питання';

  @override
  String get cardTemplateBackTab => 'Відповідь';

  @override
  String get cardTemplateStylingTab => 'Стиль';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Вставити поле';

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
  String get cardTemplateQuestion => 'Шаблон передньої сторони';

  @override
  String get cardTemplateAnswer => 'Шаблон зворотної сторони';

  @override
  String get cardTemplateCss => 'Стиль';

  @override
  String get cardTemplateSaved => 'Зміни збережено.';

  @override
  String get cardTemplateDiscardTitle => 'Скасувати зміни?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Відкинути';

  @override
  String get editCardTemplates => 'Редагувати картки';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Скасувати';

  @override
  String get deckPickerCancel => 'Скасувати';

  @override
  String get rename => 'Перейменувати';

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
  String get close => 'Закрити';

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
  String get deckPickerTitle => 'Колоди';

  @override
  String get deckPickerSyncAccount => 'Синхронізувати обліковий запис';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Колоди';

  @override
  String get searchDecks => 'Шукати колоди';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Закрити';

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
  String get addReminder => 'Додати нагадування';

  @override
  String get editReminder => 'Редагувати нагадування про навчання';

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
  String get addDeckReminder => 'Додати нагадування';

  @override
  String get addAllDecksReminder => 'Додати нагадування';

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
  String get checkDatabase => 'Перевірити базу даних';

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
  String get databaseCheckProgressTitle => 'Перевірити базу даних';

  @override
  String get databaseCheckStageIntegrity => 'Перевірка колекції…';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Перевірка карток…';

  @override
  String get databaseCheckStageNotes => 'Перевірка нотаток…';

  @override
  String get databaseCheckStageHistory => 'Перевірка історії…';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'Перебудовано та оптимізовано базу даних.';

  @override
  String get databaseCheckCorrupt =>
      'Колекція пошкоджена. Відновіть її з автоматичної резервної копії.';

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
      other: 'Виправлено $count карток з недійсними властивостями.',
      many: 'Виправлено $count карток з недійсними властивостями.',
      few: 'Виправлено $count картки з недійсними властивостями.',
      one: 'Виправлено $count картку з недійсними властивостями.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Попередній час пригадування додано до $count карток.',
      many: 'Попередній час пригадування додано до $count карток.',
      few: 'Попередній час пригадування додано до $count карток.',
      one: 'Попередній час пригадування додано до $count картки.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вилучено $count карток з відсутньою нотаткою.',
      many: 'Вилучено $count карток з відсутньою нотаткою.',
      few: 'Вилучено $count картки з відсутньою нотаткою.',
      one: 'Вилучено $count картка з відсутньою нотаткою.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Виправлено $count відсутніх колод.',
      few: 'Виправлено $count відсутні колоди.',
      one: 'Виправлено $count відсутню колоду.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Виправлено $count нотаток з невірною кількістю полів.',
      few: 'Виправлено $count нотатки з невірною кількістю полів.',
      one: 'Виправлено $count нотатку з невірною кількістю полів.',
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
      other: 'Видалено $count карток з дубльованим шаблоном.',
      few: 'Видалені $count картки з дубльованим шаблоном.',
      one: 'Видалена $count картка з дубльованим шаблоном.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вилучено $count карток з відсутнім шаблоном.',
      many: 'Вилучено $count карток з відсутнім шаблоном.',
      few: 'Вилучено $count картки з відсутнім шаблоном.',
      one: 'Вилучено $count картку з відсутнім шаблоном.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Виправлено $count елементів перегляду з неправильними властивостями.',
      few:
          'Виправлено $count елементи перегляду з неправильними властивостями.',
      one: 'Виправлено $count елемент перегляду з неправильними властивостями.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Виправлено символи UTF-8 в $count нотатках.',
      one: 'Виправлено символи UTF-8 в $count нотатці.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Виправлено $count об\'єктів з майбутніми часовими мітками.',
      few: 'Виправлено $count об\'єкти з майбутніми часовими мітками.',
      one: 'Виправлено $count об\'єкт з майбутніми часовими мітками.',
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
  String get statisticsDecks => 'Колоди';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Виконайте дію «Перевірити базу даних» і спробуйте знов.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Вивчати';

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
  String get newCards => 'Нові';

  @override
  String get learningCards => 'Навчання';

  @override
  String get reviewCards => 'На черзі';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Завантажити колоди';

  @override
  String get createDeck => 'Створити колоду';

  @override
  String get createFilteredDeck => 'Створити фільтровану колоду';

  @override
  String get create => 'Створити';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Нова назва:';

  @override
  String get deckNameExists => 'Назва вже існує';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Спочатку найраніше побачені';

  @override
  String get filteredDeckOrderRandom => 'Довільний порядок';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Зростаючі інтервали';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Нисхідні інтервали';

  @override
  String get filteredDeckOrderLapses => 'Найбільше невдач';

  @override
  String get filteredDeckOrderAdded => 'В порядку додавання';

  @override
  String get filteredDeckOrderDue => 'На черзі';

  @override
  String get filteredDeckOrderReverseAdded => 'Спочатку додані останніми';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'За легкістю пригадування';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'За складністю пригадування';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Відносне прострочення';

  @override
  String get filter => 'Фільтр';

  @override
  String get search => 'Пошук';

  @override
  String get limitTo => 'Обмежити';

  @override
  String get cardsSelectedBy => 'картки, обрані за';

  @override
  String get orderAdded => 'В порядку додавання';

  @override
  String get orderDue => 'В порядку очікування';

  @override
  String get orderRandom => 'Довільний порядок';

  @override
  String get enableSecondFilter => 'Використовувати другий фільтр';

  @override
  String get secondSearch => 'Фільтр 2';

  @override
  String get secondLimit => 'Обмежити';

  @override
  String get options => 'Налаштування';

  @override
  String get rescheduleCards =>
      'Змінити розклад карток, спираючись на мої відповіді у цій колоді';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Створити/оновити цю колоду навіть якщо пуста';

  @override
  String get build => 'Побудувати';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Додати нотатку';

  @override
  String get browseCards => 'Переглянути картки';

  @override
  String get rebuildFilteredDeck => 'Перебудувати';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Перейменувати колоду';

  @override
  String get createSubdeck => 'Створити підколоду';

  @override
  String get deckOptions => 'Налаштування колоди';

  @override
  String get deckOptionsNewLimit => 'Нових карток/день';

  @override
  String get deckOptionsReviewLimit =>
      'Максимальна кількість повторених карток в день.';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Нових карток/день';

  @override
  String get deckOptionsReviewDeckLimit =>
      'Максимальна кількість повторених карток в день.';

  @override
  String get deckOptionsNewTodayLimit => 'Нових карток/день';

  @override
  String get deckOptionsReviewTodayLimit =>
      'Максимальна кількість повторених карток в день.';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Межа пригадування не застосовується для нових карток';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'Накладати обмеження верхнього рівня';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Бажана затримка';

  @override
  String get deckOptionsIgnoreBeforeDate => 'Ігнорувати попередні пригадування';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Картки, пригадані до вказаної дати проігноруються при оптимізації параметрів ВПІП, якщо опцію включено.\nДоцільно використати, при імпорті чужих даних планування або зміні методу використання кнопок відповідей.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Переплановувати картки при змінах';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Залежно від бажаної затримки, результатом може бути поява великої кількості карток\nдля пригадування, тому не слід використовувати при першому переході з SM2.\n\nВживайте цю опцію обережно, адже вона додасть запис про пригадування\nдо кожної картки, та збільшить розмір колекції.';

  @override
  String get deckOptionsLearningStepsTitle => 'Кроки вивчення';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Одна або декілька затримок, які відокремлюються пробілами.\nПершу затримку буде застосовано коли ви натиснете на кнопку\n`Знову` нової картки, і її типове значення 1 хвилина.\nНатиснення на кнопку `Добре` дозволить перейти до наступного\nкроку, на якому типова затримка складає 10 хвилин.\nЩойно буде пройдено всі кроки, картка стане пригадувальною,\nі з\'явиться іншого дня. Затримки типово вказуються в хвилинах (напр. `1m`) чи днях (напр. `2d`), однак години (напр. `1h`) та секунди (напр. `30s`) також підтримуються.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Повернути цей параметр до стандартного значення.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Градуйований інтервал має бути щонайменше таким довгим, як і останній крок навчання.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Градуйований інтервал';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Інтервал легкості';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Повернути цей параметр до стандартного значення.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Відкладення';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Сестринськими є інші картки однієї нотатки (напр. звичайні чи обернені картки,\nабо картки з закритим текстом).\n\nКоли це налаштування вимкнено, декілька карток однієї нотатки можуть показуватися протягом одного\nдня. Якщо ввімкнено, Anki автоматично *сховає* сестринські картки до наступного\nдня. Це налаштування дозволяє вибрати, які типи карток можна приховувати при відповіді\nна сестринську картку.\n\nКартки для вивчення наступного дня можуть приховуватися у планувальнику V3. Такими картками\nє ті, у яких поточний крок навчання є один або кілька днів.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Повернути цей параметр до стандартного значення.';

  @override
  String get deckOptionsBuryNew => 'Відкладати нові сестринські картки';

  @override
  String get deckOptionsBuryNewDescription =>
      'Відкладати пов\'язані нові картки до наступного дня';

  @override
  String get deckOptionsBuryReviews =>
      'Відкладати пригадувальні сестринські картки';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Відкладати пов\'язані картки на повторення до наступного дня';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Відкладати сестринські картки, які вивчаються в різні дні';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Чи `навчальні` картки тієї ж самої нотатки з інтервалом понад 1 день\nбуде затримано до наступного дня.';

  @override
  String get deckOptionsAudioTitle => 'Аудіо';

  @override
  String get deckOptionsAudioRevert =>
      'Повернути цей параметр до стандартного значення.';

  @override
  String get deckOptionsDisableAutoplay => 'Не відтворювати аудіо автоматично';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Коли ввімкнено, Anki не буде відтворювати аудіо автоматично.\nЙого можна відтворити натиснувши на іконку аудіо або використавши дію повторного відтворення.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Пропускати запитання при повторі відповіді';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Чи слід включати аудіо із запитання коли використовується дії «Повторити»\nпри показі сторони з відповіддю.';

  @override
  String get deckOptionsTimerTitle => 'Зворотній відлік';

  @override
  String get deckOptionsTimerRevert =>
      'Повернути цей параметр до стандартного значення.';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'Максимум секунд для відповіді';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Максимальна кількість секунд, яку буде записано як час пригадування.\nЯкщо Ваша відповідь займає понад цей час (напр. Ви відволіклись від\nекрану), то час на відповідь буде записано як вказане граничне значення.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki може ефективніше планувати пригадування, якщо запитання є короткими.';

  @override
  String get deckOptionsShowAnswerTimer => 'Показати таймер відповіді';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'На екрані пригадування, показувати таймер, який рахує кількість секунд\nзатрачених на пригадування кожної картки.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Зупиняти таймер при показі відповіді';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Чи зупиняти таймер при показі відповіді.\nНе впливає на статистику.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Інтервал легкості має бути щонайменше таким же, як і градуйований інтервал.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Не варто вказувати кроки для 1 та наступних днів, коли увімкнено вільного планувальника РП.';

  @override
  String get deckOptionsLapsesTitle => 'невдачі';

  @override
  String get deckOptionsRelearningSteps => 'Кроки перенавчання';

  @override
  String get deckOptionsMinimumLapseInterval => 'Мінімальний інтервал';

  @override
  String get deckOptionsLeechThreshold => 'Поріг для приставучих карток';

  @override
  String get deckOptionsLeechAction => 'Дія для приставучої картки';

  @override
  String get deckOptionsLeechSuspendCard => 'Призупинити картку';

  @override
  String get deckOptionsLeechTagOnly => 'Встановити мітку';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Повернути цей параметр до стандартного значення.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Не варто вказувати кроки для 1 та наступних днів, коли увімкнено вільного планувальника РП.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Інтервал найменшого кола має бути щонайменше таким же, як і кінцевий крок перенавчання.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Порядок вставки';

  @override
  String get deckOptionsNewCardOrderDue => 'Послідовний (спочатку найстаріші)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Випадковий';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Для планувальника версії 3, краще залишити цей набір послідовним,\nа натомість налаштувати порядок збирання для нових карток.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Легкі дні';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Понеділок';

  @override
  String get deckOptionsEasyDayTuesday => 'Вівторок';

  @override
  String get deckOptionsEasyDayWednesday => 'Середа';

  @override
  String get deckOptionsEasyDayThursday => 'Четвер';

  @override
  String get deckOptionsEasyDayFriday => 'П\'ятниця';

  @override
  String get deckOptionsEasyDaySaturday => 'Субота';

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
  String get deckOptionsEasyDaySunday => 'Неділя';

  @override
  String get deckOptionsEasyDayMinimum => 'Мінімум';

  @override
  String get deckOptionsEasyDayReduced => 'Скорочений';

  @override
  String get deckOptionsEasyDayNormal => 'Звичайний';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      '\'Звичайний\' повинен бути хоча б одним днем';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Поточні пригадування не буде переплановано допоки у налаштуваннях ВПІП увімкнено \'Переплановувати картки при змінах\'';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Конфігурація';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Ця колода';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Оптимізувати усе';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => 'Оптимізувати усе';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Оптимізувати параметри ВПІП';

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
      other: '$percent% з $reviews пригадувань',
      many: '$percent% з $reviews пригадувань',
      few: '$percent% з $reviews пригадувань',
      one: '$percent% з $reviews пригадування',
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
    return 'Оптимізація $current з $total конфігурацій...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews повторень',
      many: '$reviews повторень',
      few: '$reviews повторень',
      one: '$reviews повторення',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Оптимізувати параметри ВПІП';

  @override
  String get deckOptionsFsrsParameters => 'Параметри ВПІП';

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
      'Вказано неправильні параметри ВПІП. Для типових значень залиште поля порожніми.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck => 'Перевіряти стан при оптимізації';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Повторити спробу';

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
      'Схоже, що параметри ВПІП є оптимальними.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Пригадування не знайдено. Перевірте, що конфігурацію вказано для всіх колод які слід оптимізувати (з підколодами) і спробуйте ще раз.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'ВПІП добре налаштовано до Вашого запам\'ятовування.';

  @override
  String get deckOptionsFsrsBadFit =>
      'ВПІП складно передбачити запам\'ятовування. Поради:\n\n- Призупиніть або переформулюйте приставучі картки.\n- Використовуйте кнопки відповідей відповідно. Пам\'ятайте, що \"Тяжко\" це мірило успіху, а не невдачі.\n- Зрозумійте перед тим, як запам\'ятовувати.\n\nВикористовуючи ці поради, Ви покращите продуктивність впродовж кількох наступних місяців.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Оцінити';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Скасувати';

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
      'Пригадування не знайдено. Перевірте, що конфігурацію вказано для всіх колод які слід оптимізувати (з підколодами) і спробуйте ще раз.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Історія пригадувань недостатня для виконання операції.';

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
  String get deckQuestionAction => 'При запитанні';

  @override
  String get deckAnswerAction => 'При відповіді';

  @override
  String get deckSecondsToShowQuestion => 'Кількість секунд на показ запитання';

  @override
  String get deckSecondsToShowAnswer => 'Кількість секунд на показ відповіді';

  @override
  String get deckWaitForAudio => 'Чекати кінця аудіо';

  @override
  String get deckAutoAdvanceShowAnswer => 'Показати відповідь';

  @override
  String get deckAutoAdvanceShowReminder => 'Показати нагадування';

  @override
  String get deckAutoAdvanceBuryCard => 'Відкласти картку';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Відповісти знову';

  @override
  String get deckAutoAdvanceAnswerGood => 'Вважати відповідь доброю';

  @override
  String get deckAutoAdvanceAnswerHard => 'Вважати відповідь тяжкою';

  @override
  String get deckOptionsDiscardTitle => 'Скасувати зміни?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Відкинути';

  @override
  String get customStudy => 'Додаткове навчання';

  @override
  String get exportDeck => 'Експортувати колоду';

  @override
  String get exportDialogTitle => 'Експортувати колоду';

  @override
  String get exportFormat => 'Формат експорту';

  @override
  String get exportScope => 'Колоди';

  @override
  String get allDecks => 'Усі колоди';

  @override
  String get exportCollection => 'Пакунок колекції Anki';

  @override
  String get exportApkg => 'Сторінка колод Anki';

  @override
  String get exportNotes => 'Нотатки у неформатованому тексті';

  @override
  String get exportCards => 'Картки з неформатованим текстом';

  @override
  String get export => 'Експорт колоди в інший формат';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Імпорт';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Імпортування файлу';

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
  String get exportReadyTitle => 'Експорт готовий';

  @override
  String get exportSave => 'Зберегти';

  @override
  String get exportShare => 'Поділитись';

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
  String get includeScheduling => 'З плануванням';

  @override
  String get includeDeckConfigs => 'З конфігураціями';

  @override
  String get includeMedia => 'З медіа-файлами';

  @override
  String get includeLegacy =>
      'Підтримувати старіші версії Anki (повільніші/більші файли)';

  @override
  String get includeHtml => 'З HTML і медіа посилання';

  @override
  String get includeTags => 'З мітками';

  @override
  String get includeDeckName => 'З назвою колоди';

  @override
  String get includeNotetypeName => 'З іменем типу нотатки';

  @override
  String get includeGuid => 'З унікальним ідентифікатором';

  @override
  String get unbury => 'Повернути/поновити';

  @override
  String get createShortcut => 'Створити значок';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Ваш головний екран не дозволяє AnkiDroid додати ярлики';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Помилка при створенні ярлика: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Редагувати опис';

  @override
  String get deckDescriptionLabel => 'Опис';

  @override
  String get deckDescriptionMarkdown => 'Форматувати як Markdown';

  @override
  String get deckDescriptionSaved => 'Опис оновлено';

  @override
  String get deckDescriptionDiscardTitle => 'Скасувати зміни?';

  @override
  String get deckDescriptionDiscardMessage => 'Скасувати зміни?';

  @override
  String get deckDescriptionDiscard => 'Відкинути';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Видалити колоду';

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
  String get browserSearchHint => 'Пошук';

  @override
  String get browserManageColumns => 'Налаштувати стовпці';

  @override
  String get browserColumnOptions => 'Налаштувати стовпці';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Виключити стовпець';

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
  String get browserHistoryAllCards => 'Усі картки';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'Показати більше';

  @override
  String get browserHistoryShowLess => 'Показати менше';

  @override
  String get browserHistoryClear => 'Очистити історію';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Вся колеція';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Колоди';

  @override
  String get browserFilterNoteTypes => 'Типи нотаток';

  @override
  String get browserFilterTags => 'Теги';

  @override
  String get browserFilterFlags => 'Прапорці';

  @override
  String get browserFilterCardStates => 'Стан картки';

  @override
  String get browserFilterFlagNone => 'Без прапорців';

  @override
  String get browserFilterFlagRed => 'Червоний';

  @override
  String get browserFilterFlagOrange => 'Помаранчевий';

  @override
  String get browserFilterFlagGreen => 'Зелений';

  @override
  String get browserFilterFlagBlue => 'Синій';

  @override
  String get browserFilterFlagPink => 'Рожевий';

  @override
  String get browserFilterFlagTurquoise => 'Бірюзовий';

  @override
  String get browserFilterFlagPurple => 'Фіолетовий';

  @override
  String get browserFilterCardStateNew => 'Нові';

  @override
  String get browserFilterCardStateLearning => 'Навчання';

  @override
  String get browserFilterCardStateReview => 'Повторювані';

  @override
  String get browserFilterCardStateBuried => 'Приховані';

  @override
  String get browserFilterCardStateSuspended => 'Призупинені';

  @override
  String get browserSaveSearch => 'Зберегти запис';

  @override
  String get browserSavedSearches => 'Мої запити';

  @override
  String get browserSavedSearchName => 'Назва для пошукового запиту';

  @override
  String get browserSavedSearchDuplicate => 'Така назва вже існує';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Питання';

  @override
  String get browserColumnAnswer => 'Відповідь';

  @override
  String get browserColumnSortField => 'Поле сортування';

  @override
  String get browserColumnDeck => 'Колода';

  @override
  String get browserColumnTags => 'Теги';

  @override
  String get browserColumnCards => 'Картки';

  @override
  String get browserColumnCardType => 'Тип картки';

  @override
  String get browserColumnNoteType => 'Тип нотаток';

  @override
  String get browserColumnDue => 'На черзі';

  @override
  String get browserColumnEase => 'Легкість';

  @override
  String get browserColumnAverageEase => 'Середня легкість';

  @override
  String get browserColumnCardModified => 'Змінено';

  @override
  String get browserColumnCreated => 'Створено';

  @override
  String get browserColumnNoteModified => 'Відредаговано';

  @override
  String get browserColumnInterval => 'Інтервал';

  @override
  String get browserColumnAverageInterval => 'Середній інтервал';

  @override
  String get browserColumnLapses => 'Невдачі';

  @override
  String get browserColumnReviews => 'Повторення';

  @override
  String get browserColumnFsrsDifficulty => 'Складність';

  @override
  String get browserColumnFsrsRetrievability => 'легкість пригадування';

  @override
  String get browserColumnFsrsStability => 'Стабільність';

  @override
  String get browserColumnOriginalPosition => 'Позиція';

  @override
  String get browserDueFiltered => '(відфільтровано)';

  @override
  String get browserNew => 'Нові';

  @override
  String browserDueNew(int count) {
    return 'Нових #$count';
  }

  @override
  String get browserLearning => '(вивчення)';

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
      few: '$count секунди',
      one: '$count секунда',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount хвилина';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count хвилин',
      many: '$count хвилин',
      few: '$count хвилини',
      one: '$count хвилина',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount година';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count годин',
      many: '$count годин',
      few: '$count години',
      one: '$count година',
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
      other: '$count днів',
      many: '$count днів',
      few: '$count дні',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount місяць';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count місяців',
      many: '$count місяців',
      few: '$count місяці',
      one: '$count місяць',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount рік';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count років',
      many: '$count років',
      few: '$count роки',
      one: '$count рік',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Перемкнути картки/нотатки';

  @override
  String get browserModeCards => 'Картки';

  @override
  String get browserModeNotes => 'Записи';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Вивчати';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Час запитання вичерпано';

  @override
  String get reviewerAnswerReminder => 'Час для відповіді закінчився';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Показати відповідь';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Запис';

  @override
  String get reviewerStopVoiceRecording => 'Зупинити';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Відтворити';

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
  String get reviewerAgain => 'Знову';

  @override
  String get reviewerHard => 'Важко';

  @override
  String get reviewerGood => 'Добре';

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
  String get reviewerTimeboxTitle => 'Досягнуто часу';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps картки переглянуті за $duration',
      many: '$reps карток переглянуто за $duration',
      few: '$reps картки переглянуті за $duration',
      one: '$reps картка переглянута за $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes хвилин',
      many: '$minutes хвилин',
      few: '$minutes хвилини',
      one: '$minutes хвилина',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Продовжити';

  @override
  String get reviewerTimeboxFinish => 'Завершено';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'Спробуйте знову';

  @override
  String get browserPreviewMark => 'Позначити чи зняти позначку';

  @override
  String get browserPreviewFlag => 'Прапорець';

  @override
  String get browserPreviewEdit => 'Редагувати запис';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Без прапорців';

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
  String get browserPreviewNext => 'Далі';

  @override
  String get browserPreviewShowAnswer => 'Показати відповідь';

  @override
  String get browserPreviewBackSideOnly => 'Лише задня сторона';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current з $total';
  }

  @override
  String get browserPreview => 'Попередній перегляд';

  @override
  String get browserEdit => 'Редагування';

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
    return '$action скасовано';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Скасувати $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Повернути$action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action скасовано';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Повернути$action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Скасувати';

  @override
  String get browserRedoBulkAction => 'Повторити дію';

  @override
  String get browserSuspend => 'Призупинити';

  @override
  String get browserBury => 'Відкласти';

  @override
  String get browserDelete => 'Видалити';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Вибрати порядок відображення';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Активні';

  @override
  String get browserSortOtherSection => 'Доступні';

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
  String get noteEditorTitle => 'Редагувати запис';

  @override
  String get noteEditorAddTitle => 'Додати запис';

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
  String get noteEditorSaving => 'Зберегти запис';

  @override
  String get noteEditorSaved => 'Запис збережено';

  @override
  String get noteEditorManageTypes => 'Керування типами записів';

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
  String get noteEditorTags => 'Теги';

  @override
  String get noteEditorEditTags => 'Редагувати теги';

  @override
  String get noteEditorAddTag => 'Додати позначку';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Тег уже існує';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Пошук тегів';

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
  String get noteEditorNoteType => 'Тип нотатки';

  @override
  String get noteEditorChooseDeck => 'Оберіть колоду';

  @override
  String get noteEditorFilterDecks => 'Шукати колоди';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Перше поле порожнє.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Не можу додати. Немає жодного закриття або перше поле порожнє.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Завдання з пропусками працюватиме лише у типі запису з завданнями з пропуском';

  @override
  String get noteEditorFieldNotCloze =>
      'Закривати текст можна лише у полях, які мають фільтр \'cloze:\'. Зазвичай це перше поле.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Зроблено';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Видалення колоди…\n Будь ласка, зачекайте.';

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
  String get undoDeckDeletion => 'Скасувати';

  @override
  String get redoDeckDeletion => 'Повторити дію';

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
  String get undoDeckUnbury => 'Скасувати';

  @override
  String get redoDeckUnbury => 'Повторити дію';

  @override
  String get customStudyCardStateOrTag => 'Вчити за станом картки або міткою';

  @override
  String get customStudyNewCardsOnly => 'Лише нові картки';

  @override
  String get customStudyDueCardsOnly => 'Лише картки для пригадування';

  @override
  String get customStudyReviewCardsRandom =>
      'Всі повторювані картки у випадковому порядку';

  @override
  String get customStudyAllCardsRandom =>
      'Всі картки у випадковому порядку (без перепланування)';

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
  String get reviewAhead => 'Повторити наперед';

  @override
  String get reviewAheadDays => 'Пригадувати наперед на';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Повторити забуті картки';

  @override
  String get forgottenCardsDays => 'Пригадувати картки, забуті за останні';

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
  String get previewNewCards => 'Попередньо переглянути нові картки';

  @override
  String get previewNewCardsDays =>
      'Попередньо переглянути нові картки, додані за останніх';

  @override
  String get increaseTodaysNewLimit =>
      'Збільшити сьогоднішнє обмеження для нових карток';

  @override
  String get increaseTodaysReviewLimit =>
      'Збільшити сьогоднішнє обмеження для карток пригадування';

  @override
  String availableNewCards(String countString) {
    return 'Доступні нові картки: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Доступні картки для повторення: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count в підколодах)';
  }

  @override
  String get ok => 'Ок';

  @override
  String get deckPickerOk => 'Ок';

  @override
  String get customStudyNoCards =>
      'Жодна картка не відповідає вказаним критеріям.';

  @override
  String get day => 'день';

  @override
  String get days => 'днів';

  @override
  String get fsrsSimulatorTitle => 'Симулятор ВПІП (експериментальний)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'Симулятор бажаної затримки ВПІП (Експериментально)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Кількість днів для симуляції';

  @override
  String get fsrsSimulatorExtraCards => 'Додаткові нові картки для симуляції';

  @override
  String get fsrsSimulatorDesiredRetention => 'Бажана затримка';

  @override
  String get fsrsSimulatorAdvanced => 'Додаткові налаштування';

  @override
  String get fsrsSimulatorMaxInterval => 'Максимальний інтервал';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Межа пригадування не застосовується для нових карток';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Призупиняти приставучі';

  @override
  String get fsrsSimulatorLeechThreshold => 'Поріг для приставучих карток';

  @override
  String get fsrsSimulatorSmooth => 'Графік однорідності';

  @override
  String get fsrsSimulatorEasyDays => 'Легкі дні';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Симулювати';

  @override
  String get fsrsSimulatorClearLast => 'Очистити останню симуляцію';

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
  String get fsrsSimulatorTime => 'Пригадування Час/День';

  @override
  String get fsrsSimulatorMemorized => 'Запам\'ятовано';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Справжня затримка';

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
  String get fsrsSimulatorReviewOrder =>
      'Порядок сортування пригадувальних карток';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Обчислити оптимальне запам\'ятовування';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Обчислити оптимальне запам\'ятовування';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Ітерація: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Найменша рекомендована затримка: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Обране значення затримка є меншим за оптимальне. Варто її збільшити.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Неможливо визначити мінімальну рекомендовану затримку.';

  @override
  String get fsrsReviewOrderDay => 'За датою пригадування, далі - випадково';

  @override
  String get fsrsReviewOrderDayThenDeck =>
      'За датою пригадування, далі - за колодою';

  @override
  String get fsrsReviewOrderDeckThenDay =>
      'За колодою. далі - за датою пригадування';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'За зростанням інтервалів';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'За спаданням інтервалів';

  @override
  String get fsrsReviewOrderEaseAscending => 'За зростанням легкості';

  @override
  String get fsrsReviewOrderEaseDescending => 'За спаданням легкості';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'За легкістю пригадування';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'За складністю пригадування';

  @override
  String get fsrsReviewOrderRandom => 'Випадково';

  @override
  String get deckOptionsDisplayOrderTitle => 'Порядок показу';

  @override
  String get deckOptionsNewGatherPriority => 'Порядок збирання нових карток';

  @override
  String get deckOptionsGatherDeck => 'За колодою';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'За колодою, потім за випадковими нотатками';

  @override
  String get deckOptionsGatherLowestPosition => 'За зростанням';

  @override
  String get deckOptionsGatherHighestPosition => 'За спаданням';

  @override
  String get deckOptionsGatherRandomNotes => 'За випадковими нотатками';

  @override
  String get deckOptionsGatherRandomCards => 'За випадковими картками';

  @override
  String get deckOptionsNewCardSortOrder => 'Порядок сортування нових карток';

  @override
  String get deckOptionsSortTemplateThenGather => 'За типом картки';

  @override
  String get deckOptionsSortGather => 'За порядком збору';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'За типом картки, далі випадково';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'За випадковою нотаткою, далі за типом картки';

  @override
  String get deckOptionsSortRandom => 'Випадково';

  @override
  String get deckOptionsNewReviewMix => 'Порядок нових/пригадувальних';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Порядок навчальних/пригадувальних для наступного дня';

  @override
  String get deckOptionsMixWithReviews => 'Перемішати з пригадувальними';

  @override
  String get deckOptionsMixAfterReviews => 'Показувати після пригадувальних';

  @override
  String get deckOptionsMixBeforeReviews => 'Показувати перед пригадувальними';

  @override
  String get deckOptionsReviewOrder =>
      'Порядок сортування пригадувальних карток';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'За датою пригадування, далі - випадково';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'За датою пригадування, далі - за колодою';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'За колодою. далі - за датою пригадування';

  @override
  String get deckOptionsReviewIntervalsAscending => 'За зростанням інтервалів';

  @override
  String get deckOptionsReviewIntervalsDescending => 'За спаданням інтервалів';

  @override
  String get deckOptionsReviewEaseAscending => 'За зростанням легкості';

  @override
  String get deckOptionsReviewEaseDescending => 'За спаданням легкості';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'За зростанням складності';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'За спаданням складності';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'За легкістю пригадування';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'За складністю пригадування';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Відносне прострочення';

  @override
  String get deckOptionsReviewRandom => 'Випадково';

  @override
  String get deckOptionsReviewAdded => 'В порядку додавання';

  @override
  String get deckOptionsReviewReverseAdded => 'Спочатку додані останніми';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Розширені налаштування';

  @override
  String get deckOptionsAdvancedRevert =>
      'Повернути цей параметр до стандартного значення.';

  @override
  String get deckOptionsCustomScheduling => 'Індивідуальне планування';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Впливає на всю колекцію. Використовуйте на свій страх і ризик!';

  @override
  String get deckOptionsMaximumInterval => 'Максимальний інтервал';

  @override
  String get deckOptionsHistoricalRetention => 'Історична затримка';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'За відсутності окремих записів у історії пригадувань, ВПІП повинен їх заповнити. Типово,\nвін припускає, що у старих пригадуваннях запам\'яталось 90% матеріалу. Якщо старе значення затримки\nбули значно вищими чи нижчими за 90%, зі зміною цього параметру ВПІП краще апроксимує\nвідсутні пригадування.\n\nІсторія пригадувань може бути неповною з двох причин:\n1. Було увімкнено опцію \'ігнорувати попередні пригадування\';\n2. Ви видалили записи про пригадування щоб звільнити місце або імпортували матеріал з іншої програми,\nяка використовує планувальник розподіленого пригадування.\n\nОстаннє є малоймовірним, тому цей параметр не слід змінювати, якщо опція була вимкнутою.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Гранична кількість днів очікування на пригадування. Коли пригадувальна\nкартка досягне цього значення, `Тяжко`, `Добре` і `Легко` встановлюватимуть\nту ж саму затримку. Зменшення значення збільшить Ваше навантаження.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Не радимо встановлювати значення максимального інтервалу менше 6 місяців.';

  @override
  String get deckOptionsStartingEase => 'Початкова легкість';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Коефіцієнт легкості для нових карток. Типово, кнопка `Добре` щойно вивченої\nкартки встановлює наступне пригадування через 2.5 інтервали поточної затримки.';

  @override
  String get deckOptionsEasyBonus => 'Бонус легкості';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Додатковий коефіцієнт який застосовується до інтервалу пригадувальної\nкартки, коли Ви оцінили її як `Легко`.';

  @override
  String get deckOptionsIntervalModifier => 'Модифікатор інтервалу';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Цей множник застосовується до всіх пригадувань, і невеликі зміни можуть зробити\nпланування у Anki більш консервативними чи агресивними. Зверніться до\nдовідника перед зміною цього параметру.';

  @override
  String get deckOptionsHardInterval => 'Інтервал для «Тяжко»';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Коефіцієнт, який застосовується до пригадувальної картки при відповіді `Тяжко`.';

  @override
  String get deckOptionsNewInterval => 'Новий інтервал';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Коефіцієнт, який застосовується до пригадувальної картки, при відповіді `Знову`.';

  @override
  String get noteEditorSave => 'Зберегти';

  @override
  String get noteEditorCancel => 'Скасувати';

  @override
  String get noteEditorAdd => 'Додати';

  @override
  String get noteEditorDone => 'Підтвердити';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Картка';

  @override
  String get cardInfoCardId => 'Індекс картки';

  @override
  String get cardInfoNoteId => 'Індекс нотатки';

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
  String get cardInfoInterval => 'Інтервал';

  @override
  String get cardInfoReviews => 'Повторення';

  @override
  String get cardInfoLapses => 'Невдачі';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Теги';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Додано';

  @override
  String get cardInfoFirstReview => 'Вперше повторена';

  @override
  String get cardInfoLatestReview => 'Останнє повторення';

  @override
  String get cardInfoDueDate => 'Пригадати';

  @override
  String get cardInfoStatsInterval => 'Інтервал';

  @override
  String get cardInfoEase => 'Легкість';

  @override
  String get cardInfoStatsReviews => 'Повторень';

  @override
  String get cardInfoStatsLapses => 'Невдачі';

  @override
  String get cardInfoAverageTime => 'Середній час відповіді';

  @override
  String get cardInfoTotalTime => 'Загальний час';

  @override
  String get cardInfoStatsType => 'Тип картки';

  @override
  String get cardInfoNotetype => 'Тип нотаток';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Рейтинг';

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
  String get mediaCheck => 'Перевірити медіа-файли';

  @override
  String get mediaCheckLoading => 'Перевіряємо мультимедіа…';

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
  String get mediaCheckDeleteUnused => 'Видалити невикористане';

  @override
  String get mediaCheckConfirmTrash => 'Видалити невикористані медіа-файли?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Відновити видалене';

  @override
  String get mediaCheckEmptyTrash => 'Спорожнити кошик';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Без мітки';

  @override
  String get mediaCheckMissingTag => 'без медіа';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Перевірити медіа-файли';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Сьогодні';

  @override
  String get statisticsYesterday => 'Вчора';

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
  String get statisticsEaseGraph => 'Кнопки відповідей';

  @override
  String get statisticsDifficultyGraph => 'Складність';

  @override
  String get statisticsRetrievabilityGraph => 'легкість пригадування';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Стабільність';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Діапазон';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Щоденне навантаження';

  @override
  String get statisticsGraphBacklog => 'Відставання';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Вчора';

  @override
  String get statisticsPeriodWeek => 'Минулого тижня';

  @override
  String get statisticsPeriodMonth => 'Минулого місяця';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Минулого року';

  @override
  String get statisticsPeriodAllTime => 'За весь час';

  @override
  String get statisticsTypeLearning => 'Навчання';

  @override
  String get statisticsTypeRelearning => 'Перенавчання';

  @override
  String get statisticsTypeYoung => 'Незрілі';

  @override
  String get statisticsTypeMature => 'Зрілі';

  @override
  String get statisticsTypeFiltered => 'Відфільтровано';

  @override
  String get statisticsHoursTotal => 'Разом';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Вивчено';

  @override
  String get statisticsRetentionFailed => 'Забуто';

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
  String get statisticsSavePdf => 'Зберегти в форматі PDF';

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
  String get statisticsPrintAverage => 'Середнє';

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
  String get statisticsPrintYes => 'Так';

  @override
  String get statisticsPrintNo => 'Ні';

  @override
  String get emptyCardsTitle => 'Порожні картки';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Нема порожніх карток.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Видалити порожні картки';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Видалення…';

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
