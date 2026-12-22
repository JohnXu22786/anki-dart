// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class AppLocalizationsHe extends AppLocalizations {
  AppLocalizationsHe([String locale = 'he']) : super(locale);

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
  String get reviewerBack => 'הקודם';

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
  String get collectionOpenFailed => 'האוסף לא נפתח';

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
  String get collectionDefaultDeck => 'ברירת-מחדל';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'בסיסי (וכרטיס הופכי)';

  @override
  String get collectionBasicOptionalReversed => 'בסיסי (כרטיס הופכי אופציונלי)';

  @override
  String get collectionCloze => 'השלם את החסר';

  @override
  String get collectionFront => 'קדמי';

  @override
  String get collectionBack => 'גב';

  @override
  String get collectionAddReverse => 'הוסף שדה הופכי';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'תוספת אחורית';

  @override
  String get collectionComments => 'הערות';

  @override
  String get collectionCardOne => 'כרטיס 1';

  @override
  String get collectionCardTwo => 'כרטיס 2';

  @override
  String get collectionImageOcclusion => 'חסימת תמונה';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'תמונה';

  @override
  String get collectionHeader => 'כותרת עליונה';

  @override
  String get collectionToggleMasks => 'הצג/הסתר הסתרות';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'העדפות';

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
  String get preferencesGeneral => 'כללי';

  @override
  String get preferencesTheme => 'ערכת נושא';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'בהיר';

  @override
  String get preferencesThemeDark => 'כהה';

  @override
  String get preferencesLanguage => 'שפה';

  @override
  String get preferencesLanguageSystem => 'שפת מערכת';

  @override
  String get preferencesAccessibility => 'נגישות';

  @override
  String get preferencesBrowser => 'דפדפן הקלפים';

  @override
  String get preferencesBrowserFontSize => 'קנה מידה להגדלת גופן הקלפים';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'הצגת שמות הקבצים בדפדפן הכרטיסים';

  @override
  String get preferencesControls => 'פקדים';

  @override
  String get preferencesGestures => 'הפעלת מחוות';

  @override
  String get preferencesGesturesSummary =>
      'שיוך מחוות לפעולות כגון מענה ועריכת קלפים.';

  @override
  String get preferencesReviewer => 'מסך לימוד';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'הצג כפתורי תשובה';

  @override
  String get preferencesHideHardAndEasy => 'הסתר את הלחצנים \'קשה\' ו\'קל\'';

  @override
  String get preferencesCenterVertically => 'מירכוז';

  @override
  String get preferencesAnswerButtonPosition => 'מיקום כפתור המענה';

  @override
  String get preferencesPositionTop => 'למעלה';

  @override
  String get preferencesPositionBottom => 'למטה';

  @override
  String get preferencesPositionHidden => 'כלום';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'מגע 9 נקודות';

  @override
  String get preferencesCornerGesturesSummary => 'אפשר מחוות מגע בפינות המסך';

  @override
  String get preferencesSwipeSensitivity => 'רגישות להחלקת האצבע';

  @override
  String get preferencesDoubleTapTimeout => 'מרווח זמן של לחיצה כפולה';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'פרופילים';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'הוסף פרופיל';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'הוסף';

  @override
  String get deckPickerAdd => 'הוספה';

  @override
  String get save => 'שמירה';

  @override
  String get cardTemplateEditorTitle => 'סוגי כרטיסים';

  @override
  String get cardTemplate => 'תבנית';

  @override
  String get cardTemplateFrontTab => 'שאלה';

  @override
  String get cardTemplateBackTab => 'תשובה';

  @override
  String get cardTemplateStylingTab => 'עיצוב';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'הוסף שדה';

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
  String get cardTemplateQuestion => 'תבנית קדמית';

  @override
  String get cardTemplateAnswer => 'תבנית אחורית';

  @override
  String get cardTemplateCss => 'עיצוב';

  @override
  String get cardTemplateSaved => 'השינויים נשמרו';

  @override
  String get cardTemplateDiscardTitle => 'לבטל שינויים?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'סגור מבלי לשמור';

  @override
  String get editCardTemplates => 'עריכת קלפים';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'ביטול';

  @override
  String get deckPickerCancel => 'ביטול';

  @override
  String get rename => 'שינוי שם';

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
  String get close => 'סגירה';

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
  String get deckPickerTitle => 'חפיסות';

  @override
  String get deckPickerSyncAccount => 'סנכרון חשבון';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'חפיסות';

  @override
  String get searchDecks => 'חיפוש בחפיסות';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'סגור';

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
  String get addReminder => 'הוספת תזכורת';

  @override
  String get editReminder => 'תזכורת עריכת סקירה';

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
  String get addDeckReminder => 'הוספת תזכורת';

  @override
  String get addAllDecksReminder => 'הוספת תזכורת';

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
  String get checkDatabase => 'בדוק מסד נתונים';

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
  String get databaseCheckProgressTitle => 'בדוק מסד נתונים';

  @override
  String get databaseCheckStageIntegrity => 'בודק אוסף...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'בודק כרטיסים...';

  @override
  String get databaseCheckStageNotes => 'בודק רשומות...';

  @override
  String get databaseCheckStageHistory => 'בודק היסטוריה...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'מסד הנתונים התייעל ונבנה מחדש.';

  @override
  String get databaseCheckCorrupt => 'מאגר פגום. אנא ראה את המדריך.';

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
      other: 'תוקנו $count כרטיסים עם מאפיינים שגויים.',
      many: 'תוקנו $count כרטיסים עם מאפיינים שגויים.',
      two: 'תוקנו $count כרטיסים עם מאפיינים שגויים.',
      one: 'תוקן $count כרטיס עם מאפיינים שגויים.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נוסף זמן לימוד אחרון ל- $count כרטיסים.',
      two: 'נוסף זמן לימוד אחרון ל- $count כרטיסים.',
      one: 'נוסף זמן לימוד אחרון לכרטיס אחד.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נמחקו $count כרטיסים ללא רשומות.',
      many: 'נמחקו $count כרטיסים ללא רשומות.',
      two: 'נמחקו $count כרטיסים ללא רשומות.',
      one: 'נמחקה $count כרטיס ללא רשומות.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'תוקנו $count חפיסות חסרות.',
      one: 'תוקנה $count חפיסה חסרה.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'תוקנו $count רשומות עם מנין שדות שגוי.',
      one: 'תוקנה $count רשומה עם מנין שדות שגוי.',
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
      other: 'נמחקו $count כרטיסים עם תבנית כפולה.',
      one: 'נמחק כרטיס $count עם תבנית כפולה.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נמחקו $count כרטיסים ללא תבנית.',
      many: 'נמחקו $count כרטיסים ללא תבנית.',
      two: 'נמחקו $count כרטיסים ללא תבנית.',
      one: 'נמחק $count כרטיס ללא תבנית.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'תוקנו $count רישומי חזרה עם מאפיינים שגויים.',
      one: 'תוקן $count רישום חזרה עם מאפיינים שגויים.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'תוקנו $count רשומות עם תווי utf8 שאינם חוקיים.',
      one: 'תוקנה רשומה $count עם תווי utf8 שאינם חוקיים.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'נפתרו $count אובייקטים עם חותמות זמן בעתיד.',
      one: 'נפתר אובייקט $count עם חותמות זמן בעתיד.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'סטטיסטיקה';

  @override
  String get statisticsDecks => 'חפיסות';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'אנא השתמש בפעולת בדיקת מסד הנתונים ונסה שוב.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'לימוד';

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
  String get newCards => 'חדש';

  @override
  String get learningCards => 'נלמדים';

  @override
  String get reviewCards => 'מיועד';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'קבלת חפיסות משותפות';

  @override
  String get createDeck => 'צור חפיסה';

  @override
  String get createFilteredDeck => 'יצירת חפיסה מסוננת';

  @override
  String get create => 'יצירה';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'שם חדש:';

  @override
  String get deckNameExists => 'שם כבר קיים';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'הישנים ביותר';

  @override
  String get filteredDeckOrderRandom => 'אקראי';

  @override
  String get filteredDeckOrderIntervalsAscending => 'מרווחים עולים';

  @override
  String get filteredDeckOrderIntervalsDescending => 'מרווחים יורדים';

  @override
  String get filteredDeckOrderLapses => 'השגיאות הרבות ביותר';

  @override
  String get filteredDeckOrderAdded => 'סדר ההוספה';

  @override
  String get filteredDeckOrderDue => 'מיועד';

  @override
  String get filteredDeckOrderReverseAdded => 'נוספו לאחרונה';

  @override
  String get filteredDeckOrderRetrievabilityAscending => 'יכולת אחזור עולה';

  @override
  String get filteredDeckOrderRetrievabilityDescending => 'יכולת אחזור יורדת';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'איחור יחסי';

  @override
  String get filter => 'סנן';

  @override
  String get search => 'חפש';

  @override
  String get limitTo => 'הגבל ל־';

  @override
  String get cardsSelectedBy => 'כרטיסים נבחרים לפי';

  @override
  String get orderAdded => 'סדר ההוספה';

  @override
  String get orderDue => 'תאריך יעד';

  @override
  String get orderRandom => 'אקראי';

  @override
  String get enableSecondFilter => 'אפשר פילטר שני';

  @override
  String get secondSearch => 'סנן 2';

  @override
  String get secondLimit => 'הגבל ל־';

  @override
  String get options => 'אפשרויות';

  @override
  String get rescheduleCards =>
      'תזמן כרטיסים מחדש על בסיס התשובות שלי בחפיסה זו.';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'צור/עדכן את החפיסה הזו גם אם היא ריקה';

  @override
  String get build => 'בנה';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'הוסף הערה';

  @override
  String get browseCards => 'דפדף בכרטיסים';

  @override
  String get rebuildFilteredDeck => 'בנה מחדש';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'שנה שם חפיסה';

  @override
  String get createSubdeck => 'צור חפיסת משנה';

  @override
  String get deckOptions => 'אפשרויות חפיסה';

  @override
  String get deckOptionsNewLimit => 'כרטיסים חדשים/יום';

  @override
  String get deckOptionsReviewLimit => 'מקסימום חזרות/ליום';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'כרטיסים חדשים/יום';

  @override
  String get deckOptionsReviewDeckLimit => 'מקסימום חזרות/ליום';

  @override
  String get deckOptionsNewTodayLimit => 'כרטיסים חדשים/יום';

  @override
  String get deckOptionsReviewTodayLimit => 'מקסימום חזרות/ליום';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'התעלם ממגבלת החזרות עבור כרטיסים חדשים';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'חישוב מגבלות מחפיסת האב העליונה';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'שימור רצוי';

  @override
  String get deckOptionsIgnoreBeforeDate => 'התעלם מחזרות לפני';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'אם מוגדר, אופטימיזציה של פרמטרי FSRS לא תתחשב בכרטיסים שנלמדו לפני התאריך שסופק.\nזה יכול להיות שימושי אם ייבאת כרטיסים עם נתוני תזמון של מישהו אחר, או שינית את אופן השימוש בלחצני התשובה.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'תזמון מחדש של כרטיסים בשינוי';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'בהתאם לשמירת זכרון הרצויה שלך, זה יכול לגרום למספר רב של כרטיסים להפוך\nלממתינים לחזרה, ולכן זה לא מומלץ בעת המעבר הראשון מ-SM2.';

  @override
  String get deckOptionsLearningStepsTitle => 'שלבי למידה';

  @override
  String get deckOptionsLearningStepsDescription =>
      'הגדרת שלבי הלמידה הראשונים של כרטיס חדש.\nמוגדר על ידי מרווח אחד או יותר, מופרדים ברווחים. המרווח הראשון ישמש בלחיצה על הלחצן \'שוב\' בכרטיס חדש, והוא כברירת מחדל בדקה 1.\nכפתור \'טוב\' יעבור לשלב הבא, שהוא 10 דקות כברירת מחדל .\nלאחר שכל השלבים עברו, הכרטיס יהפוך לכרטיס חזרות,\nויופיע ביום אחר.\nמרווחים הם בדרך כלל דקות (למשל \'1m\') או ימים (למשל \'2d\'), אך ניתן להגדיר גם שעות (למשל \'1h\') ושניות (למשל \'30s\')\n(כדי להגדיר דקות הוסף ליד המספר את האות m לימים d לשעות h ולשניות s).';

  @override
  String get deckOptionsLearningStepsRevert =>
      'שחזר הגדרה זו לברירת המחדל שלה.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'מרווח הסיום צריך להיות ארוך לפחות כמו שלב הלמידה הסופי שלך.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'מרווח-זמן של \"טוב\"';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'מרווח-זמן של \"קל\"';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'שחזר הגדרה זו לברירת המחדל שלה.';

  @override
  String get deckOptionsBurySiblingsTitle => 'הטמנה';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'אחים הם כרטיסים אחרים מאותה רשומה  (למשל כרטיסים מתהפכים, או\nהשלם את החסר אחרים מאותו טקסט).\n\nכאשר אפשרות זו כבויה, ייתכן שיראו כרטיסים מרובים מאותה רשומה באותו\nיום. כאשר מופעל, אנקי יטמין אוטומטית את האחים, ותסתיר אותם עד היום\nהבא. אפשרות זו מאפשרת לך לבחור אילו סוגי רשומות עשויים להיות מוטמנים\nכאשר אתה עונה על אחד האחים שלהם.\n\nבעת שימוש במתזמן V3, ניתן גם לקבור כרטיסי למידה בין-יומיים. כרטיסי למידה\nבין יומיים הם כרטיסים עם שלב למידה נוכחי של יום אחד או יותר.';

  @override
  String get deckOptionsBurySiblingsRevert => 'שחזר הגדרה זו לברירת המחדל שלה.';

  @override
  String get deckOptionsBuryNew => 'הטמן אחים חדשים';

  @override
  String get deckOptionsBuryNewDescription =>
      'הטמן כרטיסים חדשים קשורים עד יום למחרת';

  @override
  String get deckOptionsBuryReviews => 'הטמן אחים במצב חזרה';

  @override
  String get deckOptionsBuryReviewsDescription =>
      '\"הטמנת\" חזרות קשורות עד יום למחרת';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'הטמן אחים במצב לימוד בין יומיים';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'האם כרטיסים אחרים במצב `למידה` מאותה רשומה עם מרווחים של יותר מיום אחד\nידחו ליום הבא.';

  @override
  String get deckOptionsAudioTitle => 'שמע';

  @override
  String get deckOptionsAudioRevert => 'שחזר הגדרה זו לברירת המחדל שלה.';

  @override
  String get deckOptionsDisableAutoplay => 'אל תפעיל שמע אוטומטית';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'כאשר מופעל, אנקי לא ינגן קבצי שמע באופן אוטומטי.\nניתן להפעיל אותו באופן ידני על ידי לחיצה/הקשה על סמל שמע, או על ידי שימוש בפעולת השמע שוב.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'דלג על השאלה בניגון חוזר של התשובה';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'הגדרה זו קובעת האם יש לכלול את שמע השאלה כאשר אפשרות ההשמעה מחדש\nמופעלת בעת הסתכלות בצד התשובה של כרטיס.';

  @override
  String get deckOptionsTimerTitle => 'שעון עצר';

  @override
  String get deckOptionsTimerRevert => 'שחזר הגדרה זו לברירת המחדל שלה.';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'מקסימום שניות לתשובה';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'מספר השניות המרבי לחזרה בודדת. אם משך תשובה\nחורג מהזמן הזה (כי התרחקת מהמסך למשל),\nהזמן בטיימר יעצר לפי המגבלה שהגדרת.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'אנקי יכול לתזמן את החזרות שלך בצורה יעילה יותר כאשר אתה מקצר כל שאלה.';

  @override
  String get deckOptionsShowAnswerTimer => 'הצג טיימר על המסך';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'הצג במסך החזרה טיימר המציג את משך הזמן שעבר מתחילת החזרה על שאלה זו.';

  @override
  String get deckOptionsStopTimerOnAnswer => 'עצור טיימר בתשובה';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'קובע האם לעצור את הטיימר בהצגת התשובה.\nזה לא משפיע על הסטטיסטיקות.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'המרווח הקל צריך להיות ארוך לפחות כמו מרווח הסיום.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'כאשר FSRS מופעל, שלבי למידה במשך יום 1 אינם מומלצים.';

  @override
  String get deckOptionsLapsesTitle => 'שגיאות';

  @override
  String get deckOptionsRelearningSteps => 'שלבי למידה מחדש';

  @override
  String get deckOptionsMinimumLapseInterval => 'מרווח מינימלי';

  @override
  String get deckOptionsLeechThreshold => 'סף כרטיס עלוקה';

  @override
  String get deckOptionsLeechAction => 'התנהגות כרטיס עלוקה';

  @override
  String get deckOptionsLeechSuspendCard => 'השעה כרטיס';

  @override
  String get deckOptionsLeechTagOnly => 'סמן בלבד';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'שחזר הגדרה זו לברירת המחדל שלה.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'כאשר FSRS מופעל, שלבי למידה במשך יום 1 אינם מומלצים.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'מרווח הזמן המזערי המינימלי צריך להיות לפחות כמו שלב הלימוד מחדש הסופי שלך.';

  @override
  String get deckOptionsNewCardOrderTitle => 'סדר הלימוד של כרטיסים חדשים';

  @override
  String get deckOptionsNewCardOrderDue =>
      'לפי סדר הוספה (הכרטיסים הישנים ראשונים)';

  @override
  String get deckOptionsNewCardOrderRandom => 'אקראי';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'עם מתזמן V3, עדיף להשאיר את ההגדרה הזו לרצף, ולהתאים את סדר איסוף הכרטיסים החדש במקום זאת.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'ימים קלים';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'יום שני';

  @override
  String get deckOptionsEasyDayTuesday => 'יום שלישי';

  @override
  String get deckOptionsEasyDayWednesday => 'יום רביעי';

  @override
  String get deckOptionsEasyDayThursday => 'יום חמישי';

  @override
  String get deckOptionsEasyDayFriday => 'יום שישי';

  @override
  String get deckOptionsEasyDaySaturday => 'יום שבת';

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
  String get deckOptionsEasyDaySunday => 'יום ראשון';

  @override
  String get deckOptionsEasyDayMinimum => 'מינימום';

  @override
  String get deckOptionsEasyDayReduced => 'מופחת';

  @override
  String get deckOptionsEasyDayNormal => 'רגיל';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'לפחות יום אחד צריך להיות מוגדר ל \'רגיל\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'חזרות קיימות לא יתוזמנו מחדש אלא אם \'תזמון מחדש של כרטיסים בשינוי\' מופעל באפשרויות FSRS.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'כל קבוצת ההגדרות';

  @override
  String get deckOptionsFsrsThisDeckTab => 'חפיסה זו';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll =>
      'בצע אופטימיזציה של כל ההגדרות המוגדרות מראש';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'בצע אופטימיזציה של כל ההגדרות המוגדרות מראש';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'בצע אופטימיזציה של משקלי FSRS';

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
      other: '$percent% מתוך $reviews חזרות',
      one: '$percent% מתוך $reviews חזרה',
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
    return 'שפר הגדרות מראש $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews חזרות',
      many: '$reviews חזרות',
      two: '$reviews חזרות',
      one: '$reviews חזרה',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'בצע אופטימיזציה של משקלי FSRS';

  @override
  String get deckOptionsFsrsParameters => 'משקלי מודל';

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
      'פרמטרי ה-FSRS שסופקו אינם חוקיים. השאר אותם ריקים כדי להשתמש בפרמטרי ברירת המחדל.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck => 'בדוק תקינות בעת אופטימיזציה';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'נסה שנית';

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
      'נראה כי פרמטרי FSRS כרגע הם אופטימליים.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'לא נמצאו חזרות. אנא בדוק שהגדרה מראש זו מוקצית לכל החפיסות שברצונך לבצע אופטימיזציה (כולל חפיסות משנה) ונסה שוב.';

  @override
  String get deckOptionsFsrsGoodFit => 'FSRS מותאם היטב לזיכרון שלך.';

  @override
  String get deckOptionsFsrsBadFit =>
      'קשה ל-FSRS לחזות את הזיכרון שלך. המלצות:\n\n- להשעות או לנסח מחדש כרטיסי עלוקה.\n- השתמשו בכפתורי התשובה באופן עקבי. זכרו ש\"קשה\" הוא ציון עובר, לא ציון נכשל.\n- להבין לפני שאתה משנן.\n\nמעקב אחר ההצעות האלה, ישפר בדרך כלל את הביצועים במהלך החודשים הקרובים.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'הערכה';

  @override
  String get deckOptionsFsrsLegacyCancel => 'בטל';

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
      'לא נמצאו חזרות. אנא בדוק שהגדרה מראש זו מוקצית לכל החפיסות שברצונך לבצע אופטימיזציה (כולל חפיסות משנה) ונסה שוב.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'אין מספיק היסטוריית חזרות לביצוע פעולה זו.';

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
  String get deckQuestionAction => 'פעולת שאלה';

  @override
  String get deckAnswerAction => 'פעולת תשובה';

  @override
  String get deckSecondsToShowQuestion => 'שניות המתנה בהצגת השאלה';

  @override
  String get deckSecondsToShowAnswer => 'שניות המתנה בהצגת התשובה';

  @override
  String get deckWaitForAudio => 'המתן לשמע';

  @override
  String get deckAutoAdvanceShowAnswer => 'הצגת תשובה';

  @override
  String get deckAutoAdvanceShowReminder => 'הצגת תזכורת';

  @override
  String get deckAutoAdvanceBuryCard => 'הטמן כרטיס';

  @override
  String get deckAutoAdvanceAnswerAgain => 'ענה שוב';

  @override
  String get deckAutoAdvanceAnswerGood => 'תשובה טובה';

  @override
  String get deckAutoAdvanceAnswerHard => 'תשובה קשה';

  @override
  String get deckOptionsDiscardTitle => 'לבטל שינויים?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'ביטול';

  @override
  String get customStudy => 'לימוד מותאם אישית';

  @override
  String get exportDeck => 'ייצוא חפיסה';

  @override
  String get exportDialogTitle => 'ייצוא חפיסה';

  @override
  String get exportFormat => 'תבנית ייצוא';

  @override
  String get exportScope => 'חפיסות';

  @override
  String get allDecks => 'כל החפיסות';

  @override
  String get exportCollection => 'חבילת מאגר Anki';

  @override
  String get exportApkg => 'חבילת חפיסת Anki';

  @override
  String get exportNotes => 'רשומות בטקסט פשוט';

  @override
  String get exportCards => 'כרטיסים בטקסט פשוט';

  @override
  String get export => 'ייצא';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'ייבא';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'מייבא קובץ...';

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
  String get exportReadyTitle => 'הייצוא מוכן';

  @override
  String get exportSave => 'שמירה';

  @override
  String get exportShare => 'שתף';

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
  String get includeScheduling => 'כלול מידע על תזמונים';

  @override
  String get includeDeckConfigs => 'כלול הגדרות של חפיסות';

  @override
  String get includeMedia => 'כלול מדיה';

  @override
  String get includeLegacy =>
      'תמיכה בגרסאות Anki ישנות יותר (קבצים איטיים/גדולים יותר)';

  @override
  String get includeHtml => 'כלול HTML והפניות מדיה';

  @override
  String get includeTags => 'כלול תגיות';

  @override
  String get includeDeckName => 'כולל שם חפיסה';

  @override
  String get includeNotetypeName => 'כולל שם סוג-רשומה';

  @override
  String get includeGuid => 'כולל מזהה ייחודי';

  @override
  String get unbury => 'הוצא מהטמנה/השעיה';

  @override
  String get createShortcut => 'צור קיצור דרך';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'מסך הבית שלך אינו מאפשר ל- AnkiDroid להוסיף קיצורי דרך';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'שגיאה בהוספת קיצור הדרך: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'ערוך תיאור';

  @override
  String get deckDescriptionLabel => 'תיאור';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'התיאור עודכן';

  @override
  String get deckDescriptionDiscardTitle => 'לבטל שינויים?';

  @override
  String get deckDescriptionDiscardMessage => 'לבטל שינויים?';

  @override
  String get deckDescriptionDiscard => 'ביטול';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'מחק חפיסה';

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
  String get browserSearchHint => 'חיפוש';

  @override
  String get browserManageColumns => 'ניהול עמודות';

  @override
  String get browserColumnOptions => 'ניהול עמודות';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'אל תכלול עמודה';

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
  String get browserHistoryAllCards => 'כל הכרטיסים';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'ראה יותר';

  @override
  String get browserHistoryShowLess => 'ראה פחות';

  @override
  String get browserHistoryClear => 'נקה היסטוריה';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'כלל המאגר';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'חפיסות';

  @override
  String get browserFilterNoteTypes => 'סוגי רשומות';

  @override
  String get browserFilterTags => 'תגיות';

  @override
  String get browserFilterFlags => 'דגלים';

  @override
  String get browserFilterCardStates => 'מצב כרטיס';

  @override
  String get browserFilterFlagNone => 'לא מסומן בדגל';

  @override
  String get browserFilterFlagRed => 'אדום';

  @override
  String get browserFilterFlagOrange => 'כתום';

  @override
  String get browserFilterFlagGreen => 'ירוק';

  @override
  String get browserFilterFlagBlue => 'כחול';

  @override
  String get browserFilterFlagPink => 'ורוד';

  @override
  String get browserFilterFlagTurquoise => 'טורקיז';

  @override
  String get browserFilterFlagPurple => 'סגול';

  @override
  String get browserFilterCardStateNew => 'חדש';

  @override
  String get browserFilterCardStateLearning => 'נלמדים';

  @override
  String get browserFilterCardStateReview => 'חזרה';

  @override
  String get browserFilterCardStateBuried => 'מוטמנים';

  @override
  String get browserFilterCardStateSuspended => 'מושהים';

  @override
  String get browserSaveSearch => 'שמירת חיפוש';

  @override
  String get browserSavedSearches => 'החיפושים שלי';

  @override
  String get browserSavedSearchName => 'שם עבור החיפוש הנוכחי';

  @override
  String get browserSavedSearchDuplicate => 'השם כבר קיים';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'שאלה';

  @override
  String get browserColumnAnswer => 'תשובה';

  @override
  String get browserColumnSortField => 'שדה מיון';

  @override
  String get browserColumnDeck => 'חפיסה';

  @override
  String get browserColumnTags => 'תגיות';

  @override
  String get browserColumnCards => 'כרטיסים';

  @override
  String get browserColumnCardType => 'סוג כרטיס';

  @override
  String get browserColumnNoteType => 'סוג רשומה';

  @override
  String get browserColumnDue => 'מיועד';

  @override
  String get browserColumnEase => 'קלות';

  @override
  String get browserColumnAverageEase => 'קלות ממוצעת';

  @override
  String get browserColumnCardModified => 'כרטיס השתנה';

  @override
  String get browserColumnCreated => 'תאריך יצירה';

  @override
  String get browserColumnNoteModified => 'רשומה השתנתה';

  @override
  String get browserColumnInterval => 'מרווח-זמן';

  @override
  String get browserColumnAverageInterval => 'מרווח ממוצע';

  @override
  String get browserColumnLapses => 'שגיאות';

  @override
  String get browserColumnReviews => 'סקירה';

  @override
  String get browserColumnFsrsDifficulty => 'קושי';

  @override
  String get browserColumnFsrsRetrievability => 'יכולת אחזור';

  @override
  String get browserColumnFsrsStability => 'יציבות';

  @override
  String get browserColumnOriginalPosition => 'מיקום';

  @override
  String get browserDueFiltered => '(מסונן)';

  @override
  String get browserNew => 'חדש';

  @override
  String browserDueNew(int count) {
    return 'חדש #$count';
  }

  @override
  String get browserLearning => '(בלימוד)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount שניה';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count שניות',
      many: '$count שניות',
      two: '$count שניות',
      one: '$count שניה',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount דקה';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count דקות',
      many: '$count דקות',
      two: '$count דקות',
      one: '$count דקה',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount שעה';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count שעות',
      many: '$count שעות',
      two: '$count שעות',
      one: '$count שעה',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount יום';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ימים',
      many: '$count ימים',
      two: '$count ימים',
      one: '$count יום',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount חודש';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count חודשים',
      many: '$count חודשים',
      two: '$count חודשים',
      one: '$count חודש',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount שנה';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count שנים',
      many: '$count שנים',
      two: '$count שנים',
      one: '$count שנה',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'תצוגת כרטיסים/רשומות';

  @override
  String get browserModeCards => 'כרטיסים';

  @override
  String get browserModeNotes => 'רשומות';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'לימוד';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'זמן השאלה חלף';

  @override
  String get reviewerAnswerReminder => 'זמן התשובה חלף';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'הצגת תשובה';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'הקלטה';

  @override
  String get reviewerStopVoiceRecording => 'עצור';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'השמע';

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
  String get reviewerAgain => 'שוב';

  @override
  String get reviewerHard => 'קשה';

  @override
  String get reviewerGood => 'טוב';

  @override
  String get reviewerEasy => 'קל';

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
  String get reviewerTimeboxTitle => 'קופסת הזמן הגיעה';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps כרטסיות נלמדו ב$duration',
      two: '$reps כרטסיות נלמדו ב$duration',
      one: '$reps כרטסיה נלמדו ב$duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes דקות',
      two: '$minutes דקות',
      one: 'דקה אחת',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'המשך';

  @override
  String get reviewerTimeboxFinish => 'סיים';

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
  String get browserPreviewMark => 'סמן';

  @override
  String get browserPreviewFlag => 'סמן בדגל';

  @override
  String get browserPreviewEdit => 'ערוך רשומה';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'לא מסומן בדגל';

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
  String get browserPreviewPrevious => 'הקודם';

  @override
  String get browserPreviewNext => 'הבא';

  @override
  String get browserPreviewShowAnswer => 'הצגת תשובה';

  @override
  String get browserPreviewBackSideOnly => 'החלף את הצד האחורי בלבד';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current מ-$total';
  }

  @override
  String get browserPreview => 'תצוגה מקדימה';

  @override
  String get browserEdit => 'עריכה';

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
    return '$action בוטל';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'בטל $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'בצע שוב $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action בוטל';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'בצע שוב $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'ביטול';

  @override
  String get browserRedoBulkAction => 'בצע שוב';

  @override
  String get browserSuspend => 'השהה';

  @override
  String get browserBury => 'הטמנה';

  @override
  String get browserDelete => 'מחיקה';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'בחירת סדר ההצגה';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'פָּעִיל';

  @override
  String get browserSortOtherSection => 'זמין';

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
  String get noteEditorTitle => 'ערוך רשומה';

  @override
  String get noteEditorAddTitle => 'הוספת רשומה';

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
  String get noteEditorSaving => 'שומר רשומה';

  @override
  String get noteEditorSaved => 'הרשומה נשמרה';

  @override
  String get noteEditorManageTypes => 'ניהול סוגי הרשומות';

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
  String get noteEditorTags => 'תגיות';

  @override
  String get noteEditorEditTags => 'ערוך תגיות';

  @override
  String get noteEditorAddTag => 'הוסף תגית';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'התגית כבר קיימת';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'סנן תגיות';

  @override
  String get noteEditorDeck => 'חפיסה';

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
  String get noteEditorNoteType => 'סוג רשומה';

  @override
  String get noteEditorChooseDeck => 'בחר חפיסה';

  @override
  String get noteEditorFilterDecks => 'חיפוש בחפיסות';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'השדה הראשון ריק.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'לא ניתן להוסיף. או שלא הוספת שום הסתרות, או שהשדה הראשון ריק.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'השלמת החסר פועלת רק בכרטיסים מסוג \'השלם את החסר\'';

  @override
  String get noteEditorFieldNotCloze =>
      'ניתן להשתמש בהשלם את החסר רק בשדות המשתמשים במסנן \'השלם את החסר:\'. בדרך כלל זהו השדה הראשון.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'בוצע';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'מוחק חפיסה…';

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
  String get undoDeckDeletion => 'ביטול';

  @override
  String get redoDeckDeletion => 'בצע שוב';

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
  String get undoDeckUnbury => 'ביטול';

  @override
  String get redoDeckUnbury => 'בצע שוב';

  @override
  String get customStudyCardStateOrTag => 'למד לפי מצב כרטיס או לפי תיוג';

  @override
  String get customStudyNewCardsOnly => 'רק כרטיסים חדשים';

  @override
  String get customStudyDueCardsOnly => 'כרטיסים מתוזמנים בלבד';

  @override
  String get customStudyReviewCardsRandom => 'כל הכרטיסים לחזרה בסדר אקראי';

  @override
  String get customStudyAllCardsRandom =>
      'כל הכרטיסים בסדר אקראי (ללא תזמון מחדש)';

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
  String get reviewAhead => 'הקדם חזרה על כרטיסים';

  @override
  String get reviewAheadDays => 'הקדם חזרה עבור -';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'חזרה על כרטיסים שנשכחו';

  @override
  String get forgottenCardsDays => 'חזרה על כרטיסים שנשכחו בימים האחרונים -';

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
  String get previewNewCards => 'מעבר מקדים על כרטיסים חדשים';

  @override
  String get previewNewCardsDays =>
      'הצג כרטיסים חדשים שנוספו בימים האחרונים: ב-';

  @override
  String get increaseTodaysNewLimit => 'הגדל את מכסת הכרטיסים החדשים היום';

  @override
  String get increaseTodaysReviewLimit => 'הגדל את מכסת הכרטיסים לחזרה היום';

  @override
  String availableNewCards(String countString) {
    return 'כרטיסים חדשים זמינים: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'כרטיסים זמינים למבחן: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '( $count בתתי חפיסות)';
  }

  @override
  String get ok => 'אישור';

  @override
  String get deckPickerOk => 'אישור';

  @override
  String get customStudyNoCards => 'אין כרטיסים תואמים לקריטריונים שסיפקת';

  @override
  String get day => 'יום';

  @override
  String get days => 'ימים';

  @override
  String get fsrsSimulatorTitle => 'סימולטור FSRS (ניסיוני)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen => 'סימולטור שימור רצוי של FSRS (ניסיוני)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'ימים לסימולציה';

  @override
  String get fsrsSimulatorExtraCards => 'כרטיסים חדשים נוספים לסימולטור';

  @override
  String get fsrsSimulatorDesiredRetention => 'שימור רצוי';

  @override
  String get fsrsSimulatorAdvanced => 'הגדרות מתקדמות';

  @override
  String get fsrsSimulatorMaxInterval => 'מרווח מרבי';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'התעלם ממגבלת החזרות עבור כרטיסים חדשים';

  @override
  String get fsrsSimulatorSuspendLeeches => 'השהה כרטיסי עלוקה';

  @override
  String get fsrsSimulatorLeechThreshold => 'סף כרטיס עלוקה';

  @override
  String get fsrsSimulatorSmooth => 'גרף חלק';

  @override
  String get fsrsSimulatorEasyDays => 'ימים קלים';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'צור סימולציה';

  @override
  String get fsrsSimulatorClearLast => 'נקה סימולציה אחרונה';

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
  String get fsrsSimulatorTime => 'שעת/יום חזרה';

  @override
  String get fsrsSimulatorMemorized => 'ניתן לשינון';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'שימור אמיתי';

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
  String get fsrsSimulatorReviewOrder => 'סדר מיון חזרות';

  @override
  String get fsrsSimulatorOptimalRetention => 'חישוב יכולת זכירה אופטימלית';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'חישוב יכולת זכירה אופטימלית';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'ביצוע: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'שמירה מינימלית מומלצת: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'השמירה הרצויה שלך נמוכה מהאופטימלית. מומלץ להגדיל אותה.';

  @override
  String get fsrsSimulatorRetentionFailed => 'לא ניתן לקבוע שימור אופטימלי.';

  @override
  String get fsrsReviewOrderDay => 'תאריך יעד, ואז אקראי';

  @override
  String get fsrsReviewOrderDayThenDeck => 'תאריך יעד, ואז חפיסה';

  @override
  String get fsrsReviewOrderDeckThenDay => 'חפיסה, ואז תאריך יעד';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'מרווחים עולים';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'מרווחים יורדים';

  @override
  String get fsrsReviewOrderEaseAscending => 'קלות עולה';

  @override
  String get fsrsReviewOrderEaseDescending => 'קלות יורדת';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => 'יכולת אחזור עולה';

  @override
  String get fsrsReviewOrderRetrievabilityDescending => 'יכולת אחזור יורדת';

  @override
  String get fsrsReviewOrderRandom => 'אקראי';

  @override
  String get deckOptionsDisplayOrderTitle => 'סדר חזרה';

  @override
  String get deckOptionsNewGatherPriority => 'סדר איסוף כרטיסים חדשים';

  @override
  String get deckOptionsGatherDeck => 'חפיסה';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'חפיסה ואח\"כ רשומות אקראיות';

  @override
  String get deckOptionsGatherLowestPosition => 'סדר עולה';

  @override
  String get deckOptionsGatherHighestPosition => 'סדר יורד';

  @override
  String get deckOptionsGatherRandomNotes => 'רשומות אקראיות';

  @override
  String get deckOptionsGatherRandomCards => 'כרטיסים אקראיים';

  @override
  String get deckOptionsNewCardSortOrder => 'סדר חזרה של כרטיסים חדשים';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'תבנית כרטיס ולאחר מכן בסדר האסיפה';

  @override
  String get deckOptionsSortGather => 'סדר האסיפה';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'תבנית כרטיס, ולאחר מכן סדר אקראי';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'רשומה אקראית. ואז, תבנית כרטיס';

  @override
  String get deckOptionsSortRandom => 'אקראי';

  @override
  String get deckOptionsNewReviewMix => 'סדר חדש/חזרה';

  @override
  String get deckOptionsInterdayLearningMix => 'סדר למידה בין-יומית/חזרות';

  @override
  String get deckOptionsMixWithReviews => 'ערבב עם חזרות';

  @override
  String get deckOptionsMixAfterReviews => 'הצג לאחר חזרות';

  @override
  String get deckOptionsMixBeforeReviews => 'הצג לפני חזרות';

  @override
  String get deckOptionsReviewOrder => 'סדר מיון חזרות';

  @override
  String get deckOptionsReviewDueDateThenRandom => 'תאריך יעד, ואז אקראי';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'תאריך יעד, ואז חפיסה';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'חפיסה, ואז תאריך יעד';

  @override
  String get deckOptionsReviewIntervalsAscending => 'מרווחים עולים';

  @override
  String get deckOptionsReviewIntervalsDescending => 'מרווחים יורדים';

  @override
  String get deckOptionsReviewEaseAscending => 'קלות עולה';

  @override
  String get deckOptionsReviewEaseDescending => 'קלות יורדת';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'קושי בסדר עולה';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => 'קושי בסדר יורד';

  @override
  String get deckOptionsReviewRetrievabilityAscending => 'יכולת אחזור עולה';

  @override
  String get deckOptionsReviewRetrievabilityDescending => 'יכולת אחזור יורדת';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'איחור יחסי';

  @override
  String get deckOptionsReviewRandom => 'אקראי';

  @override
  String get deckOptionsReviewAdded => 'סדר ההוספה';

  @override
  String get deckOptionsReviewReverseAdded => 'נוספו לאחרונה';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'מתקדם';

  @override
  String get deckOptionsAdvancedRevert => 'שחזר הגדרה זו לברירת המחדל שלה.';

  @override
  String get deckOptionsCustomScheduling => 'תזמון בהתאמה אישית';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'משפיע על כל האוסף. השתמש באחריותך בלבד!';

  @override
  String get deckOptionsMaximumInterval => 'מרווח מרבי';

  @override
  String get deckOptionsHistoricalRetention => 'שימור היסטורי';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'כאשר חלק מהיסטוריית החזרות שלך חסר, FSRS צריך להשלים את החסר. כברירת מחדל, החישוב יוצא\nמנקודת הנחה שכשעשית את החזרות הישנות האלה, זכרת 90% מהחומר. אם השמירה הישנה שלך\nהיתה גבוהה או נמוכה במידה ניכרת מ-90%, התאמת אפשרות זו תאפשר ל-FSRS להעריך טוב יותר\nאת החזרות החסרות.\nייתכן שהיסטוריית החזרות שלך לא שלמה משתי סיבות:\n1. כי השתמשת באפשרות \'התעלם מחזרות לפני\'.\n2. כי מחקת בעבר יומני חזרות כדי לפנות מקום, או ייבאת חומר מתוכנית SRS אחרת.\nהאפשרות האחרונה די נדירה, ולכן אם לא השתמשת באפשרות הראשונה, כנראה שלא תצטרך להתאים\nהגדרה זו.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'מרווח הזמן המרבי בין חזרה לחזרה על כרטיס.\nכשכרטיס מגיע למרווח הזמן הזה מהחזרה הקודמת, אין אפשרות למרווח גדול יותר מהמרווח הזה עד לחזרה הבאה בלי קשר ללחצן- בין אם דורג \"טוב\" או \"קל\" או קשה\".\nככל שמרווח הזמן הזה יהיה קצר יותר עומס החזרות יהיה גדול יותר.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'מרווח זמן מקסימלי של פחות מ- 6 חודשים אינו מומלץ.';

  @override
  String get deckOptionsStartingEase => 'קלות התחלתית';

  @override
  String get deckOptionsStartingEaseDescription =>
      'הגדרת הקלות בכרטיסים חדשים. כברירת מחדל, הלחצן \'טוב\' בכרטיס\nחדש שנלמד יגדיל את המרווח עד לחזרה הבאה פי 2.5 מהמרווח הקודם.';

  @override
  String get deckOptionsEasyBonus => 'בונוס עבור \"קל\"';

  @override
  String get deckOptionsEasyBonusDescription =>
      'מכפיל נוסף המיושם על מרווח של הכרטיס כאשר אתה מדרג\nאותו \'קל\'.';

  @override
  String get deckOptionsIntervalModifier => 'שינוי מרווח-זמן';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'מכפיל זה מיושם על כלל החזרות וניתן להשתמש בהתאמות קלות\nלהפוך את אנקי לחלש או חזק יותר בלוח הזמנים. בבקשה תראה\nאת המדריך לפני שינוי אפשרות זו.';

  @override
  String get deckOptionsHardInterval => 'מרווח זמן קשה';

  @override
  String get deckOptionsHardIntervalDescription =>
      'המכפיל יחול על מרווח החזרות בעת דירוג \'קשה\'.';

  @override
  String get deckOptionsNewInterval => 'מרווח זמן חדש';

  @override
  String get deckOptionsNewIntervalDescription =>
      'המכפיל יחול על מרווח החזרות בעת דירוג \'שוב\'.';

  @override
  String get noteEditorSave => 'שמירה';

  @override
  String get noteEditorCancel => 'ביטול';

  @override
  String get noteEditorAdd => 'להוסיף';

  @override
  String get noteEditorDone => 'אשר';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'כרטיס';

  @override
  String get cardInfoCardId => 'מזהה כרטיס';

  @override
  String get cardInfoNoteId => 'מזהה רשומה';

  @override
  String get cardInfoDeck => 'חפיסה';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'מרווח-זמן';

  @override
  String get cardInfoReviews => 'סקירה';

  @override
  String get cardInfoLapses => 'שגיאות';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'תגיות';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'נוסף';

  @override
  String get cardInfoFirstReview => 'חזרה ראשונה';

  @override
  String get cardInfoLatestReview => 'חזרה אחרונה';

  @override
  String get cardInfoDueDate => 'תאריך יעד';

  @override
  String get cardInfoStatsInterval => 'מרווח-זמן';

  @override
  String get cardInfoEase => 'קלות';

  @override
  String get cardInfoStatsReviews => 'חזרות';

  @override
  String get cardInfoStatsLapses => 'שגיאות';

  @override
  String get cardInfoAverageTime => 'זמן תשובה ממוצע';

  @override
  String get cardInfoTotalTime => 'זמן כולל';

  @override
  String get cardInfoStatsType => 'סוג כרטיס';

  @override
  String get cardInfoNotetype => 'סוג רשומה';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'ניקוד';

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
  String get mediaCheck => 'בדוק מדיה';

  @override
  String get mediaCheckLoading => 'קבצי המדיה בבדיקה…';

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
  String get mediaCheckDeleteUnused => 'מחק קבצים שאינם בשימוש';

  @override
  String get mediaCheckConfirmTrash => 'מחק מדיה שאינה בשימוש?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'שחזר מחוקים';

  @override
  String get mediaCheckEmptyTrash => 'רוקן זבל';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'תג חסר';

  @override
  String get mediaCheckMissingTag => 'מדיה חסרה';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'בדוק מדיה';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'היום';

  @override
  String get statisticsYesterday => 'אתמול';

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
  String get statisticsEaseGraph => 'כפתורי תשובות';

  @override
  String get statisticsDifficultyGraph => 'קושי';

  @override
  String get statisticsRetrievabilityGraph => 'יכולת אחזור';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'יציבות';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'טווח';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'עומס יומי';

  @override
  String get statisticsGraphBacklog => 'מצטבר';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'אתמול';

  @override
  String get statisticsPeriodWeek => 'שבוע אחרון';

  @override
  String get statisticsPeriodMonth => 'חודש אחרון';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'שנה אחרונה';

  @override
  String get statisticsPeriodAllTime => 'כל הזמן';

  @override
  String get statisticsTypeLearning => 'נלמדים';

  @override
  String get statisticsTypeRelearning => 'נלמדים מחדש';

  @override
  String get statisticsTypeYoung => 'צעירים';

  @override
  String get statisticsTypeMature => 'בוגרים';

  @override
  String get statisticsTypeFiltered => 'מסונן';

  @override
  String get statisticsHoursTotal => 'סך-הכל';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'עבר';

  @override
  String get statisticsRetentionFailed => 'נכשל';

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
  String get statisticsSavePdf => 'שמור כ-PDF';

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
  String get statisticsPrintAverage => 'ממוצע';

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
  String get statisticsPrintYes => 'כן';

  @override
  String get statisticsPrintNo => 'לא';

  @override
  String get emptyCardsTitle => 'כרטיסים ריקים';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'אין כרטיסים ריקים.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'מחק כרטיסים ריקים';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'מוחק...';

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
