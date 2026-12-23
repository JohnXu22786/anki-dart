// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Croatian (`hr`).
class AppLocalizationsHr extends AppLocalizations {
  AppLocalizationsHr([String locale = 'hr']) : super(locale);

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
  String get reviewerBack => 'Nazad';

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
  String get collectionOpenFailed => 'Kolekcija nije otvorena';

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
  String get collectionDefaultDeck => 'Zadano';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Osnovna (i obratna kartica)';

  @override
  String get collectionBasicOptionalReversed =>
      'Osnovna (obratna kartica po volji)';

  @override
  String get collectionCloze => 'Nadopunjavanje teksta';

  @override
  String get collectionFront => 'Prednja strana';

  @override
  String get collectionBack => 'Poleđina';

  @override
  String get collectionAddReverse => 'Dodaj obratno';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Poleđina ekstra';

  @override
  String get collectionComments => 'Komentari';

  @override
  String get collectionCardOne => 'Kartica 1';

  @override
  String get collectionCardTwo => 'Kartica 2';

  @override
  String get collectionImageOcclusion => 'Prekrivanje slike';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Slika';

  @override
  String get collectionHeader => 'Zaglavlje';

  @override
  String get collectionToggleMasks => 'Uključi/isključi maske';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Postavke';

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
  String get preferencesGeneral => 'Općenito';

  @override
  String get preferencesTheme => 'Tema';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Svijetlo';

  @override
  String get preferencesThemeDark => 'Tamno';

  @override
  String get preferencesLanguage => 'Jezik';

  @override
  String get preferencesLanguageSystem => 'Jezik sustava';

  @override
  String get preferencesAccessibility => 'Pristupačnost';

  @override
  String get preferencesBrowser => 'Preglednik karata';

  @override
  String get preferencesBrowserFontSize => 'Browser font size';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Display media filenames in Browser fields';

  @override
  String get preferencesControls => 'Controls';

  @override
  String get preferencesGestures => 'Omogući geste';

  @override
  String get preferencesGesturesSummary =>
      'Gestama dodijeli radnje kao što su odgovaranje i uređivanje kartica.';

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
  String get preferencesAnswerButtonPosition => 'Pozicije gumba za odgovore';

  @override
  String get preferencesPositionTop => 'Gore';

  @override
  String get preferencesPositionBottom => 'Dolje';

  @override
  String get preferencesPositionHidden => 'Nigdje';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'Nine-point touch gestures';

  @override
  String get preferencesCornerGesturesSummary =>
      'Dozvoli dodirne geste u kutovima ekrana';

  @override
  String get preferencesSwipeSensitivity => 'Swipe sensitivity';

  @override
  String get preferencesDoubleTapTimeout => 'Vremenski interval duplog dodira';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Profili';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Dodaj profil';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Dodaj';

  @override
  String get deckPickerAdd => 'Dodaj';

  @override
  String get save => 'Spremi';

  @override
  String get cardTemplateEditorTitle => 'Vrste kartica';

  @override
  String get cardTemplate => 'Predložak';

  @override
  String get cardTemplateFrontTab => 'Question';

  @override
  String get cardTemplateBackTab => 'Answer';

  @override
  String get cardTemplateStylingTab => 'Stil';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Umetni polje';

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
  String get cardTemplateQuestion => 'Predložak prednje strane';

  @override
  String get cardTemplateAnswer => 'Predložak stražnje strane';

  @override
  String get cardTemplateCss => 'Stil';

  @override
  String get cardTemplateSaved => 'Promjene spremljene.';

  @override
  String get cardTemplateDiscardTitle => 'Odbaciti promjene?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Odbaci';

  @override
  String get editCardTemplates => 'Uredi kartice';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Otkaži';

  @override
  String get deckPickerCancel => 'Otkaži';

  @override
  String get rename => 'Preimenuj';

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
  String get close => 'Zatvori';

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
  String get deckPickerTitle => 'Špilovi';

  @override
  String get deckPickerSyncAccount => 'Sinkroniziraj račun';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Špilovi';

  @override
  String get searchDecks => 'Pretraži špilove';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Zatvori';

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
  String get addReminder => 'Dodaj podsjetnik';

  @override
  String get editReminder => 'Uredi podsjetnik za ponavljanje';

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
  String get addDeckReminder => 'Dodaj podsjetnik';

  @override
  String get addAllDecksReminder => 'Dodaj podsjetnik';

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
  String get checkDatabase => 'Provjeri bazu podataka';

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
  String get databaseCheckProgressTitle => 'Provjeri bazu podataka';

  @override
  String get databaseCheckStageIntegrity => 'Provjeravanje kolekcije...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Provjeravanje kartica...';

  @override
  String get databaseCheckStageNotes => 'Provjeravanje bilješki...';

  @override
  String get databaseCheckStageHistory => 'Provjeravanje povijesti...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'Baza podataka ponovno izgrađena i optimizirana.';

  @override
  String get databaseCheckCorrupt =>
      'Datoteka kolekcije je oštećena. Obnovite je iz automatske sigurnosne kopije.';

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
      other: 'Popravljeno $count neispravnih svojstva kartice.',
      few: 'Popravljena $count neispravna svojstva kartice.',
      one: 'Popravljeno $count neispravno svojstvo kartice.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vrijeme posljednjeg ponavljanja je dodano na $count kartica.',
      few: 'Vrijeme posljednjeg ponavljanja je dodano na $count kartice.',
      one: 'Vrijeme posljednjeg ponavljanja je dodano na $count karticu.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Izbrisano $count kartica s nedostajućom bilješkom.',
      few: 'Izbrisane $count kartice s nedostajućom bilješkom.',
      one: 'Izbrisana $count kartica s nedostajućom bilješkom.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Popravljeno $count nedostajućih špilova.',
      few: 'Popravljena $count nedostajuća špila.',
      one: 'Popravljen $count nedostajući špil.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Popravljeno $count bilješki s netočnim brojem polja.',
      few: 'Popravljene $count bilješke s netočnim brojem polja.',
      one: 'Popravljena $count bilješka s netočnim brojem polja.',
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
      other: 'Obrisano $count kartica s podvojenim predloškom.',
      few: 'Obrisane $count kartice s podvojenim predloškom.',
      one: 'Obrisana $count kartica s podvojenim predloškom.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Izbrisano $count kartica s nedostajućim predlošcima.',
      few: 'Izbrisane $count kartice s nedostajućim predlošcima.',
      one: 'Izbrisana $count kartica s nedostajućim predlošcima.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Popravljeno $count unosa o ponavljanju s neispravnim svojstvima.',
      few: 'Popravljena $count unosa o ponavljanju s neispravnim svojstvima.',
      one: 'Popravljen $count unos o ponavljanju s neispravnim svojstvima.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Popravljeno $count bilješki s neispravnim utf8 znakovima.',
      few: 'Popravljene $count bilješke s neispravnim utf8 znakovima.',
      one: 'Popravljena $count bilješka s neispravnim utf8 znakovima.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Popravljeno $count objekata s vremenskim oznakama u budućnosti.',
      few: 'Popravljena $count objekta s vremenskim oznakama u budućnosti.',
      one: 'Popravljen $count objekt s vremenskim oznakama u budućnosti.',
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
  String get statisticsDecks => 'Špilovi';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Uporabite funkciju \"Provjeri bazu podataka\" te pokušajte ponovno.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Uči';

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
  String get newCards => 'Novo';

  @override
  String get learningCards => 'Učenje';

  @override
  String get reviewCards => 'Due';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Skini dijeljene špilove';

  @override
  String get createDeck => 'Stvori špil';

  @override
  String get createFilteredDeck => 'Stvori filtriranu skupinu';

  @override
  String get create => 'Stvori';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Novi naziv:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Datumu zadnjeg viđenja (prvo starije)';

  @override
  String get filteredDeckOrderRandom => 'Nasumično';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Interval (uzlazno)';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Interval (silazno)';

  @override
  String get filteredDeckOrderLapses => 'Najčešće zaboravljene';

  @override
  String get filteredDeckOrderAdded => 'Redoslijed dodavanja';

  @override
  String get filteredDeckOrderDue => 'Due';

  @override
  String get filteredDeckOrderReverseAdded => 'Datumu dodavanja (prvo novije)';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Vjerojatnost prisjećanja (uzlazno)';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Vjerojatnost prisjećanja (silazno)';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Relative overdueness';

  @override
  String get filter => 'Filtriraj';

  @override
  String get search => 'Pretraživanje';

  @override
  String get limitTo => 'Ograniči na';

  @override
  String get cardsSelectedBy => 'kartica, odabranih po';

  @override
  String get orderAdded => 'Redoslijed dodavanja';

  @override
  String get orderDue => 'Kad su na redu (prvo najranije)';

  @override
  String get orderRandom => 'Nasumično';

  @override
  String get enableSecondFilter => 'Omogući drugi filtar';

  @override
  String get secondSearch => 'Filtar 2';

  @override
  String get secondLimit => 'Ograniči na';

  @override
  String get options => 'Options';

  @override
  String get rescheduleCards =>
      'Prerasporedi kartice na temelju mojih odgovora u ovom špilu';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Stvori/ažuriraj ovaj špil čak i ako je prazan';

  @override
  String get build => 'Izradi';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Dodaj bilješku';

  @override
  String get browseCards => 'Pretraži kartice';

  @override
  String get rebuildFilteredDeck => 'Ponovno izgradi';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Preimenuj špil';

  @override
  String get createSubdeck => 'Stvori podšpil';

  @override
  String get deckOptions => 'Opcije špila';

  @override
  String get deckOptionsNewLimit => 'Novih kartica po danu';

  @override
  String get deckOptionsReviewLimit => 'Maksimalan broj ponavljanja po danu';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Novih kartica po danu';

  @override
  String get deckOptionsReviewDeckLimit =>
      'Maksimalan broj ponavljanja po danu';

  @override
  String get deckOptionsNewTodayLimit => 'Novih kartica po danu';

  @override
  String get deckOptionsReviewTodayLimit =>
      'Maksimalan broj ponavljanja po danu';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Nove kartice ignoriraju limit ponavljanja';

  @override
  String get deckOptionsApplyAllParentLimits => 'Limiti počinju od vrha';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Željena retencija';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Ignoriraj kartice ponovljene prije';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'If set, cards reviewed before the provided date will be ignored when optimizing FSRS parameters. This can be useful if you imported someone else\'s scheduling data, or have changed the way you use the answer buttons.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Prerasporedi kartice pri promjeni';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Rescheduling adds a review entry to each affected card and may make many cards due. Use sparingly.';

  @override
  String get deckOptionsLearningStepsTitle => 'Koraci učenja';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Jedna ili više odgoda odvojenih zarezom. Prva odgoda bit će korištena kad pritisnete gumb `Ponovno` na novoj kartici i standardno je postavljena na 1 minutu. Gumb `Dobro` napreduje na sljedeći korak koji je standardno postavljen na 10 minuta. Nakon što se prođe kroz sve korake, kartica postaje kartica ponavljanja i pojavit će se neki drugi dan. Odgode su obično minute `1min` ili dani (npr. `2d`), no podržani su i sati (npr. `1h`) i sekunde (npr. `30s`).';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Vrati ovu postavku na zadanu vrijednost?';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Interval apsolviranja treba biti jednako dug ili dulji od vašeg zadnjeg koraka učenja.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Interval apsolviranja';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Interval za lagane';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Vrati ovu postavku na zadanu vrijednost?';

  @override
  String get deckOptionsBurySiblingsTitle => 'Zakapanje';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'When you study a card, related cards of these types can be hidden until the next day.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Vrati ovu postavku na zadanu vrijednost?';

  @override
  String get deckOptionsBuryNew => 'Zakopaj nove srodne kartice';

  @override
  String get deckOptionsBuryNewDescription =>
      'Zakopaj srodne nove kartice do idućeg dana';

  @override
  String get deckOptionsBuryReviews => 'Zakopaj srodne kartice ponavljanja';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Zakopaj srodne kartice ponavljanja do idućeg dana';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Zakopaj srodne kartice učenja koje prekoračuju u idući dan';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Da li će druge kartice `za učenje` od iste bilješke s intervalima većim od 1 dana biti odgođene na sljedeći dan.';

  @override
  String get deckOptionsAudioTitle => 'Zvuk';

  @override
  String get deckOptionsAudioRevert =>
      'Vrati ovu postavku na zadanu vrijednost?';

  @override
  String get deckOptionsDisableAutoplay =>
      'Isključi automatsku reprodukciju zvuka';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Kad je uključeno, Anki neće automatski reproducirati zvuk. Zvuk se može ručno reproducirati pritiskom na ikonu zvuka ili korištenjem radnje \"Ponovno reproduciraj\"';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Preskoči pitanje pri ponovnoj reprodukciji odgovora';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Da li da se uključi zvuk kad se provede radnja \"Ponovno reproduciraj\" dok se strana kartice s odgovorom.';

  @override
  String get deckOptionsTimerTitle => 'Brojači';

  @override
  String get deckOptionsTimerRevert =>
      'Vrati ovu postavku na zadanu vrijednost?';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Maksimalni broj sekundi za odgovor';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Maksimalni broj sekundi koji će se zapisati za jedno ponavljanje. Ako odgovor premaši ovo vrijeme (jer ste se, primjerice, udaljili od zaslona), vrijeme će se zapisati kao ograničenje koje ste postavili.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki može učinkovitije rasporediti vaša ponavljanja ako svako pitanje zadržite kratkim.';

  @override
  String get deckOptionsShowAnswerTimer => 'Prikaži brojač vremena';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Na ekranu za učenje prikaži brojač koji mjeri koliko dugo traje da naučite pojedinu karticu.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Zaustavi brojač na ekranu pri odgovoru';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Da li da se zaustavi brojač na ekranu kad se pokaže odgovor. Ovo ne utječe na statistiku.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Interval za lagane treba biti jednako dug ili dulji od intervala apsolviranja.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Kad je FSRS uključen, ne preporučuju se koraci od jednog dana ili dulje.';

  @override
  String get deckOptionsLapsesTitle => 'Lapses';

  @override
  String get deckOptionsRelearningSteps => 'Koraci za ponovno učenje';

  @override
  String get deckOptionsMinimumLapseInterval => 'Najmanji razmak';

  @override
  String get deckOptionsLeechThreshold => 'Prag za pijavice';

  @override
  String get deckOptionsLeechAction => 'Postupak za pijavice';

  @override
  String get deckOptionsLeechSuspendCard => 'Suspendiraj karticu';

  @override
  String get deckOptionsLeechTagOnly => 'Samo oznaka';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Vrati ovu postavku na zadanu vrijednost?';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Kad je FSRS uključen, ne preporučuju se koraci od jednog dana ili dulje.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'The minimum lapse interval should be at least as long as your final relearning step.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Poredak umetanja';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Sekvencijalno (prvo najstarije kartice)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Nasumično';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'S v3 raspoređivačem, bolje je postaviti ovu postavku na \"sekvencijalno\" i umjesto toga prilagoditi redoslijed sabiranja novih kartica.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Lakši dani';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Pon';

  @override
  String get deckOptionsEasyDayTuesday => 'Uto';

  @override
  String get deckOptionsEasyDayWednesday => 'Sri';

  @override
  String get deckOptionsEasyDayThursday => 'Čet';

  @override
  String get deckOptionsEasyDayFriday => 'Pet';

  @override
  String get deckOptionsEasyDaySaturday => 'Sub';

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
  String get deckOptionsEasyDaySunday => 'Ned';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimalno';

  @override
  String get deckOptionsEasyDayReduced => 'Smanjeno';

  @override
  String get deckOptionsEasyDayNormal => 'Normalno';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Bar jedan dan treba biti postavljen na \'Normalno\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Postojeća ponavljanja neće biti preraspoređena osim ako \'Prerasporedi kartice pri promjeni\' nije uključeno u FSRS postavkama.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Predložak';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Ovaj špil';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimiziraj sve predloške';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => 'Optimiziraj sve predloške';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Optimiziraj FSRS parametre';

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
    return '$percent% od $reviews ponavljanja';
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
    return 'Optimizacija predloška $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews ponavljanja',
      few: '$reviews ponavljanja',
      one: '$reviews ponavljanje',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Optimiziraj FSRS parametre';

  @override
  String get deckOptionsFsrsParameters => 'FSRS parametri';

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
      'Navedeni FSRS parametri nisu valjani. Ostavite ih praznima da biste koristili zadane parametre.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck => 'Provjeri zdravlje pri optimizaciji';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Pokušaj ponovno';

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
      'Trenutno se čini da su FSRS parametri optimalni.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Nijedno ponavljanje nije pronađeno. Osigurajte da je ovaj predložak dodijeljen svim špilovima (uključujući podšpilove) koje želite optimizirati, a zatim pokušajte ponovno.';

  @override
  String get deckOptionsFsrsGoodFit => 'The FSRS health check passed.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Provjera zdravlja:\nFSRS teško predviđa vaše pamćenje. Preporuke:\n\n- Suspendirajte ili preformulirajte kartice koje stalno zaboravljate.\n- Koristite gumbe za odgovor na konzistentan način. Imajte na umu da je \"Teško\" prolazna ocjena, a ne pad.\n- Razumijte prije nego pokušate zapamtiti.\n\nAko slijedite ove prijedloge, rezultati obično porastu kroz sljedećih par mjeseci.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Evaluiraj';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Otkaži';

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
      'Nijedno ponavljanje nije pronađeno. Osigurajte da je ovaj predložak dodijeljen svim špilovima (uključujući podšpilove) koje želite optimizirati, a zatim pokušajte ponovno.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Nema dovoljno povijesti ponavljanja da bi se izvela ova operacija';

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
  String get deckQuestionAction => 'Radnja nakon pitanja';

  @override
  String get deckAnswerAction => 'Radnja nakon odgovora';

  @override
  String get deckSecondsToShowQuestion => 'Trajanje prikaza pitanja (sekunde)';

  @override
  String get deckSecondsToShowAnswer => 'Trajanje prikaza odgovora (sekunde)';

  @override
  String get deckWaitForAudio => 'Čekaj zvuk';

  @override
  String get deckAutoAdvanceShowAnswer => 'Prikaži odgovor';

  @override
  String get deckAutoAdvanceShowReminder => 'Prikaži podsjetnik';

  @override
  String get deckAutoAdvanceBuryCard => 'Zakopaj karticu';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Odgovori \"Ponovno\"';

  @override
  String get deckAutoAdvanceAnswerGood => 'Odgovori \"Dobro\"';

  @override
  String get deckAutoAdvanceAnswerHard => 'Odgovori \"Teško\"';

  @override
  String get deckOptionsDiscardTitle => 'Odbaciti promjene?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Odbaci';

  @override
  String get customStudy => 'Učenje po mjeri';

  @override
  String get exportDeck => 'Izvezi skupinu';

  @override
  String get exportDialogTitle => 'Izvezi skupinu';

  @override
  String get exportFormat => 'Format za izvoz';

  @override
  String get exportScope => 'Špilovi';

  @override
  String get allDecks => 'Svi špilovi';

  @override
  String get exportCollection => 'Anki paket kolekcije';

  @override
  String get exportApkg => 'Anki paket špila';

  @override
  String get exportNotes => 'Bilješke u običnom tekstu';

  @override
  String get exportCards => 'Kartice u običnom tekstu';

  @override
  String get export => 'Izvezi';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Uvezi';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Datoteka se uvozi...';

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
  String get exportReadyTitle => 'Izvoz je spreman';

  @override
  String get exportSave => 'Spremi';

  @override
  String get exportShare => 'Podijeli';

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
  String get includeScheduling => 'Include scheduling information';

  @override
  String get includeDeckConfigs => 'Uključi predloške špilova';

  @override
  String get includeMedia => 'Uključi medijske datoteke';

  @override
  String get includeLegacy =>
      'Kompatibilnost sa starijim verzijama Ankija (sporije/veće datoteke)';

  @override
  String get includeHtml => 'Uključi HTML i reference na medije';

  @override
  String get includeTags => 'Uključi oznake';

  @override
  String get includeDeckName => 'Uključi ime špila';

  @override
  String get includeNotetypeName => 'Uključi ime vrste bilješke';

  @override
  String get includeGuid => 'Uključi jedinstveni identifikator';

  @override
  String get unbury => 'Odkopaj/Odustani od suspenzije';

  @override
  String get createShortcut => 'Kreiraj prečac';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Vaš kućni ekran ne dozvoljava da AnkiDroid stvara prečace';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Greška pri dodavanju prečaca: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Uredi opis';

  @override
  String get deckDescriptionLabel => 'Opis';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Opis ažuriran';

  @override
  String get deckDescriptionDiscardTitle => 'Odbaciti promjene?';

  @override
  String get deckDescriptionDiscardMessage => 'Odbaciti promjene?';

  @override
  String get deckDescriptionDiscard => 'Odbaci';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Obriši špil';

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
  String get browserSearchHint => 'Traži';

  @override
  String get browserManageColumns => 'Upravljaj stupcima';

  @override
  String get browserColumnOptions => 'Upravljaj stupcima';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Isključi stupac';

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
  String get browserHistoryAllCards => 'Sve kartice';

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
  String get browserHistoryClear => 'Obriši povijest';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Cijela kolekcija';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Špilovi';

  @override
  String get browserFilterNoteTypes => 'Vrste bilješki';

  @override
  String get browserFilterTags => 'Oznake';

  @override
  String get browserFilterFlags => 'Zastavice';

  @override
  String get browserFilterCardStates => 'Stanje kartice';

  @override
  String get browserFilterFlagNone => 'Bez zastavice';

  @override
  String get browserFilterFlagRed => 'Crvena';

  @override
  String get browserFilterFlagOrange => 'Narančasta';

  @override
  String get browserFilterFlagGreen => 'Zelena';

  @override
  String get browserFilterFlagBlue => 'Plava';

  @override
  String get browserFilterFlagPink => 'Ružičasta';

  @override
  String get browserFilterFlagTurquoise => 'Tirkizna';

  @override
  String get browserFilterFlagPurple => 'Ljubičasta';

  @override
  String get browserFilterCardStateNew => 'Novo';

  @override
  String get browserFilterCardStateLearning => 'Učenje';

  @override
  String get browserFilterCardStateReview => 'Ponavljanje';

  @override
  String get browserFilterCardStateBuried => 'Zakopane';

  @override
  String get browserFilterCardStateSuspended => 'Suspendirano';

  @override
  String get browserSaveSearch => 'Spremi pretraživanje';

  @override
  String get browserSavedSearches => 'Moja pretraživanja';

  @override
  String get browserSavedSearchName => 'Naziv za trenutno pretraživanje';

  @override
  String get browserSavedSearchDuplicate => 'Naziv postoji';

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
  String get browserColumnSortField => 'Polje za sortiranje';

  @override
  String get browserColumnDeck => 'Špil';

  @override
  String get browserColumnTags => 'Oznake';

  @override
  String get browserColumnCards => 'Kartice';

  @override
  String get browserColumnCardType => 'Vrsta kartice';

  @override
  String get browserColumnNoteType => 'Vrsta bilješke';

  @override
  String get browserColumnDue => 'Due';

  @override
  String get browserColumnEase => 'Lakoća';

  @override
  String get browserColumnAverageEase => 'Prosječna lakoća';

  @override
  String get browserColumnCardModified => 'Kartica promijenjena';

  @override
  String get browserColumnCreated => 'Stvoreno';

  @override
  String get browserColumnNoteModified => 'Bilješka promijenjena';

  @override
  String get browserColumnInterval => 'Interval';

  @override
  String get browserColumnAverageInterval => 'Prosječni interval';

  @override
  String get browserColumnLapses => 'Lapses';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'Teškoća';

  @override
  String get browserColumnFsrsRetrievability => 'FSRS retrievability';

  @override
  String get browserColumnFsrsStability => 'Stabilnost';

  @override
  String get browserColumnOriginalPosition => 'Pozicija';

  @override
  String get browserDueFiltered => '(filtrirano)';

  @override
  String get browserNew => 'Novo';

  @override
  String browserDueNew(int count) {
    return 'Nova #$count';
  }

  @override
  String get browserLearning => '(učenje)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount sekunda';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count sekundi',
      few: '$count sekunde',
      one: '$count sekunda',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount minuta';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count minuta',
      few: '$count minute',
      one: '$count minuta',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount sat';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count sati',
      few: '$count sata',
      one: '$count sat',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount dan';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count dana',
      few: '$count dana',
      one: '$count dan',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mjesec';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count mjeseci',
      few: '$count mjeseca',
      one: '$count mjesec',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount godina';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count godina',
      few: '$count godine',
      one: '$count godina',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Uključi/isključi kartice/bilješke';

  @override
  String get browserModeCards => 'Kartice';

  @override
  String get browserModeNotes => 'Bilješke';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Uči';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Vrijeme pitanja isteklo';

  @override
  String get reviewerAnswerReminder => 'Vrijeme odgovora isteklo';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Prikaži odgovor';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Snimi';

  @override
  String get reviewerStopVoiceRecording => 'Zaustavi';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Reproduciraj';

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
  String get reviewerAgain => 'Ponovo';

  @override
  String get reviewerHard => 'Teško';

  @override
  String get reviewerGood => 'U redu';

  @override
  String get reviewerEasy => 'Jednostavno';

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
      other: '$reps kartica učeno u $duration',
      few: '$reps kartice učene u $duration',
      one: '$reps kartica učena u $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minuta',
      few: '$minutes minute',
      one: '$minutes minuti',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Nastavi';

  @override
  String get reviewerTimeboxFinish => 'Završi';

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
  String get browserPreviewMark => 'Uključi/isključi \"markirano\"';

  @override
  String get browserPreviewFlag => 'Zastavica';

  @override
  String get browserPreviewEdit => 'Uredi bilješku';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Bez zastavice';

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
  String get browserPreviewPrevious => 'Nazad';

  @override
  String get browserPreviewNext => 'Dalje';

  @override
  String get browserPreviewShowAnswer => 'Prikaži odgovor';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current od $total';
  }

  @override
  String get browserPreview => 'Pregledaj';

  @override
  String get browserEdit => 'Uredi';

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
    return '$action poništeno';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Poništi $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Ponovi $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action poništeno';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Ponovi $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Poništi';

  @override
  String get browserRedoBulkAction => 'Ponovi';

  @override
  String get browserSuspend => 'Suspendiraj';

  @override
  String get browserBury => 'Zakopaj';

  @override
  String get browserDelete => 'Izbriši';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Odaberi redoslijed prikaza';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Aktivni';

  @override
  String get browserSortOtherSection => 'Dostupni';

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
  String get noteEditorTitle => 'Uredi bilješku';

  @override
  String get noteEditorAddTitle => 'Dodaj bilješku';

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
  String get noteEditorSaving => 'Spremanje bilješke';

  @override
  String get noteEditorSaved => 'Bilješka spremljena';

  @override
  String get noteEditorManageTypes => 'Upravljanje tipovima bilješki';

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
  String get noteEditorTags => 'Oznake';

  @override
  String get noteEditorEditTags => 'Uredi oznake';

  @override
  String get noteEditorAddTag => 'Dodaj oznaku';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'This tag already exists';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filtriraj oznake';

  @override
  String get noteEditorDeck => 'Špil';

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
  String get noteEditorNoteType => 'Tip bilješke';

  @override
  String get noteEditorChooseDeck => 'Odaberite špil';

  @override
  String get noteEditorFilterDecks => 'Pretraži špilove';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Prvo polje je prazno.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Greška pri dodavanju. Ili niste dodali nijedan prekrivajući objekt ili je prvo polje prazno.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Nadopunjavanja funkcioniraju samo na tipu bilješke na nadopunjavanje';

  @override
  String get noteEditorFieldNotCloze =>
      'Samo se u poljima s filtrom \'cloze:\' može odabrati tekst koji treba nadopuniti. To je obično prvo polje.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Gotovo';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Brisanje špila…';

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
  String get undoDeckDeletion => 'Poništi';

  @override
  String get redoDeckDeletion => 'Ponovi';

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
  String get undoDeckUnbury => 'Poništi';

  @override
  String get redoDeckUnbury => 'Ponovi';

  @override
  String get customStudyCardStateOrTag =>
      'Učenje prema stanju kartice ili oznaci';

  @override
  String get customStudyNewCardsOnly => 'Samo nove kartice';

  @override
  String get customStudyDueCardsOnly => 'Due cards only';

  @override
  String get customStudyReviewCardsRandom =>
      'Sve kartice za ponavljanje u nasumičnom redoslijedu';

  @override
  String get customStudyAllCardsRandom =>
      'Sve kartice u nasumičnom redoslijedu (ne preraspoređuj)';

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
  String get reviewAhead => 'Ponavljaj unaprijed';

  @override
  String get reviewAheadDays => 'Ponavljaj unaprijed za';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Ponavljaj zaboravljene kartice';

  @override
  String get forgottenCardsDays => 'Ponavljaj kartice zaboravljene u zadnjih';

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
  String get previewNewCards => 'Pregledaj nove kartice';

  @override
  String get previewNewCardsDays => 'Pregledaj nove kartice dodane u zadnjih';

  @override
  String get increaseTodaysNewLimit => 'Povećaj današnji limit novih kartica';

  @override
  String get increaseTodaysReviewLimit =>
      'Povećaj današnji limit kartica za ponavljanje';

  @override
  String availableNewCards(String countString) {
    return 'Dostupno novih kartica: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Dostupno kartice za ponavljanje: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count u podšpilovima)';
  }

  @override
  String get ok => 'U redu';

  @override
  String get deckPickerOk => 'U redu';

  @override
  String get customStudyNoCards =>
      'Nijedna kartica ne odgovara kriterijima koje ste naveli.';

  @override
  String get day => 'dan';

  @override
  String get days => 'dana';

  @override
  String get fsrsSimulatorTitle => 'FSRS simulator (eksperimentalno)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS simulator željene retencije (eksperimentalno)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Broj dana za simulirati';

  @override
  String get fsrsSimulatorExtraCards => 'Dodatne nove kartice za simulaciju';

  @override
  String get fsrsSimulatorDesiredRetention => 'Željena retencija';

  @override
  String get fsrsSimulatorAdvanced => 'Napredne postavke';

  @override
  String get fsrsSimulatorMaxInterval => 'Najveći razmak';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Nove kartice ignoriraju limit ponavljanja';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspendiraj pijavice';

  @override
  String get fsrsSimulatorLeechThreshold => 'Prag za pijavice';

  @override
  String get fsrsSimulatorSmooth => 'Glatki graf';

  @override
  String get fsrsSimulatorEasyDays => 'Lakši dani';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simuliraj';

  @override
  String get fsrsSimulatorClearLast => 'Očisti zadnju simulaciju';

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
  String get fsrsSimulatorRetentionAxis => 'Retencija';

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
      'Redoslijed sortiranja kartica ponavljanja';

  @override
  String get fsrsSimulatorOptimalRetention => 'Compute optimal retention';

  @override
  String get fsrsSimulatorComputeOptimalRetention => 'Compute recommendation';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteracija: $count...';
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
      'Vaša željena retencija je ispod optimalne razine. Preporučuje se povisiti je.';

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
  String get fsrsReviewOrderIntervalsAscending => 'Interval (uzlazno)';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Interval (silazno)';

  @override
  String get fsrsReviewOrderEaseAscending => 'Lakoća (uzlazno)';

  @override
  String get fsrsReviewOrderEaseDescending => 'Lakoća (silazno)';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Vjerojatnost prisjećanja (uzlazno)';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Vjerojatnost prisjećanja (silazno)';

  @override
  String get fsrsReviewOrderRandom => 'Nasumično';

  @override
  String get deckOptionsDisplayOrderTitle => 'Redoslijed prikaza';

  @override
  String get deckOptionsNewGatherPriority =>
      'Redoslijed sabiranja novih kartica';

  @override
  String get deckOptionsGatherDeck => 'Špil';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Špil, zatim nasumične bilješke';

  @override
  String get deckOptionsGatherLowestPosition => 'Pozicija (uzlazno)';

  @override
  String get deckOptionsGatherHighestPosition => 'Pozicija (silazno)';

  @override
  String get deckOptionsGatherRandomNotes => 'Nasumične bilješke';

  @override
  String get deckOptionsGatherRandomCards => 'Nasumične kartice';

  @override
  String get deckOptionsNewCardSortOrder =>
      'Redoslijed sortiranja novih kartica';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Tip kartice, zatim redoslijed sabiranja';

  @override
  String get deckOptionsSortGather => 'Redoslijed sabiranja';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Vrsta kartice, zatim nasumično';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Nasumična bilješka, zatim tip kartice';

  @override
  String get deckOptionsSortRandom => 'Nasumično';

  @override
  String get deckOptionsNewReviewMix => 'Redoslijed novih/ponavljanja';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Redoslijed učenja/ponavljanja između dana';

  @override
  String get deckOptionsMixWithReviews => 'Pomiješano s ponavljanjima';

  @override
  String get deckOptionsMixAfterReviews => 'Prikaži nakon ponavljanja';

  @override
  String get deckOptionsMixBeforeReviews => 'Prikaži prije ponavljanja';

  @override
  String get deckOptionsReviewOrder =>
      'Redoslijed sortiranja kartica ponavljanja';

  @override
  String get deckOptionsReviewDueDateThenRandom => 'Due date, then random';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Due date, then deck';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Deck, then due date';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Interval (uzlazno)';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Interval (silazno)';

  @override
  String get deckOptionsReviewEaseAscending => 'Lakoća (uzlazno)';

  @override
  String get deckOptionsReviewEaseDescending => 'Lakoća (silazno)';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Prvo lagane kartice';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => 'Prvo teške kartice';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Vjerojatnost prisjećanja (uzlazno)';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Vjerojatnost prisjećanja (silazno)';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Relative overdueness';

  @override
  String get deckOptionsReviewRandom => 'Nasumično';

  @override
  String get deckOptionsReviewAdded => 'Redoslijed dodavanja';

  @override
  String get deckOptionsReviewReverseAdded => 'Datumu dodavanja (prvo novije)';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Napredno';

  @override
  String get deckOptionsAdvancedRevert =>
      'Vrati ovu postavku na zadanu vrijednost?';

  @override
  String get deckOptionsCustomScheduling => 'Custom scheduling';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Utječe na cijelu kolekciju. Koristite na vlastitu odgovornost!';

  @override
  String get deckOptionsMaximumInterval => 'Najveći razmak';

  @override
  String get deckOptionsHistoricalRetention => 'Povijesna retencija';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Kad dio vaše povijesti ponavljanja nedostaje, FSRS mora popuniti praznine. Po zadanim postavkama, pretpostavit će da ste se sjetili 90% štiva kad ste obavljali ta stara ponavljanja. Ako je vaša stara retencija bila znatno viša ili niža od 90%, podešavanje ove postavke omogućit će da FSRS bolje aproksimira nedostajuća ponavljanja.\n\nVaša povijest ponavljanja može biti nepotpuna iz dva razloga:\n1. Jer ste koristili opciju \'ignoriraj kartice ponovljene prije\'.\n2. Jer ste prije izbrisali zapisnike ponavljanja kako biste oslobodili mjesta ili jer ste uvezli štivo iz drugog SRS programa.\n\nDrugi razlog je prilično rijedak pa ako niste koristili prethodno spomenutu opciju, vjerojatno ne morate podešavati ovu postavku.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Maksimalni broj dana koji će kartica ponavljanja čekati. Kad kartica dosegne limit, `Teško`, `Dobro` i `Lako` svi će dati istu odgodu. Što ste ovo postavili kraće, to će vaše radno opterećenje biti veće.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Ne preporučuje se maksimalni interval kraći od 6 mjeseci.';

  @override
  String get deckOptionsStartingEase => 'Početna težina';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Faktor lakoće s kojim počinju nove kartice. Standardno, gumb `Dobro` će na novo naučenoj kartici odgoditi sljedeće ponavljanje za količinu vremena koja je 2,5 puta dulja od prijašnje odgode.';

  @override
  String get deckOptionsEasyBonus => 'Bonus za \"Lako\"';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Interval na kartici ponavljanja će se pomnožiti ovim brojem kad je ocijenite s `Lako`.';

  @override
  String get deckOptionsIntervalModifier => 'Modifikator intervala';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Svi intervali ponavljanja se množe ovim brojem pa se uz male promjene nad njim Anki može podesiti da bude konzervativniji ili agresivniju u svom raspoređivanju. Pogledajte priručnik prije mijenjanja ove postavke.';

  @override
  String get deckOptionsHardInterval => 'Interval za teške';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Broj kojim se množi interval ponavljanja kad se odgovori `Teško`.';

  @override
  String get deckOptionsNewInterval => 'Novi interval';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Broj kojim se množi interval ponavljanja kad se odgovori `Ponovno`.';

  @override
  String get noteEditorSave => 'Spremi';

  @override
  String get noteEditorCancel => 'Otkaži';

  @override
  String get noteEditorAdd => 'Add';

  @override
  String get noteEditorDone => 'Potvrdi';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Kartica';

  @override
  String get cardInfoCardId => 'ID Kartice';

  @override
  String get cardInfoNoteId => 'ID Bilješke';

  @override
  String get cardInfoDeck => 'Špil';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Interval';

  @override
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => 'Lapses';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Oznake';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Dodana';

  @override
  String get cardInfoFirstReview => 'Prvo ponavljanje';

  @override
  String get cardInfoLatestReview => 'Posljednje ponavljanje';

  @override
  String get cardInfoDueDate => 'Na redu';

  @override
  String get cardInfoStatsInterval => 'Interval';

  @override
  String get cardInfoEase => 'Lakoća';

  @override
  String get cardInfoStatsReviews => 'Ponavljanja';

  @override
  String get cardInfoStatsLapses => 'Statistics lapses';

  @override
  String get cardInfoAverageTime => 'Srednje vrijeme za odgovor';

  @override
  String get cardInfoTotalTime => 'Ukupno vrijeme';

  @override
  String get cardInfoStatsType => 'Vrsta kartice';

  @override
  String get cardInfoNotetype => 'Vrsta bilješke';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Ocjena';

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
  String get mediaCheck => 'Provjeri medije';

  @override
  String get mediaCheckLoading => 'Provjera medija…';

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
  String get mediaCheckDeleteUnused => 'Izbriši nekorišteno';

  @override
  String get mediaCheckConfirmTrash =>
      'Izbrisati nekorištene medijske datoteke?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Obnovi izbrisano';

  @override
  String get mediaCheckEmptyTrash => 'Isprazni koš za smeće';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Označi nedostajuće';

  @override
  String get mediaCheckMissingTag => 'nedostaju-mediji';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Provjeri medije';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Danas';

  @override
  String get statisticsYesterday => 'Jučer';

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
  String get statisticsEaseGraph => 'Gumbi za odgovor';

  @override
  String get statisticsDifficultyGraph => 'Teškoća';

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
  String get statisticsStabilityGraph => 'Stabilnost';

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
  String get statisticsGraphDailyLoad => 'Dnevno opterećenje';

  @override
  String get statisticsGraphBacklog => 'Zaostatak';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Jučer';

  @override
  String get statisticsPeriodWeek => 'Prošli tjedan';

  @override
  String get statisticsPeriodMonth => 'Prošli mjesec';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Prošla godina';

  @override
  String get statisticsPeriodAllTime => 'Sva vremena';

  @override
  String get statisticsTypeLearning => 'Učenje';

  @override
  String get statisticsTypeRelearning => 'Ponovno učenje';

  @override
  String get statisticsTypeYoung => 'Mlade';

  @override
  String get statisticsTypeMature => 'Zrele';

  @override
  String get statisticsTypeFiltered => 'Filtrirane';

  @override
  String get statisticsHoursTotal => 'Ukupno';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Prolaz';

  @override
  String get statisticsRetentionFailed => 'Pad';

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
  String get statisticsSavePdf => 'Spremi PDF';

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
  String get statisticsPrintAverage => 'Prosjek';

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
  String get statisticsPrintYes => 'Da';

  @override
  String get statisticsPrintNo => 'Ne';

  @override
  String get emptyCardsTitle => 'Prazne kartice';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Nema praznih kartica.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Izbriši prazne kartice';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Brisanje...';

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
