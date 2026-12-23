// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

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
  String get reviewerBack => 'Indietro';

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
  String get collectionOpenFailed => 'Collezione non aperta';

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
  String get collectionDefaultDeck => 'Predefinito';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Basilare (e carta inversa)';

  @override
  String get collectionBasicOptionalReversed =>
      'Basilare (carta inversa opzionale)';

  @override
  String get collectionCloze => 'Cloze';

  @override
  String get collectionFront => 'Fronte';

  @override
  String get collectionBack => 'Retro';

  @override
  String get collectionAddReverse => 'Aggiungi inversa';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Retro Extra';

  @override
  String get collectionComments => 'Commenti';

  @override
  String get collectionCardOne => 'Carta 1';

  @override
  String get collectionCardTwo => 'Carta 2';

  @override
  String get collectionImageOcclusion => 'Occludi immagine';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Immagine';

  @override
  String get collectionHeader => 'Intestazione';

  @override
  String get collectionToggleMasks => 'Mostra/nascondi maschere';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Preferenze';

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
  String get preferencesGeneral => 'Generale';

  @override
  String get preferencesTheme => 'Tema';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Chiaro';

  @override
  String get preferencesThemeDark => 'Scuro';

  @override
  String get preferencesLanguage => 'Lingua';

  @override
  String get preferencesLanguageSystem => 'Lingua del sistema';

  @override
  String get preferencesAccessibility => 'Accessibilità';

  @override
  String get preferencesBrowser => 'Browser delle carte';

  @override
  String get preferencesBrowserFontSize =>
      'Ridimensionamento carattere nel browser';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Mostra i nomi dei file nel browser delle carte';

  @override
  String get preferencesControls => 'Controlli';

  @override
  String get preferencesGestures => 'Attiva i gesti';

  @override
  String get preferencesGesturesSummary =>
      'Assegna gesti alle azioni come rispondere e modificare carte.';

  @override
  String get preferencesReviewer => 'Schermata Di Studio';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Nascondi i pulsanti di risposta';

  @override
  String get preferencesHideHardAndEasy => 'Hide Hard and Easy buttons';

  @override
  String get preferencesCenterVertically => 'Allinea al centro';

  @override
  String get preferencesAnswerButtonPosition =>
      'Posizione dei pulsanti di risposta';

  @override
  String get preferencesPositionTop => 'In alto';

  @override
  String get preferencesPositionBottom => 'In basso';

  @override
  String get preferencesPositionHidden => 'Nessuno';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'tocco a 9 punti';

  @override
  String get preferencesCornerGesturesSummary =>
      'Consenti i gesti touch negli angoli dello schermo';

  @override
  String get preferencesSwipeSensitivity => 'Sensibilità scorrimento';

  @override
  String get preferencesDoubleTapTimeout => 'Intervallo di tempo doppio tocco';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Profili';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Aggiungi profilo';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Aggiungi';

  @override
  String get deckPickerAdd => 'Aggiungi';

  @override
  String get save => 'Salva';

  @override
  String get cardTemplateEditorTitle => 'Tipi di carte';

  @override
  String get cardTemplate => 'Modello';

  @override
  String get cardTemplateFrontTab => 'Domanda';

  @override
  String get cardTemplateBackTab => 'Risposta';

  @override
  String get cardTemplateStylingTab => 'Stile';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Inserisci campo';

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
  String get cardTemplateQuestion => 'Modello fronte';

  @override
  String get cardTemplateAnswer => 'Modello retro';

  @override
  String get cardTemplateCss => 'Stile';

  @override
  String get cardTemplateSaved => 'Modifiche salvate.';

  @override
  String get cardTemplateDiscardTitle => 'Annullare le modifiche?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Scarta';

  @override
  String get editCardTemplates => 'Modifica le carte';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Annulla';

  @override
  String get deckPickerCancel => 'Annulla';

  @override
  String get rename => 'Rinomina';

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
  String get close => 'Chiudi';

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
  String get deckPickerTitle => 'Mazzi';

  @override
  String get deckPickerSyncAccount => 'Sincronizza account';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Mazzi';

  @override
  String get searchDecks => 'Cerca mazzi';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Chiudi';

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
  String get addReminder => 'Aggiungi promemoria';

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
  String get addDeckReminder => 'Aggiungi promemoria';

  @override
  String get addAllDecksReminder => 'Aggiungi promemoria';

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
  String get checkDatabase => 'Controlla database';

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
  String get databaseCheckProgressTitle => 'Controlla database';

  @override
  String get databaseCheckStageIntegrity =>
      'Controllo della collezione in corso...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Controllo delle carte in corso...';

  @override
  String get databaseCheckStageNotes => 'Controllo delle note in corso...';

  @override
  String get databaseCheckStageHistory =>
      'Controllo della cronologia in corso...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'Database ricostruito e ottimizzato.';

  @override
  String get databaseCheckCorrupt =>
      'Il file della collezione è corrotto e necessita di essere ripristinato da un backup automatico.';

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
      other: 'Corrette $count carte con proprietà non valide.',
      one: 'Corretta $count carta con proprietà non valide.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aggiunta data dell\'ultima ripetizione a $count carte.',
      one: 'Aggiunta data dell\'ultima ripetizione a $count carta.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminate $count carte con nota mancante.',
      one: 'Eliminata $count carta con nota mancante.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Risolti $count mazzi mancanti.',
      one: 'Risolto $count mazzo mancante.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrette $count note con conteggio dei campi errato.',
      one: 'Corretta $count nota con conteggio dei campi errato.',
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
      other: 'Eliminate $count carte con modello duplicato.',
      one: 'Eliminata $count carta con modello duplicato.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cancellate $count carte con modello mancante.',
      one: 'Cancellata $count carta con modello mancante.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Risolte $count voci di revisione con proprietà non valide.',
      one: 'Risolta $count voce di revisione con proprietà non valide.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Risolte $count note con caratteri utf8 non validi.',
      one: 'Risolta $count nota con caratteri utf8 non validi.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corretti $count oggetti con timestamp nel futuro.',
      one: 'Corretto $count oggetto con timestamp nel futuro.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statistiche';

  @override
  String get statisticsDecks => 'Mazzi';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Per favore usa il comando \"Controlla il database\" e riprova.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Studia ora';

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
  String get newCards => 'Nuove';

  @override
  String get learningCards => 'In apprendimento';

  @override
  String get reviewCards => 'Ripasso';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Ottieni mazzi condivisi';

  @override
  String get createDeck => 'Crea mazzo';

  @override
  String get createFilteredDeck => 'Crea mazzo filtrato';

  @override
  String get create => 'Crea';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Nuovo nome:';

  @override
  String get deckNameExists => 'Nome già esistente';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Più vecchie visualizzate per prime';

  @override
  String get filteredDeckOrderRandom => 'Casuale';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Intervalli crescenti';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Intervalli decrescenti';

  @override
  String get filteredDeckOrderLapses => 'Maggior numero di errori';

  @override
  String get filteredDeckOrderAdded => 'Ordine di aggiunta';

  @override
  String get filteredDeckOrderDue => 'Ripasso';

  @override
  String get filteredDeckOrderReverseAdded =>
      'Dapprima aggiunte più recentemente';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Rammentabilità crescente';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Rammentabilità decrescente';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Ritardo relativo';

  @override
  String get filter => 'Filtra';

  @override
  String get search => 'Cerca';

  @override
  String get limitTo => 'Limita a';

  @override
  String get cardsSelectedBy => 'carte selezionate per';

  @override
  String get orderAdded => 'Ordine di aggiunta';

  @override
  String get orderDue => 'Ordine di scadenza';

  @override
  String get orderRandom => 'Casuale';

  @override
  String get enableSecondFilter => 'Abilita secondo filtro';

  @override
  String get secondSearch => 'Filtro 2';

  @override
  String get secondLimit => 'Limita a';

  @override
  String get options => 'Opzioni';

  @override
  String get rescheduleCards =>
      'Ripianifica le carte considerando le mie risposte in questo mazzo';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'Crea/aggiorna questo mazzo anche se vuoto';

  @override
  String get build => 'Crea';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Aggiungi nota';

  @override
  String get browseCards => 'Sfoglia le carte';

  @override
  String get rebuildFilteredDeck => 'Ricrea';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Rinomina mazzo';

  @override
  String get createSubdeck => 'Crea sottomazzo';

  @override
  String get deckOptions => 'Opzioni del mazzo';

  @override
  String get deckOptionsNewLimit => 'Carte nuove/giorno';

  @override
  String get deckOptionsReviewLimit => 'Ripetizioni/giorno massime';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Carte nuove/giorno';

  @override
  String get deckOptionsReviewDeckLimit => 'Ripetizioni/giorno massime';

  @override
  String get deckOptionsNewTodayLimit => 'Carte nuove/giorno';

  @override
  String get deckOptionsReviewTodayLimit => 'Ripetizioni/giorno massime';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Ignora le nuove carte nel conteggio ripetizioni/giorno';

  @override
  String get deckOptionsApplyAllParentLimits => 'I limiti iniziano dalla cima';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Ritenzione desiderata';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Escludi le carte studiate prima di';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Le carte studiate prima della data specificata saranno escluse dall\'ottimizzazione dei parametri FSRS.\nQuesto può risultare utile nel caso in cui si fossero importati i dati di pianificazione di un\'altra persona o qualora siano cambiate le proprie abitudini nell\'utilizzo dei pulsanti di risposta.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Ripianifica le carte in caso di modifica';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'A seconda della ritenzione desiderata, ciò può comportare la scadenza di un gran numero di carte, per cui non è consigliato abilitare tale opzione la prima volta che si usa FSRS.\n\nUsare questa opzione con parsimonia, poiché aggiungerà una voce di revisione per ciascuna delle carte e\naumenterà le dimensioni della collezione.';

  @override
  String get deckOptionsLearningStepsTitle => 'Passi di apprendimento';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Uno o più intervalli, separati da spazi. Il primo intervallo viene usato\nquando viene premuto il pulsante `Ripeti` su una nuova carta, di default 1 minuto.\nIl pulsante `Normale` fa avanzare la carta al passo successivo, di default 10 minuti.\nUna volta che tutti i passi sono stati completati, la carta diventa una carta di ripasso,\ne verrà mostrata in un giorno diverso. Gli intervalli sono generalmente espressi in minuti (es. `1m`) o giorni (es. `2g`), ma sono supportate anche ore (es. `1h`) e secondi (es. `30s`).';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Ripristina questa impostazione al suo valore predefinito.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'L\'intervallo di promozione dovrebbe essere lungo almeno quanto il passo finale di apprendimento.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Intervallo di promozione';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Intervallo facile';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Ripristina questa impostazione al suo valore predefinito.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Sepoltura';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'La carte sorelle sono altre carte appartenenti alla stessa nota (es. carte fronte→retro e retro→fronte,\noppure altre cancellazioni cloze dallo stesso testo).\n\nQuando questa opzione è disattivata, più carte dalla stessa nota possono essere visualizzate lo stesso giorno.\nQuando è attivata, le carte sorelle verranno seppellite automaticamente, nascondendole fino al giorno successivo.\nQuesta opzione consente di scegliere quali tipi di carta verranno sepolti quando si risponde ad una delle loro carte sorelle.\n\nQuando si utilizza il pianificatore V3, è possibile seppellire anche le carte in apprendimento intergiornaliero.\nLe carte in apprendimento intergiornaliero sono carte con un passo di apprendimento attuale di uno o più giorni.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Ripristina questa impostazione al suo valore predefinito.';

  @override
  String get deckOptionsBuryNew =>
      'Seppellisci le nuove carte sorelle fino al giorno successivo';

  @override
  String get deckOptionsBuryNewDescription =>
      'Seppellisci le carte nuove correlate fino al giorno seguente';

  @override
  String get deckOptionsBuryReviews =>
      'Seppellisci le carte sorelle di ripasso fino al giorno successivo';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Seppellisci le ripetizioni correlate fino al giorno seguente';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Seppellisci le carte sorelle in apprendimento intergiornaliero';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Scegli se le altre carte `in apprendimento` della stessa nota, con intervallo > 1 giorno debbano essere rimandate fino al giorno successivo.';

  @override
  String get deckOptionsAudioTitle => 'Audio';

  @override
  String get deckOptionsAudioRevert =>
      'Ripristina questa impostazione al suo valore predefinito.';

  @override
  String get deckOptionsDisableAutoplay =>
      'Non riprodurre l\'audio automaticamente';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Se abilitato, l\'audio non verrà riprodotto automaticamente.\nPuò essere riprodotto manualmente facendo clic/toccando un\'icona audio, o utilizzando il comando di riproduzione audio.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Salta la domanda durante la riproduzione della risposta';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Determina se l\'audio della domanda deve essere incluso quando si usa l\'azione \"Riproduci di nuovo\"\nmentre si guarda il lato della risposta di una carta.';

  @override
  String get deckOptionsTimerTitle => 'Timer';

  @override
  String get deckOptionsTimerRevert =>
      'Ripristina questa impostazione al suo valore predefinito.';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Tempo massimo di risposta in secondi';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Determina il numero massimo di secondi da registrare per singola ripetizione.\nSe una risposta supera questo tempo (per esempio perché\nti sei allontanato dallo schermo), verrà registrato il tempo massimo\nqui impostato.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'È possibile pianificare le ripetizioni in maniera più efficiente se le domande sono mantenute brevi.';

  @override
  String get deckOptionsShowAnswerTimer => 'Mostra il timer';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Mostra un timer nella schermata delle ripetizioni che conta il numero di secondi\nimpiegati per ripassare ciascuna carta.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Ferma il timer al momento della risposta';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Determina se bloccare o meno il timer una volta che è stata rivelata la risposta.\nQuesta opzione non influisce sulle statistiche.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'L\'intervallo delle carte facili dovrebbe essere lungo almeno quanto l\'intervallo di promozione.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Quando FSRS è abilitato, è sconsigliato usare passi di (re)apprendimento intergiornalieri (cioè ≥ 1 giorno).';

  @override
  String get deckOptionsLapsesTitle => 'errori';

  @override
  String get deckOptionsRelearningSteps => 'Passi di riapprendimento';

  @override
  String get deckOptionsMinimumLapseInterval => 'Intervallo minimo';

  @override
  String get deckOptionsLeechThreshold => 'Soglia sanguisughe';

  @override
  String get deckOptionsLeechAction => 'Azione sanguisughe';

  @override
  String get deckOptionsLeechSuspendCard => 'Sospendi carta';

  @override
  String get deckOptionsLeechTagOnly => 'Etichetta soltanto';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Ripristina questa impostazione al suo valore predefinito.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Quando FSRS è abilitato, è sconsigliato usare passi di (re)apprendimento intergiornalieri (cioè ≥ 1 giorno).';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'L\'intervallo minimo dovrebbe essere lungo almeno quanto il passo finale di riapprendimento.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Ordine di inserimento';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Sequenziale (prima le carte più vecchie)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Casuale';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Con il pianificatore V3, è meglio lasciare selezionata l\'opzione \"sequenziale\" e modificare invece l\'ordine di recupero delle nuove carte.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Giorni di riposo';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Lunedì';

  @override
  String get deckOptionsEasyDayTuesday => 'Martedì';

  @override
  String get deckOptionsEasyDayWednesday => 'Mercoledì';

  @override
  String get deckOptionsEasyDayThursday => 'Giovedì';

  @override
  String get deckOptionsEasyDayFriday => 'Venerdì';

  @override
  String get deckOptionsEasyDaySaturday => 'Sabato';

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
  String get deckOptionsEasyDaySunday => 'Domenica';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimo';

  @override
  String get deckOptionsEasyDayReduced => 'Ridotto';

  @override
  String get deckOptionsEasyDayNormal => 'Normale';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Almeno un giorno deve essere impostato come \'Normale\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Le ripetizioni esistenti non saranno ripianificate a meno che l\'opzione \"Ripianifica le carte in caso di modifica\" non sia attiva nelle impostazioni di FSRS.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Preimpostazione';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Questo mazzo';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Ottimizza tutte le preimpostazioni';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Ottimizza tutte le preimpostazioni';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Ottimizza i parametri FSRS';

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
      other: '$percent% di $reviews ripetizioni',
      one: '$percent% di $reviews ripetizione',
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
    return 'Ottimizzazione della preimpostazione in corso $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews ripetizioni',
      one: '$reviews ripetizione',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Ottimizza i parametri FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Parametri FSRS';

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
      'I parametri FSRS inseriti non sono validi. Lascia il campo vuoto per usare quelli predefiniti.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Verifica l\'integrità durante l\'ottimizzazione';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Riprova';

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
      'Attualmente i parametri FSRS sembrano essere ottimali.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Nessuna ripetizione trovata. Verificare che la preimpostazione sia assegnata a tutti i mazzi che si desidera ottimizzare (inclusi i sotto-mazzi) e riprovare.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Verifica dell\'integrità:\nFSRS si adatta bene alla tua memoria.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Verifica dell\'integrità:\nLa memoria è difficile da prevedere per FSRS. Suggerimenti:\n\n- Sospendi o riformula le carte sanguisuga.\n- Usa i pulsanti di risposta in maniera coerente. Ricorda che \"Difficile\" è una valutazione di superamento, non di fallimento.\n- Comprendi prima di memorizzare.\n\nSeguendo questi suggerimenti, le prestazioni in genere migliorano nel giro di qualche mese.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Valuta';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Annulla';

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
      'Nessuna ripetizione trovata. Verificare che la preimpostazione sia assegnata a tutti i mazzi che si desidera ottimizzare (inclusi i sotto-mazzi) e riprovare.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'La mole della storia delle ripetizioni è insufficiente per eseguire questa operazione.';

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
  String get deckQuestionAction => 'Azione per la domanda';

  @override
  String get deckAnswerAction => 'Azione di risposta';

  @override
  String get deckSecondsToShowQuestion =>
      'Secondi prima di mostrare la domanda';

  @override
  String get deckSecondsToShowAnswer => 'Secondi prima di mostrare la risposta';

  @override
  String get deckWaitForAudio => 'Attendi l\'audio';

  @override
  String get deckAutoAdvanceShowAnswer => 'Mostra la risposta';

  @override
  String get deckAutoAdvanceShowReminder => 'Mostra promemoria';

  @override
  String get deckAutoAdvanceBuryCard => 'Seppellisci carta';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Rispondi Ripeti';

  @override
  String get deckAutoAdvanceAnswerGood => 'Rispondi Normale';

  @override
  String get deckAutoAdvanceAnswerHard => 'Rispondi Difficile';

  @override
  String get deckOptionsDiscardTitle => 'Annullare le modifiche?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Scarta';

  @override
  String get customStudy => 'Studio personalizzato';

  @override
  String get exportDeck => 'Esporta il mazzo';

  @override
  String get exportDialogTitle => 'Esporta il mazzo';

  @override
  String get exportFormat => 'Formato di esportazione';

  @override
  String get exportScope => 'Mazzi';

  @override
  String get allDecks => 'Tutti i mazzi';

  @override
  String get exportCollection => 'Pacchetto di collezioni Anki';

  @override
  String get exportApkg => 'Pacchetto Mazzi Anki';

  @override
  String get exportNotes => 'Note in testo semplice';

  @override
  String get exportCards => 'Carte in testo semplice';

  @override
  String get export => 'Esporta';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Importa';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Importazione del file in corso...';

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
  String get exportReadyTitle => 'Esportazione pronta';

  @override
  String get exportSave => 'Salva';

  @override
  String get exportShare => 'Condividi';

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
  String get includeScheduling => 'Includi informazioni di pianificazione';

  @override
  String get includeDeckConfigs => 'Includi le preimpostazioni dei mazzi';

  @override
  String get includeMedia => 'Includi file multimediali';

  @override
  String get includeLegacy =>
      'Supportare vecchie versioni di Anki (file più lenti/più grandi)';

  @override
  String get includeHtml => 'Includi HTML e riferimenti multimediali';

  @override
  String get includeTags => 'Includi etichette';

  @override
  String get includeDeckName => 'Includi nome del mazzo';

  @override
  String get includeNotetypeName => 'Includi nomi dei tipi di nota';

  @override
  String get includeGuid => 'Includi identificatore univoco';

  @override
  String get unbury => 'Disseppellisci/Annulla sospensione';

  @override
  String get createShortcut => 'Crea scorciatoia';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'La tua schermata iniziale non consente ad AnkiDroid di aggiungere scorciatoie';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Errore nell\'aggiunta della scorciatoia: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Modifica descrizione';

  @override
  String get deckDescriptionLabel => 'Descrizione';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Descrizione aggiornata';

  @override
  String get deckDescriptionDiscardTitle => 'Annullare le modifiche?';

  @override
  String get deckDescriptionDiscardMessage => 'Annullare le modifiche?';

  @override
  String get deckDescriptionDiscard => 'Scarta';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Elimina mazzo';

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
  String get browserSearchHint => 'Cerca';

  @override
  String get browserManageColumns => 'Gestisci colonne';

  @override
  String get browserColumnOptions => 'Gestisci colonne';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Escludi colonne';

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
  String get browserHistoryAllCards => 'Tutte le carte';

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
  String get browserHistoryClear => 'Cancella cronologia';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Intera collezione';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Mazzi';

  @override
  String get browserFilterNoteTypes => 'Tipi di nota';

  @override
  String get browserFilterTags => 'Etichette';

  @override
  String get browserFilterFlags => 'Contrassegni';

  @override
  String get browserFilterCardStates => 'Stato della carta';

  @override
  String get browserFilterFlagNone => 'Nessuna bandiera';

  @override
  String get browserFilterFlagRed => 'Rossa';

  @override
  String get browserFilterFlagOrange => 'Arancione';

  @override
  String get browserFilterFlagGreen => 'Verde';

  @override
  String get browserFilterFlagBlue => 'Blu';

  @override
  String get browserFilterFlagPink => 'Rosa';

  @override
  String get browserFilterFlagTurquoise => 'Turchese';

  @override
  String get browserFilterFlagPurple => 'Viola';

  @override
  String get browserFilterCardStateNew => 'Nuove';

  @override
  String get browserFilterCardStateLearning => 'In apprendimento';

  @override
  String get browserFilterCardStateReview => 'Ripasso';

  @override
  String get browserFilterCardStateBuried => 'Seppellite';

  @override
  String get browserFilterCardStateSuspended => 'Sospese';

  @override
  String get browserSaveSearch => 'Salva ricerca';

  @override
  String get browserSavedSearches => 'Le mie ricerche';

  @override
  String get browserSavedSearchName => 'Nome per la ricerca corrente';

  @override
  String get browserSavedSearchDuplicate => 'Nome già esistente!';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Domanda';

  @override
  String get browserColumnAnswer => 'Risposta';

  @override
  String get browserColumnSortField => 'Campo ordinamento';

  @override
  String get browserColumnDeck => 'Mazzo';

  @override
  String get browserColumnTags => 'Etichette';

  @override
  String get browserColumnCards => 'Carte';

  @override
  String get browserColumnCardType => 'Tipo di carta';

  @override
  String get browserColumnNoteType => 'Tipo di nota';

  @override
  String get browserColumnDue => 'Ripasso';

  @override
  String get browserColumnEase => 'Facilità';

  @override
  String get browserColumnAverageEase => 'Facilità media';

  @override
  String get browserColumnCardModified => 'Modificato (carta)';

  @override
  String get browserColumnCreated => 'Data di creazione';

  @override
  String get browserColumnNoteModified => 'Modificato (nota)';

  @override
  String get browserColumnInterval => 'Intervallo';

  @override
  String get browserColumnAverageInterval => 'Intervallo medio';

  @override
  String get browserColumnLapses => 'Errori';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'Difficoltà';

  @override
  String get browserColumnFsrsRetrievability => 'Rammentabilità';

  @override
  String get browserColumnFsrsStability => 'Stabilità';

  @override
  String get browserColumnOriginalPosition => 'Posizione';

  @override
  String get browserDueFiltered => '(filtrata)';

  @override
  String get browserNew => 'Nuove';

  @override
  String browserDueNew(int count) {
    return 'Nuova #$count';
  }

  @override
  String get browserLearning => '(in apprendimento)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount secondo';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count secondi',
      one: '$count secondo',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount minuto';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count minuti',
      one: '$count minuto',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount ora';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ore',
      one: '$count ora',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount giorno';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count giorni',
      one: '$count giorno',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mese';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count mesi',
      one: '$count mese',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount anno';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count anni',
      one: '$count anno',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Alterna visualizzazione Carte/Note';

  @override
  String get browserModeCards => 'Carte';

  @override
  String get browserModeNotes => 'Note';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Studia ora';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Tempo per la domanda scaduto';

  @override
  String get reviewerAnswerReminder => 'Tempo di risposta scaduto';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Mostra la risposta';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Registra';

  @override
  String get reviewerStopVoiceRecording => 'Stop voice recording';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Riproduci';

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
  String get reviewerAgain => 'Ripeti';

  @override
  String get reviewerHard => 'Difficile';

  @override
  String get reviewerGood => 'Normale';

  @override
  String get reviewerEasy => 'Facile';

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
  String get reviewerTimeboxTitle => 'Limite di tempo raggiunto';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps carte studiate in $duration',
      one: '$reps carta studiata in $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minuti',
      one: '$minutes minuto',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Continua';

  @override
  String get reviewerTimeboxFinish => 'Fine';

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
  String get browserPreviewMark => 'Attiva/disattiva contrassegno';

  @override
  String get browserPreviewFlag => 'Bandiera';

  @override
  String get browserPreviewEdit => 'Modifica nota';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Nessuna bandiera';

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
  String get browserPreviewPrevious => 'Indietro';

  @override
  String get browserPreviewNext => 'Avanti';

  @override
  String get browserPreviewShowAnswer => 'Mostra la risposta';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current di $total';
  }

  @override
  String get browserPreview => 'Anteprima';

  @override
  String get browserEdit => 'Modifica';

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
    return '$action annullato';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Annulla $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Ripristina $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action annullato';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Ripristina $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Annulla';

  @override
  String get browserRedoBulkAction => 'Ripristina';

  @override
  String get browserSuspend => 'Sospendi';

  @override
  String get browserBury => 'Seppellisci';

  @override
  String get browserDelete => 'Elimina';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Scegli ordine visualizzazione';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Attiva';

  @override
  String get browserSortOtherSection => 'Disponibile';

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
  String get noteEditorTitle => 'Modifica nota';

  @override
  String get noteEditorAddTitle => 'Aggiungi nota';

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
  String get noteEditorSaving => 'Salvataggio nota';

  @override
  String get noteEditorSaved => 'Nota salvata';

  @override
  String get noteEditorManageTypes => 'Gestisci i tipi di note';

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
  String get noteEditorTags => 'Etichette';

  @override
  String get noteEditorEditTags => 'Modifica etichette';

  @override
  String get noteEditorAddTag => 'Aggiungi etichetta';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Tag già esistente';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filtra etichette';

  @override
  String get noteEditorDeck => 'Mazzo';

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
  String get noteEditorNoteType => 'Tipo di nota';

  @override
  String get noteEditorChooseDeck => 'Seleziona mazzo';

  @override
  String get noteEditorFilterDecks => 'Cerca mazzi';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Il primo campo è vuoto.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Impossibile aggiungere. Ciò potrebbe essere poiché non hai aggiunto alcuna occlusione, oppure poiché il primo campo è vuoto.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'I cloze deletions funzionano solo sui tipi di nota Cloze';

  @override
  String get noteEditorFieldNotCloze =>
      'Le cancellazioni cloze possono essere utilizzate solo in campi che usano il filtro \'cloze:\'. Solitamente si tratta del primo campo.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Fatto';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Eliminazione mazzo in corso…';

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
  String get undoDeckDeletion => 'Annulla';

  @override
  String get redoDeckDeletion => 'Ripristina';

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
  String get undoDeckUnbury => 'Annulla';

  @override
  String get redoDeckUnbury => 'Ripristina';

  @override
  String get customStudyCardStateOrTag =>
      'Studia per stato delle carte o etichetta';

  @override
  String get customStudyNewCardsOnly => 'Solo carte nuove';

  @override
  String get customStudyDueCardsOnly => 'Solo carte programmate';

  @override
  String get customStudyReviewCardsRandom =>
      'Tutte le ripetizioni in ordine casuale';

  @override
  String get customStudyAllCardsRandom =>
      'Tutte le carte in ordine casuale (non ripianificare)';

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
  String get reviewAhead => 'Ripeti in anticipo';

  @override
  String get reviewAheadDays => 'Ripeti in anticipo di';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Ripeti carte dimenticate';

  @override
  String get forgottenCardsDays => 'Ripeti le carte dimenticate negli ultimi';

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
  String get previewNewCards => 'Anteprima delle carte nuove';

  @override
  String get previewNewCardsDays =>
      'Anteprima delle carte nuove aggiunte negli ultimi';

  @override
  String get increaseTodaysNewLimit => 'Aumenta limite odierno di carte nuove';

  @override
  String get increaseTodaysReviewLimit =>
      'Aumenta il limite odierno di ripetizioni';

  @override
  String availableNewCards(String countString) {
    return 'Carte nuove disponibili: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Carte di ripasso disponibili: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count nei mazzi figli)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Nessuna carta soddisfa i criteri che hai indicato.';

  @override
  String get day => 'giorno';

  @override
  String get days => 'giorni';

  @override
  String get fsrsSimulatorTitle => 'Simulatore FSRS (sperimentale)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'Simulatore di ritenzione desiderata FSRS (sperimentale)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Giorni da simulare';

  @override
  String get fsrsSimulatorExtraCards => 'Ulteriori nuove carte da simulare';

  @override
  String get fsrsSimulatorDesiredRetention => 'Ritenzione desiderata';

  @override
  String get fsrsSimulatorAdvanced => 'Impostazioni avanzate';

  @override
  String get fsrsSimulatorMaxInterval => 'Intervallo massimo';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Ignora le nuove carte nel conteggio ripetizioni/giorno';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Sospendi carte sanguisuga';

  @override
  String get fsrsSimulatorLeechThreshold => 'Soglia sanguisughe';

  @override
  String get fsrsSimulatorSmooth => 'Grafico smussato';

  @override
  String get fsrsSimulatorEasyDays => 'Giorni di riposo';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simula';

  @override
  String get fsrsSimulatorClearLast => 'Rimuovi ultima simulazione';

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
  String get fsrsSimulatorTime => 'Durata ripetizioni/giorno';

  @override
  String get fsrsSimulatorMemorized => 'Memorizzate';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Ritenzione reale';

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
  String get fsrsSimulatorReviewOrder => 'Ordine delle carte di ripasso';

  @override
  String get fsrsSimulatorOptimalRetention => 'Calcola ritenzione ottimale';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Calcola ritenzione ottimale';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iterazione: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Ritenzione minima consigliata: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'La ritenzione desiderata attualmente impostata è inferiore a quella ottimale. È consigliato aumentarla.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Impossibile determinare una ritenzione ottimale.';

  @override
  String get fsrsReviewOrderDay => 'Data di scadenza, poi a caso';

  @override
  String get fsrsReviewOrderDayThenDeck =>
      'Data di scadenza, poi ordine del mazzo';

  @override
  String get fsrsReviewOrderDeckThenDay =>
      'Ordine del mazzo, poi data di scadenza';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervalli crescenti';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervalli decrescenti';

  @override
  String get fsrsReviewOrderEaseAscending => 'Facilità crescente';

  @override
  String get fsrsReviewOrderEaseDescending => 'Facilità decrescente';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Rammentabilità crescente';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Rammentabilità decrescente';

  @override
  String get fsrsReviewOrderRandom => 'Casuale';

  @override
  String get deckOptionsDisplayOrderTitle => 'Ordine di presentazione';

  @override
  String get deckOptionsNewGatherPriority =>
      'Ordine di recupero delle nuove carte';

  @override
  String get deckOptionsGatherDeck => 'Mazzo';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Mazzo, quindi note casuali';

  @override
  String get deckOptionsGatherLowestPosition => 'Posizione crescente';

  @override
  String get deckOptionsGatherHighestPosition => 'Posizione decrescente';

  @override
  String get deckOptionsGatherRandomNotes => 'Casuale (note)';

  @override
  String get deckOptionsGatherRandomCards => 'Casuale (carte)';

  @override
  String get deckOptionsNewCardSortOrder => 'Ordine delle nuove carte';

  @override
  String get deckOptionsSortTemplateThenGather => 'Tipo di carta';

  @override
  String get deckOptionsSortGather => 'Ordine di recupero';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Tipo di carta, poi in ordine casuale';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Nota casuale, quindi tipo di carta';

  @override
  String get deckOptionsSortRandom => 'Casuale';

  @override
  String get deckOptionsNewReviewMix => 'Ordine nuove/da ripassare';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Ordine apprendimento intergiornaliero/ripetizioni';

  @override
  String get deckOptionsMixWithReviews => 'Mischia con le carte di ripasso';

  @override
  String get deckOptionsMixAfterReviews => 'Mostra dopo le carte di ripasso';

  @override
  String get deckOptionsMixBeforeReviews =>
      'Mostra prima delle carte di ripasso';

  @override
  String get deckOptionsReviewOrder => 'Ordine delle carte di ripasso';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Data di scadenza, poi a caso';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Data di scadenza, poi ordine del mazzo';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Ordine del mazzo, poi data di scadenza';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervalli crescenti';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervalli decrescenti';

  @override
  String get deckOptionsReviewEaseAscending => 'Facilità crescente';

  @override
  String get deckOptionsReviewEaseDescending => 'Facilità decrescente';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Difficoltà crescente';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Difficoltà decrescente';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Rammentabilità crescente';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Rammentabilità decrescente';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Ritardo relativo';

  @override
  String get deckOptionsReviewRandom => 'Casuale';

  @override
  String get deckOptionsReviewAdded => 'Ordine di aggiunta';

  @override
  String get deckOptionsReviewReverseAdded =>
      'Dapprima aggiunte più recentemente';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Avanzate';

  @override
  String get deckOptionsAdvancedRevert =>
      'Ripristina questa impostazione al suo valore predefinito.';

  @override
  String get deckOptionsCustomScheduling => 'Pianificazione personalizzata';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Influisce sull\'intera collezione. Usare a proprio rischio e pericolo!';

  @override
  String get deckOptionsMaximumInterval => 'Intervallo massimo';

  @override
  String get deckOptionsHistoricalRetention => 'Ritenzione storica';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Quando manca parte dello storico delle ripetizioni, FSRS deve necessariamente colmare le lacune.\nPer impostazione predefinita si presuppone che sia stato ricordato il 90% del materiale delle vecchie ripetizioni.\nQualora la vecchia ritenzione fosse significativamente più alta o più bassa, la regolazione di questa opzione\npermette di approssimare meglio le ripetizioni mancanti.\n\nLo storico delle ripetizioni potrebbe essere incompleto per due motivi principali:\n1. L\'utilizzo dell\'opzione \"escludi le ripetizioni prima di\".\n2. L\'eliminazione di voci dal registro delle ripetizioni per liberare spazio oppure l\'importazione di materiale\nda un programma SRS diverso.\n\nQuest\'ultima eventualità è piuttosto rara, quindi, a meno che non si sia utilizzata l\'opzione di cui al punto 1,\nprobabilmente non è necessario modificare questa impostazione.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Il numero massimo di giorni di attesa per una carta di ripasso. Quando\nle ripetizioni hanno raggiunto il limite, `Difficile`, `Normale`, `Facile` daranno tutti lo\nstesso intervallo di tempo. Quanto più breve è questo valore, tanto maggiore sarà il carico di lavoro.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'È sconsigliato impostare un intervallo massimo sotto i 6 mesi.';

  @override
  String get deckOptionsStartingEase => 'Facilità iniziale';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Il moltiplicatore di facilità con il quale iniziano le nuove carte. Per impostazione predefinita, il pulsante\n`Facile` su una carta appena appresa ritarda la ripetizione successiva di 2,5 volte rispetto all\'intervallo precedente.';

  @override
  String get deckOptionsEasyBonus => 'Bonus facile';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Un moltiplicatore aggiuntivo che è applicato all\'intervallo di una carta ripassata\nquando la si valuta `Facile`.';

  @override
  String get deckOptionsIntervalModifier => 'Modificatore intervallo';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Questo moltiplicatore è applicato a tutte le ripetizioni, e minime variazioni\ndel suo valore rendono la pianificazione più conservativa o aggressiva.\nConsultare il manuale prima di cambiare questa opzione.';

  @override
  String get deckOptionsHardInterval => 'Intervallo difficile';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Il moltiplicatore aggiunto all\'intervallo di una ripetizione quando la si valuta `Difficile`.';

  @override
  String get deckOptionsNewInterval => 'Nuovo intervallo';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Il moltiplicatore applicato all\'intervallo di una ripetizione quando viene premuto `Ripeti`.';

  @override
  String get noteEditorSave => 'Salva';

  @override
  String get noteEditorCancel => 'Annulla';

  @override
  String get noteEditorAdd => 'Aggiungi';

  @override
  String get noteEditorDone => 'Conferma';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Carta';

  @override
  String get cardInfoCardId => 'ID carta';

  @override
  String get cardInfoNoteId => 'ID nota';

  @override
  String get cardInfoDeck => 'Mazzo';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Intervallo';

  @override
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => 'Errori';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Etichette';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Aggiunta';

  @override
  String get cardInfoFirstReview => 'Prima ripetizione';

  @override
  String get cardInfoLatestReview => 'Ripetizione più recente';

  @override
  String get cardInfoDueDate => 'Scadenza';

  @override
  String get cardInfoStatsInterval => 'Intervallo';

  @override
  String get cardInfoEase => 'Facilità';

  @override
  String get cardInfoStatsReviews => 'Ripetizioni';

  @override
  String get cardInfoStatsLapses => 'Errori';

  @override
  String get cardInfoAverageTime => 'Tempo medio di risposta';

  @override
  String get cardInfoTotalTime => 'Durata totale';

  @override
  String get cardInfoStatsType => 'Tipo di carta';

  @override
  String get cardInfoNotetype => 'Tipo di nota';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Valutazione';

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
  String get mediaCheck => 'Controlla file multimediali';

  @override
  String get mediaCheckLoading => 'Controllo i media…';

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
  String get mediaCheckDeleteUnused => 'Elimina file inutilizzati';

  @override
  String get mediaCheckConfirmTrash =>
      'Eliminare contenuto multimediale non utilizzato?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Ripristina i file eliminati';

  @override
  String get mediaCheckEmptyTrash => 'Svuota cestino';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Etichetta mancante';

  @override
  String get mediaCheckMissingTag => 'media-mancanti';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Controlla file multimediali';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Oggi';

  @override
  String get statisticsYesterday => 'Ieri';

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
  String get statisticsEaseGraph => 'Pulsanti di risposta';

  @override
  String get statisticsDifficultyGraph => 'Difficoltà';

  @override
  String get statisticsRetrievabilityGraph => 'Rammentabilità';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Stabilità';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Intervallo';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Carico giornaliero';

  @override
  String get statisticsGraphBacklog => 'Arretrato';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Ieri';

  @override
  String get statisticsPeriodWeek => 'Ultima settimana';

  @override
  String get statisticsPeriodMonth => 'Ultimo mese';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Ultimo anno';

  @override
  String get statisticsPeriodAllTime => 'Tutto il periodo';

  @override
  String get statisticsTypeLearning => 'In apprendimento';

  @override
  String get statisticsTypeRelearning => 'In riapprendimento';

  @override
  String get statisticsTypeYoung => 'Giovani';

  @override
  String get statisticsTypeMature => 'Mature';

  @override
  String get statisticsTypeFiltered => 'Filtrate';

  @override
  String get statisticsHoursTotal => 'Totale';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Corrette';

  @override
  String get statisticsRetentionFailed => 'Sbagliate';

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
  String get statisticsSavePdf => 'Salva PDF';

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
  String get statisticsPrintAverage => 'Media';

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
  String get statisticsPrintYes => 'Si';

  @override
  String get statisticsPrintNo => 'No';

  @override
  String get emptyCardsTitle => 'Carte vuote';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Nessuna carta vuota.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Elimina le carte vuote';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Eliminazione in corso...';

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
