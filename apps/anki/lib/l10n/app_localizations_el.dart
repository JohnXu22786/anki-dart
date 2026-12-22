// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Modern Greek (`el`).
class AppLocalizationsEl extends AppLocalizations {
  AppLocalizationsEl([String locale = 'el']) : super(locale);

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
  String get reviewerBack => 'Πίσω';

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
  String get collectionOpenFailed => 'Η συλλογή δεν άνοιξε';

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
  String get collectionDefaultDeck => 'Προεπιλογή';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Βασική (και αντεστραμμένη κάρτα)';

  @override
  String get collectionBasicOptionalReversed =>
      'Βασική (κατ\'επιλογή αντεστραμμένη κάρτα)';

  @override
  String get collectionCloze => 'Κλείσιμο';

  @override
  String get collectionFront => 'Μπροστά';

  @override
  String get collectionBack => 'Πίσω';

  @override
  String get collectionAddReverse => 'Προσθήκη αναστροφής';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Back Extra';

  @override
  String get collectionComments => 'Σχόλια';

  @override
  String get collectionCardOne => 'Κάρτα 1';

  @override
  String get collectionCardTwo => 'Κάρτα 2';

  @override
  String get collectionImageOcclusion => 'Επικάλυψη εικόνας';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Εικόνα';

  @override
  String get collectionHeader => 'Επικεφαλίδα';

  @override
  String get collectionToggleMasks => 'Toggle Masks';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Προτιμήσεις';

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
  String get preferencesGeneral => 'Γενικά';

  @override
  String get preferencesTheme => 'Θέμα';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Φωτεινό';

  @override
  String get preferencesThemeDark => 'Σκοτεινό';

  @override
  String get preferencesLanguage => 'Γλώσσα';

  @override
  String get preferencesLanguageSystem => 'Γλώσσα συστήματος';

  @override
  String get preferencesAccessibility => 'Προσβασιμότητα';

  @override
  String get preferencesBrowser => 'Ευρετήριο καρτών';

  @override
  String get preferencesBrowserFontSize => 'Browser font size';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Display media filenames in Browser fields';

  @override
  String get preferencesControls => 'Στοιχεία ελέγχου';

  @override
  String get preferencesGestures => 'Ενεργοποίηση χειρονομιών';

  @override
  String get preferencesGesturesSummary =>
      'Use configured touch gestures to operate the Reviewer.';

  @override
  String get preferencesReviewer => 'Οθόνη μελέτης';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Show answer buttons';

  @override
  String get preferencesHideHardAndEasy =>
      'Απόκρυψη κουμπιών «Hard» και «Easy»';

  @override
  String get preferencesCenterVertically => 'Στοίχιση στο κέντρο';

  @override
  String get preferencesAnswerButtonPosition => 'Θέση κουμπιών απάντησης';

  @override
  String get preferencesPositionTop => 'Πάνω';

  @override
  String get preferencesPositionBottom => 'Κάτω';

  @override
  String get preferencesPositionHidden => 'Καμία';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'Αφή 9 σημείων';

  @override
  String get preferencesCornerGesturesSummary =>
      'Enable tap gestures in the corners and center of the card.';

  @override
  String get preferencesSwipeSensitivity => 'Ευαισθησία ολίσθησης';

  @override
  String get preferencesDoubleTapTimeout => 'Double tap time interval';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Προφίλ';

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
  String get add => 'Προσθήκη';

  @override
  String get deckPickerAdd => 'Προσθήκη';

  @override
  String get save => 'Αποθήκευση';

  @override
  String get cardTemplateEditorTitle => 'Τύποι κάρτας';

  @override
  String get cardTemplate => 'Πρότυπο';

  @override
  String get cardTemplateFrontTab => 'Ερώτηση';

  @override
  String get cardTemplateBackTab => 'Απάντηση';

  @override
  String get cardTemplateStylingTab => 'Μορφοποίηση';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Εισάγετε πεδίο';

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
  String get cardTemplateQuestion => 'Πρόσθιο πρότυπο';

  @override
  String get cardTemplateAnswer => 'Οπίσθιο πρότυπο';

  @override
  String get cardTemplateCss => 'Μορφοποίηση';

  @override
  String get cardTemplateSaved => 'Οι αλλαγές αποθηκεύτηκαν.';

  @override
  String get cardTemplateDiscardTitle => 'Απόρριψη αλλαγών;';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Απόρριψη';

  @override
  String get editCardTemplates => 'Επεξεργασία καρτών';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Ακύρωση';

  @override
  String get deckPickerCancel => 'Ακύρωση';

  @override
  String get rename => 'Μετονομασία';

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
  String get close => 'Κλείσιμο';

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
  String get deckPickerTitle => 'Τράπουλες';

  @override
  String get deckPickerSyncAccount => 'Συγχρονισμός λογαριασμού';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Τράπουλες';

  @override
  String get searchDecks => 'Αναζήτηση τραπουλών';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Κλείσιμο';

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
  String get checkDatabase => 'Έλεγχος βάσης δεδομένων';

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
  String get databaseCheckProgressTitle => 'Έλεγχος βάσης δεδομένων';

  @override
  String get databaseCheckStageIntegrity => 'Έλεγχος συλλογής...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Έλεγχος καρτών...';

  @override
  String get databaseCheckStageNotes => 'Έλεγχος σημειώσεων...';

  @override
  String get databaseCheckStageHistory => 'Έλεγχος ιστορικού...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'Η βάση δεδομένων ξαναδημιουργήθηκε και βελτιώθηκε.';

  @override
  String get databaseCheckCorrupt =>
      'Η συλλογή είναι κατεστραμμένη. Παρακαλώ αντικαταστήστε την από ένα αυτόματο αντίγραφο ασφαλείας.';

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
      other: 'Διορθώθηκαν $count μη έγκυρες ιδιότητες κάρτας.',
      one: 'Διορθώθηκε $count μη έγκυρη ιδιότητα κάρτας.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Προστέθηκε η τελευταία ώρα αξιολόγησης σε $count κάρτες.',
      one: 'Προστέθηκε η τελευταία ώρα αξιολόγησης σε $count κάρτα .',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Διαγράφηκαν $count κάρτες με ελλείπουσα σημείωση.',
      one: 'Διαγράφηκε $count κάρτα με ελλείπουσα σημείωση.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Διορθώθηκαν $count ελλείπουσες τράπουλες.',
      one: 'Διορθώθηκε $count ελλείπουσα τράπουλα.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Διορθώθηκαν $count σημείωσεις με λανθασμένο αριθμό πεδίων.',
      one: 'Διορθώθηκε μια σημείωση με λανθασμένο αριθμό πεδίων.',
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
      other: 'Διαγράφηκαν $count κάρτες με διπλό πρότυπο.',
      one: 'Διαγράφηκε $count κάρτα με διπλό πρότυπο.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Διαγράφηκαν $count κάρτες με ελλείπον πρότυπο.',
      one: 'Διαγράφηκε $count κάρτα με ελλείπον πρότυπο.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Διορθώθηκαν $count καταχώρησεις επανάληψεων με μη έγκυρες ιδιότητες.',
      one: 'Διορθώθηκε $count καταχώρηση επανάληψης με μη έγκυρες ιδιότητες.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Διορθώθηκαν $count σημειώσεις με μη έγκυρους utf8 χαρακτήρες.',
      one: 'Διορθώθηκε μια σημείωση με μη έγκυρους utf8 χαρακτήρες.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Διορθώθηκαν $count αντικείμενα με χρονικά σημεία στο μέλλον.',
      one: 'Διορθώθηκε $count αντικείμενο με χρονικά σημεία στο μέλλον.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Στατιστικά';

  @override
  String get statisticsDecks => 'Τράπουλες';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Παρακαλώ ελέγξτε τη βάση δεδομένων και μετά ξαναπροσπαθήστε.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Μελέτη';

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
  String get newCards => 'Νέο';

  @override
  String get learningCards => 'Εκμάθηση';

  @override
  String get reviewCards => 'Due';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Λήψη κοινόχρηστων τραπουλών';

  @override
  String get createDeck => 'Δημιουργία τράπουλας';

  @override
  String get createFilteredDeck => 'Δημιουργία φιλτραρισμένης τράπουλας';

  @override
  String get create => 'Δημιουργία';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Νέο όνομα:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Παλαιότερες εμφανίζονται πρώτα';

  @override
  String get filteredDeckOrderRandom => 'Τυχαία';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Αύξοντα διαστήματα';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Φθίνοντα διαστήματα';

  @override
  String get filteredDeckOrderLapses => 'Περισσότερα ολισθήματα';

  @override
  String get filteredDeckOrderAdded => 'Σειρά που προστέθηκε';

  @override
  String get filteredDeckOrderDue => 'Due';

  @override
  String get filteredDeckOrderReverseAdded => 'Οι τελευταίες προσθήκες πρώτα';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Αύξουσα ανακτησιμότητα';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Φθίνουσα ανακτησιμότητα';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Relative overdueness';

  @override
  String get filter => 'Φίλτρο';

  @override
  String get search => 'Αναζήτηση';

  @override
  String get limitTo => 'Περιορισμός σε';

  @override
  String get cardsSelectedBy => 'κάρτες επελεγμένες κατά';

  @override
  String get orderAdded => 'Σειρά που προστέθηκε';

  @override
  String get orderDue => 'Order due';

  @override
  String get orderRandom => 'Τυχαία';

  @override
  String get enableSecondFilter => 'Ενεργοποίηση δεύτερου φίλτρου';

  @override
  String get secondSearch => 'Φίλτρο 2';

  @override
  String get secondLimit => 'Περιορισμός σε';

  @override
  String get options => 'Επιλογές';

  @override
  String get rescheduleCards =>
      'Επαναπρογραμματισμός καρτών βάσει των απαντήσεων μου σε αυτή την τράπουλα';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Δημιουργία/ενημέρωση αυτής της τράπουλας ακόμα και αν είναι κενή';

  @override
  String get build => 'Χτίσιμο';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Προσθήκη σημείωσης';

  @override
  String get browseCards => 'Περιήγηση καρτών';

  @override
  String get rebuildFilteredDeck => 'Ανακατασκευή';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Μετονομασία τράπουλας';

  @override
  String get createSubdeck => 'Δημιουργία υποτράπουλας';

  @override
  String get deckOptions => 'Επιλογές τράπουλας';

  @override
  String get deckOptionsNewLimit => 'Νέες κάρτες ανά ημέρα';

  @override
  String get deckOptionsReviewLimit => 'Μέγιστες επαναλήψεις ανά ημέρα';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Νέες κάρτες ανά ημέρα';

  @override
  String get deckOptionsReviewDeckLimit => 'Μέγιστες επαναλήψεις ανά ημέρα';

  @override
  String get deckOptionsNewTodayLimit => 'Νέες κάρτες ανά ημέρα';

  @override
  String get deckOptionsReviewTodayLimit => 'Μέγιστες επαναλήψεις ανά ημέρα';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Οι νέες κάρτες αγνοούν το όριο επαναλήψεων';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'Τα όρια ξεκινούν από την κορυφή';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Επιθυμητή ανάκληση';

  @override
  String get deckOptionsIgnoreBeforeDate => 'Παράλειψη επαναλήψεων πριν';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Εάν οριστεί, οι κάρτες που έχουν γίνει επανάληψη πριν από την προβλεπόμενη ημερομηνία θα αγνοηθούν κατά τη βελτιστοποίηση των παραμέτρων FSRS.\nΑυτό μπορεί να είναι χρήσιμο εάν έχετε εισάγει δεδομένα χρονοπρογραμματισμού κάποιου άλλου ή έχετε αλλάξει τον τρόπο με τον οποίο χρησιμοποιείτε τα κουμπιά απαντήσεων.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Επαναπρογραμματισμός καρτών σε αλλαγή';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Ανάλογα με την επιθυμητή ανάκληση, μπορεί να οδηγήσει σε μεγάλο αριθμό καρτών που θα γίνουν due, οπότε δεν συνιστάται κατά την πρώτη μετάβαση από το SM2. Χρησιμοποιήστε αυτή την επιλογή με φειδώ, καθώς θα προσθέσει μια εγγραφή επανάληψης σε κάθε κάρτα σας και θα αυξήσει το μέγεθος της συλλογής σας.';

  @override
  String get deckOptionsLearningStepsTitle => 'Βήματα εκμάθησης';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Μία ή περισσότερες καθυστερήσεις, διαχωρισμένες με κενά. Θα χρησιμοποιηθεί η πρώτη καθυστέρηση\nόταν πατάτε το κουμπί «ξανά» σε μια νέα κάρτα, και είναι 1 λεπτό από προεπιλογή.\nΤο κουμπί `Καλό` θα προχωρήσει στο επόμενο βήμα, το οποίο είναι 10 λεπτά από προεπιλογή.\nΜόλις περάσουν όλα τα βήματα, η κάρτα θα γίνει κάρτα για επανάληψη και\nθα εμφανιστεί σε διαφορετική ημέρα. Οι καθυστερήσεις είναι τυπικά σε λεπτά (π.χ. \'1m\') ή μέρες (π.χ. \'2d\'), αλλά ώρες (π.χ. \'1h\') ή δευτερόλεπτα (π.χ. \'30s\') υποστηρίζονται επίσης.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Επαναφορά αυτής της ρύθμισης στην προεπιλεγμένη της τιμή.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'The graduating interval should be longer than the final learning step.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Διάστημα αποφοίτησης';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Διάστημα για \"Εύκολο\"';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Επαναφορά αυτής της ρύθμισης στην προεπιλεγμένη της τιμή.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Αναβολή';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'When you study a card, related cards of these types can be hidden until the next day.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Επαναφορά αυτής της ρύθμισης στην προεπιλεγμένη της τιμή.';

  @override
  String get deckOptionsBuryNew => 'Αναβολή νέων ομοειδών';

  @override
  String get deckOptionsBuryNewDescription =>
      'Αναβολή σχετικών νέων καρτών μέχρι την επόμενη ημέρα';

  @override
  String get deckOptionsBuryReviews => 'Αναβολή ομοειδών επαναλήψεων';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Αναβολή σχετικών επαναλήψεων μέχρι την επόμενη ημέρα';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Bury interday learning siblings';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Αν άλλες κάρτες \"προς εκμάθηση\" της ίδιας σημείωσης με διαστήματα > 1 μέρα\nθα καθυστερήσουν έως την επόμενη ημέρα.';

  @override
  String get deckOptionsAudioTitle => 'Ήχος';

  @override
  String get deckOptionsAudioRevert =>
      'Επαναφορά αυτής της ρύθμισης στην προεπιλεγμένη της τιμή.';

  @override
  String get deckOptionsDisableAutoplay => 'Μη αυτόματη αναπαραγωγή ήχου';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Όταν ενεργοποιηθεί, το Anki δεν θα παίζει τον ήχο αυτόματα.\nΜπορεί να παίζει χειροκίνητα με το πάτημα ενός εικονιδίου ήχου ή χρησιμοποιώντας την ενέργεια επανέναρξης.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Παράλειψη της ερώτησης κατά την επανεμφάνιση της απάντησης';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Εάν ο ήχος της ερώτησης θα πρέπει να συμπεριλαμβάνεται όταν η ενέργεια Αναπαραγωγή χρησιμοποιείται ενώ κοιτάτε την πλευρά της απάντησης μιας κάρτας.';

  @override
  String get deckOptionsTimerTitle => 'Χρονόμετρο';

  @override
  String get deckOptionsTimerRevert =>
      'Επαναφορά αυτής της ρύθμισης στην προεπιλεγμένη της τιμή.';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Μέγιστος χρόνος απάντησης σε δευτερόλεπτα';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Ο μέγιστος αριθμός δευτερολέπτων που καταγράφονται σε μια επανάληψη. Αν η απάντηση υπερβαίνει αυτόν τον χρόνο (επειδή φύγατε για παράδειγμα από την οθόνη),\nο χρόνος που θα καταγραφεί θα είναι το όριο που θέσατε.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Το Anki μπορεί να προγραμματίσει τις επαναλήψεις πιο αποτελεσματικά όταν κρατάτε την κάθε ερώτηση σύντομη.';

  @override
  String get deckOptionsShowAnswerTimer => 'Εμφάνιση χρονόμετρου απάντησης';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Εμφάνιση στην οθόνη επαναλήψεων ενός χρονομετρητή που μετρά τα δευτερόλεπτα που\nχρειάζεστε για να κάνετε επανάληψη κάθε κάρτας.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Παύση χρονόμετρου κατά την απάντηση';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Αν ο χρόνος σταματάει όταν αποκαλύπτεται η απάντηση.\nΔεν επηρεάζει τα στατιστικά.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Το εύκολο διάστημα θα πρέπει να είναι τουλάχιστον όσο και το διάστημα αποφοίτησης.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Όταν το FSRS είναι ενεργοποιημένο, βήματα εκμάθησης μίας ή περισσότερων ημερών δεν προτείνονται.';

  @override
  String get deckOptionsLapsesTitle => 'ολισθήματα';

  @override
  String get deckOptionsRelearningSteps => 'Βήματα επανεκμάθησης';

  @override
  String get deckOptionsMinimumLapseInterval => 'Ελάχιστο διάστημα';

  @override
  String get deckOptionsLeechThreshold => 'Όριο leech';

  @override
  String get deckOptionsLeechAction => 'Ενέργεια για leech';

  @override
  String get deckOptionsLeechSuspendCard => 'Αναστολή κάρτας';

  @override
  String get deckOptionsLeechTagOnly => 'Ετικέτα μόνο';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Επαναφορά αυτής της ρύθμισης στην προεπιλεγμένη της τιμή.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Όταν το FSRS είναι ενεργοποιημένο, βήματα εκμάθησης μίας ή περισσότερων ημερών δεν προτείνονται.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Το ελάχιστο διάστημα παρέλευσης πρέπει να είναι τουλάχιστον όσο και το τελικό βήμα επανεκμάθησης.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Σειρά εισαγωγής';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Διαδοχικά (παλαιότερες κάρτες πρώτα)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Τυχαία';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Με τον προγραμματιστή V3, είναι καλύτερο να αφήσετε αυτή την προεπιλογή ως διαδοχική και να προσαρμόσετε την σειρά συγκέντρωσης νέων καρτών.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Εύκολες Ημέρες';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Δευτέρα';

  @override
  String get deckOptionsEasyDayTuesday => 'Τρίτη';

  @override
  String get deckOptionsEasyDayWednesday => 'Τετάρτη';

  @override
  String get deckOptionsEasyDayThursday => 'Πέμπτη';

  @override
  String get deckOptionsEasyDayFriday => 'Παρασκευή';

  @override
  String get deckOptionsEasyDaySaturday => 'Σάββατο';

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
  String get deckOptionsEasyDaySunday => 'Κυριακή';

  @override
  String get deckOptionsEasyDayMinimum => 'Ελάχιστο';

  @override
  String get deckOptionsEasyDayReduced => 'Μειωμένο';

  @override
  String get deckOptionsEasyDayNormal => 'Κανονικό';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Τουλάχιστον μία ημέρα θα πρέπει να έχει οριστεί σε \'Κανονικό\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Οι υπάρχουσες επαναλήψεις δεν θα επαναπρογραμματιστούν, εκτός εάν το \'Επαναπρογραμματισμός καρτών σε αλλαγή\' είναι ενεργοποιημένο στις επιλογές FSRS.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Προεπιλογή';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Αυτή η τράπουλα';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll =>
      'Βελτιστοποίηση όλων των προεπιλογών';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Βελτιστοποίηση όλων των προεπιλογών';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Βελτιστοποίηση παραμέτρων FSRS';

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
      other: '$percent% από $reviews επαναλήψεις',
      one: '$percent% από $reviews επανάληψη',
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
    return 'Βελτιστοποίηση προεπιλογής $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews επαναλήψεις',
      one: '$reviews επανάληψη',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Βελτιστοποίηση παραμέτρων FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Παράμετροι FSRS';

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
      'Οι παρεχόμενες παράμετροι FSRS δεν είναι έγκυρες. Αφήστε τις κενές για να χρησιμοποιήσετε τις προεπιλεγμένες παραμέτρους.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Έλεγχος υγείας κατά τη βελτιστοποίηση';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Ξαναδοκίμασε';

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
      'Οι τρέχουσες ρυθμίσεις FSRS είναι βέλτιστες.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Δεν βρέθηκαν επαναλήψεις. Παρακαλούμε ελέγξτε ότι αυτή η προεπιλογή έχει εκχωρηθεί σε όλες τις τράπουλες που θέλετε να βελτιστοποιήσετε (συμπεριλαμβανομένων των υποενοτήτων) και δοκιμάστε ξανά.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Το FSRS είναι καλά προσαρμοσμένο στη μνήμη σας.';

  @override
  String get deckOptionsFsrsBadFit =>
      'The FSRS health check suggests a poor fit.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Εκτίμηση';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Άκυρο';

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
      'Δεν βρέθηκαν επαναλήψεις. Παρακαλούμε ελέγξτε ότι αυτή η προεπιλογή έχει εκχωρηθεί σε όλες τις τράπουλες που θέλετε να βελτιστοποιήσετε (συμπεριλαμβανομένων των υποενοτήτων) και δοκιμάστε ξανά.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Το ιστορικό των επαναλήψεων δεν είναι αρκετό για τη διενέργεια αυτής της λειτουργίας.';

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
  String get deckQuestionAction => 'Ενέργεια κατά την ερώτηση';

  @override
  String get deckAnswerAction => 'Ενέργεια απάντησης';

  @override
  String get deckSecondsToShowQuestion => 'Δευτερόλεπτα για εμφάνιση ερώτησης';

  @override
  String get deckSecondsToShowAnswer => 'Δευτερόλεπτα για εμφάνιση απάντησης';

  @override
  String get deckWaitForAudio => 'Αναμονή για ήχο';

  @override
  String get deckAutoAdvanceShowAnswer => 'Εμφάνιση Απάντησης';

  @override
  String get deckAutoAdvanceShowReminder => 'Εμφάνιση Υπενθύμισης';

  @override
  String get deckAutoAdvanceBuryCard => 'Αναβολή κάρτας';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Απαντήστε \"Ξανά\"';

  @override
  String get deckAutoAdvanceAnswerGood => 'Απαντήστε \"Καλά\"';

  @override
  String get deckAutoAdvanceAnswerHard => 'Απαντήστε \"Δύσκολο\"';

  @override
  String get deckOptionsDiscardTitle => 'Απόρριψη αλλαγών;';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Απόρριψη';

  @override
  String get customStudy => 'Προσαρμοσμένη Μελέτη';

  @override
  String get exportDeck => 'Εξαγωγή τράπουλας';

  @override
  String get exportDialogTitle => 'Εξαγωγή τράπουλας';

  @override
  String get exportFormat => 'Μορφή εξαγωγής';

  @override
  String get exportScope => 'Τράπουλες';

  @override
  String get allDecks => 'Όλες οι τράπουλες';

  @override
  String get exportCollection => 'Πακέτο Συλλογής Anki';

  @override
  String get exportApkg => 'Πακέτο Τραπουλών Anki';

  @override
  String get exportNotes => 'Σημειώσεις σε απλό κείμενο';

  @override
  String get exportCards => 'Κάρτες σε απλό κείμενο';

  @override
  String get export => 'Εξαγωγή';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Εισαγωγή';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Εισαγωγή αρχείου...';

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
  String get exportReadyTitle => 'Εξαγωγή έτοιμη';

  @override
  String get exportSave => 'Αποθήκευση';

  @override
  String get exportShare => 'Κοινοποίηση';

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
  String get includeScheduling => 'Συμπερίληψη πληροφοριών προγραμματισμού';

  @override
  String get includeDeckConfigs => 'Συμπερίληψη προεπιλογών τραπουλών';

  @override
  String get includeMedia => 'Συμπερίληψη πολυμέσων';

  @override
  String get includeLegacy =>
      'Υποστήριξη παλαιότερων εκδόσεων Anki (πιο αργό/μεγαλύτερα αρχεία)';

  @override
  String get includeHtml => 'Συμπερίληψη HTML και αναφορών πολυμέσων';

  @override
  String get includeTags => 'Συμπερίληψη ετικετών';

  @override
  String get includeDeckName => 'Συμπερίληψη ονόματος τράπουλας';

  @override
  String get includeNotetypeName => 'Συμπερίληψη ονόματος τύπου σημείωσης';

  @override
  String get includeGuid => 'Συμπερίληψη μοναδικού αναγνωριστικού';

  @override
  String get unbury => 'Άρση αναβολής/αναστολής';

  @override
  String get createShortcut => 'Δημιουργία συντόμευσης';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Η αρχική σας οθόνη δεν επιτρέπει στο AnkiDroid να προσθέσει συντομεύσεις';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Σφάλμα κατά την προσθήκη συντόμευσης: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Επεξεργασία περιγραφής';

  @override
  String get deckDescriptionLabel => 'Περιγραφή';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Deck description saved';

  @override
  String get deckDescriptionDiscardTitle => 'Απόρριψη αλλαγών;';

  @override
  String get deckDescriptionDiscardMessage => 'Απόρριψη αλλαγών;';

  @override
  String get deckDescriptionDiscard => 'Απόρριψη';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Διαγραφή Τράπουλας';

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
  String get browserSearchHint => 'Αναζήτηση';

  @override
  String get browserManageColumns => 'Διαχείριση στηλών';

  @override
  String get browserColumnOptions => 'Διαχείριση στηλών';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Εξαίρεση στήλης';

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
  String get browserHistoryAllCards => 'Όλες οι κάρτες';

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
  String get browserHistoryClear => 'Εκκαθάριση ιστορικού';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Πλήρης συλλογή';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Τράπουλες';

  @override
  String get browserFilterNoteTypes => 'Τύποι σημειώσεων';

  @override
  String get browserFilterTags => 'Ετικέτες';

  @override
  String get browserFilterFlags => 'Σημαίες';

  @override
  String get browserFilterCardStates => 'Κατάσταση κάρτας';

  @override
  String get browserFilterFlagNone => 'Χωρίς σήμανση';

  @override
  String get browserFilterFlagRed => 'Κόκκινο';

  @override
  String get browserFilterFlagOrange => 'Πορτοκαλί';

  @override
  String get browserFilterFlagGreen => 'Πράσινο';

  @override
  String get browserFilterFlagBlue => 'Μπλε';

  @override
  String get browserFilterFlagPink => 'Ροζ';

  @override
  String get browserFilterFlagTurquoise => 'Τυρκουάζ';

  @override
  String get browserFilterFlagPurple => 'Μωβ';

  @override
  String get browserFilterCardStateNew => 'Νέο';

  @override
  String get browserFilterCardStateLearning => 'Εκμάθηση';

  @override
  String get browserFilterCardStateReview => 'Επανάληψη';

  @override
  String get browserFilterCardStateBuried => 'Σε αναβολή';

  @override
  String get browserFilterCardStateSuspended => 'Σε αναστολή';

  @override
  String get browserSaveSearch => 'Αποθήκευση αναζήτησης';

  @override
  String get browserSavedSearches => 'Οι αναζητήσεις μου';

  @override
  String get browserSavedSearchName => 'Όνομα για την τρέχουσα αναζήτηση';

  @override
  String get browserSavedSearchDuplicate => 'Το όνομα υπάρχει';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Ερώτηση';

  @override
  String get browserColumnAnswer => 'Απάντηση';

  @override
  String get browserColumnSortField => 'Ταξινόμηση κατά πεδίο';

  @override
  String get browserColumnDeck => 'Τράπουλα';

  @override
  String get browserColumnTags => 'Ετικέτες';

  @override
  String get browserColumnCards => 'Κάρτες';

  @override
  String get browserColumnCardType => 'Τύπος κάρτας';

  @override
  String get browserColumnNoteType => 'Τύπος σημείωσης';

  @override
  String get browserColumnDue => 'Due';

  @override
  String get browserColumnEase => 'Ευκολία';

  @override
  String get browserColumnAverageEase => 'Μέσος όρος ευκολίας';

  @override
  String get browserColumnCardModified => 'Τροποποιήθηκε (κάρτα)';

  @override
  String get browserColumnCreated => 'Δημιουργήθηκε';

  @override
  String get browserColumnNoteModified => 'Τροποποιήθηκε (σημείωση)';

  @override
  String get browserColumnInterval => 'Διάστημα';

  @override
  String get browserColumnAverageInterval => 'Μέσο ενδιάμεσο διάστημα';

  @override
  String get browserColumnLapses => 'Ολισθήματα';

  @override
  String get browserColumnReviews => 'Κριτικές';

  @override
  String get browserColumnFsrsDifficulty => 'Δυσκολία';

  @override
  String get browserColumnFsrsRetrievability => 'Ανακτησιμότητα';

  @override
  String get browserColumnFsrsStability => 'Σταθερότητα';

  @override
  String get browserColumnOriginalPosition => 'Θέση';

  @override
  String get browserDueFiltered => '(φιλτραρίστηκε)';

  @override
  String get browserNew => 'Νέο';

  @override
  String browserDueNew(int count) {
    return 'Νέες #$count';
  }

  @override
  String get browserLearning => '(μελέτη)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount δευτερόλεπτο';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count δευτερόλεπτα',
      one: '$count δευτερόλεπτο',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount λεπτό';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count λεπτά',
      one: '$count λεπτό',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount ώρα';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ώρες',
      one: '$count ώρα',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount ημέρα';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ημέρες',
      one: '$count ημέρα',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount μήνας';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count μήνες',
      one: '$count μήνας',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount χρόνος';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count χρόνια',
      one: '$count χρόνος',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Εναλλαγή καρτών/σημειώσεων';

  @override
  String get browserModeCards => 'Κάρτες';

  @override
  String get browserModeNotes => 'Σημειώσεις';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Μελέτη';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'O χρόνος ερώτησης παρήλθε';

  @override
  String get reviewerAnswerReminder => 'Χρόνος απάντησης';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Εμφάνιση Απάντησης';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Ηχογράφηση';

  @override
  String get reviewerStopVoiceRecording => 'Διακοπή';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Αναπαραγωγή';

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
  String get reviewerAgain => 'Ξανά';

  @override
  String get reviewerHard => 'Δύσκολη';

  @override
  String get reviewerGood => 'Καλή';

  @override
  String get reviewerEasy => 'Εύκολη';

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
  String get reviewerTimeboxTitle => 'Χρονικό όριο ξεπεράστηκε';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps κάρτες διαβάστηκαν σε $duration',
      one: '$reps κάρτα διαβάστηκε σε $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes λεπτά',
      one: '$minutes λεπτό',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Συνέχεια';

  @override
  String get reviewerTimeboxFinish => 'Τέλος';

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
  String get browserPreviewMark => 'Μαρκάρισμα';

  @override
  String get browserPreviewFlag => 'Σήμανση';

  @override
  String get browserPreviewEdit => 'Σύνταξη Σημείωσης';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Χωρίς σήμανση';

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
  String get browserPreviewPrevious => 'Πίσω';

  @override
  String get browserPreviewNext => 'Επόμενο';

  @override
  String get browserPreviewShowAnswer => 'Εμφάνιση Απάντησης';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current από $total';
  }

  @override
  String get browserPreview => 'Προεπισκόπιση';

  @override
  String get browserEdit => 'Επεξεργασία';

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
    return '$action αναιρέθηκε';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Αναίρεση $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Ακύρωση αναίρεσης $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action αναιρέθηκε';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Ακύρωση αναίρεσης $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Αναίρεση';

  @override
  String get browserRedoBulkAction => 'Επανεκτέλεση';

  @override
  String get browserSuspend => 'Αναστολή';

  @override
  String get browserBury => 'Αναβολή';

  @override
  String get browserDelete => 'Διαγραφή';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Επιλέξτε τη σειρά εμφάνισης';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Ενεργές';

  @override
  String get browserSortOtherSection => 'Διαθέσιμες';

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
  String get noteEditorTitle => 'Σύνταξη Σημείωσης';

  @override
  String get noteEditorAddTitle => 'Προσθήκη σημείωσης';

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
  String get noteEditorSaving => 'Αποθήκευση σημείωσης';

  @override
  String get noteEditorSaved => 'Saved';

  @override
  String get noteEditorManageTypes => 'Διαχείριση τύπων σημειώσεων';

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
  String get noteEditorTags => 'Ετικέτες';

  @override
  String get noteEditorEditTags => 'Επεξεργασία ετικετών';

  @override
  String get noteEditorAddTag => 'Προσθήκη ετικέτας';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'This tag already exists';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Φιλτράρισμα ετικετών';

  @override
  String get noteEditorDeck => 'Τράπουλα';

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
  String get noteEditorNoteType => 'Τύπος σημείωσης';

  @override
  String get noteEditorChooseDeck => 'Επιλογή Τράπουλας';

  @override
  String get noteEditorFilterDecks => 'Αναζήτηση τραπουλών';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Το πρώτο πεδίο είναι κενό.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Αδυναμία προσθήκης. Δεν έχετε προσθέσει απόκρυψη ή το πρώτο πεδίο είναι κενό.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Cloze deletions will only work on a Cloze note type';

  @override
  String get noteEditorFieldNotCloze =>
      'Η συμπλήρωση κενού μπορεί να χρησιμοποιηθεί σε πεδία που έχουν το φίλτρο \'cloze:\'. Αυτό είναι τυπικά το πρώτο πεδίο.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Τέλος';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Διαγραφή τράπουλας…\nΠαρακαλούμε περιμένετε.';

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
  String get undoDeckDeletion => 'Αναίρεση';

  @override
  String get redoDeckDeletion => 'Επανεκτέλεση';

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
  String get undoDeckUnbury => 'Αναίρεση';

  @override
  String get redoDeckUnbury => 'Επανεκτέλεση';

  @override
  String get customStudyCardStateOrTag =>
      'Μελέτη ανά κατάσταση κάρτας ή ανά ετικέτα';

  @override
  String get customStudyNewCardsOnly => 'Μόνο νέες κάρτες';

  @override
  String get customStudyDueCardsOnly => 'Μόνο κάρτες με προθεσμία';

  @override
  String get customStudyReviewCardsRandom =>
      'Όλες οι κάρτες προς επανάληψη σε τυχαία σειρά';

  @override
  String get customStudyAllCardsRandom =>
      'Όλες οι κάρτες σε τυχαία σειρά (χωρίς επαναπρογραμματισμό)';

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
  String get reviewAhead => 'Επανάληψη εκ των προτέρων';

  @override
  String get reviewAheadDays => 'Επανάληψη εκ των προτέρων κατά';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Επανάληψη ξεχασμένων καρτών';

  @override
  String get forgottenCardsDays =>
      'Επανάληψη καρτών που ξεχάσατε την τελευταία φορά';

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
  String get previewNewCards => 'Προεπισκόπηση νέων καρτών';

  @override
  String get previewNewCardsDays =>
      'Επανάληψη νέων καρτών που προστέθηκαν την τελευταία φορά';

  @override
  String get increaseTodaysNewLimit => 'Αυξήση του σημερινού ορίου νέων καρτών';

  @override
  String get increaseTodaysReviewLimit =>
      'Αυξήση του σημερινού ορίου επαναλήψεων';

  @override
  String availableNewCards(String countString) {
    return 'Διαθέσιμες νέες κάρτες: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Διαθέσιμες κάρτες προς επανάληψη: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count σε υπο-τράπουλες)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Καμία κάρτα δεν ταιριάζει με τα κριτήρια που δώσατε.';

  @override
  String get day => 'ημέρα';

  @override
  String get days => 'ημέρες';

  @override
  String get fsrsSimulatorTitle => 'Προσομοιωτής FSRS (πειραματικό)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS Προσομοιωτής επιθυμητής ανάκλησης (πειραματικός)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Ημέρες για προσομοίωση';

  @override
  String get fsrsSimulatorExtraCards =>
      'Επιπρόσθετες νέες κάρτες για προσομοίωση';

  @override
  String get fsrsSimulatorDesiredRetention => 'Επιθυμητή ανάκληση';

  @override
  String get fsrsSimulatorAdvanced => 'Ρυθμίσεις για προχωρημένους';

  @override
  String get fsrsSimulatorMaxInterval => 'Μέγιστο διάστημα';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Οι νέες κάρτες αγνοούν το όριο επαναλήψεων';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspend leeches';

  @override
  String get fsrsSimulatorLeechThreshold => 'Όριο leech';

  @override
  String get fsrsSimulatorSmooth => 'Ομαλό γράφημα';

  @override
  String get fsrsSimulatorEasyDays => 'Εύκολες Ημέρες';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Προσομοίωση';

  @override
  String get fsrsSimulatorClearLast => 'Εκκαθάριση προηγούμενης προσομοίωσης';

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
  String get fsrsSimulatorTime => 'Χρόνος επαναλήψεων/μέρα';

  @override
  String get fsrsSimulatorMemorized => 'Απομνημονευμένα';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Πραγματική Ανάκληση';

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
  String get fsrsSimulatorReviewOrder => 'Σειρά ταξινόμησης επαναλήψεων';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Υπολογισμός βέλτιστης ανάκλησης.';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Υπολογισμός βέλτιστης ανάκλησης.';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Επανάληψη: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Ελάχιστη προτεινόμενη ανάκληση: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Η επιθυμητή ανάκληση είναι χαμηλότερη της βέλτιστης. Συνιστάται η αύξησή της.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Αδύνατη η εκτίμηση της βέλτιστης ανάκλησης.';

  @override
  String get fsrsReviewOrderDay => 'Προθεσμία, μετά τυχαία';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Προθεσμία, μετά τράπουλα';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Τράπουλα, μετά προθεσμία';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Αύξοντα διαστήματα';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Φθίνοντα διαστήματα';

  @override
  String get fsrsReviewOrderEaseAscending => 'Αύξουσα ευκολία';

  @override
  String get fsrsReviewOrderEaseDescending => 'Φθίνουσα ευκολία';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => 'Αύξουσα ανακτησιμότητα';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Φθίνουσα ανακτησιμότητα';

  @override
  String get fsrsReviewOrderRandom => 'Τυχαία';

  @override
  String get deckOptionsDisplayOrderTitle => 'Σειρά εμφάνισης';

  @override
  String get deckOptionsNewGatherPriority => 'Σειρά συγκέντρωσης νέων καρτών';

  @override
  String get deckOptionsGatherDeck => 'Τράπουλα';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Τράπουλα, μετά τυχαίες σημειώσεις';

  @override
  String get deckOptionsGatherLowestPosition => 'Αύξουσα θέση';

  @override
  String get deckOptionsGatherHighestPosition => 'Φθίνουσα θέση';

  @override
  String get deckOptionsGatherRandomNotes => 'Τυχαίες σημειώσεις';

  @override
  String get deckOptionsGatherRandomCards => 'Τυχαίες κάρτες';

  @override
  String get deckOptionsNewCardSortOrder => 'Σειρά ταξινόμησης νέων καρτών';

  @override
  String get deckOptionsSortTemplateThenGather => 'Τύπος κάρτας';

  @override
  String get deckOptionsSortGather => 'Σειρά συγκέντρωσης';

  @override
  String get deckOptionsSortTemplateThenRandom => 'Τύπος κάρτας, μετά τυχαία';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Τυχαία σημείωση, μετά τύπος κάρτας';

  @override
  String get deckOptionsSortRandom => 'Τυχαία';

  @override
  String get deckOptionsNewReviewMix => 'Σειρά νέων/επαναλήψεων';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Ενδοημερήσια σειρά εκμάθησης/επανάληψης';

  @override
  String get deckOptionsMixWithReviews => 'Ανάμιξη με επαναλήψεις';

  @override
  String get deckOptionsMixAfterReviews => 'Εμφάνιση μετά από επαναλήψεις';

  @override
  String get deckOptionsMixBeforeReviews => 'Εμφάνιση πριν από επαναλήψεις';

  @override
  String get deckOptionsReviewOrder => 'Σειρά ταξινόμησης επαναλήψεων';

  @override
  String get deckOptionsReviewDueDateThenRandom => 'Προθεσμία, μετά τυχαία';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Προθεσμία, μετά τράπουλα';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Τράπουλα, μετά προθεσμία';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Αύξοντα διαστήματα';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Φθίνοντα διαστήματα';

  @override
  String get deckOptionsReviewEaseAscending => 'Αύξουσα ευκολία';

  @override
  String get deckOptionsReviewEaseDescending => 'Φθίνουσα ευκολία';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Αύξουσα δυσκολία';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => 'Φθίνουσα δυσκολία';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Αύξουσα ανακτησιμότητα';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Φθίνουσα ανακτησιμότητα';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Relative overdueness';

  @override
  String get deckOptionsReviewRandom => 'Τυχαία';

  @override
  String get deckOptionsReviewAdded => 'Σειρά που προστέθηκε';

  @override
  String get deckOptionsReviewReverseAdded => 'Οι τελευταίες προσθήκες πρώτα';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Σύνθετα';

  @override
  String get deckOptionsAdvancedRevert =>
      'Επαναφορά αυτής της ρύθμισης στην προεπιλεγμένη της τιμή.';

  @override
  String get deckOptionsCustomScheduling => 'Προσαρμοσμένος προγραμματισμός';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Επηρεάζει ολόκληρη την συλλογή. Χρησιμοποιήστε με δική σας ευθύνη!';

  @override
  String get deckOptionsMaximumInterval => 'Μέγιστο διάστημα';

  @override
  String get deckOptionsHistoricalRetention => 'Ιστορικό ανάκλησης';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Όταν λείπει κάποιο από το ιστορικό των επαναλήψεών σας, το FSRS πρέπει να συμπληρώσει τα κενά. Από προεπιλογή, υποθέτει ότι όταν κάνατε αυτές τις παλιές επαναλήψεις, θυμόσασταν το 90% του υλικού. Εάν η παλιά σας ανάκληση ήταν αισθητά υψηλότερη ή χαμηλότερη από το 90%, η προσαρμογή αυτής της επιλογής θα επιτρέψει στο FSRS να προσεγγίσει καλύτερα τις επαναλήψεις που λείπουν. Το ιστορικό των επαναλήψεών σας μπορεί να είναι ελλιπές για δύο λόγους: 1. Επειδή έχετε χρησιμοποιήσει την επιλογή \"αγνόηση επαναλήψεων στο παρελθόν\". 2. Επειδή διαγράψατε προηγουμένως τα αρχεία καταγραφής επαναλήψεων για να ελευθερώσετε χώρο ή εισάγετε υλικό από διαφορετικό πρόγραμμα SRS. Το τελευταίο είναι αρκετά σπάνιο, οπότε αν δεν έχετε χρησιμοποιήσει την πρώτη επιλογή, πιθανώς δεν χρειάζεται να προσαρμόσετε αυτή τη ρύθμιση.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Ο μέγιστος αριθμός ημερών που θα περιμένει μια κάρτα για επανάληψη. Όταν οι επαναλήψεις έχουν φτάσει το όριο, τα \"Δύσκολο\", \"Καλώς\" και \"Εύκολο\" θα δίνουν ίδια διαστήματα.\nΌσο μικρότερος είναι, τόσο μεγαλύτερος θα είναι ο φόρτος εργασίας.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Δεν συνιστάται μέγιστο διάστημα μικρότερο των 6 μηνών.';

  @override
  String get deckOptionsStartingEase => 'Αρχική ευκολία';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Ο πολλαπλασιαστής ευκολίας με τον οποίο ξεκινάνε οι νέες κάρτες. Ως προεπιλογή, το κουμπί \"Καλά\" σε μία νέα κάρτα που έχετε μελετήσει, θα καθυστερήσει την επόμενη επανάληψη κατά 2.5x σχετικά με το προηγούμενο διάστημα.';

  @override
  String get deckOptionsEasyBonus => 'Βonus ευκολίας';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Ένας πρόσθετος πολλαπλασιαστής πουεφαρμόζεται στο διάστημα επανάληψης μιας κάρτας όταν την αξιολογείτε ως \'Εύκολη\'';

  @override
  String get deckOptionsIntervalModifier => 'Tροποποιητής διαστήματος';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Ο πολλαπλασιαστής εφαρμόζεται σε όλες τις επαναλήψεις και μικρές αλλαγές του μπορούν να χρησιμοποιηθούν για να κάνουν το Anki πιο συντηρητικό ή επιθετικό στον προγραμματισμό του. Παρακαλώ δείτε το εγχειρίδιο πριν αλλάξετε αυτή την ρύθμιση.';

  @override
  String get deckOptionsHardInterval => 'Διάστημα για \"Δύσκολο\"';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Ο πολλαπλασιαστής που εφαρμόζεται στο διάστημα επανάληψης μετά από απάντηση \'Δύσκολο\'.';

  @override
  String get deckOptionsNewInterval => 'Νέο διάστημα';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Ο πολλαπλασιαστής που εφαρμόζεται στο διάστημα επανάληψης μετά από απάντηση \'Ξανά\'.';

  @override
  String get noteEditorSave => 'Αποθήκευση';

  @override
  String get noteEditorCancel => 'Ακύρωση';

  @override
  String get noteEditorAdd => 'Add';

  @override
  String get noteEditorDone => 'Επιβεβαίωση';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Κάρτα';

  @override
  String get cardInfoCardId => 'ID κάρτας';

  @override
  String get cardInfoNoteId => 'ID σημείωσης';

  @override
  String get cardInfoDeck => 'Τράπουλα';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Διάστημα';

  @override
  String get cardInfoReviews => 'Κριτικές';

  @override
  String get cardInfoLapses => 'Ολισθήματα';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Ετικέτες';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Προστέθηκε';

  @override
  String get cardInfoFirstReview => 'Πρώτη επανάληψη';

  @override
  String get cardInfoLatestReview => 'Τελευταία επανάληψη';

  @override
  String get cardInfoDueDate => 'Προθεσμία';

  @override
  String get cardInfoStatsInterval => 'Διάστημα';

  @override
  String get cardInfoEase => 'Ευκολία';

  @override
  String get cardInfoStatsReviews => 'Επαναλήψεις';

  @override
  String get cardInfoStatsLapses => 'Ολισθήματα';

  @override
  String get cardInfoAverageTime => 'Μέσος χρόνος απάντησης';

  @override
  String get cardInfoTotalTime => 'Συνολικός χρόνος';

  @override
  String get cardInfoStatsType => 'Τύπος κάρτας';

  @override
  String get cardInfoNotetype => 'Τύπος σημείωσης';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Αξιολόγηση';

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
  String get mediaCheck => 'Έλεγχος πολυμέσων';

  @override
  String get mediaCheckLoading => 'Έλεγχος πολυμέσων…';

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
  String get mediaCheckDeleteUnused => 'Διαγραφή αχρησιμοποίητων';

  @override
  String get mediaCheckConfirmTrash => 'Διαγραφή αχρησιμοποίητων πολυμέσων;';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Επαναφορά διαγραμμένων';

  @override
  String get mediaCheckEmptyTrash => 'Άδειασμα Κάδου Ανακύκλωσης';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Ετικέτα σε ελλείποντα';

  @override
  String get mediaCheckMissingTag => 'ελλείποντα-πολυμέσα';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Έλεγχος πολυμέσων';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Σήμερα';

  @override
  String get statisticsYesterday => 'Χθες';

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
  String get statisticsEaseGraph => 'Κουμπιά απάντησης';

  @override
  String get statisticsDifficultyGraph => 'Δυσκολία';

  @override
  String get statisticsRetrievabilityGraph => 'Ανακτησιμότητα';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Σταθερότητα';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Εύρος';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Καθημερινός φόρτος';

  @override
  String get statisticsGraphBacklog => 'Backlog';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Χθες';

  @override
  String get statisticsPeriodWeek => 'Τελευταία εβδομάδα';

  @override
  String get statisticsPeriodMonth => 'Τελευταίος μήνας';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Τελευταίο έτος';

  @override
  String get statisticsPeriodAllTime => 'Συνολικός χρόνος';

  @override
  String get statisticsTypeLearning => 'Εκμάθηση';

  @override
  String get statisticsTypeRelearning => 'Επανεκμάθηση';

  @override
  String get statisticsTypeYoung => 'Πρόσφατες';

  @override
  String get statisticsTypeMature => 'Ώριμες';

  @override
  String get statisticsTypeFiltered => 'Φιλτραρισμένα';

  @override
  String get statisticsHoursTotal => 'Σύνολο';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Pass';

  @override
  String get statisticsRetentionFailed => 'Fail';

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
  String get statisticsSavePdf => 'Αποθήκευση PDF';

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
  String get statisticsPrintAverage => 'Μέσος';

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
  String get statisticsPrintYes => 'Ναι';

  @override
  String get statisticsPrintNo => 'Όχι';

  @override
  String get emptyCardsTitle => 'Κενές κάρτες';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Καμία κενή κάρτα.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Διαγραφή κενών καρτών';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Διαγραφή...';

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
