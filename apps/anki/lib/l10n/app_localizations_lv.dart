// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Latvian (`lv`).
class AppLocalizationsLv extends AppLocalizations {
  AppLocalizationsLv([String locale = 'lv']) : super(locale);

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
  String get reviewerBack => 'Atpakaļ';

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
  String get collectionOpenFailed => 'Krājums nav atvērts';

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
  String get collectionDefaultDeck => 'Noklusējums';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Pamata (un apvērstā kartīte)';

  @override
  String get collectionBasicOptionalReversed =>
      'Pamata (izvēles apvērstā kartīte)';

  @override
  String get collectionCloze => 'Aizpilde';

  @override
  String get collectionFront => 'Front';

  @override
  String get collectionBack => 'Aizmugure';

  @override
  String get collectionAddReverse => 'Pievienot apvērsto';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Back Extra';

  @override
  String get collectionComments => 'Piebildes';

  @override
  String get collectionCardOne => 'Card 1';

  @override
  String get collectionCardTwo => 'Card 2';

  @override
  String get collectionImageOcclusion => 'Attēla aizklāšana';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Attēls';

  @override
  String get collectionHeader => 'Header';

  @override
  String get collectionToggleMasks => 'Pārslēgt maskas';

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
  String get preferencesGeneral => 'Vispārīgi';

  @override
  String get preferencesTheme => 'Izskats';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Gaišs';

  @override
  String get preferencesThemeDark => 'Tumšs';

  @override
  String get preferencesLanguage => 'Valoda';

  @override
  String get preferencesLanguageSystem => 'Sistēmas valoda';

  @override
  String get preferencesAccessibility => 'Pieejamība';

  @override
  String get preferencesBrowser => 'Kartīšu pārlūks';

  @override
  String get preferencesBrowserFontSize => 'Kartīšu pārlūka fonta mērogošana';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Kartīšu pārlūkā attēlot datņu nosaukumus';

  @override
  String get preferencesControls => 'Vadība';

  @override
  String get preferencesGestures => 'Iespējot kustības';

  @override
  String get preferencesGesturesSummary =>
      'Piešķirt kustības noteiktām darbībām, piemēram, kartīšu atbildēšanai vai labošanai.';

  @override
  String get preferencesReviewer => 'Apgūšanas ekrāns';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Show answer buttons';

  @override
  String get preferencesHideHardAndEasy =>
      'Paslēpt \"Grūti\" un \"Viegli\" pogas';

  @override
  String get preferencesCenterVertically => 'Centrēt';

  @override
  String get preferencesAnswerButtonPosition => 'Atbilžu pogu novietojums';

  @override
  String get preferencesPositionTop => 'Augšā';

  @override
  String get preferencesPositionBottom => 'Apakšā';

  @override
  String get preferencesPositionHidden => 'Nekur';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9 punktu pieskāriens';

  @override
  String get preferencesCornerGesturesSummary =>
      'Ļaut pieskārienu kustības ekrāna stūros';

  @override
  String get preferencesSwipeSensitivity => 'Pavilkšanas jutīgums';

  @override
  String get preferencesDoubleTapTimeout => 'Divkārša piesitiena starplaiks';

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
  String get add => 'Pievienot';

  @override
  String get deckPickerAdd => 'Pievienot';

  @override
  String get save => 'Saglabāt';

  @override
  String get cardTemplateEditorTitle => 'Kartīšu veidi';

  @override
  String get cardTemplate => 'Veidne';

  @override
  String get cardTemplateFrontTab => 'Jautājums';

  @override
  String get cardTemplateBackTab => 'Atbilde';

  @override
  String get cardTemplateStylingTab => 'Izskata pielāgošana';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Ievietot lauku';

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
  String get cardTemplateQuestion => 'Priekšpuses veidne';

  @override
  String get cardTemplateAnswer => 'Aizmugures veidne';

  @override
  String get cardTemplateCss => 'Izskata pielāgošana';

  @override
  String get cardTemplateSaved => 'Izmaiņas saglabātas.';

  @override
  String get cardTemplateDiscardTitle => 'Atmest izmaiņas?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Atmest';

  @override
  String get editCardTemplates => 'Labot kartītes';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Atcelt';

  @override
  String get deckPickerCancel => 'Atcelt';

  @override
  String get rename => 'Pārdēvēt';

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
  String get close => 'Aizvērt';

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
  String get deckPickerTitle => 'Kavas';

  @override
  String get deckPickerSyncAccount => 'Vienādot kontu';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Kavas';

  @override
  String get searchDecks => 'Meklēt kavas';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Aizvērt';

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
  String get checkDatabase => 'Pārbaudīt datubāzi';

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
  String get databaseCheckProgressTitle => 'Pārbaudīt datubāzi';

  @override
  String get databaseCheckStageIntegrity => 'Pārbauda krājumu...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Pārbauda kartītes...';

  @override
  String get databaseCheckStageNotes => 'Pārbauda piezīmes...';

  @override
  String get databaseCheckStageHistory => 'Pārbauda vēsturi...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'Datubāze ir pārbūvēta un optimizēta.';

  @override
  String get databaseCheckCorrupt =>
      'Krājuma datne ir bojāta. Lūgums atjaunot no automātiskās rezerves kopijas.';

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
      other: 'Salabotas $count nederīgas kartīšu īpašības.',
      one: 'Salabota $count nederīga kartīšu īpašība.',
      zero: 'Salabotas $count nederīgas kartīšu īpašības.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pievienots pēdējais pārskata laiks $count kartītē(s).',
      one: 'Pievienots pēdējais pārskata laiks $count kartītē.',
      zero: 'Pievienots pēdējais pārskata laiks $count kartītēs.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Izdzēstas $count kartītes bez piezīmes.',
      one: 'Izdzēsta $count kartīte bez piezīmes.',
      zero: 'Izdzēstas $count kartītes bez piezīmes.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salabotas $count trūkstošas kavas.',
      one: 'Salabota $count trūkstoša kava.',
      zero: 'Salabotas $count trūkstošās kavas.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salabotas $count piezīmes ar nepareizu lauku skaitu.',
      one: 'Salabota $count piezīme ar nepareizu lauku skaitu.',
      zero: 'Salabotas $count piezīmes ar nepareizu lauku skaitu.',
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
      other: 'Izdzēstas $count kartītes ar divkāršu veidni.',
      one: 'Izdzēsta $count kartīte ar divkāršu veidni.',
      zero: 'Izdzēstas $count kartītes ar divkāršu veidni.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Izdzēstas $count kartītes bez veidnes.',
      one: 'Izdzēsta $count kartīte bez veidnes.',
      zero: 'Izdzēstas $count kartīšu bez veidnes.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salaboti $count pārskatīšanas ieraksti ar nederīgām īpašībām.',
      one: 'Salabots $count pārskatīšanas ieraksts ar nederīgām īpašībām.',
      zero: 'Salaboti $count pārskatīšanas ierakstu ar nederīgām īpašībām.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salabotas $count piezīmes ar nederīgām UTF8 rakstzīmēm.',
      one: 'Salabota $count piezīme ar nederīgām UTF8 rakstzīmēm.',
      zero: 'Salabotas $count piezīmes ar nederīgām UTF8 rakstzīmēm.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Salaboti $count objekti ar laikspiedoliem nākotnē.',
      one: 'Salabots $count objekts ar laikspiedoliem nākotnē.',
      zero: 'Salaboti $count objektu ar laikspiedoliem nākotnē.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statistika';

  @override
  String get statisticsDecks => 'Kavas';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Lūgums izmantot darbību \"Pārbaudīt datubāzi\", tad mēģināt vēlreiz.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Mācīties';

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
  String get newCards => 'Jauns';

  @override
  String get learningCards => 'Learning';

  @override
  String get reviewCards => 'Pienācis laiks';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Iegūt kopīgotās kavas';

  @override
  String get createDeck => 'Create deck';

  @override
  String get createFilteredDeck => 'Izveidot pielāgotu kavu';

  @override
  String get create => 'Izveidot';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Jauns nosaukums:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'Oldest reviewed first';

  @override
  String get filteredDeckOrderRandom => 'Random';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Intervals ascending';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Intervals descending';

  @override
  String get filteredDeckOrderLapses => 'Visvairāk misēkļu';

  @override
  String get filteredDeckOrderAdded => 'Added';

  @override
  String get filteredDeckOrderDue => 'Pienācis laiks';

  @override
  String get filteredDeckOrderReverseAdded => 'Reverse added';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Retrievability ascending';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Retrievability descending';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Relative overdueness';

  @override
  String get filter => 'Atlasīt';

  @override
  String get search => 'Meklēt';

  @override
  String get limitTo => 'Limit to';

  @override
  String get cardsSelectedBy => 'Cards selected by';

  @override
  String get orderAdded => 'Order added';

  @override
  String get orderDue => 'Order due';

  @override
  String get orderRandom => 'Random order';

  @override
  String get enableSecondFilter => 'Enable second filter';

  @override
  String get secondSearch => 'Second search';

  @override
  String get secondLimit => 'Second limit';

  @override
  String get options => 'Iespējas';

  @override
  String get rescheduleCards => 'Reschedule cards based on answers';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'Create this deck even if empty';

  @override
  String get build => 'Build';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Pievienot piezīmi';

  @override
  String get browseCards => 'Pārlūkot kartītes';

  @override
  String get rebuildFilteredDeck => 'Atjaunot';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Pārdēvēt kavu';

  @override
  String get createSubdeck => 'Izveidot apakškavu';

  @override
  String get deckOptions => 'Kavu iespējas';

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
      'Jaunās kārtis ignorē pārskatīšanas ierobežojumus';

  @override
  String get deckOptionsApplyAllParentLimits => 'Ierobežojumi sākas no augšas';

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
      'Atkarībā no vēlamā saglabāšanas laika tas var beigties ar liela daudzuma kartīšu laika pienākšanu, tādēļ nav ieteicams, kad pirmoreiz notiek pārslēgšanāš no SM-2.\n\nŠī iespēja ir jāizmanto piesardzīgi, jo tā pievienos jaunu pārskatīšanas ierakstu katrai kartītei un palielinās krājuma izmēru.';

  @override
  String get deckOptionsLearningStepsTitle => 'Mācību soļi';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Viena vai vairākas aizkaves, atdalītas ar atstarpēm. Pirmā aizkave tiks piemērota,\nkad jaunā kartīte tiek nospiesta poga „Vēlreiz”, un pēc noklusējuma tā ir 1 minūte.\nPoga „Labi” pāries uz nākamo soli, kas pēc noklusējuma ir 10 minūtes.\nTiklīdz visi soļi būs izieti, kartīte kļūs par pārskatāmo kartīti, un tā parādīsies\ncitā dienā. Aizkaves parasti tiek norādītas minūtēs (piem. „1 min”) vai dienās (piem. „2 d”), taču tiek atbalstītas arī stundas (piem. „1 st.”) un sekundes (piem. „30 s”).';

  @override
  String get deckOptionsLearningStepsRevert => 'Restore default learning steps';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'The graduating interval should be longer than the final learning step.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Graduating interval (Good)';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Graduating interval (Easy)';

  @override
  String get deckOptionsGraduatingIntervalRevert => 'Restore default interval';

  @override
  String get deckOptionsBurySiblingsTitle => 'Paslēpšana';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Līdzkartītes ir citas vienas piezīmes kartītes (piem., priekšējās/apvērstās kartītes\nvai citas aizpildes izdzēšanas tajā pašā tekstā).\n\nKad šī iespēja ir izslēgta, vairākas vienas piezīmes kartītes var tikt parādītas tajā pašā\ndienā. Kad iespējota, Anki automātiski *noraks* līdzkartītes, paslēpjot tās līdz nākamajai\ndienai. Šī iespēja ļauj izvēlēties, kura veida kartītes var tikt paslēptas, kad tiek atbildēts\nuz vienu no to līdzkartītēm.\n\nKad tiek izmantots V3 plānotājs, var paslēpt arī starpdienu mācīšanās kartītes. Starpdienu\nmācīšanās kartītes ir kartītes ar pašreizējo mācīšanās soli, kas ir viena vai vairākas dienas.';

  @override
  String get deckOptionsBurySiblingsRevert => 'Restore default bury settings';

  @override
  String get deckOptionsBuryNew => 'Paslēpt jaunās saistītās kārtis';

  @override
  String get deckOptionsBuryNewDescription =>
      'Hide related new cards until the next day after studying a card.';

  @override
  String get deckOptionsBuryReviews => 'Paslēpt saistītās pārskatīšanas kārtis';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Hide related review cards until the next day after studying a card.';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Paslēpt starpdienu mācīšanās kārtis';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Vai citas „mācīšanās” kārtis no tās pašas piezīmes ar intervāliem > 1 dienu tiks atliktas līdz nākamajai dienai.';

  @override
  String get deckOptionsAudioTitle => 'Audio';

  @override
  String get deckOptionsAudioRevert => 'Restore default audio settings';

  @override
  String get deckOptionsDisableAutoplay => 'Don\'t play audio automatically';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'When enabled, Anki will not play audio automatically. It can be played manually by clicking/tapping on an audio icon, or by using the Replay action.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Skip question when replaying answer';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Whether the question audio should be included when the Replay action is used while looking at the answer side of a card.';

  @override
  String get deckOptionsTimerTitle => 'Timers';

  @override
  String get deckOptionsTimerRevert => 'Restore default timer settings';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'Maximum answer seconds';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'The maximum number of seconds to record for a single review. If an answer exceeds this time (because you stepped away from the screen for example), the time taken will be recorded as the limit you have set.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki can schedule your reviews more efficiently when you keep each question short.';

  @override
  String get deckOptionsShowAnswerTimer => 'Show on-screen timer';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'On the Study screen, show a timer that counts the time you\'re taking to study each card.';

  @override
  String get deckOptionsStopTimerOnAnswer => 'Stop on-screen timer on answer';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Whether to stop the on-screen timer when the answer is revealed. This doesn\'t affect statistics.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'The Good interval should not exceed the Easy interval.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'With FSRS enabled, learning steps of one day or longer are not recommended.';

  @override
  String get deckOptionsLapsesTitle => 'misēkļi';

  @override
  String get deckOptionsRelearningSteps => 'Pārapguves soļi';

  @override
  String get deckOptionsMinimumLapseInterval => 'Minimum interval';

  @override
  String get deckOptionsLeechThreshold => 'Izsūcošo kartīšu slieksnis';

  @override
  String get deckOptionsLeechAction => 'Izsūcošo kartīšu darbība';

  @override
  String get deckOptionsLeechSuspendCard => 'Atlikt kartīti';

  @override
  String get deckOptionsLeechTagOnly => 'Tag Only';

  @override
  String get deckOptionsLapseSettingsRevert => 'Restore default lapse settings';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'When FSRS is enabled, steps of 1 day or more are not recommended.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Mazākajam pieļaujamajam misēkļu starplaikam ir jābūt vismaz tikpat ilgam kā pēdējam pārapguves solim.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Ievietošanas secība';

  @override
  String get deckOptionsNewCardOrderDue => 'Pēc kārtas (vecākais vispirms)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Pēc nejaušības';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Ar v3 grafika veidotāju labāk ir atstāt šo iestatījumu uz „Pēc kārtas”\nun pielāgot jaunās kārts apkopojuma secību.';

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
  String get deckOptionsEasyDayMonday => 'Pirmdiena';

  @override
  String get deckOptionsEasyDayTuesday => 'Otrdiena';

  @override
  String get deckOptionsEasyDayWednesday => 'Trešdiena';

  @override
  String get deckOptionsEasyDayThursday => 'Ceturtdiena';

  @override
  String get deckOptionsEasyDayFriday => 'Piektdiena';

  @override
  String get deckOptionsEasyDaySaturday => 'Sestdiena';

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
  String get deckOptionsEasyDaySunday => 'Svētdiena';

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
  String get deckOptionsFsrsPresetTab => 'Iepriekš iestatītais';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Šī kava';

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
      other: '$reviews reviews',
      one: '$reviews review',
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
  String get deckOptionsFsrsHealthCheckRetry => 'Mēģināt vēlreiz';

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
      'Nav atrasta neviena pārskatīšana. Lūgums pārbaudīt, ka šis priekšiestatījums ir piešķirts visām optimizējamajām kavām (tajā skaitā apakškavām), un mēģināt vēlreiz.';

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
  String get deckOptionsFsrsLegacyCancel => 'Atcelt';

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
      'Nav atrasta neviena pārskatīšana. Lūgums pārbaudīt, ka šis priekšiestatījums ir piešķirts visām optimizējamajām kavām (tajā skaitā apakškavām), un mēģināt vēlreiz.';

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
  String get deckWaitForAudio => 'Wait for audio';

  @override
  String get deckAutoAdvanceShowAnswer => 'Parādīt atbildi';

  @override
  String get deckAutoAdvanceShowReminder => 'Show reminder';

  @override
  String get deckAutoAdvanceBuryCard => 'Bury card';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Atbildēt vēlreiz';

  @override
  String get deckAutoAdvanceAnswerGood => 'Answer Good';

  @override
  String get deckAutoAdvanceAnswerHard => 'Answer Hard';

  @override
  String get deckOptionsDiscardTitle => 'Atmest izmaiņas?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Atmest';

  @override
  String get customStudy => 'Pielāgota mācīšanās';

  @override
  String get exportDeck => 'Izgūt kavu';

  @override
  String get exportDialogTitle => 'Izgūt kavu';

  @override
  String get exportFormat => 'Izgūšanas veidols';

  @override
  String get exportScope => 'Kavas';

  @override
  String get allDecks => 'Visas kavas';

  @override
  String get exportCollection => 'Anki krājumu pakotne';

  @override
  String get exportApkg => 'Anki kavu pakotne';

  @override
  String get exportNotes => 'Piezīmes kā vienkāršu tekstu';

  @override
  String get exportCards => 'Kartītes kā vienkāršu tekstu';

  @override
  String get export => 'Izgūt';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Ievietot';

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
  String get exportReadyTitle => 'Izguve gatava';

  @override
  String get exportSave => 'Saglabāt';

  @override
  String get exportShare => 'Kopīgot';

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
  String get includeScheduling => 'Iekļaut plānošanas informāciju';

  @override
  String get includeDeckConfigs => 'Iekļaut kavu priekšiestatījumus';

  @override
  String get includeMedia => 'Iekļaut informācijas nesējus';

  @override
  String get includeLegacy =>
      'Atbalstīt vecākas Anki versijas (lēnāk / lielākas datnes)';

  @override
  String get includeHtml => 'Iekļaut HTML un atsauces uz informācijas nesējiem';

  @override
  String get includeTags => 'Iekļaut birkas';

  @override
  String get includeDeckName => 'Iekļaut kavas nosaukumu';

  @override
  String get includeNotetypeName => 'Iekļaut piezīmju veida nosaukumu';

  @override
  String get includeGuid => 'Iekļaut neatkārtojamo identifikatoru';

  @override
  String get unbury => 'Atcelt paslēpšanu/atlikšanu';

  @override
  String get createShortcut => 'Izveidot saīsni';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Sākuma ekrāns neļauj AnkiDroid pievienot saīsnes';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Kļūda saīsnes pievienošanā: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Labot aprakstu';

  @override
  String get deckDescriptionLabel => 'Apraksts';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Deck description saved';

  @override
  String get deckDescriptionDiscardTitle => 'Atmest izmaiņas?';

  @override
  String get deckDescriptionDiscardMessage => 'Atmest izmaiņas?';

  @override
  String get deckDescriptionDiscard => 'Atmest';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Izdzēst kavu';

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
  String get browserSearchHint => 'Meklēt';

  @override
  String get browserManageColumns => 'Pārvaldīt slejas';

  @override
  String get browserColumnOptions => 'Pārvaldīt slejas';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Izslēgt sleju';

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
  String get browserHistoryAllCards => 'Visas kartītes';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'Skatīt vairāk';

  @override
  String get browserHistoryShowLess => 'Skatīt mazāk';

  @override
  String get browserHistoryClear => 'Notīrīt vēsturi';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Viss krājums';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Kavas';

  @override
  String get browserFilterNoteTypes => 'Piezīmju veidi';

  @override
  String get browserFilterTags => 'Birkas';

  @override
  String get browserFilterFlags => 'Karogi';

  @override
  String get browserFilterCardStates => 'Kartītes stāvoklis';

  @override
  String get browserFilterFlagNone => 'Nav karoga';

  @override
  String get browserFilterFlagRed => 'Sarkans';

  @override
  String get browserFilterFlagOrange => 'Oranžs';

  @override
  String get browserFilterFlagGreen => 'Zaļš';

  @override
  String get browserFilterFlagBlue => 'Zils';

  @override
  String get browserFilterFlagPink => 'Rozā';

  @override
  String get browserFilterFlagTurquoise => 'Tirkīzs';

  @override
  String get browserFilterFlagPurple => 'Violets';

  @override
  String get browserFilterCardStateNew => 'Jauns';

  @override
  String get browserFilterCardStateLearning => 'Learning';

  @override
  String get browserFilterCardStateReview => 'Pārskatīt';

  @override
  String get browserFilterCardStateBuried => 'Buried';

  @override
  String get browserFilterCardStateSuspended => 'Atliktās';

  @override
  String get browserSaveSearch => 'Saglabāt meklējumu';

  @override
  String get browserSavedSearches => 'Mani meklējumi';

  @override
  String get browserSavedSearchName => 'Pašreizējā meklējuma nosaukums';

  @override
  String get browserSavedSearchDuplicate => 'Nosaukums pastāv';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Jautājums';

  @override
  String get browserColumnAnswer => 'Atbilde';

  @override
  String get browserColumnSortField => 'Kārtošanas lauks';

  @override
  String get browserColumnDeck => 'Deck';

  @override
  String get browserColumnTags => 'Birkas';

  @override
  String get browserColumnCards => 'Kartītes';

  @override
  String get browserColumnCardType => 'Kartītes veids';

  @override
  String get browserColumnNoteType => 'Piezīmes veids';

  @override
  String get browserColumnDue => 'Pienācis laiks';

  @override
  String get browserColumnEase => 'Vienkāršība';

  @override
  String get browserColumnAverageEase => 'Average ease';

  @override
  String get browserColumnCardModified => 'Karte mainīta';

  @override
  String get browserColumnCreated => 'Izveidots/a';

  @override
  String get browserColumnNoteModified => 'Piezīme mainīta';

  @override
  String get browserColumnInterval => 'Intervāls';

  @override
  String get browserColumnAverageInterval => 'Average interval';

  @override
  String get browserColumnLapses => 'Misēkļi';

  @override
  String get browserColumnReviews => 'Pārskatīšanas';

  @override
  String get browserColumnFsrsDifficulty => 'Grūtība';

  @override
  String get browserColumnFsrsRetrievability => 'Atgūstamība';

  @override
  String get browserColumnFsrsStability => 'Noturība';

  @override
  String get browserColumnOriginalPosition => 'Vieta';

  @override
  String get browserDueFiltered => '(filtrēts)';

  @override
  String get browserNew => 'Jauns';

  @override
  String browserDueNew(int count) {
    return 'New $count';
  }

  @override
  String get browserLearning => '(mācos)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount sekunde';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count sekundes',
      one: '$count sekunde',
      zero: '$count sekunžu',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount minūte';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count minūtes',
      one: '$count minūte',
      zero: '$count minūšu',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount stunda';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count stundas',
      one: '$count stunda',
      zero: '$count stundu',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount diena';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count dienas',
      one: '$count diena',
      zero: '$count dienu',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mēnesis';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count mēneši',
      one: '$count mēnesis',
      zero: '$count mēnešu',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount gads';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count gadi',
      one: '$count gads',
      zero: '$count gadu',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Pārslēgt kartītes/piezīmes';

  @override
  String get browserModeCards => 'Kartītes';

  @override
  String get browserModeNotes => 'Piezīmes';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Mācīties';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Jautājuma laiks beidzies';

  @override
  String get reviewerAnswerReminder => 'Atbildes laiks beidzies';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Parādīt atbildi';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Ierakstīt';

  @override
  String get reviewerStopVoiceRecording => 'Apturēt';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Atskaņot';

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
  String get reviewerAgain => 'Vēlreiz';

  @override
  String get reviewerHard => 'Grūti';

  @override
  String get reviewerGood => 'Labi';

  @override
  String get reviewerEasy => 'Viegli';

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
  String get reviewerTimeboxTitle => 'Sasniegts laika logs';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps kartītes apgūtas $duration',
      one: '$reps kartīte apgūta $duration',
      zero: '$reps kartīšu apgūtas $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minūtes',
      one: '$minutes minūti',
      zero: '$minutes minūtes',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Turpināt';

  @override
  String get reviewerTimeboxFinish => 'Pabeigt';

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
  String get browserPreviewMark => 'Atzīmēt';

  @override
  String get browserPreviewFlag => 'Karogs';

  @override
  String get browserPreviewEdit => 'Labot piezīmi';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Nav karoga';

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
  String get browserPreviewPrevious => 'Atpakaļ';

  @override
  String get browserPreviewNext => 'Nākamais';

  @override
  String get browserPreviewShowAnswer => 'Parādīt atbildi';

  @override
  String get browserPreviewBackSideOnly => 'Pārslēgt tikai aizmugurējo pusi';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current no $total';
  }

  @override
  String get browserPreview => 'Priekšskatīt';

  @override
  String get browserEdit => 'Labot';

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
    return '$action atsaukts';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Atsaukt $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Atcelt atsaukšanu $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action atsaukts';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Atcelt atsaukšanu $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Atsaukt';

  @override
  String get browserRedoBulkAction => 'Atatsaukt';

  @override
  String get browserSuspend => 'Atlikt';

  @override
  String get browserBury => 'Bury';

  @override
  String get browserDelete => 'Izdzēst';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Izvēlēties attēlošanas secību';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Izvēlētas';

  @override
  String get browserSortOtherSection => 'PIeejamas';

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
  String get noteEditorTitle => 'Labot piezīmi';

  @override
  String get noteEditorAddTitle => 'Pievienot piezīmi';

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
  String get noteEditorSaving => 'Saglabā piezīmi';

  @override
  String get noteEditorSaved => 'Saved';

  @override
  String get noteEditorManageTypes => 'Pārvaldīt piezīmju veidus';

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
  String get noteEditorTags => 'Birkas';

  @override
  String get noteEditorEditTags => 'Labot birkas';

  @override
  String get noteEditorAddTag => 'Pievienot birku';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'This tag already exists';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Atlasīt birkas';

  @override
  String get noteEditorDeck => 'Deck';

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
  String get noteEditorChooseDeck => 'Atlasītā kava';

  @override
  String get noteEditorFilterDecks => 'Meklēt kavas';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Pirmais lauks ir tukšs.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Nav iespējams pievienot. Vai nu nav pievienota neviena aizklāšana, vai arī pirmais lauks ir tukšs.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Satura paslēpšana darbojas tikai satura paslēpšanas piezīmju veidā';

  @override
  String get noteEditorFieldNotCloze =>
      'Atstarpju aizpildīšanu (cloze) var izmantot tikai laukos ar „cloze:” filtru. Parasti tas ir pirmais lauks.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Gatavs';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Izdzēš kavu…';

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
  String get undoDeckDeletion => 'Atsaukt';

  @override
  String get redoDeckDeletion => 'Atatsaukt';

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
  String get undoDeckUnbury => 'Atsaukt';

  @override
  String get redoDeckUnbury => 'Atatsaukt';

  @override
  String get customStudyCardStateOrTag =>
      'Mācīties pēc kartīšu stāvokļa vai birkas';

  @override
  String get customStudyNewCardsOnly => 'Tikai jaunās kartītes';

  @override
  String get customStudyDueCardsOnly => 'Tikai paredzētās kartītes';

  @override
  String get customStudyReviewCardsRandom =>
      'Visas pārskatāmās kartītes nejaušā secībā';

  @override
  String get customStudyAllCardsRandom =>
      'Visas kartītes nejaušā secībā (nepārplānot)';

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
  String get reviewAhead => 'Pārskatīt uz priekšu';

  @override
  String get reviewAheadDays => 'Pārskatīt uz priekšu par';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Pārskatīt aizmirstās kartītes';

  @override
  String get forgottenCardsDays =>
      'Pārskatīt kartītes, kas aizmirstas pēdējā(s)';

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
  String get previewNewCards => 'Priekšskatīt jaunās kartītes';

  @override
  String get previewNewCardsDays =>
      'Priekšskatīt jaunās kartītes, kas pievienotas pēdējā(s)';

  @override
  String get increaseTodaysNewLimit =>
      'Palielināt šodienas jauno kartīšu skaitu';

  @override
  String get increaseTodaysReviewLimit =>
      'Palielināt šodienas pārskatāmo kartīšu skaitu';

  @override
  String availableNewCards(String countString) {
    return 'Pieejamās jaunās kartītes: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Pieejamās pārskatāmās kartītes: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count apakškavās)';
  }

  @override
  String get ok => 'Labi';

  @override
  String get deckPickerOk => 'Labi';

  @override
  String get customStudyNoCards =>
      'Neviena kartīte neatbilda norādītajām vērtībām.';

  @override
  String get day => 'dienas';

  @override
  String get days => 'dienām';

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
  String get fsrsSimulatorMaxInterval => 'Maximum interval (days)';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Jaunās kārtis ignorē pārskatīšanas ierobežojumus';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Atlikt izsūcošās kartītes';

  @override
  String get fsrsSimulatorLeechThreshold => 'Izsūcošo kartīšu slieksnis';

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
  String get fsrsSimulatorReviewOrder => 'Review order';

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
  String get fsrsReviewOrderDay => 'Due date';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Due date, then deck';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Deck, then due date';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Interval, shortest first';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Interval, longest first';

  @override
  String get fsrsReviewOrderEaseAscending => 'Ease, lowest first';

  @override
  String get fsrsReviewOrderEaseDescending => 'Ease, highest first';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Retrievability, lowest first';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Retrievability, highest first';

  @override
  String get fsrsReviewOrderRandom => 'Random';

  @override
  String get deckOptionsDisplayOrderTitle => 'Attēlošanas secība';

  @override
  String get deckOptionsNewGatherPriority => 'Jauno kāršu vākšanas secība';

  @override
  String get deckOptionsGatherDeck => 'Kava';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Kava, pēc tam nejaušas piezīmes';

  @override
  String get deckOptionsGatherLowestPosition => 'Augoša pozīcija';

  @override
  String get deckOptionsGatherHighestPosition => 'Dilstoša pozīcija';

  @override
  String get deckOptionsGatherRandomNotes => 'Nejaušas piezīmes';

  @override
  String get deckOptionsGatherRandomCards => 'Nejaušas kārtis';

  @override
  String get deckOptionsNewCardSortOrder => 'Jauna kāršu šķirošanas secība';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Card type, then order gathered';

  @override
  String get deckOptionsSortGather => 'Order gathered';

  @override
  String get deckOptionsSortTemplateThenRandom => 'Card type, then random';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Random note, then card type';

  @override
  String get deckOptionsSortRandom => 'Random';

  @override
  String get deckOptionsNewReviewMix => 'New/review order';

  @override
  String get deckOptionsInterdayLearningMix => 'Interday learning/review order';

  @override
  String get deckOptionsMixWithReviews => 'Mix with reviews';

  @override
  String get deckOptionsMixAfterReviews => 'Show after reviews';

  @override
  String get deckOptionsMixBeforeReviews => 'Show before reviews';

  @override
  String get deckOptionsReviewOrder => 'Review sort order';

  @override
  String get deckOptionsReviewDueDateThenRandom => 'Due date, then random';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Due date, then deck';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Deck, then due date';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Ascending intervals';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Descending intervals';

  @override
  String get deckOptionsReviewEaseAscending => 'Ascending ease';

  @override
  String get deckOptionsReviewEaseDescending => 'Descending ease';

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
  String get deckOptionsReviewRelativeOverdueness => 'Relative overdueness';

  @override
  String get deckOptionsReviewRandom => 'Random';

  @override
  String get deckOptionsReviewAdded => 'Order added';

  @override
  String get deckOptionsReviewReverseAdded => 'Latest added first';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Papildu';

  @override
  String get deckOptionsAdvancedRevert => 'Restore default advanced setting';

  @override
  String get deckOptionsCustomScheduling => 'Custom scheduling';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Ietekmē visu krājumu. Jāizmanto uz savu atbildību.';

  @override
  String get deckOptionsMaximumInterval => 'Maximum interval';

  @override
  String get deckOptionsHistoricalRetention => 'Historical retention';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Kad trūkst daļa no pārskatīšanas vēstures, FSRS ir nepieciešams aizpildīt robus. Pēc noklusējuma tas\npieņems, ka, kad tika veiktas vecās pārskatīšanas, Tu atcerējies 90% no vielas. Ja prātā tika paturēts\nvērā ņemami vairāk vai mazāk nekā 90%, šīs iespējas pielāgošana ļaus FSRS labāk novērtēt\ntrūkstošās pārskatīšanas.\n\nPārskatīšanu vēsture var būt nepilnīga divu iemeslu dēļ:\n1. jo Tu izmanto iespēju \"Neņemt vērāk kartītes, kas pārskatītas prims\";\n2. jo Tu iepriekš izdzēsi pārskatīšanas žurnālus, lai atbrīvotu vietu, vai ievietoji vielu no citas\nSRS programmas.\n\nPēdējais iemesls ir diezgan rets, tā ka, ja vien neizmanto pirmo, visdrīzāk nav nepieciešams pielāgot\nšo iespēju.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'The maximum number of days a review card will wait. When reviews have reached the limit, `Hard`, `Good` and `Easy` will all give the same delay. The shorter you set this, the greater your workload will be.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'A maximum interval less than 6 months is not recommended.';

  @override
  String get deckOptionsStartingEase => 'Starting ease';

  @override
  String get deckOptionsStartingEaseDescription =>
      'The ease multiplier new cards start with. By default, the `Good` button on a newly-learned card will delay the next review by 2.5x the previous delay.';

  @override
  String get deckOptionsEasyBonus => 'Easy bonus';

  @override
  String get deckOptionsEasyBonusDescription =>
      'An extra multiplier that is applied to a review card\'s interval when you rate it `Easy`.';

  @override
  String get deckOptionsIntervalModifier => 'Interval modifier';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'This multiplier is applied to all reviews, and minor adjustments can be used to make Anki more conservative or aggressive in its scheduling. Please see the manual before changing this option.';

  @override
  String get deckOptionsHardInterval => 'Hard interval';

  @override
  String get deckOptionsHardIntervalDescription =>
      'The multiplier applied to a review interval when answering `Hard`.';

  @override
  String get deckOptionsNewInterval => 'New interval';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Reizinātājs, kas tiek pielietots pārskatīšanas starplaikam, kad tiek atbildēts ar \"Vēlreiz\".';

  @override
  String get noteEditorSave => 'Saglabāt';

  @override
  String get noteEditorCancel => 'Atcelt';

  @override
  String get noteEditorAdd => 'Pievienot';

  @override
  String get noteEditorDone => 'Apstiprināt';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Karte';

  @override
  String get cardInfoCardId => 'Kartītes identifikators';

  @override
  String get cardInfoNoteId => 'Piezīmes identifikators';

  @override
  String get cardInfoDeck => 'Kava';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Starplaiks';

  @override
  String get cardInfoReviews => 'Pārskatīšanas';

  @override
  String get cardInfoLapses => 'Misēkļi';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Birkas';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Pievienots';

  @override
  String get cardInfoFirstReview => 'Pirmā pārskatīšana';

  @override
  String get cardInfoLatestReview => 'Pēdējā pārskatīšana';

  @override
  String get cardInfoDueDate => 'Due date';

  @override
  String get cardInfoStatsInterval => 'Starplaiks';

  @override
  String get cardInfoEase => 'Vienkāršība';

  @override
  String get cardInfoStatsReviews => 'Pārskati';

  @override
  String get cardInfoStatsLapses => 'Misēkļi';

  @override
  String get cardInfoAverageTime => 'Average answer time';

  @override
  String get cardInfoTotalTime => 'Kopējais laiks';

  @override
  String get cardInfoStatsType => 'Kartītes veids';

  @override
  String get cardInfoNotetype => 'Piezīmes veids';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Novērtējums';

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
  String get mediaCheck => 'Pārbaudīt informācijas nesējus';

  @override
  String get mediaCheckLoading => 'Pārbauda informācijas nesējus…';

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
  String get mediaCheckDeleteUnused => 'Izdzēst neizmantotos';

  @override
  String get mediaCheckConfirmTrash =>
      'Izdzēst neizmantotos informācijas nesējus?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Atjaunot izdzēstās';

  @override
  String get mediaCheckEmptyTrash => 'Iztukšot atkritni';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Trūkst birkas';

  @override
  String get mediaCheckMissingTag => 'trūkst-informācijas-nesēji';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Pārbaudīt informācijas nesējus';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Šodien';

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
  String get statisticsEaseGraph => 'Atbilžu pogas';

  @override
  String get statisticsDifficultyGraph => 'Grūtība';

  @override
  String get statisticsRetrievabilityGraph => 'Atgūstamība';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Noturība';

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
  String get statisticsRetentionFailed => 'Atteice';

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
  String get statisticsPrintAverage => 'Vidējais';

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
  String get statisticsPrintYes => 'Jā';

  @override
  String get statisticsPrintNo => 'Nē';

  @override
  String get emptyCardsTitle => 'Empty cards';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'No empty cards were found.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Izdzēst tukšās kartītes';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Deleting empty cards…';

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
