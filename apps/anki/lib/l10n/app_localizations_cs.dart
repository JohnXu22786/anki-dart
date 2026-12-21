// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class AppLocalizationsCs extends AppLocalizations {
  AppLocalizationsCs([String locale = 'cs']) : super(locale);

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
  String get reviewerBack => 'Zpět';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'Začínáme';

  @override
  String get tryAgain => 'Zkusit znovu';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'Kolekce není otevřena';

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
  String get collectionDefaultDeck => 'Výchozí';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Základní (plus obrácená karta)';

  @override
  String get collectionBasicOptionalReversed =>
      'Základní (plus volitelná obrácená karta)';

  @override
  String get collectionCloze => 'Doplňovačka';

  @override
  String get collectionFront => 'Líc';

  @override
  String get collectionBack => 'Rub';

  @override
  String get collectionAddReverse => 'Přidat rub karty';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Rub extra';

  @override
  String get collectionComments => 'Komentář';

  @override
  String get collectionCardOne => 'Karta 1';

  @override
  String get collectionCardTwo => 'Karta 2';

  @override
  String get collectionImageOcclusion => 'Okluze obrázku';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Obrázek';

  @override
  String get collectionHeader => 'Záhlaví';

  @override
  String get collectionToggleMasks => 'Přepnout masky';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Předvolby';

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
  String get preferencesGeneral => 'Obecné';

  @override
  String get preferencesTheme => 'Motiv';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Světlý';

  @override
  String get preferencesThemeDark => 'Tmavý';

  @override
  String get preferencesLanguage => 'Jazyk';

  @override
  String get preferencesLanguageSystem => 'Jazyk systému';

  @override
  String get preferencesAccessibility => 'Usnadnění přístupu';

  @override
  String get preferencesBrowser => 'Prohlížeč karet';

  @override
  String get preferencesBrowserFontSize => 'Velikost písma v prohlížení';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Zobrazit názvy souborů v prohlížeči karet';

  @override
  String get preferencesControls => 'Ovládání';

  @override
  String get preferencesGestures => 'Povolit gesta';

  @override
  String get preferencesGesturesSummary =>
      'Přiřazení gest akcím, jako je odpovídání a úprava karet';

  @override
  String get preferencesReviewer => 'Obrazovka učení';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Zobrazit tlačítka odpovědí';

  @override
  String get preferencesHideHardAndEasy => 'Skrýt tlačítka „Těžké“ a „Snadné“';

  @override
  String get preferencesCenterVertically => 'Zarovnání na střed';

  @override
  String get preferencesAnswerButtonPosition => 'Pozice tlačítek odpovědí';

  @override
  String get preferencesPositionTop => 'Nahoře';

  @override
  String get preferencesPositionBottom => 'Dole';

  @override
  String get preferencesPositionHidden => 'Žádné';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'Devítibodový dotyk';

  @override
  String get preferencesCornerGesturesSummary =>
      'Povolí dotyková gesta v rozích obrazovky';

  @override
  String get preferencesSwipeSensitivity => 'Citlivost tažení';

  @override
  String get preferencesDoubleTapTimeout => 'Čas dvojklepnutí';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Profily';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Přidat profil';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Přidat';

  @override
  String get deckPickerAdd => 'Přidat';

  @override
  String get save => 'Uložit';

  @override
  String get cardTemplateEditorTitle => 'Typ karet';

  @override
  String get cardTemplate => 'Šablona';

  @override
  String get cardTemplateFrontTab => 'Otázka';

  @override
  String get cardTemplateBackTab => 'Odpověď';

  @override
  String get cardTemplateStylingTab => 'Styl';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Vložit pole';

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
  String get cardTemplateQuestion => 'Šablona líce';

  @override
  String get cardTemplateAnswer => 'Šablona rubu';

  @override
  String get cardTemplateCss => 'Styl';

  @override
  String get cardTemplateSaved => 'Změny uloženy.';

  @override
  String get cardTemplateDiscardTitle => 'Zahodit změny?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Zahodit';

  @override
  String get editCardTemplates => 'Upravit karty';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Zrušit';

  @override
  String get deckPickerCancel => 'Zrušit';

  @override
  String get rename => 'Přejmenovat';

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
  String get close => 'Zavřít';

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
  String get deckPickerTitle => 'Balíčky';

  @override
  String get deckPickerSyncAccount => 'Synchronizovat účet';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Balíčky';

  @override
  String get searchDecks => 'Hledat balíčky';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Zavřít';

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
  String get addReminder => 'Přidat upomínku';

  @override
  String get editReminder => 'Upravit upomínku opakování';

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
  String get addDeckReminder => 'Přidat upomínku';

  @override
  String get addAllDecksReminder => 'Přidat upomínku';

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
  String get checkDatabase => 'Zkontrolovat databázi';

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
  String get databaseCheckProgressTitle => 'Zkontrolovat databázi';

  @override
  String get databaseCheckStageIntegrity => 'Kontroluje se kolekce…';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Kontrolují se karty…';

  @override
  String get databaseCheckStageNotes => 'Kontrolují se poznámky…';

  @override
  String get databaseCheckStageHistory => 'Kontroluje se historie…';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'Databáze zrekonstruována a optimalizována.';

  @override
  String get databaseCheckCorrupt =>
      'Kolekce je poškozena. Nahlédněte prosím do manuálu.';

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
      other: 'Opraveno $count karet s nesprávnými vlastnostmi.',
      many: 'Opraveno $count karty s nesprávnými vlastnostmi.',
      few: 'Opraveny $count karty s nesprávnými vlastnostmi.',
      one: 'Opravena $count karta s nesprávnými vlastnostmi.',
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
      other: 'Odstraněno $count karet s chybějící poznámkou.',
      many: 'Odstraněno $count karet s chybějící poznámkou.',
      few: 'Odstraněny $count karty s chybějící poznámkou.',
      one: 'Odstraněna $count karta s chybějící poznámkou.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Opraveno $count chybějících balíčků.',
      few: 'Opraveny $count chybějící balíčky.',
      one: 'Opraven $count chybějící balíček.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Opraveno $count poznámek se špatným počtem polí.',
      few: 'Opraveny $count poznámky se špatným počtem polí.',
      one: 'Opravena $count poznámka se špatným počtem polí.',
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
      other: 'Odstraněno $count karet s duplicitní šablonou.',
      few: 'Odstraněny $count karty s duplicitní šablonou.',
      one: 'Odstraněna $count karta s duplicitní šablonou.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Odstraněno $count karet s chybějící šablonou.',
      many: 'Odstraněno $count karet s chybějící šablonou.',
      few: 'Odstraněny $count karty s chybějící šablonou.',
      one: 'Odstraněna $count karta s chybějící šablonou.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Opraveno $count zápisů opakování s nesprávnými vlastnostmi.',
      few: 'Opraveny $count zápisy opakování s nesprávnými vlastnostmi.',
      one: 'Opraven $count zápis opakování s nesprávnými vlastnostmi.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Opraveno $count poznámek s neplatnými znaky utf8.',
      few: 'Opraveny $count poznámky s neplatnými znaky utf8.',
      one: 'Opravena $count poznámka s neplatnými znaky utf8.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Opraveno $count objektů s časovým razítkem v budoucnosti.',
      few: 'Opraveny $count objekty s časovým razítkem v budoucnosti.',
      one: 'Opraven $count objekt s časovým razítkem v budoucnosti.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statistiky';

  @override
  String get statisticsDecks => 'Balíčky';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Prosím použijte funkci Zkontrolovat databázi, poté to zkuste znovu.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Studovat';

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
  String get newCards => 'Nové';

  @override
  String get learningCards => 'Učení';

  @override
  String get reviewCards => 'Ke zkoušení';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Získat sdílené balíčky';

  @override
  String get createDeck => 'Vytvořit balíček';

  @override
  String get createFilteredDeck => 'Vytvořit filtrovaný balíček';

  @override
  String get create => 'Vytvořit';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Nový název:';

  @override
  String get deckNameExists => 'Název již existuje';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Nejstarší zobrazit nejdříve';

  @override
  String get filteredDeckOrderRandom => 'Náhodně';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Zvyšujícího se intervalu';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Snižujícího se intervalu';

  @override
  String get filteredDeckOrderLapses => 'Nejvíce zapomínaných';

  @override
  String get filteredDeckOrderAdded => 'Pořadí přidání';

  @override
  String get filteredDeckOrderDue => 'Ke zkoušení';

  @override
  String get filteredDeckOrderReverseAdded => 'Poslední přidané nejdříve';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Zapamatování vzestupně';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Zapamatování sestupně';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Relativní zpožděnost';

  @override
  String get filter => 'Filtrovat';

  @override
  String get search => 'Hledat';

  @override
  String get limitTo => 'Omezit na';

  @override
  String get cardsSelectedBy => 'karet setříděných podle';

  @override
  String get orderAdded => 'Pořadí přidání';

  @override
  String get orderDue => 'Pořadí opakování';

  @override
  String get orderRandom => 'Náhodně';

  @override
  String get enableSecondFilter => 'Zapnout druhý filtr';

  @override
  String get secondSearch => 'Filtr 2';

  @override
  String get secondLimit => 'Omezit na';

  @override
  String get options => 'Možnosti';

  @override
  String get rescheduleCards =>
      'Přeplánování karet založené na mých odpovědích v tomto balíčku';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Vytvořit/aktualizovat tento balíček i když je prázdný';

  @override
  String get build => 'Sestavit';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Přidat poznámku';

  @override
  String get browseCards => 'Procházet karty';

  @override
  String get rebuildFilteredDeck => 'Znovu sestavit';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Přejmenovat balíček';

  @override
  String get createSubdeck => 'Vytvořit podřízený balíček';

  @override
  String get deckOptions => 'Možnosti balíčku';

  @override
  String get deckOptionsNewLimit => 'Nové karty za den';

  @override
  String get deckOptionsReviewLimit => 'Maximum opakování za den';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Nové karty za den';

  @override
  String get deckOptionsReviewDeckLimit => 'Maximum opakování za den';

  @override
  String get deckOptionsNewTodayLimit => 'Nové karty za den';

  @override
  String get deckOptionsReviewTodayLimit => 'Maximum opakování za den';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Nové karty ignorují limit opakování';

  @override
  String get deckOptionsApplyAllParentLimits => 'Limity začínají odshora';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Požadovaná retence';

  @override
  String get deckOptionsIgnoreBeforeDate => 'Ignorovat opakování před';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Je-li nastaveno, karty opakované před uvedeným datem budou ignorovány při optimalizaci FSRS parametrů.\nTo může být užitečné, pokud jste importovali data plánování někoho jiného nebo jste změnili způsob, jakým používáte tlačítka odpovědí.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange => 'Přeplánovat karty po změně';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'V závislosti na vaší požadované retenci může toto vyústit ve velké množství karet, které budou ke zkoušení, takže toto není doporučeno, když poprvé přepínáte ze SM2.';

  @override
  String get deckOptionsLearningStepsTitle => 'Kroky učení';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Jedna nebo více prodlev oddělených mezerami. První prodleva se použije,\nkdyž na nové kartě stisknete tlačítko `Znovu`, a ve výchozím nastavení je 1 minuta.\nTlačítko `Dobré` posune kartu do dalšího kroku, který je ve výchozím nastavení 10 minut.\nJakmile se projdou všechny kroky, karta se stane opakovanou kartou a\nobjeví se v jiný den. Prodlevy jsou obvykle v minutách (např. `1m`) nebo dnech (např. `2d`), ale hodiny (např `1h`) a sekundy (např. `30s`) jsou také podporovány.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Obnovit toto nastavení na výchozí hodnotu.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Interval absolvování by měl být nejméně stejně dlouhý jako poslední krok učení.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Interval absolvování';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Interval pro snadné';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Obnovit toto nastavení na výchozí hodnotu.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Přeskakování';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'When you study a card, related cards of these types can be hidden until the next day.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Obnovit toto nastavení na výchozí hodnotu.';

  @override
  String get deckOptionsBuryNew => 'Odložit nové příbuzné karty na další den';

  @override
  String get deckOptionsBuryNewDescription =>
      'Přeskočit příbuzné nové karty do příštího dne';

  @override
  String get deckOptionsBuryReviews =>
      'Odložit opakované příbuzné karty na další den';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Přeskočit příbuzná opakování do příštího dne';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Odložit učené příbuzné karty na další den';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Jestli ostatní `učené` karty stejné poznámky s intervalem >1 den\nbudou odloženy na další den.';

  @override
  String get deckOptionsAudioTitle => 'Zvuk';

  @override
  String get deckOptionsAudioRevert =>
      'Obnovit toto nastavení na výchozí hodnotu.';

  @override
  String get deckOptionsDisableAutoplay => 'Nepřehrávat zvuk automaticky';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Je-li povoleno, Anki nepřehraje zvuk automaticky.\nJe možné ho přehrát ručně kliknutím/stisknutím ikony zvuku nebo použitím akce přehrát zvuk.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Přeskočit otázku, když se přehrává odpověď';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Zda má být zvuk v otázce přehrán, když se zvuk přehrává znovu během\nprohlížení strany karty s odpovědí.';

  @override
  String get deckOptionsTimerTitle => 'Časovač';

  @override
  String get deckOptionsTimerRevert =>
      'Obnovit toto nastavení na výchozí hodnotu.';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Maximální čas odpovědi v sekundách';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Maximální počet sekund, které se zaznamenají u jednoho opakování.\nJestliže odpověď přesahuje tento čas (protože například odejdete od\nobrazovky), bude zaznamenán nastavený limit.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki může plánovat Vaše opakování účinněji, když máte krátké otázky.';

  @override
  String get deckOptionsShowAnswerTimer => 'Zobrazovat čas odpovědi';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Na obrazovce opakování zobrazit časovač, který počítá sekundy\nstrávené opakováním každé karty.';

  @override
  String get deckOptionsStopTimerOnAnswer => 'Zastavit časovač po odpovědi';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Jestli se má časovač zastavit, když se zobrazí odpověď.\nNeovlivní to statistiky.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Interval pro snadné by měl být nejméně stejně dlouhý jako interval absolvování.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Je-li FSRS povoleno, kroky učení delší než 1 den nejsou doporučeny.';

  @override
  String get deckOptionsLapsesTitle => 'chyb';

  @override
  String get deckOptionsRelearningSteps => 'Kroky znovu učených';

  @override
  String get deckOptionsMinimumLapseInterval => 'Minimální interval';

  @override
  String get deckOptionsLeechThreshold => 'Práh pro pijavice';

  @override
  String get deckOptionsLeechAction => 'Akce pro pijavice';

  @override
  String get deckOptionsLeechSuspendCard => 'Vyřadit kartu';

  @override
  String get deckOptionsLeechTagOnly => 'Pouze označit štítkem';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Obnovit toto nastavení na výchozí hodnotu.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Je-li FSRS povoleno, kroky učení delší než 1 den nejsou doporučeny.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Minimální interval chyby by měl být nejméně stejně dlouhý jako poslední krok znovu učených.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Pořadí vkládání';

  @override
  String get deckOptionsNewCardOrderDue => 'Postupně (nejstarší karty první)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Náhodně';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'S V3 plánovačem je lepší nechat toto nastavení na postupně\na upravit místo toho pořadí nabíraní nových karet.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Snadné dny';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Pondělí';

  @override
  String get deckOptionsEasyDayTuesday => 'Úterý';

  @override
  String get deckOptionsEasyDayWednesday => 'Středa';

  @override
  String get deckOptionsEasyDayThursday => 'Čtvrtek';

  @override
  String get deckOptionsEasyDayFriday => 'Pátek';

  @override
  String get deckOptionsEasyDaySaturday => 'Sobota';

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
  String get deckOptionsEasyDaySunday => 'Neděle';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimální';

  @override
  String get deckOptionsEasyDayReduced => 'Snížené';

  @override
  String get deckOptionsEasyDayNormal => 'Normální';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Alespoň jeden den by měl být nastaven na \'Normální\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Stávající opakování nebudou přeplánována, pokud \'Přeplánovat karty po změně\' není povoleno v nastavení FSRS.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Předvolba';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Tento balíček';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimalizovat všechny předvolby';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Optimalizovat všechny předvolby';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Optimalizovat FSRS váhy';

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
      other: '$percent% z $reviews opakování',
      few: '$percent% ze $reviews opakování',
      one: '$percent% z $reviews opakování',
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
    return 'Optimalizuje se předvolba $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews opakování',
      many: '$reviews opakování',
      few: '$reviews opakování',
      one: '$reviews opakování',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Optimalizovat FSRS váhy';

  @override
  String get deckOptionsFsrsParameters => 'Váhy modelu';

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
      'Zadané parametry FSRS jsou neplatné. Ponechte je prázdné, použijí se tak výchozí parametry.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Při optimalizaci zkontrolovat zdraví';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Opakovat';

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
      'FSRS parametry se nyní zdají být optimální.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Nebyla nalezena žádná opakování. Ujistěte se, že je toto předvolba přiřazena ke všem balíčkům (včetně podřízených balíčků), které chcete optimalizovat, a zkuste to znovu.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Kontrola zdraví:\nFSRS se může dobře přizpůsobit vaší paměti.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Kontrola zdraví:\nPro FSRS je obtížné předvídat vaši paměť. Doporučení:\n\n- Vyřaďte pijavice nebo změňte jejich formulace.\n- Tlačítka odpovědí používejte důsledně. Mějte na paměti, že „těžké“ je známka správné odpovědi, nikoliv špatné odpovědi.\n- Než se budete učit nazpaměť, porozumějte.\n\nPokud se budete řídit těmito doporučeními, výkon se v průběhu několika následujících měsíců obvykle zlepší.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Vyhodnotit';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Zrušit';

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
      'Nebyla nalezena žádná opakování. Ujistěte se, že je toto předvolba přiřazena ke všem balíčkům (včetně podřízených balíčků), které chcete optimalizovat, a zkuste to znovu.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'K provedení této operace není dostatečná historie opakování.';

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
  String get deckQuestionAction => 'Akce po otázce';

  @override
  String get deckAnswerAction => 'Akce po odpovědi';

  @override
  String get deckSecondsToShowQuestion =>
      'Počet sekund, po které je zobrazena otázka';

  @override
  String get deckSecondsToShowAnswer =>
      'Počet sekund, po které je zobrazena odpověď';

  @override
  String get deckWaitForAudio => 'Čekat na zvukovou stopu';

  @override
  String get deckAutoAdvanceShowAnswer => 'Zobrazit odpověď';

  @override
  String get deckAutoAdvanceShowReminder => 'Zobrazit upomínku';

  @override
  String get deckAutoAdvanceBuryCard => 'Přeskočit kartu';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Odpovědět znovu';

  @override
  String get deckAutoAdvanceAnswerGood => 'Odpovědět dobré';

  @override
  String get deckAutoAdvanceAnswerHard => 'Odpovědět těžké';

  @override
  String get deckOptionsDiscardTitle => 'Zahodit změny?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Zahodit';

  @override
  String get customStudy => 'Vlastní studium';

  @override
  String get exportDeck => 'Export balíčku';

  @override
  String get exportDialogTitle => 'Export balíčku';

  @override
  String get exportFormat => 'Formát pro Export';

  @override
  String get exportScope => 'Balíčky';

  @override
  String get allDecks => 'Všechny balíčky';

  @override
  String get exportCollection => 'Balík Anki kolekce';

  @override
  String get exportApkg => 'Balíček Anki';

  @override
  String get exportNotes => 'Poznámky jako prostý text';

  @override
  String get exportCards => 'Karty jako prostý text';

  @override
  String get export => 'Exportovat';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Importovat';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Importuje se soubor...';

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
  String get exportReadyTitle => 'Export připraven';

  @override
  String get exportSave => 'Uložit';

  @override
  String get exportShare => 'Sdílet';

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
  String get includeScheduling => 'Zachovat informace o plánování';

  @override
  String get includeDeckConfigs => 'Zahrnout předvolby balíčku';

  @override
  String get includeMedia => 'Zahrnout multimédia';

  @override
  String get includeLegacy =>
      'Podporovat starší verze Anki (pomalejší/větší soubory)';

  @override
  String get includeHtml => 'Zahrnout HTML a odkazy na multimédia';

  @override
  String get includeTags => 'Zahrnout štítky';

  @override
  String get includeDeckName => 'Zahrnout název balíčku';

  @override
  String get includeNotetypeName => 'Zahrnout název typu poznámky';

  @override
  String get includeGuid => 'Zahrnout unikátní identifikátor';

  @override
  String get unbury => 'Zrušit přeskočení/vyřazení';

  @override
  String get createShortcut => 'Vytvořit zástupce';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Vaše domovská obrazovka neumožňuje AnkiDroidu přidávat zástupce';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Chyba při přidávání zástupce: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Upravit popisek';

  @override
  String get deckDescriptionLabel => 'Popisek';

  @override
  String get deckDescriptionMarkdown => 'Formátovat jako Markdown';

  @override
  String get deckDescriptionSaved => 'Popis aktualizován';

  @override
  String get deckDescriptionDiscardTitle => 'Zahodit změny?';

  @override
  String get deckDescriptionDiscardMessage => 'Zahodit změny?';

  @override
  String get deckDescriptionDiscard => 'Zahodit';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Odstranit balíček';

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
  String get browserSearchHint => 'Hledat';

  @override
  String get browserManageColumns => 'Spravovat sloupce';

  @override
  String get browserColumnOptions => 'Spravovat sloupce';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Odebrat sloupec';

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
  String get browserHistoryAllCards => 'Všechny karty';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'Zobrazit více';

  @override
  String get browserHistoryShowLess => 'Zobrazit méně';

  @override
  String get browserHistoryClear => 'Vymazat historii';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Celá kolekce';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Balíčky';

  @override
  String get browserFilterNoteTypes => 'Typy poznámek';

  @override
  String get browserFilterTags => 'Štítky';

  @override
  String get browserFilterFlags => 'Příznaky';

  @override
  String get browserFilterCardStates => 'Stav karty';

  @override
  String get browserFilterFlagNone => 'Žádný příznak';

  @override
  String get browserFilterFlagRed => 'Červený';

  @override
  String get browserFilterFlagOrange => 'Oranžový';

  @override
  String get browserFilterFlagGreen => 'Zelený';

  @override
  String get browserFilterFlagBlue => 'Modrý';

  @override
  String get browserFilterFlagPink => 'Růžový';

  @override
  String get browserFilterFlagTurquoise => 'Tyrkysový';

  @override
  String get browserFilterFlagPurple => 'Purpurový';

  @override
  String get browserFilterCardStateNew => 'Nové';

  @override
  String get browserFilterCardStateLearning => 'Učení';

  @override
  String get browserFilterCardStateReview => 'Opakování';

  @override
  String get browserFilterCardStateBuried => 'Přeskočené';

  @override
  String get browserFilterCardStateSuspended => 'Vyřazené';

  @override
  String get browserSaveSearch => 'Uložit hledání';

  @override
  String get browserSavedSearches => 'Moje hledání';

  @override
  String get browserSavedSearchName => 'Název aktuálního hledání';

  @override
  String get browserSavedSearchDuplicate => 'Název již existuje';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Otázka';

  @override
  String get browserColumnAnswer => 'Odpověď';

  @override
  String get browserColumnSortField => 'Pole třídění';

  @override
  String get browserColumnDeck => 'Balíček';

  @override
  String get browserColumnTags => 'Štítky';

  @override
  String get browserColumnCards => 'Karty';

  @override
  String get browserColumnCardType => 'Typ karty';

  @override
  String get browserColumnNoteType => 'Typ poznámky';

  @override
  String get browserColumnDue => 'Ke zkoušení';

  @override
  String get browserColumnEase => 'Snadnost';

  @override
  String get browserColumnAverageEase => 'Průměrná snadnost';

  @override
  String get browserColumnCardModified => 'Karta upravena';

  @override
  String get browserColumnCreated => 'Vytvořeno';

  @override
  String get browserColumnNoteModified => 'Poznámka upravena';

  @override
  String get browserColumnInterval => 'Interval';

  @override
  String get browserColumnAverageInterval => 'Průměrný interval';

  @override
  String get browserColumnLapses => 'Chyby';

  @override
  String get browserColumnReviews => 'Opakování';

  @override
  String get browserColumnFsrsDifficulty => 'Obtížnost';

  @override
  String get browserColumnFsrsRetrievability => 'Zapamatování';

  @override
  String get browserColumnFsrsStability => 'Stabilita';

  @override
  String get browserColumnOriginalPosition => 'Umístění';

  @override
  String get browserDueFiltered => '(filtrováno)';

  @override
  String get browserNew => 'Nové';

  @override
  String browserDueNew(int count) {
    return 'Nové #$count';
  }

  @override
  String get browserLearning => '(učí se)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount sekunda';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count sekund',
      many: '$count sekundy',
      few: '$count sekundy',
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
      other: '$count minut',
      many: '$count minuty',
      few: '$count minuty',
      one: '$count minuta',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount hodina';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count hodin',
      many: '$count hodiny',
      few: '$count hodiny',
      one: '$count hodina',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount den';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count dní',
      many: '$count dne',
      few: '$count dny',
      one: '$count den',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount měsíc';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count měsíců',
      many: '$count měsíce',
      few: '$count měsíce',
      one: '$count měsíc',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount rok';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count let',
      many: '$count roku',
      few: '$count roky',
      one: '$count rok',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Přepnout zobrazení Karet/Poznámek';

  @override
  String get browserModeCards => 'Karty';

  @override
  String get browserModeNotes => 'Poznámky';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Studovat';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Čas otázky vypršel';

  @override
  String get reviewerAnswerReminder => 'Čas odpovědi vypršel';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Zobrazit odpověď';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Nahrát';

  @override
  String get reviewerStopVoiceRecording => 'Zastavit';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Přehrát';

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
  String get reviewerAgain => 'Znovu';

  @override
  String get reviewerHard => 'Těžké';

  @override
  String get reviewerGood => 'Dobré';

  @override
  String get reviewerEasy => 'Snadné';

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
  String get reviewerTimeboxTitle => 'Časové omezení dosaženo';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps karet studováno za $duration',
      many: '$reps karty studováno za $duration',
      few: '$reps karty studovány za $duration',
      one: '$reps karta studována za $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minut',
      many: '$minutes minuty',
      few: '$minutes minuty',
      one: '$minutes minuta',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Pokračovat';

  @override
  String get reviewerTimeboxFinish => 'Skončit';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'Zkusit znovu';

  @override
  String get browserPreviewMark => 'Přepnout označení';

  @override
  String get browserPreviewFlag => 'Příznak';

  @override
  String get browserPreviewEdit => 'Upravit poznámku';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Žádný příznak';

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
  String get browserPreviewPrevious => 'Zpět';

  @override
  String get browserPreviewNext => 'Další';

  @override
  String get browserPreviewShowAnswer => 'Zobrazit odpověď';

  @override
  String get browserPreviewBackSideOnly => 'Přepnout pouze zadní stranu';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current z $total';
  }

  @override
  String get browserPreview => 'Náhled';

  @override
  String get browserEdit => 'Upravit';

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
    return '$action vráceno';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Zpět $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Znovu $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action vráceno';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Znovu $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Vrátit zpět';

  @override
  String get browserRedoBulkAction => 'Znovu';

  @override
  String get browserSuspend => 'Vyřadit';

  @override
  String get browserBury => 'Přeskočit';

  @override
  String get browserDelete => 'Odstranit';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Zvolte řazení';

  @override
  String get browserSortNoOrdering => 'Žádné řazení';

  @override
  String get browserSortActiveSection => 'Aktivní';

  @override
  String get browserSortOtherSection => 'Dostupné';

  @override
  String get browserSortUnavailableSection => 'Nedostupné';

  @override
  String get browserSortUseField =>
      'Obsah karet nelze seřadit. Použijte pole třídění';

  @override
  String get browserSortCardsOnly => 'Dostupné pouze v zobrazení karet';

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
  String get noteEditorTitle => 'Upravit poznámku';

  @override
  String get noteEditorAddTitle => 'Přidat poznámku';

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
  String get noteEditorSaving => 'Ukládání poznámky';

  @override
  String get noteEditorSaved => 'Poznámka uložena';

  @override
  String get noteEditorManageTypes => 'Spravovat typy poznámek';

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
  String get noteEditorTags => 'Štítky';

  @override
  String get noteEditorEditTags => 'Upravit štítky';

  @override
  String get noteEditorAddTag => 'Přidat štítek';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Štítek již existuje';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filtrovat štítky';

  @override
  String get noteEditorDeck => 'Balíček';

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
  String get noteEditorNoteType => 'Typ poznámky';

  @override
  String get noteEditorChooseDeck => 'Vybrat balíček';

  @override
  String get noteEditorFilterDecks => 'Hledat balíčky';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'První pole je prázdné.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Nelze přidat. Buď jste nepřidali žádnou okluzi, nebo je první pole prázdné.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Doplňovačky budou fungovat pouze na typu poznámky Doplňovačka';

  @override
  String get noteEditorFieldNotCloze =>
      'Doplňovačka se může použít pouze v polích, které používají filtr „cloze:“. To je obvykle první pole.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Hotovo';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Odstraňuje se balíček…';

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
  String get undoDeckDeletion => 'Vrátit zpět';

  @override
  String get redoDeckDeletion => 'Znovu';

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
  String get undoDeckUnbury => 'Vrátit zpět';

  @override
  String get redoDeckUnbury => 'Znovu';

  @override
  String get customStudyCardStateOrTag =>
      'Studovat podle stavu karty nebo štítku';

  @override
  String get customStudyNewCardsOnly => 'Jen nové karty';

  @override
  String get customStudyDueCardsOnly => 'Jen karty ke zkoušení';

  @override
  String get customStudyReviewCardsRandom =>
      'Všechny opakované karty v náhodném pořadí';

  @override
  String get customStudyAllCardsRandom =>
      'Všechny karty v náhodném pořadí (nepřeplánovat)';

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
  String get reviewAhead => 'Opakovat dopředu';

  @override
  String get reviewAheadDays => 'Opakovat dopředu o';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Opakovat zapomenuté karty';

  @override
  String get forgottenCardsDays => 'Zopakujte karty zapomenuté v minulých';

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
  String get previewNewCards => 'Náhled nových karet';

  @override
  String get previewNewCardsDays => 'Náhled nových karet přidaných nejpozději';

  @override
  String get increaseTodaysNewLimit => 'Zvýšit dnešní limit nových karet';

  @override
  String get increaseTodaysReviewLimit =>
      'Zvýšit dnešní limit opakovaných karet';

  @override
  String availableNewCards(String countString) {
    return 'Dostupné nové karty: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Dostupné opakované karty: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count v podřízených balíčcích)';
  }

  @override
  String get ok => 'Ok';

  @override
  String get deckPickerOk => 'Ok';

  @override
  String get customStudyNoCards =>
      'Žádná karta neodpovídá kritériu, které jste zadali.';

  @override
  String get day => 'den';

  @override
  String get days => 'dní';

  @override
  String get fsrsSimulatorTitle => 'FSRS simulátor (experimentální)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS simulátor požadované retence (experimentální)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Simulovat dní';

  @override
  String get fsrsSimulatorExtraCards => 'Další nové karty pro simulaci';

  @override
  String get fsrsSimulatorDesiredRetention => 'Požadovaná retence';

  @override
  String get fsrsSimulatorAdvanced => 'Pokročilé nastavení';

  @override
  String get fsrsSimulatorMaxInterval => 'Maximální interval';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Nové karty ignorují limit opakování';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Vyřadit pijavice';

  @override
  String get fsrsSimulatorLeechThreshold => 'Práh pro pijavice';

  @override
  String get fsrsSimulatorSmooth => 'Smooth graph';

  @override
  String get fsrsSimulatorEasyDays => 'Snadné dny';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simulovat';

  @override
  String get fsrsSimulatorClearLast => 'Vymazat poslední simulaci';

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
  String get fsrsSimulatorMemorized => 'Zapamatováno';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Skutečná retence';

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
  String get fsrsSimulatorReviewOrder => 'Pořadí řazení opakování';

  @override
  String get fsrsSimulatorOptimalRetention => 'Vypočítat optimální retenci';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Vypočítat optimální retenci';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iterace: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Minimální doporučená retence: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Vaše požadovaná retence není optimální. Je doporučeno ji zvýšit.';

  @override
  String get fsrsSimulatorRetentionFailed => 'Nelze určit optimální retenci.';

  @override
  String get fsrsReviewOrderDay => 'Datum zkoušení, poté náhodně';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Datum zkoušení, poté balíček';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Balíček, poté datum zkoušení';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervaly vzestupně';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervaly sestupně';

  @override
  String get fsrsReviewOrderEaseAscending => 'Snadnost vzestupně';

  @override
  String get fsrsReviewOrderEaseDescending => 'Snadnost sestupně';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => 'Zapamatování vzestupně';

  @override
  String get fsrsReviewOrderRetrievabilityDescending => 'Zapamatování sestupně';

  @override
  String get fsrsReviewOrderRandom => 'Náhodně';

  @override
  String get deckOptionsDisplayOrderTitle => 'Pořadí zobrazování';

  @override
  String get deckOptionsNewGatherPriority => 'Pořadí nabírání nových karet';

  @override
  String get deckOptionsGatherDeck => 'Balíček';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Balíček, poté poznámky náhodně';

  @override
  String get deckOptionsGatherLowestPosition => 'Umístění vzestupně';

  @override
  String get deckOptionsGatherHighestPosition => 'Umístění sestupně';

  @override
  String get deckOptionsGatherRandomNotes => 'Poznámky náhodně';

  @override
  String get deckOptionsGatherRandomCards => 'Karty náhodně';

  @override
  String get deckOptionsNewCardSortOrder => 'Pořadí řazení nových karet';

  @override
  String get deckOptionsSortTemplateThenGather => 'Typ karty';

  @override
  String get deckOptionsSortGather => 'V pořadí nabrání';

  @override
  String get deckOptionsSortTemplateThenRandom => 'Typ karty, poté náhodně';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Poznámky náhodně, poté typ karty';

  @override
  String get deckOptionsSortRandom => 'Náhodně';

  @override
  String get deckOptionsNewReviewMix => 'Pořadí nové/opakování';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Pořadí učení/opakování mezi dny';

  @override
  String get deckOptionsMixWithReviews => 'Smíchat s opakováním';

  @override
  String get deckOptionsMixAfterReviews => 'Zobrazit po opakování';

  @override
  String get deckOptionsMixBeforeReviews => 'Zobrazit před opakováním';

  @override
  String get deckOptionsReviewOrder => 'Pořadí řazení opakování';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Datum zkoušení, poté náhodně';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Datum zkoušení, poté balíček';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Balíček, poté datum zkoušení';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervaly vzestupně';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervaly sestupně';

  @override
  String get deckOptionsReviewEaseAscending => 'Snadnost vzestupně';

  @override
  String get deckOptionsReviewEaseDescending => 'Snadnost sestupně';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Snadné karty nejdříve';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Obtížné karty nejdříve';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Zapamatování vzestupně';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Zapamatování sestupně';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Relativní zpožděnost';

  @override
  String get deckOptionsReviewRandom => 'Náhodně';

  @override
  String get deckOptionsReviewAdded => 'Pořadí přidání';

  @override
  String get deckOptionsReviewReverseAdded => 'Poslední přidané nejdříve';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Pokročilé';

  @override
  String get deckOptionsAdvancedRevert =>
      'Obnovit toto nastavení na výchozí hodnotu.';

  @override
  String get deckOptionsCustomScheduling => 'Vlastní plánování';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Ovlivní celou kolekci. Používejte na vlastní nebezpečí!';

  @override
  String get deckOptionsMaximumInterval => 'Maximální interval';

  @override
  String get deckOptionsHistoricalRetention => 'Historická retence';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Jestliže chybí část vaší historie opakování, FSRS musí vyplnit mezery. Ve výchozím nastavení bude předpokládat, že když jste dělali tato stará opakování, pamatovali jste si 90 % materiálu. Pokud vaše stará retence byla znatelně vyšší nebo nižší než 90 %, změna tohoto nastavení umožní FSRS lépe aproximovat chybějící opakování.\n\nVaše historie opakování může být neúplná ze dvou důvodů:\n1. Protože jste již dříve použili volbu \'ignorovat opakování před\'.\n2. Protože jste dříve smazali záznamy opakování, abyste uvolnili místo, nebo jste importovali materiál z jiného SRS programu.\n\nTo druhé je poměrně vzácné, takže pokud jste nepoužili první možnost, pravděpodobně nebudete muset toto nastavení upravovat.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Maximální počet dní, po které bude opakovaná karta čekat. Když opakování\ndosáhne limitu, `Těžké`, `Dobré` a `Snadné` udělí stejnou prodlevu.\nČím kratší tento limit bude, tím větší bude pracovní zátěž.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Maximální interval kratší než 6 měsíců se nedoporučuje.';

  @override
  String get deckOptionsStartingEase => 'Počáteční \'snadnost\'';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Snadnost coby násobitel, se kterým nové karty začínají. Ve výchozím nastavení,\ntlačítko `Dobré` na nově naučené kartě přesune následující opakování\no 2,5 × předchozí prodleva.';

  @override
  String get deckOptionsEasyBonus => 'Bonus pro snadné';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Extra násobitel, který se aplikuje na interval opakovaných karet, když je\nhodnotíte jako `Snadné`.';

  @override
  String get deckOptionsIntervalModifier => 'Modifikátor intervalu';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Tento násobitel se aplikuje na všechna opakování a menší přenastavení lze\npoužít k tomu, aby byl Anki více konzervativní nebo agresivní ve svém\nplánování. Prosím prostudujte si manuál před změnou tohoto nastavení.';

  @override
  String get deckOptionsHardInterval => 'Interval pro těžké';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Násobitel, který se aplikuje na interval opakování, když se odpoví `Těžké`.';

  @override
  String get deckOptionsNewInterval => 'Nový interval';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Násobitel, který se aplikuje na interval opakování, když se odpoví `Znovu`.';

  @override
  String get noteEditorSave => 'Uložit';

  @override
  String get noteEditorCancel => 'Zrušit';

  @override
  String get noteEditorAdd => 'Přidat';

  @override
  String get noteEditorDone => 'Potvrdit';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Karta';

  @override
  String get cardInfoCardId => 'ID karty';

  @override
  String get cardInfoNoteId => 'ID poznámky';

  @override
  String get cardInfoDeck => 'Balíček';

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
  String get cardInfoReviews => 'Opakování';

  @override
  String get cardInfoLapses => 'Chyby';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Štítky';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Přidáno';

  @override
  String get cardInfoFirstReview => 'První opakování';

  @override
  String get cardInfoLatestReview => 'Poslední opakování';

  @override
  String get cardInfoDueDate => 'Ke zkoušení';

  @override
  String get cardInfoStatsInterval => 'Interval';

  @override
  String get cardInfoEase => 'Snadnost';

  @override
  String get cardInfoStatsReviews => 'Počet opakování';

  @override
  String get cardInfoStatsLapses => 'Chyby';

  @override
  String get cardInfoAverageTime => 'Průměrný čas odpovědi';

  @override
  String get cardInfoTotalTime => 'Celkový čas';

  @override
  String get cardInfoStatsType => 'Typ karty';

  @override
  String get cardInfoNotetype => 'Typ poznámky';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Hodnocení';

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
  String get mediaCheck => 'Zkontrolovat multimédia';

  @override
  String get mediaCheckLoading => 'Kontrolují se multimédia…';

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
  String get mediaCheckDeleteUnused => 'Odstranit nepoužívané';

  @override
  String get mediaCheckConfirmTrash => 'Odstranit nepoužívaná multimédia?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Obnovit odstraněné';

  @override
  String get mediaCheckEmptyTrash => 'Vysypat koš';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Označit chybějící';

  @override
  String get mediaCheckMissingTag => 'chybějící-multimédia';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Zkontrolovat multimédia';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Dnes';

  @override
  String get statisticsYesterday => 'Včera';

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
  String get statisticsEaseGraph => 'Tlačítka odpovědí';

  @override
  String get statisticsDifficultyGraph => 'Obtížnost';

  @override
  String get statisticsRetrievabilityGraph => 'Zapamatování';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Stabilita';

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
  String get statisticsGraphDailyLoad => 'Denní zátěž';

  @override
  String get statisticsGraphBacklog => 'Resty';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Včera';

  @override
  String get statisticsPeriodWeek => 'Minulý týden';

  @override
  String get statisticsPeriodMonth => 'Minulý měsíc';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Minulý rok';

  @override
  String get statisticsPeriodAllTime => 'Za celou dobu';

  @override
  String get statisticsTypeLearning => 'Učení';

  @override
  String get statisticsTypeRelearning => 'Znovu učené';

  @override
  String get statisticsTypeYoung => 'Mladé';

  @override
  String get statisticsTypeMature => 'Zralé';

  @override
  String get statisticsTypeFiltered => 'Filtrováno';

  @override
  String get statisticsHoursTotal => 'Celkem';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Správně';

  @override
  String get statisticsRetentionFailed => 'Špatně';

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
  String get statisticsSavePdf => 'Uložit PDF';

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
  String get statisticsPrintAverage => 'Průměr';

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
  String get statisticsPrintYes => 'Ano';

  @override
  String get statisticsPrintNo => 'Ne';

  @override
  String get emptyCardsTitle => 'Prázdné karty';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Žádné prázdné karty.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Odstranit prázdné karty';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Odstraňuje se...';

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
