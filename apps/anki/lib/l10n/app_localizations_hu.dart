// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class AppLocalizationsHu extends AppLocalizations {
  AppLocalizationsHu([String locale = 'hu']) : super(locale);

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
  String get reviewerBack => 'Előző';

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
  String get collectionOpenFailed => 'A gyűjtemény nincs megnyitva';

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
  String get collectionDefaultDeck => 'Alapértelmezett';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Alap (mindkét irányban)';

  @override
  String get collectionBasicOptionalReversed =>
      'Alap (egyik vagy mindkét irányban)';

  @override
  String get collectionCloze => 'Lyukas szöveg';

  @override
  String get collectionFront => 'Előlap';

  @override
  String get collectionBack => 'Hátsó';

  @override
  String get collectionAddReverse => 'Ellenkező irány hozzáadása';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Hátlap Extra';

  @override
  String get collectionComments => 'Megjegyzések';

  @override
  String get collectionCardOne => '1. kártya';

  @override
  String get collectionCardTwo => '2. kártya';

  @override
  String get collectionImageOcclusion => 'Kép kitakarás';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Kép';

  @override
  String get collectionHeader => 'Fejléc';

  @override
  String get collectionToggleMasks => 'Maszkok kapcsolása';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Beállítások';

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
  String get preferencesGeneral => 'Általános';

  @override
  String get preferencesTheme => 'Sablon';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Világos';

  @override
  String get preferencesThemeDark => 'Sötét';

  @override
  String get preferencesLanguage => 'Nyelv';

  @override
  String get preferencesLanguageSystem => 'Rendszer nyelvének használata';

  @override
  String get preferencesAccessibility => 'Kisegítő lehetőségek';

  @override
  String get preferencesBrowser => 'Kártya böngésző';

  @override
  String get preferencesBrowserFontSize => 'Kártya böngésző betűméretezése';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Fájlnevek megjelenítése a kártya böngészőben.';

  @override
  String get preferencesControls => 'Kezelőszervek';

  @override
  String get preferencesGestures => 'Gesztusvezérlés engedélyezése';

  @override
  String get preferencesGesturesSummary =>
      'Gesztusok hozzárendelése olyan műveletekhez, mint a kártyák megválaszolása és szerkesztése.';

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
  String get preferencesHideHardAndEasy =>
      '\'Nehéz\' és \'Könnyű\' gombok elrejtése';

  @override
  String get preferencesCenterVertically => 'Középre igazítás';

  @override
  String get preferencesAnswerButtonPosition =>
      'A válasz gombok elhelyezkedése';

  @override
  String get preferencesPositionTop => 'Oldal teteje';

  @override
  String get preferencesPositionBottom => 'Oldal alján';

  @override
  String get preferencesPositionHidden => 'Egyik sem';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'Érintési gesztusok beállítása';

  @override
  String get preferencesCornerGesturesSummary =>
      'Érintési gesztusok engedélyezése a képernyő sarkaiban';

  @override
  String get preferencesSwipeSensitivity => 'Törlés érzékenysége';

  @override
  String get preferencesDoubleTapTimeout => 'Két érintés időzítése';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Profilok';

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
  String get add => 'Hozzáadás';

  @override
  String get deckPickerAdd => 'Hozzáadás';

  @override
  String get save => 'Mentés';

  @override
  String get cardTemplateEditorTitle => 'Kártyatípusok';

  @override
  String get cardTemplate => 'Sablon';

  @override
  String get cardTemplateFrontTab => 'Kérdés';

  @override
  String get cardTemplateBackTab => 'Válasz';

  @override
  String get cardTemplateStylingTab => 'Stílus';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Mező beszúrása';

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
  String get cardTemplateQuestion => 'Előlapsablon';

  @override
  String get cardTemplateAnswer => 'Hátlapsablon';

  @override
  String get cardTemplateCss => 'Stílus';

  @override
  String get cardTemplateSaved => 'Módosítások elmentve.';

  @override
  String get cardTemplateDiscardTitle => 'Módosítások elvetése?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Elvetés';

  @override
  String get editCardTemplates => 'Kártya szerkesztése';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Mégsem';

  @override
  String get deckPickerCancel => 'Mégsem';

  @override
  String get rename => 'Átnevezés';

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
  String get close => 'Bezárás';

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
  String get deckPickerTitle => 'Paklik';

  @override
  String get deckPickerSyncAccount => 'Fiók szinkronizálása';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Paklik';

  @override
  String get searchDecks => 'Keresés a paklikban';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Bezárás';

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
  String get checkDatabase => 'Adatbázis ellenőrzése';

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
  String get databaseCheckProgressTitle => 'Adatbázis ellenőrzése';

  @override
  String get databaseCheckStageIntegrity => 'Gyűjtemény ellenőrzése...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Kártyák ellenőrzése...';

  @override
  String get databaseCheckStageNotes => 'Jegyzetek ellenőrzése...';

  @override
  String get databaseCheckStageHistory => 'Előzmények ellenőrzése...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'Adatbázis újraépítve és optimalizálva.';

  @override
  String get databaseCheckCorrupt =>
      'A gyűjtemény sérült. Állítsd vissza egy automatikus biztonsági mentésből!';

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
      other: '$count érvénytelen tulajdonságú kártya javítva.',
      one: '$count érvénytelen tulajdonságú kártya javítva.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Utolsó ismétlés hozzáadva $count kártyához',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jegyzet nélküli kártya törölve',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hiányzó pakli kijavítva.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hibás mezőszámú jegyzet kijavítva.',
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
      other: '$count duplikált sablonú kártya törölve.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sablon nélküli kártya törölve.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count érvénytelen tulajdonságokkal rendelkező áttekintési bejegyzés javítva.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count érvénytelen utf-8 karaktert tartalmazó jegyzet javítva.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jövőbeni időbélyegű objektum javítva.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statisztika';

  @override
  String get statisticsDecks => 'Paklik';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Használd az Adatbázis ellenőrzése funkciót, majd próbáld újra!';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Gyakorlás';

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
  String get newCards => 'Új';

  @override
  String get learningCards => 'Tanulás';

  @override
  String get reviewCards => 'Esedékes';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Megosztott paklik';

  @override
  String get createDeck => 'Pakli létrehozása';

  @override
  String get createFilteredDeck => 'Szűrt pakli létrehozása';

  @override
  String get create => 'Létrehoz';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Új név:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'a legrégebben látottak előre';

  @override
  String get filteredDeckOrderRandom => 'véletlenszerűen';

  @override
  String get filteredDeckOrderIntervalsAscending =>
      'időközök emelkedő sorrendjében';

  @override
  String get filteredDeckOrderIntervalsDescending =>
      'időközök csökkenő sorrendjében';

  @override
  String get filteredDeckOrderLapses => 'a legtöbb elakadás';

  @override
  String get filteredDeckOrderAdded => 'a hozzáadás sorrendjében';

  @override
  String get filteredDeckOrderDue => 'Esedékes';

  @override
  String get filteredDeckOrderReverseAdded => 'a legutóbb hozzáadottak előre';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Növekvő előhívási arány';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Csökkenő előhívási arány';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'relatív elmaradás';

  @override
  String get filter => 'Szűrő';

  @override
  String get search => 'Keresés';

  @override
  String get limitTo => 'Legfeljebb';

  @override
  String get cardsSelectedBy => 'kártya, kiválasztásuk alapja:';

  @override
  String get orderAdded => 'a hozzáadás sorrendjében';

  @override
  String get orderDue => 'esedékesség ideje szerint';

  @override
  String get orderRandom => 'véletlenszerűen';

  @override
  String get enableSecondFilter => 'A második szűrő engedélyezése';

  @override
  String get secondSearch => 'Szűrő 2';

  @override
  String get secondLimit => 'Legfeljebb';

  @override
  String get options => 'Beállítások';

  @override
  String get rescheduleCards =>
      'Kártyák átütemezése az e pakliban adott válaszaimnak megfelelően';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Pakli létrehozása/frissítése akkor is, ha üres';

  @override
  String get build => 'Létrehozás';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Jegyzet hozzáadása';

  @override
  String get browseCards => 'Kártyák átnézése';

  @override
  String get rebuildFilteredDeck => 'Újraépítés';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Pakli átnevezése';

  @override
  String get createSubdeck => 'Alcsoportok létrehozása';

  @override
  String get deckOptions => 'Pakli Beállítások';

  @override
  String get deckOptionsNewLimit => 'Napi új kártyák száma';

  @override
  String get deckOptionsReviewLimit => 'Napi maximális ismétlések száma';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Napi új kártyák száma';

  @override
  String get deckOptionsReviewDeckLimit => 'Napi maximális ismétlések száma';

  @override
  String get deckOptionsNewTodayLimit => 'Napi új kártyák száma';

  @override
  String get deckOptionsReviewTodayLimit => 'Napi maximális ismétlések száma';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Az ismétlési limitbe ne számítsanak bele az új kártyák';

  @override
  String get deckOptionsApplyAllParentLimits => 'Fentről jövő limitek';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Ideális megtartás';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Korábban ismételt kártyák figyelmen kívül hagyása';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Ha be van állítva, a megadott dátum előtt ismételt kártyákat az FSRS paraméterek optimalizálásakor figyelmen kívül hagyja.\nEz hasznos lehet, ha valaki más ütemezési adatait importáltad, vagy megváltoztattad a válaszgombok használatának módját.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange => 'Kártyák átütemezése';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'A kívánt megtartás mértékétől függően előfordulhat, hogy ettől sok kártya lesz egyszerre esedékes.\nEmiatt nem ajánlott engedélyezni, ha először váltaz SM-2-ről.\n\nÓvatosan használd ezt a beállítást, mert ez új ismétlést ad hozzá minden kártyához, és ezzel megnöveli a gyűjteményed méretét.';

  @override
  String get deckOptionsLearningStepsTitle => 'Tanulási lépések';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Egy vagy több késleltetés, szóközzel elválasztva. Amikor egy új kártyán az \"Újra\" gombra nyomsz,\naz első késleltetés lesz alkalmazva, alapértelmezés szerint 1 perc.\nA `Jó` gomb megnyomásával a következő lépésre lép, ami alapértelmezés szerint 10 perc.\nHa az összes lépést megtette, a kártya ismétlőkártyává válik, és egy\nmásik napon jelenik meg. A késleltetések jellemzően percek (pl. `1m`) vagy napok (pl. `2d`), de órák (pl. `1h`) és másodpercek (pl. `30s`) is lehetnek.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Visszaállítás alapértelmezett értékre';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Az előrelépési időköz nem lehet rövidebb az utolsó tanulási lépésnél.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Előrelépési időköz';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Könnyű válasz időköze';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Visszaállítás alapértelmezett értékre';

  @override
  String get deckOptionsBurySiblingsTitle => 'Félretevés';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'When you study a card, related cards of these types can be hidden until the next day.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Visszaállítás alapértelmezett értékre';

  @override
  String get deckOptionsBuryNew => 'Új testvérek félretevése';

  @override
  String get deckOptionsBuryNewDescription =>
      'Kapcsolódó új kártyák félretevése másnapig';

  @override
  String get deckOptionsBuryReviews => 'Ismétlő testvérek félretevése';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Kapcsolódó ismétlőkártyák félretevése másnapig';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Napközi tanulási testvérek félretevése';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Ugyanahhoz a jegyzethez tartozó, 1 napnál hosszabb időközzel rendelkező tanulókártyák másnapra halasztása.';

  @override
  String get deckOptionsAudioTitle => 'Hang';

  @override
  String get deckOptionsAudioRevert => 'Visszaállítás alapértelmezett értékre';

  @override
  String get deckOptionsDisableAutoplay =>
      'Ne játssza le automatikusan a hangot';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Ha engedélyezve van, az Anki nem játszik le automatikusan hangot.\nA hangot manuálisan lehet lejátszani a hang ikonra kattintva/tapintva, vagy az Újrajátszás művelettel.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Kérdés kihagyása a válasz újrajátszásakor';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Ne játssza le a kérdést hangját az Újrajátszás művelettel a kártya hátoldalán.';

  @override
  String get deckOptionsTimerTitle => 'Időmérő';

  @override
  String get deckOptionsTimerRevert => 'Visszaállítás alapértelmezett értékre';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Maximális válaszadási idő (mp)';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Egy ismétléssel rögzített maximális idő mésodpercben.\nHa egy válasz túllépi ezt az időt (például azért, mert eltávolodtál a képernyőtől),\naz eltelt idő helyett az itt beállított határérték kerül rögzítésre.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Az Anki hatékonyabban tudja ütemezni az ismétléseket, ha a kérdések egyenként rövidebbek.';

  @override
  String get deckOptionsShowAnswerTimer => 'Időmérés kijelzése válaszadáskor';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Az tanulási képernyőn megjelenik egy óra, ami a kártyán\neltöltött időt méri.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Időmérő megállítása a válaszoldalon';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Az időmérő leállítása, amikor a válasz kiderül.\nEz nem befolyásolja a statisztikát.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'A könnyű időköz nem lehet rövidebb az előrelépési időköznél.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Engedélyezett FSRS mellett az 1 napos vagy annál hosszabb lépések használata nem ajánlott.';

  @override
  String get deckOptionsLapsesTitle => 'elakadás';

  @override
  String get deckOptionsRelearningSteps => 'Újratanulási lépések';

  @override
  String get deckOptionsMinimumLapseInterval => 'Minimális időköz';

  @override
  String get deckOptionsLeechThreshold => 'Mumus-szavak küszöbértéke';

  @override
  String get deckOptionsLeechAction => 'Mumus-szavak kezelése';

  @override
  String get deckOptionsLeechSuspendCard => 'Kártya felfüggesztése';

  @override
  String get deckOptionsLeechTagOnly => 'Csak címke';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Visszaállítás alapértelmezett értékre';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Engedélyezett FSRS mellett az 1 napos vagy annál hosszabb lépések használata nem ajánlott.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'A minimális elakadási időköz nem lehet rövidebb az utolsó újratanulási lépésnél.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Beillesztési sorrend';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Időrendben (legrégebbi kártyák elöl)';

  @override
  String get deckOptionsNewCardOrderRandom => 'véletlenszerűen';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'A V3 ütemezővel jobb ezt időrendre állítani, és az új kártyák\nbegyűjtésének sorrendjét beállítani helyette.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Lusta napok';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'H';

  @override
  String get deckOptionsEasyDayTuesday => 'K';

  @override
  String get deckOptionsEasyDayWednesday => 'Sze';

  @override
  String get deckOptionsEasyDayThursday => 'Cs';

  @override
  String get deckOptionsEasyDayFriday => 'P';

  @override
  String get deckOptionsEasyDaySaturday => 'Szo';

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
  String get deckOptionsEasyDaySunday => 'V';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimális';

  @override
  String get deckOptionsEasyDayReduced => 'Csökkentett';

  @override
  String get deckOptionsEasyDayNormal => 'Normál';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Legalább egy napot \"Normál\"-ra kell állítani.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'A meglévő ismétlőkártyák nem lesznek átütemezve, csak ha a \"Kártyák átütemezése\" beállítás engedélyzeve van.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Előbeállítás';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Ez a pakli';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Minden előbeállítás optimalizálása';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Minden előbeállítás optimalizálása';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'FSRS paraméterek optimalizálása';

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
      other: '$reviews ismétlés $percent%-a',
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
    return 'Optimalizálás $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews ismétlés',
      one: '$reviews ismétlés',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'FSRS paraméterek optimalizálása';

  @override
  String get deckOptionsFsrsParameters => 'FSRS paraméterek';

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
      'Érvénytelen FSRS paraméterek. Alapértelmezett paraméterek használatához hagyd üresen.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Korreláció ellenőrzése optimalizálás alatt';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Újra';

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
      'Az FSRS paraméterei optimálisnak tűnnek.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Nincs ismétlés. Állítsd be ezt az előbeállítást minden paklira (és alpaklira), amit optimalizálni szeretnél, majd próbáld újra!';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Korrelációellenőrzés:\nAz FSRS jól tud alkalmazkodni a tanulásodhoz.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Korrelációellenőrzés:\nA tanulásodat nehéz előrejelezni. Javaslatok:\n\n- Függeszd fel vagy írd át azokat a kártyákat, amiket gyakran elfelejtesz!\n- Hasnzáld a válaszgombokat következetesen! Ne feledd, hogy a \"Nehéz\" is jó választ jelent.\n- Törekedj a megértésre a magolás helyett!\n\nHa követed ezeket az elveket, a teljesítményed javulására számíthatsz néhány hónapon belül.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Kiértékelés';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Mégsem';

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
      'Nincs ismétlés. Állítsd be ezt az előbeállítást minden paklira (és alpaklira), amit optimalizálni szeretnél, majd próbáld újra!';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Nincs elegendő ismétlési előzmény a művelet elvégzéséhez.';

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
  String get deckQuestionAction => 'Kérdés művelet';

  @override
  String get deckAnswerAction => 'Válasz művelet';

  @override
  String get deckSecondsToShowQuestion => 'Kérdés időtartama (mp)';

  @override
  String get deckSecondsToShowAnswer => 'Válasz időtartama (mp)';

  @override
  String get deckWaitForAudio => 'Várjon a hangra';

  @override
  String get deckAutoAdvanceShowAnswer => 'Válasz mutatása';

  @override
  String get deckAutoAdvanceShowReminder => 'Emlékeztető megjelenítése';

  @override
  String get deckAutoAdvanceBuryCard => 'Kártya félretevése';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Új válasz';

  @override
  String get deckAutoAdvanceAnswerGood => '\"Jó\" válasz';

  @override
  String get deckAutoAdvanceAnswerHard => '\"Nehéz\" válasz';

  @override
  String get deckOptionsDiscardTitle => 'Módosítások elvetése?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Elvetés';

  @override
  String get customStudy => 'Egyéni tanulás';

  @override
  String get exportDeck => 'Pakli exportálása';

  @override
  String get exportDialogTitle => 'Pakli exportálása';

  @override
  String get exportFormat => 'Exportálás formátuma';

  @override
  String get exportScope => 'Paklik';

  @override
  String get allDecks => 'Minden pakli';

  @override
  String get exportCollection => 'Anki-gyűjteménycsomag';

  @override
  String get exportApkg => 'Anki-paklicsomag';

  @override
  String get exportNotes => 'Jegyzetek formázatlan szövegként';

  @override
  String get exportCards => 'Kártyák egyszerű szövegként';

  @override
  String get export => 'Exportálás';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Importálás';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Importálás...';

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
  String get exportReadyTitle => 'Exportálás kész';

  @override
  String get exportSave => 'Mentés';

  @override
  String get exportShare => 'Megosztás';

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
  String get includeScheduling => 'Ütemezési adatokkal együtt';

  @override
  String get includeDeckConfigs => 'Pakli-előbeállításokkal együtt';

  @override
  String get includeMedia => 'Médiaállománnyal együtt';

  @override
  String get includeLegacy =>
      'Régebbi Anki-verziók támogatása (lassabb/nagyobb fájlok)';

  @override
  String get includeHtml => 'HTML-lel és médiahivatkozásokkal együtt';

  @override
  String get includeTags => 'Címkékkel együtt';

  @override
  String get includeDeckName => 'Pakli nevével együtt';

  @override
  String get includeNotetypeName => 'Jegyzettípus nevével együtt';

  @override
  String get includeGuid => 'Egyedi azonosítóval együtt';

  @override
  String get unbury => 'Félretevés/felfüggesztés megszüntetése';

  @override
  String get createShortcut => 'Kezdőképernyőre';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'A Kezdőképernyőd nem engedi AnkiDroid közvetlen elérések elhelyezését';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Hiba történt a közvetlen elérés hozzáadásakor: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Megjegyzés szerkesztése';

  @override
  String get deckDescriptionLabel => 'Megjegyzés';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Deck description saved';

  @override
  String get deckDescriptionDiscardTitle => 'Módosítások elvetése?';

  @override
  String get deckDescriptionDiscardMessage => 'Módosítások elvetése?';

  @override
  String get deckDescriptionDiscard => 'Elvetés';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Pakli törlése';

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
  String get browserSearchHint => 'Keresés';

  @override
  String get browserManageColumns => 'Oszlopok kezelése';

  @override
  String get browserColumnOptions => 'Oszlopok kezelése';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Oszlop eltávolítása';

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
  String get browserHistoryAllCards => 'Minden kártya';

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
  String get browserHistoryClear => 'Előzmények törlése';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Teljes gyűjtemény';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Paklik';

  @override
  String get browserFilterNoteTypes => 'Jegyzettípusok';

  @override
  String get browserFilterTags => 'Címkék';

  @override
  String get browserFilterFlags => 'Zászlók';

  @override
  String get browserFilterCardStates => 'Kártyaállapot';

  @override
  String get browserFilterFlagNone => 'Nincs jelölés';

  @override
  String get browserFilterFlagRed => 'Piros';

  @override
  String get browserFilterFlagOrange => 'Narancssárga';

  @override
  String get browserFilterFlagGreen => 'Zöld';

  @override
  String get browserFilterFlagBlue => 'Kék';

  @override
  String get browserFilterFlagPink => 'Rózsaszin';

  @override
  String get browserFilterFlagTurquoise => 'Türkiz';

  @override
  String get browserFilterFlagPurple => 'Lila';

  @override
  String get browserFilterCardStateNew => 'Új';

  @override
  String get browserFilterCardStateLearning => 'Tanulás';

  @override
  String get browserFilterCardStateReview => 'Ismétlés';

  @override
  String get browserFilterCardStateBuried => 'Félretéve';

  @override
  String get browserFilterCardStateSuspended => 'Felfüggesztve';

  @override
  String get browserSaveSearch => 'Keresés mentése';

  @override
  String get browserSavedSearches => 'Kereséseim';

  @override
  String get browserSavedSearchName => 'Jelenlegi keresés neve';

  @override
  String get browserSavedSearchDuplicate => 'A név már létezik';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Kérdés';

  @override
  String get browserColumnAnswer => 'Válasz';

  @override
  String get browserColumnSortField => 'Rendezési mező';

  @override
  String get browserColumnDeck => 'Pakli';

  @override
  String get browserColumnTags => 'Címkék';

  @override
  String get browserColumnCards => 'Kártyák';

  @override
  String get browserColumnCardType => 'Kártyatípus';

  @override
  String get browserColumnNoteType => 'Jegyzettípus';

  @override
  String get browserColumnDue => 'Esedékes';

  @override
  String get browserColumnEase => 'Könnyűség';

  @override
  String get browserColumnAverageEase => 'Átlagos könnyűség';

  @override
  String get browserColumnCardModified => 'Módosítva';

  @override
  String get browserColumnCreated => 'Létrehozva';

  @override
  String get browserColumnNoteModified => 'Szerkesztve';

  @override
  String get browserColumnInterval => 'Időköz';

  @override
  String get browserColumnAverageInterval => 'Átlagos időköz';

  @override
  String get browserColumnLapses => 'Elakadások';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'Nehézség';

  @override
  String get browserColumnFsrsRetrievability => 'Előhívás';

  @override
  String get browserColumnFsrsStability => 'Stabilitás';

  @override
  String get browserColumnOriginalPosition => 'Sorrendi hely';

  @override
  String get browserDueFiltered => '(szűrt)';

  @override
  String get browserNew => 'Új';

  @override
  String browserDueNew(int count) {
    return 'Új #$count';
  }

  @override
  String get browserLearning => '(tanulás)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount mp';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count mp',
      one: '$count mp',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount perc';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count perc',
      one: '$count perc',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount óra';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count óra',
      one: '$count óra',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount nap';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count nap',
      one: '$count nap',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount hónap';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count hónap',
      one: '$count hónap',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount év';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count év',
      one: '$count év',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Kártyák/jegyzetek átkapcsolása';

  @override
  String get browserModeCards => 'Kártyák';

  @override
  String get browserModeNotes => 'Jegyzetek';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Gyakorlás';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'A kérdésidő letelt';

  @override
  String get reviewerAnswerReminder => 'A válaszidő letelt';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Válasz mutatása';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Felvétel indítása';

  @override
  String get reviewerStopVoiceRecording => 'Stop voice recording';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Indítás';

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
  String get reviewerAgain => 'Újra';

  @override
  String get reviewerHard => 'Nehéz';

  @override
  String get reviewerGood => 'Jó';

  @override
  String get reviewerEasy => 'Könnyű';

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
  String get reviewerTimeboxTitle => 'A rendelkezésre álló időt elhasználtuk';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps kártyát tanultál $duration alatt',
      one: '$reps kártyát tanultál $duration alatt',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes perc',
      one: '$minutes perc',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Folytatás';

  @override
  String get reviewerTimeboxFinish => 'Befejezés';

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
  String get browserPreviewMark => 'Megjelölés átváltása';

  @override
  String get browserPreviewFlag => 'Jelölés';

  @override
  String get browserPreviewEdit => 'Jegyzet szerkesztése';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Nincs jelölés';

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
  String get browserPreviewPrevious => 'Előző';

  @override
  String get browserPreviewNext => 'Következő';

  @override
  String get browserPreviewShowAnswer => 'Válasz mutatása';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current ennyiből $total';
  }

  @override
  String get browserPreview => 'Előnézet';

  @override
  String get browserEdit => 'Szerkesztés';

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
    return '$action visszavonva';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Visszavonás: $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Mégis $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action visszavonva';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Mégis $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Visszavonás';

  @override
  String get browserRedoBulkAction => 'Mégis';

  @override
  String get browserSuspend => 'Felfüggesztés';

  @override
  String get browserBury => 'Félretevés';

  @override
  String get browserDelete => 'Töröl';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Válassz megjelenítési sorrendet';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Aktív';

  @override
  String get browserSortOtherSection => 'Elérhető';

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
  String get noteEditorTitle => 'Jegyzet szerkesztése';

  @override
  String get noteEditorAddTitle => 'Megjegyzés hozzáadása';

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
  String get noteEditorSaving => 'Jegyzet mentése';

  @override
  String get noteEditorSaved => 'Jegyzet elmentve';

  @override
  String get noteEditorManageTypes => 'Jegyzettípusok kezelése';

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
  String get noteEditorTags => 'Címkék';

  @override
  String get noteEditorEditTags => 'Címkék szerkesztése';

  @override
  String get noteEditorAddTag => 'Címke hozzáadása';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'This tag already exists';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Címkék szűrése';

  @override
  String get noteEditorDeck => 'Pakli';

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
  String get noteEditorNoteType => 'Jegyzettípus';

  @override
  String get noteEditorChooseDeck => 'Pakli kiválasztása';

  @override
  String get noteEditorFilterDecks => 'Keresés a paklikban';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Az első mező üres.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Nem lehet hozzáadni. Vagy nem adtál hozzá egyetlen fedést sem, vagy az első mező üres.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'A kitöltő törlések csak a kitöltő jegyzet típuson működnek';

  @override
  String get noteEditorFieldNotCloze =>
      'A lyukas törlés csak olyan mezőkben használható, amelyek a \'cloze:\' szűrőt használják. Ez jellemzően az első mező.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Kész';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Pakli törlése…\nKérlek, várj…';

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
  String get undoDeckDeletion => 'Visszavonás';

  @override
  String get redoDeckDeletion => 'Mégis';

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
  String get undoDeckUnbury => 'Visszavonás';

  @override
  String get redoDeckUnbury => 'Mégis';

  @override
  String get customStudyCardStateOrTag =>
      'Tanulás a kártyák állapota vagy címkéje szerint';

  @override
  String get customStudyNewCardsOnly => 'Csak az új kártyák';

  @override
  String get customStudyDueCardsOnly => 'Csak az esedékes kártyák';

  @override
  String get customStudyReviewCardsRandom =>
      'Az összes ismétlőkártya véletlenszerű sorrendben';

  @override
  String get customStudyAllCardsRandom =>
      'Az összes kártya véletlenszerű sorrendben (ne ütemezze újra)';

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
  String get reviewAhead => 'Előrehozott ismétlés';

  @override
  String get reviewAheadDays => 'Előrehozott ismétlés erre az időszakra:';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Elfelejtett kártyák ismétlése';

  @override
  String get forgottenCardsDays =>
      'Az elmúlt időszakban elfelejtett ismétlőkártyák:';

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
  String get previewNewCards => 'Új kártyák előnézete';

  @override
  String get previewNewCardsDays =>
      'Az elmúlt időszakban hozzáadott új kártyák előnézete:';

  @override
  String get increaseTodaysNewLimit => 'Új kártyák mai limitjének növelése';

  @override
  String get increaseTodaysReviewLimit =>
      'Ismétlőkártyák mai limitjének növelése';

  @override
  String availableNewCards(String countString) {
    return '$countString elérhető új kártya';
  }

  @override
  String availableReviewCards(String countString) {
    return '$countString elérhető ismétlőkártya';
  }

  @override
  String inSubdecks(int count) {
    return '($count az alpaklikban)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'A megadott feltételeknek egyetlen kártya sem felelt meg.';

  @override
  String get day => 'nap';

  @override
  String get days => 'nap';

  @override
  String get fsrsSimulatorTitle => 'FSRS szimulátor (kísérleti)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS ideális megtartás szimulátor (kísérleti)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Szimulálandó napok száma';

  @override
  String get fsrsSimulatorExtraCards => 'További új kártyák a szimulációhoz';

  @override
  String get fsrsSimulatorDesiredRetention => 'Ideális megtartás';

  @override
  String get fsrsSimulatorAdvanced => 'Haladó beállítások';

  @override
  String get fsrsSimulatorMaxInterval => 'Maximális időköz';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Az ismétlési limitbe ne számítsanak bele az új kártyák';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Mumusok felfüggesztése';

  @override
  String get fsrsSimulatorLeechThreshold => 'Mumus-szavak küszöbértéke';

  @override
  String get fsrsSimulatorSmooth => 'Grafikon kisimítása';

  @override
  String get fsrsSimulatorEasyDays => 'Lusta napok';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Szimuláció';

  @override
  String get fsrsSimulatorClearLast => 'Legutóbbi szimuláció törlése';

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
  String get fsrsSimulatorMemorized => 'Megtanult';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Megtartás';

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
  String get fsrsSimulatorReviewOrder => 'Ismétlőkártyák sorrendje';

  @override
  String get fsrsSimulatorOptimalRetention => 'Compute optimal retention';

  @override
  String get fsrsSimulatorComputeOptimalRetention => 'Compute recommendation';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return '$count. iteráció...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Minimális ajánlott megtartás: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'A kívánt megtartás túl alacsony. Érdemes megnövelni.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Nem sikerült meghatározni a minimálisan ajánlott megtartási időt.';

  @override
  String get fsrsReviewOrderDay => 'Esedékesség, majd véletlenszerű';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Esedékesség, majd pakli';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Pakli, majd esedékesség';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Növekvő időköz';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Csökkenő időköz';

  @override
  String get fsrsReviewOrderEaseAscending => 'Növekvő könnyűség';

  @override
  String get fsrsReviewOrderEaseDescending => 'Csökkenő könnyűség';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Növekvő előhívási arány';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Csökkenő előhívási arány';

  @override
  String get fsrsReviewOrderRandom => 'Véletlenszerű';

  @override
  String get deckOptionsDisplayOrderTitle => 'Megjelenítés sorrendje';

  @override
  String get deckOptionsNewGatherPriority => 'Új kártyák gyűjtésének sorrendje';

  @override
  String get deckOptionsGatherDeck => 'Pakli';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Pakli majd véletlenszerű jegyzetek';

  @override
  String get deckOptionsGatherLowestPosition => 'Növekvő sorrend';

  @override
  String get deckOptionsGatherHighestPosition => 'Csökkenő sorrend';

  @override
  String get deckOptionsGatherRandomNotes => 'Véletlenszerű jegyzetek';

  @override
  String get deckOptionsGatherRandomCards => 'Véletlenszerű Kártyák';

  @override
  String get deckOptionsNewCardSortOrder => 'Új kártyák rendezési sorrendje';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Kártya típusa, majd összegyűjtés sorrendje';

  @override
  String get deckOptionsSortGather => 'Összegyűjtés sorrendje';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Kártya típusa, majd véletlenszerű';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Véletlenszerű jegyzet, majd kártyatípus';

  @override
  String get deckOptionsSortRandom => 'Véletlenszerű';

  @override
  String get deckOptionsNewReviewMix => 'Új és ismétlőkártyák rendje';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Napközi tanulókártyák és ismétlőkártyák rendje';

  @override
  String get deckOptionsMixWithReviews => 'Ismétlőkártyákkal együtt';

  @override
  String get deckOptionsMixAfterReviews => 'Ismétlőkártyák után';

  @override
  String get deckOptionsMixBeforeReviews => 'Ismétlőkártyák előtt';

  @override
  String get deckOptionsReviewOrder => 'Ismétlőkártyák sorrendje';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Esedékesség, majd véletlenszerű';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Esedékesség, majd pakli';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Pakli, majd esedékesség';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Növekvő időköz';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Csökkenő időköz';

  @override
  String get deckOptionsReviewEaseAscending => 'Növekvő könnyűség';

  @override
  String get deckOptionsReviewEaseDescending => 'Csökkenő könnyűség';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Növekvő nehézség';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => 'Csökkenő nehézség';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Növekvő előhívási arány';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Csökkenő előhívási arány';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'relatív elmaradás';

  @override
  String get deckOptionsReviewRandom => 'Véletlenszerű';

  @override
  String get deckOptionsReviewAdded => 'a hozzáadás sorrendjében';

  @override
  String get deckOptionsReviewReverseAdded => 'a legutóbb hozzáadottak előre';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Haladó';

  @override
  String get deckOptionsAdvancedRevert =>
      'Visszaállítás alapértelmezett értékre';

  @override
  String get deckOptionsCustomScheduling => 'Egyedi ütemezés';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Az egész gyűjteményre hatással van. Csak saját felelősségre!';

  @override
  String get deckOptionsMaximumInterval => 'Maximális időköz';

  @override
  String get deckOptionsHistoricalRetention => 'Múltbeli megtartás';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Ha az ismétlési előzményeid hiányosak, az FSRS megtippeli a hiányzó értékeket. Alapértelemezés szerint\nazt feltételezi, hogy minden ismétlésnél a kártyák 90%-ára emlékeztél. Ha a valóság ettőől jelentősen eltért,\nennek a beállításnak a módosításával pontosabb közelítést kaphatsz.\n\nAz előzmények két okból lehetnek hiányosak:\n1. A \"Korábban ismételt kártyák figyelmen kívül hagyása\" beállítás engedélyezve van.\n2. Korábban törölted az előzményeket, vagy más SRS programból importáltál anyagot.\n\nAz utóbbi ritkán fordul elő, így hacsak nem engedélyezted a fent említett beállítást, ezt az értéket változatlanul hagyhatod.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Egy ismétlőkártya egymást követő megjelenéi közötti maximális időtartam napokban.\nHa egy kártya eléri ezt a a limitet, a \"Nehéz\", a \"Jó\" és a \"Könnyű\" gombok ugyanolyan késleltetést adnak.\nMinél rövidebbre ez, annál nagyobb lesz a munkaterhelés.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Nem ajánlott 6 hónapnál rövidebb maximális időközt megadni.';

  @override
  String get deckOptionsStartingEase => 'Kiindulási könnyűség';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Az új kártyák könnyűségi szorzója. Alapértelmezés szerint az újonnan megtanult kártyák\n\"Jó\" gombja a következő ismétlést az előző késleltetés 2,5-szeresével késlelteti.';

  @override
  String get deckOptionsEasyBonus => 'Könnyű válasznál adott bónusz';

  @override
  String get deckOptionsEasyBonusDescription =>
      'A \"könnyűnek\" minősített ismétlőkártyák késleltetésére alkalmazott szorzó.';

  @override
  String get deckOptionsIntervalModifier => 'Időköz módosító';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Minden ismétlésre vonatkozó szorzó. Kisebb módosításokkal\naz Anki ütemezése sűrűbbé vagy ritkábbá tehető.\nOlvasd el a kézikönyvet, mielőtt ezt az opciót megváltoztatnád!';

  @override
  String get deckOptionsHardInterval => 'Nehéz válasz időköze';

  @override
  String get deckOptionsHardIntervalDescription =>
      'A \"Nehéz\" válasz esetén az időközre alkalmazott szorzó.';

  @override
  String get deckOptionsNewInterval => 'Új időköz';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Az \"Újra\" válasz esetén az időközre alkalmazott szorzó.';

  @override
  String get noteEditorSave => 'Mentés';

  @override
  String get noteEditorCancel => 'Mégsem';

  @override
  String get noteEditorAdd => 'Add';

  @override
  String get noteEditorDone => 'Megerősít';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Kártya';

  @override
  String get cardInfoCardId => 'Kártyaazonosító';

  @override
  String get cardInfoNoteId => 'Jegyzetazonosító';

  @override
  String get cardInfoDeck => 'Pakli';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Időköz';

  @override
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => 'Elakadások';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Címkék';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Hozzáadva';

  @override
  String get cardInfoFirstReview => 'Első ismétlés';

  @override
  String get cardInfoLatestReview => 'Legutóbbi ismétlés';

  @override
  String get cardInfoDueDate => 'Esedékes';

  @override
  String get cardInfoStatsInterval => 'Időköz';

  @override
  String get cardInfoEase => 'Könnyűség';

  @override
  String get cardInfoStatsReviews => 'Ismétlések';

  @override
  String get cardInfoStatsLapses => 'Elakadások';

  @override
  String get cardInfoAverageTime => 'Átlagos válaszadási idő';

  @override
  String get cardInfoTotalTime => 'Időráfordítás összesen';

  @override
  String get cardInfoStatsType => 'Kártyatípus';

  @override
  String get cardInfoNotetype => 'Jegyzettípus';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Értékelés';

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
  String get mediaCheck => 'Média ellenőrzése';

  @override
  String get mediaCheckLoading => 'Média ellenőrzése…';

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
  String get mediaCheckDeleteUnused => 'Törölje a nem használtat';

  @override
  String get mediaCheckConfirmTrash =>
      'Törlöd a nem használt médiaállományokat?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Törölt fájlok visszaállítása';

  @override
  String get mediaCheckEmptyTrash => 'Lomtár ürítése';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Hiányos jegyzetek felcímkézése';

  @override
  String get mediaCheckMissingTag => 'hiányzó-média';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Média ellenőrzése';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Ma';

  @override
  String get statisticsYesterday => 'Tegnap';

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
  String get statisticsEaseGraph => 'Válasz gombok';

  @override
  String get statisticsDifficultyGraph => 'Nehézség';

  @override
  String get statisticsRetrievabilityGraph => 'Előhívás';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Stabilitás';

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
  String get statisticsGraphDailyLoad => 'Várható terhelés';

  @override
  String get statisticsGraphBacklog => 'Hátralék';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Tegnap';

  @override
  String get statisticsPeriodWeek => 'Az elmúlt héten';

  @override
  String get statisticsPeriodMonth => 'Az elmúlt hónapban';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Az elmúlt évben';

  @override
  String get statisticsPeriodAllTime => 'Kezdetektől';

  @override
  String get statisticsTypeLearning => 'Tanulás';

  @override
  String get statisticsTypeRelearning => 'Újratanulás';

  @override
  String get statisticsTypeYoung => 'Friss';

  @override
  String get statisticsTypeMature => 'Veterán';

  @override
  String get statisticsTypeFiltered => 'Szűrt';

  @override
  String get statisticsHoursTotal => 'Összesen';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Helyes válasz';

  @override
  String get statisticsRetentionFailed => 'Rossz válasz';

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
  String get statisticsSavePdf => 'Mentés PDF-ként';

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
  String get statisticsPrintAverage => 'Átlag';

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
  String get statisticsPrintYes => 'Igen';

  @override
  String get statisticsPrintNo => 'Nem';

  @override
  String get emptyCardsTitle => 'Üres kártyák';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Nincs üres kártya';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Üres kártyák törlése';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Törlés...';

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
