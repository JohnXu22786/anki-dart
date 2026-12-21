// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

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
  String get reviewerBack => 'بازگشت';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'شروع کنید';

  @override
  String get tryAgain => 'تلاش دوباره';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'مجموعه باز نشد';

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
  String get collectionDefaultDeck => 'پیش‌فرض';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'پایه (و کارت وارونه)';

  @override
  String get collectionBasicOptionalReversed => 'پایه (کارت انتخابی وارونه)';

  @override
  String get collectionCloze => 'جاخالی';

  @override
  String get collectionFront => 'جلو';

  @override
  String get collectionBack => 'پشت';

  @override
  String get collectionAddReverse => 'اضافه کردن معکوس';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'اضافی پشت';

  @override
  String get collectionComments => 'نظرات';

  @override
  String get collectionCardOne => 'کارت 1';

  @override
  String get collectionCardTwo => 'کارت 2';

  @override
  String get collectionImageOcclusion => 'پوشاندن تصویر';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'تصویر';

  @override
  String get collectionHeader => 'سرتیتر';

  @override
  String get collectionToggleMasks => 'تغییر پوشش ها';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'تنظیمات';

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
  String get preferencesGeneral => 'عمومی';

  @override
  String get preferencesTheme => 'تِم';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'روشن';

  @override
  String get preferencesThemeDark => 'تیره';

  @override
  String get preferencesLanguage => 'زبان';

  @override
  String get preferencesLanguageSystem => 'زبان دستگاه';

  @override
  String get preferencesAccessibility => 'قابلیت دسترسی';

  @override
  String get preferencesBrowser => 'مرورگر کارت';

  @override
  String get preferencesBrowserFontSize => 'تغییر اندازه فونت مرورگر کارت';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'نمایش نام فایل‌ها در مرورگر کارت';

  @override
  String get preferencesControls => 'کنترل ها';

  @override
  String get preferencesGestures => 'فعالسازی حرکات لمسی';

  @override
  String get preferencesGesturesSummary =>
      'استفاده از حرکات و ضربات لمسی برای انجام کارهایی مثل پاسخ دادن و ویرایش کارت‌ها.';

  @override
  String get preferencesReviewer => 'صفحه مطالعه';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'نمایش دکمه‌های پاسخدهی';

  @override
  String get preferencesHideHardAndEasy =>
      'دکمه \"دشوار\" و \"آسان\" را پنهان کن';

  @override
  String get preferencesCenterVertically => 'تراز در وسط';

  @override
  String get preferencesAnswerButtonPosition => 'موقعیت دکمه های پاسخ';

  @override
  String get preferencesPositionTop => 'بالا';

  @override
  String get preferencesPositionBottom => 'پایین';

  @override
  String get preferencesPositionHidden => 'هیچ کدام';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'لمس صفحه 9 قسمت';

  @override
  String get preferencesCornerGesturesSummary =>
      'اجازه بده برای حرکات لمس در گوشه های صفحه';

  @override
  String get preferencesSwipeSensitivity => 'حساسیت حرکت لمسی';

  @override
  String get preferencesDoubleTapTimeout => 'فاصله زمانی دو بار زدن';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'پروفایل‌ها';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'اضافه کردن پروفایل';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'افزودن';

  @override
  String get deckPickerAdd => 'افزودن';

  @override
  String get save => 'ذخیره';

  @override
  String get cardTemplateEditorTitle => 'انواع کارت';

  @override
  String get cardTemplate => 'قالب';

  @override
  String get cardTemplateFrontTab => 'سوال';

  @override
  String get cardTemplateBackTab => 'پاسخ';

  @override
  String get cardTemplateStylingTab => 'تزئینات';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'اضافه کردن فیلد';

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
  String get cardTemplateQuestion => 'قالب جلو';

  @override
  String get cardTemplateAnswer => 'قالب پشت';

  @override
  String get cardTemplateCss => 'تزئینات';

  @override
  String get cardTemplateSaved => 'تغییرات ذخیره شد.';

  @override
  String get cardTemplateDiscardTitle => 'لغو تغییرات؟';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'صرف‌نظر کردن';

  @override
  String get editCardTemplates => 'ویرایش کارتها';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'لغو';

  @override
  String get deckPickerCancel => 'لغو';

  @override
  String get rename => 'تغییر نام';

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
  String get close => 'بستن';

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
  String get deckPickerTitle => 'دسته‌ها';

  @override
  String get deckPickerSyncAccount => 'همگام‌سازی حساب';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'دسته‌ها';

  @override
  String get searchDecks => 'جستجو در تمام دسته‌ها';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'بستن';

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
  String get addReminder => 'افزودن یادآوری';

  @override
  String get editReminder => 'ویرایش یادآور مرور';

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
  String get addDeckReminder => 'افزودن یادآوری';

  @override
  String get addAllDecksReminder => 'افزودن یادآوری';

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
  String get checkDatabase => 'بررسی دیتابیس';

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
  String get databaseCheckProgressTitle => 'بررسی دیتابیس';

  @override
  String get databaseCheckStageIntegrity => 'در حال بررسی مجموعه...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'در حال بررسی کارت‌ها...';

  @override
  String get databaseCheckStageNotes => 'در حال بررسی یادداشت‌ها...';

  @override
  String get databaseCheckStageHistory => 'در حال بررسی تاریخچه...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'پایگاه داده بازسازی و بهینه‌سازی شد.';

  @override
  String get databaseCheckCorrupt =>
      'مجموعه خراب است. لطفاً مجموعه را از یک فایل پشتیبان خودکار بازیابی کنید.';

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
      other: 'تعداد $count مشخصات کارت خراب تعمیر شد.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'زمان آخرین مرور به $count کارت اضافه شد.',
      one: 'زمان آخرین مرور به $count کارت اضافه شد.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعداد $count کارت فاقد یادداشت حذف شد.',
      one: 'تعداد $count کارت فاقد یادداشت حذف شد.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعداد $count دستۀ مفقود تعمیر شد.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعداد $count یادداشت با تعداد فیلد اشتباه حذف شد.',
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
      other: 'تعداد $count کارت دارای قالب تکراری حذف شد.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعداد $count کارت فاقد قالب حذف شد.',
      one: 'تعداد $count کارت فاقد قالب حذف شد.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعداد $count ورودی مرور دارای مشخصات اشتباه تعمیر شد.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعداد $count یادداشت با کاراکترهای اشتباه utf8 اصلاح شدند.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعداد $count آبجکت با timestamps در آینده ثابت شد.',
      one: 'تعداد $count آبجکت با timestamps در آینده ثابت شد.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'آمارها';

  @override
  String get statisticsDecks => 'دسته‌ها';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'لطفاً از عملکرد \"بررسی دیتابیس\" استفاده کنید، سپس دوباره امتحان کنید.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'مرور کردن';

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
  String get newCards => 'جدید';

  @override
  String get learningCards => 'در حال یادگیری';

  @override
  String get reviewCards => 'موعد';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'دريافت كارتهاي اشتراكي';

  @override
  String get createDeck => 'ایجاد دسته';

  @override
  String get createFilteredDeck => 'ایجاد دسته فیلتر شده';

  @override
  String get create => 'ایجاد';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'نام جدید:';

  @override
  String get deckNameExists => 'نامی با این عنوان موجود است';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'آخرین دیده شده در ابتدا';

  @override
  String get filteredDeckOrderRandom => 'تصادفی';

  @override
  String get filteredDeckOrderIntervalsAscending => 'افزایش بازه‌های زمانی';

  @override
  String get filteredDeckOrderIntervalsDescending => 'کاهش بازه‌های زمانی';

  @override
  String get filteredDeckOrderLapses => 'بیشترین اشتباه';

  @override
  String get filteredDeckOrderAdded => 'بر اساس زمان افزودن کارت';

  @override
  String get filteredDeckOrderDue => 'موعد';

  @override
  String get filteredDeckOrderReverseAdded =>
      'آخرین اضافه شده در ابتدا قرار بگیرد';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Retrievability ascending';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Retrievability descending';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'تأخیر نسبی';

  @override
  String get filter => 'فیلتر';

  @override
  String get search => 'جست‌و‌جو';

  @override
  String get limitTo => 'محدود به';

  @override
  String get cardsSelectedBy => 'کارت | ترتیب نمایش:';

  @override
  String get orderAdded => 'بر اساس زمان افزودن کارت';

  @override
  String get orderDue => 'بر اساس موعد مرور';

  @override
  String get orderRandom => 'تصادفی';

  @override
  String get enableSecondFilter => 'فعال‌سازی فیلتر ثانویه';

  @override
  String get secondSearch => 'فیلتر 2';

  @override
  String get secondLimit => 'محدود به';

  @override
  String get options => 'گزینه ها';

  @override
  String get rescheduleCards =>
      'کارت‌ها بر اساس پاسخ من در این دسته زمانبندی شود';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'حتی اگر خالی باشد، این دسته را ایجاد/به‌روزرسانی کنید';

  @override
  String get build => 'ایجاد کردن';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'افزودن یادداشت';

  @override
  String get browseCards => 'مشاهده کارت‌ها';

  @override
  String get rebuildFilteredDeck => 'بازسازی';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'تغییر نام دسته';

  @override
  String get createSubdeck => 'ایجاد زیردسته';

  @override
  String get deckOptions => 'تنظیمات دسته';

  @override
  String get deckOptionsNewLimit => 'کارت‌های جدید/روز';

  @override
  String get deckOptionsReviewLimit => 'حداکثر مرور/روز';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'کارت‌های جدید/روز';

  @override
  String get deckOptionsReviewDeckLimit => 'حداکثر مرور/روز';

  @override
  String get deckOptionsNewTodayLimit => 'کارت‌های جدید/روز';

  @override
  String get deckOptionsReviewTodayLimit => 'حداکثر مرور/روز';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'کارت‌های جدید محدودیت مرور را نادیده می‌گیرند.';

  @override
  String get deckOptionsApplyAllParentLimits => 'محدودها از بالا شروع می‌شوند';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Desired retention';

  @override
  String get deckOptionsIgnoreBeforeDate => 'Ignore cards reviewed before';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'If set, cards reviewed before the provided date will be ignored when optimizing FSRS parameters. This can be useful if you imported someone else\'s scheduling data, or have changed the way you use the answer buttons.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange => 'Reschedule cards on change';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Rescheduling adds a review entry to each affected card and may make many cards due. Use sparingly.';

  @override
  String get deckOptionsLearningStepsTitle => 'مراحل یادگیری';

  @override
  String get deckOptionsLearningStepsDescription =>
      'مراحل با فاصله (Space) جدا می‌شوند. هنگام فشار دادن `دوباره` روی یک کارت جدید\nنخستین مرحله استفاده می‌شود. این مقدار به صورت پیش‌فرض 1 دقیقه است.\nدکمه `خوب` باعث می‌شود کارت به مرحله بعدی برود، این مقدار به صورت پیش‌فرض\n10 دقیقه است. هنگامی که همه مراحل یادگیری گذرانده شد، کارت به کارت مرور تبدیل\nخواهد شد و یک روز دیگر نمایش داده خواهد شد. مراحل معمولاً دقیقه (مثلاً`1m`) یا روز (مثلاً `2d`) هستند ولی ساعت (مثلاً `1h`) و ثانیه (مثلاً `30s`) نیز پشتیبانی می‌شوند.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'بازنشانی این گزینه به مقدار پیش‌فرض.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'بازه زمانی فارغ شدن کارت باید حداقل هم‌اندازه با آخرین قدم یادگیری شما باشد.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'بازه زمانی فارغ شدن کارت';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'مدت آسانی';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'بازنشانی این گزینه به مقدار پیش‌فرض.';

  @override
  String get deckOptionsBurySiblingsTitle => 'دفن کردن';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'کارت‌هایی که از یک نوع هستند (مثلاً کارت‌های جاخالی که از یک\nیادداشت ساخته می‌شوند) با تأخیر نمایش داده شوند یا خیر.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'بازنشانی این گزینه به مقدار پیش‌فرض.';

  @override
  String get deckOptionsBuryNew => 'کارت‌های جدید مرتبط تا روز بعد دفن شوند';

  @override
  String get deckOptionsBuryNewDescription =>
      'دفن کردن کارت‌های جدید مرتبط تا روز بعد';

  @override
  String get deckOptionsBuryReviews =>
      'کارت‌های مرور مرتبط تا روز بعد دفن شوند';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'دفن کردن مرورهای مرتبط تا روز بعد';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Bury interday learning siblings';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Hide related cards in interday learning until the next day after studying a card.';

  @override
  String get deckOptionsAudioTitle => 'صدا';

  @override
  String get deckOptionsAudioRevert => 'بازنشانی این گزینه به مقدار پیش‌فرض.';

  @override
  String get deckOptionsDisableAutoplay => 'صدا به صورت خودکار پخش نشود';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'When enabled, Anki will not play audio automatically. It can be played manually by clicking/tapping on an audio icon, or by using the Replay action.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'هنگام پخش پاسخ، سوال رد شود';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'اینکه هنگام استفاده از پخش صدا در هنگام نمایش پاسخ\nصدای موجود در طرف سوال نیز پخش شود یا نه.';

  @override
  String get deckOptionsTimerTitle => 'زمان سنج';

  @override
  String get deckOptionsTimerRevert => 'بازنشانی این گزینه به مقدار پیش‌فرض.';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'حداکثر زمان پاسخ (ثانیه)';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'حداکثر زمان به ثانیه که برای مرور یک کارت ثبت خواهد شد. اگر\nزمان بیشتری برای مرور یک کارت ثبت شود (برای مثال به دلیل اینکه\nشما پشت سیستم نبودید) این زمان حداکثر به عنوان زمان مرور کارت\nثبت خواهد شد.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki can schedule your reviews more efficiently when you keep each question short.';

  @override
  String get deckOptionsShowAnswerTimer => 'نمایش زمان سنج پاسخ';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'در صفحه مرور کارت‌ها، یک زمان سنج نشان می‌دهد که زمانی که\nصرف مرور یک کارت می‌شود (به ثانیه) را نشان می‌دهد.';

  @override
  String get deckOptionsStopTimerOnAnswer => 'Stop on-screen timer on answer';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Whether to stop the on-screen timer when the answer is revealed. This doesn\'t affect statistics.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'بازه زمانی آسان باید حداقل هم‌اندازه با بازه زمانی فارغ شدن کارت باشد.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'With FSRS enabled, learning steps of one day or longer are not recommended.';

  @override
  String get deckOptionsLapsesTitle => 'اشتباهات';

  @override
  String get deckOptionsRelearningSteps => 'قدم‌های یادگیری مجدد';

  @override
  String get deckOptionsMinimumLapseInterval => 'کمترین وقفه';

  @override
  String get deckOptionsLeechThreshold => 'آستانه علامتگذاری به عنوان خیلی سخت';

  @override
  String get deckOptionsLeechAction => 'عمل در کارت‌های سخت';

  @override
  String get deckOptionsLeechSuspendCard => 'تعلیق کارت';

  @override
  String get deckOptionsLeechTagOnly => 'فقط برچسب';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'بازنشانی این گزینه به مقدار پیش‌فرض.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'When FSRS is enabled, steps of 1 day or more are not recommended.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'بازه زمانی فراموشی کارت باید حداقل هم‌اندازه با آخرین قدم یادگیری مجدد شما باشد.';

  @override
  String get deckOptionsNewCardOrderTitle => 'ترتیب ورود';

  @override
  String get deckOptionsNewCardOrderDue =>
      'به ترتیب (قدیمی‌ترین کارت در ابتدا)';

  @override
  String get deckOptionsNewCardOrderRandom => 'تصادفی';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Random insertion can conflict with the v3 scheduler. Sequential order is recommended.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'روزهای آسان';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'دوشنبه';

  @override
  String get deckOptionsEasyDayTuesday => 'سه‌شنبه';

  @override
  String get deckOptionsEasyDayWednesday => 'چهارشنبه';

  @override
  String get deckOptionsEasyDayThursday => 'پنجشنبه';

  @override
  String get deckOptionsEasyDayFriday => 'جمعه';

  @override
  String get deckOptionsEasyDaySaturday => 'شنبه';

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
  String get deckOptionsEasyDaySunday => 'یکشنبه';

  @override
  String get deckOptionsEasyDayMinimum => 'حداقل';

  @override
  String get deckOptionsEasyDayReduced => 'کاهش‌یافته';

  @override
  String get deckOptionsEasyDayNormal => 'عادی';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Set at least one day to Normal so reviews can be scheduled.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Changing Easy Days can affect existing review schedules. To update them now, enable FSRS rescheduling before you save.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'پیش‌تنظیم';

  @override
  String get deckOptionsFsrsThisDeckTab => 'این بسته';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll =>
      'Optimize FSRS parameters for all presets';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => 'Save and optimize all';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'optimize FSRS parameters';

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
      other: '$reviews reviews',
      one: '$reviews review',
    );
    return '$percent% of $_temp0';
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
    return 'Preset $current of $total';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews مرور',
      one: '$reviews مرور',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent =>
      'Compute FSRS parameters for this preset';

  @override
  String get deckOptionsFsrsParameters => 'FSRS parameters';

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
      'FSRS parameters must be finite numbers that fit in Float32.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Check health when computing current-preset parameters';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'تلاش مجدد';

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
      'FSRS parameters are already optimal.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'No review history is available for FSRS computation.';

  @override
  String get deckOptionsFsrsGoodFit => 'The FSRS health check passed.';

  @override
  String get deckOptionsFsrsBadFit =>
      'The FSRS health check suggests a poor fit.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Evaluate legacy FSRS parameters';

  @override
  String get deckOptionsFsrsLegacyCancel => 'لغو';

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
      'No review history is available for legacy FSRS evaluation.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'There is not enough review data to evaluate these FSRS parameters.';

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
  String get deckQuestionAction => 'Question action';

  @override
  String get deckAnswerAction => 'Answer action';

  @override
  String get deckSecondsToShowQuestion => 'Seconds to show question';

  @override
  String get deckSecondsToShowAnswer => 'Seconds to show answer';

  @override
  String get deckWaitForAudio => 'توقف برای صوت';

  @override
  String get deckAutoAdvanceShowAnswer => 'نمایش پاسخ';

  @override
  String get deckAutoAdvanceShowReminder => 'Show reminder';

  @override
  String get deckAutoAdvanceBuryCard => 'دفن کردن کارت';

  @override
  String get deckAutoAdvanceAnswerAgain => 'پاسخ دوباره';

  @override
  String get deckAutoAdvanceAnswerGood => 'پاسخ خوب';

  @override
  String get deckAutoAdvanceAnswerHard => 'پاسخ سخت';

  @override
  String get deckOptionsDiscardTitle => 'لغو تغییرات؟';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'صرف‌نظر کردن';

  @override
  String get customStudy => 'مطالعۀ سفارشی';

  @override
  String get exportDeck => 'صدور دسته';

  @override
  String get exportDialogTitle => 'صدور دسته';

  @override
  String get exportFormat => 'فرمت صادر کردن';

  @override
  String get exportScope => 'دسته‌ها';

  @override
  String get allDecks => 'تمام دسته‌ها';

  @override
  String get exportCollection => 'فایل مجموعۀ آنکی';

  @override
  String get exportApkg => 'فایل دستۀ آنکی';

  @override
  String get exportNotes => 'یادداشت در فرمت ساده (Plain Text)';

  @override
  String get exportCards => 'کارت‌ها در فرمت متن ساده (پلین تکست)';

  @override
  String get export => 'خروجی‌گرفتن';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'وارد کردن';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'وارد کردن فایل ...';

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
  String get exportReadyTitle => 'خروجی آماده است';

  @override
  String get exportSave => 'ذخیره';

  @override
  String get exportShare => 'اشتراک گزاری';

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
  String get includeScheduling => 'اطلاعات زمان‌بندی نیز شامل شوند';

  @override
  String get includeDeckConfigs => 'دسته حاضر را شامل شود';

  @override
  String get includeMedia => 'رسانه شامل شود';

  @override
  String get includeLegacy =>
      'از نسخه های قدیمی آنکی پشتیبانی شود (فایل های کندتر/بزرگتر)';

  @override
  String get includeHtml => 'دربرگرفتن HTML و مراجع چندرسانه‌ای';

  @override
  String get includeTags => 'برچسب‌ها شامل شوند';

  @override
  String get includeDeckName => 'نام دسته درج شود';

  @override
  String get includeNotetypeName => 'نام یادداشت درج شود';

  @override
  String get includeGuid => 'شناسه منحصر به فرد درج شود';

  @override
  String get unbury => 'لغو مخفی‌کردن/تعلیق';

  @override
  String get createShortcut => 'ایجاد میان‌بر';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'صفحه اصلی شما به AnkiDroid اجازه میانبور اضافه کردن نمیدهد';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'خطا در افزودن میانبُر: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'ویرایش توضیح';

  @override
  String get deckDescriptionLabel => 'توضیحات';

  @override
  String get deckDescriptionMarkdown => 'قالب‌بندی به فرمت مارک‌داون';

  @override
  String get deckDescriptionSaved => 'توضیح به‌روز شد';

  @override
  String get deckDescriptionDiscardTitle => 'لغو تغییرات؟';

  @override
  String get deckDescriptionDiscardMessage => 'لغو تغییرات؟';

  @override
  String get deckDescriptionDiscard => 'صرف‌نظر کردن';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'حذف دسته';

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
  String get browserSearchHint => 'جست و جو';

  @override
  String get browserManageColumns => 'مدیریت ستون ها';

  @override
  String get browserColumnOptions => 'مدیریت ستون ها';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'در نظر نگرفتن ستون ها';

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
  String get browserHistoryAllCards => 'همه کارتها';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'مشاهدهٔ بیشتر';

  @override
  String get browserHistoryShowLess => 'مشاهدهٔ کمتر';

  @override
  String get browserHistoryClear => 'پاک‌سازیٔ تاریخچه';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'همۀ مجموعه';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'دسته‌ها';

  @override
  String get browserFilterNoteTypes => 'نوع یادداشت‌ها';

  @override
  String get browserFilterTags => 'برچسب ها';

  @override
  String get browserFilterFlags => 'پرچم ها';

  @override
  String get browserFilterCardStates => 'وضعیت کارت';

  @override
  String get browserFilterFlagNone => 'بی‌نشانه';

  @override
  String get browserFilterFlagRed => 'قرمز';

  @override
  String get browserFilterFlagOrange => 'نارنجی';

  @override
  String get browserFilterFlagGreen => 'سبز';

  @override
  String get browserFilterFlagBlue => 'آبی';

  @override
  String get browserFilterFlagPink => 'صورتی';

  @override
  String get browserFilterFlagTurquoise => 'فیروزه‌ای';

  @override
  String get browserFilterFlagPurple => 'ارغوانی';

  @override
  String get browserFilterCardStateNew => 'جدید';

  @override
  String get browserFilterCardStateLearning => 'در حال یادگیری';

  @override
  String get browserFilterCardStateReview => 'مرور';

  @override
  String get browserFilterCardStateBuried => 'دفن شده';

  @override
  String get browserFilterCardStateSuspended => 'معلق';

  @override
  String get browserSaveSearch => 'ذخیره جستجو';

  @override
  String get browserSavedSearches => 'جستجو های من';

  @override
  String get browserSavedSearchName => 'نام گذاری جستجوی فعلی';

  @override
  String get browserSavedSearchDuplicate => 'نام وجود دارد';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'سوال';

  @override
  String get browserColumnAnswer => 'پاسخ';

  @override
  String get browserColumnSortField => 'فیلد مرتب‌سازی';

  @override
  String get browserColumnDeck => 'دسته';

  @override
  String get browserColumnTags => 'برچسب ها';

  @override
  String get browserColumnCards => 'کارتها';

  @override
  String get browserColumnCardType => 'نوع کارت';

  @override
  String get browserColumnNoteType => 'نوع یادداشت';

  @override
  String get browserColumnDue => 'موعد';

  @override
  String get browserColumnEase => 'میزان آسانی';

  @override
  String get browserColumnAverageEase => 'میانگین آسانی';

  @override
  String get browserColumnCardModified => 'تغییر کرده';

  @override
  String get browserColumnCreated => 'ایجادشده';

  @override
  String get browserColumnNoteModified => 'ویرایش شده';

  @override
  String get browserColumnInterval => 'بازۀ زمانی';

  @override
  String get browserColumnAverageInterval => 'میانگین بازه زمانی';

  @override
  String get browserColumnLapses => 'تعداد اشتباه';

  @override
  String get browserColumnReviews => 'نظرات';

  @override
  String get browserColumnFsrsDifficulty => 'سختی';

  @override
  String get browserColumnFsrsRetrievability => 'بازیابی‌پذیری';

  @override
  String get browserColumnFsrsStability => 'پایداری';

  @override
  String get browserColumnOriginalPosition => 'موقعیت';

  @override
  String get browserDueFiltered => '(فیلترشده)';

  @override
  String get browserNew => 'جدید';

  @override
  String browserDueNew(int count) {
    return 'جدید #$count';
  }

  @override
  String get browserLearning => '(یادگیری)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount ثانیه';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ثانیه',
      one: '$count ثانیه',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount دقیقه';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count دقیقه',
      one: '$count دقیقه',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount ساعت';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ساعت',
      one: '$count ساعت',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount روز';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count روز',
      one: '$count روز',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount ماه';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ماه',
      one: '$count ماه',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount سال';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count سال',
      one: '$count سال',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'نمایش کارت‌ها یا یادداشت‌ها';

  @override
  String get browserModeCards => 'کارتها';

  @override
  String get browserModeNotes => 'یادداشت‌ها';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'مرور کردن';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'زمان سوال گذشت';

  @override
  String get reviewerAnswerReminder => 'زمان پاسخ سپری شده است';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'نمایش پاسخ';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'ضبط';

  @override
  String get reviewerStopVoiceRecording => 'توقف';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'پخش';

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
  String get reviewerAgain => 'دوباره';

  @override
  String get reviewerHard => 'سخت';

  @override
  String get reviewerGood => 'خوب';

  @override
  String get reviewerEasy => 'آسان';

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
  String get reviewerTimeboxTitle => 'جعبه زمان رسیده';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps تا از کارت‌ها در $duration مطالعه شد',
      one: '$reps کارت در $duration مطالعه شد',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقیقه',
      one: '$minutes دقیقه',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'ادامه';

  @override
  String get reviewerTimeboxFinish => 'پایان';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'تلاش دوباره';

  @override
  String get browserPreviewMark => 'تغییر وضعیت علامت';

  @override
  String get browserPreviewFlag => 'نشانه';

  @override
  String get browserPreviewEdit => 'ویرایش یادداشت';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'بی‌نشانه';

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
  String get browserPreviewPrevious => 'بازگشت';

  @override
  String get browserPreviewNext => 'بعدی';

  @override
  String get browserPreviewShowAnswer => 'نمایش پاسخ';

  @override
  String get browserPreviewBackSideOnly => 'فقط پشت کارت را تغییر بده';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current از $total';
  }

  @override
  String get browserPreview => 'پیش نمایش';

  @override
  String get browserEdit => 'ویرایش';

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
    return '$action لغو شد';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'برگرداندن $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'دوباره انجام بده $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action لغو شد';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'دوباره انجام بده $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'بازگردانی';

  @override
  String get browserRedoBulkAction => 'انجام مجدد';

  @override
  String get browserSuspend => 'معلق کردن';

  @override
  String get browserBury => 'از نظر مخفی کردن';

  @override
  String get browserDelete => 'حذف';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'تغییر تنظیم صفحه نمایش';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'فعال';

  @override
  String get browserSortOtherSection => 'در دسترس';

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
  String get noteEditorTitle => 'ویرایش یادداشت';

  @override
  String get noteEditorAddTitle => 'افزودن یادداشت';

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
  String get noteEditorSaving => 'ذخیره یادداشت';

  @override
  String get noteEditorSaved => 'یادداشت ذخیره شد';

  @override
  String get noteEditorManageTypes => 'مدیریت نوع یادداشت‌ها';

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
  String get noteEditorTags => 'برچسب ها';

  @override
  String get noteEditorEditTags => 'ویرایش برچسب‌ها';

  @override
  String get noteEditorAddTag => 'اضافه نمودن برچسب';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'این برچسب از قبل وجود دارد';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'فیلترکردن برچسب ها';

  @override
  String get noteEditorDeck => 'دسته';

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
  String get noteEditorNoteType => 'یادداشت';

  @override
  String get noteEditorChooseDeck => 'انتخاب دسته';

  @override
  String get noteEditorFilterDecks => 'جستجو در تمام دسته‌ها';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'فیلد اول خالی است.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'امکان افزودن وجود ندارد. یا هیچ انسدادی اضافه نکرده اید یا فیلد اول خالی است.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'حذف نوع کلوز فقط برای یادداشت های نوع کلوز عمل می‌کند';

  @override
  String get noteEditorFieldNotCloze =>
      'جاخالی فقط در فیلدهای با فیلتر \'cloze:\'عمل می‌کند. این فیلد معمولاً فیلد اول است.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'انجام شد';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'در حال حذف دسته کارت…';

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
  String get undoDeckDeletion => 'بازگردانی';

  @override
  String get redoDeckDeletion => 'انجام مجدد';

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
  String get undoDeckUnbury => 'بازگردانی';

  @override
  String get redoDeckUnbury => 'انجام مجدد';

  @override
  String get customStudyCardStateOrTag => 'مطالعه بر اساس وضعیت کارت یا برچسب';

  @override
  String get customStudyNewCardsOnly => 'فقط کارت‌های جدید';

  @override
  String get customStudyDueCardsOnly => 'فقط کارت‌های در مرحلۀ مرور';

  @override
  String get customStudyReviewCardsRandom =>
      'همۀ کارت‌ها در مرحلۀ مرور به‌صورت تصادفی';

  @override
  String get customStudyAllCardsRandom =>
      'همۀ کارت‌ها به‌صورت تصادفی (عدم تغییر زمان‌بندی کارت)';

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
  String get reviewAhead => 'مرور پیش از موعد';

  @override
  String get reviewAheadDays => 'مرور پیش از موعد به اندازۀ';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'مرور کارتهای فراموش شده';

  @override
  String get forgottenCardsDays => 'مرور کارت‌های فراموش شده در';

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
  String get previewNewCards => 'پیش نمایش کارتهای جدید';

  @override
  String get previewNewCardsDays => 'پیش‌نمایش کارت‌های جدید اضافه شده در آخر';

  @override
  String get increaseTodaysNewLimit => 'افزایش تعداد کارت‌های جدید امروز';

  @override
  String get increaseTodaysReviewLimit => 'افزایش تعداد کارت‌های مرور امروز';

  @override
  String availableNewCards(String countString) {
    return 'کارت های جدید موجود: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'کارت های قابل مرور موجود: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '(تعداد $count در طبقه های فرعی)';
  }

  @override
  String get ok => 'تایید';

  @override
  String get deckPickerOk => 'تایید';

  @override
  String get customStudyNoCards =>
      'هیچ کارتی با معیارهای مشروط شما مطابقت نداشت.';

  @override
  String get day => 'روز';

  @override
  String get days => 'روزها';

  @override
  String get fsrsSimulatorTitle => 'FSRS simulator';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen => 'Simulate retention';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Simulation days';

  @override
  String get fsrsSimulatorExtraCards => 'Additional new cards';

  @override
  String get fsrsSimulatorDesiredRetention => 'Desired retention (%)';

  @override
  String get fsrsSimulatorAdvanced => 'Advanced settings';

  @override
  String get fsrsSimulatorMaxInterval => 'بیشترین وقفه';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'کارت‌های جدید محدودیت مرور را نادیده می‌گیرند.';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspend leeches';

  @override
  String get fsrsSimulatorLeechThreshold =>
      'آستانه علامتگذاری به عنوان خیلی سخت';

  @override
  String get fsrsSimulatorSmooth => 'Smooth graph';

  @override
  String get fsrsSimulatorEasyDays => 'روزهای آسان';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simulate';

  @override
  String get fsrsSimulatorClearLast => 'Clear last run';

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
  String get fsrsSimulatorTime => 'Time cost';

  @override
  String get fsrsSimulatorMemorized => 'Accumulated knowledge';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Retention';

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
  String get fsrsSimulatorReviewOrder => 'ترتیب مرور';

  @override
  String get fsrsSimulatorOptimalRetention => 'Compute optimal retention';

  @override
  String get fsrsSimulatorComputeOptimalRetention => 'Compute recommendation';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iterations: $count';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Recommended desired retention: $retention%';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'The selected deck\'s current desired retention is below the recommendation.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Could not compute optimal retention.';

  @override
  String get fsrsReviewOrderDay => 'زمان مرور، سپس تصادفی';

  @override
  String get fsrsReviewOrderDayThenDeck => 'زمان مرور، سپس به ترتیب دسته';

  @override
  String get fsrsReviewOrderDeckThenDay => 'دسته، سپس به ترتیب تاریخ مرور';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'افزایش بازه زمانی';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'کاهش بازه زمانی';

  @override
  String get fsrsReviewOrderEaseAscending => 'افزایش سختی';

  @override
  String get fsrsReviewOrderEaseDescending => 'کاهش سختی';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Retrievability, lowest first';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Retrievability, highest first';

  @override
  String get fsrsReviewOrderRandom => 'تصادفی';

  @override
  String get deckOptionsDisplayOrderTitle => 'ترتیب نمایش';

  @override
  String get deckOptionsNewGatherPriority => 'ترتیب جمع‌آوری کارت‌های جدید';

  @override
  String get deckOptionsGatherDeck => 'دسته';

  @override
  String get deckOptionsGatherDeckThenRandomNotes => 'Deck, then random notes';

  @override
  String get deckOptionsGatherLowestPosition => 'ترتیب صعودی';

  @override
  String get deckOptionsGatherHighestPosition => 'ترتیب نزولی';

  @override
  String get deckOptionsGatherRandomNotes => 'Random notes';

  @override
  String get deckOptionsGatherRandomCards => 'Random cards';

  @override
  String get deckOptionsNewCardSortOrder => 'ترتیب نمایش کارت‌های جدید';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'قالب کارت، سپس به ترتیب جمع‌آوری';

  @override
  String get deckOptionsSortGather => 'به ترتیب جمع‌آوری';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'قالب کارت، سپس به صورت تصادفی';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'ابتدا یاداشت تصادفی، سپس نوع کارت';

  @override
  String get deckOptionsSortRandom => 'تصادفی';

  @override
  String get deckOptionsNewReviewMix => 'ترتیب کارت جدید/مرور';

  @override
  String get deckOptionsInterdayLearningMix =>
      'ترتیب نمایش کارت‌های یادگیری/مرور روزانه';

  @override
  String get deckOptionsMixWithReviews => 'ترکیب با کارت‌های مرور';

  @override
  String get deckOptionsMixAfterReviews => 'نمایش بعد از کارت‌های مرور';

  @override
  String get deckOptionsMixBeforeReviews => 'نمایش قبل از کارت‌های مرور';

  @override
  String get deckOptionsReviewOrder => 'ترتیب مرور';

  @override
  String get deckOptionsReviewDueDateThenRandom => 'زمان مرور، سپس تصادفی';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'زمان مرور، سپس به ترتیب دسته';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'دسته، سپس به ترتیب تاریخ مرور';

  @override
  String get deckOptionsReviewIntervalsAscending => 'افزایش بازه زمانی';

  @override
  String get deckOptionsReviewIntervalsDescending => 'کاهش بازه زمانی';

  @override
  String get deckOptionsReviewEaseAscending => 'افزایش سختی';

  @override
  String get deckOptionsReviewEaseDescending => 'کاهش سختی';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'ابتدا کارت‌های آسان';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => 'ابتدا کارت‌های سخت';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Ascending retrievability';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Descending retrievability';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'تأخیر نسبی';

  @override
  String get deckOptionsReviewRandom => 'تصادفی';

  @override
  String get deckOptionsReviewAdded => 'بر اساس زمان افزودن کارت';

  @override
  String get deckOptionsReviewReverseAdded =>
      'آخرین اضافه شده در ابتدا قرار بگیرد';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'پیشرفته';

  @override
  String get deckOptionsAdvancedRevert =>
      'بازنشانی این گزینه به مقدار پیش‌فرض.';

  @override
  String get deckOptionsCustomScheduling => 'زمانبندی سفارشی';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'همه مجموعه را تحت تأثیر قرار خواهد داد. با مسئولیت خود از این گزینه استفاده کنید!';

  @override
  String get deckOptionsMaximumInterval => 'بیشترین وقفه';

  @override
  String get deckOptionsHistoricalRetention => 'Historical retention';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'When some of your review history is missing, FSRS needs to fill in the gaps. By default, it will assume that when you did those old reviews, you remembered 90% of the material. If your old retention was appreciably higher or lower than 90%, adjusting this option will allow FSRS to better approximate the missing reviews.\n\nYour review history may be incomplete for two reasons:\n1. Because you\'re using the \'ignore cards reviewed before\' option.\n2. Because you previously deleted review logs to free up space, or imported material from a different SRS program.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'حداکثر تعداد روزهایی که برای نمایش مجدد کارت طول خواهد کشید.\nهنگامی که یک کارت به حداکثر میزان زمان مرور مجدد رسید، هر چهار دکمه\n`سخت`، `خوب`و `دوباره` زمان مرور مشابهی را به کارت خواهند داد.\nهرچه این مقدار کمتر باشد، میزان کارت‌های مروری شما در آینده بیشتر خواهند شد.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'A maximum interval less than 6 months is not recommended.';

  @override
  String get deckOptionsStartingEase => 'سهولت شروع';

  @override
  String get deckOptionsStartingEaseDescription =>
      'میزان آسانی که کارت‌ها بلافاصله بعد از خارج شدن از مرحله یادگیری خواهند داشت.\nبه صورت پیش‌فرض، فشار دادن دکمه `خوب` روی کارتی که تازه از مرحله یادگیری\nخارج شده است، زمان مرور بعدی را 2.5 برابر مرور قبلی خواهد کرد.';

  @override
  String get deckOptionsEasyBonus => 'جایزۀ آسانی';

  @override
  String get deckOptionsEasyBonusDescription =>
      'یک عامل تغییردهنده زمان مرور دیگر که هنگام انتخاب\nدکمه `آسان` زمان مرور بعدی را بیشتر خواهد کرد.';

  @override
  String get deckOptionsIntervalModifier => 'اصلاح بازه‌های زمانی';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'این عامل روی همه مرورها اعمال می‌شود. می‌توانید از تغییرات\nجزئی جهت افزایش یا کاهش میزان زمان کلی مرورها استفاده کنید.\nلطفاً قبل از تغییر این گزینه، راهنمای آنکی را مطالعه کنید.';

  @override
  String get deckOptionsHardInterval => 'بازۀ زمانی سخت';

  @override
  String get deckOptionsHardIntervalDescription =>
      'عامل تغییردهنده زمان مرور که در هنگام فشار دادن دکمه `سخت`\nروی یک کارت اعمال می‌شود.';

  @override
  String get deckOptionsNewInterval => 'وقفۀ جدید';

  @override
  String get deckOptionsNewIntervalDescription =>
      'عامل تغییردهنده زمان مرور که در هنگام فشار دادن دکمه `دوباره`\nروی یک کارت اعمال می‌شود.';

  @override
  String get noteEditorSave => 'ذخیره';

  @override
  String get noteEditorCancel => 'لغو';

  @override
  String get noteEditorAdd => 'افزودن';

  @override
  String get noteEditorDone => 'تایید';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'کارت';

  @override
  String get cardInfoCardId => 'شناسۀ کارت';

  @override
  String get cardInfoNoteId => 'شناسۀ یادداشت';

  @override
  String get cardInfoDeck => 'دسته';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'بازه زمانی';

  @override
  String get cardInfoReviews => 'نظرات';

  @override
  String get cardInfoLapses => 'دورهای سپری‌شده';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'برچسب ها';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'اضافه‌شده';

  @override
  String get cardInfoFirstReview => 'نخستین مرور';

  @override
  String get cardInfoLatestReview => 'آخرین مرور';

  @override
  String get cardInfoDueDate => 'مرور';

  @override
  String get cardInfoStatsInterval => 'بازه زمانی';

  @override
  String get cardInfoEase => 'میزان آسانی';

  @override
  String get cardInfoStatsReviews => 'مرورها';

  @override
  String get cardInfoStatsLapses => 'دورهای سپری‌شده';

  @override
  String get cardInfoAverageTime => 'میانگین زمان پاسخگویی';

  @override
  String get cardInfoTotalTime => 'مجموع زمان';

  @override
  String get cardInfoStatsType => 'نوع کارت';

  @override
  String get cardInfoNotetype => 'نوع یادداشت';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'رتبه‌دهی';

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
  String get mediaCheck => 'بررسی رسانه';

  @override
  String get mediaCheckLoading => 'در حال بررسی رسانه…';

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
  String get mediaCheckDeleteUnused => 'حذف استفاده نشده';

  @override
  String get mediaCheckConfirmTrash => 'حذف فایل‌های رسانه استفاده نشده؟';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'بازگردانی حذف شده‌ها';

  @override
  String get mediaCheckEmptyTrash => 'خالی کردن سطح زباله';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'تگ گم شده';

  @override
  String get mediaCheckMissingTag => 'رسانه از دست رفته';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'بررسی و رسانه';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'امروز';

  @override
  String get statisticsYesterday => 'Yesterday';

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
  String get statisticsEaseGraph => 'دکمه های پاسخ';

  @override
  String get statisticsDifficultyGraph => 'سختی';

  @override
  String get statisticsRetrievabilityGraph => 'بازیابی‌پذیری';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'پایداری';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Range';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Daily load';

  @override
  String get statisticsGraphBacklog => 'بک‌لاگ';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Yesterday';

  @override
  String get statisticsPeriodWeek => 'Week';

  @override
  String get statisticsPeriodMonth => 'Month';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Year';

  @override
  String get statisticsPeriodAllTime => 'All time';

  @override
  String get statisticsTypeLearning => 'در حال یادگیری';

  @override
  String get statisticsTypeRelearning => 'بازآموزی';

  @override
  String get statisticsTypeYoung => 'موقت';

  @override
  String get statisticsTypeMature => 'دائم';

  @override
  String get statisticsTypeFiltered => 'فیلتر شده';

  @override
  String get statisticsHoursTotal => 'کل';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Passed';

  @override
  String get statisticsRetentionFailed => 'Failed';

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
  String get statisticsSavePdf => 'ذخیره PDF';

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
  String get statisticsPrintAverage => 'میانگین';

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
  String get statisticsPrintYes => 'بله';

  @override
  String get statisticsPrintNo => 'خیر';

  @override
  String get emptyCardsTitle => 'کارت‌های خالی';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'کارت خالی پیدا نشد.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'حذف کارت‌های خالی';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'در حال حذف...';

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
