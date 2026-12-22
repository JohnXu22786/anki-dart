// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Esperanto (`eo`).
class AppLocalizationsEo extends AppLocalizations {
  AppLocalizationsEo([String locale = 'eo']) : super(locale);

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
  String get reviewerBack => 'Antaŭa';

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
  String get collectionOpenFailed => 'Fiaskis malfermi kolekton';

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
  String get collectionDefaultDeck => 'Implicita';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Baza (en ambaŭ direktoj)';

  @override
  String get collectionBasicOptionalReversed =>
      'Baza (en unu aŭ ambaŭ direktoj)';

  @override
  String get collectionCloze => 'Truteksto';

  @override
  String get collectionFront => 'Fronto';

  @override
  String get collectionBack => 'Dorso';

  @override
  String get collectionAddReverse => 'Aldoni malan direkton';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Plia dorso';

  @override
  String get collectionComments => 'Komentoj';

  @override
  String get collectionCardOne => '1-a karto';

  @override
  String get collectionCardTwo => '2-a karto';

  @override
  String get collectionImageOcclusion => 'Vualita bildo';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Bildo';

  @override
  String get collectionHeader => 'Paĝkapo';

  @override
  String get collectionToggleMasks => 'Baskuligi maskojn';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Preferoj';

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
  String get preferencesGeneral => 'Ĝenerala';

  @override
  String get preferencesTheme => 'Haŭto';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Hela';

  @override
  String get preferencesThemeDark => 'Malhela';

  @override
  String get preferencesLanguage => 'Lingvo';

  @override
  String get preferencesLanguageSystem => 'Laŭ operaciumo';

  @override
  String get preferencesAccessibility => 'Alirebleco';

  @override
  String get preferencesBrowser => 'Kart-foliumilo';

  @override
  String get preferencesBrowserFontSize => 'Grando de tiparo de kart-foliumilo';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Vidigi dosiernomojn en kart‑foliumilo';

  @override
  String get preferencesControls => 'Stiriloj';

  @override
  String get preferencesGestures => 'Enŝalti gestojn';

  @override
  String get preferencesGesturesSummary =>
      'Asigni gestojn al agoj, kiel respondi aŭ redakti karton.';

  @override
  String get preferencesReviewer => 'Lernada ekrano';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Montri respondobutonojn';

  @override
  String get preferencesHideHardAndEasy =>
      'Kaŝi butonojn “Malfacila” kaj “Facila”';

  @override
  String get preferencesCenterVertically => 'Centrigi vertikale';

  @override
  String get preferencesAnswerButtonPosition => 'Pozicio de respondobutonoj';

  @override
  String get preferencesPositionTop => 'Supre';

  @override
  String get preferencesPositionBottom => 'Sube';

  @override
  String get preferencesPositionHidden => 'Neniu';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9-punkta frapeto';

  @override
  String get preferencesCornerGesturesSummary =>
      'Ebligi gestojn en anguloj de la ekrano';

  @override
  String get preferencesSwipeSensitivity => 'Ŝovuma sentemo';

  @override
  String get preferencesDoubleTapTimeout => 'Ignori duan frapeton antaŭ ol';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Profiloj';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Aldoni profilon';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Aldoni';

  @override
  String get deckPickerAdd => 'Aldoni';

  @override
  String get save => 'Konservi';

  @override
  String get cardTemplateEditorTitle => 'Kartotipoj';

  @override
  String get cardTemplate => 'Ŝablono';

  @override
  String get cardTemplateFrontTab => 'Demando';

  @override
  String get cardTemplateBackTab => 'Respondo';

  @override
  String get cardTemplateStylingTab => 'Stilo';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Enmeti kampon';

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
  String get cardTemplateQuestion => 'Fronto-ŝablono';

  @override
  String get cardTemplateAnswer => 'Dorso-ŝablono';

  @override
  String get cardTemplateCss => 'Stilo';

  @override
  String get cardTemplateSaved => 'Ŝanĝoj estis konservitaj.';

  @override
  String get cardTemplateDiscardTitle => 'Forĵeti ŝanĝojn?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Forĵeti';

  @override
  String get editCardTemplates => 'Redakti kartojn';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Nuligi';

  @override
  String get deckPickerCancel => 'Nuligi';

  @override
  String get rename => 'Renomi';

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
  String get close => 'Fermi';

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
  String get deckPickerTitle => 'Kartaroj';

  @override
  String get deckPickerSyncAccount => 'Samtempigi konton';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Kartaroj';

  @override
  String get searchDecks => 'Serĉi en kartaroj';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Fermi';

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
  String get addReminder => 'Aldoni memorigon';

  @override
  String get editReminder => 'Redakti memorigon pri ripetado';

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
  String get addDeckReminder => 'Aldoni memorigon';

  @override
  String get addAllDecksReminder => 'Aldoni memorigon';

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
  String get checkDatabase => 'Kontroli datumbazon';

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
  String get databaseCheckProgressTitle => 'Kontroli datumbazon';

  @override
  String get databaseCheckStageIntegrity => 'Kontrolado de kolekto...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Kontrolado de kartoj...';

  @override
  String get databaseCheckStageNotes => 'Kontrolado de notoj...';

  @override
  String get databaseCheckStageHistory => 'Kontrolado de historio...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'La datumbazo estas rekunmetita kaj optimumigita.';

  @override
  String get databaseCheckCorrupt =>
      'Kolekto estas difektita. Bonvolu vidi la gvidlibron.';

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
      other: 'Nevalidaj ecoj de $count kartoj estas korektitaj.',
      one: 'Nevalidaj ecoj de $count karto estas korektita.',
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
      other: 'Forigis $count kartojn kies notoj mankis.',
      one: 'Forigis $count karton kies noto mankis.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mankantaj kartaroj esits korektitaj.',
      one: '$count mankanta kartaro esits korektita.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notoj kun malĝusta kamponombro estas korektitaj.',
      one: '$count noto kun malĝusta kamponombro estas korektita.',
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
      other: 'Deleted $count cards with duplicate template.',
      one: 'Deleted $count card with duplicate template.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Forigis $count kartojn kun mankanta ŝablono.',
      one: 'Forigis $count karton kun mankanta ŝablono.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixed $count review entries with invalid properties.',
      one: 'Fixed $count review entry with invalid properties.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notoj kun nevalidaj UTF-8-signoj estis korektitaj.',
      one: '$count noto kun nevalidaj UTF-8-signoj estis korektita.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objektoj kun tempindiko en la estonteco estis korektitaj.',
      one: '$count objekto kun tempindiko en la estonteco estis korektita.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statistikoj';

  @override
  String get statisticsDecks => 'Kartaroj';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Plenumu la agon “Kontroli datumbazon” kaj sekve reprovu.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Lerni';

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
  String get newCards => 'Novaj';

  @override
  String get learningCards => 'Lernataj';

  @override
  String get reviewCards => 'Lernendaj';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Elŝuti publikajn kartarojn';

  @override
  String get createDeck => 'Krei kartaron';

  @override
  String get createFilteredDeck => 'Krei filtritan kartaron';

  @override
  String get create => 'Krei';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Nova nomo:';

  @override
  String get deckNameExists => 'Nomo jam ekzistas';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'ekde plej malnovaj';

  @override
  String get filteredDeckOrderRandom => 'hazarde';

  @override
  String get filteredDeckOrderIntervalsAscending => 'kreskantaj intertempoj';

  @override
  String get filteredDeckOrderIntervalsDescending =>
      'malkreskantaj intertempoj';

  @override
  String get filteredDeckOrderLapses => 'nombro de misrespondoj';

  @override
  String get filteredDeckOrderAdded => 'ordo de aldono';

  @override
  String get filteredDeckOrderDue => 'Lernendaj';

  @override
  String get filteredDeckOrderReverseAdded => 'dato de aldono';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'laŭ rememoriga probablo kreskante';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'laŭ rememoriga probablo malkreskante';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Relative overdueness';

  @override
  String get filter => 'Filtrilo';

  @override
  String get search => 'Serĉi';

  @override
  String get limitTo => 'Limigi al';

  @override
  String get cardsSelectedBy => 'kartoj elektitaj laŭ';

  @override
  String get orderAdded => 'ordo de aldono';

  @override
  String get orderDue => 'ordo de endeco';

  @override
  String get orderRandom => 'hazarde';

  @override
  String get enableSecondFilter => 'Aktivigi duan filtrilon';

  @override
  String get secondSearch => 'Filtrilo 2';

  @override
  String get secondLimit => 'Limigi al';

  @override
  String get options => 'Agordoj';

  @override
  String get rescheduleCards =>
      'Replani kartojn laŭ miaj respondoj donitaj en tiu ĉi kartaro';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Krei/ĝisdatigi tiun ĉi kartaron eĉ kiam ĝi estas malplena';

  @override
  String get build => 'Kunmeti';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Aldoni noton';

  @override
  String get browseCards => 'Foliumi kartojn';

  @override
  String get rebuildFilteredDeck => 'Rekunmeti';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Alinomi kartaron';

  @override
  String get createSubdeck => 'Krei subkartaron';

  @override
  String get deckOptions => 'Agordoj pri kartaro';

  @override
  String get deckOptionsNewLimit => 'Novaj kartoj/tago';

  @override
  String get deckOptionsReviewLimit => 'Maksimumaj ripetoj/tago';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Novaj kartoj/tago';

  @override
  String get deckOptionsReviewDeckLimit => 'Maksimumaj ripetoj/tago';

  @override
  String get deckOptionsNewTodayLimit => 'Novaj kartoj/tago';

  @override
  String get deckOptionsReviewTodayLimit => 'Maksimumaj ripetoj/tago';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Novaj kartoj ignoras limigon de ripetoj';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'Kalkuli limigojn ekde plej supera kartaro';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Dezirata memorigado';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Ignori kartojn ripetitajn antaŭ ol';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'If set, cards reviewed before the provided date will be ignored when optimizing FSRS parameters. This can be useful if you imported someone else\'s scheduling data, or have changed the way you use the answer buttons.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange => 'Replani kartojn je ŝanĝo';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Rescheduling adds a review entry to each affected card and may make many cards due. Use sparingly.';

  @override
  String get deckOptionsLearningStepsTitle => 'Lernpaŝoj';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Unu aŭ pli intertempoj, disigitaj per spacetoj. La unua intertempo estos uzita, kiam vi alklakos la butonon “Denove” ĉe nova karto, ĝi implicite estas 1 minuto. La butono “Bona” movos karton al la sekva paŝo, kiu implicite estas 10 minutoj.  Kiam ĉiuj paŝoj estos plenumitaj, la karto estiĝos ripeta karto kaj aperos je alia tago. Intertempoj kutime estos en minutoj (ekzemple `1m`) aŭ tagoj (ekzemple `2d`), sed vi ankaŭ povas uzi horojn (ekzemple `1h`) kaj sekundojn (ekzemple `30s`).';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Restarigi tiun ĉi agordon al implicita valoro';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'La intertempo por lernitaj kartoj estu almenaŭ tiel longa kiel via lasta lernpaŝo.';

  @override
  String get deckOptionsGraduatingIntervalGood =>
      'Intertempo por lernitaj kartoj';

  @override
  String get deckOptionsGraduatingIntervalEasy =>
      'Intertempo de facila respondo';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Restarigi tiun ĉi agordon al implicita valoro';

  @override
  String get deckOptionsBurySiblingsTitle => 'Kaŝado (por tago)';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'When you study a card, related cards of these types can be hidden until the next day.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Restarigi tiun ĉi agordon al implicita valoro';

  @override
  String get deckOptionsBuryNew => 'Kaŝi novajn parencajn kartojn';

  @override
  String get deckOptionsBuryNewDescription =>
      'Kaŝi rilatajn novajn kartojn ĝis la venonta tago';

  @override
  String get deckOptionsBuryReviews => 'Kaŝi ripetatajn parencajn kartojn';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Kaŝi rilatajn ripetojn ĝis la venonta tago';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Kaŝi plurtage lernatajn parencajn kartojn';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Ĉu aliaj `lernataj` kartoj de la sama noto kun intertempoj > 1 tago estos prokrastitaj je unu tago.';

  @override
  String get deckOptionsAudioTitle => 'Sono';

  @override
  String get deckOptionsAudioRevert =>
      'Restarigi tiun ĉi agordon al implicita valoro';

  @override
  String get deckOptionsDisableAutoplay => 'Ne ludi sonon aŭtomate';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Kiam aktiva, Anki ne ludos sonon aŭtomate. La sono povos esti ludita permane per alklaki/frapeti bildsimbolon de sono aŭ per uzi la agon “Reludi”.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Preterpasi demandon dum reludi respondon';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Ĉu ludi sonon de demando je uzi la agon “Reludi” dum montri dorsan flankon de la karto.';

  @override
  String get deckOptionsTimerTitle => 'Tempmezuriloj';

  @override
  String get deckOptionsTimerRevert =>
      'Restarigi tiun ĉi agordon al implicita valoro';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Maksimuma responda tempo (sekundoj)';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'La maksimuma nombro da sekundoj por registri respondon. Se respondado troigos tiun ĉi tempon – ekzemple, ĉar vi malproksimiĝos de la komputilo – la responda tempo registriĝos kiel la limigo agordita tie ĉi.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki povas plani viajn ripetojn pli efike, kiam tempo por ĉiu via respondo estas mallonga.';

  @override
  String get deckOptionsShowAnswerTimer => 'Montri tempmezurilon';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Montri tempmezurilon sur la lernada ekrano, kiu kalkulos tempon okupatan por lerni ĉiun karton.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Halti tempmezurilon post respondi';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Ĉu halti la tempmezurilon post montri respondon. Ne influas al statistikoj.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'La intertempo de facila respondo estu almenaŭ tiel longa kiel la intertempo de lernitaj kartoj.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Kiam FSRS estas aktiva, lernpaŝoj de 1 tago aŭ pli longaj estas malkonsilindaj.';

  @override
  String get deckOptionsLapsesTitle => 'misrespondoj';

  @override
  String get deckOptionsRelearningSteps => 'Relernpaŝoj';

  @override
  String get deckOptionsMinimumLapseInterval => 'Minimuma intertempo';

  @override
  String get deckOptionsLeechThreshold => 'Sojlo de forgesemaj kartoj';

  @override
  String get deckOptionsLeechAction => 'Ago por forgesemaj kartoj';

  @override
  String get deckOptionsLeechSuspendCard => 'Paŭzigi karton';

  @override
  String get deckOptionsLeechTagOnly => 'Aldoni nur etikedon';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Restarigi tiun ĉi agordon al implicita valoro';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Kiam FSRS estas aktiva, lernpaŝoj de 1 tago aŭ pli longaj estas malkonsilindaj.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'La minimuma intertempo de misrespondo estu almenaŭ tiel longa kiel via fina relernpaŝo.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Ordo de enmeto';

  @override
  String get deckOptionsNewCardOrderDue => 'laŭvice (malpli novaj kartoj unue)';

  @override
  String get deckOptionsNewCardOrderRandom => 'hazarde';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Uzante la planilon V3 estas pli bone lasi tion ĉi al “laŭvice” kaj alĝustigi la agordon “Ordo de preni novajn kartojn”.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Facilaj tagoj';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Lu.';

  @override
  String get deckOptionsEasyDayTuesday => 'Ma.';

  @override
  String get deckOptionsEasyDayWednesday => 'Me.';

  @override
  String get deckOptionsEasyDayThursday => 'Ĵa.';

  @override
  String get deckOptionsEasyDayFriday => 'Ve.';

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
  String get deckOptionsEasyDaySunday => 'Di.';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimume';

  @override
  String get deckOptionsEasyDayReduced => 'Malpli';

  @override
  String get deckOptionsEasyDayNormal => 'Norme';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Almenaŭ unu tago estu agordita al `Norme`.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Tiel longe, kiel la agordo “Replani kartojn je ŝanĝo” estos aktiva en la sekcio “FSRS”, ekzistaj ripetoj ne estos replanitaj.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Antaŭagordo';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Tiu ĉi kartaro';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Plejbonigi ĉiujn antaŭagordojn';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Plejbonigi ĉiujn antaŭagordojn';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Plejbonigi parametrojn de FSRS';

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
      other: '$reviews ripetoj',
      one: '$reviews ripeto',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Plejbonigi parametrojn de FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Parametroj de FSRS';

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
      'La liveritaj parametroj de FSRS estas eraraj. Lasu la kampon malplena por uzi implicitajn parametrojn.';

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
  String get deckOptionsFsrsHealthCheckRetry => 'Reprovi';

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
  String get deckOptionsFsrsLegacyEvaluate => 'Taksi';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Nuligi';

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
      'Nesufiĉa historio de ripetoj por plenumi tiun ĉi agon.';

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
  String get deckQuestionAction => 'Ago de demando';

  @override
  String get deckAnswerAction => 'Ago de respondo';

  @override
  String get deckSecondsToShowQuestion => 'Montri demandon por (sekundoj)';

  @override
  String get deckSecondsToShowAnswer => 'Montri respondon por (sekundoj)';

  @override
  String get deckWaitForAudio => 'Wait for audio';

  @override
  String get deckAutoAdvanceShowAnswer => 'Montri la respondon';

  @override
  String get deckAutoAdvanceShowReminder => 'montri sciigon';

  @override
  String get deckAutoAdvanceBuryCard => 'Kaŝi karton por tago';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Answer Again';

  @override
  String get deckAutoAdvanceAnswerGood => 'Answer Good';

  @override
  String get deckAutoAdvanceAnswerHard => 'Answer Hard';

  @override
  String get deckOptionsDiscardTitle => 'Forĵeti ŝanĝojn?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Rezigni';

  @override
  String get customStudy => 'Propra lernado';

  @override
  String get exportDeck => 'Elporti kartaron';

  @override
  String get exportDialogTitle => 'Elporti kartaron';

  @override
  String get exportFormat => 'Datum-aranĝo de elporto';

  @override
  String get exportScope => 'Kartaroj';

  @override
  String get allDecks => 'ĉiuj kartaroj';

  @override
  String get exportCollection => 'kolekt-pakaĵo Anki';

  @override
  String get exportApkg => 'kartar-pakaĵo Anki';

  @override
  String get exportNotes => 'notoj en plata teksto';

  @override
  String get exportCards => 'kartoj en plata teksto';

  @override
  String get export => 'Elporti';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Enporti';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Enportado de dosiero…';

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
  String get exportReadyTitle => 'Elporto estas preta';

  @override
  String get exportSave => 'Konservi';

  @override
  String get exportShare => 'Konigi';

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
  String get includeScheduling => 'Inkluzivi lerntempajn informojn';

  @override
  String get includeDeckConfigs => 'Inkluzivi antaŭagordojn de kartaroj';

  @override
  String get includeMedia => 'Inkluzivi aŭdvidaĵojn';

  @override
  String get includeLegacy =>
      'Kongruo kun pli malnovaj versioj de Anki (pli malrapide / pli grandaj dosieroj)';

  @override
  String get includeHtml => 'Inkluzivi HTML kaj ligilojn al aŭdvidaĵoj';

  @override
  String get includeTags => 'Inkluzivi etikedojn';

  @override
  String get includeDeckName => 'Inkluzivi nomon de kartaro';

  @override
  String get includeNotetypeName => 'Inkluzivi nomon de nototipo';

  @override
  String get includeGuid => 'Inkluzivi unikan identigilon';

  @override
  String get unbury => 'Malkaŝi/Malpaŭzigi';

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
  String get editDeckDescription => 'Redakti priskribon';

  @override
  String get deckDescriptionLabel => 'Priskribo';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Priskribo aktualigita';

  @override
  String get deckDescriptionDiscardTitle => 'Forĵeti ŝanĝojn?';

  @override
  String get deckDescriptionDiscardMessage => 'Forĵeti ŝanĝojn?';

  @override
  String get deckDescriptionDiscard => 'Rezigni';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Forigi kartaron';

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
  String get browserSearchHint => 'Serĉi';

  @override
  String get browserManageColumns => 'Alĝustigi kolumnojn';

  @override
  String get browserColumnOptions => 'Alĝustigi kolumnojn';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Forigi kolumnon';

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
  String get browserHistoryAllCards => 'Ĉiuj kartoj';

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
  String get browserHistoryClear => 'Forviŝi historion';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Tuta kolekto';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Kartaroj';

  @override
  String get browserFilterNoteTypes => 'Nototipoj';

  @override
  String get browserFilterTags => 'Etikedoj';

  @override
  String get browserFilterFlags => 'Flagoj';

  @override
  String get browserFilterCardStates => 'Kartostato';

  @override
  String get browserFilterFlagNone => 'Neniu indikilo';

  @override
  String get browserFilterFlagRed => 'Ruĝa';

  @override
  String get browserFilterFlagOrange => 'oranĝa';

  @override
  String get browserFilterFlagGreen => 'Verda';

  @override
  String get browserFilterFlagBlue => 'blua';

  @override
  String get browserFilterFlagPink => 'Roza';

  @override
  String get browserFilterFlagTurquoise => 'turkisa';

  @override
  String get browserFilterFlagPurple => 'viola';

  @override
  String get browserFilterCardStateNew => 'Novaj';

  @override
  String get browserFilterCardStateLearning => 'Lernataj';

  @override
  String get browserFilterCardStateReview => 'Ripeto';

  @override
  String get browserFilterCardStateBuried => 'Kaŝitaj por tago';

  @override
  String get browserFilterCardStateSuspended => 'paŭzigita';

  @override
  String get browserSaveSearch => 'Konservi serĉon';

  @override
  String get browserSavedSearches => 'Miaj serĉoj';

  @override
  String get browserSavedSearchName => 'Nomo por la nuna serĉo';

  @override
  String get browserSavedSearchDuplicate => 'Nomo jam ekzistas';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Demando';

  @override
  String get browserColumnAnswer => 'Respondo';

  @override
  String get browserColumnSortField => 'Ordiga kampo';

  @override
  String get browserColumnDeck => 'Kartaro';

  @override
  String get browserColumnTags => 'Etikedoj';

  @override
  String get browserColumnCards => 'Kartoj';

  @override
  String get browserColumnCardType => 'Kartotipo';

  @override
  String get browserColumnNoteType => 'Nototipo';

  @override
  String get browserColumnDue => 'Lernendaj';

  @override
  String get browserColumnEase => 'Facileco';

  @override
  String get browserColumnAverageEase => 'Mezuma facileco';

  @override
  String get browserColumnCardModified => 'Modifis karton';

  @override
  String get browserColumnCreated => 'Kreita';

  @override
  String get browserColumnNoteModified => 'Modifis noton';

  @override
  String get browserColumnInterval => 'Intertempo';

  @override
  String get browserColumnAverageInterval => 'Mezuma intertempo';

  @override
  String get browserColumnLapses => 'Misrespondoj';

  @override
  String get browserColumnReviews => 'Ripetado';

  @override
  String get browserColumnFsrsDifficulty => 'Malfacileco';

  @override
  String get browserColumnFsrsRetrievability => 'Rememoriga probablo';

  @override
  String get browserColumnFsrsStability => 'stabileco';

  @override
  String get browserColumnOriginalPosition => 'Pozicio';

  @override
  String get browserDueFiltered => '(filtrita)';

  @override
  String get browserNew => 'Novaj';

  @override
  String browserDueNew(int count) {
    return 'Nova #$count';
  }

  @override
  String get browserLearning => '(lernado)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount sekundo';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count sekundoj',
      one: '$count sekundo',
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
      other: '$count minutoj',
      one: '$count minuto',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount horo';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count horoj',
      one: '$count horo',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount tago';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count tagoj',
      one: '$count tago',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount monato';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count monatoj',
      one: '$count monato',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount jaro';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count jaroj',
      one: '$count jaro',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Baskuli Kartojn/Notojn';

  @override
  String get browserModeCards => 'Kartoj';

  @override
  String get browserModeNotes => 'Notoj';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Lerni';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Pasis tempo de demando';

  @override
  String get reviewerAnswerReminder => 'Pasis tempo por respondi';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Montri la respondon';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Registri';

  @override
  String get reviewerStopVoiceRecording => 'Haltigi';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Ludi';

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
  String get reviewerAgain => 'Denove';

  @override
  String get reviewerHard => 'Malfacila';

  @override
  String get reviewerGood => 'Bona';

  @override
  String get reviewerEasy => 'Facila';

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
  String get reviewerTimeboxTitle => 'Limigo de lernada tempo atingita';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: 'Lernis $reps kartojn dum $duration',
      one: 'Lernis $reps karton dum $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutoj',
      one: '$minutes minuto',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Pluigi';

  @override
  String get reviewerTimeboxFinish => 'Fini';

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
  String get browserPreviewMark => 'Baskuli markon';

  @override
  String get browserPreviewFlag => 'Indikilo';

  @override
  String get browserPreviewEdit => 'Redakti noton';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Neniu indikilo';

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
  String get browserPreviewPrevious => 'Antaŭa';

  @override
  String get browserPreviewNext => 'Sekva';

  @override
  String get browserPreviewShowAnswer => 'Montri la respondon';

  @override
  String get browserPreviewBackSideOnly => 'Baskuligi montradon de nur dorso';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current el $total';
  }

  @override
  String get browserPreview => 'Antaŭrigardi';

  @override
  String get browserEdit => 'Redakti';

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
    return 'Malfaris: $action';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Malfari: $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Refari: $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return 'Malfaris: $action';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Refari: $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Malfari';

  @override
  String get browserRedoBulkAction => 'Refari';

  @override
  String get browserSuspend => 'Daŭre kaŝi';

  @override
  String get browserBury => 'Kaŝi por tago';

  @override
  String get browserDelete => 'Forigi';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Elekti ordon de vidigo';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Aktivaj';

  @override
  String get browserSortOtherSection => 'Disponeblaj';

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
  String get noteEditorTitle => 'Redakti noton';

  @override
  String get noteEditorAddTitle => 'Aldoni noton';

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
  String get noteEditorSaving => 'Konservado de noto';

  @override
  String get noteEditorSaved => 'Noto konservita';

  @override
  String get noteEditorManageTypes => 'Administri nototipojn';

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
  String get noteEditorTags => 'Etikedoj';

  @override
  String get noteEditorEditTags => 'Redakti etikedojn';

  @override
  String get noteEditorAddTag => 'Aldoni etikedon';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Etikedo jam ekzistas';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filtri etikedojn';

  @override
  String get noteEditorDeck => 'Kartaro';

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
  String get noteEditorNoteType => 'Nototipo';

  @override
  String get noteEditorChooseDeck => 'Elekti kartaron';

  @override
  String get noteEditorFilterDecks => 'Serĉi en kartaroj';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'La unua kampo estas malplena.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Malsukcesis aldoni. Aŭ vi vualis nenion aŭ la unua kampo estas malplena.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Trutekstaj malplenoj nur funkcias kun la nototipo “truteksto”';

  @override
  String get noteEditorFieldNotCloze =>
      'Truoj estas nur uzeblaj en kampoj, kiuj uzas la filtrilon \'cloze:\'.Tio ordinare estas la unua kampo.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Farita';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Forigado de kartaro…';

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
  String get undoDeckDeletion => 'Malfari';

  @override
  String get redoDeckDeletion => 'Refari';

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
  String get undoDeckUnbury => 'Malfari';

  @override
  String get redoDeckUnbury => 'Refari';

  @override
  String get customStudyCardStateOrTag => 'Lerni laŭ kartostato aŭ etikedo';

  @override
  String get customStudyNewCardsOnly => 'Nur novaj kartoj';

  @override
  String get customStudyDueCardsOnly => 'Nur lernendaj kartoj';

  @override
  String get customStudyReviewCardsRandom =>
      'Ĉiuj ripetokartoj en hazarda ordo';

  @override
  String get customStudyAllCardsRandom =>
      'Ĉiuj kartoj en hazarda ordo (ne replani)';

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
  String get reviewAhead => 'Ripeti antaŭe';

  @override
  String get reviewAheadDays => 'Ripeti antaŭe al';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Ripeti forgesitajn kartojn';

  @override
  String get forgottenCardsDays =>
      'Ripeti kartojn, kiujn vi forgesis en la lasta(j)';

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
  String get previewNewCards => 'Antaŭmontri novajn kartojn';

  @override
  String get previewNewCardsDays =>
      'Antaŭmontri novajn kartojn, kiuj estas aldonitaj en la lasta';

  @override
  String get increaseTodaysNewLimit =>
      'Kreskigi hodiaŭan limigon de novaj kartoj';

  @override
  String get increaseTodaysReviewLimit =>
      'Kreskigi hodiaŭan limigon de ripetokartoj';

  @override
  String availableNewCards(String countString) {
    return 'Disponeblaj novaj kartoj:$countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Disponeblaj ripetendaj kartoj: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count en subkartaroj)';
  }

  @override
  String get ok => 'Bone';

  @override
  String get deckPickerOk => 'Bone';

  @override
  String get customStudyNoCards =>
      'Neniuj kartoj kongruis kun la kriterioj, kiujn vi enigis.';

  @override
  String get day => 'tago';

  @override
  String get days => 'tagoj';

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
  String get fsrsSimulatorDesiredRetention => 'Dezirata memorigado';

  @override
  String get fsrsSimulatorAdvanced => 'Advanced settings';

  @override
  String get fsrsSimulatorMaxInterval => 'Maksimuma intertempo';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Novaj kartoj ignoras limigon de ripetoj';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspend leeches';

  @override
  String get fsrsSimulatorLeechThreshold => 'Sojlo de forgesemaj kartoj';

  @override
  String get fsrsSimulatorSmooth => 'Smooth graph';

  @override
  String get fsrsSimulatorEasyDays => 'Facilaj tagoj';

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
  String get fsrsSimulatorRetentionAxis => 'Vera memorado';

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
  String get fsrsSimulatorReviewOrder => 'Ordo de ripetataj';

  @override
  String get fsrsSimulatorOptimalRetention => 'Compute optimal retention';

  @override
  String get fsrsSimulatorComputeOptimalRetention => 'Compute recommendation';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteracio: $count…';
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
  String get fsrsReviewOrderDay => 'planita dato, sekve hazarde';

  @override
  String get fsrsReviewOrderDayThenDeck => 'planita dato, sekve kartaro';

  @override
  String get fsrsReviewOrderDeckThenDay => 'kartaro, sekve planita dato';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'laŭ intertempoj kreskante';

  @override
  String get fsrsReviewOrderIntervalsDescending =>
      'laŭ intertempoj malkreskante';

  @override
  String get fsrsReviewOrderEaseAscending => 'laŭ facileco kreskante';

  @override
  String get fsrsReviewOrderEaseDescending => 'laŭ facileco malkreskante';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'laŭ rememoriga probablo kreskante';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'laŭ rememoriga probablo malkreskante';

  @override
  String get fsrsReviewOrderRandom => 'hazarde';

  @override
  String get deckOptionsDisplayOrderTitle => 'Ordo de vidigo';

  @override
  String get deckOptionsNewGatherPriority => 'Ordo de preni novajn kartojn';

  @override
  String get deckOptionsGatherDeck => 'kartaro';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'kartaro, sekve hazardaj notoj';

  @override
  String get deckOptionsGatherLowestPosition => 'laŭ pozicio kreskante';

  @override
  String get deckOptionsGatherHighestPosition => 'laŭ pozicio malkreskante';

  @override
  String get deckOptionsGatherRandomNotes => 'hazardaj notoj';

  @override
  String get deckOptionsGatherRandomCards => 'hazardaj kartoj';

  @override
  String get deckOptionsNewCardSortOrder => 'Ordo de novaj kartoj';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'kartotipo, kaj ordo de preno';

  @override
  String get deckOptionsSortGather => 'ordo de preno';

  @override
  String get deckOptionsSortTemplateThenRandom => 'kartotipo, sekve hazarde';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'hazarda noto, sekve kartotipo';

  @override
  String get deckOptionsSortRandom => 'hazarde';

  @override
  String get deckOptionsNewReviewMix => 'Ordo de novaj/ripetataj';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Ordo de plurtage lernataj/ripetataj';

  @override
  String get deckOptionsMixWithReviews => 'miksi kun ripetoj';

  @override
  String get deckOptionsMixAfterReviews => 'montri post ripetoj';

  @override
  String get deckOptionsMixBeforeReviews => 'montri antaŭ ol ripetoj';

  @override
  String get deckOptionsReviewOrder => 'Ordo de ripetataj';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'planita dato, sekve hazarde';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'planita dato, sekve kartaro';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'kartaro, sekve planita dato';

  @override
  String get deckOptionsReviewIntervalsAscending => 'laŭ intertempoj kreskante';

  @override
  String get deckOptionsReviewIntervalsDescending =>
      'laŭ intertempoj malkreskante';

  @override
  String get deckOptionsReviewEaseAscending => 'laŭ facileco kreskante';

  @override
  String get deckOptionsReviewEaseDescending => 'laŭ facileco malkreskante';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'facilaj kartoj unue';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'malfacilaj kartoj unue';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'laŭ rememoriga probablo kreskante';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'laŭ rememoriga probablo malkreskante';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Relative overdueness';

  @override
  String get deckOptionsReviewRandom => 'hazarde';

  @override
  String get deckOptionsReviewAdded => 'ordo de aldono';

  @override
  String get deckOptionsReviewReverseAdded => 'dato de aldono';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Altnivelaj';

  @override
  String get deckOptionsAdvancedRevert =>
      'Restarigi tiun ĉi agordon al implicita valoro';

  @override
  String get deckOptionsCustomScheduling => 'Propra planilo';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Influas la tutan kolekton. Uzu nur je via risko!';

  @override
  String get deckOptionsMaximumInterval => 'Maksimuma intertempo';

  @override
  String get deckOptionsHistoricalRetention => 'Historia memorigado';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Kiam parto da via historio de ripetoj mankas, FSRS devas plenigi la mankojn. Implicite ĝi supozos, ke dum tiuj estintaj ripetoj vi memoris 90% de lern-materialo. Se via historia memorigado estis signife pli aŭ malpli granda ol 90%, alĝustigi tiun ĉi agordon ebligos al FSRS pli bone proksimumigi la mankajn ripetojn.\n\nVia historio de ripetoj povas esti nekompleta pro du kialoj:\n1. Vi uzas la agordon “Ignori kartojn ripetitajn antaŭ ol…”.\n2. Vi forviŝis historion de ripetoj por liberigi spacon aŭ vi enportis materialon el alia period-ripeta programo.\n\nLa dua kialo estas malofta, do escepte se vi uzis la agordon “Ignori…”, vi ne devas alĝustigi tiun ĉi agordon.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'La maksimuma nombro da tagoj, kiom ripetata karto atendos ĝis la sekva ripeto. Kiam la limigo estos atingita, prokrastoj por `Malfacila`, `Bona` kaj `Facila` estos egalaj. Ju malpli alta tiu ĉi agordo estos, des pli granda estos via necesa peno.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Maksimuma intertempo malpli longa ol 6 monatoj ne estas konsilinda.';

  @override
  String get deckOptionsStartingEase => 'Komenca facileco';

  @override
  String get deckOptionsStartingEaseDescription =>
      'La facilec-obligilo por novaj kartoj. Implicite presi la butonon `Bona` ĉe nove lernita karto prokrastos la sekvan ripeton je 2,5 × antaŭa intertempo.';

  @override
  String get deckOptionsEasyBonus => 'Facileca premio';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Kroma obligilo, kiu aplikiĝas al intertempo de ripetata karto, al kiu via respondo estas `Facila`.';

  @override
  String get deckOptionsIntervalModifier => 'Modifilo de intertempo';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Tiu ĉi obligilo aplikiĝas al ĉiuj ripetataj kartoj. Delikataj modifoj al ĝi kaŭzos Anki plani ripetojn pli konserveme aŭ pli agrese. Legu la gvidlibron antaŭ ol modifi tiun ĉi agordon.';

  @override
  String get deckOptionsHardInterval => 'Intertempo de malfacila respondo';

  @override
  String get deckOptionsHardIntervalDescription =>
      'La obligilo, kiu aplikiĝas al intertempo de ripetata karto, al kiu via respondo estas `Malfacila`.';

  @override
  String get deckOptionsNewInterval => 'Intertempo por nova karto';

  @override
  String get deckOptionsNewIntervalDescription =>
      'La obligilo, kiu aplikiĝas al intertempo de ripetata karto, al kiu via respondo estas `Denove`.';

  @override
  String get noteEditorSave => 'Konservi';

  @override
  String get noteEditorCancel => 'Nuligi';

  @override
  String get noteEditorAdd => 'Add';

  @override
  String get noteEditorDone => 'Konfirmi';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Karto';

  @override
  String get cardInfoCardId => 'Karta identigilo';

  @override
  String get cardInfoNoteId => 'Nota identigilo';

  @override
  String get cardInfoDeck => 'Kartaro';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Intertempo';

  @override
  String get cardInfoReviews => 'Ripetado';

  @override
  String get cardInfoLapses => 'Misrespondoj';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Etikedoj';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Aldonita';

  @override
  String get cardInfoFirstReview => 'Unua ripeto';

  @override
  String get cardInfoLatestReview => 'Lasta ripeto';

  @override
  String get cardInfoDueDate => 'Lernenda';

  @override
  String get cardInfoStatsInterval => 'Intertempo';

  @override
  String get cardInfoEase => 'Facileco';

  @override
  String get cardInfoStatsReviews => 'Ripetoj';

  @override
  String get cardInfoStatsLapses => 'Misrespondoj';

  @override
  String get cardInfoAverageTime => 'Mezuma respondotempo';

  @override
  String get cardInfoTotalTime => 'Suma tempo';

  @override
  String get cardInfoStatsType => 'Kartotipo';

  @override
  String get cardInfoNotetype => 'Nototipo';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Pritakso';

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
  String get mediaCheck => 'Kontroli aŭdvidaĵojn';

  @override
  String get mediaCheckLoading => 'Kontrolado de aŭdvidaĵoj…';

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
  String get mediaCheckDeleteUnused => 'Forigi neuzatajn dosierojn';

  @override
  String get mediaCheckConfirmTrash => 'Ĉu forigi neuzatajn aŭdvidaĵojn?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Restarigi forigitajn';

  @override
  String get mediaCheckEmptyTrash => 'Malplenigi rubujon';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Etikedi mankajn';

  @override
  String get mediaCheckMissingTag => 'aŭdvidaĵo_mankas';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Kontroli aŭdovidaĵojn';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Hodiaŭ';

  @override
  String get statisticsYesterday => 'Hieraŭ';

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
  String get statisticsEaseGraph => 'Respondobutonoj';

  @override
  String get statisticsDifficultyGraph => 'Malfacileco';

  @override
  String get statisticsRetrievabilityGraph => 'Rememoriga probablo';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'stabileco';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Variejo';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Taga prognozo';

  @override
  String get statisticsGraphBacklog => 'malfruaĵoj';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Hieraŭ';

  @override
  String get statisticsPeriodWeek => 'Antaŭa semajno';

  @override
  String get statisticsPeriodMonth => 'Antaŭa monato';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Antaŭa jaro';

  @override
  String get statisticsPeriodAllTime => 'Tuta tempo';

  @override
  String get statisticsTypeLearning => 'Lernataj';

  @override
  String get statisticsTypeRelearning => 'Relernataj';

  @override
  String get statisticsTypeYoung => 'Junaj';

  @override
  String get statisticsTypeMature => 'Maljunaj';

  @override
  String get statisticsTypeFiltered => 'Filtritaj';

  @override
  String get statisticsHoursTotal => 'Sumo';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Ĝustaj';

  @override
  String get statisticsRetentionFailed => 'Malĝustaj';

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
  String get statisticsSavePdf => 'Konservi kiel PDF';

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
  String get statisticsPrintAverage => 'Meznombro';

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
  String get statisticsPrintYes => 'Jes';

  @override
  String get statisticsPrintNo => 'Ne';

  @override
  String get emptyCardsTitle => 'Malplenaj kartoj';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Neniu malplena karto.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Forigi malplenajn kartojn';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Forigado…';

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
