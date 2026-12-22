// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Finnish (`fi`).
class AppLocalizationsFi extends AppLocalizations {
  AppLocalizationsFi([String locale = 'fi']) : super(locale);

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
  String get reviewerBack => 'Takaisin';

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
  String get collectionOpenFailed => 'Kokoelman avaus epäonnistui';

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
  String get collectionDefaultDeck => 'Oletusarvo';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Perusmalli (ja käänteinen kortti)';

  @override
  String get collectionBasicOptionalReversed =>
      'Perusmalli (valinnainen käänteinen kortti)';

  @override
  String get collectionCloze => 'Aukkotehtävä';

  @override
  String get collectionFront => 'Etupuoli';

  @override
  String get collectionBack => 'Kääntöpuoli';

  @override
  String get collectionAddReverse => 'Lisää käänteinen';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Kääntöpuolen lisäteksti';

  @override
  String get collectionComments => 'Kommentit';

  @override
  String get collectionCardOne => 'Kortti 1';

  @override
  String get collectionCardTwo => 'Kortti 2';

  @override
  String get collectionImageOcclusion => 'Kuvien peitto';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Kuva';

  @override
  String get collectionHeader => 'Ylätunniste';

  @override
  String get collectionToggleMasks => 'Maskit näkyviin/piiloon';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Asetukset';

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
  String get preferencesGeneral => 'Yleiset';

  @override
  String get preferencesTheme => 'Teema';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Vaalea';

  @override
  String get preferencesThemeDark => 'Tumma';

  @override
  String get preferencesLanguage => 'Kieli';

  @override
  String get preferencesLanguageSystem => 'Järjestelmän kieli';

  @override
  String get preferencesAccessibility => 'Esteettömyys';

  @override
  String get preferencesBrowser => 'Korttiselain';

  @override
  String get preferencesBrowserFontSize =>
      'Korttiselaimen kirjasimien skaalaus';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Näytä tiedostonimet korttiselaimessa';

  @override
  String get preferencesControls => 'Ohjauskomennot';

  @override
  String get preferencesGestures => 'Ota eleet käyttöön';

  @override
  String get preferencesGesturesSummary =>
      'Liitä eleitä toimintoihin, kuten vastaamiseen ja korttien muokkaamiseen.';

  @override
  String get preferencesReviewer => 'Opiskeluruutu';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Näytä vastauspainikkeet';

  @override
  String get preferencesHideHardAndEasy =>
      'Piilota ”Vaikea” ja ”Helppo” painikkeet';

  @override
  String get preferencesCenterVertically => 'Tasaa keskelle';

  @override
  String get preferencesAnswerButtonPosition => 'Vastauspainikkeiden sijainti';

  @override
  String get preferencesPositionTop => 'Ylhäällä';

  @override
  String get preferencesPositionBottom => 'Alhaalla';

  @override
  String get preferencesPositionHidden => 'Ei missään';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9 pisteen kosketus';

  @override
  String get preferencesCornerGesturesSummary =>
      'Käytä kosketuseleitä näytön kulmissa';

  @override
  String get preferencesSwipeSensitivity => 'Pyyhkäisyjen herkkyys';

  @override
  String get preferencesDoubleTapTimeout => 'Kaksoisnapautuksen aikaväli';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Profiilit';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Lisää profiili';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Lisää';

  @override
  String get deckPickerAdd => 'Lisää';

  @override
  String get save => 'Tallenna';

  @override
  String get cardTemplateEditorTitle => 'Korttityyppi';

  @override
  String get cardTemplate => 'Malli';

  @override
  String get cardTemplateFrontTab => 'Kysymys';

  @override
  String get cardTemplateBackTab => 'Vastaus';

  @override
  String get cardTemplateStylingTab => 'Muotoilu';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Lisää kenttä';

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
  String get cardTemplateQuestion => 'Etupuolen malli';

  @override
  String get cardTemplateAnswer => 'Kääntöpuolen malli';

  @override
  String get cardTemplateCss => 'Muotoilu';

  @override
  String get cardTemplateSaved => 'Muutokset tallennettu.';

  @override
  String get cardTemplateDiscardTitle => 'Hylätäänkö muutokset?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Hylkää';

  @override
  String get editCardTemplates => 'Muokkaa kortteja';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Peruuta';

  @override
  String get deckPickerCancel => 'Peruuta';

  @override
  String get rename => 'Nimeä uudelleen';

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
  String get close => 'Sulje';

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
  String get deckPickerTitle => 'Pakat';

  @override
  String get deckPickerSyncAccount => 'Synkronoi tili';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Pakat';

  @override
  String get searchDecks => 'Etsi pakkoja';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Sulje';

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
  String get addReminder => 'Lisää muistutus';

  @override
  String get editReminder => 'Muokkaa läpikäyntimuistutusta';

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
  String get addDeckReminder => 'Lisää muistutus';

  @override
  String get addAllDecksReminder => 'Lisää muistutus';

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
  String get checkDatabase => 'Tarkista tietokanta';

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
  String get databaseCheckProgressTitle => 'Tarkista tietokanta';

  @override
  String get databaseCheckStageIntegrity => 'Tarkistetaan kokoelmaa...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Tarkistetaan kortteja...';

  @override
  String get databaseCheckStageNotes => 'Tarkistetaan muistiinpanoja...';

  @override
  String get databaseCheckStageHistory => 'Tarkistetaan historiaa...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'Tietokanta on rakennettu uudelleen ja optimoitu.';

  @override
  String get databaseCheckCorrupt =>
      'Kokoelmatiedosto on vioittunut. Palauta tiedosto automaattisesta varmuuskopiosta.';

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
      other:
          'Korjattiin $count korttia, joissa oli virheellisiä ominaisuuksia.',
      one: 'Korjattiin $count kortti, jossa oli virheellisiä ominaisuuksia.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lisättiin viimeisen kertauksen ajankohta $count korttiin.',
      one: 'Lisättiin viimeisen kertauksen ajankohta $count korttiin.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Poistettiin $count korttia, joihin ei liittynyt muistiinpanoa..',
      one: 'Poistettiin $count kortti, johon ei liittynyt muistiinpanoa.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Korjattiin $count puuttuvaa pakkaa.',
      one: 'Korjattiin $count puuttuva pakka.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Korjattiin $count muistiinpanoa, joissa oli väärä kenttien määrä.',
      one: 'Korjattiin $count muistiinpano, jossa oli väärä kenttien määrä.',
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
      other: 'Poistettiin $count korttia, joista oli kaksoismallit.',
      one: 'Poistettiin $count kortti, josta oli kaksoismalli.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Poistettiin $count korttia, joista puuttui malline.',
      one: 'Poistettiin $count kortti, josta puuttui malline.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Korjattiin $count kertausmerkintää, joissa oli virheellisiä ominaisuuksia.',
      one:
          'Korjattiin $count kertausmerkintä, jossa oli virheellisiä ominaisuuksia.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Korjattiin $count muistiinpanoa, joissa oli virheellisiä UTF-8-merkkejä.',
      one:
          'Korjattiin $count muistiinpano, jossa oli virheellisiä UTF-8-merkkejä.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Korjattiin $count kohdetta, joiden aikaleimat olivat tulevaisuudessa.',
      one: 'Korjattiin $count kohde, jonka aikaleima oli tulevaisuudessa.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Tilastot';

  @override
  String get statisticsDecks => 'Pakat';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Käytä Tarkista tietokanta -toimintoa ja yritä sitten uudelleen.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Opiskele nyt';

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
  String get newCards => 'Uusi';

  @override
  String get learningCards => 'Opittavat';

  @override
  String get reviewCards => 'Erääntyy';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Hanki jaettuja pakkoja';

  @override
  String get createDeck => 'Luo pakka';

  @override
  String get createFilteredDeck => 'Uusi suodatettu pakka';

  @override
  String get create => 'Luo';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Uusi nimi:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Oppimispäivämäärän mukaan, vanhin ensin';

  @override
  String get filteredDeckOrderRandom => 'Satunnainen';

  @override
  String get filteredDeckOrderIntervalsAscending =>
      'Kertausvälien mukaan kasvavassa järjestyksessä';

  @override
  String get filteredDeckOrderIntervalsDescending =>
      'Kertausvälien mukaan laskevassa järjestyksessä';

  @override
  String get filteredDeckOrderLapses => 'Eniten virheitä';

  @override
  String get filteredDeckOrderAdded => 'Lisäysjärjestyksen mukaan';

  @override
  String get filteredDeckOrderDue => 'Erääntyy';

  @override
  String get filteredDeckOrderReverseAdded =>
      'Lisäyspäivämäärän mukaan, uusin ensin';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Palautettavuus, nouseva';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Palautettavuus, laskeva';

  @override
  String get filteredDeckOrderRelativeOverdueness =>
      'Suhteellinen erääntyneisyys';

  @override
  String get filter => 'Suodatin';

  @override
  String get search => 'Etsi';

  @override
  String get limitTo => 'Rajoita';

  @override
  String get cardsSelectedBy => 'korttiin, jotka on valittu perusteella';

  @override
  String get orderAdded => 'Lisäysjärjestyksen mukaan';

  @override
  String get orderDue => 'Erääntymisjärjestyksen mukaan';

  @override
  String get orderRandom => 'Satunnainen';

  @override
  String get enableSecondFilter => 'Käytä toista suodatinta';

  @override
  String get secondSearch => 'Suodatin 2';

  @override
  String get secondLimit => 'Rajoita';

  @override
  String get options => 'Valinnat';

  @override
  String get rescheduleCards =>
      'Ajasta kortit uudestaan perustuen vastauksiini tässä pakassa';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Luo/päivitä tämä pakka, vaikka se olisi tyhjä';

  @override
  String get build => 'Kokoa';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Lisää muistiinpano';

  @override
  String get browseCards => 'Selaa kortteja';

  @override
  String get rebuildFilteredDeck => 'Koosta uudelleen';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Nimeä pakka uudelleen';

  @override
  String get createSubdeck => 'Luo johdannais pakka';

  @override
  String get deckOptions => 'Pakan valinnat';

  @override
  String get deckOptionsNewLimit => 'Uusia kortteja/päivä';

  @override
  String get deckOptionsReviewLimit => 'Kertausten enimmäismäärä/päivä';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Uusia kortteja/päivä';

  @override
  String get deckOptionsReviewDeckLimit => 'Kertausten enimmäismäärä/päivä';

  @override
  String get deckOptionsNewTodayLimit => 'Uusia kortteja/päivä';

  @override
  String get deckOptionsReviewTodayLimit => 'Kertausten enimmäismäärä/päivä';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Uudet kortit eivät huomioi kertausten enimmäismäärää';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'Käytä ylimmän tason pakan rajoja';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Toivottu retentio';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Älä huomioi kertauksia, jotka tapahtuivat ennen';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Jos tämä asetetaan, ennen annettua päivämäärää tarkistettuja kortteja ei oteta huomioon FSRS-parametreja optimoitaessa.\nTämä voi olla hyödyllistä, jos olet tuonut jonkun toisen aikataulutiedot tai muuttanut tapaa, jolla käytät vastauspainikkeita.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Aikatauluta kortit uudelleen muutoksen yhteydessä';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Riippuen toivomastasi retentioajasta, tämä voi johtaa siihen, että suuri määrä kortteja erääntyy, joten sitä ei suositella, kun siirryt ensimmäistä kertaa SM2:sta.';

  @override
  String get deckOptionsLearningStepsTitle => 'Oppimisaskeleet';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Yksi tai useampi aikaväli, välilyönneillä eroteltuna. Ensimmäistä aikaväliä käytetään,\nkun painat `Uudestaan`-painiketta uutta korttia opiskeltaessa, ja se on oletuksena 1 minuutti.\n`Hyvä`-painike siirtää kortin käyttämään seuraavaa aikaväliä, joka on oletuksena 10 minuuttia.\nKun korttiin vastataan oikein kaikkien aikavälien (\"askeleiden\") jälkeen, se siirtyy\nopittavasta kortista kerrattavaksi kortiksi, ja se näytetään toisena päivänä.\n\nViiveet ovat yleensä minuutteja (esim. `1m`) tai päiviä (esim. `2d`), mutta myös tunteja (esim. `1h`) ja sekunteja (esim. `30s`) voidaan käyttää.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Palauta tämä asetus oletusarvoonsa.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Valmistumisen jälkeisen kertausvälin tulisi olla vähintään yhtä pitkä kuin viimeisen oppimisaskeleen.';

  @override
  String get deckOptionsGraduatingIntervalGood =>
      'Valmistumisen jälkeinen kertausväli';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Helpon kortin kertausväli';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Palauta tämä asetus oletusarvoonsa.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Hautaaminen';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Sisarkortit ovat muita kortteja samasta muistiinpanosta (esim. käänteiset kortit tai muut samasta tekstistä tehdyt täyttötehtävät ).\n\nKun tämä asetus on pois päältä, useita kortteja samasta muistiinpanosta voi esiintyä samana päivänä. Kun se on päällä, Anki *hautaa* sisarkortit automaattisesti ja piilottaa ne seuraavaan päivään asti. Tämän vaihtoehdon avulla voit valita, minkälaiset kortit voidaan haudata, kun vastaat johonkin niiden sisarkorteista.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Palauta tämä asetus oletusarvoonsa.';

  @override
  String get deckOptionsBuryNew => 'Hautaa uudet sisarkortit';

  @override
  String get deckOptionsBuryNewDescription =>
      'Piilota tähän liittyvät uudet kortit seuraavaan päivään saakka';

  @override
  String get deckOptionsBuryReviews => 'Hautaa kerrattavat sisarkortit';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Piilota tähän liittyvät kertaukset seuraavaan päivään saakka';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Hautaa usean päivän aikana opittavat sisarkortit';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Viivästetäänkö muita `opittavia` samasta muistiinpanosta tehtyjä kortteja (esim. käänteisiä kortteja,\nvierekkäisiä täyttötehtäviä) seuraavaan päivään.';

  @override
  String get deckOptionsAudioTitle => 'Ääni';

  @override
  String get deckOptionsAudioRevert => 'Palauta tämä asetus oletusarvoonsa.';

  @override
  String get deckOptionsDisableAutoplay => 'Älä toista ääniä automaattisesti';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Tämän ollessa käytössä Anki ei toista ääntä automaattisesti.\nÄänen voi toistaa manuaalisesti klikkaamalla/napauttamalla äänikuvaketta tai käyttämällä toista ääni -toimintoa.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Ohita kysymys, kun vastausta toistetaan uudelleen';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Toistetaanko vastauksen lisäksi myös kysymyksen ääni, kun Toista uudelleen -toimintoa käytetään kortin vastauspuolta tarkasteltaessa.';

  @override
  String get deckOptionsTimerTitle => 'Ajastin';

  @override
  String get deckOptionsTimerRevert => 'Palauta tämä asetus oletusarvoonsa.';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Vastauksen enimmäiskesto sekunneissa';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Yksittäisen kertauksen enimmäiskesto tilastointia varten. Jos vastaus ylittää tämän ajan (esimerkiksi siksi, että lähdit pois näytön ääreltä), kulunut aika tallennetaan asettamasi raja-arvon mukaisesti.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki ajoittaa kertaukset tehokkaammin, kun pidät kun pidät kysymykset lyhyinä.';

  @override
  String get deckOptionsShowAnswerTimer => 'Näytä vastausaika';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Näytä kertausnäkymässä ajastin, joka laskee, kuinka monta sekuntia käytät kunkin kortin kertaukseen.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Pysäytä ajastin vastaamisen jälkeen';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Pysäytetäänkö ajastin kun vastaus paljastetaan.\nTämä ei vaikuta tilastoihin.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Helpon kortin kertausvälin tulisi olla vähintään yhtä pitkä kuin valmistumisen jälkeisen kertausvälin.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Kun FSRS on päällä, usean päivän aikaisen (uudelleen)oppimisen askelten käyttöä ei suositella.';

  @override
  String get deckOptionsLapsesTitle => 'virheet';

  @override
  String get deckOptionsRelearningSteps => 'Uudelleen oppimisen askeleet';

  @override
  String get deckOptionsMinimumLapseInterval => 'Vähimmäiskertausväli';

  @override
  String get deckOptionsLeechThreshold => 'Resurssisyöpön alaraja';

  @override
  String get deckOptionsLeechAction => 'Resurssisyöpön toimenpide';

  @override
  String get deckOptionsLeechSuspendCard => 'Hyllytä kortti';

  @override
  String get deckOptionsLeechTagOnly => 'Liitä vain tunniste';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Palauta tämä asetus oletusarvoonsa.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Kun FSRS on päällä, usean päivän aikaisen (uudelleen)oppimisen askelten käyttöä ei suositella.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Vähimmäiskertausvälin tulisi olla ainakin yhtä suuri kuin viimeisen uudelleen oppimisen askeleen.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Lisäysjärjestys';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Peräkkäinen (vanhimmat kortit ensin)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Satunnainen';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Kun V3-aikataulutusohjelma on käytössä, on parempi valita \"Peräkkäinen\" ja muuttaa uusien korttien keräysjärjetystä tämän sijaan.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Helpot päivät';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Maanantai';

  @override
  String get deckOptionsEasyDayTuesday => 'Tiistai';

  @override
  String get deckOptionsEasyDayWednesday => 'Keskiviikko';

  @override
  String get deckOptionsEasyDayThursday => 'Torstai';

  @override
  String get deckOptionsEasyDayFriday => 'Perjantai';

  @override
  String get deckOptionsEasyDaySaturday => 'Lauantai';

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
  String get deckOptionsEasyDaySunday => 'Sunnuntai';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimi';

  @override
  String get deckOptionsEasyDayReduced => 'Vähennetty';

  @override
  String get deckOptionsEasyDayNormal => 'Normaali';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      '\'Normaali\' -arvon tulisi olla vähintään yksi päivä.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Nykyisiä kertauksia ei ajasteta uudelleen, ellei ”Aikatauluta kortit uudelleen muutoksen yhteydessä” ole käytössä FSRS-asetuksissa.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Esiasetus';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Tämä pakka';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimoi kaikki esiasetukset';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => 'Optimoi kaikki esiasetukset';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Laske optimaaliset painokertoimet';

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
      other: '$percent % $reviews kertauksesta',
      one: '$percent % $reviews kertauksesta',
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
    return 'Optimoidaan esiasetuksia $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews kertausta',
      one: '$reviews kertaus',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent =>
      'Laske optimaaliset painokertoimet';

  @override
  String get deckOptionsFsrsParameters => 'Mallin painokertoimet';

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
      'Annetut FSRS:n painokertoimet ovat virheellisiä. Jätä ne tyhjiksi käyttääksesi oletusarvoja.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Suorita kuntotarkistus optimoinnin yhteydessä';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Yritä uudelleen';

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
      'FSRS:n painokertoimet vaikuttavat tällä hetkellä optimaalisilta.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Kertauksia ei löytynyt. Tarkista että tämä esiasetus on käytössä kaikissa pakoissa jotka haluat optimoida (mukaan luken alipakat), ja yritä sitten uudelleen.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Kuntotarkistus:\nFSRS mukautuu muistisi toimintaan hyvin.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Kuntotarkastus:\nFSRS:n on vaikea ennustaa muistiasi. Suosituksia:\n\n- Hyllytä tai muotoile resurssisyöpöt kortit uudelleen.\n- Käytä vastauspainikkeita johdonmukaisesti. Pidä mielessä, että ”Vaikea” on hyväksytty arvosana, ei hylätty.\n- Ymmärrä ennen kuin opettelet ulkoa.\n\nJos noudatat näitä suosituksia, suorituskyky paranee yleensä seuraavien kuukausien aikana.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Arvioi';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Peruuta';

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
      'Kertauksia ei löytynyt. Tarkista että tämä esiasetus on käytössä kaikissa pakoissa jotka haluat optimoida (mukaan luken alipakat), ja yritä sitten uudelleen.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Ei riittävästi menneitä kertauksia tämän toiminnon suorittamiseen.';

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
  String get deckQuestionAction => 'Kysymysten toiminto';

  @override
  String get deckAnswerAction => 'Vastaustoiminto';

  @override
  String get deckSecondsToShowQuestion => 'Kysymyksen näyttöaika (s)';

  @override
  String get deckSecondsToShowAnswer => 'Vastauksen näyttöaika (s)';

  @override
  String get deckWaitForAudio => 'Odota äänen päättymistä';

  @override
  String get deckAutoAdvanceShowAnswer => 'Näytä vastaus';

  @override
  String get deckAutoAdvanceShowReminder => 'Näytä muistutus';

  @override
  String get deckAutoAdvanceBuryCard => 'Piilota kortti';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Vastaa uudelleen';

  @override
  String get deckAutoAdvanceAnswerGood => 'Vastaa Hyvä';

  @override
  String get deckAutoAdvanceAnswerHard => 'Vastaa Vaikea';

  @override
  String get deckOptionsDiscardTitle => 'Hylätäänkö muutokset?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Hylkää';

  @override
  String get customStudy => 'Mukautettu opiskelu';

  @override
  String get exportDeck => 'Vie pakka';

  @override
  String get exportDialogTitle => 'Vie pakka';

  @override
  String get exportFormat => 'Vientimuoto';

  @override
  String get exportScope => 'Pakat';

  @override
  String get allDecks => 'Kaikki pakat';

  @override
  String get exportCollection => 'Anki-kokoelmapaketti';

  @override
  String get exportApkg => 'Anki-pakkapakkaus';

  @override
  String get exportNotes => 'Muistiinpanot pelkkänä tekstinä';

  @override
  String get exportCards => 'Kortit muotoilemattomana tekstinä';

  @override
  String get export => 'Vie';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Tuo';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Tuodaan tiedostoa...';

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
  String get exportReadyTitle => 'Vienti valmis';

  @override
  String get exportSave => 'Tallenna';

  @override
  String get exportShare => 'Jaa';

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
  String get includeScheduling => 'Liitä ajastustiedot';

  @override
  String get includeDeckConfigs => 'Sisällytä pakan esiasetukset';

  @override
  String get includeMedia => 'Sisältää mediatiedostoja';

  @override
  String get includeLegacy =>
      'Tuki vanhemmille Anki-versioille (hitaampi / suuremmat tiedostot)';

  @override
  String get includeHtml => 'Sisällytä HTML ja mediaviittaukset';

  @override
  String get includeTags => 'Liitä tunnisteet:';

  @override
  String get includeDeckName => 'Sisällytä pakan nimi';

  @override
  String get includeNotetypeName => 'Sisällytä muistiinpanotyypin nimi';

  @override
  String get includeGuid => 'Sisällytä yksilöllinen tunniste';

  @override
  String get unbury => 'Poista piilotus/hyllytys';

  @override
  String get createShortcut => 'Luo pikakuvake';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Aloitusnäyttösi ei salli AnkiDroidin lisätä pikakuvakkeita';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Virhe lisättäessä pikakuvaketta: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Muuta kuvausta';

  @override
  String get deckDescriptionLabel => 'Kuvaus';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Kuvaus päivitetty';

  @override
  String get deckDescriptionDiscardTitle => 'Hylätäänkö muutokset?';

  @override
  String get deckDescriptionDiscardMessage => 'Hylätäänkö muutokset?';

  @override
  String get deckDescriptionDiscard => 'Hylkää';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Poista pakka';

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
  String get browserSearchHint => 'Hae';

  @override
  String get browserManageColumns => 'Hallitse sarakkeita';

  @override
  String get browserColumnOptions => 'Hallitse sarakkeita';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Jätä pois sarake';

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
  String get browserHistoryAllCards => 'Kaikki kortit';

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
  String get browserHistoryClear => 'Tyhjennä historia';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Koko kokoelma';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Pakat';

  @override
  String get browserFilterNoteTypes => 'Muistiinpanotyypit';

  @override
  String get browserFilterTags => 'Tunnisteet';

  @override
  String get browserFilterFlags => 'Liput';

  @override
  String get browserFilterCardStates => 'Kortin tila';

  @override
  String get browserFilterFlagNone => 'Ei lippua';

  @override
  String get browserFilterFlagRed => 'Punainen';

  @override
  String get browserFilterFlagOrange => 'Oranssi';

  @override
  String get browserFilterFlagGreen => 'Vihreä';

  @override
  String get browserFilterFlagBlue => 'Sininen';

  @override
  String get browserFilterFlagPink => 'Pinkki';

  @override
  String get browserFilterFlagTurquoise => 'Turkoosi';

  @override
  String get browserFilterFlagPurple => 'Violetti';

  @override
  String get browserFilterCardStateNew => 'Uusi';

  @override
  String get browserFilterCardStateLearning => 'Opittavat';

  @override
  String get browserFilterCardStateReview => 'Kertaus';

  @override
  String get browserFilterCardStateBuried => 'Haudatut';

  @override
  String get browserFilterCardStateSuspended => 'Hyllytetyt';

  @override
  String get browserSaveSearch => 'Tallenna haku';

  @override
  String get browserSavedSearches => 'Omat haut';

  @override
  String get browserSavedSearchName => 'Nimi nykyiselle haulle';

  @override
  String get browserSavedSearchDuplicate => 'Nimi on jo olemassa';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Kysymys';

  @override
  String get browserColumnAnswer => 'Vastaus';

  @override
  String get browserColumnSortField => 'Lajittelukenttä';

  @override
  String get browserColumnDeck => 'Pakka';

  @override
  String get browserColumnTags => 'Tunnisteet';

  @override
  String get browserColumnCards => 'Kortit';

  @override
  String get browserColumnCardType => 'Kortin tyyppi';

  @override
  String get browserColumnNoteType => 'Muistiinpanotyyppi';

  @override
  String get browserColumnDue => 'Erääntyy';

  @override
  String get browserColumnEase => 'Helppous';

  @override
  String get browserColumnAverageEase => 'Keskimääräinen helppous';

  @override
  String get browserColumnCardModified => 'Korttia muokattu';

  @override
  String get browserColumnCreated => 'Luomisaika';

  @override
  String get browserColumnNoteModified => 'Muistiinpanoa muokattu';

  @override
  String get browserColumnInterval => 'Kertausväli';

  @override
  String get browserColumnAverageInterval => 'Keskimääräinen kertausväli';

  @override
  String get browserColumnLapses => 'Virheet';

  @override
  String get browserColumnReviews => 'Läpikäynnit';

  @override
  String get browserColumnFsrsDifficulty => 'Vaikeus';

  @override
  String get browserColumnFsrsRetrievability => 'Palautettavuus';

  @override
  String get browserColumnFsrsStability => 'Vakaus';

  @override
  String get browserColumnOriginalPosition => 'Sijainti';

  @override
  String get browserDueFiltered => '(suodatettu)';

  @override
  String get browserNew => 'Uusi';

  @override
  String browserDueNew(int count) {
    return 'Uudet nro $count';
  }

  @override
  String get browserLearning => '(opittavana)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount sekunti';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count sekuntia',
      one: '$count sekunti',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount minuutti';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count minuuttia',
      one: '$count minuutti',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount tunti';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count tuntia',
      one: '$count tunti',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount päivä';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count päivää',
      one: '$count päivä',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount kuukausi';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count kuukautta',
      one: '$count kuukausi',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount vuosi';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count vuotta',
      one: '$count vuosi',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode =>
      'Vaihda korttien ja muistiinpanojen näyttämisen välillä';

  @override
  String get browserModeCards => 'Kortit';

  @override
  String get browserModeNotes => 'Muistiinpanot';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Opiskele nyt';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Kysymyksen esitysaika päättyi';

  @override
  String get reviewerAnswerReminder => 'Vastausaika päättyi';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Näytä vastaus';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Äänitä';

  @override
  String get reviewerStopVoiceRecording => 'Pysäytä';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Toista';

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
  String get reviewerAgain => 'Uudestaan';

  @override
  String get reviewerHard => 'Vaikea';

  @override
  String get reviewerGood => 'Hyvä';

  @override
  String get reviewerEasy => 'Helppo';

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
  String get reviewerTimeboxTitle => 'Aikaikkuna saavutettu';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps korttia opiskeltu ajassa $duration',
      one: '$reps korttia opiskeltu ajassa $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minuutissa',
      one: '$minutes minuutissa',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Jatka';

  @override
  String get reviewerTimeboxFinish => 'Lopeta';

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
  String get browserPreviewMark => 'Merkitse tai poista merkintä';

  @override
  String get browserPreviewFlag => 'Liputa';

  @override
  String get browserPreviewEdit => 'Muokkaa muistiinpanoa';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Ei lippua';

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
  String get browserPreviewPrevious => 'Takaisin';

  @override
  String get browserPreviewNext => 'Seuraava';

  @override
  String get browserPreviewShowAnswer => 'Näytä vastaus';

  @override
  String get browserPreviewBackSideOnly => 'Käytä vain käätöpuolta';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get browserPreview => 'Esikatselu';

  @override
  String get browserEdit => 'Muokkaa';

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
    return '$action kumottu';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Kumoa $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Tee uudelleen $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action kumottu';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Tee uudelleen $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Kumoa';

  @override
  String get browserRedoBulkAction => 'Tee uudelleen';

  @override
  String get browserSuspend => 'Hyllytä';

  @override
  String get browserBury => 'Piilota';

  @override
  String get browserDelete => 'Poista';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Valitse esitysjärjestys';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Aktiivinen';

  @override
  String get browserSortOtherSection => 'Saatavilla';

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
  String get noteEditorTitle => 'Muokkaa muistiinpanoa';

  @override
  String get noteEditorAddTitle => 'Lisää merkintä';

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
  String get noteEditorSaving => 'Tallennetaan muistiinpanoa';

  @override
  String get noteEditorSaved => 'Merkintä tallennettu';

  @override
  String get noteEditorManageTypes => 'Hallinnoi merkintöjen malleja';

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
  String get noteEditorTags => 'Tunnisteet';

  @override
  String get noteEditorEditTags => 'Muokkaa tageja';

  @override
  String get noteEditorAddTag => 'Lisää tunniste';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'This tag already exists';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Suodata tunnisteita';

  @override
  String get noteEditorDeck => 'Pakka';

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
  String get noteEditorNoteType => 'Muistiinpanotyyppi';

  @override
  String get noteEditorChooseDeck => 'Valitse pakka';

  @override
  String get noteEditorFilterDecks => 'Etsi pakkoja';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Ensimmäinen kenttä on tyhjä.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Lisääminen ei onnistu. Joko et ole lisännyt yhtään peitettä tai ensimmäinen kenttä on tyhjä.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Aukkotehtävät toimivat vain aukkotehtävätyyppisissä muistiinpanoissa';

  @override
  String get noteEditorFieldNotCloze =>
      'Aukkotehtäviä voi lisätä vain kenttiin, joissa käytetään \'cloze:\'-suodatinta. Ensimmäinen kenttä on tyypillisesti tällainen.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Valmis';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Poistetaan pakka…';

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
  String get undoDeckDeletion => 'Kumoa';

  @override
  String get redoDeckDeletion => 'Tee uudelleen';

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
  String get undoDeckUnbury => 'Kumoa';

  @override
  String get redoDeckUnbury => 'Tee uudelleen';

  @override
  String get customStudyCardStateOrTag =>
      'Opiskele kortteja, joilla on tietty tila tai tunniste';

  @override
  String get customStudyNewCardsOnly => 'Vain uudet kortit';

  @override
  String get customStudyDueCardsOnly => 'Vain erääntyneet kortit';

  @override
  String get customStudyReviewCardsRandom =>
      'Kaikki kerrattavat kortit satunnaisessa järjestyksessä';

  @override
  String get customStudyAllCardsRandom =>
      'Kaikki kortin satunnaisessa järjestyksessä (älä ajasta uudelleen)';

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
  String get reviewAhead => 'Kertaa etukäteen';

  @override
  String get reviewAheadDays => 'Kertaa ennalta';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Kertaa unohdettuja kortteja';

  @override
  String get forgottenCardsDays => 'Kertaa unohdetut kortit viimeiseltä';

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
  String get previewNewCards => 'Esikatsele uusia kortteja';

  @override
  String get previewNewCardsDays =>
      'Esikatsele uusia kortteja, jotka on lisätty viimeisenä';

  @override
  String get increaseTodaysNewLimit =>
      'Kasvata tämän päivän uusien korttien ylärajaa';

  @override
  String get increaseTodaysReviewLimit =>
      'Kasvata tänään kerrattavien korttien ylärajaa';

  @override
  String availableNewCards(String countString) {
    return 'Uusia kortteja saatavilla: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Kortteja saatavilla kerrattavaksi: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count alipakoissa)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards => 'Yksikään kortti ei vastaa annettuja ehtoja';

  @override
  String get day => 'päivä';

  @override
  String get days => 'päivää';

  @override
  String get fsrsSimulatorTitle => 'FSRS-simulaattori (kokeellinen)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS:n toivotun retention simulaattori (kokeellinen)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Simuloitavien päivien määrä';

  @override
  String get fsrsSimulatorExtraCards =>
      'Simulaatioon sisällytettävät uudet lisäkortit';

  @override
  String get fsrsSimulatorDesiredRetention => 'Toivottu retentio';

  @override
  String get fsrsSimulatorAdvanced => 'Lisäasetukest';

  @override
  String get fsrsSimulatorMaxInterval => 'Enimmäiskertausväli';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Uudet kortit eivät huomioi kertausten enimmäismäärää';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Hyllytä resurssisyöpöt';

  @override
  String get fsrsSimulatorLeechThreshold => 'Resurssisyöpön alaraja';

  @override
  String get fsrsSimulatorSmooth => 'Sulavalinjainen kuvaaja';

  @override
  String get fsrsSimulatorEasyDays => 'Helpot päivät';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simuloi';

  @override
  String get fsrsSimulatorClearLast => 'Poista viimeisin simulaatio';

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
  String get fsrsSimulatorTime => 'Kertausaika / päivä';

  @override
  String get fsrsSimulatorMemorized => 'Opittu ulkoa';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Todellinen retentio';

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
      'Kerrattavien korttien lajittelujärjestys';

  @override
  String get fsrsSimulatorOptimalRetention => 'Laske optimaalinen retentio';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Laske optimaalinen retentio';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteraatio: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Pienin suositeltu retentio: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Valitsemasi retentio on alle optimitason. Sen korottaminen on suositeltavaa.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Optimaalisen retention määrittäminen ei onnistunut.';

  @override
  String get fsrsReviewOrderDay => 'Eräpäivän mukaan, sitten satunnaisesti';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Eräpäivän mukaan, sitten pakasta';

  @override
  String get fsrsReviewOrderDeckThenDay =>
      'Pakan järjestyksen mukaan, sitten eräpäivän mukaan';

  @override
  String get fsrsReviewOrderIntervalsAscending =>
      'Kertausvälien mukaan nousevassa järjestyksessä';

  @override
  String get fsrsReviewOrderIntervalsDescending =>
      'Kertausvälien mukaan laskevassa järjestyksessä';

  @override
  String get fsrsReviewOrderEaseAscending => 'Helpoimmasta vaikeimpaan';

  @override
  String get fsrsReviewOrderEaseDescending => 'Vaikeimmasta helpoimpaan';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Palautettavuus, nouseva';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Palautettavuus, laskeva';

  @override
  String get fsrsReviewOrderRandom => 'Satunnainen';

  @override
  String get deckOptionsDisplayOrderTitle => 'Esitysjärjestys';

  @override
  String get deckOptionsNewGatherPriority => 'Uusien korttien keräysjärjestys';

  @override
  String get deckOptionsGatherDeck => 'Pakan järjestyksen mukaan';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Ensin pakka, sitten satunnaiset muistiinpanot';

  @override
  String get deckOptionsGatherLowestPosition => 'Nousevassa järjestyksessä';

  @override
  String get deckOptionsGatherHighestPosition => 'Laskevassa järjestyksessä';

  @override
  String get deckOptionsGatherRandomNotes => 'Satunnaiset muistiinpanot';

  @override
  String get deckOptionsGatherRandomCards => 'Satunnaiset kortit';

  @override
  String get deckOptionsNewCardSortOrder =>
      'Uusien korttien lajittelujärjestys';

  @override
  String get deckOptionsSortTemplateThenGather => 'Korttimallin mukaan';

  @override
  String get deckOptionsSortGather => 'Keräysjärjestyksen mukaan';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Korttimallin mukaan, sitten satunnaisesti';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Satunnainen muistiinpano, sitten korttimallin mukaan';

  @override
  String get deckOptionsSortRandom => 'Satunnainen';

  @override
  String get deckOptionsNewReviewMix =>
      'Uusien ja kerrattavien keskinäinen järjestys';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Usean päivän aikana opittavien ja kerrattavien keskinäinen järjestys';

  @override
  String get deckOptionsMixWithReviews => 'Sekoita kerrattavien kanssa';

  @override
  String get deckOptionsMixAfterReviews =>
      'Näytä kerrattavien korttien jälkeen';

  @override
  String get deckOptionsMixBeforeReviews => 'Näytä ennen kerrattavia kortteja';

  @override
  String get deckOptionsReviewOrder =>
      'Kerrattavien korttien lajittelujärjestys';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Eräpäivän mukaan, sitten satunnaisesti';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Eräpäivän mukaan, sitten pakasta';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Pakan järjestyksen mukaan, sitten eräpäivän mukaan';

  @override
  String get deckOptionsReviewIntervalsAscending =>
      'Kertausvälien mukaan nousevassa järjestyksessä';

  @override
  String get deckOptionsReviewIntervalsDescending =>
      'Kertausvälien mukaan laskevassa järjestyksessä';

  @override
  String get deckOptionsReviewEaseAscending => 'Helpoimmasta vaikeimpaan';

  @override
  String get deckOptionsReviewEaseDescending => 'Vaikeimmasta helpoimpaan';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Kasvava vaikeus';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => 'Laskeva vaikeus';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Palautettavuus, nouseva';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Palautettavuus, laskeva';

  @override
  String get deckOptionsReviewRelativeOverdueness =>
      'Suhteellinen erääntyneisyys';

  @override
  String get deckOptionsReviewRandom => 'Satunnainen';

  @override
  String get deckOptionsReviewAdded => 'Lisäysjärjestyksen mukaan';

  @override
  String get deckOptionsReviewReverseAdded =>
      'Lisäyspäivämäärän mukaan, uusin ensin';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Lisäasetukset';

  @override
  String get deckOptionsAdvancedRevert => 'Palauta tämä asetus oletusarvoonsa.';

  @override
  String get deckOptionsCustomScheduling => 'Mukautettu aikataulutus';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Vaikuttaa koko kokoelmaan. Käytä omalla vastuulla!';

  @override
  String get deckOptionsMaximumInterval => 'Enimmäiskertausväli';

  @override
  String get deckOptionsHistoricalRetention => 'Historiallinen retentio';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Kun osa kertaushistoriastasi puuttuu, FSRS:n on täytettävä aukot. Lähtökohtaisesti se olettaa, että muistit aikanaan kerratessasi 90 % oppimateriaalista. Jos vanha retentionsi oli huomattavasti suurempi tai pienempi kuin 90 %, tämän vaihtoehdon säätäminen antaa FSRS:lle mahdollisuuden arvioida puuttuvia kertauksia paremmin.\n\nKertaushistoriasi voi olla puutteellinen kahdesta syystä:\n1. Koska olet käyttänyt \"Älä huomioi kertauksia, jotka tapahtuivat ennen” -toimintoa.\n2. Koska olet aiemmin poistanut kertaustiedot vapauttaaksesi tilaa tai tuonut aineistoa toisesta aikavälikertausohjelmasta.\n\nJälkimmäinen tapaus on melko harvinainen, joten jos et ole käyttänyt ensimmäistä vaihtoehtoa, sinun ei todennäköisesti tarvitse muokata tätä asetusta.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Suurin mahdollinen viive kertausten välillä, päivissä mitattuna. Kun kerrattava kortti on saavuttanut tämän rajan, `Vaikea`, `Hyvä` ja `Helppo` antavat kaikki saman viiveen. Mitä lyhyemmäksi asetat tämän, sitä suurempi työmääräsi on.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Enimmäisaikaväliksi ei suositella alle 6:a kuukautta.';

  @override
  String get deckOptionsStartingEase => 'Aloitushelppous';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Helppouskerroin, jonka uudet kortit saavat aluksi. Oletusarvoisesti `Hyvä`-painikkeen painaminen juuri opitussa kortissa viivästyttää seuraavaa kerausta 2,5-kertaisella viiveellä edelliseen verrattuna.';

  @override
  String get deckOptionsEasyBonus => 'Vastauksesta \"Helppo\" saatava bonus';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Lisäkerroin, jota sovelletaan kerrattaviin kortteihin, joissa käytät `Helppo`-painiketta.';

  @override
  String get deckOptionsIntervalModifier => 'Kertausvälimuokkaaja';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Tätä kerrointa sovelletaan kaikkiin kertauksiin, ja pienillä säädöillä voidaan tehdä Ankin aikataulutusta varovaisemmaksi tai aggressiivisemmaksi. Lue käyttöopas, ennen kuin muutat tätä asetusta.';

  @override
  String get deckOptionsHardInterval => 'Vaikea kertausväli';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Kertausväliin sovellettava kerroin, kun `Vaikea`-painiketta käytetään.';

  @override
  String get deckOptionsNewInterval => 'Uusi kertausväli';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Kertausväliin sovellettava kerroin, kun `Uudelleen`-painiketta käytetään.';

  @override
  String get noteEditorSave => 'Tallenna';

  @override
  String get noteEditorCancel => 'Peruuta';

  @override
  String get noteEditorAdd => 'Add';

  @override
  String get noteEditorDone => 'Vahvista';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Kortti';

  @override
  String get cardInfoCardId => 'Kortin tunnus';

  @override
  String get cardInfoNoteId => 'Muistiinpanon tunnus';

  @override
  String get cardInfoDeck => 'Pakka';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Kertausväli';

  @override
  String get cardInfoReviews => 'Läpikäynnit';

  @override
  String get cardInfoLapses => 'Virheet';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Tunnisteet';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Lisätty';

  @override
  String get cardInfoFirstReview => 'Ensimmäinen kertaus';

  @override
  String get cardInfoLatestReview => 'Viimeisin kertaus';

  @override
  String get cardInfoDueDate => 'Erääntyy';

  @override
  String get cardInfoStatsInterval => 'Kertausväli';

  @override
  String get cardInfoEase => 'Helppous';

  @override
  String get cardInfoStatsReviews => 'Kertaukset';

  @override
  String get cardInfoStatsLapses => 'Virheet';

  @override
  String get cardInfoAverageTime => 'Keskimääräinen vastausaika';

  @override
  String get cardInfoTotalTime => 'Kokonaisaika';

  @override
  String get cardInfoStatsType => 'Kortin tyyppi';

  @override
  String get cardInfoNotetype => 'Muistiinpanotyyppi';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Luokitus';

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
  String get mediaCheck => 'Tarkista media';

  @override
  String get mediaCheckLoading => 'Tarkistetaan mediaa…';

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
  String get mediaCheckDeleteUnused => 'Poista käyttämättömät tiedostot';

  @override
  String get mediaCheckConfirmTrash => 'Poistetaanko käyttämätön media?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Palauta poistetut';

  @override
  String get mediaCheckEmptyTrash => 'Tyhjennä roskakori';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Lisää \'media puuttuu\' -tunniste';

  @override
  String get mediaCheckMissingTag => 'media-puuttuu';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Tarkista mediatiedostot';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Tänään';

  @override
  String get statisticsYesterday => 'Eilen';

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
  String get statisticsEaseGraph => 'Vastauspainikkeet';

  @override
  String get statisticsDifficultyGraph => 'Vaikeus';

  @override
  String get statisticsRetrievabilityGraph => 'Palautettavuus';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Vakaus';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Aikaväli';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Päivittäinen työmäärä';

  @override
  String get statisticsGraphBacklog => 'Rästiin jääneet';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Eilen';

  @override
  String get statisticsPeriodWeek => 'Viime viikko';

  @override
  String get statisticsPeriodMonth => 'Viime kuukausi';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Viime vuosi';

  @override
  String get statisticsPeriodAllTime => 'Alusta alkaen';

  @override
  String get statisticsTypeLearning => 'Opittavat';

  @override
  String get statisticsTypeRelearning => 'Uudelleen opittavat';

  @override
  String get statisticsTypeYoung => 'Nuoret';

  @override
  String get statisticsTypeMature => 'Varmat';

  @override
  String get statisticsTypeFiltered => 'Suodatetut';

  @override
  String get statisticsHoursTotal => 'Yhteensä';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Oikein';

  @override
  String get statisticsRetentionFailed => 'Väärin';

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
  String get statisticsSavePdf => 'Tallenna PDF';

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
  String get statisticsPrintAverage => 'Keskiarvo';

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
  String get statisticsPrintYes => 'Kyllä';

  @override
  String get statisticsPrintNo => 'Ei';

  @override
  String get emptyCardsTitle => 'Tyhjät kortit';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Ei tyhjiä kortteja.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Poista tyhjät kortit';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Poistetaan...';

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
