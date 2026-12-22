// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Irish (`ga`).
class AppLocalizationsGa extends AppLocalizations {
  AppLocalizationsGa([String locale = 'ga']) : super(locale);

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
  String get collectionDefaultDeck => 'Réamhshocrú';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Bunúsach (le malairt an chárta)';

  @override
  String get collectionBasicOptionalReversed =>
      'Bunúsach (le malairt an chárta mar rogha)';

  @override
  String get collectionCloze => 'Iomlánú';

  @override
  String get collectionFront => 'Tosach';

  @override
  String get collectionBack => 'Cúl';

  @override
  String get collectionAddReverse => 'Cuir le Cúl';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Cúl Breise';

  @override
  String get collectionComments => 'Tráchta';

  @override
  String get collectionCardOne => 'Cárta 1';

  @override
  String get collectionCardTwo => 'Cárta 2';

  @override
  String get collectionImageOcclusion => 'Image Occlusion';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Íomhá';

  @override
  String get collectionHeader => 'Ceanntásc';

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
  String get preferencesTitle => 'Roghanna';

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
  String get preferencesBrowser => 'Brabhsálaí Cártaí';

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
  String get profiles => 'Próifílí';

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
  String get add => 'Cuir Leis';

  @override
  String get deckPickerAdd => 'Cuir leis';

  @override
  String get save => 'Save';

  @override
  String get cardTemplateEditorTitle => 'Card types';

  @override
  String get cardTemplate => 'Teimpléad';

  @override
  String get cardTemplateFrontTab => 'Question';

  @override
  String get cardTemplateBackTab => 'Answer';

  @override
  String get cardTemplateStylingTab => 'Stíleáil';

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
  String get cardTemplateQuestion => 'Téimpléad Tosaigh';

  @override
  String get cardTemplateAnswer => 'Teimpléad Cúil';

  @override
  String get cardTemplateCss => 'Stíleáil';

  @override
  String get cardTemplateSaved => 'Athruithe sábhailte.';

  @override
  String get cardTemplateDiscardTitle => 'Caith uait na hathruithe?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Discard changes';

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
  String get deckPickerTitle => 'Pacaí';

  @override
  String get deckPickerSyncAccount => 'Sync account';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Pacaí';

  @override
  String get searchDecks => 'Search decks';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Dún';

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
  String get checkDatabase => 'Seiceáil an Bunachar Sonraí';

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
  String get databaseCheckProgressTitle => 'Seiceáil an Bunachar Sonraí';

  @override
  String get databaseCheckStageIntegrity => 'An cnuasach á sheiceáil...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Cártaí á seiceáil...';

  @override
  String get databaseCheckStageNotes => 'Nótaí á seiceáil...';

  @override
  String get databaseCheckStageHistory => 'Stair á seiceáil...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'Bunachar sonraí atógtha agus optamaithe.';

  @override
  String get databaseCheckCorrupt =>
      'Tá comhad an chnuasaigh truaillithe. Déan aischur ó chúltaca uathoibríoch.';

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
      other: 'Deisíodh $count airí cárta neamhbhailí.',
      many: 'Deisíodh $count n-airí cárta neamhbhailí.',
      few: 'Deisíodh $count airí cárta neamhbhailí.',
      two: 'Deisíodh $count airí cárta neamhbhailí.',
      one: 'Deisíodh $count airí cárta neamhbhailí.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added last review time to $count cards.',
      one: 'Added last review time to $count card.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Scriosadh $count cárta a raibh a nóta ar iarraidh',
      many: 'Scriosadh $count gcárta a raibh a nóta ar iarraidh',
      few: 'Scriosadh $count chárta a raibh a nóta ar iarraidh',
      two: 'Scriosadh $count chárta a raibh a nóta ar iarraidh',
      one: 'Scriosadh $count chárta amháin a raibh a nóta ar iarraidh',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deisíodh $count paca a bhí ar iarraidh.',
      many: 'Deisíodh $count bpaca a bhí ar iarraidh.',
      few: 'Deisíodh $count phaca a bhí ar iarraidh.',
      two: 'Deisíodh $count phaca a bhí ar iarraidh.',
      one: 'Deisíodh $count phaca amháin a bhí ar iarraidh.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deisíodh $count nóta agus líon mícheart de réimsí acu.',
      many: 'Deisíodh $count nóta agus líon mícheart de réimsí acu.',
      few: 'Deisíodh $count nóta agus líon mícheart de réimsí acu.',
      two: 'Deisíodh $count nóta agus líon mícheart de réimsí acu.',
      one: 'Deisíodh $count nóta amháin agus líon mícheart de réimsí aige.',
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
      other: 'Scriosadh $count cárta a raibh teimpléad dúblach acu.',
      many: 'Scriosadh $count gcárta a raibh teimpléad dúblach acu.',
      few: 'Scriosadh $count chárta a raibh teimpléad dúblach acu.',
      two: 'Scriosadh $count chárta a raibh teimpléad dúblach acu.',
      one: 'Scriosadh $count chárta amháin a raibh teimpléad dúblach aige.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cárta a raibh a dteimpléad ar iarraidh',
      many: '$count gcárta a raibh a dteimpléad ar iarraidh',
      few: '$count chárta a raibh a dteimpléad ar iarraidh',
      two: '$count chárta a raibh a dteimpléad ar iarraidh',
      one: '$count chárta amháin a raibh a theimpléad ar iarraidh',
    );
    return 'Scriosadh\n$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Deisíodh $count iontráil athbhreithnithe a raibh a n-airí neamhbhailí.',
      many:
          'Deisíodh $count n-iontráil athbhreithnithe a raibh a n-airí neamhbhailí.',
      few:
          'Deisíodh $count iontráil athbhreithnithe a raibh a n-airí neamhbhailí.',
      two:
          'Deisíodh $count iontráil athbhreithnithe a raibh a n-airí neamhbhailí.',
      one:
          'Deisíodh $count iontráil athbhreithnithe amháin a raibh a airí neamhbhailí.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deisíodh $count nóta a raibh carachtair neamhbhailí utf8 iontu.',
      many: 'Deisíodh $count nóta a raibh carachtair neamhbhailí utf8 iontu.',
      few: 'Deisíodh $count nóta a raibh carachtair neamhbhailí utf8 iontu.',
      two: 'Deisíodh $count nóta a raibh carachtair neamhbhailí utf8 iontu.',
      one:
          'Deisíodh $count nóta amháin a raibh carachtair neamhbhailí utf8 ann.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Repaired $count objects with future timestamps.',
      one: 'Repaired one object with a future timestamp.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Staitisticí';

  @override
  String get statisticsDecks => 'Pacaí';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Sula mbaine tú triail eile as, Seiceáil an Bunachar Sonraí.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Staidéar';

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
  String get learningCards => 'Á bhfoghlaim';

  @override
  String get reviewCards => 'Due';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Add shared deck';

  @override
  String get createDeck => 'Cruthaigh Paca';

  @override
  String get createFilteredDeck => 'Create filtered deck';

  @override
  String get create => 'Create';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Ainm nua:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'Is sine i dtosach';

  @override
  String get filteredDeckOrderRandom => 'Randamach';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Eatraimh ag dul i méid';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Eatraimh ag dul i laghad';

  @override
  String get filteredDeckOrderLapses => 'Líon is mó de chlistí';

  @override
  String get filteredDeckOrderAdded => 'Ord úire';

  @override
  String get filteredDeckOrderDue => 'Due';

  @override
  String get filteredDeckOrderReverseAdded =>
      'Taispeáin cártaí is úire i dtosach';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Retrievability ascending';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Retrievability descending';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'De réir deireanaí';

  @override
  String get filter => 'Scagaire';

  @override
  String get search => 'Cuardaigh';

  @override
  String get limitTo => 'Srian:';

  @override
  String get cardsSelectedBy => 'cártaí roghnaithe de réir';

  @override
  String get orderAdded => 'Ord úire';

  @override
  String get orderDue => 'Ord \'le staidéar\'';

  @override
  String get orderRandom => 'Randamach';

  @override
  String get enableSecondFilter => 'Cur scagaire eile i bhfeidhm';

  @override
  String get secondSearch => 'Scagaire 2';

  @override
  String get secondLimit => 'Srian:';

  @override
  String get options => 'Options';

  @override
  String get rescheduleCards =>
      'Athsceidealaigh cártaí de réir freagraí don phaca seo';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'Create this deck even if empty';

  @override
  String get build => 'Leagan';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Cuir Nóta leis';

  @override
  String get browseCards => 'Brabhsáil cártaí';

  @override
  String get rebuildFilteredDeck => 'Tóg arís';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Athainmnigh Paca';

  @override
  String get createSubdeck => 'Create subdeck';

  @override
  String get deckOptions => 'Sainroghanna Paca';

  @override
  String get deckOptionsNewLimit => 'Cártaí nua/lá';

  @override
  String get deckOptionsReviewLimit => 'Athbhreithniú/lá is airde';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Cártaí nua/lá';

  @override
  String get deckOptionsReviewDeckLimit => 'Athbhreithniú/lá is airde';

  @override
  String get deckOptionsNewTodayLimit => 'Cártaí nua/lá';

  @override
  String get deckOptionsReviewTodayLimit => 'Athbhreithniú/lá is airde';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Ní bhacann cártaí nua leis an uasmhéid athbhreithnithe cártaí';

  @override
  String get deckOptionsApplyAllParentLimits => 'Apply all parent limits';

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
  String get deckOptionsLearningStepsTitle => 'Céimeanna foghlamtha';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Eatramh nó eatraimh agus spás curtha eatarthu. Oibreofar an chéad eatramh\nnuair a roghnaítear an cnaipe \'Arís\' agus cárta nua á fhoghlaim - 1 nóiméad amháin\nan t-eatramh sin de ghnáth. Cuirfeadh an cnaipe \'Go maith\' ar aghaidh thú go dtí\nan chéad eatramh eile - 10 nóiméad de ghnáth. Tar éis duit na céimeanna uile a\nbhaint amach, athróidh an cárta nua ina chárta athbhreithnithe, agus feicfear\narís é lá éigin eile. Féadtar eatraimh a scríobh le nóiméid (.i. \"5m\") nó le laethanta (.i. \"2d\").';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Fill ar réamhshocrú sa chás seo.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Bíodh an t-eatramh comhlíonta ar a laghad ar comhfhad leis an eatramh deiridh foghlamtha.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Eatramh comhlíonta';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Eatramh \'Éasca\'';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Fill ar réamhshocrú sa chás seo.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Cur i bhFolach';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Roghnaigh cé acu an bhfágfar aon chárta atá bainteach leis an nóta\ncéanna (.i. cártaí malartacha, sleachta eile iomlánaithe) go dtí lá eile.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Fill ar réamhshocrú sa chás seo.';

  @override
  String get deckOptionsBuryNew =>
      'Cuir deirfiúrchártaí nua i bhfolach go dtí an lá arna mhárach';

  @override
  String get deckOptionsBuryNewDescription =>
      'Cuir cartaí nua gaolmhara i bhfolach go dtí an lá dar gcionn';

  @override
  String get deckOptionsBuryReviews =>
      'Cuir deirfiúrchártaí athbhreithnithe i bhfolach go dtí an lá arna mhárach';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Cuir athbhreithnithe gaolmhara i bhfolach go dtí an lá dar gcionn';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Cuir deirfiúrchártaí foghlamtha ile-lae i bhfolach go dtí an lá arna mhárach';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Hide related cards in interday learning until the next day after studying a card.';

  @override
  String get deckOptionsAudioTitle => 'Fuaim';

  @override
  String get deckOptionsAudioRevert => 'Fill ar réamhshocrú sa chás seo.';

  @override
  String get deckOptionsDisableAutoplay =>
      'Ná seinntear fuaim go huathoibríoch';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'When enabled, Anki will not play audio automatically. It can be played manually by clicking/tapping on an audio icon, or by using the Replay action.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Ná bac leis an gceist nuair atá an freagra á athsheinm';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Cé acu an seinnfear fuaim na ceiste arís nó nach seinnfear nuair a\nchastar arís fuaim an fhreagra.';

  @override
  String get deckOptionsTimerTitle => 'Clog';

  @override
  String get deckOptionsTimerRevert => 'Fill ar réamhshocrú sa chás seo.';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'Srian ar shoicind fhreagartha';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Srian ar an méid soicind is féidir a chaitheamh ar aon athbhreithniú amháin. Má\nthógann sé níos mó ama ná sin ort (de bharr thú a bheith ag déanamh gnó eile,\ncuir i gcás), stopfar ag comhaireamh tar éis an méid seo ama.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Dá ghiorra do chuid ceisteanna is amhlaidh is éifeachtaí an aiste athbhreithnithe a shocróidh Anki.';

  @override
  String get deckOptionsShowAnswerTimer => 'Taispeáin clog';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Agus tú i mbun athbhreithnithe, bíodh clog ag taispeáint duit cé\nmhéad soicind atá caite agat ar an gcárta seo.';

  @override
  String get deckOptionsStopTimerOnAnswer => 'Stop on-screen timer on answer';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Whether to stop the on-screen timer when the answer is revealed. This doesn\'t affect statistics.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Bíodh an t-eatramh \'Éasca\' ar a laghad ar comhfhad leis an eatramh comhlíonta.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'With FSRS enabled, learning steps of one day or longer are not recommended.';

  @override
  String get deckOptionsLapsesTitle => 'clistí';

  @override
  String get deckOptionsRelearningSteps => 'Céimeanna athfhoghlamtha';

  @override
  String get deckOptionsMinimumLapseInterval => 'Eatramh is giorra is féidir';

  @override
  String get deckOptionsLeechThreshold => 'Tairseach na súmaireachta';

  @override
  String get deckOptionsLeechAction => 'Le déanamh le súmairí';

  @override
  String get deckOptionsLeechSuspendCard => 'Cuir Cárta ar Fionraí';

  @override
  String get deckOptionsLeechTagOnly => 'Clibeáil Amháin';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Fill ar réamhshocrú sa chás seo.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'When FSRS is enabled, steps of 1 day or more are not recommended.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Bíodh an t-eatramh is giorra is féidir i gcás an chliste ar a laghad ar comhfhad leis an eatramh deiridh athfhoghlamtha.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Ord ionsáite';

  @override
  String get deckOptionsNewCardOrderDue => 'In ord (is sine i dtosach)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Gan ord (ord randamach)';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Anois agus Sceidealú LGN3 i bhfeidhm, is fearr é seo a fhágáil mar atá\n(is sine i dtosach), agus ord tagtha na gcártaí nua a athrú ina ionad.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Easy Days';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Monday';

  @override
  String get deckOptionsEasyDayTuesday => 'Tuesday';

  @override
  String get deckOptionsEasyDayWednesday => 'Wednesday';

  @override
  String get deckOptionsEasyDayThursday => 'Thursday';

  @override
  String get deckOptionsEasyDayFriday => 'Friday';

  @override
  String get deckOptionsEasyDaySaturday => 'Saturday';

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
  String get deckOptionsEasyDaySunday => 'Sunday';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimum';

  @override
  String get deckOptionsEasyDayReduced => 'Reduced';

  @override
  String get deckOptionsEasyDayNormal => 'Normal';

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
  String get deckOptionsFsrsPresetTab => 'Grúpa';

  @override
  String get deckOptionsFsrsThisDeckTab => 'An paca seo';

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
      other: '$reviews athbhreithniú',
      many: '$reviews n-athbhreithniú',
      few: '$reviews athbhreithniú',
      two: '$reviews athbhreithniú',
      one: '$reviews athbhreithniú amháin',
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
  String get deckOptionsFsrsLegacyCancel => 'Cealaigh';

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
  String get deckWaitForAudio => 'Fantar leis an bhFuaim';

  @override
  String get deckAutoAdvanceShowAnswer => 'Taispeáin freagra';

  @override
  String get deckAutoAdvanceShowReminder => 'Show reminder';

  @override
  String get deckAutoAdvanceBuryCard => 'Cuir Cárta i bhFolach';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Freagair \'Arís\'';

  @override
  String get deckAutoAdvanceAnswerGood => 'Freagair \'Go Maith\'';

  @override
  String get deckAutoAdvanceAnswerHard => 'Freagair \'Deacair\'';

  @override
  String get deckOptionsDiscardTitle => 'Caith uait na hathruithe?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Discard';

  @override
  String get customStudy => 'Staidéar ar Leith';

  @override
  String get exportDeck => 'Export deck';

  @override
  String get exportDialogTitle => 'Export deck';

  @override
  String get exportFormat => 'Formáid easpórtála';

  @override
  String get exportScope => 'Pacaí';

  @override
  String get allDecks => 'Gach Paca';

  @override
  String get exportCollection => 'Pacáiste Cnuasaigh Anki';

  @override
  String get exportApkg => 'Pacáiste Paca Anki';

  @override
  String get exportNotes => 'Nótaí gnáth-théacs';

  @override
  String get exportCards => 'Cártaí i ngnáth-théacs';

  @override
  String get export => 'Easpórtáil';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Iompórtáil';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Comhad á iompórtáil...';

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
  String get includeScheduling => 'Sonraí sceidealaithe san áireamh';

  @override
  String get includeDeckConfigs => 'Include deck configurations';

  @override
  String get includeMedia => 'Meáin san áireamh';

  @override
  String get includeLegacy =>
      'Oiriúnach do leaganacha níos sine de Anki (beidh an comhad níos mó)';

  @override
  String get includeHtml => 'HTML agus tagairt meán san áireamh';

  @override
  String get includeTags => 'Clibeanna san áireamh';

  @override
  String get includeDeckName => 'Ainm an phaca san áireamh';

  @override
  String get includeNotetypeName => 'Ainm an chineál nótaí san áireamh';

  @override
  String get includeGuid => 'Aitheantóir uathúil domhanda san áireamh';

  @override
  String get unbury => 'Tarraing Amach/Bain as Fionraí';

  @override
  String get createShortcut => 'Cruthaigh aicearra';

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
  String get deckDescriptionDiscardTitle => 'Caith uait na hathruithe?';

  @override
  String get deckDescriptionDiscardMessage => 'Caith uait na hathruithe?';

  @override
  String get deckDescriptionDiscard => 'Discard';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Scrios Paca';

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
  String get browserAllDecks => 'Cnuasach Iomlán';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Pacaí';

  @override
  String get browserFilterNoteTypes => 'Cineálacha Nótaí';

  @override
  String get browserFilterTags => 'Tags';

  @override
  String get browserFilterFlags => 'Flags';

  @override
  String get browserFilterCardStates => 'Staid Chárta';

  @override
  String get browserFilterFlagNone => 'Gan Bhratach';

  @override
  String get browserFilterFlagRed => 'Dearg';

  @override
  String get browserFilterFlagOrange => 'Buí';

  @override
  String get browserFilterFlagGreen => 'Glas uaine';

  @override
  String get browserFilterFlagBlue => 'Gorm';

  @override
  String get browserFilterFlagPink => 'Bándearg';

  @override
  String get browserFilterFlagTurquoise => 'Gormghlas';

  @override
  String get browserFilterFlagPurple => 'Corcra';

  @override
  String get browserFilterCardStateNew => 'New';

  @override
  String get browserFilterCardStateLearning => 'Á bhfoghlaim';

  @override
  String get browserFilterCardStateReview => 'Athbhreithniú';

  @override
  String get browserFilterCardStateBuried => 'I bhfolach';

  @override
  String get browserFilterCardStateSuspended => 'Ar fionraí';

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
  String get browserColumnSortField => 'Réimse Sórtála';

  @override
  String get browserColumnDeck => 'Paca';

  @override
  String get browserColumnTags => 'Tags';

  @override
  String get browserColumnCards => 'Cards';

  @override
  String get browserColumnCardType => 'Cineál Cárta';

  @override
  String get browserColumnNoteType => 'Cineál Nóta';

  @override
  String get browserColumnDue => 'Due';

  @override
  String get browserColumnEase => 'Éascaíocht';

  @override
  String get browserColumnAverageEase => 'Méanéascaíocht';

  @override
  String get browserColumnCardModified => 'Cárta Athraithe';

  @override
  String get browserColumnCreated => 'Cruthaithe';

  @override
  String get browserColumnNoteModified => 'Nóta Athraithe';

  @override
  String get browserColumnInterval => 'Eatramh';

  @override
  String get browserColumnAverageInterval => 'Meáneatramh';

  @override
  String get browserColumnLapses => 'Clistí';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'FSRS difficulty';

  @override
  String get browserColumnFsrsRetrievability => 'FSRS retrievability';

  @override
  String get browserColumnFsrsStability => 'FSRS stability';

  @override
  String get browserColumnOriginalPosition => 'Áit';

  @override
  String get browserDueFiltered => '(scagtha)';

  @override
  String get browserNew => 'New';

  @override
  String browserDueNew(int count) {
    return 'Nua #$count';
  }

  @override
  String get browserLearning => '(á bhfoghlaim)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount shoicind amháin';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count soicind',
      many: '$count soicind',
      few: '$count shoicind',
      two: '$count shoicind',
      one: '$count shoicind amháin',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount nóiméad amháin';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count nóiméad',
      many: '$count nóiméad',
      few: '$count nóiméad',
      two: '$count nóiméad',
      one: '$count nóiméad amháin',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount uair amháin';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count uair',
      many: '$count n-uaire',
      few: '$count huaire',
      two: '$count uair',
      one: '$count uair amháin',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount lá amháin';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count lá',
      many: '$count lá',
      few: '$count lá',
      two: '$count lá',
      one: '$count lá amháin',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mhí amháin';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count mí',
      many: '$count mí',
      few: '$count mhí',
      two: '$count mhí',
      one: '$count mhí amháin',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount bhliain amháin';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count bliain',
      many: '$count mbliana',
      few: '$count bliana',
      two: '$count bhliain',
      one: '$count bhliain amháin',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Taispeáin/Ná Taispeáin Cártaí/Nótaí';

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
  String get reviewerTitle => 'Staidéar';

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
  String get reviewerShowAnswer => 'Taispeáin freagra';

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
  String get reviewerAgain => 'Arís';

  @override
  String get reviewerHard => 'Deacair';

  @override
  String get reviewerGood => 'Maith';

  @override
  String get reviewerEasy => 'Éasca';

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
      many: '$reps cards studied in $duration',
      few: '$reps cards studied in $duration',
      two: '$reps cards studied in $duration',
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
      many: '$minutes minutes',
      few: '$minutes minutes',
      two: '$minutes minutes',
      one: '$minutes minute',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Continue';

  @override
  String get reviewerTimeboxFinish => 'Críochnaigh';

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
  String get browserPreviewMark => 'Scoránaigh Marc';

  @override
  String get browserPreviewFlag => 'Bratach';

  @override
  String get browserPreviewEdit => 'Edit note';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Gan Bhratach';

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
  String get browserPreviewShowAnswer => 'Taispeáin freagra';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current of $total';
  }

  @override
  String get browserPreview => 'Preview';

  @override
  String get browserEdit => 'Cuir in eagar';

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
    return '$action ar ceal';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Cealaigh $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '$action arís';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action ar ceal';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '$action arís';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Cealaigh';

  @override
  String get browserRedoBulkAction => 'Athdhéan';

  @override
  String get browserSuspend => 'Cuir ar fionraí';

  @override
  String get browserBury => 'Cuir i bhFolach';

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
  String get noteEditorAddTitle => 'Cuir nóta leis';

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
  String get noteEditorDeck => 'Paca';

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
  String get noteEditorNoteType => 'Cineál Nótaí';

  @override
  String get noteEditorChooseDeck => 'Choose deck';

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
  String get noteEditorFirstFieldEmpty => 'Tá an chéad réimse folamh.';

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
      'Ní féidir iomlánú a chur ach amháin i réimse a dtéann a n-oibrítear an scagaire \'cloze:\' leis. SIn an chéad réimse de ghnáth.';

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
  String get undoDeckDeletion => 'Cealaigh';

  @override
  String get redoDeckDeletion => 'Athdhéan';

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
  String get undoDeckUnbury => 'Cealaigh';

  @override
  String get redoDeckUnbury => 'Athdhéan';

  @override
  String get customStudyCardStateOrTag =>
      'Déan staidéar de réir staid chárta nó de réir clibe';

  @override
  String get customStudyNewCardsOnly => 'Cártaí nua amháin';

  @override
  String get customStudyDueCardsOnly => 'Cártaí \'le staidéar\' amháin';

  @override
  String get customStudyReviewCardsRandom =>
      'Cártaí athbhreithnithe ar fad, in ord randamach';

  @override
  String get customStudyAllCardsRandom =>
      'Cártaí ar fad, in ord randamach (ná déan athsceidealú)';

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
  String get reviewAhead => 'Athbhreithnigh roimh am';

  @override
  String get reviewAheadDays => 'Athbhreithnigh roimh am go ceann';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Athbhreithnigh ar chártaí dearmadta';

  @override
  String get forgottenCardsDays => 'Athbhreithnigh cártaí atá dearmadta le';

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
  String get previewNewCards => 'Réamhamharc ar chártaí nua';

  @override
  String get previewNewCardsDays => 'Réamhamharc ar chártaí a cuireadh leis le';

  @override
  String get increaseTodaysNewLimit =>
      'Ardaigh uasmhéid cártaí nua an lae inniu';

  @override
  String get increaseTodaysReviewLimit =>
      'Ardaigh uasmhéid athbhreithnithe cártaí an lae inniu';

  @override
  String availableNewCards(String countString) {
    return 'Cártaí nua ar fáil: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Cártaí athbhreithnithe ar fáil: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count in subdecks)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Níl aon cárta ann a thagann leis na sainithe a luaigh tú.';

  @override
  String get day => 'day';

  @override
  String get days => 'days';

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
  String get fsrsSimulatorMaxInterval => 'Eatramh is faide is féidir';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Ní bhacann cártaí nua leis an uasmhéid athbhreithnithe cártaí';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspend leeches';

  @override
  String get fsrsSimulatorLeechThreshold => 'Tairseach na súmaireachta';

  @override
  String get fsrsSimulatorSmooth => 'Smooth graph';

  @override
  String get fsrsSimulatorEasyDays => 'Easy day percentages';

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
  String get fsrsSimulatorReviewOrder => 'Ord scagtha na n-athbhreithnithe';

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
  String get fsrsReviewOrderDay =>
      'De réir dáta staidéir, ansin in ord randamach';

  @override
  String get fsrsReviewOrderDayThenDeck =>
      'De réir dáta staidéir, ansin de réir (fo)paca';

  @override
  String get fsrsReviewOrderDeckThenDay =>
      'De réir (fo)paca, ansin de réir dáta staidéir';

  @override
  String get fsrsReviewOrderIntervalsAscending =>
      'De réir eatraimh (is lú ar dtús)';

  @override
  String get fsrsReviewOrderIntervalsDescending =>
      'De réir eatraimh (is mó ar dtús)';

  @override
  String get fsrsReviewOrderEaseAscending => 'Ag dul i ndeacracht';

  @override
  String get fsrsReviewOrderEaseDescending => 'Ag dul in éascaíocht';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Retrievability, lowest first';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Retrievability, highest first';

  @override
  String get fsrsReviewOrderRandom => 'Ord randamach';

  @override
  String get deckOptionsDisplayOrderTitle => 'Ord Taispeána';

  @override
  String get deckOptionsNewGatherPriority => 'Tosaíocht tagtha na gcártaí nua';

  @override
  String get deckOptionsGatherDeck => 'Paca';

  @override
  String get deckOptionsGatherDeckThenRandomNotes => 'Deck, then random notes';

  @override
  String get deckOptionsGatherLowestPosition => 'Suíomh (is ísle i dtosach)';

  @override
  String get deckOptionsGatherHighestPosition => 'Suíomh (is uaisle i dtosach)';

  @override
  String get deckOptionsGatherRandomNotes => 'Nótaí randamacha';

  @override
  String get deckOptionsGatherRandomCards => 'Cártaí randamacha';

  @override
  String get deckOptionsNewCardSortOrder => 'Ord scagtha cártaí nua';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Teimpléad cárta, ansin ord bailithe';

  @override
  String get deckOptionsSortGather => 'Ord tagtha';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Teimpléad cárta, ansin ord randamach';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Nóta randamach, ansin de réir theimpléad an chárta';

  @override
  String get deckOptionsSortRandom => 'Ord randamach';

  @override
  String get deckOptionsNewReviewMix => 'Tosaíocht do nua/athbhreithniú';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Tosaíocht an fhoghlamtha/athbhreithnithe ile-lae';

  @override
  String get deckOptionsMixWithReviews => 'Measctha tríd na hathbhreithnithe';

  @override
  String get deckOptionsMixAfterReviews => 'Chun cúil ar na hathbhreithnithe';

  @override
  String get deckOptionsMixBeforeReviews =>
      'Chun tosaigh ar na hathbhreithnithe';

  @override
  String get deckOptionsReviewOrder => 'Ord scagtha na n-athbhreithnithe';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'De réir dáta staidéir, ansin in ord randamach';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'De réir dáta staidéir, ansin de réir (fo)paca';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'De réir (fo)paca, ansin de réir dáta staidéir';

  @override
  String get deckOptionsReviewIntervalsAscending =>
      'De réir eatraimh (is lú ar dtús)';

  @override
  String get deckOptionsReviewIntervalsDescending =>
      'De réir eatraimh (is mó ar dtús)';

  @override
  String get deckOptionsReviewEaseAscending => 'Ag dul i ndeacracht';

  @override
  String get deckOptionsReviewEaseDescending => 'Ag dul in éascaíocht';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Easy cards first';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Difficult cards first';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Ascending retrievability';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Descending retrievability';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'De réir deireanaí';

  @override
  String get deckOptionsReviewRandom => 'Ord randamach';

  @override
  String get deckOptionsReviewAdded => 'Ord úire';

  @override
  String get deckOptionsReviewReverseAdded =>
      'Taispeáin cártaí is úire i dtosach';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Advanced';

  @override
  String get deckOptionsAdvancedRevert => 'Fill ar réamhshocrú sa chás seo.';

  @override
  String get deckOptionsCustomScheduling => 'Sceidealú saincheaptha';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Téann sé seo i bhfeidhm ar an gcnuasach uile. Ar do phriacal féin a dhéanann!';

  @override
  String get deckOptionsMaximumInterval => 'Eatramh is faide is féidir';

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
      'Srian ar a eatramh is faide is féidir gan cárta áirithe a fheiceáil. Nuair atá an\nt-eatramh seo bainte amach ag cárta, is cuma cé acu Deacair, Go maith, nó\nÉasca a roghnaíonn tú cloífear fós leis an eatramh seo. Dá ghiorra an t-eatramh\nseo is amhlaidh is mó a bheidh an t-ualach oibre.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'A maximum interval less than 6 months is not recommended.';

  @override
  String get deckOptionsStartingEase => 'Éascacht thosaigh';

  @override
  String get deckOptionsStartingEaseDescription =>
      'An t-iolrú éascaíochta a bhaineann le cártaí nua. De ghnáth, cuirtear fad 2.5x\nan tseaneatraimh mar eatramh nua tar éis duit an cnaipe Go maith a roghnú\nagus tú tar éis cárta nua a fhoghlaim.';

  @override
  String get deckOptionsEasyBonus => 'Bónas \'Éasca\'';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Iolrú breise a chuirtear le heatramh athbhreithnithe an chárta tar éis duit\nan cnaipe Éasca a oibriú leis.';

  @override
  String get deckOptionsIntervalModifier => 'Athraitheoir eatraimh';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Is é seo an t-iolrú a oibrítear i gcás gach uile athbhreithnithe. Féadtar athraithe beaga a dhéanamh chun go mbeidh uaillmhian Anki níos mó nó níos lú agus eatraimh á socrú. Ná déantar aon athrú air seo gan an lámhleabhar a bhreathnú.';

  @override
  String get deckOptionsHardInterval => 'Eatramh \'Deacair\'';

  @override
  String get deckOptionsHardIntervalDescription =>
      'An t-iolrú ar eatraimh athbhreithnithe tar éis duit Deacair a roghnú.';

  @override
  String get deckOptionsNewInterval => 'Eatramh \'Nua\'';

  @override
  String get deckOptionsNewIntervalDescription =>
      'An t-iolrú ar eatraimh athbhreithnithe tar éis duit Arís a roghnú.';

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
  String get cardInfoCardSection => 'Cárta';

  @override
  String get cardInfoCardId => 'Uimhir Chárta';

  @override
  String get cardInfoNoteId => 'Uimhir Nóta';

  @override
  String get cardInfoDeck => 'Paca';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Eatramh';

  @override
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => 'Clistí';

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
  String get cardInfoAdded => 'Curtha leis';

  @override
  String get cardInfoFirstReview => 'Chéad Athbhreithniú';

  @override
  String get cardInfoLatestReview => 'Athbhreithniú is Déanaí';

  @override
  String get cardInfoDueDate => 'Le staidéar';

  @override
  String get cardInfoStatsInterval => 'Eatramh';

  @override
  String get cardInfoEase => 'Éascaíocht';

  @override
  String get cardInfoStatsReviews => 'Athbhreithnithe';

  @override
  String get cardInfoStatsLapses => 'Clistí';

  @override
  String get cardInfoAverageTime => 'Am meánach chun freagra a thabhairt';

  @override
  String get cardInfoTotalTime => 'Fad iomlán';

  @override
  String get cardInfoStatsType => 'Cineál Cárta';

  @override
  String get cardInfoNotetype => 'Cineál Nóta';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Rátáil';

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
  String get mediaCheck => 'Seiceáil Meáin';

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
  String get mediaCheckDeleteUnused => 'Scrios ábhar gan úsáid';

  @override
  String get mediaCheckConfirmTrash => 'Scrios meáin gan úsáid?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Aischuir ábhar a scriosadh';

  @override
  String get mediaCheckEmptyTrash => 'Folmhaigh bruscar';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Cuir Clib le Meáin ar Iarraidh';

  @override
  String get mediaCheckMissingTag => 'meáin-ar-iarraidh';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Seiceáil Meáin';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Inniu';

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
  String get statisticsDifficultyGraph => 'Difficulty';

  @override
  String get statisticsRetrievabilityGraph => 'Retrievability';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Stability';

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
  String get statisticsGraphBacklog => 'Riaráiste';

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
  String get statisticsTypeLearning => 'Á bhfoghlaim';

  @override
  String get statisticsTypeRelearning => 'Á n-athfhoghlaim';

  @override
  String get statisticsTypeYoung => 'Óg';

  @override
  String get statisticsTypeMature => 'Aibí';

  @override
  String get statisticsTypeFiltered => 'Scagtha';

  @override
  String get statisticsHoursTotal => 'Iomlán';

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
  String get statisticsSavePdf => 'Sábháil PDF';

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
  String get statisticsPrintAverage => 'Meán';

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
  String get statisticsPrintYes => 'Tá';

  @override
  String get statisticsPrintNo => 'No';

  @override
  String get emptyCardsTitle => 'Cártaí Folmha';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Níl aon chárta folamh.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Scrios Cártaí Folmha';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Ag scriosadh...';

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
