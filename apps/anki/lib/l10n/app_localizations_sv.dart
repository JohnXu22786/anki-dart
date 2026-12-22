// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Swedish (`sv`).
class AppLocalizationsSv extends AppLocalizations {
  AppLocalizationsSv([String locale = 'sv']) : super(locale);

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
  String get reviewerBack => 'Tillbaka';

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
  String get collectionOpenFailed => 'Samlingen är inte öppnad';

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
  String get collectionDefaultDeck => 'Förval';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Bas (och omvänt kort)';

  @override
  String get collectionBasicOptionalReversed => 'Bas (valbart omvänt kort)';

  @override
  String get collectionCloze => 'Lucktext';

  @override
  String get collectionFront => 'Framsida';

  @override
  String get collectionBack => 'Baksida';

  @override
  String get collectionAddReverse => 'Lägg till Omvänt';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Baksida Extra';

  @override
  String get collectionComments => 'Kommentarer';

  @override
  String get collectionCardOne => 'Kort 1';

  @override
  String get collectionCardTwo => 'Kort 2';

  @override
  String get collectionImageOcclusion => 'Bildövertäckning';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Bild';

  @override
  String get collectionHeader => 'Sidhuvud';

  @override
  String get collectionToggleMasks => 'Växla maskering';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Inställningar';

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
  String get preferencesGeneral => 'Allmänt';

  @override
  String get preferencesTheme => 'Tema';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Ljus';

  @override
  String get preferencesThemeDark => 'Mörk';

  @override
  String get preferencesLanguage => 'Språk';

  @override
  String get preferencesLanguageSystem => 'Systemspråk';

  @override
  String get preferencesAccessibility => 'Tillgänglighet';

  @override
  String get preferencesBrowser => 'Kortbläddrare';

  @override
  String get preferencesBrowserFontSize => 'Typsnittsstorlek i kortbläddrare';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Visa filnamn i kortbläddraren';

  @override
  String get preferencesControls => 'Kontroller';

  @override
  String get preferencesGestures => 'Aktivera gester';

  @override
  String get preferencesGesturesSummary =>
      'Koppla gester till handlingar, som t ex att svara på eller redigera kort.';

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
  String get preferencesCenterVertically => 'Centrera';

  @override
  String get preferencesAnswerButtonPosition => 'Svarsknapparnas placering';

  @override
  String get preferencesPositionTop => 'Högst upp';

  @override
  String get preferencesPositionBottom => 'Längst ned';

  @override
  String get preferencesPositionHidden => 'Ingen';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9-punkters pekning';

  @override
  String get preferencesCornerGesturesSummary =>
      'Tillåt tryckgester i skärmhörnen';

  @override
  String get preferencesSwipeSensitivity => 'Svepkänslighet';

  @override
  String get preferencesDoubleTapTimeout => 'Dubbeltryck tidsintervall';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Profiler';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Lägg till profil';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Lägg till';

  @override
  String get deckPickerAdd => 'Lägg till';

  @override
  String get save => 'Spara';

  @override
  String get cardTemplateEditorTitle => 'Korttyper';

  @override
  String get cardTemplate => 'Mall';

  @override
  String get cardTemplateFrontTab => 'Fråga';

  @override
  String get cardTemplateBackTab => 'Svar';

  @override
  String get cardTemplateStylingTab => 'Stilmall';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Lägg till fält';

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
  String get cardTemplateQuestion => 'Mall för framsida';

  @override
  String get cardTemplateAnswer => 'Mall för baksida';

  @override
  String get cardTemplateCss => 'Stilmall';

  @override
  String get cardTemplateSaved => 'Ändringar sparade.';

  @override
  String get cardTemplateDiscardTitle => 'Kasta ändringar?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Kasta';

  @override
  String get editCardTemplates => 'Redigera kort';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Avbryt';

  @override
  String get deckPickerCancel => 'Avbryt';

  @override
  String get rename => 'Byt namn';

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
  String get close => 'Stäng';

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
  String get deckPickerTitle => 'Kortlekar';

  @override
  String get deckPickerSyncAccount => 'Synkronisera konto';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Kortlekar';

  @override
  String get searchDecks => 'Sök kortlekar';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Stäng';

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
  String get addReminder => 'Lägg till påminnelse';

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
  String get addDeckReminder => 'Lägg till påminnelse';

  @override
  String get addAllDecksReminder => 'Lägg till påminnelse';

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
  String get checkDatabase => 'Kontrollera databas';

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
  String get databaseCheckProgressTitle => 'Kontrollera databas';

  @override
  String get databaseCheckStageIntegrity => 'Kontrollerar samling ...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Kontrollerar kort ...';

  @override
  String get databaseCheckStageNotes => 'Kontrollerar noter ...';

  @override
  String get databaseCheckStageHistory => 'Kontrollerar historik ...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'Databasen återuppbyggd och optimerad.';

  @override
  String get databaseCheckCorrupt =>
      'Samlingen är korrupt. Var god se manualen.';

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
      other: 'Åtgärdade $count kort med ogiltiga egenskaper',
      one: 'Åtgärdade $count kort med ogiltiga egenskaper',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Senaste repetitionstid lades till $count kort.',
      one: 'Senaste repetitionstid lades till $count kort.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tog bort $count kort utan noter.',
      one: 'Tog bort $count kort utan not.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixade $count saknad kortlekar.',
      one: 'Fixade $count saknad kortlek.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixade $count noter med fel fältantal.',
      one: 'Fixade $count not med fel fältantal.',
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
      other: 'Tog bort $count med dublettmallar.',
      one: 'Tog bort $count med dublettmall.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tog bort $count kort som saknade mallar.',
      one: 'Tog bort $count kort som saknade mall.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixade $count repetitioner med ogiltiga egenskaper.',
      one: 'Fixade $count repetition med ogiltiga egenskaper.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixade $count noter med ogiltiga utf8-karaktärer.',
      one: 'Fixade $count not med ogiltiga utf8-karaktärer.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixade $count objekt med tidsstämplar i framtiden.',
      one: 'Fixade $count objekt med tidsstämplar i framtiden.',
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
  String get statisticsDecks => 'Kortlekar';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Var god använd funktionen Kontrollera databas, och försök sedan igen.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Plugga nu';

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
  String get newCards => 'Ny';

  @override
  String get learningCards => 'Inlärning';

  @override
  String get reviewCards => 'Kö';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Hämta delade kortlekar';

  @override
  String get createDeck => 'Skapa kortlek';

  @override
  String get createFilteredDeck => 'Skapa filtrerad kortlek';

  @override
  String get create => 'Skapa';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Nytt namn:';

  @override
  String get deckNameExists => 'Namnet finns redan';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'Äldsta sedda först';

  @override
  String get filteredDeckOrderRandom => 'Slumpmässigt';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Ökande intervaller';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Minskande intervaller';

  @override
  String get filteredDeckOrderLapses => 'Flest bortglömda';

  @override
  String get filteredDeckOrderAdded => 'Ordnade efter tilläggsdatum';

  @override
  String get filteredDeckOrderDue => 'Kö';

  @override
  String get filteredDeckOrderReverseAdded => 'Senast tillagda först';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Ökande återkallbarhet';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Minskande återkallbarhet';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Relativ försening';

  @override
  String get filter => 'Filter';

  @override
  String get search => 'Sök';

  @override
  String get limitTo => 'Begränsa till';

  @override
  String get cardsSelectedBy => 'och använd urval';

  @override
  String get orderAdded => 'Ordnade efter tilläggsdatum';

  @override
  String get orderDue => 'Ordnade efter förfallodatum';

  @override
  String get orderRandom => 'Slumpmässigt';

  @override
  String get enableSecondFilter => 'Aktivera sekundärt filter';

  @override
  String get secondSearch => 'Filter 2';

  @override
  String get secondLimit => 'Begränsa till';

  @override
  String get options => 'Alternativ';

  @override
  String get rescheduleCards =>
      'Schemalägg kort baserat på mina svar i denna kortlek';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Skapa/uppdatera denna kortlek även om den är tom';

  @override
  String get build => 'Bygg';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Lägg till not';

  @override
  String get browseCards => 'Bläddra kort';

  @override
  String get rebuildFilteredDeck => 'Återskapa';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Byt namn på kortlek';

  @override
  String get createSubdeck => 'Skapa underkortlek';

  @override
  String get deckOptions => 'Kortleksalternativ';

  @override
  String get deckOptionsNewLimit => 'Nya kort/dag';

  @override
  String get deckOptionsReviewLimit => 'Maximalt antal repetitioner/dag';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Nya kort/dag';

  @override
  String get deckOptionsReviewDeckLimit => 'Maximalt antal repetitioner/dag';

  @override
  String get deckOptionsNewTodayLimit => 'Nya kort/dag';

  @override
  String get deckOptionsReviewTodayLimit => 'Maximalt antal repetitioner/dag';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Nya kort ignorerar daglig begränsning';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'Tillämpa alltid gränser på toppnivå';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Önskad återkallningskvot';

  @override
  String get deckOptionsIgnoreBeforeDate => 'Ignorera repetitioner innan';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Om aktiverat kommer kort repeterade före det tillhandahållna datumet att ignoreras när FSRS-parametrarna optimeras.\nDetta kan vara användbart om någon annans schemaläggningsdata har importerats, eller sättet svarsknapparna brukas är annorlunda.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange => 'Omplanera kort vid ändring';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Rekommenderas ej vid det inledande bytet från SM-2 eftersom detta, beroende på den önskade\nåterkallningskvoten, kan resultera i att ett stort antal kort förfaller.\n\nAnvänd detta alternativ förbehållsamt, då det kommer lägga till en repetitionspost för varje kort\noch därmed öka storleken på samlingen.';

  @override
  String get deckOptionsLearningStepsTitle => 'Inlärningssteg';

  @override
  String get deckOptionsLearningStepsDescription =>
      'En eller flera frister, separerade med blanksteg. Den första fristen kommer användas\nnär knappen `Igen` nedtrycks, och är som förval 1 minut.\nKnappen `Bra` kommer kortet avancera till nästa steg, vilket som förval är 10 minuter.\nNär alla inlärningssteg har passerats kommer kortet att befordras till ett repetitionskort och\nschemaläggas till en annan dag. Frist skrivs typiskt i minuter (e.g. `1m`) eller dagar (e.g. `2d`), men timmar (e.g. `1h`) och sekunder (e.g. `30s`) är också godtagbara.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Återställ denna inställning till sitt förvalda värde?';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Befordringsintervallet bör vara åtminstone lika långt som det sista inlärningssteget.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Befordringsintervall';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Lätt intervall';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Återställ denna inställning till sitt förvalda värde?';

  @override
  String get deckOptionsBurySiblingsTitle => 'Döljande';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Syskon är andra kort från samma not (e.g. fram/omvända kort, eller andra\nlucktexter från samma text).\n\nNär detta alternativ är inaktiverat kan många kort från samma not visas på samma\ndag. När detta alternativ är aktiverat kommer Anki att *dölja* syskon, vilket gömmer dem tills nästa\ndag. Detta alternativ tillåter att välja vilken sorts kort som döljs när en av deras\nsyskon besvaras.\n\nNär V3-schemaläggaren används kommer flerdagslöpande inlärningskort också att begravas. Flerdagslöpande\ninlärningskort är kort som har ett nuvarande inlärningssteg på mer än en dag.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Återställ denna inställning till sitt förvalda värde?';

  @override
  String get deckOptionsBuryNew => 'Dölj nya syskon';

  @override
  String get deckOptionsBuryNewDescription =>
      'Dölj relaterade nya kort tills nästa dag';

  @override
  String get deckOptionsBuryReviews => 'Dölj repeterande syskon';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Dölj relaterade repetitioner till nästa dag';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Dölj flerdagslöpande inlärningskort som är syskon';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Huruvida andra inlärningskort tillhörande samma not med intervaller > 1 dag\nbör uppskjutas tills dagen efter.';

  @override
  String get deckOptionsAudioTitle => 'Ljud';

  @override
  String get deckOptionsAudioRevert =>
      'Återställ denna inställning till sitt förvalda värde?';

  @override
  String get deckOptionsDisableAutoplay => 'Spela inte ljud automatiskt';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'När aktiverad kommer Anki inte spela ljud automatiskt.\nDet kan fortfarande spelas manuellt genom att trycka på ljudikonen eller använda åtgärden Spela upp ljud igen.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Hoppa över fråga när svar spelas upp igen';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Huruvida frågans ljud bör inkluderas när Spela upp ljud igen-åtgärden\nanvänds medan svarssidan av kortet åskådas.';

  @override
  String get deckOptionsTimerTitle => 'Timer';

  @override
  String get deckOptionsTimerRevert =>
      'Återställ denna inställning till sitt förvalda värde?';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'Max antal sekunder för svar';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Det maximala antalet sekunder som räknas för en repetition. Om ett svar\növerstiger denna tid (exempelvis för att skärmen lämnades en stund),\nkommer den åtgångna tiden att räknas som den satta gränsen.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki kan schemalägga repetitioner mer effektivt om varje enskild fråga är kortfattad.';

  @override
  String get deckOptionsShowAnswerTimer => 'Visa svarstimer';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Visa ett tidur på repetitionsskärmen som räknar antalet sekunder som\nåtgått för att repetera kortet.';

  @override
  String get deckOptionsStopTimerOnAnswer => 'Pausa timer medan svar skrivs';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Huruvida tiduret bör stannas när svaret avslöjas.\nDetta påverkar ej statistiken.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Lättintervallet bör vara åtminstone lika långt som befordringsintervallet.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'När FSRS är aktiverat avrådes steg större än 1 dag.';

  @override
  String get deckOptionsLapsesTitle => 'bortglömningar';

  @override
  String get deckOptionsRelearningSteps => 'Ominlärningssteg';

  @override
  String get deckOptionsMinimumLapseInterval => 'Minsta intervall';

  @override
  String get deckOptionsLeechThreshold => 'Tröskelvärde för energislukare';

  @override
  String get deckOptionsLeechAction => 'Åtgärd för energislukare';

  @override
  String get deckOptionsLeechSuspendCard => 'Lås kort';

  @override
  String get deckOptionsLeechTagOnly => 'Etikettera endast';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Återställ denna inställning till sitt förvalda värde?';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'När FSRS är aktiverat avrådes steg större än 1 dag.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Det minsta bortglömningsintervallet borde vara åtminstone lika långt som det sista ominlärningssteget.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Insättningsordning';

  @override
  String get deckOptionsNewCardOrderDue => 'Sekventiell (äldsta kort först)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Slumpmässigt';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Med v3-schemaläggaren är det bättre att lämna detta alternativ satt till sekventiell och\nistället ändra på samlingsordningen för nya kort.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Lätta dagar';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Måndag';

  @override
  String get deckOptionsEasyDayTuesday => 'Tisdag';

  @override
  String get deckOptionsEasyDayWednesday => 'Onsdag';

  @override
  String get deckOptionsEasyDayThursday => 'Torsdag';

  @override
  String get deckOptionsEasyDayFriday => 'Fredag';

  @override
  String get deckOptionsEasyDaySaturday => 'Lördag';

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
  String get deckOptionsEasyDaySunday => 'Söndag';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimal';

  @override
  String get deckOptionsEasyDayReduced => 'Minskad';

  @override
  String get deckOptionsEasyDayNormal => 'Normal';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Åtminstone en dag bör vara satt till \'Normal\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Befintliga repetitioner kommer inte omplaneras såvida \'Omplanera kort vid ändring\' inte är aktiverad i FSRS-alternativen.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Förinställning';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Denna kortlek';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimera alla förinställningar';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Optimera alla förinställningar';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Optimera FSRS-parametrar';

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
      other: '$percent% av $reviews repetitioner',
      one: '$percent% av $reviews repetition',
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
    return 'Optimerar förinställning $current av $total ...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews repetitioner',
      one: '$reviews repetition',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Optimera FSRS-parametrar';

  @override
  String get deckOptionsFsrsParameters => 'FSRS-parametrar';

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
      'De tillhandahållna FSRS-parametrarna är ogiltiga. Lämna dem blanka för att använda de förvalda parametrarna.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Kontrollera FSRS anpassningsgrad vid optimering';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Försök igen';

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
      'FSRS-parametrarna förefaller redan vara optimala.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Inga repetitioner kunde hittas. Var god kolla att denna förinställning är tilldelad alla kortlekar som önskas optimeras (inklusive underkortlekar) och försök igen.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'FSRS-kontroll:\nFSRS kan anpassa sig väl till användarens minnesförmåga.';

  @override
  String get deckOptionsFsrsBadFit =>
      'FSRS-kontroll:\nAnvändarens minne är svårförutsägbart. Förslag:\n\n- Lås eller omformulera energislukare\n- Använd svarsknapparna konsekvent. Kom ihåg att \"svår\" innebär att kortet graderas som avklarat, inte misslyckat.\n- Förstå innehåller före memorering.\n\nVid efterlevnad av dessa förslag brukar prestandan förbättras över de kommande månaderna.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Utvärdera';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Avbryt';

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
      'Inga repetitioner kunde hittas. Var god kolla att denna förinställning är tilldelad alla kortlekar som önskas optimeras (inklusive underkortlekar) och försök igen.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Otillräcklig repetitionshistorik för att utföra denna åtgärd.';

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
  String get deckQuestionAction => 'Frågoåtgärd';

  @override
  String get deckAnswerAction => 'Svarsåtgärd';

  @override
  String get deckSecondsToShowQuestion => 'Antal sekunder fråga visas';

  @override
  String get deckSecondsToShowAnswer => 'Antal sekunder svar visas';

  @override
  String get deckWaitForAudio => 'Vänta på ljud';

  @override
  String get deckAutoAdvanceShowAnswer => 'Visa svar';

  @override
  String get deckAutoAdvanceShowReminder => 'Visa påminnelse';

  @override
  String get deckAutoAdvanceBuryCard => 'Dölj kort';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Svara \"igen\"';

  @override
  String get deckAutoAdvanceAnswerGood => 'Svara \"bra\"';

  @override
  String get deckAutoAdvanceAnswerHard => 'Svara \"svårt\"';

  @override
  String get deckOptionsDiscardTitle => 'Kasta ändringar?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Kasta';

  @override
  String get customStudy => 'Anpassade studier';

  @override
  String get exportDeck => 'Exportera kortlek';

  @override
  String get exportDialogTitle => 'Exportera kortlek';

  @override
  String get exportFormat => 'Exportformat';

  @override
  String get exportScope => 'Kortlekar';

  @override
  String get allDecks => 'Alla kortlekar';

  @override
  String get exportCollection => 'Anki-samlingspaket';

  @override
  String get exportApkg => 'Paket för Anki-kortlek';

  @override
  String get exportNotes => 'Noter i oformaterad text';

  @override
  String get exportCards => 'Kort i oformaterad text';

  @override
  String get export => 'Exportera';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Importera';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Importerar fil ...';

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
  String get exportReadyTitle => 'Export redo';

  @override
  String get exportSave => 'Spara';

  @override
  String get exportShare => 'Dela';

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
  String get includeScheduling => 'Inkludera schemaläggningsinformation';

  @override
  String get includeDeckConfigs => 'Inkludera kortlekens förinställningar';

  @override
  String get includeMedia => 'Inkludera media';

  @override
  String get includeLegacy =>
      'Stöd äldre Ankiversioner (långsammare/större filer)';

  @override
  String get includeHtml => 'Inkludera HTML- och mediereferenser';

  @override
  String get includeTags => 'Inkludera etiketter';

  @override
  String get includeDeckName => 'Inkludera kortleksnamn';

  @override
  String get includeNotetypeName => 'Inkludera nottypsnamn';

  @override
  String get includeGuid => 'Inkludera unik identifierare';

  @override
  String get unbury => 'Visa/upplås';

  @override
  String get createShortcut => 'Skapa genväg';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Din startskärm tillåter inte AnkiDroid att lägga till genvägar';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Kunde inte lägga till genväg: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Ändra beskrivning';

  @override
  String get deckDescriptionLabel => 'Beskrivning';

  @override
  String get deckDescriptionMarkdown => 'Formatera som markdown';

  @override
  String get deckDescriptionSaved => 'Beskrivningen har uppdaterats';

  @override
  String get deckDescriptionDiscardTitle => 'Kasta ändringar?';

  @override
  String get deckDescriptionDiscardMessage => 'Kasta ändringar?';

  @override
  String get deckDescriptionDiscard => 'Kasta';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Ta bort kortlek';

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
  String get browserSearchHint => 'Sök';

  @override
  String get browserManageColumns => 'Hantera kolumner';

  @override
  String get browserColumnOptions => 'Hantera kolumner';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Exkludera kolumn';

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
  String get browserHistoryAllCards => 'Alla kort';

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
  String get browserHistoryClear => 'Rensa historik';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Hela samlingen';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Kortlekar';

  @override
  String get browserFilterNoteTypes => 'Nottyper';

  @override
  String get browserFilterTags => 'Etiketter';

  @override
  String get browserFilterFlags => 'Flaggor';

  @override
  String get browserFilterCardStates => 'Kortstatus';

  @override
  String get browserFilterFlagNone => 'Ingen märkning';

  @override
  String get browserFilterFlagRed => 'Röd';

  @override
  String get browserFilterFlagOrange => 'Orange';

  @override
  String get browserFilterFlagGreen => 'Grön';

  @override
  String get browserFilterFlagBlue => 'Blå';

  @override
  String get browserFilterFlagPink => 'Rosa';

  @override
  String get browserFilterFlagTurquoise => 'Turkos';

  @override
  String get browserFilterFlagPurple => 'Lila';

  @override
  String get browserFilterCardStateNew => 'Ny';

  @override
  String get browserFilterCardStateLearning => 'Inlärning';

  @override
  String get browserFilterCardStateReview => 'Repetera';

  @override
  String get browserFilterCardStateBuried => 'Dolda';

  @override
  String get browserFilterCardStateSuspended => 'Låst';

  @override
  String get browserSaveSearch => 'Spara sökning';

  @override
  String get browserSavedSearches => 'Mina sökningar';

  @override
  String get browserSavedSearchName => 'Namn på aktuell sökning';

  @override
  String get browserSavedSearchDuplicate => 'Namnet finns';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Fråga';

  @override
  String get browserColumnAnswer => 'Svar';

  @override
  String get browserColumnSortField => 'Sorteringsfält';

  @override
  String get browserColumnDeck => 'Kortlek';

  @override
  String get browserColumnTags => 'Etiketter';

  @override
  String get browserColumnCards => 'Kort';

  @override
  String get browserColumnCardType => 'Korttyp';

  @override
  String get browserColumnNoteType => 'Nottyp';

  @override
  String get browserColumnDue => 'Kö';

  @override
  String get browserColumnEase => 'Lätthet';

  @override
  String get browserColumnAverageEase => 'Genomsnittlig lätthet';

  @override
  String get browserColumnCardModified => 'Ändrade';

  @override
  String get browserColumnCreated => 'Skapad';

  @override
  String get browserColumnNoteModified => 'Redigerade';

  @override
  String get browserColumnInterval => 'Intervall';

  @override
  String get browserColumnAverageInterval => 'Genomsnittligt intervall';

  @override
  String get browserColumnLapses => 'Bortglömningar';

  @override
  String get browserColumnReviews => 'Recensioner';

  @override
  String get browserColumnFsrsDifficulty => 'Svårighetsgrad';

  @override
  String get browserColumnFsrsRetrievability => 'Återkallbarhet';

  @override
  String get browserColumnFsrsStability => 'Stabilitet';

  @override
  String get browserColumnOriginalPosition => 'Position';

  @override
  String get browserDueFiltered => '(filtrerad)';

  @override
  String get browserNew => 'Ny';

  @override
  String browserDueNew(int count) {
    return 'Ny nr $count';
  }

  @override
  String get browserLearning => '(inlärning)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount sekund';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count sekunder',
      one: '$count sekund',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount minut';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count minuter',
      one: '$count minut',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount timme';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count timmar',
      one: '$count timme',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount dag';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count dagar',
      one: '$count dag',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount månad';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count månader',
      one: '$count månad',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount år';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count år',
      one: '$count år',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Växla kort/noter';

  @override
  String get browserModeCards => 'Kort';

  @override
  String get browserModeNotes => 'Noter';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Plugga nu';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Frågotid förfluten';

  @override
  String get reviewerAnswerReminder => 'Svarstid förfluten';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Visa svar';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Spela in';

  @override
  String get reviewerStopVoiceRecording => 'Stoppa';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Spela upp';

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
  String get reviewerAgain => 'Igen';

  @override
  String get reviewerHard => 'Svår';

  @override
  String get reviewerGood => 'Bra';

  @override
  String get reviewerEasy => 'Lätt';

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
  String get reviewerTimeboxTitle => 'Tidsruta har uppnåtts';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps kort studerade på $duration',
      one: 'Studera $reps kort i $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minuter',
      one: '$minutes minut',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Fortsätt';

  @override
  String get reviewerTimeboxFinish => 'Slutför';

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
  String get browserPreviewMark => 'Växla markerade';

  @override
  String get browserPreviewFlag => 'Märk';

  @override
  String get browserPreviewEdit => 'Redigera not';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Ingen märkning';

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
  String get browserPreviewPrevious => 'Tillbaka';

  @override
  String get browserPreviewNext => 'Nästa';

  @override
  String get browserPreviewShowAnswer => 'Visa svar';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current av $total';
  }

  @override
  String get browserPreview => 'Förhandsgranska';

  @override
  String get browserEdit => 'Redigera';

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
    return '$action ångrad';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Ångra $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Gör om $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action ångrad';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Gör om $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Ångra';

  @override
  String get browserRedoBulkAction => 'Gör om';

  @override
  String get browserSuspend => 'Lås';

  @override
  String get browserBury => 'Dölj';

  @override
  String get browserDelete => 'Radera';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Välj visningsordning';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Aktiv';

  @override
  String get browserSortOtherSection => 'Tillgänglig';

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
  String get noteEditorTitle => 'Redigera not';

  @override
  String get noteEditorAddTitle => 'Lägg till not';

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
  String get noteEditorSaving => 'Sparar not';

  @override
  String get noteEditorSaved => 'Anteckning sparad!';

  @override
  String get noteEditorManageTypes => 'Hantera nottyper';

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
  String get noteEditorTags => 'Etiketter';

  @override
  String get noteEditorEditTags => 'Redigera taggar';

  @override
  String get noteEditorAddTag => 'Lägg till etikett';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Taggen finns redan';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filtrera etiketter';

  @override
  String get noteEditorDeck => 'Kortlek';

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
  String get noteEditorNoteType => 'Nottyp';

  @override
  String get noteEditorChooseDeck => 'Välj kortlek';

  @override
  String get noteEditorFilterDecks => 'Sök kortlekar';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Det första fältet är tomt.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Misslyckades att lägga till. Antingen finns inga skymningar, eller så är det första fältet tomt.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Textluckor fungerar bara för nottypen Lucktext';

  @override
  String get noteEditorFieldNotCloze =>
      'Textluckor kan endast användas på fält som använder \"cloze:\"-filtret. Detta är typiskt sett det första fältet.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Klar';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Raderar kortlek…';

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
  String get undoDeckDeletion => 'Ångra';

  @override
  String get redoDeckDeletion => 'Gör om';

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
  String get undoDeckUnbury => 'Ångra';

  @override
  String get redoDeckUnbury => 'Gör om';

  @override
  String get customStudyCardStateOrTag =>
      'Studera efter korttillstånd eller etikett';

  @override
  String get customStudyNewCardsOnly => 'Endast nya kort';

  @override
  String get customStudyDueCardsOnly => 'Endast kort som ska repeteras';

  @override
  String get customStudyReviewCardsRandom =>
      'Alla repetitionskort i slumpmässig ordning';

  @override
  String get customStudyAllCardsRandom =>
      'Alla kort i slumpmässig ordning (omplanera ej)';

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
  String get reviewAhead => 'Repetera i förväg';

  @override
  String get reviewAheadDays => 'Repetera i förväg för';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Repetera glömda kort';

  @override
  String get forgottenCardsDays => 'Repetera glömda kort från de senaste';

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
  String get previewNewCards => 'Förhandsgranska nya kort';

  @override
  String get previewNewCardsDays =>
      'Förhandsgranska nya kort tillagda de senaste';

  @override
  String get increaseTodaysNewLimit => 'Öka gränsen för nya kort för idag';

  @override
  String get increaseTodaysReviewLimit =>
      'Öka gränsen för antalet repetitioner för idag';

  @override
  String availableNewCards(String countString) {
    return 'Tillgängliga nya kort: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Tillgängliga repetitionskort: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count i underkortlekar)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards => 'Inga kort matchade de kriterier du uppgav.';

  @override
  String get day => 'dag';

  @override
  String get days => 'dagar';

  @override
  String get fsrsSimulatorTitle => 'FSRS-simulator (experimentell)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS simulator för önskad återkallningskvot (experimentell)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Dagar att simulera';

  @override
  String get fsrsSimulatorExtraCards => 'Ytterligare nya kort att simulera';

  @override
  String get fsrsSimulatorDesiredRetention => 'Önskad återkallningskvot';

  @override
  String get fsrsSimulatorAdvanced => 'Avancerade inställningar';

  @override
  String get fsrsSimulatorMaxInterval => 'Största intervall';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Nya kort ignorerar daglig begränsning';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Lås energislukare';

  @override
  String get fsrsSimulatorLeechThreshold => 'Tröskelvärde för energislukare';

  @override
  String get fsrsSimulatorSmooth => 'Glatt kurva';

  @override
  String get fsrsSimulatorEasyDays => 'Lätta dagar';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simulera';

  @override
  String get fsrsSimulatorClearLast => 'Rensa senaste simulering';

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
  String get fsrsSimulatorTime => 'Repetitionstid/dag';

  @override
  String get fsrsSimulatorMemorized => 'Memorerade';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Äkta återkallningskvot';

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
      'Sorteringsordning för repetitionskort';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Beräkna minsta rekommenderad återkallningskvot';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Beräkna minsta rekommenderad återkallningskvot';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteration: $count ...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Minsta rekommenderad återkallningskvot: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Den önskade återkallningskvoten är under det optimala värdet. Att öka den rekommenderas.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Misslyckades att bestämma en minsta rekommenderad återkallningskvot.';

  @override
  String get fsrsReviewOrderDay => 'Förfallodatum, sedan slumpad';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Förfallodatum, sedan kortlek';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Kortlek, sedan förfallodatum';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Ökande intervall';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Minskande intervall';

  @override
  String get fsrsReviewOrderEaseAscending => 'Ökande lätthet';

  @override
  String get fsrsReviewOrderEaseDescending => 'Minskande lätthet';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => 'Ökande återkallbarhet';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Minskande återkallbarhet';

  @override
  String get fsrsReviewOrderRandom => 'Slumpmässigt';

  @override
  String get deckOptionsDisplayOrderTitle => 'Visningsordning';

  @override
  String get deckOptionsNewGatherPriority => 'Samlingsordning för nya kort';

  @override
  String get deckOptionsGatherDeck => 'Kortlek';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Kortlek sedan slumpmässiga noter';

  @override
  String get deckOptionsGatherLowestPosition => 'Ökande position';

  @override
  String get deckOptionsGatherHighestPosition => 'Minskande position';

  @override
  String get deckOptionsGatherRandomNotes => 'Slumpmässiga noter';

  @override
  String get deckOptionsGatherRandomCards => 'Slumpmässiga kort';

  @override
  String get deckOptionsNewCardSortOrder => 'Sorteringsordning för nya kort';

  @override
  String get deckOptionsSortTemplateThenGather => 'Korttyp';

  @override
  String get deckOptionsSortGather => 'Ordning samlad';

  @override
  String get deckOptionsSortTemplateThenRandom => 'Korttyp, sedan slumpmässigt';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Slumpad not, sedan korttyp';

  @override
  String get deckOptionsSortRandom => 'Slumpmässigt';

  @override
  String get deckOptionsNewReviewMix => 'Ordning för nya kort/repetitionskort';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Ordning för flerdagslöpande inlärningskort/repetitionskort';

  @override
  String get deckOptionsMixWithReviews => 'Sammanväv med repetitionskort';

  @override
  String get deckOptionsMixAfterReviews => 'Visa efter repetitioner';

  @override
  String get deckOptionsMixBeforeReviews => 'Visa innan repetitioner';

  @override
  String get deckOptionsReviewOrder => 'Sorteringsordning för repetitionskort';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Förfallodatum, sedan slumpad';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Förfallodatum, sedan kortlek';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Kortlek, sedan förfallodatum';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Ökande intervall';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Minskande intervall';

  @override
  String get deckOptionsReviewEaseAscending => 'Ökande lätthet';

  @override
  String get deckOptionsReviewEaseDescending => 'Minskande lätthet';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Ökande svårighet';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => 'Minskande svårighet';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Ökande återkallbarhet';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Minskande återkallbarhet';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Relativ försening';

  @override
  String get deckOptionsReviewRandom => 'Slumpmässigt';

  @override
  String get deckOptionsReviewAdded => 'Ordnade efter tilläggsdatum';

  @override
  String get deckOptionsReviewReverseAdded => 'Senast tillagda först';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Avancerat';

  @override
  String get deckOptionsAdvancedRevert =>
      'Återställ denna inställning till sitt förvalda värde?';

  @override
  String get deckOptionsCustomScheduling => 'Anpassad schemaläggning';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Påverkar hela samlingen. Använd på egen risk!';

  @override
  String get deckOptionsMaximumInterval => 'Största intervall';

  @override
  String get deckOptionsHistoricalRetention => 'Historisk återkallningskvot';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'När en del av repetitionshistoriken saknas måste FSRS fylla i luckorna. Som förval kommer\nFSRS anta att, när de gamla repetitionerna utfördes, återkallades 90 % av korten. Om den gamla\nåterkallningskvoten var avsevärt högre eller lägre än 90 % låter denna inställning FSRS bättre\nuppskatta de saknade repetitionerna.\n\nRepetitionshistoriken kan vara ofullständig av två anledningar:\n1. Eftersom alternativet \'ignorera tidigare repeterade kort\' är aktiverat.\n2. Eftersom repetitionsloggar tidigare har raderats för att frigöra lagringsutrymme, eller eftersom material importerats\nfrån ett annat SRS-program.\n\nDet senare är tämligen ovanligt, så om inte det tidigare alternativet inte är aktiverat behöver detta alternativ troligen\ninte justeras.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Det maximala antalet dagar ett repetitionskort kan vänta. När repetitioner\nhar uppnått gränsen kommer `Svår`, `Bra` och `Lätt` alla ge samma frist.\nJu kortare detta är satt till, desto större kommer arbetsbelastningen att vara.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Ett största intervall på mindre än 6 månader rekommenderas ej.';

  @override
  String get deckOptionsStartingEase => 'Ursprunglig lätthet';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Lätthetsfaktorn nya kort börjar med. Som förval kommer `Bra`-knappen på ett\nnyligen inlärt kort att uppskjuta nästa repetition med 2,5x den tidigare fristen.';

  @override
  String get deckOptionsEasyBonus => 'Enkel bonus';

  @override
  String get deckOptionsEasyBonusDescription =>
      'En ytterligare faktor som multipliceras med ett repetitionskorts intervall när det\ngraderas som `Lätt`.';

  @override
  String get deckOptionsIntervalModifier => 'Intervallfaktor';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Denna faktor tillämpas för alla repetitioner, och mindre justeringar kan användas för\natt göra Anki mer konservativ eller aggressiv i sin schemaläggning. Var god\nse manualen före ändring av denna inställning.';

  @override
  String get deckOptionsHardInterval => 'Hårt intervall';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Faktorn som multipliceras med ett repetitionsintervall efter att `Svår` svaras.';

  @override
  String get deckOptionsNewInterval => 'Nytt intervall';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Faktorn som multipliceras med ett repetitionsintervall efter att `Igen` svaras.';

  @override
  String get noteEditorSave => 'Spara';

  @override
  String get noteEditorCancel => 'Avbryt';

  @override
  String get noteEditorAdd => 'Lägg till';

  @override
  String get noteEditorDone => 'Bekräfta';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Kort';

  @override
  String get cardInfoCardId => 'Kort-ID';

  @override
  String get cardInfoNoteId => 'Not-ID';

  @override
  String get cardInfoDeck => 'Kortlek';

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
  String get cardInfoReviews => 'Recensioner';

  @override
  String get cardInfoLapses => 'Bortglömningar';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Etiketter';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Tillagd';

  @override
  String get cardInfoFirstReview => 'Först repeterad';

  @override
  String get cardInfoLatestReview => 'Senast repeterad';

  @override
  String get cardInfoDueDate => 'Förfaller';

  @override
  String get cardInfoStatsInterval => 'Intervall';

  @override
  String get cardInfoEase => 'Lätthet';

  @override
  String get cardInfoStatsReviews => 'Repetitioner';

  @override
  String get cardInfoStatsLapses => 'Bortglömningar';

  @override
  String get cardInfoAverageTime => 'Genomsnittlig svarstid';

  @override
  String get cardInfoTotalTime => 'Sammanlagd tid';

  @override
  String get cardInfoStatsType => 'Korttyp';

  @override
  String get cardInfoNotetype => 'Nottyp';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Betyg';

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
  String get mediaCheck => 'Kontrollera media';

  @override
  String get mediaCheckLoading => 'Kontrollerar media…';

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
  String get mediaCheckDeleteUnused => 'Ta bort oanvända filer';

  @override
  String get mediaCheckConfirmTrash => 'Ta bort oanvända media?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Återställ raderade filer';

  @override
  String get mediaCheckEmptyTrash => 'Töm papperskorgen';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Etikettera saknad';

  @override
  String get mediaCheckMissingTag => 'media-saknas';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Kontrollera media';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Idag';

  @override
  String get statisticsYesterday => 'Igår';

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
  String get statisticsEaseGraph => 'Svarsknappar';

  @override
  String get statisticsDifficultyGraph => 'Svårighetsgrad';

  @override
  String get statisticsRetrievabilityGraph => 'Återkallbarhet';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Stabilitet';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Spann';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Daglig belastning';

  @override
  String get statisticsGraphBacklog => 'Eftersläpande kort';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Igår';

  @override
  String get statisticsPeriodWeek => 'Senaste veckan';

  @override
  String get statisticsPeriodMonth => 'Senaste månaden';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Senaste året';

  @override
  String get statisticsPeriodAllTime => 'Kortlekens livstid';

  @override
  String get statisticsTypeLearning => 'Inlärning';

  @override
  String get statisticsTypeRelearning => 'Lär om';

  @override
  String get statisticsTypeYoung => 'Unga';

  @override
  String get statisticsTypeMature => 'Mogna';

  @override
  String get statisticsTypeFiltered => 'Filtrerad';

  @override
  String get statisticsHoursTotal => 'Totalt';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Klarade';

  @override
  String get statisticsRetentionFailed => 'Misslyckade';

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
  String get statisticsSavePdf => 'Spara PDF';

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
  String get statisticsPrintAverage => 'Genomsnitt';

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
  String get statisticsPrintNo => 'Nej';

  @override
  String get emptyCardsTitle => 'Tomma kort';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Inga tomma kort.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Radera tomma kort';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Raderar ...';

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
