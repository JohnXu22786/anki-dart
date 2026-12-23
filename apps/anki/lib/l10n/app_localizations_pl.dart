// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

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
  String get reviewerBack => 'Wstecz';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'Zaczynajmy';

  @override
  String get tryAgain => 'Spróbuj ponownie';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'Nie udało się otworzyć kolekcji';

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
  String get collectionDefaultDeck => 'Domyślna';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Podstawowy (z odwrotną kartą)';

  @override
  String get collectionBasicOptionalReversed =>
      'Podstawowy (z opcjonalną odwrotną kartą)';

  @override
  String get collectionCloze => 'Luka';

  @override
  String get collectionFront => 'Przód';

  @override
  String get collectionBack => 'Tył';

  @override
  String get collectionAddReverse => 'Dodaj rewers';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Tył dodatkowy';

  @override
  String get collectionComments => 'Komentarze';

  @override
  String get collectionCardOne => 'Karta 1';

  @override
  String get collectionCardTwo => 'Karta 2';

  @override
  String get collectionImageOcclusion => 'Okluzja obrazu';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Obraz';

  @override
  String get collectionHeader => 'Nagłówek';

  @override
  String get collectionToggleMasks => 'Przełącz maski';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Ustawienia';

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
  String get preferencesGeneral => 'Ogólne';

  @override
  String get preferencesTheme => 'Motyw';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Jasny';

  @override
  String get preferencesThemeDark => 'Ciemny';

  @override
  String get preferencesLanguage => 'Język';

  @override
  String get preferencesLanguageSystem => 'Język systemu';

  @override
  String get preferencesAccessibility => 'Ułatwienia dostępu';

  @override
  String get preferencesBrowser => 'Przeglądarka kart';

  @override
  String get preferencesBrowserFontSize =>
      'Skalowanie czcionki przeglądania kart';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Wyświetlaj nazwy plików w przeglądarce kart';

  @override
  String get preferencesControls => 'Sterowanie';

  @override
  String get preferencesGestures => 'Włącz obsługę gestów';

  @override
  String get preferencesGesturesSummary =>
      'Przydziel gesty do akcji takich jak odpowiedzi lub edycja kart.';

  @override
  String get preferencesReviewer => 'Ekran nauki';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Pokaż przyciski odpowiedzi';

  @override
  String get preferencesHideHardAndEasy => 'Ukryj przyciski „Trudna” i „Łatwa”';

  @override
  String get preferencesCenterVertically => 'Wycentruj';

  @override
  String get preferencesAnswerButtonPosition =>
      'Położenie przycisków odpowiedzi';

  @override
  String get preferencesPositionTop => 'Góra';

  @override
  String get preferencesPositionBottom => 'Dół';

  @override
  String get preferencesPositionHidden => 'Brak';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'Dotyk 9-punktowy';

  @override
  String get preferencesCornerGesturesSummary =>
      'Zezwalaj na gesty dotykowe w rogach ekranu';

  @override
  String get preferencesSwipeSensitivity => 'Czułość przy przewijaniu';

  @override
  String get preferencesDoubleTapTimeout =>
      'Interwał czasu podwójnego dotknięcia';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Profile';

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
  String get save => 'Zapisz';

  @override
  String get cardTemplateEditorTitle => 'Typ karty';

  @override
  String get cardTemplate => 'Szablon';

  @override
  String get cardTemplateFrontTab => 'Pytanie';

  @override
  String get cardTemplateBackTab => 'Odpowiedź';

  @override
  String get cardTemplateStylingTab => 'Styl';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Wstaw pole';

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
  String get cardTemplateQuestion => 'Szablon przodu';

  @override
  String get cardTemplateAnswer => 'Szablon tyłu';

  @override
  String get cardTemplateCss => 'Styl';

  @override
  String get cardTemplateSaved => 'Zmiany zapisane.';

  @override
  String get cardTemplateDiscardTitle => 'Porzucić zmiany?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Porzuć';

  @override
  String get editCardTemplates => 'Edytuj karty';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Anuluj';

  @override
  String get deckPickerCancel => 'Anuluj';

  @override
  String get rename => 'Zmień nazwę';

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
  String get close => 'Zamknij';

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
  String get deckPickerTitle => 'Talie';

  @override
  String get deckPickerSyncAccount => 'Synchronizacja konta';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Talie';

  @override
  String get searchDecks => 'Szukaj talii';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Zamknij';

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
  String get addReminder => 'Dodaj przypomnienie';

  @override
  String get editReminder => 'Edytuj przypomnienie o powtórce';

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
  String get addDeckReminder => 'Dodaj przypomnienie';

  @override
  String get addAllDecksReminder => 'Dodaj przypomnienie';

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
  String get checkDatabase => 'Sprawdź bazę danych';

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
  String get databaseCheckProgressTitle => 'Sprawdź bazę danych';

  @override
  String get databaseCheckStageIntegrity => 'Sprawdzanie kolekcji...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Sprawdzanie kart...';

  @override
  String get databaseCheckStageNotes => 'Sprawdzanie notatek...';

  @override
  String get databaseCheckStageHistory => 'Sprawdzanie historii...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'Baza danych przebudowana i zoptymalizowana.';

  @override
  String get databaseCheckCorrupt =>
      'Kolekcja jest uszkodzona. Przywróć ją z automatycznej kopii zapasowej.';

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
      other: 'Nie naprawiono żadnej karty z nieprawidłowymi wartościami.',
      many: 'Naprawiono $count kart z nieprawidłowymi wartościami.',
      few: 'Naprawiono $count karty z nieprawidłowymi wartościami.',
      one: 'Naprawiono $count kartę z nieprawidłowymi wartościami.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodano ostatni czas powtórki do $count kart.',
      many: 'Dodano ostatni czas powtórki do $count kart.',
      few: 'Dodano ostatni czas powtórki do $count kart.',
      one: 'Dodano ostatni czas powtórki do $count karty.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie usunięto żadnej karty bez notatki.',
      many: 'Usunięto $count kart bez notatki.',
      few: 'Usunięto $count karty bez notatki.',
      one: 'Usunięto $count kartę bez notatki.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie naprawiono żadnej brakujących talii.',
      many: 'Naprawiono $count brakujących talii.',
      few: 'Naprawiono $count brakujące talie.',
      one: 'Naprawiono $count brakującą talię.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie naprawiono żadnej notatki ze złą liczbą pól.',
      many: 'Naprawiono $count notatek ze złą liczbą pól.',
      few: 'Naprawiono $count notatki ze złą liczbą pól.',
      one: 'Naprawiono $count notatkę ze złą liczbą pól.',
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
      other: 'Nie usunięto żadnej karty ze zduplikowanym szablonem.',
      many: 'Usunięto $count kart ze zduplikowanym szablonem.',
      few: 'Usunięto $count karty ze zduplikowanym szablonem.',
      one: 'Usunięto $count kartę ze zduplikowanym szablonem.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie usunięto żadnej karty z brakującym szablonem.',
      many: 'Usunięto $count kart z brakującym szablonem.',
      few: 'Usunięto $count karty z brakującym szablonem.',
      one: 'Usunięto $count kartę z brakującym szablonem.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie naprawiono żadnego wpisu powtórek z niewłaściwymi właściwościami.',
      many: 'Naprawiono $count wpisów powtórki z niewłaściwymi właściwościami.',
      few: 'Naprawiono $count wpisy powtórki z niewłaściwymi właściwościami.',
      one: 'Naprawiono $count wpis powtórki z niewłaściwymi właściwościami.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie naprawiono żadnej notatki z nieprawidłowymi znakami utf8.',
      many: 'Naprawiono $count notatek z nieprawidłowymi znakami utf8.',
      few: 'Naprawiono $count notatki z nieprawidłowymi znakami utf8.',
      one: 'Naprawiono $count notatkę z nieprawidłowymi znakami utf8.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Naprawiono $count obiekty z datą w przyszłości.',
      many: 'Naprawiono $count obiekty z datą w przyszłości.',
      few: 'Naprawiono $count obiekty z datą w przyszłości.',
      one: 'Naprawiono $count obiekt z datą w przyszłości.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statystyki';

  @override
  String get statisticsDecks => 'Talie';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Użyj opcji Sprawdź bazę danych i spróbuj ponownie.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Ucz się teraz';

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
  String get newCards => 'Nowe';

  @override
  String get learningCards => 'Uczone';

  @override
  String get reviewCards => 'Do przejrzenia';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Pobierz udostępniane talie';

  @override
  String get createDeck => 'Utwórz talię';

  @override
  String get createFilteredDeck => 'Stwórz talię filtrowaną';

  @override
  String get create => 'Utwórz';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Nowa nazwa:';

  @override
  String get deckNameExists => 'Nazwa już istnieje';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'Najpierw najstarsze';

  @override
  String get filteredDeckOrderRandom => 'Losowa';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Rosnące przerwy';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Malejące przerwy';

  @override
  String get filteredDeckOrderLapses => 'Najwięcej pomyłek';

  @override
  String get filteredDeckOrderAdded => 'W kolejności dodania';

  @override
  String get filteredDeckOrderDue => 'Do przejrzenia';

  @override
  String get filteredDeckOrderReverseAdded => 'Najpierw ostatnio dodane';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Rosnąca przywoływalność';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Malejąca przywoływalność';

  @override
  String get filteredDeckOrderRelativeOverdueness =>
      'Według względnego spóźnienia';

  @override
  String get filter => 'Filtruj';

  @override
  String get search => 'Wyszukaj';

  @override
  String get limitTo => 'Ogranicz do';

  @override
  String get cardsSelectedBy => 'Wybrane karty:';

  @override
  String get orderAdded => 'W kolejności dodania';

  @override
  String get orderDue => 'W kolejności oczekiwania';

  @override
  String get orderRandom => 'Losowa';

  @override
  String get enableSecondFilter => 'Włącz drugi filtr';

  @override
  String get secondSearch => 'Filtr 2';

  @override
  String get secondLimit => 'Ogranicz do';

  @override
  String get options => 'Opcje';

  @override
  String get rescheduleCards =>
      'Zmień plan na podstawie odpowiedzi w tej talii';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Utwórz/uaktualnij tę talię nawet gdy jest pusta';

  @override
  String get build => 'Buduj';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Dodaj notatkę';

  @override
  String get browseCards => 'Przeglądaj karty';

  @override
  String get rebuildFilteredDeck => 'Przebuduj';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Zmień nazwę talii';

  @override
  String get createSubdeck => 'Utwórz talię podrzedną';

  @override
  String get deckOptions => 'Opcje talii';

  @override
  String get deckOptionsNewLimit => 'Nowe karty/dzień';

  @override
  String get deckOptionsReviewLimit => 'Maksymalnie powtórek/dzień';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Nowe karty/dzień';

  @override
  String get deckOptionsReviewDeckLimit => 'Maksymalnie powtórek/dzień';

  @override
  String get deckOptionsNewTodayLimit => 'Nowe karty/dzień';

  @override
  String get deckOptionsReviewTodayLimit => 'Maksymalnie powtórek/dzień';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Nowe karty nie są liczone do limitu powtórek';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'Limity liczone od najwyższego poziomu';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Pożądane zapamiętywanie';

  @override
  String get deckOptionsIgnoreBeforeDate => 'Ignoruj powtórki przed';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Jeśli zostanie ustawione, karty powtórzone przed podaną datą bedą ignorowane podczas optymalizacji parametrów FSRS.\nMoże być przydatne, jeśli zaimportowałeś dane planowania innej osoby lub zmieniłeś sposób korzystania z przycisków odpowiedzi.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Ponownie zaplanuj przy zmianie';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'W zależności od twojego oczekiwanego zapamiętywania, może skutkować większą ilością kart do powtórki, więc nie jest zalecane podczas pierwszej zmiany z algorytmu SM-2.\n\nUżywaj tej opcji oszczędnie, ponieważ doda ona nowy wpis powtórki do każdej z twoich kart i powiększy rozmiar twojej kolekcji';

  @override
  String get deckOptionsLearningStepsTitle => 'Kroki nauki';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Jedna lub więcej przerw , oddzielonych spacjami. Pierwsza przerwa będzie wykorzystana, gdy użyjesz odpowiedzi `Powtórz` na nowej karcie i domyślne wynosi 1 minutę.\nOdpowiedź `Dobra` przejdzie do następnego kroku, który domyślnie wynosi 10 minut.\nGdy już wszystkie kroki zostana zaliczone karta stanie się kartą powtórkową i pojawi się innego dnia. Przerwy to zazwyczaj minuty (np. `1m`) lub dni (np. `2d`), ale można też używać godzin (np. `1h`) i sekund (np. `30s`).';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Przywróć to ustawienie do domyślnej wartości';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Przerwa dla kart po nauce powinna być przynajmniej tak długa jak ostatni z kroków nauki.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Przerwa dla kart po nauce';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Przerwa dla łatwych';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Przywróć to ustawienie do domyślnej wartości';

  @override
  String get deckOptionsBurySiblingsTitle => 'Zakopywanie';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Siblings are other cards from the same note (eg forward/reverse cards, or\nother cloze deletions from the same text).\n\nWhen this option is off, multiple cards from the same note may be seen on the same\nday. When enabled, Anki will automatically *bury* siblings, hiding them until the next\nday. This option allows you to choose which kinds of cards may be buried when you answer\none of their siblings.\n\nWhen using the V3 scheduler, interday learning cards can also be buried. Interday\nlearning cards are cards with a current learning step of one or more days.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Przywróć to ustawienie do domyślnej wartości';

  @override
  String get deckOptionsBuryNew => 'Zakop nowe podobne do następnego dnia';

  @override
  String get deckOptionsBuryNewDescription =>
      'Zakop powiązane nowe karty do następnego dnia';

  @override
  String get deckOptionsBuryReviews =>
      'Zakop przeglądane podobne do następnego dnia';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Zakop powiązane powtórki do następnego dnia';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Zakop podobne z wielodniowych w nauce';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Czy inne `uczone` karty tej samej notatki o przerwie > 1 dzień\nbędą przełożone na następny dzień.';

  @override
  String get deckOptionsAudioTitle => 'Dźwięk';

  @override
  String get deckOptionsAudioRevert =>
      'Przywróć to ustawienie do domyślnej wartości';

  @override
  String get deckOptionsDisableAutoplay =>
      'Nie odtwarzaj automatycznie dźwięku';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Powoduje, że Anki nie będzie odtwarzać dźwięku automatycznie.\nDźwięk będzie można odtworzyć przez kliknięcie na ikonę dźwięku albo wybranie opcji \"Odtworzenie dźwięku\".';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Pomiń pytanie przy ponownym odtwarzaniu odpowiedzi';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Czy dźwięk pytania będzie dołączony, gdy działanie Odtworzenie dźwięku jest\nużyte przy oglądaniu strony odpowiedzi w karcie.';

  @override
  String get deckOptionsTimerTitle => 'Czasomierz';

  @override
  String get deckOptionsTimerRevert =>
      'Przywróć to ustawienie do domyślnej wartości';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Maksymalnie sekund na odpowiedź';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Maksymalny czas, który będzie ujmowany w statystykach dla pojedynczej powtórki. Jeśli odpowiedź przekroczy ten czas (ponieważ na przykład oddaliłeś się od ekranu), czas poświęcony na odpowiedź będzie czasem z ustawionego przez ciebie limitu.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki będzie skutecznie planować powtórki tylko pod warunkiem, że będziesz ustawiać krótkie pytania.';

  @override
  String get deckOptionsShowAnswerTimer => 'Pokaż czas odpowiedzi';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Pokaż w trybie przeglądania stoper, który pokazuje, ile sekund zajmuje ci przejrzenie danej karty.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Zatrzymaj czasomierz po odpowiedzi';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Czy zatrzymać czasomierz po ujawnieniu odpowiedzi.\nOpcja nie ma wpływu na statystyki.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Przerwa dla łatwych powinna być przynajmniej tak długa jak przerwa dla kart po nauce.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Gdy FSRS jest włączony nie jest rekomendowanie kroków w ilości 1 dnia lub więcej.';

  @override
  String get deckOptionsLapsesTitle => 'pomyłek';

  @override
  String get deckOptionsRelearningSteps => 'Kroki ponownej nauki';

  @override
  String get deckOptionsMinimumLapseInterval => 'Minimalna przerwa';

  @override
  String get deckOptionsLeechThreshold => 'Próg pijawek';

  @override
  String get deckOptionsLeechAction => 'Działanie dla pijawek';

  @override
  String get deckOptionsLeechSuspendCard => 'Zawieś kartę';

  @override
  String get deckOptionsLeechTagOnly => 'Tylko tag';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Przywróć to ustawienie do domyślnej wartości';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Gdy FSRS jest włączony nie jest rekomendowanie kroków w ilości 1 dnia lub więcej.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Minimalna przerwa pomyłki powinna być przynajmniej długa jak ostatni krok ponownej nauki.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Kolejność wstawiania';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Po kolei (najpierw najstarsze karty)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Losowa';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Przy algorytmie planowania V3, lepiej wybrać \"Po kolei\"\ni dostosować zbieranie nowych kart.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Lżejsze dni';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Pon.';

  @override
  String get deckOptionsEasyDayTuesday => 'Wt.';

  @override
  String get deckOptionsEasyDayWednesday => 'Śr.';

  @override
  String get deckOptionsEasyDayThursday => 'Czw.';

  @override
  String get deckOptionsEasyDayFriday => 'Pt.';

  @override
  String get deckOptionsEasyDaySaturday => 'Sob.';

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
  String get deckOptionsEasyDaySunday => 'Nd.';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimalnie';

  @override
  String get deckOptionsEasyDayReduced => 'Mniej';

  @override
  String get deckOptionsEasyDayNormal => 'Normalnie';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Przynajmniej jeden dzień powinień być ustawiony na \'Normalnie\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Dopóki \'Ponownie zaplanuj przy zmianie\' jest włączona w opcjach FSRS, istniejące powtórki nie będą ponownie planowane.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Opcje';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Ta talia';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optymalizuj wszystkie opcje FSRS';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Optymalizuj wszystkie opcje FSRS';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Optymalizuj parametry FSRS';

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
      other: '$percent% z $reviews powtórek',
      many: '$percent% z $reviews powtórek',
      few: '$percent% z $reviews powtórek',
      one: '$percent% z $reviews powtórki',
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
    return 'Optymalizowanie opcji $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews powtórek',
      many: '$reviews powtórek',
      few: '$reviews powtórki',
      one: '$reviews powtórka',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Optymalizuj parametry FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Parametry FSRS';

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
      'Podane parametry FSRS są nieprawidłowe. Pozostaw je puste, aby użyć domyślnych parametrów.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Sprawdź kondycję podczas optymalizacji';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Spróbuj ponownie';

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
      'Parametry FSRS wyglądają obecnie na optymalne.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Nie znaleziono powtórek. Sprawdź, czy ta opcja FSRS jest przypisana do wszystkich talii, które chcesz zoptymalizować (wliczając w to podtalie) i spróbuj ponownie.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Sprawdzenie kondycji:\nFSRS dobrze dostosowuje się do Twojej pamięci.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Sprawdzenie kondycji:\nTwoja pamięć jest trudna do przewidzenia przez FSRS. Zalecenia:\n\n- Zawieś lub zmodyfikuj fiszki trudne do zapamiętania.\n- Używaj spójnie przycisków odpowiedzi. Pamiętaj, że „Trudna” to ocena dopuszczająca, nie negatywna.\n- Staraj się rozumieć materiał, zanim go zapamiętasz.\n\nJeśli zastosujesz się do tych wskazówek, Twoje wyniki zwykle poprawią się w ciągu kilku miesięcy.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Oceń';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Anuluj';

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
      'Nie znaleziono powtórek. Sprawdź, czy ta opcja FSRS jest przypisana do wszystkich talii, które chcesz zoptymalizować (wliczając w to podtalie) i spróbuj ponownie.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Historia powtórek jest niewystarczająca do przeprowadzenia tej operacji.';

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
  String get deckQuestionAction => 'Działanie pytania';

  @override
  String get deckAnswerAction => 'Reakcja odpowiedzi';

  @override
  String get deckSecondsToShowQuestion => 'Czas pokazywania pytania';

  @override
  String get deckSecondsToShowAnswer => 'Czas pokazywania odpowiedzi';

  @override
  String get deckWaitForAudio => 'Czekaj na dźwięk';

  @override
  String get deckAutoAdvanceShowAnswer => 'Pokaż odpowiedź';

  @override
  String get deckAutoAdvanceShowReminder => 'Pokaż przypomnienie';

  @override
  String get deckAutoAdvanceBuryCard => 'Zakop kartę';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Odpowiedz Powtórz';

  @override
  String get deckAutoAdvanceAnswerGood => 'Odpowiedz Dobra';

  @override
  String get deckAutoAdvanceAnswerHard => 'Odpowiedz Trudna';

  @override
  String get deckOptionsDiscardTitle => 'Porzucić zmiany?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Odrzuć';

  @override
  String get customStudy => 'Nauka własna';

  @override
  String get exportDeck => 'Eksportuj talię';

  @override
  String get exportDialogTitle => 'Eksportuj talię';

  @override
  String get exportFormat => 'Format eksportu';

  @override
  String get exportScope => 'Talie';

  @override
  String get allDecks => 'Wszystkie talie';

  @override
  String get exportCollection => 'Pakiet kolekcji Anki';

  @override
  String get exportApkg => 'Pakiet talii Anki';

  @override
  String get exportNotes => 'Notatki jako zwykły tekst';

  @override
  String get exportCards => 'Karty jako zwykły tekst';

  @override
  String get export => 'Eksportuj';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Importuj';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Import pliku...';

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
  String get exportReadyTitle => 'Eksportowanie zakończone';

  @override
  String get exportSave => 'Zapisz';

  @override
  String get exportShare => 'Udostępnij';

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
  String get includeScheduling => 'Dołącz informację o planowaniu';

  @override
  String get includeDeckConfigs => 'Dołącz opcje talii';

  @override
  String get includeMedia => 'Dołącz pliki';

  @override
  String get includeLegacy =>
      'Zgodność ze starymi wersjami Anki (wolniej, większe pliki)';

  @override
  String get includeHtml => 'Dołącz HTML i odnośniki do plików';

  @override
  String get includeTags => 'Uwzględnij tagi';

  @override
  String get includeDeckName => 'Dołącz nazwę talii';

  @override
  String get includeNotetypeName => 'Dołącz nazwę typu notatki';

  @override
  String get includeGuid => 'Dołącz unikalny identyfikator';

  @override
  String get unbury => 'Odkop/odwieś';

  @override
  String get createShortcut => 'Utwórz skrót';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Twój launcher nie pozwala AnkiDroid dodawać skrótów';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Błąd dodawania skrótu: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Edytuj opis';

  @override
  String get deckDescriptionLabel => 'Opis';

  @override
  String get deckDescriptionMarkdown => 'Formatuj jako Markdown';

  @override
  String get deckDescriptionSaved => 'Opis zaktualizowany';

  @override
  String get deckDescriptionDiscardTitle => 'Porzucić zmiany?';

  @override
  String get deckDescriptionDiscardMessage => 'Porzucić zmiany?';

  @override
  String get deckDescriptionDiscard => 'Odrzuć';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Usuń talię';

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
  String get browserSearchHint => 'Szukaj';

  @override
  String get browserManageColumns => 'Zarządzaj kolumnami';

  @override
  String get browserColumnOptions => 'Zarządzaj kolumnami';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Wyklucz kolumnę';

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
  String get browserHistoryAllCards => 'Wszystkie karty';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'Zobacz więcej';

  @override
  String get browserHistoryShowLess => 'Zobacz mniej';

  @override
  String get browserHistoryClear => 'Wyczyść historię';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Cała kolekcja';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Talie';

  @override
  String get browserFilterNoteTypes => 'Typy notatek';

  @override
  String get browserFilterTags => 'Tagi';

  @override
  String get browserFilterFlags => 'Flagi';

  @override
  String get browserFilterCardStates => 'Stan karty';

  @override
  String get browserFilterFlagNone => 'Brak flagi';

  @override
  String get browserFilterFlagRed => 'Czerwona';

  @override
  String get browserFilterFlagOrange => 'Pomarańczowa';

  @override
  String get browserFilterFlagGreen => 'Zielona';

  @override
  String get browserFilterFlagBlue => 'Niebieska';

  @override
  String get browserFilterFlagPink => 'Różowa';

  @override
  String get browserFilterFlagTurquoise => 'Turkusowa';

  @override
  String get browserFilterFlagPurple => 'Fioletowa';

  @override
  String get browserFilterCardStateNew => 'Nowe';

  @override
  String get browserFilterCardStateLearning => 'Uczone';

  @override
  String get browserFilterCardStateReview => 'Powtarzane';

  @override
  String get browserFilterCardStateBuried => 'Zakopane';

  @override
  String get browserFilterCardStateSuspended => 'Zawieszone';

  @override
  String get browserSaveSearch => 'Zapisz wyszukiwanie';

  @override
  String get browserSavedSearches => 'Moje wyszukiwania';

  @override
  String get browserSavedSearchName => 'Nazwa bieżącego wyszukiwania';

  @override
  String get browserSavedSearchDuplicate => 'Nazwa już istnieje';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Pytanie';

  @override
  String get browserColumnAnswer => 'Odpowiedź';

  @override
  String get browserColumnSortField => 'Pole sortowania';

  @override
  String get browserColumnDeck => 'Talia';

  @override
  String get browserColumnTags => 'Tagi';

  @override
  String get browserColumnCards => 'Karty';

  @override
  String get browserColumnCardType => 'Typ karty';

  @override
  String get browserColumnNoteType => 'Typ notatki';

  @override
  String get browserColumnDue => 'Do przejrzenia';

  @override
  String get browserColumnEase => 'Łatwość';

  @override
  String get browserColumnAverageEase => 'Średnia łatwość';

  @override
  String get browserColumnCardModified => 'Karta zmodyfikowana';

  @override
  String get browserColumnCreated => 'Utworzona';

  @override
  String get browserColumnNoteModified => 'Notatka zmodyfikowana';

  @override
  String get browserColumnInterval => 'Przerwa';

  @override
  String get browserColumnAverageInterval => 'Średnia przerwa';

  @override
  String get browserColumnLapses => 'Pomyłki';

  @override
  String get browserColumnReviews => 'Powtórki';

  @override
  String get browserColumnFsrsDifficulty => 'Trudność';

  @override
  String get browserColumnFsrsRetrievability => 'Przywoływalność';

  @override
  String get browserColumnFsrsStability => 'Stabilność';

  @override
  String get browserColumnOriginalPosition => 'Położenie';

  @override
  String get browserDueFiltered => '(filtrowana)';

  @override
  String get browserNew => 'Nowe';

  @override
  String browserDueNew(int count) {
    return 'Nowa #$count';
  }

  @override
  String get browserLearning => '(uczona)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount sekunda';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count sekundy',
      many: '$count sekund',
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
      other: '$count minuty',
      many: '$count minut',
      few: '$count minuty',
      one: '$count minuta',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount godzina';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count godziny',
      many: '$count godzin',
      few: '$count godziny',
      one: '$count godzina',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount dzień';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count dni',
      many: '$count dni',
      few: '$count dni',
      one: '$count dzień',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount miesiąc';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count miesiąca',
      many: '$count miesięcy',
      few: '$count miesiące',
      one: '$count miesiąc',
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
      other: '$count roku',
      many: '$count lat',
      few: '$count lata',
      one: '$count rok',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Przełącz pokazywanie kart/notatek';

  @override
  String get browserModeCards => 'Karty';

  @override
  String get browserModeNotes => 'Notatki';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Ucz się teraz';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Minął czas na odpowiedź';

  @override
  String get reviewerAnswerReminder => 'Minął czas na odpowiedź';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Pokaż odpowiedź';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Nagraj';

  @override
  String get reviewerStopVoiceRecording => 'Zatrzymaj';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Odtwórz';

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
  String get reviewerAgain => 'Powtórz';

  @override
  String get reviewerHard => 'Trudna';

  @override
  String get reviewerGood => 'Dobra';

  @override
  String get reviewerEasy => 'Łatwa';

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
  String get reviewerTimeboxTitle => 'Osiągnięto limit czasu';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps kart przejrzanych w $duration',
      many: '$reps kart przejrzanych w $duration',
      few: '$reps karty przejrzane w $duration',
      one: '$reps karta przejrzana w $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minut',
      many: '$minutes minut',
      few: '$minutes minuty',
      one: '$minutes minutę',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Kontynuuj';

  @override
  String get reviewerTimeboxFinish => 'Zakończ';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'Spróbuj ponownie';

  @override
  String get browserPreviewMark => 'Przełącz wyróżnienie';

  @override
  String get browserPreviewFlag => 'Oflaguj';

  @override
  String get browserPreviewEdit => 'Edytuj notatkę';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Brak flagi';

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
  String get browserPreviewPrevious => 'Wstecz';

  @override
  String get browserPreviewNext => 'Dalej';

  @override
  String get browserPreviewShowAnswer => 'Pokaż odpowiedź';

  @override
  String get browserPreviewBackSideOnly => 'Przełącz tylko do tyłu';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current z $total';
  }

  @override
  String get browserPreview => 'Podgląd';

  @override
  String get browserEdit => 'Edytuj';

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
    return 'Cofnięto $action';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Cofnij $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Ponów $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return 'Cofnięto $action';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Ponów $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Cofnij';

  @override
  String get browserRedoBulkAction => 'Ponów';

  @override
  String get browserSuspend => 'Zawieś';

  @override
  String get browserBury => 'Zakop';

  @override
  String get browserDelete => 'Usuń';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Wybierz kolejność wyświetlania';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Aktywne';

  @override
  String get browserSortOtherSection => 'Dostępne';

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
  String get noteEditorTitle => 'Edytuj notatkę';

  @override
  String get noteEditorAddTitle => 'Dodaj notatkę';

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
  String get noteEditorSaving => 'Zapisywanie notatki';

  @override
  String get noteEditorSaved => 'Zapisano notatkę';

  @override
  String get noteEditorManageTypes => 'Zarządzaj typami notatek';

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
  String get noteEditorTags => 'Tagi';

  @override
  String get noteEditorEditTags => 'Edytuj tagi';

  @override
  String get noteEditorAddTag => 'Dodaj tag';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Znacznik już istnieje';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filtruj tagi';

  @override
  String get noteEditorDeck => 'Talia';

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
  String get noteEditorNoteType => 'Typ notatki';

  @override
  String get noteEditorChooseDeck => 'Wybierz talię';

  @override
  String get noteEditorFilterDecks => 'Szukaj talii';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Pierwsze pole jest puste.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Nie udało się dodać. Nie dodano żadnego zakrycia albo pierwsze pole jest puste.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Luki do wypełnienia będą działały tylko w notatce typu \"Luka\"';

  @override
  String get noteEditorFieldNotCloze =>
      'Luki mogą być użyte tylko w polach, które używają filtru \"cloze:\". Zazwyczaj jest to pierwsze pole.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Zakończ';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Usuwanie talii…\nProszę czekać…';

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
  String get undoDeckDeletion => 'Cofnij';

  @override
  String get redoDeckDeletion => 'Ponów';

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
  String get undoDeckUnbury => 'Cofnij';

  @override
  String get redoDeckUnbury => 'Ponów';

  @override
  String get customStudyCardStateOrTag =>
      'Powtórka według stanu karty lub tagu';

  @override
  String get customStudyNewCardsOnly => 'Tylko nowe karty';

  @override
  String get customStudyDueCardsOnly => 'Tylko karty oczekujące';

  @override
  String get customStudyReviewCardsRandom =>
      'Wszystkie karty w losowej kolejności';

  @override
  String get customStudyAllCardsRandom =>
      'Wszystkie karty w losowej kolejności (bez zmiany planowania)';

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
  String get reviewAhead => 'Powtórka z wyprzedzeniem';

  @override
  String get reviewAheadDays => 'Powtórz z wyprzedzeniem o';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Powtórka zapomnianych kart';

  @override
  String get forgottenCardsDays => 'Powtórz karty zapomniane przez ostatnie';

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
  String get previewNewCards => 'Podgląd nowych kart';

  @override
  String get previewNewCardsDays =>
      'Podglądnij nowe karty dodane przez ostatnie';

  @override
  String get increaseTodaysNewLimit =>
      'Zwiększenie dzisiejszego limitu nowych kart';

  @override
  String get increaseTodaysReviewLimit =>
      'Zwiększenie dzisiejszego limitu przejrzanych kart';

  @override
  String availableNewCards(String countString) {
    return 'Dostępne nowe karty: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Dostępne karty do powtórki: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count w podtaliach)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Żadne karty nie odpowiadają podanym kryteriom.';

  @override
  String get day => 'dzień';

  @override
  String get days => 'dni';

  @override
  String get fsrsSimulatorTitle => 'Symulator FSRS (eksperymentalny)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'Symulator pożądanego zapamiętywania FSRS (eksperymentalne)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Dni do zasymulowania';

  @override
  String get fsrsSimulatorExtraCards => 'Dodatkowe nowe karty do symulacji';

  @override
  String get fsrsSimulatorDesiredRetention => 'Pożądane zapamiętywanie';

  @override
  String get fsrsSimulatorAdvanced => 'Ustawienia zaawansowane';

  @override
  String get fsrsSimulatorMaxInterval => 'Maksymalna przerwa';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Nowe karty nie są liczone do limitu powtórek';

  @override
  String get fsrsSimulatorSuspendLeeches =>
      'Zawieś fiszki trudne do zapamiętania';

  @override
  String get fsrsSimulatorLeechThreshold => 'Próg pijawek';

  @override
  String get fsrsSimulatorSmooth => 'Wygładzony wykres';

  @override
  String get fsrsSimulatorEasyDays => 'Lżejsze dni';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Symulacja';

  @override
  String get fsrsSimulatorClearLast => 'Wyczyść ostatnią symulację';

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
  String get fsrsSimulatorTime => '.';

  @override
  String get fsrsSimulatorMemorized => 'Zapamiętane';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Naprawdę zapamiętane';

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
  String get fsrsSimulatorReviewOrder => 'Kolejność przeglądania';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Compute minimum recommended retention';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Compute minimum recommended retention';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteracja: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Minimalne rekomendowane zapamiętywanie: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Twoje pożądane zapamiętywanie jest poniżej optymalnego. Zaleca się jego zwiększenie.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Nie można ustalić minimalnego zalecanego zapamiętywania.';

  @override
  String get fsrsReviewOrderDay => 'Zaplanowana data, potem losowa';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Zaplanowana data, potem talia';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Talia, potem zaplanowana data';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Po rosnącej przerwie';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Po malejącej przerwie';

  @override
  String get fsrsReviewOrderEaseAscending => 'Po rosnącej łatwości';

  @override
  String get fsrsReviewOrderEaseDescending => 'Po malejącej łatwości';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Rosnąca przywoływalność';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Malejąca przywoływalność';

  @override
  String get fsrsReviewOrderRandom => 'Losowo';

  @override
  String get deckOptionsDisplayOrderTitle => 'Kolejność wyświetlania';

  @override
  String get deckOptionsNewGatherPriority => 'Kolejność zbierania nowych kart';

  @override
  String get deckOptionsGatherDeck => 'Talia';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Talia, potem losowe notatki';

  @override
  String get deckOptionsGatherLowestPosition => 'Pozycja rosnąco';

  @override
  String get deckOptionsGatherHighestPosition => 'Pozycja malejąco';

  @override
  String get deckOptionsGatherRandomNotes => 'Losowe notatki';

  @override
  String get deckOptionsGatherRandomCards => 'Losowe karty';

  @override
  String get deckOptionsNewCardSortOrder => 'Kolejność nowych kart';

  @override
  String get deckOptionsSortTemplateThenGather => 'Typ karty';

  @override
  String get deckOptionsSortGather => 'Kolejność zebrania';

  @override
  String get deckOptionsSortTemplateThenRandom => 'Typ karty, następnie losowo';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Losowa notatka, następnie typ karty';

  @override
  String get deckOptionsSortRandom => 'Losowo';

  @override
  String get deckOptionsNewReviewMix => 'Kolejność nowych/powtórek';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Kolejność nauki/powtórek wielodniowych';

  @override
  String get deckOptionsMixWithReviews => 'Mieszaj z powtórkami';

  @override
  String get deckOptionsMixAfterReviews => 'Pokaż po powtórkach';

  @override
  String get deckOptionsMixBeforeReviews => 'Pokaż przed powtórkami';

  @override
  String get deckOptionsReviewOrder => 'Kolejność przeglądania';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Zaplanowana data, potem losowa';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Zaplanowana data, potem talia';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Talia, potem zaplanowana data';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Po rosnącej przerwie';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Po malejącej przerwie';

  @override
  String get deckOptionsReviewEaseAscending => 'Po rosnącej łatwości';

  @override
  String get deckOptionsReviewEaseDescending => 'Po malejącej łatwości';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Trudność rosnąco';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => 'Trudność malejąco';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Rosnąca przywoływalność';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Malejąca przywoływalność';

  @override
  String get deckOptionsReviewRelativeOverdueness =>
      'Według względnego spóźnienia';

  @override
  String get deckOptionsReviewRandom => 'Losowo';

  @override
  String get deckOptionsReviewAdded => 'W kolejności dodania';

  @override
  String get deckOptionsReviewReverseAdded => 'Najpierw ostatnio dodane';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Zaawansowane';

  @override
  String get deckOptionsAdvancedRevert =>
      'Przywróć to ustawienie do domyślnej wartości';

  @override
  String get deckOptionsCustomScheduling => 'Własne planowanie';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Ma wpływ na całą kolekcję. Używasz na własne ryzyko!';

  @override
  String get deckOptionsMaximumInterval => 'Maksymalna przerwa';

  @override
  String get deckOptionsHistoricalRetention => 'Historyczne zapamiętywanie';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Gdy brakuje części twojej historii powtórek, FSRS musi wypełnić luki. Domyślnie algorytm założy, że gdy przeglądałeś te stare powtórki, pamiętałeś 90% materiału. Jeśli twoje stare zapamiętywanie było znacznie wyższe lub niższe niż 90%, dostosowanie tej opcji pozwoli FSRS lepiej oszacować brakujące powtórki.\n\nTwoja historia powtórek może być niekompletna z dwóch powodów:\n1. Ponieważ używasz opcji \"ignoruj powtórki przed...\".\n2. Ponieważ usunąłeś wcześniej dzienniki powtórek, aby uwolnić miejsce lub zaimportowałeś materiał z innego programu SRS.\n\nTo drugie jest dość rzadkie, więc o ile nie ma do Ciebie zastosowania punkt pierwszy, nie musisz ustawiać tej opcji';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Maksymalna liczba dni, ile powtarzana karta będzie czekać na kolejną powtórkę. Gdy zostanie osiągnięty  limit powtórek, `Trudna`, `Dobra` i `Łatwa` będą miały taką samą przerwę. Im mniejsza wartość, tym większe obciążenie powtórkami.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Nie zaleca się stosowania maksymalnego okresu krótszego niż 6 miesięcy.';

  @override
  String get deckOptionsStartingEase => 'Początkowa łatwość';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Współczynnik łatwości nowych kart. Domyślnie wciśnięcie `Dobra` na świeżo nauczonej karcie odłoży w czasie następną powtórkę o 2,5 raza dłużej, niż wynosiła wcześniejsza przerwa.';

  @override
  String get deckOptionsEasyBonus => 'Premia odpowiedzi Łatwa';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Dodatkowy mnożnik, który modyfikuje przerwę karty powtórkowej, gdy ocenisz ją jako `Łatwa`.';

  @override
  String get deckOptionsIntervalModifier => 'Modyfikator przerw';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Ten mnożnik jest stosowany przy wszystkich powtórkach. Delikatne zmiany mogą być wykorzystane, aby sprawić, żeby Anki planowało powtórki bardziej agresywnie lub zachowawczo. Przeczytaj poradnik przed zmianą tego ustawienia.';

  @override
  String get deckOptionsHardInterval => 'Przerwa dla trudnych';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Mnożnik stosowany do przerwy karty przy odpowiedzi `Trudna`.';

  @override
  String get deckOptionsNewInterval => 'Przerwa nowej karty';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Mnożnik stosowany do przerwy karty przy odpowiedzi `Powtórz`.';

  @override
  String get noteEditorSave => 'Zapisz';

  @override
  String get noteEditorCancel => 'Anuluj';

  @override
  String get noteEditorAdd => 'Dodaj';

  @override
  String get noteEditorDone => 'Potwierdź';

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
  String get cardInfoNoteId => 'ID notatki';

  @override
  String get cardInfoDeck => 'Talia';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Przerwa';

  @override
  String get cardInfoReviews => 'Powtórki';

  @override
  String get cardInfoLapses => 'Pomyłki';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Tagi';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Dodano';

  @override
  String get cardInfoFirstReview => 'Pierwsze przeglądnięcie';

  @override
  String get cardInfoLatestReview => 'Ostatnia powtórka';

  @override
  String get cardInfoDueDate => 'Następna powtórka';

  @override
  String get cardInfoStatsInterval => 'Przerwa';

  @override
  String get cardInfoEase => 'Łatwość';

  @override
  String get cardInfoStatsReviews => 'Powtórki';

  @override
  String get cardInfoStatsLapses => 'Pomyłki';

  @override
  String get cardInfoAverageTime => 'Średni czas odpowiedzi';

  @override
  String get cardInfoTotalTime => 'Całkowity czas';

  @override
  String get cardInfoStatsType => 'Typ karty';

  @override
  String get cardInfoNotetype => 'Typ notatki';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Ocena';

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
  String get mediaCheck => 'Sprawdź pliki';

  @override
  String get mediaCheckLoading => 'Sprawdzanie mediów…';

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
  String get mediaCheckDeleteUnused => 'Usuń nieużywane pliki';

  @override
  String get mediaCheckConfirmTrash => 'Usunąć nieużywane pliki?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Przywróć usunięte';

  @override
  String get mediaCheckEmptyTrash => 'Opróżnij kosz';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Brakujący tag';

  @override
  String get mediaCheckMissingTag => 'brak-pliku';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Sprawdź pliki';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Dzisiaj';

  @override
  String get statisticsYesterday => 'Wczoraj';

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
  String get statisticsEaseGraph => 'Przyciski odpowiedzi';

  @override
  String get statisticsDifficultyGraph => 'Trudność';

  @override
  String get statisticsRetrievabilityGraph => 'Przywoływalność';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Stabilność';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Zakres';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Dzienne obciążenie';

  @override
  String get statisticsGraphBacklog => 'Zaległości';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Wczoraj';

  @override
  String get statisticsPeriodWeek => 'Ostatni tydzień';

  @override
  String get statisticsPeriodMonth => 'Ostatni miesiąc';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Ostatni rok';

  @override
  String get statisticsPeriodAllTime => 'Cały czas';

  @override
  String get statisticsTypeLearning => 'Uczone';

  @override
  String get statisticsTypeRelearning => 'Uczone ponownie';

  @override
  String get statisticsTypeYoung => 'Młode';

  @override
  String get statisticsTypeMature => 'Dojrzałe';

  @override
  String get statisticsTypeFiltered => 'Filtrowane';

  @override
  String get statisticsHoursTotal => 'Razem';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Poprawne';

  @override
  String get statisticsRetentionFailed => 'Pomyłki';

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
  String get statisticsSavePdf => 'Zapisz PDF';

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
  String get statisticsPrintAverage => 'Średnia';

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
  String get statisticsPrintYes => 'Tak';

  @override
  String get statisticsPrintNo => 'Nie';

  @override
  String get emptyCardsTitle => 'Puste karty';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Brak pustych kart.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Usuń puste karty';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Usuwanie...';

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
