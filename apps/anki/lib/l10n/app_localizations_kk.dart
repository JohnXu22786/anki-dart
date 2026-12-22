// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kazakh (`kk`).
class AppLocalizationsKk extends AppLocalizations {
  AppLocalizationsKk([String locale = 'kk']) : super(locale);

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
  String get collectionDefaultDeck => 'Әдепкі';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Қарапайым (және кері карта)';

  @override
  String get collectionBasicOptionalReversed =>
      'Қарапайым (қосымша кері карта)';

  @override
  String get collectionCloze => 'Саңылау толтыру';

  @override
  String get collectionFront => 'Алды';

  @override
  String get collectionBack => 'Арты';

  @override
  String get collectionAddReverse => 'Керісін Қосу';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Арты Қосымша';

  @override
  String get collectionComments => 'Пікірлер';

  @override
  String get collectionCardOne => '1-і Карта';

  @override
  String get collectionCardTwo => '2-і Карта';

  @override
  String get collectionImageOcclusion => 'Image Occlusion';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Кескін';

  @override
  String get collectionHeader => 'Бас дерек';

  @override
  String get collectionToggleMasks => 'Перде Қосу/Өшіру';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Баптаулар';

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
  String get profiles => 'Профилдер';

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
  String get add => 'Қосу';

  @override
  String get deckPickerAdd => 'Қосу';

  @override
  String get save => 'Save';

  @override
  String get cardTemplateEditorTitle => 'Card types';

  @override
  String get cardTemplate => 'Үлгі';

  @override
  String get cardTemplateFrontTab => 'Question';

  @override
  String get cardTemplateBackTab => 'Answer';

  @override
  String get cardTemplateStylingTab => 'Безендіру';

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
  String get cardTemplateQuestion => 'Алдыңғы Үлгі';

  @override
  String get cardTemplateAnswer => 'Артқы Үлгі';

  @override
  String get cardTemplateCss => 'Безендіру';

  @override
  String get cardTemplateSaved => 'Өзгерістер сақталды.';

  @override
  String get cardTemplateDiscardTitle => 'Өзгерістерді тастау?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Тастау';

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
  String get deckPickerCancel => 'Cancel';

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
  String get deckPickerTitle => 'Колодалар';

  @override
  String get deckPickerSyncAccount => 'Тіркелгіні үйлестіру';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Колодалар';

  @override
  String get searchDecks => 'Search decks';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Жабу';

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
  String get checkDatabase => 'Дерекқорды Тексеру';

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
  String get databaseCheckProgressTitle => 'Дерекқорды Тексеру';

  @override
  String get databaseCheckStageIntegrity => 'Жинақты тексеру...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Карталарды тексеру...';

  @override
  String get databaseCheckStageNotes => 'Жазбаларды тексеру...';

  @override
  String get databaseCheckStageHistory => 'Тарихты тексеру...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'Дерекқор қайта құрылды және оңтайландырылды.';

  @override
  String get databaseCheckCorrupt =>
      'Жинақ файлы бүлінген. Авоматты сақтық көшірмеден қалпына келтіріңіз.';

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
    return '$count жарамсыз карта қасиеті түзелді.';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    return 'Кейінгі қайталау уақыты $count картаға қосылды.';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    return 'Жазбасы жоқ $count карта жойылды.';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    return '$count жоқ колода түзелді.';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    return 'Өріс саны қате $count жазба түзелді.';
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
    return 'Үлгісі қайталанған $count карта жойылды.';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    return 'Үлгісі жоқ $count карта жойылды.';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    return 'Қасиеттері жарамсыз $count қайталау түзелді.';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    return 'Жарамсыз utf8 таңбалары бар $count жазба түзелді.';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Уақыт белгісі болашақта тұрған $count нысан түзелді.',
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
  String get statisticsDecks => 'Колодалар';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Дерекқорды Тексеру әрекетін қолданыңыз, сосын қайталап көріңіз.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Оқу';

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
  String get learningCards => 'Үйренуде';

  @override
  String get reviewCards => 'Due';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Add shared deck';

  @override
  String get createDeck => 'Колода Жасау';

  @override
  String get createFilteredDeck => 'Create filtered deck';

  @override
  String get create => 'Create';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Жаңа атау:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'Алдымен ескілер көрінеді';

  @override
  String get filteredDeckOrderRandom => 'Кездейсоқ';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Артатын аралықтар';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Азаятын аралықтар';

  @override
  String get filteredDeckOrderLapses => 'Ең көп босау';

  @override
  String get filteredDeckOrderAdded => 'Қосу реті';

  @override
  String get filteredDeckOrderDue => 'Due';

  @override
  String get filteredDeckOrderReverseAdded => 'Соңғы қосылғын бірінші';

  @override
  String get filteredDeckOrderRetrievabilityAscending => 'Түсірілімнің өсуі';

  @override
  String get filteredDeckOrderRetrievabilityDescending => 'Түсірілімнің кемуі';

  @override
  String get filteredDeckOrderRelativeOverdueness =>
      'Салыстырмалы мерзімі өткендік';

  @override
  String get filter => 'Сүзгі';

  @override
  String get search => 'Іздеу';

  @override
  String get limitTo => 'Шектеу:';

  @override
  String get cardsSelectedBy => 'карталарды таңдау:';

  @override
  String get orderAdded => 'Қосу реті';

  @override
  String get orderDue => 'Мерізім реті';

  @override
  String get orderRandom => 'Кездейсоқ';

  @override
  String get enableSecondFilter => 'Екінші сүзгі қосу';

  @override
  String get secondSearch => '2 Сүзгі';

  @override
  String get secondLimit => 'Шектеу:';

  @override
  String get options => 'Options';

  @override
  String get rescheduleCards =>
      'Колодадағы жауаптарым бойынша карталарды қайта жоспарлау';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'Бос болса да колоданы жасау/жаңарту';

  @override
  String get build => 'Құру';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Жазба Қосу';

  @override
  String get browseCards => 'Карталарды шолу';

  @override
  String get rebuildFilteredDeck => 'Қайта құру';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Колоданы қайта атау';

  @override
  String get createSubdeck => 'Create subdeck';

  @override
  String get deckOptions => 'Колода Баптаулары';

  @override
  String get deckOptionsNewLimit => 'Жаңа карталар/күн';

  @override
  String get deckOptionsReviewLimit => 'Күніне ең көп қайталау';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Жаңа карталар/күн';

  @override
  String get deckOptionsReviewDeckLimit => 'Күніне ең көп қайталау';

  @override
  String get deckOptionsNewTodayLimit => 'Жаңа карталар/күн';

  @override
  String get deckOptionsReviewTodayLimit => 'Күніне ең көп қайталау';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Қайталау шектеуі жаңа карталарға әсер етпейді';

  @override
  String get deckOptionsApplyAllParentLimits => 'Шектеулер жоғарыдан басталады';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Күткен меңгерім';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Осыдан бұрын қайталанған карталарды елемеу:';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Егер орнатылса, берілген күнге дейін қайталанған карталар FSRS параметрлерін оңтайландыру кезінде есепке алынбайды.\nБұл басқа біреудің жоспарлау деректерін импорттаған болсаңыз немесе жауап түймелерін пайдалану тәсілін өзгерткен жағдайда пайдалы.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Өзгерісте карталарды қайта жоспарлау';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Меңгерім деңгейіне байланысты бұл баптау көп картаның бірден мерзімді болуына\nәкелуі мүмкін, сондықтан SM-2 жүйесінен алғаш ауысқанда қолдану ұсынылмайды.\n\nБұл опцияны сақтықпен пайдаланыңыз: ол әр картаға қайталау жазбасын қосады\nжәне жинақ көлемін ұлғайтады.';

  @override
  String get deckOptionsLearningStepsTitle => 'Үйрену қадамдары';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Бос орынмен бөлінген бір немесе бірнеше кідіріс. Жаңа картада `Қайтадан`\nтүймесін басқанда алғашқы кідіріс қолданылады (әдетте 1 минут).\n`Жақсы`түймесі келесі қадамға өткізеді (әдетте 10 минут).\nБарлық қадамдардан өткен соң, карта қайталау картасына айналып,\nбасқа күні көрсетіледі. Шегерулер әдетте минутпен (мыс. `1m`) немесе күнмен (мыс. `2d`) беріледі, бірақ сағат (мыс. `1h`) және секунд (мыс. `30s`) та қолдануға болады.';

  @override
  String get deckOptionsLearningStepsRevert => 'Осы баптауды қалпына келтіру?';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Бітіру аралығы кем дегенде соңғы үйрену аралығымен бірдей болуы керек.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Бітіру аралығы';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Оңай аралық';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Осы баптауды қалпына келтіру?';

  @override
  String get deckOptionsBurySiblingsTitle => 'Тығу';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Siblings are other cards from the same note (eg forward/reverse cards, or\nother cloze deletions from the same text).\n\nWhen this option is off, multiple cards from the same note may be seen on the same\nday. When enabled, Anki will automatically *bury* siblings, hiding them until the next\nday. This option allows you to choose which kinds of cards may be buried when you answer\none of their siblings.\n\nWhen using the V3 scheduler, interday learning cards can also be buried. Interday\nlearning cards are cards with a current learning step of one or more days.';

  @override
  String get deckOptionsBurySiblingsRevert => 'Осы баптауды қалпына келтіру?';

  @override
  String get deckOptionsBuryNew => 'Жаңа туыстарын тығу';

  @override
  String get deckOptionsBuryNewDescription =>
      'Түйіндес карталарды келесі күнге дейін тығу.';

  @override
  String get deckOptionsBuryReviews => 'Қайталау тектестерін тығу';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Түйіндес қайталауларды келесі күнге дейін тығу.';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Күнаралық үйрену туыстарын тығу';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Сол жазбаға тиесілі, аралығы 1 күннен асатын басқа `үйрену`\nкарталарының келесі күнге дейін шегерілу/шегерілмеуі.';

  @override
  String get deckOptionsAudioTitle => 'Аудио';

  @override
  String get deckOptionsAudioRevert => 'Осы баптауды қалпына келтіру?';

  @override
  String get deckOptionsDisableAutoplay => 'Аудионы автоматты түрде ойнамау';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Қосылғанда Anki аудионы автоматты түрде ойнамайды.\nАудио сүретін басу немесе Қайталау әрекетін қолдану арқылы қолмен ойнатуға болады.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Жауапты қайта қарағанда сұрақты өткізу';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Қайталау әрекеті қосылып, картаның жауап жағын қарағанда сұрақ\nаудиосын қосу-қоспау.';

  @override
  String get deckOptionsTimerTitle => 'Таймер';

  @override
  String get deckOptionsTimerRevert => 'Осы баптауды қалпына келтіру?';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Жауап беру уақытының шегі (секунд)';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Бір қайталау үшін тіркелетін уақыттың ең жоғарғы шегі (секунд). Егер жауап\nберу уақыты осы шектен асып кетсе (мысалы, экраннан алыстап кеткен\nжағдайда), жазылатын уақыт орнатылған шекпен шектеледі.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Әр сұрақ қысқа болғанда, Anki қайталауларыңызды тиімдірек жоспарлай алады.';

  @override
  String get deckOptionsShowAnswerTimer => 'Жауап таймерін көрсету';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Оқу экранында картаны үйрену жұмсалған уақыт өлшейтін\nсағатты көрсету.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Жауап бергенде бейнебет таймерін тоқтату';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Жауап көрсетіленде экрандағы таймерді тоқтату-тоқтатпау.\nСтатистикаға әсер етпейді.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Оңай аралығы кем дегенде бітіру аралығымен бірдей болуы керек.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'FSRS қосылғанда 1 күн не одан да үлкен қадам қоймаған жөн.';

  @override
  String get deckOptionsLapsesTitle => 'босаулар';

  @override
  String get deckOptionsRelearningSteps => 'Қайта үйрену қадамдары';

  @override
  String get deckOptionsMinimumLapseInterval => 'Ең қысқа аралық';

  @override
  String get deckOptionsLeechThreshold => 'Жабысқақ шегі';

  @override
  String get deckOptionsLeechAction => 'Жабысқақ әрекеті';

  @override
  String get deckOptionsLeechSuspendCard => 'Картаны Кідірту';

  @override
  String get deckOptionsLeechTagOnly => 'Тек Тамға';

  @override
  String get deckOptionsLapseSettingsRevert => 'Осы баптауды қалпына келтіру?';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'FSRS қосылғанда 1 күн не одан да үлкен қадам қоймаған жөн.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Ең кіші босау аралығы кем дегенде соңғы үйрену аралығымен бірдей болуы керек.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Енгізу реті';

  @override
  String get deckOptionsNewCardOrderDue => 'Реттік (алдымен ескі карталар)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Кездейсоқ';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'v3 жоспарлаушысына сай, бұны реттік деп қалдырып, жаңа карта\nжинау ретін түзеткен жөн.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Жеңіл Күндер';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Дүйсенбі';

  @override
  String get deckOptionsEasyDayTuesday => 'Сейсенбі';

  @override
  String get deckOptionsEasyDayWednesday => 'Сәрсенбі';

  @override
  String get deckOptionsEasyDayThursday => 'Бейсенбі';

  @override
  String get deckOptionsEasyDayFriday => 'Жұма';

  @override
  String get deckOptionsEasyDaySaturday => 'Сенбі';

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
  String get deckOptionsEasyDaySunday => 'Жексенбі';

  @override
  String get deckOptionsEasyDayMinimum => 'Минимум';

  @override
  String get deckOptionsEasyDayReduced => 'Ықшамдалған';

  @override
  String get deckOptionsEasyDayNormal => 'Қалыпты';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Кемінде бір күн \'Қалыпты\' болуы керек.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'FSRS баптаулырындағы `Өзгерісте карталарды қайта жоспарлау` қосылмаса, бар қайталаулар жаңартылмайды.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Баптама';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Мына колода';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Барлық Баптаманы Оңтайландыру';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Барлық Баптаманы Оңтайландыру';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'FSRS параметрлерін оңтайландыру';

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
    return '$reviews қайталаулардың $percent%-ы';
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
    return 'Баптаманы оңтайландыру $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews қайталау',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'FSRS параметрлерін оңтайландыру';

  @override
  String get deckOptionsFsrsParameters => 'FSRS параметрлері';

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
      'Ұсынылған FSRS баптаулары жарамсыз. Босы қалдырыңыз не қалыпты баптауларды қолданыңыз.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Оңтайландыру кезінде саулықты тексеру';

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
  String get deckOptionsFsrsParamsOptimal =>
      'Қазір FSRS баптаулары оңтайлы болып көріненді.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Қайталау табылмады. Осы баптаманы оңтайландырғыңыз келетін барлық колодаға (ішкілеріне де) орнатылғанына көз жеткізіп, қайтадан байқап көріңіз.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Саулық Тексерісі:\nFSRS жадыңызға жақсы бейімделе алады.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Жүйелік тексеріс:\nFSRS үшін жадыңызды болжау қиын. Ұсыныстар:\n\n- Үнемі ұмытылатын карталарды тоқтатыңыз немесе қайта тұжырымдаңыз.\n- Жауап түймелерін дәйекті қолданыңыз. \"Қиын\" дегені өтетін баға, сәтсіздік емес екенін ескеріңіз.\n- Түсініп алып, содан кейін ғана жаттаңыз.\n\nОсы кеңестерді ұстансаңыз, алдағы бірнеше айда нәтижелер әдетте жақсарады.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Бағалау';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Болдырмау';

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
      'Қайталау табылмады. Осы баптаманы оңтайландырғыңыз келетін барлық колодаға (ішкілеріне де) орнатылғанына көз жеткізіп, қайтадан байқап көріңіз.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Бұл әрекетті орындау үшін қайталау тарихы жеткіліксіз.';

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
  String get deckQuestionAction => 'Сұрақ әрекеті';

  @override
  String get deckAnswerAction => 'Жауап әрекеті';

  @override
  String get deckSecondsToShowQuestion => 'Сұрақты көрсету уақыты (секунд)';

  @override
  String get deckSecondsToShowAnswer => 'Жауапты көрсету уақыты (секунд)';

  @override
  String get deckWaitForAudio => 'Аудионы күту';

  @override
  String get deckAutoAdvanceShowAnswer => 'Жауапты көрсету';

  @override
  String get deckAutoAdvanceShowReminder => 'Ескерткішті Көрсету';

  @override
  String get deckAutoAdvanceBuryCard => 'Картаны Тығу';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Қайтадан Деу';

  @override
  String get deckAutoAdvanceAnswerGood => 'Жақсы Деу';

  @override
  String get deckAutoAdvanceAnswerHard => 'Қиын Деу';

  @override
  String get deckOptionsDiscardTitle => 'Өзгерістерді тастау?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Discard';

  @override
  String get customStudy => 'Жеке оқу';

  @override
  String get exportDeck => 'Export deck';

  @override
  String get exportDialogTitle => 'Export deck';

  @override
  String get exportFormat => 'Экспорт пішімі';

  @override
  String get exportScope => 'Колодалар';

  @override
  String get allDecks => 'Барлық Колода';

  @override
  String get exportCollection => 'Anki Жинақ Дестесі';

  @override
  String get exportApkg => 'Anki Колода Дестесі';

  @override
  String get exportNotes => 'Кәдімгі Мәтін Жазбалар';

  @override
  String get exportCards => 'Кәдімгі Мәтін Карталар';

  @override
  String get export => 'Экспорттау';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Импорт';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Файлды импорттауда...';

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
  String get includeScheduling => 'Жоспарлау деректерін қамту';

  @override
  String get includeDeckConfigs => 'Колода баптауларын қамту';

  @override
  String get includeMedia => 'Медияны қамту';

  @override
  String get includeLegacy =>
      'Ескі Anki нұсқаларын қолдау (баяу/үлкен файлдар)';

  @override
  String get includeHtml => 'HTML және медиа сілтемелерін қамту';

  @override
  String get includeTags => 'Тамғаларды қамту';

  @override
  String get includeDeckName => 'Колода атауын қамту';

  @override
  String get includeNotetypeName => 'Жазба түрі атауын қамту';

  @override
  String get includeGuid => 'жеке сәйкестендіргішті қамту';

  @override
  String get unbury => 'Ақтару/Тірілту';

  @override
  String get createShortcut => 'Лақап жасау';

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
  String get editDeckDescription => 'Сипаттаманы өзгерту';

  @override
  String get deckDescriptionLabel => 'Description';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Deck description saved';

  @override
  String get deckDescriptionDiscardTitle => 'Өзгерістерді тастау?';

  @override
  String get deckDescriptionDiscardMessage => 'Өзгерістерді тастау?';

  @override
  String get deckDescriptionDiscard => 'Discard';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Колоданы Жою';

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
  String get browserAllDecks => 'Бүкіл Жинақ';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Колодалар';

  @override
  String get browserFilterNoteTypes => 'Жазба Түрлері';

  @override
  String get browserFilterTags => 'Tags';

  @override
  String get browserFilterFlags => 'Flags';

  @override
  String get browserFilterCardStates => 'Карта күйі';

  @override
  String get browserFilterFlagNone => 'Жалау жоқ';

  @override
  String get browserFilterFlagRed => 'Қызыл';

  @override
  String get browserFilterFlagOrange => 'Жалқын';

  @override
  String get browserFilterFlagGreen => 'Жасыл';

  @override
  String get browserFilterFlagBlue => 'Көк';

  @override
  String get browserFilterFlagPink => 'Қызғылт';

  @override
  String get browserFilterFlagTurquoise => 'Перуза';

  @override
  String get browserFilterFlagPurple => 'Күлгін';

  @override
  String get browserFilterCardStateNew => 'New';

  @override
  String get browserFilterCardStateLearning => 'Үйренуде';

  @override
  String get browserFilterCardStateReview => 'Қайталау';

  @override
  String get browserFilterCardStateBuried => 'Тығылған';

  @override
  String get browserFilterCardStateSuspended => 'Кідіртілген';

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
  String get browserColumnSortField => 'Сұрыптау Өрісі';

  @override
  String get browserColumnDeck => 'Колода';

  @override
  String get browserColumnTags => 'Tags';

  @override
  String get browserColumnCards => 'Cards';

  @override
  String get browserColumnCardType => 'Карта Түрі';

  @override
  String get browserColumnNoteType => 'Жазба Түрі';

  @override
  String get browserColumnDue => 'Due';

  @override
  String get browserColumnEase => 'Жеңілдік';

  @override
  String get browserColumnAverageEase => 'Орташа жеңілдік';

  @override
  String get browserColumnCardModified => 'Карта Өзгертілді';

  @override
  String get browserColumnCreated => 'Жасалған';

  @override
  String get browserColumnNoteModified => 'Жазба Өзгертілді';

  @override
  String get browserColumnInterval => 'Аралық';

  @override
  String get browserColumnAverageInterval => 'Орташа аралық';

  @override
  String get browserColumnLapses => 'Босаулар';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'Қиындық';

  @override
  String get browserColumnFsrsRetrievability => 'Еске түсірілімі';

  @override
  String get browserColumnFsrsStability => 'Тұрақтылық';

  @override
  String get browserColumnOriginalPosition => 'Орын';

  @override
  String get browserDueFiltered => '(сүзілген)';

  @override
  String get browserNew => 'New';

  @override
  String browserDueNew(int count) {
    return '#$count жаңа';
  }

  @override
  String get browserLearning => '(оқылуда)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount second';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count сек',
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
      other: '$count минут',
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
      other: '$count сағат',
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
      other: '$count күн',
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
      other: '$count ай',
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
      other: '$count жыл',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Карта мен жазбаларды көрсету';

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
  String get reviewerTitle => 'Оқу';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Сұраққа кеткен уақыт';

  @override
  String get reviewerAnswerReminder => 'Жауапқа кеткен уақыт';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Жауапты көрсету';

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
  String get reviewerAgain => 'Қайта';

  @override
  String get reviewerHard => 'Қиын';

  @override
  String get reviewerGood => 'Жақсы';

  @override
  String get reviewerEasy => 'Оңай';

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
  String get reviewerTimeboxFinish => 'Аяқтау';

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
  String get browserPreviewMark => 'Белгілеу/Белгісіздеу';

  @override
  String get browserPreviewFlag => 'Жалау';

  @override
  String get browserPreviewEdit => 'Edit note';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Жалау жоқ';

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
  String get browserPreviewShowAnswer => 'Жауапты көрсету';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current of $total';
  }

  @override
  String get browserPreview => 'Preview';

  @override
  String get browserEdit => 'Өңдеу';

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
    return '$action болдырылмады';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return '$action болдырмау';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '$action қайтару';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action болдырылмады';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '$action қайтару';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Болдырмау';

  @override
  String get browserRedoBulkAction => 'Қайта істеу';

  @override
  String get browserSuspend => 'Кідірту';

  @override
  String get browserBury => 'Тығу';

  @override
  String get browserDelete => 'Delete';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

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
  String get noteEditorTitle => 'Edit note';

  @override
  String get noteEditorAddTitle => 'Жазба қосу';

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
  String get noteEditorNoteType => 'Жазба Түрі';

  @override
  String get noteEditorChooseDeck => 'Колоданы Бөлшектеу';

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
  String get noteEditorFirstFieldEmpty => 'Бұл өріс бос.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Қосу мүмкін емес. Не бүркемеуді қоспағансыз, не бірінші өріс бос.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Cloze deletions will only work on a Cloze note type';

  @override
  String get noteEditorFieldNotCloze =>
      'Саңылау қою тек \"cloze:\" сүзгісі бар өрістерде мүмкін. Ол әдетте бірінші өріс.';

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
  String get undoDeckDeletion => 'Болдырмау';

  @override
  String get redoDeckDeletion => 'Қайта істеу';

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
  String get undoDeckUnbury => 'Болдырмау';

  @override
  String get redoDeckUnbury => 'Қайта істеу';

  @override
  String get customStudyCardStateOrTag => 'Карта күйі не таңбасы бойынша оқу';

  @override
  String get customStudyNewCardsOnly => 'Тек жаңа карта';

  @override
  String get customStudyDueCardsOnly => 'Тек мерізімі жеткен карталар';

  @override
  String get customStudyReviewCardsRandom => 'Барлық шошу кездейсоқ ретте';

  @override
  String get customStudyAllCardsRandom =>
      'Барлық карта кездейсоқ ретте (қайта жоспарламау)';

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
  String get reviewAhead => 'Мерізімнен тыс қайталау';

  @override
  String get reviewAheadDays => 'Мерізімнен тыс қайталау. Мерізім:';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Ұмытылған карталарды қайталау';

  @override
  String get forgottenCardsDays => 'Ұмытылған карталарды қайталау. Соңғы:';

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
  String get previewNewCards => 'Жаңа карталарды көру';

  @override
  String get previewNewCardsDays => 'Жаңа карталарды көру. Соңғы';

  @override
  String get increaseTodaysNewLimit => 'Бүгінгі шектеуді ұлғайту';

  @override
  String get increaseTodaysReviewLimit =>
      'Бүгінгі карта қайталау шектеуін ұлғайту';

  @override
  String availableNewCards(String countString) {
    return 'Қолжетімді жаңа карталар: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Қолжетімді қайталаулар: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '(туынды колодаларында $count)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards => 'Шартыңызға сай карта табылмады.';

  @override
  String get day => 'day';

  @override
  String get days => 'days';

  @override
  String get fsrsSimulatorTitle => 'FSRS Симуляторы (Эксперименттік)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'Қалаулы Меңгерім FSRS Симуляторы (эксперименттік)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Есептелетін күндер саны';

  @override
  String get fsrsSimulatorExtraCards => 'Есептелетін қосымша жаңа карталар';

  @override
  String get fsrsSimulatorDesiredRetention => 'Күткен меңгерім';

  @override
  String get fsrsSimulatorAdvanced => 'Қосымша Баптаулар';

  @override
  String get fsrsSimulatorMaxInterval => 'Ең үлкен аралық';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Қайталау шектеуі жаңа карталарға әсер етпейді';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Жабысқақтарды кідірту';

  @override
  String get fsrsSimulatorLeechThreshold => 'Жабысқақ шегі';

  @override
  String get fsrsSimulatorSmooth => 'Тегіс график';

  @override
  String get fsrsSimulatorEasyDays => 'Жеңіл Күндер';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Симуляциялау';

  @override
  String get fsrsSimulatorClearLast => 'Соңғы Симуляцияны Тазалау';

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
  String get fsrsSimulatorTime => 'Review Time/Day';

  @override
  String get fsrsSimulatorMemorized => 'Жатталған';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Нақты Есте Сақтау';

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
  String get fsrsSimulatorReviewOrder => 'Қайталауларды сұрыптау реті';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Compute minimum recommended retention';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Compute minimum recommended retention';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Итерация: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Minimum recommended retention: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Қалаулы меңгеріміңіз тиімді мөлшерден кем. Оны көтерген жөн.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Unable to determine a minimum recommended retention.';

  @override
  String get fsrsReviewOrderDay => 'Мерзімі, сосын кездейсоқ';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Мерізімі, сосын колода';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Колода, сосын мерізімі';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Аралықтардың өсуі';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Аралыұтардың кемуі';

  @override
  String get fsrsReviewOrderEaseAscending => 'Жеңілдіктің өсуі';

  @override
  String get fsrsReviewOrderEaseDescending => 'Жеңілдіктің кемуі';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => 'Түсірілімнің өсуі';

  @override
  String get fsrsReviewOrderRetrievabilityDescending => 'Түсірілімнің кемуі';

  @override
  String get fsrsReviewOrderRandom => 'Кездейсоқ';

  @override
  String get deckOptionsDisplayOrderTitle => 'Көрсету Реті';

  @override
  String get deckOptionsNewGatherPriority => 'Карталардың жиналған реті';

  @override
  String get deckOptionsGatherDeck => 'Колода';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Колода, сосын кездейсоқ жазбалар';

  @override
  String get deckOptionsGatherLowestPosition => 'Өсу реті';

  @override
  String get deckOptionsGatherHighestPosition => 'Кему реті';

  @override
  String get deckOptionsGatherRandomNotes => 'Кездейсоқ жазбалар';

  @override
  String get deckOptionsGatherRandomCards => 'Кездейсоқ карталар';

  @override
  String get deckOptionsNewCardSortOrder => 'Жаңа карта жинау реті';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Карта түрі, сосын жинау реті';

  @override
  String get deckOptionsSortGather => 'Жинау реті';

  @override
  String get deckOptionsSortTemplateThenRandom => 'Карта түрі, сосын кездейсоқ';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Кездейсоқ жазба, сосынн карта түрі';

  @override
  String get deckOptionsSortRandom => 'Кездейсоқ';

  @override
  String get deckOptionsNewReviewMix => 'Жаңа/қайталау реті';

  @override
  String get deckOptionsInterdayLearningMix => 'Күнаралық үйрену/қайталау реті';

  @override
  String get deckOptionsMixWithReviews => 'Қайталаулармен араластыру';

  @override
  String get deckOptionsMixAfterReviews => 'Қайталаулардан кейін көрсету';

  @override
  String get deckOptionsMixBeforeReviews => 'Қайталауларға дейін көрсету';

  @override
  String get deckOptionsReviewOrder => 'Қайталауларды сұрыптау реті';

  @override
  String get deckOptionsReviewDueDateThenRandom => 'Мерзімі, сосын кездейсоқ';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Мерізімі, сосын колода';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Колода, сосын мерізімі';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Аралықтардың өсуі';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Аралыұтардың кемуі';

  @override
  String get deckOptionsReviewEaseAscending => 'Жеңілдіктің өсуі';

  @override
  String get deckOptionsReviewEaseDescending => 'Жеңілдіктің кемуі';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Алдымен оңай карталар';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Алдымен қиын карталар';

  @override
  String get deckOptionsReviewRetrievabilityAscending => 'Түсірілімнің өсуі';

  @override
  String get deckOptionsReviewRetrievabilityDescending => 'Түсірілімнің кемуі';

  @override
  String get deckOptionsReviewRelativeOverdueness =>
      'Салыстырмалы мерзімі өткендік';

  @override
  String get deckOptionsReviewRandom => 'Кездейсоқ';

  @override
  String get deckOptionsReviewAdded => 'Қосу реті';

  @override
  String get deckOptionsReviewReverseAdded => 'Соңғы қосылғын бірінші';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Advanced';

  @override
  String get deckOptionsAdvancedRevert => 'Осы баптауды қалпына келтіру?';

  @override
  String get deckOptionsCustomScheduling => 'Өзгертпелі жоспарлау';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Бүкіл жинаққа әсер етеді. Жауапкершілік өзіңізде!';

  @override
  String get deckOptionsMaximumInterval => 'Ең үлкен аралық';

  @override
  String get deckOptionsHistoricalRetention => 'Тарихи меңгерім';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Қайталау тарихының бір бөлігі жоқ болған жағдайда, FSRS олқылықтарды толықтыруға мәжбүр\nболады. Әдетте, ол бұрынғы қайталауларда материалдың 90% меңгерілген деп есептейді.\nЕгер бұрынғы меңгерім деңгейіңіз 90%-дан айтарлықтай жоғары немесе төмен болса, осы баптауды реттеу FSRS-ке жетіспейтін қайталауларды дәлірек шамалауға мүмкіндік береді.\n\nҚайталау тарихыңыздың толық болмауының екі себебі болуы мүмкін:\n1. \'Осыдан бұрын қайталанған карталарды елемеу:\' баптауын қолдандыңыз .\n2. Орын босату мақсатында қайталау журналдарын бұрын өшіргеніңіз немесе материалды басқа SRS\nбағдарламасынан импорттадыңыз.\n\nЕкіншісі өте сирек кездеседі, сондықтан алғашқы опцияны қолданбасаңыз, бұл баптауды\nөзгерту әдетте қажет емес.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Қайталау картсы күте алатын шекті күн саны. Қайталау шектеуге жеткенде\n`Қиын`, `Жақсы`, `Оңай` түгел бірдей аралық береді.\nБұл аралық неғұрлым қысқа, жүктемеңіз соғұрлым жоғары.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      '6 айдан қысқа шекті аралық қоймаған жөн.';

  @override
  String get deckOptionsStartingEase => 'Бастау оңайлығы';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Жаңа карталардың жеңілдік көбейткіші. Әдетте `Жақсы` түймесі жаңадан оқылған картаға бұрынғы шегерілімнен 2.5 есе үлкен шегерілім береді.';

  @override
  String get deckOptionsEasyBonus => 'Оңай бонус';

  @override
  String get deckOptionsEasyBonusDescription =>
      '`Оңай` дегенде қайталау картасының аралығына қолданылатын қосымша\nкөбейткіш.';

  @override
  String get deckOptionsIntervalModifier => 'Аралық өзгерткіші';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Бұл көбейткіш барлық қайталауларға қолданылады, ал шағын түзетулер\nарқылы Anki-дің жоспарлауын сақтырақ немесе белсендірек етуге болады.\nОсы баптауды өзгертпес бұрын нұсқаулықты көріңіз.';

  @override
  String get deckOptionsHardInterval => 'Қиын аралық';

  @override
  String get deckOptionsHardIntervalDescription =>
      '`Қиын` дегенде қайталау аралығына қолданылатын көбейткіш.';

  @override
  String get deckOptionsNewInterval => 'Жаңа аралық';

  @override
  String get deckOptionsNewIntervalDescription =>
      '`Қайтадан` дегенде қайталау аралығына қолданылатын көбейткіш.';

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
  String get cardInfoCardSection => 'Карта';

  @override
  String get cardInfoCardId => 'Карта ID';

  @override
  String get cardInfoNoteId => 'Жазба ID';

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
  String get cardInfoInterval => 'Аралық';

  @override
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => 'Босаулар';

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
  String get cardInfoAdded => 'Қосылған';

  @override
  String get cardInfoFirstReview => 'Бірінші Қайталау';

  @override
  String get cardInfoLatestReview => 'Кейінгі Қайталау';

  @override
  String get cardInfoDueDate => 'Мерізімі';

  @override
  String get cardInfoStatsInterval => 'Аралық';

  @override
  String get cardInfoEase => 'Жеңілдік';

  @override
  String get cardInfoStatsReviews => 'Қайталаулар';

  @override
  String get cardInfoStatsLapses => 'Босаулар';

  @override
  String get cardInfoAverageTime => 'Орташа жауап уақыты';

  @override
  String get cardInfoTotalTime => 'Жиынтық Уақыт';

  @override
  String get cardInfoStatsType => 'Карта Түрі';

  @override
  String get cardInfoNotetype => 'Жазба Түрі';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Баға';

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
  String get mediaCheck => 'Медиа Тексеру';

  @override
  String get mediaCheckLoading => 'Checking media…';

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
  String get mediaCheckDeleteUnused => 'Қолданылмағанды Жою';

  @override
  String get mediaCheckConfirmTrash => 'Қолданылмаған медианы жою?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Жойылғанды Қайтару';

  @override
  String get mediaCheckEmptyTrash => 'Себетті Босату';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Тамға Жоқ';

  @override
  String get mediaCheckMissingTag => 'жоқ-медиа';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Медиа Тексеру';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Бүгін';

  @override
  String get statisticsYesterday => 'Кеше';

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
  String get statisticsDifficultyGraph => 'Қиындық';

  @override
  String get statisticsRetrievabilityGraph => 'Еске түсірілімі';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Тұрақтылық';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Аралық';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Күнделікті жүктеме';

  @override
  String get statisticsGraphBacklog => 'Қорлану';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Кеше';

  @override
  String get statisticsPeriodWeek => 'Өткен апта';

  @override
  String get statisticsPeriodMonth => 'Өткен ай';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Өткен жыл';

  @override
  String get statisticsPeriodAllTime => 'Бүкіл уақыт';

  @override
  String get statisticsTypeLearning => 'Үйренуде';

  @override
  String get statisticsTypeRelearning => 'Қайта үйрену';

  @override
  String get statisticsTypeYoung => 'Жас';

  @override
  String get statisticsTypeMature => 'Жетілген';

  @override
  String get statisticsTypeFiltered => 'Сүзілген';

  @override
  String get statisticsHoursTotal => 'Жалпы';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Өту';

  @override
  String get statisticsRetentionFailed => 'Қате';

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
  String get statisticsSavePdf => 'PDF сақтау';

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
  String get statisticsPrintAverage => 'Орташа';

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
  String get statisticsPrintYes => 'Растау';

  @override
  String get statisticsPrintNo => 'No';

  @override
  String get emptyCardsTitle => 'Бос карталар';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Бос карта жоқ.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Бос Карталарды Жою';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Жоюда...';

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
