// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kirghiz Kyrgyz (`ky`).
class AppLocalizationsKy extends AppLocalizations {
  AppLocalizationsKy([String locale = 'ky']) : super(locale);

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
  String get collectionDefaultDeck => 'Демейки';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Basic (and reversed card)';

  @override
  String get collectionBasicOptionalReversed =>
      'Basic (optional reversed card)';

  @override
  String get collectionCloze => 'Cloze';

  @override
  String get collectionFront => 'Front';

  @override
  String get collectionBack => 'Back';

  @override
  String get collectionAddReverse => 'Add Reverse';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Back Extra';

  @override
  String get collectionComments => 'Comments';

  @override
  String get collectionCardOne => 'Card 1';

  @override
  String get collectionCardTwo => 'Card 2';

  @override
  String get collectionImageOcclusion => 'Image Occlusion';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Image';

  @override
  String get collectionHeader => 'Header';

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
  String get preferencesTitle => 'Preferences';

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
  String get profiles => 'Profiles';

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
  String get add => 'Кошуу';

  @override
  String get deckPickerAdd => 'Кошуу';

  @override
  String get save => 'Save';

  @override
  String get cardTemplateEditorTitle => 'Card types';

  @override
  String get cardTemplate => 'Калып';

  @override
  String get cardTemplateFrontTab => 'Question';

  @override
  String get cardTemplateBackTab => 'Answer';

  @override
  String get cardTemplateStylingTab => 'Стилдөө';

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
  String get cardTemplateQuestion => 'Алдыңкы калып';

  @override
  String get cardTemplateAnswer => 'Арткы калып';

  @override
  String get cardTemplateCss => 'Стилдөө';

  @override
  String get cardTemplateSaved => 'Өзгөртүүлөр сакталды.';

  @override
  String get cardTemplateDiscardTitle => 'Өзгөртүүлөрдөн баш тартасызбы?v';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Баш тартуу';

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
  String get deckPickerTitle => 'Топтомдор';

  @override
  String get deckPickerSyncAccount => 'Sync account';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Топтомдор';

  @override
  String get searchDecks => 'Search decks';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Жабуу';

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
  String get checkDatabase => 'Маалыматтар базасын текшерүү';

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
  String get databaseCheckProgressTitle => 'Маалыматтар базасын текшерүү';

  @override
  String get databaseCheckStageIntegrity => 'Коллекция текшерилүүдө...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Карталар текшерилүүдө...';

  @override
  String get databaseCheckStageNotes => 'Эскертмелер текшерилүүдө...';

  @override
  String get databaseCheckStageHistory => 'Тарых текшерилүүдө...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'Маалыматтар базасы кайра түзүлүп, оптималдаштырылды.';

  @override
  String get databaseCheckCorrupt =>
      'Коллекция файлы бузулган. Сураныч, автоматтык камдык көчүрмөдөн калыбына келтириңиз.';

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
      other: '$count жараксыз карта касиеттери оңдолду.',
      one: '$count жараксыз карта касиети оңдолду.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count карталарга акыркы кайталоо убактысы кошулду.',
      one: '$count картага акыркы кайталоо убактысы кошулду.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Эскертмеси жок $count карталар өчүрүлдү.',
      one: 'Эскертмеси жок $count карта өчүрүлдү.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count жок топтомдор оңдолду.',
      one: '$count жок топтом оңдолду.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Талааларынын саны туура эмес $count эскертмелер оңдолду.',
      one: 'Талааларынын саны туура эмес $count эскертме оңдолду.',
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
      other: 'Кайталанган калыбы бар $count карталар өчүрүлдү.',
      one: 'Кайталанган калыбы бар $count карта өчүрүлдү.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Калыбы жок $count карталар өчүрүлдү.',
      one: 'Калыбы жок $count карта өчүрүлдү.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count жараксыз касиеттери бар кайталоо жазуулары оңдолду.',
      one: '$count жараксыз касиеттери бар кайталоо жазуу оңдолду.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Жараксыз utf8 символдору бар $count эскертмелер оңдолду.',
      one: 'Жараксыз utf8 символдору бар $count эскертме оңдолду.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Убакыт белгиси келечекте болгон $count объекттер оңдолду.',
      one: 'Убакыт белгиси келечекте болгон $count объект оңдолду.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statistics';

  @override
  String get statisticsDecks => 'Топтомдор';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Сураныч, \"Базаны текшерүү\" аракетин колдонуп, кайра аракет кылыңыз.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Окуу';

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
  String get learningCards => 'Learning';

  @override
  String get reviewCards => 'Due';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Add shared deck';

  @override
  String get createDeck => 'Топтом түзүү';

  @override
  String get createFilteredDeck => 'Create filtered deck';

  @override
  String get create => 'Create';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Жаңы аталышы:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'Эң эскилер биринчи';

  @override
  String get filteredDeckOrderRandom => 'Кокус / Туш келди';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Өсүүчү аралыктар';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Кемүүчү аралыктар';

  @override
  String get filteredDeckOrderLapses => 'Эң көп жаңылыштыктар';

  @override
  String get filteredDeckOrderAdded => 'Кошулган тартипте';

  @override
  String get filteredDeckOrderDue => 'Due';

  @override
  String get filteredDeckOrderReverseAdded => 'Акыркы кошулгандар биринчи';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Эстеп чыгуу жеңилдигине жараша өсүү тартибинде';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Эстеп чыгуу жеңилдигине жараша төмөндөө тартибинде';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Кечигүү деңгээли боюнча';

  @override
  String get filter => 'Фильтр';

  @override
  String get search => 'Издөө';

  @override
  String get limitTo => 'Чектөө';

  @override
  String get cardsSelectedBy => 'карталарды тандоо';

  @override
  String get orderAdded => 'Кошулган тартипте';

  @override
  String get orderDue => 'Мөөнөтү боюнча';

  @override
  String get orderRandom => 'Кокус / Туш келди';

  @override
  String get enableSecondFilter => 'Экинчи фильтрди иштетүү';

  @override
  String get secondSearch => 'Фильтр 2';

  @override
  String get secondLimit => 'Чектөө';

  @override
  String get options => 'Options';

  @override
  String get rescheduleCards =>
      'Карталарды бул топтомдогу жоопторума жараша кайра пландаштыруу';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'Бул топтомду бош болсо да түзүү/жаңыртуу';

  @override
  String get build => 'Куруу';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Эскертме кошуу';

  @override
  String get browseCards => 'Browse cards';

  @override
  String get rebuildFilteredDeck => 'Кайра түзүү';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Топтомдун атын өзгөртүү';

  @override
  String get createSubdeck => 'Create subdeck';

  @override
  String get deckOptions => 'Топтомдун жөндөөлөрү';

  @override
  String get deckOptionsNewLimit => 'New cards per day';

  @override
  String get deckOptionsReviewLimit => 'Review cards per day';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'New cards for this deck';

  @override
  String get deckOptionsReviewDeckLimit => 'Review cards for this deck';

  @override
  String get deckOptionsNewTodayLimit => 'New cards today';

  @override
  String get deckOptionsReviewTodayLimit => 'Review cards today';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Жаңы карталар кайталоо лимитин эске албайт';

  @override
  String get deckOptionsApplyAllParentLimits => 'Лимиттер жогорудан башталат';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Каалаган эске сактоо';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Мурун кайталанган карталарды эске албоо';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Эгер коюлса, берилген датага чейин кайталанган карталар FSRS параметрлерин оптималдаштырууда эске алынбайт.\nБул башка бирөөнүн пландаштыруу маалыматтарын импорттогон болсоңуз же жооп баскычтарын колдонуу ыкмаңызды өзгөрткөн болсоңуз, пайдалуу болушу мүмкүн.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Өзгөртүүдө карталарды кайра пландаштыруу';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Сиз каалаган эске сактоо деңгээлине жараша, бул көп сандагы карталардын мөөнөтү келип калышына алып келиши мүмкүн, андыктан SM-2ден биринчи жолу өтүп жатканда сунушталбайт.\n\nБул жөндөөнү этияттык менен колдонуңуз, анткени ал ар бир картаңызга кайталоо жазуусун кошуп, коллекцияңыздын өлчөмүн көбөйтөт.';

  @override
  String get deckOptionsLearningStepsTitle => 'Үйрөнүү кадамдары';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Бир же бир нече кечиктирүү, боштуктар менен бөлүнгөн.\nБиринчи кечиктирүү жаңы картада \'Кайра\' баскычын басканда колдонулат жана ал баштапкы абалда 1 мүнөт.\n\'Жакшы\' баскычы кийинки кадамга өткөрөт, ал баштапкы абалда 10 мүнөт. Бардык кадамдар өтүлгөндөн кийин, карта кайталоо картасы болуп, башка күнү пайда болот. Кечиктирүүлөр адатта мүнөт (мис., \'1м\') же күн (мис., \'2к\') менен көрсөтүлөт, бирок саат (мис., \'1с\') жана секунд (мис., \'30с\') да колдоого алынат.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Бул жөндөөнү баштапкы маанисине кайтарасызбы?';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      '\"Аяктаган\" интервал жок дегенде акыркы үйрөнүү кадамыңыздай узун болушу керек.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Graduating interval (Good)';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Graduating interval (Easy)';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Бул жөндөөнү баштапкы маанисине кайтарасызбы?';

  @override
  String get deckOptionsBurySiblingsTitle => 'Көрсөтпөй туруу';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Туугаш карталар — бул бир эле маалыматка байланышкан башка карта формалары.\nМисалы, алды → арты болуп алмашкан карталар же бир эле тексттен чыгарылган башка жашыруулар (cloze) сыяктуу.\n\nЭгер бул жөндөө өчүрүлгөн болсо, бир эле маалыматка тиешелүү бир нече картаны ошол эле күнү көрүп калуу мүмкүн.\nАл эми күйгүзүлгөн болсо, Anki туугаш карталарды автоматтык түрдө кийинки күнгө чейин жашырып турат.\nТөмөндө сен кайсы учурда туугаш карталарды жашырууну кааларыңды тандай аласың — башкача айтканда, кайсы картага жооп бергенден кийин анын туугандарын жашыруу керектигин өзүң белгилейсиң.\n\nЭгер V3 пландагычы колдонулса, бир күндөн ашык убакытка созулган үйрөнүү карталары да жашырылышы мүмкүн.\nКөп күндүк үйрөнүү карталары — бул учурдагы үйрөнүү этабы бир күн же андан көпкө белгиленген карталар.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Бул жөндөөнү баштапкы маанисине кайтарасызбы?';

  @override
  String get deckOptionsBuryNew => 'Жаңы карталардын жуптарын эртеңкиге жылдыр';

  @override
  String get deckOptionsBuryNewDescription =>
      'Hide related new cards until the next day after studying a card.';

  @override
  String get deckOptionsBuryReviews =>
      'Кайталоодогу карталардын жуптарын эртеңкиге жылдыр';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Hide related review cards until the next day after studying a card.';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Бир нече күнгө созулган үйрөнүү карталарынын жуптарын эртеңкиге жылдыр';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Бир эле эскертменин интервалы 1 күндөн ашык болгон башка \'үйрөнүү\' карталары кийинки күнгө чейин кечиктирилеби.';

  @override
  String get deckOptionsAudioTitle => 'Аудио';

  @override
  String get deckOptionsAudioRevert =>
      'Бул жөндөөнү баштапкы маанисине кайтарасызбы?';

  @override
  String get deckOptionsDisableAutoplay => 'Аудиону автоматтык түрдө ойнотпоо';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Иштетилгенде, Anki аудиону автоматтык түрдө ойнотпойт. Аны аудио сүрөтчөсүн басуу аркылуу же \"Кайра ойнотуу\" аракетин колдонуу менен кол менен ойнотсо болот.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Жоопту кайра ойнотуп жатканда суроону өткөрүп жиберүү';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      '\"Кайра ойнотуу\" аракети картанын жооп жагын карап жатканда колдонулганда, суроонун аудиосу кошулушу керекпи.';

  @override
  String get deckOptionsTimerTitle => 'Таймерлер';

  @override
  String get deckOptionsTimerRevert =>
      'Бул жөндөөнү баштапкы маанисине кайтарасызбы?';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'Жооп үчүн максималдуу секунд';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Бир кайталоону жазуу үчүн максималдуу секунд саны. Эгер жооп бул убакыттан ашып кетсе (мисалы, экрандан алыстап кеткендиктен), алынган убакыт сиз койгон чек катары жазылат.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Ар бир суроону кыска кармасаңыз, Anki кайталоолоруңузду натыйжалуураак пландаштыра алат.';

  @override
  String get deckOptionsShowAnswerTimer => 'Show on-screen timer';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      '\"Окуу\" экранында, ар бир картаны окууга кетирген убактыңызды эсептеген таймерди көрсөтүү.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Жооп бергенде экрандагы таймерди токтотуу';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Жооп ачылганда экрандагы таймерди токтотуу керекпи. Бул статистикага таасир этпейт.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      '\"Оңой\" интервал жок дегенде \"аяктаган\" интервалдай узун болушу керек.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'FSRS иштетилгенде, 1 күн же андан көп кадамдар сунушталбайт.';

  @override
  String get deckOptionsLapsesTitle => 'Lapses';

  @override
  String get deckOptionsRelearningSteps => 'Кайра үйрөнүү кадамдары';

  @override
  String get deckOptionsMinimumLapseInterval => 'Minimum interval';

  @override
  String get deckOptionsLeechThreshold => 'Leech threshold';

  @override
  String get deckOptionsLeechAction => 'Leech action';

  @override
  String get deckOptionsLeechSuspendCard => 'Картаны токтотуу';

  @override
  String get deckOptionsLeechTagOnly => 'Tag Only';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Бул жөндөөнү баштапкы маанисине кайтарасызбы?';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'FSRS иштетилгенде, 1 күн же андан көп кадамдар сунушталбайт.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Минималдуу \"унутуу\" интервалы жок дегенде акыркы кайра үйрөнүү кадамыңыздай узун болушу керек.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Киргизүү ирети';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Ирети менен (эң эски карталар биринчи)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Туш келди';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'v3 пландоочу менен, муну ирети менен калтырып, анын ордуна жаңы карталарды чогултуу тартибин тууралаган жакшы.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Оңой күндөр';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Дш';

  @override
  String get deckOptionsEasyDayTuesday => 'Шш';

  @override
  String get deckOptionsEasyDayWednesday => 'Шр';

  @override
  String get deckOptionsEasyDayThursday => 'Бш';

  @override
  String get deckOptionsEasyDayFriday => 'Жм';

  @override
  String get deckOptionsEasyDaySaturday => 'Иш';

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
  String get deckOptionsEasyDaySunday => 'Жш';

  @override
  String get deckOptionsEasyDayMinimum => 'Минималдуу';

  @override
  String get deckOptionsEasyDayReduced => 'Азайтылган';

  @override
  String get deckOptionsEasyDayNormal => 'Кадимки';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Жок дегенде бир күн \'Кадимки\' деп коюлушу керек.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'FSRS жөндөөлөрүндө \'Өзгөртүүдө карталарды кайра пландаштыруу\' иштетилбесе, учурдагы кайталоолор кайра пландаштырылбайт.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Алдын ала коюлган';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Бул топтом';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll =>
      'Бардык алдын ала жөндөөлөрдү оптималдаштыруу';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Бардык алдын ала жөндөөлөрдү оптималдаштыруу';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'FSRS параметрлерин оптималдаштыруу';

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
      other: '$reviews кайталоолорунун $percent%',
      one: '$reviews кайталоонун $percent%',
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
    return 'Алдын ала жөндөө оптималдаштырылууда $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews reviews',
      one: '$reviews review',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent =>
      'FSRS параметрлерин оптималдаштыруу';

  @override
  String get deckOptionsFsrsParameters => 'FSRS параметрлери';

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
      'Берилген FSRS параметрлери жараксыз. Баштапкы параметрлерди колдонуу үчүн аларды бош калтырыңыз.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck => 'Оптималдаштырууда абалын текшерүү';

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
      'FSRS параметрлери учурда оптималдуу көрүнөт.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Кайталоолор табылган жок. Бул алдын ала жөндөө сиз оптималдаштыргыңыз келген бардык топтомдорго (ички топтомдорду кошкондо) дайындалганын текшерип, кайра аракет кылыңыз.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Абалын текшерүү:\nFSRS сиздин эс тутумуңузга жакшы ыңгайлаша алат.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Абалын текшерүү:\nСиздин эс тутумуңузду FSRS үчүн болжолдоо кыйын. Сунуштар:\n- Дайыма унутуп жаткан карталарды токтотуңуз же кайра түзүңүз.\n- Жооп баскычтарын ырааттуу колдонуңуз. \"Оор\" бул өтүү баасы, өтпөө баасы эмес экенин эске алыңыз.\n- Жаттоодон мурун түшүнүңүз.\n\nЭгер ушул сунуштарды аткарсаңыз, аткаруу адатта кийинки бир нече айдын ичинде жакшырат.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Баалоо';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Жокко чыгаруу';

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
      'Кайталоолор табылган жок. Бул алдын ала жөндөө сиз оптималдаштыргыңыз келген бардык топтомдорго (ички топтомдорду кошкондо) дайындалганын текшерип, кайра аракет кылыңыз.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Бул операцияны аткаруу үчүн кайталоо тарыхы жетишсиз.';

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
  String get deckQuestionAction => 'Суроо аракети';

  @override
  String get deckAnswerAction => 'Жооп аракети';

  @override
  String get deckSecondsToShowQuestion => 'Суроону көрсөтүү үчүн секунд';

  @override
  String get deckSecondsToShowAnswer => 'Жоопту көрсөтүү үчүн секунд';

  @override
  String get deckWaitForAudio => 'Аудиону күтүү';

  @override
  String get deckAutoAdvanceShowAnswer => 'Show answer';

  @override
  String get deckAutoAdvanceShowReminder => 'Эстеткичти көрсөтүү';

  @override
  String get deckAutoAdvanceBuryCard => 'Bury card';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Кайра деп жооп берүү';

  @override
  String get deckAutoAdvanceAnswerGood => 'Жакшы деп жооп берүү';

  @override
  String get deckAutoAdvanceAnswerHard => 'Оор деп жооп берүү';

  @override
  String get deckOptionsDiscardTitle => 'Өзгөртүүлөрдөн баш тартасызбы?v';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Discard';

  @override
  String get customStudy => 'Жекече окуу';

  @override
  String get exportDeck => 'Export deck';

  @override
  String get exportDialogTitle => 'Export deck';

  @override
  String get exportFormat => 'Экспорт форматы';

  @override
  String get exportScope => 'Топтомдор';

  @override
  String get allDecks => 'Бардык топтомдор';

  @override
  String get exportCollection => 'Anki Коллекция Пакети';

  @override
  String get exportApkg => 'Anki Топтом Пакети';

  @override
  String get exportNotes => 'Эскертмелер жөнөкөй текстте';

  @override
  String get exportCards => 'Карталар жөнөкөй текстте';

  @override
  String get export => 'Экспорт';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Импорт';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Importing file…';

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
  String get includeScheduling => 'Пландоо маалыматын кошуу';

  @override
  String get includeDeckConfigs => 'Топтомдун алдын ала жөндөөлөрүн кошуу';

  @override
  String get includeMedia => 'Медианы кошуу';

  @override
  String get includeLegacy =>
      'Эски Anki версияларын колдоо (жайыраак/чоңураак файлдар)';

  @override
  String get includeHtml => 'HTML жана медиа шилтемелерин кошуу';

  @override
  String get includeTags => 'Тегдерди кошуу';

  @override
  String get includeDeckName => 'Топтомдун атын кошуу';

  @override
  String get includeNotetypeName => 'Эскертме түрүнүн атын кошуу';

  @override
  String get includeGuid => 'Уникалдуу идентификаторду кошуу';

  @override
  String get unbury => 'Кайтаруу/Калыбына келтирүү';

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
  String get deckDescriptionDiscardTitle => 'Өзгөртүүлөрдөн баш тартасызбы?v';

  @override
  String get deckDescriptionDiscardMessage => 'Өзгөртүүлөрдөн баш тартасызбы?v';

  @override
  String get deckDescriptionDiscard => 'Discard';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Топтомду өчүрүү';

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
  String get browserAllDecks => 'Бүткүл коллекция';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Топтомдор';

  @override
  String get browserFilterNoteTypes => 'Эскертме түрлөрү';

  @override
  String get browserFilterTags => 'Tags';

  @override
  String get browserFilterFlags => 'Flags';

  @override
  String get browserFilterCardStates => 'Картанын абалы';

  @override
  String get browserFilterFlagNone => 'Желекче жок';

  @override
  String get browserFilterFlagRed => 'Кызыл';

  @override
  String get browserFilterFlagOrange => 'Кызгылт сары';

  @override
  String get browserFilterFlagGreen => 'Жашыл';

  @override
  String get browserFilterFlagBlue => 'Көк';

  @override
  String get browserFilterFlagPink => 'Кызгылт';

  @override
  String get browserFilterFlagTurquoise => 'Бирюза';

  @override
  String get browserFilterFlagPurple => 'Кызгылт көк';

  @override
  String get browserFilterCardStateNew => 'New';

  @override
  String get browserFilterCardStateLearning => 'Learning';

  @override
  String get browserFilterCardStateReview => 'Кайталоо';

  @override
  String get browserFilterCardStateBuried => 'Buried';

  @override
  String get browserFilterCardStateSuspended => 'Токтотулган';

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
  String get browserColumnSortField => 'Иреттөө талаасы';

  @override
  String get browserColumnDeck => 'Топтом';

  @override
  String get browserColumnTags => 'Tags';

  @override
  String get browserColumnCards => 'Cards';

  @override
  String get browserColumnCardType => 'Картанын түрү';

  @override
  String get browserColumnNoteType => 'Эскертме түрү';

  @override
  String get browserColumnDue => 'Due';

  @override
  String get browserColumnEase => 'Оңойлук';

  @override
  String get browserColumnAverageEase => 'Average ease';

  @override
  String get browserColumnCardModified => 'Card modified';

  @override
  String get browserColumnCreated => 'Түзүлгөн';

  @override
  String get browserColumnNoteModified => 'Note modified';

  @override
  String get browserColumnInterval => 'Аралык';

  @override
  String get browserColumnAverageInterval => 'Average interval';

  @override
  String get browserColumnLapses => 'Lapses';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'Кыйынчылык';

  @override
  String get browserColumnFsrsRetrievability => 'Эске тутуу жөндөмү';

  @override
  String get browserColumnFsrsStability => 'Туруктуулук';

  @override
  String get browserColumnOriginalPosition => 'Орду';

  @override
  String get browserDueFiltered => '(фильтрленген)';

  @override
  String get browserNew => 'New';

  @override
  String browserDueNew(int count) {
    return 'New $count';
  }

  @override
  String get browserLearning => '(үйрөнүлүүдө)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount second';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count seconds',
      one: '$count second',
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
      other: '$count minutes',
      one: '$count minute',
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
      other: '$count hours',
      one: '$count hour',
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
      other: '$count days',
      one: '$count day',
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
      other: '$count months',
      one: '$count month',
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
      other: '$count years',
      one: '$count year',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Карта/Эскертме которуу';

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
  String get reviewerTitle => 'Окуу';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Question time elapsed';

  @override
  String get reviewerAnswerReminder => 'Answer time elapsed';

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
  String get reviewerTimeboxFinish => 'Finish';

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
  String get browserPreviewMark => 'Белгини которуу';

  @override
  String get browserPreviewFlag => 'Желекче';

  @override
  String get browserPreviewEdit => 'Edit note';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Желекче жок';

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
  String get browserEdit => 'Edit selected';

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
    return '$action артка кайтарылды';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return '$action артка кайтаруу';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '$action алдыга кайтаруу';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action артка кайтарылды';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '$action алдыга кайтаруу';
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
  String get browserSuspend => 'Suspend';

  @override
  String get browserBury => 'Bury';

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
  String get noteEditorAddTitle => 'Жазуу кошуу';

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
  String get noteEditorDeck => 'Топтом';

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
  String get noteEditorNoteType => 'Note type';

  @override
  String get noteEditorChooseDeck => 'Карталар топтомун тандоо';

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
  String get noteEditorFirstFieldEmpty => 'Биринчи талаа бош.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Unable to add. Either you have not added any occlusions, or the first field is empty.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Cloze deletions will only work on a Cloze note type';

  @override
  String get noteEditorFieldNotCloze =>
      'Жашыруун сөз белгилөөнү \'cloze:\' фильтири колдонулган талааларда гана колдонсо болот. Адатта, бул биринчи талаа болот.';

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
  String get customStudyCardStateOrTag => 'Картанын абалы же теги боюнча окуу';

  @override
  String get customStudyNewCardsOnly => 'Жаңы карталар гана';

  @override
  String get customStudyDueCardsOnly => 'Мөөнөтү келген карталар гана';

  @override
  String get customStudyReviewCardsRandom =>
      'Бардык кайталоо карталары кокус тартипте';

  @override
  String get customStudyAllCardsRandom =>
      'Бардык карталар кокус тартипте (кайра пландаштырылбайт)';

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
  String get reviewAhead => 'Алдын ала кайталоо';

  @override
  String get reviewAheadDays => 'Ушунча күн алдын ала кайталоо:';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Унутулган карталарды кайталоо';

  @override
  String get forgottenCardsDays =>
      'Акыркы убакта унутулган карталарды кайталоо';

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
  String get previewNewCards => 'Жаңы карталарды алдын ала кароо';

  @override
  String get previewNewCardsDays =>
      'Акыркы убакта кошулган жаңы карталарды алдын ала кароо';

  @override
  String get increaseTodaysNewLimit =>
      'Бүгүнкү жаңы карталардын чегин көбөйтүү';

  @override
  String get increaseTodaysReviewLimit =>
      'Бүгүнкү кайталоо карталарынын чегин көбөйтүү';

  @override
  String availableNewCards(String countString) {
    return 'Жеткиликтүү жаңы карталар: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Жеткиликтүү кайталоо карталары: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count ички топтомдордо)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Сиз берген критерийлерге эч бир карта дал келген жок.';

  @override
  String get day => 'day';

  @override
  String get days => 'days';

  @override
  String get fsrsSimulatorTitle => 'FSRS Симулятору (Эксперименталдык)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS Каалаган Эске Сактоо Симулятору (Эксперименталдык)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Симуляциялоо үчүн күндөр';

  @override
  String get fsrsSimulatorExtraCards =>
      'Симуляциялоо үчүн кошумча жаңы карталар';

  @override
  String get fsrsSimulatorDesiredRetention => 'Каалаган эске сактоо';

  @override
  String get fsrsSimulatorAdvanced => 'Өркүндөтүлгөн жөндөөлөр';

  @override
  String get fsrsSimulatorMaxInterval => 'Maximum interval (days)';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Жаңы карталар кайталоо лимитин эске албайт';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Татаал карталарды токтотуу';

  @override
  String get fsrsSimulatorLeechThreshold => 'Leech threshold';

  @override
  String get fsrsSimulatorSmooth => 'Жылмакай график';

  @override
  String get fsrsSimulatorEasyDays => 'Оңой күндөр';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Симуляциялоо';

  @override
  String get fsrsSimulatorClearLast => 'Акыркы симуляцияны тазалоо';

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
  String get fsrsSimulatorTime => 'Кайталоо убактысы/Күн';

  @override
  String get fsrsSimulatorMemorized => 'Жатталган';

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
  String get fsrsSimulatorReviewOrder => 'Кайталоону иреттөө тартиби';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Минималдуу сунушталган эске сактоо деңгээлин эсептөө';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Минималдуу сунушталган эске сактоо деңгээлин эсептөө';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Итерация: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Минималдуу сунушталган эске сактоо деңгээли: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Сиз каалаган эске сактоо деңгээли оптималдуудан төмөн. Аны жогорулатуу сунушталат.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Минималдуу сунушталган эске сактоо деңгээлин аныктоо мүмкүн болбоду.';

  @override
  String get fsrsReviewOrderDay => 'Аткаруу мөөнөтү, анан кокус';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Аткаруу мөөнөтү, анан топтом';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Топтом, анан аткаруу мөөнөтү';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Өсүүчү аралыктар';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Кемүүчү аралыктар';

  @override
  String get fsrsReviewOrderEaseAscending => 'Өсүүчү оңойлук';

  @override
  String get fsrsReviewOrderEaseDescending => 'Оңойлукту азайтуу';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Эстеп чыгуу жеңилдигине жараша өсүү тартибинде';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Эстеп чыгуу жеңилдигине жараша төмөндөө тартибинде';

  @override
  String get fsrsReviewOrderRandom => 'Кокус / Туш келди';

  @override
  String get deckOptionsDisplayOrderTitle => 'Көрсөтүү тартиби';

  @override
  String get deckOptionsNewGatherPriority => 'Жаңы карталарды чогултуу тартиби';

  @override
  String get deckOptionsGatherDeck => 'Топтом';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Топтом, анан кокус эскертмелер';

  @override
  String get deckOptionsGatherLowestPosition => 'Өсүү тартибиндеги орду';

  @override
  String get deckOptionsGatherHighestPosition => 'Кемүү тартибиндеги орду';

  @override
  String get deckOptionsGatherRandomNotes => 'Кокус эскертмелер';

  @override
  String get deckOptionsGatherRandomCards => 'Кокус карталар';

  @override
  String get deckOptionsNewCardSortOrder => 'Жаңы карталарды иреттөө тартиби';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Карта түрү, анан чогултулган тартип';

  @override
  String get deckOptionsSortGather => 'Чогултулган тартип';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Карта түрү, анан рандом(туш келди)';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Рандомдук эскертме, анан карта түрү';

  @override
  String get deckOptionsSortRandom => 'Кокус / Туш келди';

  @override
  String get deckOptionsNewReviewMix => 'Жаңы/кайталоо тартиби';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Күндөр аралык үйрөнүү/кайталоо тартиби';

  @override
  String get deckOptionsMixWithReviews => 'Кайталоолор менен аралаштыруу';

  @override
  String get deckOptionsMixAfterReviews => 'Кайталоолордон кийин көрсөтүү';

  @override
  String get deckOptionsMixBeforeReviews => 'Кайталоолорго чейин көрсөтүү';

  @override
  String get deckOptionsReviewOrder => 'Кайталоону иреттөө тартиби';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Аткаруу мөөнөтү, анан кокус';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Аткаруу мөөнөтү, анан топтом';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Топтом, анан аткаруу мөөнөтү';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Өсүүчү аралыктар';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Кемүүчү аралыктар';

  @override
  String get deckOptionsReviewEaseAscending => 'Өсүүчү оңойлук';

  @override
  String get deckOptionsReviewEaseDescending => 'Оңойлукту азайтуу';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Оңой карталар биринчи';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Татаал карталар биринчи';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Эстеп чыгуу жеңилдигине жараша өсүү тартибинде';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Эстеп чыгуу жеңилдигине жараша төмөндөө тартибинде';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Кечигүү деңгээли боюнча';

  @override
  String get deckOptionsReviewRandom => 'Кокус / Туш келди';

  @override
  String get deckOptionsReviewAdded => 'Кошулган тартипте';

  @override
  String get deckOptionsReviewReverseAdded => 'Акыркы кошулгандар биринчи';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Advanced';

  @override
  String get deckOptionsAdvancedRevert =>
      'Бул жөндөөнү баштапкы маанисине кайтарасызбы?';

  @override
  String get deckOptionsCustomScheduling => 'Жекече пландаштыруу';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Бүткүл коллекцияга таасир этет. Өз тобокелчилигиңиз менен колдонуңуз!';

  @override
  String get deckOptionsMaximumInterval => 'Maximum interval';

  @override
  String get deckOptionsHistoricalRetention => 'Тарыхый эске сактоо';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Кайталоо тарыхыңыздын бир бөлүгү жок болгондо, FSRS боштуктарды толтурушу керек. Адатта, ал ошол эски кайталоолорду жасаганда, сиз материалдын 90% эстеп калдыңыз деп болжолдойт. Эгер эски эске сактоо деңгээлиңиз 90%дан кыйла жогору же төмөн болсо, бул жөндөөнү тууралоо FSRS\'ке жок кайталоолорду жакшыраак болжолдоого мүмкүндүк берет.\n\nКайталоо тарыхыңыз эки себептен улам толук эмес болушу мүмкүн:\n1. \"Мурун кайталанган карталарды эске албоо\" жөндөөсүн колдонуп жатканыңыз үчүн.\n2. Мурда орун бошотуу үчүн кайталоо журналдарын өчүргөнүңүз үчүн же башка SRS программасынан материал импорттогонуңуз үчүн.\n\nЭкинчиси өтө сейрек кездешет, андыктан биринчи жөндөөнү колдонбосоңуз, бул жөндөөнү тууралоонун кажети жок болушу мүмкүн.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Кайталоо картасы күтө турган максималдуу күндөрдүн саны. Кайталоолор чекке жеткенде, \'Оор\', \'Жакшы\' жана \'Оңой\' баары бирдей кечиктирүүнү берет. Муну канчалык кыска койсоңуз, жумуш жүгүңүз ошончолук чоң болот.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      '6 айдан аз максималдуу интервал сунушталбайт.';

  @override
  String get deckOptionsStartingEase => 'Starting ease';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Жаңы карталар баштаган оңойлук көбөйткүчү. Адатта, жаңы үйрөнүлгөн картадагы \'Жакшы\' баскычы кийинки кайталоону мурунку кечиктирүүдөн 2.5 эсе кечиктирет.';

  @override
  String get deckOptionsEasyBonus => 'Easy bonus';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Кайталоо картасын \'Оңой\' деп баалаганда, анын интервалына колдонулуучу кошумча көбөйткүч.';

  @override
  String get deckOptionsIntervalModifier => 'Interval modifier';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Бул көбөйткүч бардык кайталоолорго колдонулат, жана кичине тууралоолор Anki\'ни пландоодо консервативдүү же агрессивдүү кылуу үчүн колдонулушу мүмкүн. Бул жөндөөнү өзгөртүүдөн мурун колдонмону караңыз.';

  @override
  String get deckOptionsHardInterval => 'Hard interval';

  @override
  String get deckOptionsHardIntervalDescription =>
      '\'Оор\' деп жооп бергенде кайталоо интервалына колдонулуучу көбөйткүч.';

  @override
  String get deckOptionsNewInterval => 'New interval';

  @override
  String get deckOptionsNewIntervalDescription =>
      '\'Кайра\' деп жооп бергенде кайталоо интервалына колдонулуучу көбөйткүч.';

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
  String get cardInfoCardId => 'Карта ID\'си';

  @override
  String get cardInfoNoteId => 'Эскертме ID\'си';

  @override
  String get cardInfoDeck => 'Топтом';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Аралык';

  @override
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => 'Унутуп калуулар';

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
  String get cardInfoAdded => 'Кошулду';

  @override
  String get cardInfoFirstReview => 'Биринчи кайталоо';

  @override
  String get cardInfoLatestReview => 'Акыркы кайталоо';

  @override
  String get cardInfoDueDate => 'Due date';

  @override
  String get cardInfoStatsInterval => 'Аралык';

  @override
  String get cardInfoEase => 'Оңойлук';

  @override
  String get cardInfoStatsReviews => 'Кайталоолор';

  @override
  String get cardInfoStatsLapses => 'Унутуп калуулар';

  @override
  String get cardInfoAverageTime => 'Average answer time';

  @override
  String get cardInfoTotalTime => 'Жалпы убакыт';

  @override
  String get cardInfoStatsType => 'Картанын түрү';

  @override
  String get cardInfoNotetype => 'Эскертме түрү';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Баа';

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
  String get mediaCheck => 'Media Check';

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
  String get mediaCheckDeleteUnused => 'Move unused files to trash';

  @override
  String get mediaCheckConfirmTrash => 'Move all unused media files to trash?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Restore media trash';

  @override
  String get mediaCheckEmptyTrash => 'Empty media trash';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Tag notes with missing media';

  @override
  String get mediaCheckMissingTag => 'missing-media';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Check again';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Today';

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
  String get statisticsEaseGraph => 'Answer buttons';

  @override
  String get statisticsDifficultyGraph => 'Кыйынчылык';

  @override
  String get statisticsRetrievabilityGraph => 'Эске тутуу жөндөмү';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Туруктуулук';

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
  String get statisticsGraphBacklog => 'Backlog';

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
  String get statisticsTypeLearning => 'Learning';

  @override
  String get statisticsTypeRelearning => 'Relearning';

  @override
  String get statisticsTypeYoung => 'Young';

  @override
  String get statisticsTypeMature => 'Mature';

  @override
  String get statisticsTypeFiltered => 'Filtered';

  @override
  String get statisticsHoursTotal => 'Total';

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
  String get statisticsSavePdf => 'Print statistics as PDF';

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
  String get statisticsPrintAverage => 'Average';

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
  String get statisticsPrintYes => 'Ооба';

  @override
  String get statisticsPrintNo => 'No';

  @override
  String get emptyCardsTitle => 'Бош карталар';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Бош карталар жок.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Бош карталарды өчүрүү';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Өчүрүлүүдө...';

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
