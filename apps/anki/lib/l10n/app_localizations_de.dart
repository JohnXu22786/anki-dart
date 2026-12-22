// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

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
  String get reviewerBack => 'Zurück';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'Los geht’s';

  @override
  String get tryAgain => 'Versuche es noch einmal';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'Sammlung nicht geöffnet';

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
  String get collectionDefaultDeck => 'Standard';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Einfach (und die umgekehrte Richtung)';

  @override
  String get collectionBasicOptionalReversed =>
      'Einfach (und wahlweise die umgekehrte Richtung)';

  @override
  String get collectionCloze => 'Lückentext';

  @override
  String get collectionFront => 'Vorderseite';

  @override
  String get collectionBack => 'Rückseite';

  @override
  String get collectionAddReverse => 'Umgekehrte Richtung hinzufügen';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Rückseite Extra';

  @override
  String get collectionComments => 'Kommentare';

  @override
  String get collectionCardOne => 'Karte 1';

  @override
  String get collectionCardTwo => 'Karte 2';

  @override
  String get collectionImageOcclusion => 'Bildverdeckung';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Bild';

  @override
  String get collectionHeader => 'Kopfzeile';

  @override
  String get collectionToggleMasks => 'Verdeckungen ein-/ausschalten';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Einstellungen';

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
  String get preferencesGeneral => 'Allgemein';

  @override
  String get preferencesTheme => 'Design';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Hell';

  @override
  String get preferencesThemeDark => 'Dunkel';

  @override
  String get preferencesLanguage => 'Sprache';

  @override
  String get preferencesLanguageSystem => 'Systemsprache';

  @override
  String get preferencesAccessibility => 'Bedienungshilfen';

  @override
  String get preferencesBrowser => 'Kartenübersicht';

  @override
  String get preferencesBrowserFontSize =>
      'Schriftskalierung in der Kartenübersicht';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Dateinamen in der Kartenübersicht anzeigen';

  @override
  String get preferencesControls => 'Steuerung';

  @override
  String get preferencesGestures => 'Gesten aktivieren';

  @override
  String get preferencesGesturesSummary =>
      'Weise Aktionen, wie zum Beispiel Beantworten oder Bearbeiten der Karten, Gesten zu.';

  @override
  String get preferencesReviewer => 'Lernbildschirm';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Antwortfeld anzeigen';

  @override
  String get preferencesHideHardAndEasy =>
      '‘Schwer’- und ‘Leicht’-Tasten ausblenden';

  @override
  String get preferencesCenterVertically => 'Zentriert';

  @override
  String get preferencesAnswerButtonPosition =>
      'Position der Antwortschaltflächen';

  @override
  String get preferencesPositionTop => 'Oben';

  @override
  String get preferencesPositionBottom => 'Unten';

  @override
  String get preferencesPositionHidden => 'Keine';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9-Punkt-Berührung';

  @override
  String get preferencesCornerGesturesSummary =>
      'Berührungsgesten in Bildschirmecken erlauben';

  @override
  String get preferencesSwipeSensitivity => 'Wischempfindlichkeit';

  @override
  String get preferencesDoubleTapTimeout => 'Zeitintervall für Doppeltippen';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Benutzerprofile';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Profil hinzufügen';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Hinzufügen';

  @override
  String get deckPickerAdd => 'Hinzufügen';

  @override
  String get save => 'Speichern';

  @override
  String get cardTemplateEditorTitle => 'Kartentypen';

  @override
  String get cardTemplate => 'Vorlage';

  @override
  String get cardTemplateFrontTab => 'Frage';

  @override
  String get cardTemplateBackTab => 'Antwort';

  @override
  String get cardTemplateStylingTab => 'Stil';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Feld einfügen';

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
  String get cardTemplateQuestion => 'Vorlage für Vorderseite';

  @override
  String get cardTemplateAnswer => 'Vorlage für Rückseite';

  @override
  String get cardTemplateCss => 'Stil';

  @override
  String get cardTemplateSaved => 'Änderungen gespeichert.';

  @override
  String get cardTemplateDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Verwerfen';

  @override
  String get editCardTemplates => 'Karten bearbeiten';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get deckPickerCancel => 'Abbrechen';

  @override
  String get rename => 'Umbenennen';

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
  String get close => 'Schließen';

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
  String get deckPickerTitle => 'Stapelübersicht';

  @override
  String get deckPickerSyncAccount => 'Synchronisierungskonto';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Stapelübersicht';

  @override
  String get searchDecks => 'Stapel durchsuchen';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Schließen';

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
  String get addReminder => 'Erinnerung hinzufügen';

  @override
  String get editReminder => 'Eine Bewertungserinnerung editieren';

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
  String get addDeckReminder => 'Erinnerung hinzufügen';

  @override
  String get addAllDecksReminder => 'Erinnerung hinzufügen';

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
  String get checkDatabase => 'Datenbank überprüfen';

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
  String get databaseCheckProgressTitle => 'Datenbank überprüfen';

  @override
  String get databaseCheckStageIntegrity => 'Sammlung wird überprüft …';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Karten werden überprüft …';

  @override
  String get databaseCheckStageNotes => 'Notizen werden überprüft …';

  @override
  String get databaseCheckStageHistory => 'Verlauf wird überprüft …';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'Datenbank neu generiert und optimiert.';

  @override
  String get databaseCheckCorrupt =>
      'Die Sammlung ist beschädigt. Bitte führen Sie eine Wiederherstellung aus einer Sicherungskopie durch.';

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
      other: 'Ungültige Eigenschaften bei $count Karten korrigiert.',
      one: 'Ungültige Eigenschaften bei $count Karte korrigiert.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Das Datum der letzten Wiederholung wurde bei $count Karten für die direkte Abfrage verfügbar gemacht.',
      one:
          'Das Datum der letzten Wiederholung wurde bei $count Karte für die direkte Abfrage verfügbar gemacht.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten ohne zugehörige Notiz wurden gelöscht.',
      one: '$count Karte ohne zugehörige Notiz wurde gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fehlende Stapel wurden repariert.',
      one: '$count fehlender Stapel wurde repariert.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen mit falscher Anzahl von Feldern wurden gelöscht.',
      one: '$count Notiz mit falscher Anzahl von Feldern wurde gelöscht.',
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
      other: '$count Karten mit doppelt vorhandener Vorlage wurden gelöscht.',
      one: '$count Karte mit doppelt vorhandener Vorlage wurde gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten ohne Vorlage wurden gelöscht.',
      one: '$count Karte ohne Vorlage wurde gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Wiederholungseinträge mit ungültigen Eigenschaften wurden repariert.',
      one:
          '$count Wiederholungseintrag mit ungültigen Eigenschaften wurde repariert.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen mit ungültigen UTF-8-Zeichen wurden repariert.',
      one: '$count Notiz mit ungültigen UTF-8-Zeichen wurden repariert.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Objekten mit Zeitstempel in der Zukunft wurden repariert.',
      one: '$count Objekt mit Zeitstempel in der Zukunft wurde repariert.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statistik';

  @override
  String get statisticsDecks => 'Stapelübersicht';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Bitte nutzen Sie die Aktion „Datenbank überprüfen“ und versuchen Sie es anschließend erneut.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Lernen';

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
  String get newCards => 'Neue';

  @override
  String get learningCards => 'Lernen';

  @override
  String get reviewCards => 'Fällige';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Öffentlichen Stapel hinzufügen';

  @override
  String get createDeck => 'Stapel erstellen';

  @override
  String get createFilteredDeck => 'Gefilterten Stapel erstellen';

  @override
  String get create => 'Erstellen';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Neuer Name:';

  @override
  String get deckNameExists => 'Name existiert bereits';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Datum der letzten Wiederholung (älteste zuerst)';

  @override
  String get filteredDeckOrderRandom => 'Zufall';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Intervall (aufsteigend)';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Intervall (absteigend)';

  @override
  String get filteredDeckOrderLapses => 'Fehlversuche (häufigste zuerst)';

  @override
  String get filteredDeckOrderAdded => 'Erstelldatum (älteste zuerst)';

  @override
  String get filteredDeckOrderDue => 'Fällige';

  @override
  String get filteredDeckOrderReverseAdded => 'Erstelldatum (neueste zuerst)';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Abrufbarkeit (aufsteigend)';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Abrufbarkeit (absteigend)';

  @override
  String get filteredDeckOrderRelativeOverdueness =>
      'Überfällig relativ zum Intervall';

  @override
  String get filter => 'Filter';

  @override
  String get search => 'Suche';

  @override
  String get limitTo => 'Beschränken auf';

  @override
  String get cardsSelectedBy => 'Karten, ausgewählt nach';

  @override
  String get orderAdded => 'Erstelldatum (älteste zuerst)';

  @override
  String get orderDue => 'Fälligkeitsdatum (älteste zuerst)';

  @override
  String get orderRandom => 'Zufall';

  @override
  String get enableSecondFilter => 'Zweiten Filter aktivieren';

  @override
  String get secondSearch => 'Filter 2';

  @override
  String get secondLimit => 'Beschränken auf';

  @override
  String get options => 'Einstellungen';

  @override
  String get rescheduleCards =>
      'Karten basierend auf meinen Antworten in diesem Stapel umplanen';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Diesen Stapel auch erstellen/aktualisieren, wenn er leer ist';

  @override
  String get build => 'Erstellen';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Notiz hinzufügen';

  @override
  String get browseCards => 'Karten durchsuchen';

  @override
  String get rebuildFilteredDeck => 'Neu erstellen';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Stapel umbenennen';

  @override
  String get createSubdeck => 'Unterstapel erstellen';

  @override
  String get deckOptions => 'Stapelprofile';

  @override
  String get deckOptionsNewLimit => 'Tageshöchstwert für neue Karten';

  @override
  String get deckOptionsReviewLimit =>
      'Tageshöchstwert für Wiederholungskarten';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Tageshöchstwert für neue Karten';

  @override
  String get deckOptionsReviewDeckLimit =>
      'Tageshöchstwert für Wiederholungskarten';

  @override
  String get deckOptionsNewTodayLimit => 'Tageshöchstwert für neue Karten';

  @override
  String get deckOptionsReviewTodayLimit =>
      'Tageshöchstwert für Wiederholungskarten';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Neue Karten ignorieren den Tageshöchstwert für Wiederholungskarten';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'Tageshöchstwerte gelten auch für Unterstapel';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Gewünschte Erinnerungsquote';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Wiederholungen vor diesem Datum ignorieren';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Karten, die vor dem angegebenen Datum wiederholt wurden, werden bei der Optimierung der FSRS-Parameter ignoriert. Dies kann hilfreich sein, wenn Sie die Zeitplanung von jemand anderem importiert haben oder die Art und Weise, wie Sie die Bewertungsknöpfe verwenden, geändert haben.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Bei Änderungen alle Karten umplanen';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Je nach gewünschter Erinnerungsquote kann diese Einstellung dazu führen, dass viele Karten sofort fällig werden. Daher ist sie nicht zu empfehlen, wenn Sie gerade von SM-2 zu FSRS wechseln.\n\nVerwenden Sie diese Einstellung mit Bedacht, da sie bei jeder Karte einen zusätzlichen Wiederholungseintrag erzeugt und den benötigten Speicherplatz erhöht.';

  @override
  String get deckOptionsLearningStepsTitle => 'Lernstufen';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Ein oder mehrere Intervalle, durch Leerzeichen getrennt. Der Standardwert ist `1m 10m`. Das erste Intervall (1 Minute) wird benutzt, wenn Sie bei einer neuen Karte „Nochmal“ drücken. „Gut“ lässt die Karte voranschreiten. Das Intervall beträgt dann 10 Minuten. Nach Abschluss aller Lernstufen wird die Karte zur Wiederholungskarte und erscheint erst wieder an einem späteren Tag. Intervalle können in Sekunden (`30s`), Minuten (`5m`), Stunden (`1h`) oder Tagen (`2d`) angegeben werden.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Diese Einstellung auf den Standardwert zurücksetzen.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Das Aufstiegsintervall sollte mindestens so lang sein wie die abschließende Lernstufe.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Aufstiegsintervall (Tage)';

  @override
  String get deckOptionsGraduatingIntervalEasy =>
      'Intervall für einfache Karten (Tage)';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Diese Einstellung auf den Standardwert zurücksetzen.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Aufschieben';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Geschwisterkarten sind andere Karten derselben Notiz (z. B. Karten in umgekehrter Abfragerichtung oder Lückentextkarten zum gleichen Inhalt).\n\nIst diese Einstellung deaktiviert, können mehrere Karten derselben Notiz am selben Tag angezeigt werden. Bei aktivierter Einstellung wird Anki Geschwisterkarten automatisch bis zum nächsten Tag *aufschieben*. Zudem können Sie festlegen, welche Arten von Karten aufgeschoben werden sollen, wenn Sie eine ihrer Geschwisterkarten sehen.\n\nMit dem V3-Zeitplaner werden auch Karten mit dem Status „tagesübergreifendes Lernen“ aufgeschoben. Dabei handelt es sich um Karten, deren aktuelle Lernstufe ein oder mehrere Tage umfasst.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Diese Einstellung auf den Standardwert zurücksetzen.';

  @override
  String get deckOptionsBuryNew =>
      'Geschwisterkarten mit Status „Neu“ aufschieben';

  @override
  String get deckOptionsBuryNewDescription =>
      'Geschwisterkarten mit Status „Neu“ bis zum nächsten Tag aufschieben';

  @override
  String get deckOptionsBuryReviews =>
      'Geschwisterkarten mit Status „Wiederholung“ aufschieben';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Geschwisterkarten mit Status „Wiederholung“ bis zum nächsten Tag aufschieben';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Geschwisterkarten mit Status „Tagesübergreifendes Lernen“ aufschieben';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Ob andere `Lern`karten derselben Notiz mit einem Intervall von mehr als einem Tag auf den nächsten Tag aufgeschoben werden.';

  @override
  String get deckOptionsAudioTitle => 'Audio';

  @override
  String get deckOptionsAudioRevert =>
      'Diese Einstellung auf den Standardwert zurücksetzen.';

  @override
  String get deckOptionsDisableAutoplay => 'Audio nicht automatisch abspielen';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Wenn aktiviert, wird Anki die Audiodateien nicht automatisch abspielen. Sie können sie jedoch manuell abspielen, indem Sie auf das Audio-Symbol klicken/tippen oder die Aktion „Erneut abspielen“ verwenden.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Beim erneuten Abspielen der Antwort die Frage nicht abspielen';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Ob auch das Audio auf der Frageseite abgespielt werden soll, wenn die Aktion „Erneut abspielen“ ausgelöst wird, während bereits die Antwortseite einer Karte angezeigt wird.';

  @override
  String get deckOptionsTimerTitle => 'Timer';

  @override
  String get deckOptionsTimerRevert =>
      'Diese Einstellung auf den Standardwert zurücksetzen.';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Ignoriere Antwortzeiten länger als (Sekunden)';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Die maximale Zeit, die für eine einzelne Wiederholung in der Statistik erfasst wird. Wenn die tatsächliche Antwortzeit diesen Wert überschreitet (z. B. weil Sie den Bildschirm verlassen haben), wird statt der tatsächlichen Zeit die eingestellte maximale Antwortzeit in der Statistik gespeichert.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Die Zeitplanung funktioniert besser, wenn die Antwortzeit kürzer ist.';

  @override
  String get deckOptionsShowAnswerTimer => 'Bildschirm-Timer anzeigen';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Beim Lernbildschirm einen Bildschirm-Timer anzeigen, welcher die Zeit zählt, die Sie zum Lernen einer Karte benötigen.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Bildschirm-Timer pausieren, während die Antwort aufgedeckt ist';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Ob der Bildschirm-Timer angehalten werden soll, wenn die Antwort aufgedeckt wird. Wirkt sich nicht auf die Statistiken aus.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Das Intervall für einfache Karten sollte mindestens so lang sein wie das Aufstiegsintervall.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Wenn FSRS aktiviert ist, sind Lernstufen von 1 Tag oder mehr nicht empfohlen.';

  @override
  String get deckOptionsLapsesTitle => 'Fehlversuche';

  @override
  String get deckOptionsRelearningSteps => 'Lernstufen für das Wiedererlernen';

  @override
  String get deckOptionsMinimumLapseInterval => 'Mindestintervall';

  @override
  String get deckOptionsLeechThreshold =>
      'Schwellenwert Lernbremse (Fehlversuche)';

  @override
  String get deckOptionsLeechAction => 'Aktion bei Lernbremsen';

  @override
  String get deckOptionsLeechSuspendCard => 'Karte dauerhaft ausschließen';

  @override
  String get deckOptionsLeechTagOnly => 'Nur verschlagworten';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Diese Einstellung auf den Standardwert zurücksetzen.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Wenn FSRS aktiviert ist, sind Lernstufen von 1 Tag oder mehr nicht empfohlen.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Das Mindestintervall sollte mindestens so lang sein wie die abschließende Lernstufe für das Wiedererlernen.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Positionsnummer';

  @override
  String get deckOptionsNewCardOrderDue => 'Fortlaufend';

  @override
  String get deckOptionsNewCardOrderRandom => 'Zufällig';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Es wird empfohlen, diese Einstellung auf „Der Reihe nach“ zu belassen und stattdessen die Reihenfolge für das Einsammeln neuer Karten anzupassen.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Tage mit weniger Wiederholungen';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Mo.';

  @override
  String get deckOptionsEasyDayTuesday => 'Di.';

  @override
  String get deckOptionsEasyDayWednesday => 'Mi.';

  @override
  String get deckOptionsEasyDayThursday => 'Do.';

  @override
  String get deckOptionsEasyDayFriday => 'Fr.';

  @override
  String get deckOptionsEasyDaySaturday => 'Sa.';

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
  String get deckOptionsEasyDaySunday => 'So.';

  @override
  String get deckOptionsEasyDayMinimum => 'Mini­mum';

  @override
  String get deckOptionsEasyDayReduced => 'Redu­ziert';

  @override
  String get deckOptionsEasyDayNormal => 'Nor­mal';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Mindestens ein Tag sollte auf „Nor­mal“ eingestellt sein.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Bereits vorhandene Wiederholungen werden nicht umgeplant, außer \"Bei Änderungen alle Karten umplanen\" ist in den FSRS-Einstellungen aktiviert.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Vorgabe';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Dieser Stapel';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Alle Stapelprofile optimieren';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Alle Stapelprofile optimieren';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Optimierung von FSRS-Parametern';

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
      other: '$percent% von $reviews Wiederholungen',
      one: '$percent% von $reviews Wiederholung',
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
    return 'Optimiere Stapelprofil $current/$total …';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews Wiederholungen',
      one: '$reviews Wiederholung',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Optimierung von FSRS-Parametern';

  @override
  String get deckOptionsFsrsParameters => 'FSRS-Parameter';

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
      'Die angegebenen FSRS-Parameter sind ungültig. Lassen Sie das Feld leer, um die Standardparameter zu verwenden.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Beim Optimieren zusätzlich prüfen, ob sich FSRS gut an Ihr Gedächtnis angepasst hat';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Erneut versuchen';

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
      'Die FSRS-Parameter sind bereits optimal.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Keine Wiederholungen gefunden. Bitte prüfen Sie, ob dieses Stapelprofil allen Stapeln und Unterstapeln zugewiesen ist, die Sie optimieren möchten und versuchen Sie es anschließend erneut.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'FSRS hat sich gut an Ihr Gedächtnis angepasst.';

  @override
  String get deckOptionsFsrsBadFit =>
      'FSRS hat Schwierigkeiten, sich an Ihr Gedächtnis anzupassen. Empfehlungen:\n\n- Formulieren Sie Lernbremsen um oder schließen Sie sie aus.\n- Nutzen Sie die Antworttasten stets auf die gleiche Weise. Denken Sie daran: Nur „Nochmal“ gilt als Fehlversuch – „Schwer“, „Gut“ und „Einfach“ gelten alle als bestanden.\n- Wiederholen Sie Inhalte erst mit Anki, nachdem Sie sie verstanden haben.\n\nWenn Sie diese Empfehlungen umsetzen, wird sich FSRS im Laufe der nächsten Monate besser an Ihr Gedächtnis anpassen.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Evaluieren';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Abbrechen';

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
      'Keine Wiederholungen gefunden. Bitte prüfen Sie, ob dieses Stapelprofil allen Stapeln und Unterstapeln zugewiesen ist, die Sie optimieren möchten und versuchen Sie es anschließend erneut.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Zu wenige Wiederholungen um diese Aktion durchzuführen.';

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
  String get deckQuestionAction => 'Frageaktion';

  @override
  String get deckAnswerAction => 'Antwortaktion';

  @override
  String get deckSecondsToShowQuestion => 'Anzeigedauer der Frage (Sekunden)';

  @override
  String get deckSecondsToShowAnswer => 'Anzeigedauer der Antwort (Sekunden)';

  @override
  String get deckWaitForAudio => 'Auf Audio warten';

  @override
  String get deckAutoAdvanceShowAnswer => 'Antwort anzeigen';

  @override
  String get deckAutoAdvanceShowReminder => 'Erinnerung anzeigen';

  @override
  String get deckAutoAdvanceBuryCard => 'Karte bis morgen aufschieben';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Mit „Nochmal“ bewerten';

  @override
  String get deckAutoAdvanceAnswerGood => 'Mit „Gut“ bewerten';

  @override
  String get deckAutoAdvanceAnswerHard => 'Mit „Schwer“ bewerten';

  @override
  String get deckOptionsDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Verwerfen';

  @override
  String get customStudy => 'Benutzerdefiniertes Lernen';

  @override
  String get exportDeck => 'Stapel exportieren';

  @override
  String get exportDialogTitle => 'Stapel exportieren';

  @override
  String get exportFormat => 'Exportformat';

  @override
  String get exportScope => 'Stapelübersicht';

  @override
  String get allDecks => 'Alle Stapel';

  @override
  String get exportCollection => 'Anki-Sammlungspaket';

  @override
  String get exportApkg => 'Anki-Stapelpaket';

  @override
  String get exportNotes => 'Notizen als einfache Textdatei';

  @override
  String get exportCards => 'Karten als einfache Textdatei';

  @override
  String get export => 'Exportieren';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Importieren';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Datei wird importiert …';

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
  String get exportReadyTitle => 'Export bereit';

  @override
  String get exportSave => 'Speichern';

  @override
  String get exportShare => 'Teilen';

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
  String get includeScheduling =>
      'Einschließlich Zeitplanung (u.a. Fälligkeit von Karten)';

  @override
  String get includeDeckConfigs => 'Einschließlich Stapelprofile';

  @override
  String get includeMedia => 'Einschließlich Medien';

  @override
  String get includeLegacy =>
      'Unterstütze ältere Anki-Versionen (langsamere/größere Dateien)';

  @override
  String get includeHtml =>
      'Einschließlich HTML und Verweise auf Mediendateien';

  @override
  String get includeTags => 'Schlagwörter einschließen';

  @override
  String get includeDeckName => 'Stapelname einbeziehen';

  @override
  String get includeNotetypeName => 'Notiztypnamen einbeziehen';

  @override
  String get includeGuid => 'Eindeutigen Bezeichner einbeziehen';

  @override
  String get unbury => 'Nicht mehr aufschieben/ausschließen';

  @override
  String get createShortcut => 'Verknüpfung erstellen';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Ihr Startbildschirm erlaubt AnkiDroid nicht, Verknüpfungen hinzuzufügen';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Fehler beim Hinzufügen der Verknüpfung: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Beschreibung ändern';

  @override
  String get deckDescriptionLabel => 'Beschreibung';

  @override
  String get deckDescriptionMarkdown => 'Als Markdown formatieren';

  @override
  String get deckDescriptionSaved => 'Beschreibung aktualisiert';

  @override
  String get deckDescriptionDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get deckDescriptionDiscardMessage => 'Änderungen verwerfen?';

  @override
  String get deckDescriptionDiscard => 'Verwerfen';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Stapel löschen';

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
  String get browserSearchHint => 'Suchen';

  @override
  String get browserManageColumns => 'Spalten verwalten';

  @override
  String get browserColumnOptions => 'Spalten verwalten';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Spalte ausschließen';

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
  String get browserHistoryAllCards => 'Alle Karten';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'Mehr Anzeigen';

  @override
  String get browserHistoryShowLess => 'Weniger Anzeigen';

  @override
  String get browserHistoryClear => 'Verlauf löschen';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Gesamte Sammlung';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Stapel';

  @override
  String get browserFilterNoteTypes => 'Notiztypen';

  @override
  String get browserFilterTags => 'Schlagwörter';

  @override
  String get browserFilterFlags => 'Fahnen';

  @override
  String get browserFilterCardStates => 'Kartenstatus';

  @override
  String get browserFilterFlagNone => 'Keine Flagge';

  @override
  String get browserFilterFlagRed => 'Rot';

  @override
  String get browserFilterFlagOrange => 'Orange';

  @override
  String get browserFilterFlagGreen => 'Grün';

  @override
  String get browserFilterFlagBlue => 'Blau';

  @override
  String get browserFilterFlagPink => 'Rosa';

  @override
  String get browserFilterFlagTurquoise => 'Türkis';

  @override
  String get browserFilterFlagPurple => 'Violett';

  @override
  String get browserFilterCardStateNew => 'Neue';

  @override
  String get browserFilterCardStateLearning => 'Lernen';

  @override
  String get browserFilterCardStateReview => 'Wiederholen';

  @override
  String get browserFilterCardStateBuried => 'Aufgeschoben';

  @override
  String get browserFilterCardStateSuspended => 'Ausgeschlossen';

  @override
  String get browserSaveSearch => 'Suche speichern';

  @override
  String get browserSavedSearches => 'Meine Suchen';

  @override
  String get browserSavedSearchName => 'Name für die aktuelle Suche';

  @override
  String get browserSavedSearchDuplicate => 'Name bereits vorhanden';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Frage';

  @override
  String get browserColumnAnswer => 'Antwort';

  @override
  String get browserColumnSortField => 'Sortierfeld';

  @override
  String get browserColumnDeck => 'Stapel';

  @override
  String get browserColumnTags => 'Schlagwörter';

  @override
  String get browserColumnCards => 'Karten';

  @override
  String get browserColumnCardType => 'Kartentyp';

  @override
  String get browserColumnNoteType => 'Notiztyp';

  @override
  String get browserColumnDue => 'Fällige';

  @override
  String get browserColumnEase => 'Leichtigkeitsgrad';

  @override
  String get browserColumnAverageEase => 'Durchschnittlicher Leichtigkeitsgrad';

  @override
  String get browserColumnCardModified => 'Karte geändert';

  @override
  String get browserColumnCreated => 'Erstellt';

  @override
  String get browserColumnNoteModified => 'Notiz geändert';

  @override
  String get browserColumnInterval => 'Intervall';

  @override
  String get browserColumnAverageInterval => 'Durchschnittliches Intervall';

  @override
  String get browserColumnLapses => 'Fehlversuche';

  @override
  String get browserColumnReviews => 'Wiederholungen';

  @override
  String get browserColumnFsrsDifficulty => 'Schwierigkeitsgrad';

  @override
  String get browserColumnFsrsRetrievability => 'Abrufbarkeit';

  @override
  String get browserColumnFsrsStability => 'Stabilität';

  @override
  String get browserColumnOriginalPosition => 'Positionsnummer';

  @override
  String get browserDueFiltered => '(in Auswahlstapel)';

  @override
  String get browserNew => 'Neue';

  @override
  String browserDueNew(int count) {
    return 'Neu #$count';
  }

  @override
  String get browserLearning => '(lernen)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount Sekunde';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count Sekunden',
      one: '$count Sekunde',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount Minute';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count Minuten',
      one: '$count Minute',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount Stunde';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count Stunden',
      one: '$count Stunde',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount Tag';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count Tage',
      one: '$count Tag',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount Monat';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count Monate',
      one: '$count Monat',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount Jahr';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count Jahre',
      one: '$count Jahr',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Anzeige zwischen Karten und Notizen umschalten';

  @override
  String get browserModeCards => 'Karten';

  @override
  String get browserModeNotes => 'Notizen';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Lernen';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Fragezeit abgelaufen';

  @override
  String get reviewerAnswerReminder => 'Ant­wort­zeit ab­ge­lau­fen';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Antwort anzeigen';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Datensatz';

  @override
  String get reviewerStopVoiceRecording => 'Stopp';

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
  String get reviewerAgain => 'Nochmal';

  @override
  String get reviewerHard => 'Schwer';

  @override
  String get reviewerGood => 'Gut';

  @override
  String get reviewerEasy => 'Einfach';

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
  String get reviewerTimeboxTitle => 'Zeitlimit erreicht';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps Karten gelernt in $duration',
      one: '$reps Karte gelernt in $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '$minutes Minute',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Weiter';

  @override
  String get reviewerTimeboxFinish => 'Fertig';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'Versuche es noch einmal';

  @override
  String get browserPreviewMark => 'Kennzeichnung ein-/ausschalten';

  @override
  String get browserPreviewFlag => 'Flagge';

  @override
  String get browserPreviewEdit => 'Notiz bearbeiten';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Keine Flagge';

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
  String get browserPreviewPrevious => 'Zurück';

  @override
  String get browserPreviewNext => 'Nächste';

  @override
  String get browserPreviewShowAnswer => 'Antwort anzeigen';

  @override
  String get browserPreviewBackSideOnly => 'Nur Rückseite aktivieren';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current von $total';
  }

  @override
  String get browserPreview => 'Vorschau';

  @override
  String get browserEdit => 'Bearbeiten';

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
    return 'Rückgängig gemacht: $action';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Rückgängig: $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Wiederherstellen: $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return 'Rückgängig gemacht: $action';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Wiederherstellen: $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Rückgängig';

  @override
  String get browserRedoBulkAction => 'Wiederherstellen';

  @override
  String get browserSuspend => 'Dauerhaft ausschließen';

  @override
  String get browserBury => 'Bis morgen aufschieben';

  @override
  String get browserDelete => 'Löschen';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Anzeigereihenfolge auswählen';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Aktiv';

  @override
  String get browserSortOtherSection => 'Verfügbar';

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
  String get noteEditorTitle => 'Notiz bearbeiten';

  @override
  String get noteEditorAddTitle => 'Notiz hinzufügen';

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
  String get noteEditorSaving => 'Notiz speichern';

  @override
  String get noteEditorSaved => 'Notiz gespeichert';

  @override
  String get noteEditorManageTypes => 'Notiztypen verwalten';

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
  String get noteEditorTags => 'Schlagwörter';

  @override
  String get noteEditorEditTags => 'Schlagwörter bearbeiten';

  @override
  String get noteEditorAddTag => 'Schlagwort hinzufügen';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Tag existiert bereits';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Schlagwörter filtern';

  @override
  String get noteEditorDeck => 'Stapel';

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
  String get noteEditorNoteType => 'Notiztyp';

  @override
  String get noteEditorChooseDeck => 'Stapel auswählen';

  @override
  String get noteEditorFilterDecks => 'Stapel durchsuchen';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Das erste Feld ist leer.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Erstellen nicht möglich. Sie haben entweder keine Bildverdeckungen hinzugefügt oder das erste Feld ist leer.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Auslassungen funktionieren nur beim Notiztyp »Lückentext«';

  @override
  String get noteEditorFieldNotCloze =>
      'Lückentexte können nur in Feldern benutzt werden, die den Filter \"cloze:\" benutzen. Das ist normalerweise das erste Feld.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Fertig';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Lösche Stapel…';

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
  String get undoDeckDeletion => 'Rückgängig';

  @override
  String get redoDeckDeletion => 'Wiederherstellen';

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
  String get undoDeckUnbury => 'Rückgängig';

  @override
  String get redoDeckUnbury => 'Wiederherstellen';

  @override
  String get customStudyCardStateOrTag =>
      'Karten mit bestimmtem Status oder Schlagwörtern';

  @override
  String get customStudyNewCardsOnly => 'Nur neue Karten';

  @override
  String get customStudyDueCardsOnly => 'Nur fällige Karten';

  @override
  String get customStudyReviewCardsRandom =>
      'Alle Wiederholungskarten in zufälliger Reihenfolge';

  @override
  String get customStudyAllCardsRandom =>
      'Alle Karten in zufälliger Reihenfolge (nicht umplanen)';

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
  String get reviewAhead => 'Im Voraus wiederholen';

  @override
  String get reviewAheadDays => 'Im Voraus wiederholen um';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Vergessene Karten wiederholen';

  @override
  String get forgottenCardsDays =>
      'Karten wiederholen, die vergessen wurden in den letzten';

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
  String get previewNewCards => 'Vorschau neuer Karten';

  @override
  String get previewNewCardsDays =>
      'Vorschau neuer Karten, hinzugefügt in den letzten';

  @override
  String get increaseTodaysNewLimit =>
      'Heutigen Tageshöchstwert für neue Karten erhöhen';

  @override
  String get increaseTodaysReviewLimit =>
      'Heutigen Tageshöchstwert für Wiederholungskarten erhöhen';

  @override
  String availableNewCards(String countString) {
    return 'Verfügbare neue Karten: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Verfügbare Wiederholungskarten: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count in Unterstapel)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Keine Karten stimmen mit den Kriterien überein.';

  @override
  String get day => 'Tag';

  @override
  String get days => 'Tage';

  @override
  String get fsrsSimulatorTitle => 'FSRS-Simulator (experimentell)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS-Simulator für die gewünschte Erinnerungsquote (experimentell)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Zu simulierende Tage';

  @override
  String get fsrsSimulatorExtraCards => 'Zusätzliche fiktive neue Karten';

  @override
  String get fsrsSimulatorDesiredRetention => 'Gewünschte Erinnerungsquote';

  @override
  String get fsrsSimulatorAdvanced => 'Erweitert';

  @override
  String get fsrsSimulatorMaxInterval => 'Höchstintervall';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Neue Karten ignorieren den Tageshöchstwert für Wiederholungskarten';

  @override
  String get fsrsSimulatorSuspendLeeches =>
      'Lernbremsen dauerhaft ausschließen';

  @override
  String get fsrsSimulatorLeechThreshold =>
      'Schwellenwert Lernbremse (Fehlversuche)';

  @override
  String get fsrsSimulatorSmooth => 'Kurve glätten';

  @override
  String get fsrsSimulatorEasyDays => 'Tage mit weniger Wiederholungen';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simulieren';

  @override
  String get fsrsSimulatorClearLast => 'Letzte Simulation löschen';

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
  String get fsrsSimulatorTime => 'Zeitaufwand pro Tag';

  @override
  String get fsrsSimulatorMemorized => 'Abrufbare Karten';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Tatsächliche Erinnerungsquote';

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
      'Sortierreihenfolge für Wiederholungskarten';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Empfohlener Mindestwert für die Erinnerungsquote';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Empfohlener Mindestwert für die Erinnerungsquote';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Wiederholungszyklus: $count …';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Empfohlener Mindestwert für die Erinnerungsquote: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Ihre gewünschte Erinnerungsquote liegt unter dem empfohlenen Mindestwert. Es ist ratsam, sie zu erhöhen.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Bestimmung des empfohlenen Mindestwerts für die Erinnerungsquote nicht möglich.';

  @override
  String get fsrsReviewOrderDay => 'Fälligkeitsdatum, dann zufällig';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Fälligkeitsdatum, dann Stapel';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Stapel, dann Fälligkeitsdatum';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervall (aufsteigend)';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervall (absteigend)';

  @override
  String get fsrsReviewOrderEaseAscending => 'Leichtigkeitsgrad (aufsteigend)';

  @override
  String get fsrsReviewOrderEaseDescending => 'Leichtigkeitsgrad (absteigend)';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Abrufbarkeit (aufsteigend)';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Abrufbarkeit (absteigend)';

  @override
  String get fsrsReviewOrderRandom => 'Zufällig';

  @override
  String get deckOptionsDisplayOrderTitle => 'Anzeigereihenfolge';

  @override
  String get deckOptionsNewGatherPriority =>
      'Einsammelreihenfolge für neue Karten';

  @override
  String get deckOptionsGatherDeck => 'Stapel';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Zuerst Stapel, dann zufällige Notizen';

  @override
  String get deckOptionsGatherLowestPosition => 'Positionsnummer (aufsteigend)';

  @override
  String get deckOptionsGatherHighestPosition => 'Positionsnummer (absteigend)';

  @override
  String get deckOptionsGatherRandomNotes => 'Zufällige Notizen';

  @override
  String get deckOptionsGatherRandomCards => 'Zufällige Karten';

  @override
  String get deckOptionsNewCardSortOrder =>
      'Sortierreihenfolge für neue Karten';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Kartentyp, dann Einsammelreihenfolge';

  @override
  String get deckOptionsSortGather => 'Einsammelreihenfolge';

  @override
  String get deckOptionsSortTemplateThenRandom => 'Kartentyp, dann zufällig';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Zufällige Notiz, dann Kartentyp';

  @override
  String get deckOptionsSortRandom => 'Zufällig';

  @override
  String get deckOptionsNewReviewMix => 'Wann neue Karten anzeigen';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Wann Karten mit Status „tagesübergreifenden Lernen” anzeigen';

  @override
  String get deckOptionsMixWithReviews => 'Mit Wiederholungskarten mischen';

  @override
  String get deckOptionsMixAfterReviews => 'Nach Wiederholungskarten anzeigen';

  @override
  String get deckOptionsMixBeforeReviews => 'Vor Wiederholungskarten anzeigen';

  @override
  String get deckOptionsReviewOrder =>
      'Sortierreihenfolge für Wiederholungskarten';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Fälligkeitsdatum, dann zufällig';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Fälligkeitsdatum, dann Stapel';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Stapel, dann Fälligkeitsdatum';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervall (aufsteigend)';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervall (absteigend)';

  @override
  String get deckOptionsReviewEaseAscending =>
      'Leichtigkeitsgrad (aufsteigend)';

  @override
  String get deckOptionsReviewEaseDescending =>
      'Leichtigkeitsgrad (absteigend)';

  @override
  String get deckOptionsReviewDifficultyEasyFirst =>
      'Schwierigkeitsgrad (aufsteigend)';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Schwierigkeitsgrad (absteigend)';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Abrufbarkeit (aufsteigend)';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Abrufbarkeit (absteigend)';

  @override
  String get deckOptionsReviewRelativeOverdueness =>
      'Überfällig relativ zum Intervall';

  @override
  String get deckOptionsReviewRandom => 'Zufällig';

  @override
  String get deckOptionsReviewAdded => 'Erstelldatum (älteste zuerst)';

  @override
  String get deckOptionsReviewReverseAdded => 'Erstelldatum (neueste zuerst)';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Erweitert';

  @override
  String get deckOptionsAdvancedRevert =>
      'Diese Einstellung auf den Standardwert zurücksetzen.';

  @override
  String get deckOptionsCustomScheduling => 'Benutzerdefinierte Zeitplanung';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Wirkt sich auf die gesamte Sammlung aus. Nutzung auf eigene Gefahr!';

  @override
  String get deckOptionsMaximumInterval => 'Höchstintervall';

  @override
  String get deckOptionsHistoricalRetention => 'Frühere Erinnerungsquote';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Wenn ein Teil des Wiederholungsverlaufs fehlt, muss FSRS eine Schätzung vornehmen. Standardmäßig wird angenommen, dass Sie sich bei den alten Wiederholungen an 90% der Karten erinnert haben. War die tatsächliche Erinnerungsquote jedoch deutlich höher oder niedriger als 90%, ermöglicht die Anpassung dieses Werts FSRS eine genauere Schätzung des fehlenden Wiederholungsverlaufs.\n\nIhr Wiederholungsverlauf kann aus folgenden Gründen unvollständig sein:\n1. Weil Sie die Einstellung \'Wiederholungen vor diesem Datum ignorieren\' nutzen.\n2. Weil Sie den Wiederholungsverlauf gelöscht haben, um Speicherplatz freizugeben.\n3. Weil Sie Material aus einem anderen SRS-Programm importiert haben.\n\nDie beiden letzten Gründe sind eher selten. Daher ist eine Anpassung dieses Werts wahrscheinlich nicht nötig, es sei denn, Sie haben die erstgenannte Einstellung genutzt.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Die maximale Anzahl an Tagen, die der Zeitplaner als Intervall für Wiederholungskarten festlegen kann. `Schwer`, `Gut` und `Einfach` führen nie zu einem längeren Intervall als diesem Wert. Ein niedrigerer Wert erhöht das Arbeitspensum.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Ein Höchstintervall von weniger als 6 Monaten wird nicht empfohlen.';

  @override
  String get deckOptionsStartingEase =>
      'Anfänglicher Leichtigkeitsgrad (Faktor für „Gut“-Knopf)';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Der Anfangswert des Leichtigkeitsgrads (Faktors) für neue Karten. Standardmäßig sorgt der „Gut“-Knopf bei einer neu gelernten Karte dafür, dass das nächste Intervall 2,5-mal so lang ist wie das vorherige.';

  @override
  String get deckOptionsEasyBonus => 'Zusatzfaktor für „Einfach“-Knopf';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Wenn bei einer Wiederholungskarte „Einfach“ gewählt wird, wird ein Intervall verwendet, das dem für „Gut“ entspricht, jedoch mit diesem Zusatzfaktor multipliziert wird. Beim Standardwert von 1,30 ist das Intervall für „Einfach“ um 30% länger als das für „Gut“. Liegt das „Gut“-Intervall beispielsweise bei 10 Tagen, beträgt das „Einfach“-Intervall 13 Tage.';

  @override
  String get deckOptionsIntervalModifier => 'Allgemeiner Zusatzfaktor';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Dieser Faktor wird auf alle Intervalle angewendet, und durch kleinere Anpassungen kann Anki in seiner Zeitplanung konservativer oder aggressiver eingestellt werden. Bitte lesen Sie das Handbuch, bevor Sie diese Einstellung ändern.';

  @override
  String get deckOptionsHardInterval => 'Fester Faktor für „Schwer“-Knopf';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Der Faktor, der bei Wiederholungskarten angewendet wird, wenn eine Karte mit „Schwer“ bewertet wird. Der Wert bezieht sich auf das vorherige Intervall. Mit dem Standardwert von 1,20 würde eine Karte mit einem 10-Tage-Intervall ein neues Intervall von 12 Tagen erhalten.';

  @override
  String get deckOptionsNewInterval =>
      'Intervall für „Gut“-Knopf nach Fehlversuch';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Der auf das Wiederholungsintervall angewendete Faktor, nachdem eine Karte mit „Nochmal“ bewertet wurde.';

  @override
  String get noteEditorSave => 'Speichern';

  @override
  String get noteEditorCancel => 'Abbrechen';

  @override
  String get noteEditorAdd => 'Hinzufügen';

  @override
  String get noteEditorDone => 'Bestätigen';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Karte';

  @override
  String get cardInfoCardId => 'Karten-ID';

  @override
  String get cardInfoNoteId => 'Notiz-ID';

  @override
  String get cardInfoDeck => 'Stapel';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Intervall';

  @override
  String get cardInfoReviews => 'Wiederholungen';

  @override
  String get cardInfoLapses => 'Fehlversuche';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Schlagwörter';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Hinzugefügt';

  @override
  String get cardInfoFirstReview => 'Erstmals wiederholt';

  @override
  String get cardInfoLatestReview => 'Zuletzt wiederholt';

  @override
  String get cardInfoDueDate => 'Fällig';

  @override
  String get cardInfoStatsInterval => 'Intervall';

  @override
  String get cardInfoEase => 'Leichtigkeitsgrad';

  @override
  String get cardInfoStatsReviews => 'Wiederholungen';

  @override
  String get cardInfoStatsLapses => 'Fehlversuche';

  @override
  String get cardInfoAverageTime => 'Durchschnittliche Antwortzeit';

  @override
  String get cardInfoTotalTime => 'Gesamter Zeitaufwand';

  @override
  String get cardInfoStatsType => 'Kartentyp';

  @override
  String get cardInfoNotetype => 'Notiztyp';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Bewertung';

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
  String get mediaCheck => 'Medien überprüfen';

  @override
  String get mediaCheckLoading => 'Medien werden überprüft …';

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
  String get mediaCheckDeleteUnused => 'Unbenutzte Dateien löschen';

  @override
  String get mediaCheckConfirmTrash => 'Unbenutzte Medien löschen?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Gelöschte Dateien wiederherstellen';

  @override
  String get mediaCheckEmptyTrash => 'Papierkorb leeren';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Schlagwort Fehlend';

  @override
  String get mediaCheckMissingTag => 'Fehlende-Medien';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Medien überprüfen';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Heute';

  @override
  String get statisticsYesterday => 'Gestern';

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
  String get statisticsEaseGraph => 'Antwortknöpfe';

  @override
  String get statisticsDifficultyGraph => 'Schwierigkeitsgrad';

  @override
  String get statisticsRetrievabilityGraph => 'Abrufbarkeit';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Stabilität';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Bereich';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Prognose für tägliches Arbeitspensum';

  @override
  String get statisticsGraphBacklog => 'Rückstand';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Gestern';

  @override
  String get statisticsPeriodWeek => 'Letzte Woche';

  @override
  String get statisticsPeriodMonth => 'Letzter Monat';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Letztes Jahr';

  @override
  String get statisticsPeriodAllTime => 'Gesamter Verlauf';

  @override
  String get statisticsTypeLearning => 'Lernen';

  @override
  String get statisticsTypeRelearning => 'Wiedererlernen';

  @override
  String get statisticsTypeYoung => 'Kurzes Intervall';

  @override
  String get statisticsTypeMature => 'Langes Intervall';

  @override
  String get statisticsTypeFiltered => 'Filterstapel';

  @override
  String get statisticsHoursTotal => 'Aufsummiert';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Erfolge';

  @override
  String get statisticsRetentionFailed => 'Fehl­versuche';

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
  String get statisticsSavePdf => 'Als PDF speichern';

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
  String get statisticsPrintAverage => 'Durchschnitt';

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
  String get statisticsPrintYes => 'Ja';

  @override
  String get statisticsPrintNo => 'Nein';

  @override
  String get emptyCardsTitle => 'Leere Karten';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Keine leere Karten.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Leere Karten löschen';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Es wird gelöscht …';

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
