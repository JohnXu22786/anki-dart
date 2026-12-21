// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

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
  String get reviewerBack => 'Back';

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
  String get collectionOpenFailed => 'Collection could not be opened';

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
  String get collectionDefaultDeck => 'Padrão';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Básico (e ficha invertida)';

  @override
  String get collectionBasicOptionalReversed =>
      'Básico (ficha invertida opcional)';

  @override
  String get collectionCloze => 'Omissão de Palavras';

  @override
  String get collectionFront => 'Frente';

  @override
  String get collectionBack => 'Back';

  @override
  String get collectionAddReverse => 'Adicionar invertido';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Back Extra';

  @override
  String get collectionComments => 'Comments';

  @override
  String get collectionCardOne => 'Ficha 1';

  @override
  String get collectionCardTwo => 'Ficha 2';

  @override
  String get collectionImageOcclusion => 'Image Occlusion';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Image';

  @override
  String get collectionHeader => 'Cabeçalho';

  @override
  String get collectionToggleMasks => 'Activar/Desactivar \"Máscaras\"';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Preferências';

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
  String get preferencesGeneral => 'General';

  @override
  String get preferencesTheme => 'Theme';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Light';

  @override
  String get preferencesThemeDark => 'Dark';

  @override
  String get preferencesLanguage => 'Language';

  @override
  String get preferencesLanguageSystem => 'System language';

  @override
  String get preferencesAccessibility => 'Accessibility';

  @override
  String get preferencesBrowser => 'Card Browser';

  @override
  String get preferencesBrowserFontSize => 'Browser font size';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Display media filenames in Browser fields';

  @override
  String get preferencesControls => 'Controls';

  @override
  String get preferencesGestures => 'Enable gestures';

  @override
  String get preferencesGesturesSummary =>
      'Use configured touch gestures to operate the Reviewer.';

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
  String get preferencesAnswerButtonPosition => 'Answer button position';

  @override
  String get preferencesPositionTop => 'Top';

  @override
  String get preferencesPositionBottom => 'Bottom';

  @override
  String get preferencesPositionHidden => 'Hidden';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'Nine-point touch gestures';

  @override
  String get preferencesCornerGesturesSummary =>
      'Enable tap gestures in the corners and center of the card.';

  @override
  String get preferencesSwipeSensitivity => 'Swipe sensitivity';

  @override
  String get preferencesDoubleTapTimeout => 'Double tap time interval';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'utilizadores';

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
  String get add => 'Adicionar';

  @override
  String get deckPickerAdd => 'Adicionar';

  @override
  String get save => 'Save';

  @override
  String get cardTemplateEditorTitle => 'Card types';

  @override
  String get cardTemplate => 'modelo';

  @override
  String get cardTemplateFrontTab => 'Question';

  @override
  String get cardTemplateBackTab => 'Answer';

  @override
  String get cardTemplateStylingTab => 'Estilo';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Insert field';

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
  String get cardTemplateQuestion => 'Modelo da Frente';

  @override
  String get cardTemplateAnswer => 'Modelo do Verso';

  @override
  String get cardTemplateCss => 'Estilo';

  @override
  String get cardTemplateSaved => 'Alterações guardadas.';

  @override
  String get cardTemplateDiscardTitle => 'Descartar alterações?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Descartar';

  @override
  String get editCardTemplates => 'Edit cards';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Cancel';

  @override
  String get deckPickerCancel => 'Cancelar';

  @override
  String get rename => 'Rename';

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
  String get close => 'Close';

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
  String get deckPickerTitle => 'Baralhos';

  @override
  String get deckPickerSyncAccount => 'Sync account';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Baralhos';

  @override
  String get searchDecks => 'Search decks';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Fechar';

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
  String get checkDatabase => 'Verificar Base de Dados';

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
  String get databaseCheckProgressTitle => 'Verificar Base de Dados';

  @override
  String get databaseCheckStageIntegrity => 'A verificar colecção...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'A verificar fichas...';

  @override
  String get databaseCheckStageNotes => 'A verificar notas...';

  @override
  String get databaseCheckStageHistory => 'A verificar histórico...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'Banco de dados reconstruído e otimizado.';

  @override
  String get databaseCheckCorrupt =>
      'A coleção está corrompida. Por favor, veja o manual.';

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
      other: '$count fichas com propriedades inválidas foram reparadas.',
      one: '$count ficha com propriedades inválidas foi reparada.',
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
      other: '$count fichas com a nota em falta eliminadas.',
      one: '$count ficha com a nota em falta eliminada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrigidos $count baralhos em falta.',
      one: 'Corrigido $count baralho em falta.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrigidas $count notas com o número de campos errado.',
      one: 'Corrigida $count nota com o número de campos errado.',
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
      other: 'Apagadas $count fichas com modelo duplicado.',
      one: 'Apagada $count ficha com modelo duplicado.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichas com o modelo em falta eliminadas.',
      one: '$count ficha com o modelo em falta eliminada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Corrigidas $count entradas de revisão com propriedades inválidas.',
      one: 'Corrigida $count entrada de revisão com propriedades inválidas.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrigidas $count notas com caracteres utf8 inválidos.',
      one: 'Corrigida $count nota com caracteres utf8 inválidos.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrigidos $count objectos com datas futuras.',
      one: 'Corrigido $count objecto com datas futuras.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statistics';

  @override
  String get statisticsDecks => 'Baralhos';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Please use the Check Database action, then try again.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Study';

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
  String get newCards => 'New';

  @override
  String get learningCards => 'Aprendizagem';

  @override
  String get reviewCards => 'Due';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Add shared deck';

  @override
  String get createDeck => 'Criar Baralho';

  @override
  String get createFilteredDeck => 'Create filtered deck';

  @override
  String get create => 'Create';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Novo nome:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Mais antiga data do primeiro estudo';

  @override
  String get filteredDeckOrderRandom => 'Aleatório';

  @override
  String get filteredDeckOrderIntervalsAscending =>
      'Mais próximos a estudar/rever';

  @override
  String get filteredDeckOrderIntervalsDescending =>
      'Mais distantes a estudar/revisar';

  @override
  String get filteredDeckOrderLapses => 'Mais respostas erradas';

  @override
  String get filteredDeckOrderAdded => 'Criados há mais tempo';

  @override
  String get filteredDeckOrderDue => 'Due';

  @override
  String get filteredDeckOrderReverseAdded => 'Criados há menos tempo';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Facilidade em relembrar ascendente';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Facilidade em relembrar descendente';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Atrasos relativos';

  @override
  String get filter => 'Filtro';

  @override
  String get search => 'Procurar';

  @override
  String get limitTo => 'Limitar a';

  @override
  String get cardsSelectedBy => 'fichas seleccionadas por';

  @override
  String get orderAdded => 'Criados há mais tempo';

  @override
  String get orderDue => 'Revisões mais próximas';

  @override
  String get orderRandom => 'Aleatório';

  @override
  String get enableSecondFilter => 'Activar segundo filtro';

  @override
  String get secondSearch => 'Filtro 2';

  @override
  String get secondLimit => 'Limitar a';

  @override
  String get options => 'Options';

  @override
  String get rescheduleCards =>
      'Re-agendar fichas com base nas minhas respostas neste baralho';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Criar/Actualizar o baralho, mesmo que este esteja vazio';

  @override
  String get build => 'Criar';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Adicionar Nota';

  @override
  String get browseCards => 'Browse cards';

  @override
  String get rebuildFilteredDeck => 'Recriar';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Renomear Baralho';

  @override
  String get createSubdeck => 'Criar sub-baralho';

  @override
  String get deckOptions => 'Opções de Baralho';

  @override
  String get deckOptionsNewLimit => 'Novas fichas/dia';

  @override
  String get deckOptionsReviewLimit => 'Revisões máximas/dia';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Novas fichas/dia';

  @override
  String get deckOptionsReviewDeckLimit => 'Revisões máximas/dia';

  @override
  String get deckOptionsNewTodayLimit => 'Novas fichas/dia';

  @override
  String get deckOptionsReviewTodayLimit => 'Revisões máximas/dia';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Fichas novas ignoram o limite de revisões';

  @override
  String get deckOptionsApplyAllParentLimits => 'Limites herdados do topo';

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
      'Rescheduling adds a review entry to each affected card and may make many cards due. Use sparingly.';

  @override
  String get deckOptionsLearningStepsTitle => 'Etapas de Aprendizagem';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Um ou mais intervalos, separados por espaços. O primeiro intervalo será utilizado quando pressiona o botão `Novamente` numa ficha nova, e, por defeito, é 1 minuto.\nO botão `Bom` passa a ficha à próxima etapa, que é, por defeito, passados 10 minutos.\nDepois de completas todas as etapas, a ficha passa a ser uma ficha a rever, e aparecerá num dia diferente. A unidade dos intervalos é, normalmente, minutos (e.g. `1min`) ou dias (e.g. `2d`), mas horas (e.g. `1h`) e segundos (e.g. `30s`) também são suportados.';

  @override
  String get deckOptionsLearningStepsRevert => 'Restore default learning steps';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'The graduating interval should be longer than the final learning step.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Repetir \'Bom\' em';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Intervalo fácil';

  @override
  String get deckOptionsGraduatingIntervalRevert => 'Restore default interval';

  @override
  String get deckOptionsBurySiblingsTitle => 'Adiamentos';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'When you study a card, related cards of these types can be hidden until the next day.';

  @override
  String get deckOptionsBurySiblingsRevert => 'Restore default bury settings';

  @override
  String get deckOptionsBuryNew => 'Adiar fichas novas relacionadas';

  @override
  String get deckOptionsBuryNewDescription =>
      'Ocultar fichas relacionadas até ao dia seguinte';

  @override
  String get deckOptionsBuryReviews => 'Adiar fichas a rever relacionadas';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Ocultar revisões relacionadas até o próximo dia';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Adiar fichas relacionadas em aprendizagem';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Se as fichas em fase de aprendizagem associadas à mesma nota, com intervalos\nsuperiores a 1 dia, devem ser adiadas para o próximo dia.';

  @override
  String get deckOptionsAudioTitle => 'Áudio';

  @override
  String get deckOptionsAudioRevert => 'Restore default audio settings';

  @override
  String get deckOptionsDisableAutoplay =>
      'Não reproduzir áudio automacticamente';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Quando activado, o Anki não reproduzirá o áudio automacticamente.\nEste pode ser reproduzido ao tocar no ícone do áudio, ou utilizando o botão Reprod..';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Passar a pergunta à frente aquando da repetição da resposta';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Se o áudio da pergunta deve ou não ser reproduzido aquando da da utilização do botão Reprod. enquanto vê o lado da resposta.';

  @override
  String get deckOptionsTimerTitle => 'Temporizadores';

  @override
  String get deckOptionsTimerRevert => 'Restore default timer settings';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Número máximo de segundos para responder';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'O número máximo de segundos contabilizados por revisão. Se uma resposta\nexceder este tempo (porque, por exemplo se afastou do ecrã por alguma razão),\no tempo considerado será o do limite.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki can schedule your reviews more efficiently when you keep each question short.';

  @override
  String get deckOptionsShowAnswerTimer => 'Mostrar cronómetro de resposta';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Mostrar um temporizador para cada revisão, na página de estudo.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Parar temporizador aquando da resposta';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Se o temporizador deve parar quando a resposta é revelada.\nIsto não afecta as estatísticas.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'The Good interval should not exceed the Easy interval.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'With FSRS enabled, learning steps of one day or longer are not recommended.';

  @override
  String get deckOptionsLapsesTitle => 'respostas erradas';

  @override
  String get deckOptionsRelearningSteps => 'Etapas de reaprendizagem';

  @override
  String get deckOptionsMinimumLapseInterval => 'Intervalo mínimo';

  @override
  String get deckOptionsLeechThreshold => 'Limite de sanguessuga';

  @override
  String get deckOptionsLeechAction => 'Ação de sanguessuga';

  @override
  String get deckOptionsLeechSuspendCard => 'Suspender ficha';

  @override
  String get deckOptionsLeechTagOnly => 'Somente Etiquetas';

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
      'O intervalo mínimo deve ser pelo menos tão longo quanto a sua última etapa de reaprendizagem.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Ordem de inserção';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Sequencial (as mais antigas primeiro)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Aleatória';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Com a versão 3 do agendador, é melhor deixar isto em sequencial, e ajustar antes a ordem de recolha para as novas fichas.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Dias Fáceis';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Seg';

  @override
  String get deckOptionsEasyDayTuesday => 'Ter';

  @override
  String get deckOptionsEasyDayWednesday => 'Qua';

  @override
  String get deckOptionsEasyDayThursday => 'Qui';

  @override
  String get deckOptionsEasyDayFriday => 'Sex';

  @override
  String get deckOptionsEasyDaySaturday => 'Sáb';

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
  String get deckOptionsEasyDaySunday => 'Dom';

  @override
  String get deckOptionsEasyDayMinimum => 'Mínimo';

  @override
  String get deckOptionsEasyDayReduced => 'Reduzido';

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
  String get deckOptionsFsrsPresetTab => 'Predefinição';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Este baralho';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimizar todos os modelos';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => 'Optimizar todos os modelos';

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
      other: '$reviews revisões',
      one: '$reviews revisão',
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
  String get deckOptionsFsrsHealthCheckRetry => 'Retry';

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
  String get deckOptionsFsrsLegacyEvaluate => 'Evaluate legacy FSRS parameters';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Cancelar';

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
  String get deckQuestionAction => 'Acção da pergunta';

  @override
  String get deckAnswerAction => 'Acção da resposta';

  @override
  String get deckSecondsToShowQuestion =>
      'Número de segundos para mostrar a pergunta';

  @override
  String get deckSecondsToShowAnswer =>
      'O número de segundos para mostrar a resposta';

  @override
  String get deckWaitForAudio => 'Wait for audio';

  @override
  String get deckAutoAdvanceShowAnswer => 'Show answer';

  @override
  String get deckAutoAdvanceShowReminder => 'Mostrar Lembrete';

  @override
  String get deckAutoAdvanceBuryCard => 'Ocultar ficha';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Answer Again';

  @override
  String get deckAutoAdvanceAnswerGood => 'Answer Good';

  @override
  String get deckAutoAdvanceAnswerHard => 'Answer Hard';

  @override
  String get deckOptionsDiscardTitle => 'Descartar alterações?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Discard';

  @override
  String get customStudy => 'Estudo Personalizado';

  @override
  String get exportDeck => 'Export deck';

  @override
  String get exportDialogTitle => 'Export deck';

  @override
  String get exportFormat => 'Formato a exportar';

  @override
  String get exportScope => 'Baralhos';

  @override
  String get allDecks => 'Todos os Baralhos';

  @override
  String get exportCollection => 'Pacote de coleção de Anki';

  @override
  String get exportApkg => 'Pacote Anki Baralho';

  @override
  String get exportNotes => 'Notas em Texto Puro';

  @override
  String get exportCards => 'Fichas em texto simples';

  @override
  String get export => 'Exportar';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Importar';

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
  String get exportReadyTitle => 'Export ready';

  @override
  String get exportSave => 'Save';

  @override
  String get exportShare => 'Share';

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
  String get includeScheduling => 'Incluir informações de agendamento';

  @override
  String get includeDeckConfigs => 'Incluir os modelos dos baralhos';

  @override
  String get includeMedia => 'Incluir média';

  @override
  String get includeLegacy => 'Support older Anki versions';

  @override
  String get includeHtml => 'Include HTML and media references';

  @override
  String get includeTags => 'Incluir etiquetas';

  @override
  String get includeDeckName => 'Incluir o nome do baralho';

  @override
  String get includeNotetypeName => 'Include note type';

  @override
  String get includeGuid => 'Include GUID';

  @override
  String get unbury => 'Cancelar Adiamento/Suspensão';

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
  String get editDeckDescription => 'Edit deck description';

  @override
  String get deckDescriptionLabel => 'Description';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Deck description saved';

  @override
  String get deckDescriptionDiscardTitle => 'Descartar alterações?';

  @override
  String get deckDescriptionDiscardMessage => 'Descartar alterações?';

  @override
  String get deckDescriptionDiscard => 'Discard';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Eliminar baralho';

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
  String get browserSearchHint => 'Search cards';

  @override
  String get browserManageColumns => 'Manage columns';

  @override
  String get browserColumnOptions => 'Column options';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Remove column';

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
  String get browserHistoryAllCards => 'All cards';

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
  String get browserHistoryClear => 'Clear history';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Coleção inteira';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Baralhos';

  @override
  String get browserFilterNoteTypes => 'Tipos de Nota';

  @override
  String get browserFilterTags => 'Tags';

  @override
  String get browserFilterFlags => 'Flags';

  @override
  String get browserFilterCardStates => 'Estado da Ficha';

  @override
  String get browserFilterFlagNone => 'Sem Bandeira';

  @override
  String get browserFilterFlagRed => 'Vermelha';

  @override
  String get browserFilterFlagOrange => 'Laranja';

  @override
  String get browserFilterFlagGreen => 'Verde';

  @override
  String get browserFilterFlagBlue => 'Azul';

  @override
  String get browserFilterFlagPink => 'Rosa';

  @override
  String get browserFilterFlagTurquoise => 'Turquesa';

  @override
  String get browserFilterFlagPurple => 'Roxa';

  @override
  String get browserFilterCardStateNew => 'New';

  @override
  String get browserFilterCardStateLearning => 'Aprendizagem';

  @override
  String get browserFilterCardStateReview => 'Revisão';

  @override
  String get browserFilterCardStateBuried => 'Ocultas';

  @override
  String get browserFilterCardStateSuspended => 'Suspenso';

  @override
  String get browserSaveSearch => 'Save search';

  @override
  String get browserSavedSearches => 'Saved searches';

  @override
  String get browserSavedSearchName => 'Search name';

  @override
  String get browserSavedSearchDuplicate =>
      'A saved search already has that name';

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
  String get browserColumnSortField => 'Classificar Campo';

  @override
  String get browserColumnDeck => 'Baralho';

  @override
  String get browserColumnTags => 'Tags';

  @override
  String get browserColumnCards => 'Cards';

  @override
  String get browserColumnCardType => 'Tipo de ficha';

  @override
  String get browserColumnNoteType => 'Tipo de Nota';

  @override
  String get browserColumnDue => 'Due';

  @override
  String get browserColumnEase => 'Dificuldade';

  @override
  String get browserColumnAverageEase => 'Dificuldade média';

  @override
  String get browserColumnCardModified => 'Alterado';

  @override
  String get browserColumnCreated => 'Criado';

  @override
  String get browserColumnNoteModified => 'Editado';

  @override
  String get browserColumnInterval => 'Intervalo';

  @override
  String get browserColumnAverageInterval => 'Intervalo médio';

  @override
  String get browserColumnLapses => 'Erros';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'Dificuldade';

  @override
  String get browserColumnFsrsRetrievability => 'Facilidade em Relembrar';

  @override
  String get browserColumnFsrsStability => 'Estabilidade';

  @override
  String get browserColumnOriginalPosition => 'Posição';

  @override
  String get browserDueFiltered => '(filtrado)';

  @override
  String get browserNew => 'New';

  @override
  String browserDueNew(int count) {
    return 'Nova n° $count';
  }

  @override
  String get browserLearning => '(estudando)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount segundo';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count segundos',
      one: '$count segundo',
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
      other: '$count minutos',
      one: '$count minuto',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount hora';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count horas',
      one: '$count hora',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount dia';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count dias',
      one: '$count dia',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mês';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count meses',
      one: '$count mês',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount ano';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count anos',
      one: '$count ano',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Alternar entre Fichas e Notas';

  @override
  String get browserModeCards => 'Cards';

  @override
  String get browserModeNotes => 'Notes';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Study';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Question time elapsed';

  @override
  String get reviewerAnswerReminder => 'Answer time elapsed';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Show answer';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Record voice answer';

  @override
  String get reviewerStopVoiceRecording => 'Stop voice recording';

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
  String get reviewerAgain => 'Again';

  @override
  String get reviewerHard => 'Hard';

  @override
  String get reviewerGood => 'Good';

  @override
  String get reviewerEasy => 'Easy';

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
      other: '$reps cards studied in $duration',
      one: '$reps card studied in $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '$minutes minute',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Continue';

  @override
  String get reviewerTimeboxFinish => 'Terminar';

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
  String get browserPreviewMark => 'Marcar/Desmarcar';

  @override
  String get browserPreviewFlag => 'Bandeira';

  @override
  String get browserPreviewEdit => 'Edit note';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Sem Bandeira';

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
  String get browserPreviewPrevious => 'Previous card';

  @override
  String get browserPreviewNext => 'Next card';

  @override
  String get browserPreviewShowAnswer => 'Show answer';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current of $total';
  }

  @override
  String get browserPreview => 'Preview';

  @override
  String get browserEdit => 'Editar';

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
    return '$action anulado/a';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Anular $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Redo $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action anulado/a';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Redo $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Undo';

  @override
  String get browserRedoBulkAction => 'Redo';

  @override
  String get browserSuspend => 'Suspenso';

  @override
  String get browserBury => 'Ocultar';

  @override
  String get browserDelete => 'Delete';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Sort cards';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'Active columns';

  @override
  String get browserSortOtherSection => 'Other sortable columns';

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
  String get noteEditorTitle => 'Edit note';

  @override
  String get noteEditorAddTitle => 'Add note';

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
  String get noteEditorSaving => 'Saving…';

  @override
  String get noteEditorSaved => 'Saved';

  @override
  String get noteEditorManageTypes => 'Manage note types';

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
  String get noteEditorTags => 'Tags';

  @override
  String get noteEditorEditTags => 'Edit tags';

  @override
  String get noteEditorAddTag => 'Add tag';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'This tag already exists';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filter tags';

  @override
  String get noteEditorDeck => 'Baralho';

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
  String get noteEditorChooseDeck => 'Seleccionar Baralho';

  @override
  String get noteEditorFilterDecks => 'Filter decks';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'O primeiro campo está vazio.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Unable to add. Either you have not added any occlusions, or the first field is empty.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Cloze deletions will only work on a Cloze note type';

  @override
  String get noteEditorFieldNotCloze =>
      'Omissões só podem ser usadas em campos que usem o filtro \'omissão\'. Normalmente, este é o primeiro campo.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Done';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Deleting deck…';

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
  String get undoDeckDeletion => 'Undo';

  @override
  String get redoDeckDeletion => 'Redo';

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
  String get undoDeckUnbury => 'Undo';

  @override
  String get redoDeckUnbury => 'Redo';

  @override
  String get customStudyCardStateOrTag =>
      'Estudar pelo estado da ficha ou etiqueta';

  @override
  String get customStudyNewCardsOnly => 'Somente fichas novas';

  @override
  String get customStudyDueCardsOnly => 'Apenas fichas pendentes';

  @override
  String get customStudyReviewCardsRandom =>
      'Todas as fichas por rever ordenadas aleatoriamente';

  @override
  String get customStudyAllCardsRandom =>
      'Fichas ordenadas aleatoriamente (não reagendar)';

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
  String get reviewAhead => 'Antecipar a revisão';

  @override
  String get reviewAheadDays => 'Antecipar a revisão dos próximos';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Rever as fichas esquecidas';

  @override
  String get forgottenCardsDays =>
      'Rever as fichas esquecidas no/a(s) último/a(s)';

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
  String get previewNewCards => 'Pré-visualizar fichas novas';

  @override
  String get previewNewCardsDays =>
      'Pré-visualizar fichas novas criadas no/a(s) último/a(s)';

  @override
  String get increaseTodaysNewLimit =>
      'Aumentar o limite de fichas novas para hoje';

  @override
  String get increaseTodaysReviewLimit =>
      'Aumentar o limite de fichas a rever hoje';

  @override
  String availableNewCards(String countString) {
    return 'Novas fichas disponíveis: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Fichas por rever disponíveis: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count em sub-baralhos)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Nenhuma ficha corresponde aos seus critérios.';

  @override
  String get day => 'day';

  @override
  String get days => 'days';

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
  String get fsrsSimulatorMaxInterval => 'Intervalo máximo';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Fichas novas ignoram o limite de revisões';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspend leeches';

  @override
  String get fsrsSimulatorLeechThreshold => 'Limite de sanguessuga';

  @override
  String get fsrsSimulatorSmooth => 'Smooth graph';

  @override
  String get fsrsSimulatorEasyDays => 'Dias Fáceis';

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
  String get fsrsSimulatorRetentionAxis => 'Retenção Real';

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
  String get fsrsSimulatorReviewOrder => 'Ordem das revisões';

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
  String get fsrsReviewOrderDay => 'Data de revisão, depois aleatória';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Data de revisão, depois baralho';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Baralho, depois data de revisão';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervalos crescentes';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervalos decrescentes';

  @override
  String get fsrsReviewOrderEaseAscending => 'Aumentando a facilidade';

  @override
  String get fsrsReviewOrderEaseDescending => 'Diminuindo a facilidade';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Facilidade em relembrar ascendente';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Facilidade em relembrar descendente';

  @override
  String get fsrsReviewOrderRandom => 'Aleatória';

  @override
  String get deckOptionsDisplayOrderTitle => 'Ordem de exibição';

  @override
  String get deckOptionsNewGatherPriority =>
      'Ordem de recolha para novas fichas';

  @override
  String get deckOptionsGatherDeck => 'Baralho';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Baralho, depois notas aleatórias';

  @override
  String get deckOptionsGatherLowestPosition => 'Crescente';

  @override
  String get deckOptionsGatherHighestPosition => 'Descendente';

  @override
  String get deckOptionsGatherRandomNotes => 'Notas aleatórias';

  @override
  String get deckOptionsGatherRandomCards => 'Fichas aleatórias';

  @override
  String get deckOptionsNewCardSortOrder => 'Ordem para fichas novas';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Tipo de ficha, depois ordem obtida';

  @override
  String get deckOptionsSortGather => 'Ordem de recolha';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Tipo de ficha, depois aleatório';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Nota aleatória, depois tipo de ficha';

  @override
  String get deckOptionsSortRandom => 'Aleatória';

  @override
  String get deckOptionsNewReviewMix => 'Ordem novas/revisão';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Ordem de fichas em aprendizagem entre dias/revisão';

  @override
  String get deckOptionsMixWithReviews => 'Misturar com revisões';

  @override
  String get deckOptionsMixAfterReviews => 'Mostrar depois das revisões';

  @override
  String get deckOptionsMixBeforeReviews => 'Mostrar antes das revisões';

  @override
  String get deckOptionsReviewOrder => 'Ordem das revisões';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Data de revisão, depois aleatória';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Data de revisão, depois baralho';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Baralho, depois data de revisão';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervalos crescentes';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervalos decrescentes';

  @override
  String get deckOptionsReviewEaseAscending => 'Aumentando a facilidade';

  @override
  String get deckOptionsReviewEaseDescending => 'Diminuindo a facilidade';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Fichas fáceis primeiro';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Fichas difíceis primeiro';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Facilidade em relembrar ascendente';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Facilidade em relembrar descendente';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Atrasos relativos';

  @override
  String get deckOptionsReviewRandom => 'Aleatória';

  @override
  String get deckOptionsReviewAdded => 'Criados há mais tempo';

  @override
  String get deckOptionsReviewReverseAdded => 'Criados há menos tempo';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Advanced';

  @override
  String get deckOptionsAdvancedRevert => 'Restore default advanced setting';

  @override
  String get deckOptionsCustomScheduling => 'Custom scheduling';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Affects the entire collection. Use at your own risk!';

  @override
  String get deckOptionsMaximumInterval => 'Intervalo máximo';

  @override
  String get deckOptionsHistoricalRetention => 'Historical retention';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'When some of your review history is missing, FSRS needs to fill in the gaps. By default, it will assume that when you did those old reviews, you remembered 90% of the material. If your old retention was appreciably higher or lower than 90%, adjusting this option will allow FSRS to better approximate the missing reviews.\n\nYour review history may be incomplete for two reasons:\n1. Because you\'re using the \'ignore cards reviewed before\' option.\n2. Because you previously deleted review logs to free up space, or imported material from a different SRS program.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'O número máximo de dias que uma revisão deve aguardar. Quando o número\nde revisões atingiu o limite, `Difícil`, `Bom` e `Fácil` vão todos adicionar o mesmo atraso.\nQuanto menor for este valor, maior será a sua carga.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'A maximum interval less than 6 months is not recommended.';

  @override
  String get deckOptionsStartingEase => 'Multiplicador de dias';

  @override
  String get deckOptionsStartingEaseDescription =>
      'O multiplicador de facilidade com que as novas fichas começam. Por defeito, o botão `Bom` numa\nficha recém aprendida vai programar a próxima revisão para daí a 2.5x o atraso anterior.';

  @override
  String get deckOptionsEasyBonus => 'Bónus por ser Fácil';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Um multiplicador extra que é aplicado ao intervalo duma ficha quando\nesta é classificada como `Fácil`.';

  @override
  String get deckOptionsIntervalModifier => 'Modificar o intervalo';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Este multiplicador é aplicado a todas as revisões, e pequenos ajustes permitem\nque o Anki seja mais conservador ou mais agressivo no seu planeamento. Por favor\nconsulte o manual antes de alterar esta opção.';

  @override
  String get deckOptionsHardInterval => 'Hard interval';

  @override
  String get deckOptionsHardIntervalDescription =>
      'The multiplier applied to a review interval when answering `Hard`.';

  @override
  String get deckOptionsNewInterval => 'Novo intervalo';

  @override
  String get deckOptionsNewIntervalDescription =>
      'The multiplier applied to a review interval when answering `Again`.';

  @override
  String get noteEditorSave => 'Save';

  @override
  String get noteEditorCancel => 'Cancel';

  @override
  String get noteEditorAdd => 'Add';

  @override
  String get noteEditorDone => 'Confirm';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Ficha';

  @override
  String get cardInfoCardId => 'ID da ficha';

  @override
  String get cardInfoNoteId => 'ID nota';

  @override
  String get cardInfoDeck => 'Baralho';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Intervalo';

  @override
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => 'Erros';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Tags';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Adicionado';

  @override
  String get cardInfoFirstReview => 'Primeira Revisão';

  @override
  String get cardInfoLatestReview => 'Revisão mais recente';

  @override
  String get cardInfoDueDate => 'A rever';

  @override
  String get cardInfoStatsInterval => 'Intervalo';

  @override
  String get cardInfoEase => 'Dificuldade';

  @override
  String get cardInfoStatsReviews => 'Revisões';

  @override
  String get cardInfoStatsLapses => 'Erros';

  @override
  String get cardInfoAverageTime => 'Tempo médio de resposta';

  @override
  String get cardInfoTotalTime => 'Tempo Total';

  @override
  String get cardInfoStatsType => 'Tipo de ficha';

  @override
  String get cardInfoNotetype => 'Tipo de Nota';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Classificação';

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
  String get mediaCheck => 'Verificação e Mídia';

  @override
  String get mediaCheckLoading => 'Checking media…';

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
  String get mediaCheckDeleteUnused => 'Move unused files to trash';

  @override
  String get mediaCheckConfirmTrash => 'Eliminar média não utilizada?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Restore media trash';

  @override
  String get mediaCheckEmptyTrash => 'Empty media trash';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Tag notes with missing media';

  @override
  String get mediaCheckMissingTag => 'missing-media';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Verificação e Mídia';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Hoje';

  @override
  String get statisticsYesterday => 'Ontem';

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
  String get statisticsEaseGraph => 'Answer buttons';

  @override
  String get statisticsDifficultyGraph => 'Dificuldade';

  @override
  String get statisticsRetrievabilityGraph => 'Facilidade em Relembrar';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Estabilidade';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'intervalo';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Carga diária';

  @override
  String get statisticsGraphBacklog => 'Backlog';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Ontem';

  @override
  String get statisticsPeriodWeek => 'Na última semana';

  @override
  String get statisticsPeriodMonth => 'No último mês';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'No último ano';

  @override
  String get statisticsPeriodAllTime => 'Sempre';

  @override
  String get statisticsTypeLearning => 'Aprendizagem';

  @override
  String get statisticsTypeRelearning => 'Reaprendizagem';

  @override
  String get statisticsTypeYoung => 'Jovem';

  @override
  String get statisticsTypeMature => 'Maduro';

  @override
  String get statisticsTypeFiltered => 'Filtradas';

  @override
  String get statisticsHoursTotal => 'Total';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Certo';

  @override
  String get statisticsRetentionFailed => 'Errado';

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
  String get statisticsSavePdf => 'Guardar PDF';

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
  String get statisticsPrintAverage => 'Média';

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
  String get statisticsPrintYes => 'Yes';

  @override
  String get statisticsPrintNo => 'No';

  @override
  String get emptyCardsTitle => 'Fichas Vazias';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Sem fichas vazias.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Eliminar fichas vazias';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'A eliminar...';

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

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class AppLocalizationsPtBr extends AppLocalizationsPt {
  AppLocalizationsPtBr() : super('pt_BR');

  @override
  String get reviewerBack => 'Anterior';

  @override
  String get tryAgain => 'Try again';

  @override
  String get collectionOpenFailed => 'Coleção não aberta';

  @override
  String get collectionDefaultDeck => 'Padrão';

  @override
  String get collectionBasicReversed => 'Básico (e cartão invertido)';

  @override
  String get collectionBasicOptionalReversed =>
      'Básico (cartão invertido opcional)';

  @override
  String get collectionCloze => 'Omissão de Palavras';

  @override
  String get collectionFront => 'Frente';

  @override
  String get collectionBack => 'Verso';

  @override
  String get collectionAddReverse => 'Adicionar Invertido';

  @override
  String get collectionBackExtra => 'Verso Extra';

  @override
  String get collectionComments => 'Comentário';

  @override
  String get collectionCardOne => 'Cartão 1';

  @override
  String get collectionCardTwo => 'Cartão 2';

  @override
  String get collectionImageOcclusion => 'Oclusão de imagem';

  @override
  String get collectionImage => 'Imagem';

  @override
  String get collectionHeader => 'Cabeçalho';

  @override
  String get collectionToggleMasks => 'Máscaras';

  @override
  String get preferencesTitle => 'Preferências';

  @override
  String get preferencesGeneral => 'Geral';

  @override
  String get preferencesTheme => 'Tema';

  @override
  String get preferencesThemeLight => 'Claro';

  @override
  String get preferencesThemeDark => 'Escuro';

  @override
  String get preferencesLanguage => 'Idioma';

  @override
  String get preferencesLanguageSystem => 'Idioma do Sistema';

  @override
  String get preferencesAccessibility => 'Acessibilidade';

  @override
  String get preferencesBrowser => 'Navegador de Cartões';

  @override
  String get preferencesBrowserFontSize =>
      'Dimensionamento de fonte do navegador de cards';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Exibir nomes de arquivo no navegador de cards';

  @override
  String get preferencesControls => 'Controles';

  @override
  String get preferencesGestures => 'Habilitar gestos';

  @override
  String get preferencesGesturesSummary =>
      'Atribuir gestos a ações tais como responder e editar cards.';

  @override
  String get preferencesReviewer => 'Tela de Estudo';

  @override
  String get preferencesShowAnswerButtons => 'Mostrar botões de resposta';

  @override
  String get preferencesHideHardAndEasy =>
      'Ocultar botões \"Difícil\" e \"Fácil\"';

  @override
  String get preferencesCenterVertically => 'Alinhar no centro';

  @override
  String get preferencesAnswerButtonPosition =>
      'Posição dos botões de resposta';

  @override
  String get preferencesPositionTop => 'Acima';

  @override
  String get preferencesPositionBottom => 'Abaixo';

  @override
  String get preferencesPositionHidden => 'Nenhuma';

  @override
  String get preferencesCornerGestures => '9 Ações de Toque';

  @override
  String get preferencesCornerGesturesSummary =>
      'Permitir gestos de toque nos cantos da tela';

  @override
  String get preferencesSwipeSensitivity => 'Sensibilidade do gesto';

  @override
  String get preferencesDoubleTapTimeout => 'Intervalo de toque duplo';

  @override
  String get profiles => 'Usuários';

  @override
  String get addProfile => 'Adicionar perfil';

  @override
  String get add => 'Adicionar';

  @override
  String get deckPickerAdd => 'Adicionar';

  @override
  String get save => 'Salvar';

  @override
  String get cardTemplateEditorTitle => 'Tipos de cartões';

  @override
  String get cardTemplate => 'Modelo';

  @override
  String get cardTemplateFrontTab => 'Pergunta';

  @override
  String get cardTemplateBackTab => 'Resposta';

  @override
  String get cardTemplateStylingTab => 'Estilo';

  @override
  String get cardTemplateInsertField => 'Inserir campo';

  @override
  String get cardTemplateQuestion => 'Modelo da Frente';

  @override
  String get cardTemplateAnswer => 'Modelo do Verso';

  @override
  String get cardTemplateCss => 'Estilo';

  @override
  String get cardTemplateSaved => 'Alterações salvas.';

  @override
  String get cardTemplateDiscardTitle => 'Descartar alterações?';

  @override
  String get discardChanges => 'Descartar';

  @override
  String get editCardTemplates => 'Editar cartões';

  @override
  String get cancel => 'Cancelar';

  @override
  String get deckPickerCancel => 'Cancelar';

  @override
  String get rename => 'Renomear';

  @override
  String get close => 'Fechar';

  @override
  String get deckPickerTitle => 'Baralhos';

  @override
  String get deckPickerSyncAccount => 'Sincronizar conta';

  @override
  String get openDecks => 'Baralhos';

  @override
  String get searchDecks => 'Pesquisar baralhos';

  @override
  String get closeSearch => 'Fechar';

  @override
  String get addReminder => 'Adicionar lembrete';

  @override
  String get editReminder => 'Editar lembrete de revisão';

  @override
  String get addDeckReminder => 'Adicionar lembrete';

  @override
  String get addAllDecksReminder => 'Adicionar lembrete';

  @override
  String get checkDatabase => 'Verificando Banco de Dados';

  @override
  String get databaseCheckProgressTitle => 'Verificando Banco de Dados';

  @override
  String get databaseCheckStageIntegrity => 'Verificando coleção...';

  @override
  String get databaseCheckStageCards => 'Verificando cartões...';

  @override
  String get databaseCheckStageNotes => 'Verificando notas...';

  @override
  String get databaseCheckStageHistory => 'Verificando histórico...';

  @override
  String get databaseCheckRebuilt => 'Banco de dados reconstruído e otimizado.';

  @override
  String get databaseCheckCorrupt =>
      'O arquivo da coleção está corrompido. Por favor, restaure a partir de um backup automático.';

  @override
  String databaseCheckCardPropertiesFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count propriedades inválidas de cartão foram consertadas.',
      one: '$count propriedade inválida de cartão foi consertada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Adicionado último horário de revisão a $count cartões.',
      one: 'Adicionado último horário de revisão a $count cartão.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluído $count cartões com nota faltando.',
      one: 'Excluído $count cartão com nota faltando.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Consertados $count baralhos perdidos.',
      one: 'Consertado $count baralho perdido.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Consertadas $count notas com contagem do campo errada.',
      one: 'Consertada $count nota com contagem do campo errada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDuplicateCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluídos $count cartões com modelo duplicado.',
      one: 'Excluído $count cartão com modelo duplicado.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluídos $count cartões com o modelo perdido.',
      one: 'Excluído $count cartão com o modelo perdido.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Consertados $count entradas de revisão com propriedades inválidas.',
      one: 'Consertado $count entrada de revisão com propriedades inválidas.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notas corrigidas com caracteres UTF-8 inválidos.',
      one: '$count nota corrigida com caracteres UTF-8 inválidos.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrigido $count objetos com registros de data/hora futuros.',
      one: 'Corrigido $count objeto com registros de data/hora futuros.',
    );
    return '$_temp0';
  }

  @override
  String get statistics => 'Estatísticas';

  @override
  String get statisticsDecks => 'Baralhos';

  @override
  String get browserDatabaseCheckRequired =>
      'Por favor, use \"Verificar banco de dados\", então tente novamente.';

  @override
  String get study => 'Estudar';

  @override
  String get newCards => 'Novos';

  @override
  String get learningCards => 'Aprendendo';

  @override
  String get reviewCards => 'Pendentes';

  @override
  String get addSharedDeck => 'Obter baralhos compartilhados';

  @override
  String get createDeck => 'Criar Baralho';

  @override
  String get createFilteredDeck => 'Criar baralho com filtros';

  @override
  String get create => 'Criar';

  @override
  String get newDeckName => 'Novo nome:';

  @override
  String get deckNameExists => 'Nome já existente';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Mais antiga data do primeiro estudo';

  @override
  String get filteredDeckOrderRandom => 'Aleatório';

  @override
  String get filteredDeckOrderIntervalsAscending =>
      'Mais próximos a estudar/revisar';

  @override
  String get filteredDeckOrderIntervalsDescending =>
      'Mais distantes a estudar/revisar';

  @override
  String get filteredDeckOrderLapses => 'Mais falhas';

  @override
  String get filteredDeckOrderAdded => 'Criados há mais tempo';

  @override
  String get filteredDeckOrderDue => 'Pendentes';

  @override
  String get filteredDeckOrderReverseAdded => 'Criados há menos tempo';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Mais prováveis de esquecer';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Mais prováveis de lembrar';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Atraso relativo';

  @override
  String get filter => 'Filtro';

  @override
  String get search => 'Procurar';

  @override
  String get limitTo => 'Limitar a';

  @override
  String get cardsSelectedBy => 'cartões selecionados por';

  @override
  String get orderAdded => 'Criados há mais tempo';

  @override
  String get orderDue => 'Revisões mais próximas';

  @override
  String get orderRandom => 'Aleatório';

  @override
  String get enableSecondFilter => 'Habilite o segundo filtro';

  @override
  String get secondSearch => 'Filtro 2';

  @override
  String get secondLimit => 'Limitar a';

  @override
  String get options => 'Opções';

  @override
  String get rescheduleCards =>
      'Reagendar cartões baseado nas minhas respostas neste baralho';

  @override
  String get createEvenIfEmpty =>
      'Criar/atualizar este baralho mesmo se estiver vazio';

  @override
  String get build => 'Criar';

  @override
  String get addCard => 'Adicionar Nota';

  @override
  String get browseCards => 'Navegar pelos cartões';

  @override
  String get rebuildFilteredDeck => 'Recriar';

  @override
  String get renameDeck => 'Renomear Baralho';

  @override
  String get createSubdeck => 'Criar sub-baralho';

  @override
  String get deckOptions => 'Opções do Baralho';

  @override
  String get deckOptionsNewLimit => 'Novos cartões/dia';

  @override
  String get deckOptionsReviewLimit => 'Revisões máximas/dia';

  @override
  String get deckOptionsNewDeckLimit => 'Novos cartões/dia';

  @override
  String get deckOptionsReviewDeckLimit => 'Revisões máximas/dia';

  @override
  String get deckOptionsNewTodayLimit => 'Novos cartões/dia';

  @override
  String get deckOptionsReviewTodayLimit => 'Revisões máximas/dia';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Novos cartões ignoram o limite de revisão.';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'Os limites começam do deck superior';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Retenção desejada';

  @override
  String get deckOptionsIgnoreBeforeDate => 'Ignorar revisões antes de';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Se definido, os cartões revisados ​​antes da data fornecida serão ignorados ao otimizar os parâmetros do FSRS.\nIsso pode ser útil se você importou os dados de agendamento de outra pessoa ou alterou a forma como usa os botões de resposta.';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Reagendar cartões ao alterar';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Dependendo da retenção desejada, isso pode resultar em um grande número de cartões\na serem revisados, portanto, não é recomendado quando se começa a mudar do SM2.\n\nUse esta opção com moderação, pois ela poderá adicionar uma entrada de revisão a cada um\ndos seus cartões, o que poderá resultar no aumento do volume da sua coleção de cartões';

  @override
  String get deckOptionsLearningStepsTitle => 'Etapas de aprendizagem';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Um ou mais atrasos, separados por espaços. O primeiro atraso será usado\nquando você pressiona o botão `Errei` em um novo cartão, e leva 1 minuto por padrão.\nO botão `Bom` avançará para a próxima etapa, que é de 10 minutos por padrão.\nDepois que todas as etapas forem aprovadas, o cartão se tornará um cartão de revisão e\naparecerá em um dia diferente. Atrasos são normalmente minutos (ex. `1m`) ou dias (ex.`2d`), mas horas (ex. `1h`) e segundos (ex.`30s`) também são suportados.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Restaura essa configuração para seu estado padrão.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'O intervalo de graduação deve ser pelo menos tão longo quanto sua etapa final de aprendizagem.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Intervalo de graduação';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Intervalo fácil';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Restaura essa configuração para seu estado padrão.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Ocultar';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Os \"irmãos\" são outros cartões da mesma nota (por exemplo, cartões de frente/verso, ou\noutras exclusões de cloze do mesmo texto).\n\nQuando essa opção está desativada, vários cartões da mesma nota podem ser vistos no mesmo dia.\nQuando ativada, o Anki automaticamente *oculta* os irmãos, escondendo-os até o próximo dia.\nEsta opção permite que você escolha quais tipos de cartões podem ser ocultados quando você\nresponde um dos seus irmãos.\n\nAo usar o agendador V3, cartões de aprendizagem interdiários também podem ser ocultados.\nCartões de aprendizagem interdiários são cartões com um passo de aprendizagem atual de um ou mais dias.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Restaura essa configuração para seu estado padrão.';

  @override
  String get deckOptionsBuryNew => 'Ocultar novos irmãos até o dia seguinte';

  @override
  String get deckOptionsBuryNewDescription =>
      'Ocultar cartões relacionados até o próximo dia';

  @override
  String get deckOptionsBuryReviews =>
      'Ocultar irmãos de revisão até o dia seguinte';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Ocultar revisões relacionadas até o próximo dia';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Ocultar irmãos em aprendizado até o dia seguinte';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Se houver outras cartas de `aprendizado` da mesma nota com intervalos > 1 dia\nelas serão adiadas para o próximo dia.';

  @override
  String get deckOptionsAudioTitle => 'Áudio';

  @override
  String get deckOptionsAudioRevert =>
      'Restaura essa configuração para seu estado padrão.';

  @override
  String get deckOptionsDisableAutoplay =>
      'Não reproduzir o áudio automaticamente';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Quando ativada, o Anki não reproduzirá automaticamente o áudio.\nEle poderá ser reproduzido manualmente clicando/tocando em um ícone de áudio ou usando a ação de reproduzir o áudio novamente.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Pular pergunta ao repetir a resposta';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Se o áudio da pergunta deve ser incluído quando a ação \'Repetir\' é\nusada enquanto observa o lado da resposta de um cartão.';

  @override
  String get deckOptionsTimerTitle => 'Cronômetro';

  @override
  String get deckOptionsTimerRevert =>
      'Restaura essa configuração para seu estado padrão.';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Máximo de segundos para resposta';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'O número máximo de segundos para registrar para uma única revisão. Se uma resposta\nexceder esse tempo (porque deixou o dispositivo, por exemplo), o tempo gasto será\nregistrado como o limite que você definiu.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki pode agendar suas avaliações com mais eficiência quando você utiliza perguntas curtas.';

  @override
  String get deckOptionsShowAnswerTimer => 'Mostrar cronômetro de resposta';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Na tela de revisão, mostra um cronômetro que conta o número de segundos\nque você está levando para revisar cada cartão.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Parar o temporizador ao responder';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Se parar o cronômetro quando a resposta for revelada.¶\nIsso não afeta as estatísticas.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'O intervalo de facilidade deve ser pelo menos tão longo quanto o intervalo de graduação.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Quando o FSRS está ativado, etapas de aprendizado com mais de 1 dia não são recomendadas.';

  @override
  String get deckOptionsLapsesTitle => 'falhas';

  @override
  String get deckOptionsRelearningSteps => 'Etapas de reaprendizagem';

  @override
  String get deckOptionsMinimumLapseInterval => 'Intervalo mínimo';

  @override
  String get deckOptionsLeechThreshold => 'Limite sanguessuga';

  @override
  String get deckOptionsLeechAction => 'Ação sanguessuga';

  @override
  String get deckOptionsLeechSuspendCard => 'Suspender Cartão';

  @override
  String get deckOptionsLeechTagOnly => 'Somente Etiquetas';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Restaura essa configuração para seu estado padrão.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Quando o FSRS está ativado, etapas de aprendizado com mais de 1 dia não são recomendadas.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'O intervalo mínimo de lapso deve ser pelo menos tão longo quanto sua etapa final de reaprendizagem.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Ordem de inserção';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Sequencial (cartões mais antigos primeiro)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Aleatório';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Com o  V3 scheduler, é melhor deixar este conjunto para sequencial, e ajuste a nova ordem de coleta de cartas.';

  @override
  String get deckOptionsEasyDaysTitle => 'Dias de Descanso';

  @override
  String get deckOptionsEasyDayMonday => 'Segunda';

  @override
  String get deckOptionsEasyDayTuesday => 'Terça';

  @override
  String get deckOptionsEasyDayWednesday => 'Quarta';

  @override
  String get deckOptionsEasyDayThursday => 'Quinta';

  @override
  String get deckOptionsEasyDayFriday => 'Sexta';

  @override
  String get deckOptionsEasyDaySaturday => 'Sábado';

  @override
  String get deckOptionsEasyDaySunday => 'Domingo';

  @override
  String get deckOptionsEasyDayMinimum => 'Mínimo';

  @override
  String get deckOptionsEasyDayReduced => 'Reduzido';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Pelo menos um dia deve ser definido como \'Normal\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'As revisões existentes não serão reprogramadas a menos que \'Reagendar cartões ao alterar\' esteja habilitado nas opções do FSRS.';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Esse baralho';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Otimizar todas as Predefinições';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Otimizar todas as Predefinições';

  @override
  String get deckOptionsFsrsUndoLabel => 'Otimizar parâmetros do FSRS';

  @override
  String deckOptionsFsrsProgressReviews(String percent, int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$percent% de $reviews avaliações',
      one: '$percent% de $reviews avaliação',
    );
    return '$_temp0';
  }

  @override
  String deckOptionsFsrsPresetProgress(int current, int total) {
    return 'Otimizando predefinição $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews revisões',
      one: '$reviews revisão',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Otimizar parâmetros do FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Parâmetros do modelo';

  @override
  String get deckOptionsFsrsInvalidValues =>
      'Os parâmetros FSRS fornecidos são inválidos. Deixe-os em branco para usar os parâmetros padrão.';

  @override
  String get deckOptionsFsrsHealthCheck => 'Verificar integridade ao otimizar';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Tentar novamente';

  @override
  String get deckOptionsFsrsParamsOptimal =>
      'Os parâmetros do FSRS parecem estar otimizados no momento.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Nenhuma revisão encontrada. Por favor, verifique que essa predefinição está atribuída a todos baralhos que você gostaria de otimizar (incluindo sub-baralhos) e tente novamente.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'O FSRS está bem ajustado à sua memória.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Sua memória é difícil de prever para o FSRS. Recomendações:\n\nSuspenda ou reformule cartões sanguessugas.\nUse os botões de resposta de forma consistente. Lembre-se de que \"Difícil\" é uma nota de aprovação, não de reprovação.\nEntenda antes de memorizar.\n\nSe você seguir essas sugestões, o desempenho geralmente melhorará nos próximos meses.';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Avaliar';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Cancelar';

  @override
  String get deckOptionsFsrsLegacyNoReviews =>
      'Nenhuma revisão encontrada. Por favor, verifique que essa predefinição está atribuída a todos baralhos que você gostaria de otimizar (incluindo sub-baralhos) e tente novamente.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'A quantidade de revisões históricas é insuficiente para executar esta operação.';

  @override
  String get deckQuestionAction => 'Ação da Questão';

  @override
  String get deckAnswerAction => 'Ação de resposta';

  @override
  String get deckSecondsToShowQuestion => 'Segundos para mostrar a pergunta';

  @override
  String get deckSecondsToShowAnswer => 'Segundos para mostrar a resposta';

  @override
  String get deckWaitForAudio => 'Esperando pelo Áudio';

  @override
  String get deckAutoAdvanceShowAnswer => 'Mostrar resposta';

  @override
  String get deckAutoAdvanceShowReminder => 'Mostrar lembrete';

  @override
  String get deckAutoAdvanceBuryCard => 'Ocultar Cartão';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Responder Novamente';

  @override
  String get deckAutoAdvanceAnswerGood => 'Resposta Boa';

  @override
  String get deckAutoAdvanceAnswerHard => 'Resposta Difícil';

  @override
  String get deckOptionsDiscardTitle => 'Descartar alterações?';

  @override
  String get deckOptionsDiscard => 'Descartar';

  @override
  String get customStudy => 'Estudo Personalizado';

  @override
  String get exportDeck => 'Exportar baralho';

  @override
  String get exportDialogTitle => 'Exportar baralho';

  @override
  String get exportFormat => 'Formato de exportação';

  @override
  String get exportScope => 'Baralhos';

  @override
  String get allDecks => 'Todos os Baralhos';

  @override
  String get exportCollection => 'Pacote de Coleções do Anki';

  @override
  String get exportApkg => 'Pacote de Baralho do Anki';

  @override
  String get exportNotes => 'Notas em Texto Puro';

  @override
  String get exportCards => 'Cartões em Texto Simples';

  @override
  String get export => 'Exportar';

  @override
  String get importDeck => 'Importar';

  @override
  String get importInProgress => 'Importando arquivo...';

  @override
  String get exportReadyTitle => 'Exportação pronta';

  @override
  String get exportSave => 'Salvar';

  @override
  String get exportShare => 'Compartilhar';

  @override
  String get includeScheduling => 'Incluir informações de agendamento';

  @override
  String get includeDeckConfigs => 'Incluir predefinições do baralho';

  @override
  String get includeMedia => 'Incluir mídia';

  @override
  String get includeLegacy =>
      'Suporta versões antigas do Anki (lento/arquivos grandes)';

  @override
  String get includeHtml => 'Incluir HTML e referências de mídia';

  @override
  String get includeTags => 'Incluir etiquetas';

  @override
  String get includeDeckName => 'Incluir nome do baralho';

  @override
  String get includeNotetypeName => 'Incluir o nome do tipo de nota';

  @override
  String get includeGuid => 'Incluir identificador exclusivo';

  @override
  String get unbury => 'Remover Ocultação/Suspensão';

  @override
  String get createShortcut => 'Criar atalho';

  @override
  String get deckShortcutUnsupported =>
      'Sua tela de início não permite que AnkiDroid adicione atalhos';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Erro ao adicionar atalho: $error';
  }

  @override
  String get editDeckDescription => 'Editar descrição';

  @override
  String get deckDescriptionLabel => 'Descrição';

  @override
  String get deckDescriptionSaved => 'Descrição atualizada';

  @override
  String get deckDescriptionDiscardTitle => 'Descartar alterações?';

  @override
  String get deckDescriptionDiscardMessage => 'Descartar alterações?';

  @override
  String get deckDescriptionDiscard => 'Descartar';

  @override
  String get deleteDeck => 'Excluir Baralho';

  @override
  String get browserSearchHint => 'Buscar';

  @override
  String get browserManageColumns => 'Gerenciar colunas';

  @override
  String get browserColumnOptions => 'Gerenciar colunas';

  @override
  String get browserRemoveColumn => 'Excluir coluna';

  @override
  String get browserHistoryAllCards => 'Todos os cards';

  @override
  String get browserHistoryShowMore => 'Ver mais';

  @override
  String get browserHistoryShowLess => 'Ver menos';

  @override
  String get browserHistoryClear => 'Limpar o histórico';

  @override
  String get browserAllDecks => 'Coleção inteira';

  @override
  String get browserFilterDecks => 'Baralhos';

  @override
  String get browserFilterNoteTypes => 'Tipos de nota';

  @override
  String get browserFilterFlags => 'Bandeiras';

  @override
  String get browserFilterCardStates => 'Estado do Cartão';

  @override
  String get browserFilterFlagNone => 'Sem Bandeira';

  @override
  String get browserFilterFlagRed => 'Vermelho';

  @override
  String get browserFilterFlagOrange => 'Laranja';

  @override
  String get browserFilterFlagGreen => 'Verde';

  @override
  String get browserFilterFlagBlue => 'Azul';

  @override
  String get browserFilterFlagPink => 'Rosa';

  @override
  String get browserFilterFlagTurquoise => 'Turquesa';

  @override
  String get browserFilterFlagPurple => 'Roxo';

  @override
  String get browserFilterCardStateNew => 'Novos';

  @override
  String get browserFilterCardStateLearning => 'Aprendendo';

  @override
  String get browserFilterCardStateReview => 'Revisão';

  @override
  String get browserFilterCardStateBuried => 'Ocultos';

  @override
  String get browserFilterCardStateSuspended => 'Suspenso';

  @override
  String get browserSaveSearch => 'Salvar pesquisa';

  @override
  String get browserSavedSearches => 'Minhas pesquisas';

  @override
  String get browserSavedSearchName => 'Nome para a pesquisa atual';

  @override
  String get browserSavedSearchDuplicate => 'O nome já existe';

  @override
  String get browserColumnQuestion => 'Pergunta';

  @override
  String get browserColumnAnswer => 'Resposta';

  @override
  String get browserColumnSortField => 'Classificar campo';

  @override
  String get browserColumnDeck => 'Baralho';

  @override
  String get browserColumnCardType => 'Tipo do Cartão';

  @override
  String get browserColumnNoteType => 'Tipo de Nota';

  @override
  String get browserColumnDue => 'Pendentes';

  @override
  String get browserColumnEase => 'Dificuldade';

  @override
  String get browserColumnAverageEase => 'Dificuldade média';

  @override
  String get browserColumnCardModified => 'Cartão Modificado';

  @override
  String get browserColumnCreated => 'Criado';

  @override
  String get browserColumnNoteModified => 'Nota Modificada';

  @override
  String get browserColumnInterval => 'Intervalo';

  @override
  String get browserColumnAverageInterval => 'Intervalo médio';

  @override
  String get browserColumnLapses => 'Falhas';

  @override
  String get browserColumnReviews => 'Revisões';

  @override
  String get browserColumnFsrsDifficulty => 'Dificuldade';

  @override
  String get browserColumnFsrsRetrievability => 'Recuperabilidade';

  @override
  String get browserColumnFsrsStability => 'Estabilidade';

  @override
  String get browserColumnOriginalPosition => 'Posição';

  @override
  String get browserDueFiltered => '(filtrado)';

  @override
  String get browserNew => 'Novos';

  @override
  String browserDueNew(int count) {
    return 'Novo #$count';
  }

  @override
  String get browserLearning => '(aprendendo)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount segundo';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count segundos',
      one: '$count segundo',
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
      other: '$count minutos',
      one: '$count minuto',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount hora';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count horas',
      one: '$count hora',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount dia';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count dias',
      one: '$count dia',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mês';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count meses',
      one: '$count mês',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount ano';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count anos',
      one: '$count ano',
    );
    return '$_temp0';
  }

  @override
  String get browserMode => 'Cartões/Notas';

  @override
  String get browserModeNotes => 'Notas';

  @override
  String get reviewerTitle => 'Estudar';

  @override
  String get reviewerQuestionReminder => 'Tempo decorrido da pergunta';

  @override
  String get reviewerAnswerReminder => 'Tempo de resposta decorrido';

  @override
  String get reviewerShowAnswer => 'Mostrar resposta';

  @override
  String get reviewerRecordVoice => 'Gravar';

  @override
  String get reviewerStopVoiceRecording => 'Parar';

  @override
  String get reviewerReplayVoice => 'Reproduzir';

  @override
  String get reviewerAgain => 'Novamente';

  @override
  String get reviewerHard => 'Difícil';

  @override
  String get reviewerGood => 'Bom';

  @override
  String get reviewerEasy => 'Fácil';

  @override
  String get reviewerTimeboxTitle => 'Caixa do tempo alcançada';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps cards estudados em $duration',
      one: '$reps card estudado em $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '$minutes minuto',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Continuar';

  @override
  String get reviewerTimeboxFinish => 'Terminar';

  @override
  String get browserPreviewMark => 'Marcar/Desmarcar';

  @override
  String get browserPreviewFlag => 'Bandeira';

  @override
  String get browserPreviewEdit => 'Editar nota';

  @override
  String get browserPreviewFlagNone => 'Sem Bandeira';

  @override
  String get browserPreviewPrevious => 'Anterior';

  @override
  String get browserPreviewNext => 'Próximo';

  @override
  String get browserPreviewShowAnswer => 'Mostrar resposta';

  @override
  String get browserPreviewBackSideOnly => 'Ativar/desativar apenas o verso';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current de $total';
  }

  @override
  String get browserPreview => 'Pré-visualizar';

  @override
  String get browserEdit => 'Editar';

  @override
  String browserCollectionOperationUndone(String action) {
    return '$action desfeito';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Desfazer $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Refazer $action';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action desfeito';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Refazer $action';
  }

  @override
  String get browserUndoBulkAction => 'Desfazer';

  @override
  String get browserRedoBulkAction => 'Refazer';

  @override
  String get browserSuspend => 'Suspenso';

  @override
  String get browserBury => 'Ocultar';

  @override
  String get browserDelete => 'Excluir';

  @override
  String get browserSort => 'Escolha a ordem de exibição';

  @override
  String get browserSortActiveSection => 'Ativo';

  @override
  String get browserSortOtherSection => 'Disponível';

  @override
  String get noteEditorTitle => 'Editar nota';

  @override
  String get noteEditorAddTitle => 'Adicionar nota';

  @override
  String get noteEditorSaving => 'Salvando nota';

  @override
  String get noteEditorSaved => 'Nota salva';

  @override
  String get noteEditorManageTypes => 'Gerenciar tipos de nota';

  @override
  String get noteEditorEditTags => 'Editar etiquetas';

  @override
  String get noteEditorAddTag => 'Adicionar tag';

  @override
  String get noteEditorDuplicateTag => 'Tag já existente';

  @override
  String get noteEditorFilterTags => 'Filtrar tags';

  @override
  String get noteEditorDeck => 'Baralho';

  @override
  String get noteEditorNoteType => 'Tipo de nota';

  @override
  String get noteEditorChooseDeck => 'Selecionar Baralho';

  @override
  String get noteEditorFilterDecks => 'Pesquisar baralhos';

  @override
  String get noteEditorFirstFieldEmpty => 'O primeiro campo está vazio.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Incapaz de adicionar. Ou você não adicionou nenhuma ocultação, ou o primeiro campo está vazio.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Omissões podem apenas ser usadas no tipo de nota \"Omissão de palavras\".';

  @override
  String get noteEditorFieldNotCloze =>
      'Omissões podem apenas ser usada em campos que usam o filtro \'cloze:\'. Este é normalmente o primeiro campo.';

  @override
  String get done => 'Terminado';

  @override
  String get deletingDeck => 'Excluindo baralho…';

  @override
  String get undoDeckDeletion => 'Desfazer';

  @override
  String get redoDeckDeletion => 'Refazer';

  @override
  String get undoDeckUnbury => 'Desfazer';

  @override
  String get redoDeckUnbury => 'Refazer';

  @override
  String get customStudyCardStateOrTag =>
      'Estudar pelo status do cartão ou etiqueta';

  @override
  String get customStudyNewCardsOnly => 'Somente cartões novos.';

  @override
  String get customStudyDueCardsOnly => 'Apenas cartões pendentes.';

  @override
  String get customStudyReviewCardsRandom =>
      'Todos os cartões estudados em ordem aleatória';

  @override
  String get customStudyAllCardsRandom =>
      'Todos os cartões em ordem aleatória (não reagendar)';

  @override
  String get reviewAhead => 'Antecipar a revisão';

  @override
  String get reviewAheadDays => 'Antecipar a revisão dos próximos';

  @override
  String get forgottenCards => 'Revisar os cartões esquecidos';

  @override
  String get forgottenCardsDays => 'Revisar os cartões esquecidos nos últimos';

  @override
  String get previewNewCards => 'Visualizar cartões novos';

  @override
  String get previewNewCardsDays =>
      'Visualizar cartões novos criados por último';

  @override
  String get increaseTodaysNewLimit =>
      'Aumentar o limite de cartões novos por hoje';

  @override
  String get increaseTodaysReviewLimit =>
      'Aumentar o limite de cartões a revisar hoje';

  @override
  String availableNewCards(String countString) {
    return 'Novos cartões disponíveis: $countString';
  }

  @override
  String get customStudyNoCards => 'Nenhum cartão atende aos seus critérios.';

  @override
  String get day => 'dia';

  @override
  String get days => 'dias';

  @override
  String get fsrsSimulatorTitle => 'Simulador de FSRS (experimental)';

  @override
  String get fsrsSimulatorOpen =>
      'Simulador de Retenção Desejada do FSRS (Experimental)';

  @override
  String get fsrsSimulatorDays => 'Dias para simular';

  @override
  String get fsrsSimulatorExtraCards => 'Novos cartões adicionais para simular';

  @override
  String get fsrsSimulatorDesiredRetention => 'Retenção desejada';

  @override
  String get fsrsSimulatorAdvanced => 'Configurações Avançadas';

  @override
  String get fsrsSimulatorMaxInterval => 'Intervalo máximo';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Novos cartões ignoram o limite de revisão.';

  @override
  String get fsrsSimulatorSuspendLeeches =>
      'Suspender cartões errados com frequência (sanguessugas)';

  @override
  String get fsrsSimulatorLeechThreshold => 'Limite sanguessuga';

  @override
  String get fsrsSimulatorSmooth => 'Gráfico suave';

  @override
  String get fsrsSimulatorEasyDays => 'Dias de Descanso';

  @override
  String get fsrsSimulatorRun => 'Simular';

  @override
  String get fsrsSimulatorClearLast => 'Apagar última simulação';

  @override
  String get fsrsSimulatorTime => 'Revisão Hora/Dia';

  @override
  String get fsrsSimulatorMemorized => 'Memorizado';

  @override
  String get fsrsSimulatorRetentionAxis => 'Retenção Verdadeira';

  @override
  String get fsrsSimulatorReviewOrder => 'Ordem de classificação de revisões';

  @override
  String get fsrsSimulatorOptimalRetention => 'Calcular retenção ótima';

  @override
  String get fsrsSimulatorComputeOptimalRetention => 'Calcular retenção ótima';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteração: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Retenção mínima recomendada: $retention';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Sua retenção desejada está abaixo do ótimo. É recomendado aumentá-la.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Não é possível determinar uma retenção ótima.';

  @override
  String get fsrsReviewOrderDay => 'Data de revisão, depois aleatório';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Data de revisão, depois baralho';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Baralho, depois data de revisão';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervalos ascendentes';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervalos descendentes';

  @override
  String get fsrsReviewOrderEaseAscending => 'Facilidade ascendente';

  @override
  String get fsrsReviewOrderEaseDescending => 'Facilidade descendente';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Mais prováveis de esquecer';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Mais prováveis de lembrar';

  @override
  String get fsrsReviewOrderRandom => 'Aleatório';

  @override
  String get deckOptionsDisplayOrderTitle => 'Ordem de Exibição';

  @override
  String get deckOptionsNewGatherPriority => 'Agrupamento de cartões novos';

  @override
  String get deckOptionsGatherDeck => 'Baralho';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Baralho, em seguida, notas aleatórias';

  @override
  String get deckOptionsGatherLowestPosition => 'Posição ascendente';

  @override
  String get deckOptionsGatherHighestPosition => 'Posição descendente';

  @override
  String get deckOptionsGatherRandomNotes => 'Notas Aleatórias';

  @override
  String get deckOptionsGatherRandomCards => 'Cartões Aleatórios';

  @override
  String get deckOptionsNewCardSortOrder => 'Classificação de cartões novos';

  @override
  String get deckOptionsSortTemplateThenGather => 'Modelo do cartão';

  @override
  String get deckOptionsSortGather => 'Ordem de agrupamento';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Modelo do cartão, depois aleatório';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Nota aleatória e, em seguida, modelo do cartão';

  @override
  String get deckOptionsSortRandom => 'Aleatório';

  @override
  String get deckOptionsNewReviewMix => 'Ordem de novos vs revisão';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Ordem de aprendizado vs revisão entre dias.';

  @override
  String get deckOptionsMixWithReviews => 'Misturar com revisões';

  @override
  String get deckOptionsMixAfterReviews => 'Mostrar depois de revisões';

  @override
  String get deckOptionsMixBeforeReviews => 'Mostrar antes de revisões';

  @override
  String get deckOptionsReviewOrder => 'Ordem de classificação de revisões';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Data de revisão, depois aleatório';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Data de revisão, depois baralho';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Baralho, depois data de revisão';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervalos ascendentes';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervalos descendentes';

  @override
  String get deckOptionsReviewEaseAscending => 'Facilidade ascendente';

  @override
  String get deckOptionsReviewEaseDescending => 'Facilidade descendente';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Cartões fáceis primeiro';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Cartões difíceis primeiro';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Mais prováveis de esquecer';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Mais prováveis de lembrar';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Atraso relativo';

  @override
  String get deckOptionsReviewRandom => 'Aleatório';

  @override
  String get deckOptionsReviewAdded => 'Criados há mais tempo';

  @override
  String get deckOptionsReviewReverseAdded => 'Criados há menos tempo';

  @override
  String get deckOptionsAdvancedTitle => 'Avançado';

  @override
  String get deckOptionsAdvancedRevert =>
      'Restaura essa configuração para seu estado padrão.';

  @override
  String get deckOptionsCustomScheduling => 'Agendamento personalizado';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Afeta toda a coleção. Use por conta e risco!';

  @override
  String get deckOptionsMaximumInterval => 'Intervalo máximo';

  @override
  String get deckOptionsHistoricalRetention => 'Retenção histórica';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Quando parte do seu histórico de revisão está faltando, o FSRS precisa preencher as lacunas. Por padrão,\nele assumirá que, quando você fez aquelas revisões antigas, você se lembrou de 90% do material.\nSe a sua retenção antiga foi significativamente maior ou menor que 90%, ajustar essa opção permitirá que\no FSRS aproxime melhor as revisões ausentes.\n\nSeu histórico de revisão pode estar incompleto por dois motivos:\n1 - Porque você usou a opção \'ignorar revisões anteriores\'.\n2 - Porque você excluiu anteriormente registros de revisão para liberar espaço ou importou material de\num programa SRS diferente.\n\nO último motivo é bastante raro, então, a menos que você tenha usado a primeira opção, provavelmente\nnão precisará ajustar essa configuração.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'O número máximo de dias que um cartão de revisão irá esperar. Quando as\navaliações atingirem o limite, `Difícil`,`Bom` e `Fácil` darão o mesmo atraso.\nQuanto mais curto você definir isso, maior será sua carga de trabalho.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Um intervalo máximo menor que 6 meses não é recomendado.';

  @override
  String get deckOptionsStartingEase => 'Facilidade inicial';

  @override
  String get deckOptionsStartingEaseDescription =>
      'O multiplicador de facilidade com que os novos cartões começam. Por padrão,\no botão `Bom` em um cartão recém-aprendido atrasará a próxima revisão\nem 2,5 vezes o atraso anterior.';

  @override
  String get deckOptionsEasyBonus => 'Bônus por ser Fácil';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Um multiplicador extra que é aplicado ao intervalo de um cartão de\nrevisão ao responder `Fácil`.';

  @override
  String get deckOptionsIntervalModifier => 'Modificador de intervalo';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Este multiplicador é aplicado a todas as revisões, e pequenos ajustes podem\nser usados  para tornar o Anki mais conservador ou agressivo em sua\nprogramação. Por favor, veja o manual antes de alterar esta opção.';

  @override
  String get deckOptionsHardInterval => 'Intervalo árduo';

  @override
  String get deckOptionsHardIntervalDescription =>
      'O multiplicador aplicado a um intervalo de revisão ao responder \'Difícil\'.';

  @override
  String get deckOptionsNewInterval => 'Novo intervalo';

  @override
  String get deckOptionsNewIntervalDescription =>
      'O multiplicador aplicado a um intervalo de revisão ao responder `Errei`.';

  @override
  String get noteEditorSave => 'Salvar';

  @override
  String get noteEditorCancel => 'Cancelar';

  @override
  String get noteEditorAdd => 'Adicionar';

  @override
  String get noteEditorDone => 'Confirmar';

  @override
  String get cardInfoCardSection => 'Cartão';

  @override
  String get cardInfoCardId => 'ID do Cartão';

  @override
  String get cardInfoNoteId => 'ID da Nota';

  @override
  String get cardInfoDeck => 'Baralho';

  @override
  String get cardInfoInterval => 'Intervalo';

  @override
  String get cardInfoReviews => 'Revisões';

  @override
  String get cardInfoLapses => 'Erros';

  @override
  String get cardInfoAdded => 'Adicionado';

  @override
  String get cardInfoFirstReview => 'Primeira Revisão';

  @override
  String get cardInfoLatestReview => 'Revisão mais recente';

  @override
  String get cardInfoDueDate => 'A Revisar';

  @override
  String get cardInfoStatsInterval => 'Intervalo';

  @override
  String get cardInfoEase => 'Facilidade';

  @override
  String get cardInfoStatsReviews => 'Revisões';

  @override
  String get cardInfoStatsLapses => 'Erros';

  @override
  String get cardInfoAverageTime => 'Tempo médio de resposta';

  @override
  String get cardInfoTotalTime => 'Tempo Total';

  @override
  String get cardInfoStatsType => 'Tipo do Cartão';

  @override
  String get cardInfoNotetype => 'Tipo de Nota';

  @override
  String get cardInfoRating => 'Classificação';

  @override
  String get mediaCheck => 'Verificar Mídia';

  @override
  String get mediaCheckLoading => 'Verificando mídia…';

  @override
  String get mediaCheckDeleteUnused => 'Apagar Arquivos Não Utilizados';

  @override
  String get mediaCheckConfirmTrash => 'Apagar mídia não utilizada?';

  @override
  String get mediaCheckRestoreTrash => 'Restaurar Excluído';

  @override
  String get mediaCheckEmptyTrash => 'Esvaziar Lixeira';

  @override
  String get mediaCheckTagMissing => 'Etiquetar ausente';

  @override
  String get mediaCheckMissingTag => 'mídia-ausente';

  @override
  String get mediaCheckRetry => 'Verificação e Mídia';

  @override
  String get statisticsToday => 'Hoje';

  @override
  String get statisticsYesterday => 'Ontem';

  @override
  String get statisticsEaseGraph => 'Botões de resposta';

  @override
  String get statisticsDifficultyGraph => 'Dificuldade';

  @override
  String get statisticsRetrievabilityGraph => 'Recuperabilidade';

  @override
  String get statisticsStabilityGraph => 'Estabilidade';

  @override
  String get statisticsRangeFilter => 'Período';

  @override
  String get statisticsGraphDailyLoad => 'Carga diária.';

  @override
  String get statisticsGraphBacklog => 'Acumulado';

  @override
  String get statisticsPeriodYesterday => 'Ontem';

  @override
  String get statisticsPeriodWeek => 'Semana passada';

  @override
  String get statisticsPeriodMonth => 'Mês passado';

  @override
  String get statisticsPeriodYear => 'Ano passado';

  @override
  String get statisticsPeriodAllTime => 'Todo o período';

  @override
  String get statisticsTypeLearning => 'Aprendendo';

  @override
  String get statisticsTypeRelearning => 'Reaprendendo';

  @override
  String get statisticsTypeYoung => 'Recentes';

  @override
  String get statisticsTypeMature => 'Maduros';

  @override
  String get statisticsTypeFiltered => 'Filtrados';

  @override
  String get statisticsRetentionPassed => 'Passou';

  @override
  String get statisticsRetentionFailed => 'Falhou';

  @override
  String get statisticsSavePdf => 'Salvar PDF';

  @override
  String get statisticsPrintAverage => 'Média';

  @override
  String get statisticsPrintYes => 'Sim';

  @override
  String get statisticsPrintNo => 'Não';

  @override
  String get emptyCardsTitle => 'Cartões Vazios';

  @override
  String get emptyCardsNotFound => 'Não há cartões vazios.';

  @override
  String get emptyCardsDelete => 'Excluir Cartões Vazios';

  @override
  String get emptyCardsDeleting => 'Excluindo...';
}

/// The translations for Portuguese, as used in Portugal (`pt_PT`).
class AppLocalizationsPtPt extends AppLocalizationsPt {
  AppLocalizationsPtPt() : super('pt_PT');

  @override
  String get reviewerBack => 'Anterior';

  @override
  String get tryAgain => 'Try again';

  @override
  String get collectionOpenFailed => 'Coleção não aberta';

  @override
  String get collectionDefaultDeck => 'Padrão';

  @override
  String get collectionBasicReversed => 'Básico (e ficha invertida)';

  @override
  String get collectionBasicOptionalReversed =>
      'Básico (ficha invertida opcional)';

  @override
  String get collectionCloze => 'Omissão de Palavras';

  @override
  String get collectionFront => 'Frente';

  @override
  String get collectionBack => 'Verso';

  @override
  String get collectionAddReverse => 'Adicionar invertido';

  @override
  String get collectionCardOne => 'Ficha 1';

  @override
  String get collectionCardTwo => 'Ficha 2';

  @override
  String get collectionImageOcclusion => 'Oclusão de imagem';

  @override
  String get collectionHeader => 'Cabeçalho';

  @override
  String get collectionToggleMasks => 'Activar/Desactivar \"Máscaras\"';

  @override
  String get preferencesTitle => 'Preferências';

  @override
  String get preferencesGeneral => 'Geral';

  @override
  String get preferencesTheme => 'Tema';

  @override
  String get preferencesThemeLight => 'Claro';

  @override
  String get preferencesThemeDark => 'Escuro';

  @override
  String get preferencesLanguage => 'Idioma';

  @override
  String get preferencesLanguageSystem => 'Idioma do Sistema';

  @override
  String get preferencesAccessibility => 'Acessibilidade';

  @override
  String get preferencesBrowser => 'Explorador de fichas';

  @override
  String get preferencesBrowserFontSize =>
      'Escala do texto no Explorador de Fichas';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Mostrar nome de ficheiros no explorador';

  @override
  String get preferencesControls => 'Controlos';

  @override
  String get preferencesGestures => 'Ativar gestos';

  @override
  String get preferencesGesturesSummary =>
      'Atribuir gestos a ações tais como responder e editar fichas.';

  @override
  String get preferencesReviewer => 'Ecrã de estudo';

  @override
  String get preferencesHideHardAndEasy =>
      'Esconder os botões \'Fácil\' e \'Difícil\'.';

  @override
  String get preferencesCenterVertically => 'Alinhar ao centro';

  @override
  String get preferencesAnswerButtonPosition =>
      'Posição dos botões de resposta';

  @override
  String get preferencesPositionTop => 'Em cima';

  @override
  String get preferencesPositionBottom => 'Em baixo';

  @override
  String get preferencesPositionHidden => 'Nenhum';

  @override
  String get preferencesCornerGestures => 'Toque de 9 pontos';

  @override
  String get preferencesCornerGesturesSummary =>
      'Permitir gestos de toque nos cantos da tela';

  @override
  String get preferencesSwipeSensitivity => 'Sensibilidade dos gestos';

  @override
  String get preferencesDoubleTapTimeout =>
      'Intervalo de tempo para o duplo toque';

  @override
  String get profiles => 'utilizadores';

  @override
  String get add => 'Adicionar';

  @override
  String get deckPickerAdd => 'Adicionar';

  @override
  String get save => 'Guardar';

  @override
  String get cardTemplateEditorTitle => 'Tipos de ficha';

  @override
  String get cardTemplate => 'modelo';

  @override
  String get cardTemplateFrontTab => 'Questão';

  @override
  String get cardTemplateBackTab => 'Resposta';

  @override
  String get cardTemplateStylingTab => 'Estilo';

  @override
  String get cardTemplateInsertField => 'Inserir campo';

  @override
  String get cardTemplateQuestion => 'Modelo da Frente';

  @override
  String get cardTemplateAnswer => 'Modelo do Verso';

  @override
  String get cardTemplateCss => 'Estilo';

  @override
  String get cardTemplateSaved => 'Alterações guardadas.';

  @override
  String get cardTemplateDiscardTitle => 'Descartar alterações?';

  @override
  String get discardChanges => 'Descartar';

  @override
  String get editCardTemplates => 'Editar fichas';

  @override
  String get cancel => 'Cancelar';

  @override
  String get deckPickerCancel => 'Cancelar';

  @override
  String get rename => 'Renomear';

  @override
  String get close => 'Fechar';

  @override
  String get deckPickerTitle => 'Baralhos';

  @override
  String get deckPickerSyncAccount => 'Conta de sincronização';

  @override
  String get openDecks => 'Baralhos';

  @override
  String get searchDecks => 'Procurar baralhos';

  @override
  String get closeSearch => 'Fechar';

  @override
  String get checkDatabase => 'Verificar Base de Dados';

  @override
  String get databaseCheckProgressTitle => 'Verificar Base de Dados';

  @override
  String get databaseCheckStageIntegrity => 'A verificar colecção...';

  @override
  String get databaseCheckStageCards => 'A verificar fichas...';

  @override
  String get databaseCheckStageNotes => 'A verificar notas...';

  @override
  String get databaseCheckStageHistory => 'A verificar histórico...';

  @override
  String get databaseCheckRebuilt => 'Banco de dados reconstruído e otimizado.';

  @override
  String get databaseCheckCorrupt =>
      'A coleção está corrompida. Por favor, veja o manual.';

  @override
  String databaseCheckCardPropertiesFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichas com propriedades inválidas foram reparadas.',
      one: '$count ficha com propriedades inválidas foi reparada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichas com a nota em falta eliminadas.',
      one: '$count ficha com a nota em falta eliminada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrigidos $count baralhos em falta.',
      one: 'Corrigido $count baralho em falta.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrigidas $count notas com o número de campos errado.',
      one: 'Corrigida $count nota com o número de campos errado.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDuplicateCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apagadas $count fichas com modelo duplicado.',
      one: 'Apagada $count ficha com modelo duplicado.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichas com o modelo em falta eliminadas.',
      one: '$count ficha com o modelo em falta eliminada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Corrigidas $count entradas de revisão com propriedades inválidas.',
      one: 'Corrigida $count entrada de revisão com propriedades inválidas.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrigidas $count notas com caracteres utf8 inválidos.',
      one: 'Corrigida $count nota com caracteres utf8 inválidos.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corrigidos $count objectos com datas futuras.',
      one: 'Corrigido $count objecto com datas futuras.',
    );
    return '$_temp0';
  }

  @override
  String get statisticsDecks => 'Baralhos';

  @override
  String get study => 'Estudar';

  @override
  String get newCards => 'Nova';

  @override
  String get learningCards => 'Aprendizagem';

  @override
  String get reviewCards => 'Pendentes';

  @override
  String get addSharedDeck => 'Obter baralhos partilhados';

  @override
  String get createDeck => 'Criar Baralho';

  @override
  String get createFilteredDeck => 'Criar baralho filtrado';

  @override
  String get create => 'Criar';

  @override
  String get newDeckName => 'Novo nome:';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Mais antiga data do primeiro estudo';

  @override
  String get filteredDeckOrderRandom => 'Aleatório';

  @override
  String get filteredDeckOrderIntervalsAscending =>
      'Mais próximos a estudar/rever';

  @override
  String get filteredDeckOrderIntervalsDescending =>
      'Mais distantes a estudar/revisar';

  @override
  String get filteredDeckOrderLapses => 'Mais respostas erradas';

  @override
  String get filteredDeckOrderAdded => 'Criados há mais tempo';

  @override
  String get filteredDeckOrderDue => 'Pendentes';

  @override
  String get filteredDeckOrderReverseAdded => 'Criados há menos tempo';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Facilidade em relembrar ascendente';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Facilidade em relembrar descendente';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Atrasos relativos';

  @override
  String get filter => 'Filtro';

  @override
  String get search => 'Procurar';

  @override
  String get limitTo => 'Limitar a';

  @override
  String get cardsSelectedBy => 'fichas seleccionadas por';

  @override
  String get orderAdded => 'Criados há mais tempo';

  @override
  String get orderDue => 'Revisões mais próximas';

  @override
  String get orderRandom => 'Aleatório';

  @override
  String get enableSecondFilter => 'Activar segundo filtro';

  @override
  String get secondSearch => 'Filtro 2';

  @override
  String get secondLimit => 'Limitar a';

  @override
  String get options => 'Opções';

  @override
  String get rescheduleCards =>
      'Re-agendar fichas com base nas minhas respostas neste baralho';

  @override
  String get createEvenIfEmpty =>
      'Criar/Actualizar o baralho, mesmo que este esteja vazio';

  @override
  String get build => 'Criar';

  @override
  String get addCard => 'Adicionar Nota';

  @override
  String get browseCards => 'Explorar fichas';

  @override
  String get rebuildFilteredDeck => 'Recriar';

  @override
  String get renameDeck => 'Renomear Baralho';

  @override
  String get createSubdeck => 'Criar sub-baralho';

  @override
  String get deckOptions => 'Opções de Baralho';

  @override
  String get deckOptionsNewLimit => 'Novas fichas/dia';

  @override
  String get deckOptionsReviewLimit => 'Revisões máximas/dia';

  @override
  String get deckOptionsNewDeckLimit => 'Novas fichas/dia';

  @override
  String get deckOptionsReviewDeckLimit => 'Revisões máximas/dia';

  @override
  String get deckOptionsNewTodayLimit => 'Novas fichas/dia';

  @override
  String get deckOptionsReviewTodayLimit => 'Revisões máximas/dia';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Fichas novas ignoram o limite de revisões';

  @override
  String get deckOptionsApplyAllParentLimits => 'Limites herdados do topo';

  @override
  String get deckOptionsLearningStepsTitle => 'Etapas de Aprendizagem';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Um ou mais intervalos, separados por espaços. O primeiro intervalo será utilizado quando pressiona o botão `Novamente` numa ficha nova, e, por defeito, é 1 minuto.\nO botão `Bom` passa a ficha à próxima etapa, que é, por defeito, passados 10 minutos.\nDepois de completas todas as etapas, a ficha passa a ser uma ficha a rever, e aparecerá num dia diferente. A unidade dos intervalos é, normalmente, minutos (e.g. `1min`) ou dias (e.g. `2d`), mas horas (e.g. `1h`) e segundos (e.g. `30s`) também são suportados.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Repetir \'Bom\' em';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Intervalo fácil';

  @override
  String get deckOptionsBurySiblingsTitle => 'Adiamentos';

  @override
  String get deckOptionsBuryNew => 'Adiar fichas novas relacionadas';

  @override
  String get deckOptionsBuryNewDescription =>
      'Ocultar fichas relacionadas até ao dia seguinte';

  @override
  String get deckOptionsBuryReviews => 'Adiar fichas a rever relacionadas';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Ocultar revisões relacionadas até o próximo dia';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Adiar fichas relacionadas em aprendizagem';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Se as fichas em fase de aprendizagem associadas à mesma nota, com intervalos\nsuperiores a 1 dia, devem ser adiadas para o próximo dia.';

  @override
  String get deckOptionsAudioTitle => 'Áudio';

  @override
  String get deckOptionsDisableAutoplay =>
      'Não reproduzir áudio automacticamente';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Quando activado, o Anki não reproduzirá o áudio automacticamente.\nEste pode ser reproduzido ao tocar no ícone do áudio, ou utilizando o botão Reprod..';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Passar a pergunta à frente aquando da repetição da resposta';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Se o áudio da pergunta deve ou não ser reproduzido aquando da da utilização do botão Reprod. enquanto vê o lado da resposta.';

  @override
  String get deckOptionsTimerTitle => 'Temporizadores';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Número máximo de segundos para responder';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'O número máximo de segundos contabilizados por revisão. Se uma resposta\nexceder este tempo (porque, por exemplo se afastou do ecrã por alguma razão),\no tempo considerado será o do limite.';

  @override
  String get deckOptionsShowAnswerTimer => 'Mostrar cronómetro de resposta';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Mostrar um temporizador para cada revisão, na página de estudo.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Parar temporizador aquando da resposta';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Se o temporizador deve parar quando a resposta é revelada.\nIsto não afecta as estatísticas.';

  @override
  String get deckOptionsLapsesTitle => 'respostas erradas';

  @override
  String get deckOptionsRelearningSteps => 'Etapas de reaprendizagem';

  @override
  String get deckOptionsMinimumLapseInterval => 'Intervalo mínimo';

  @override
  String get deckOptionsLeechThreshold => 'Limite de sanguessuga';

  @override
  String get deckOptionsLeechAction => 'Ação de sanguessuga';

  @override
  String get deckOptionsLeechSuspendCard => 'Suspender ficha';

  @override
  String get deckOptionsLeechTagOnly => 'Somente Etiquetas';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'O intervalo mínimo deve ser pelo menos tão longo quanto a sua última etapa de reaprendizagem.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Ordem de inserção';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Sequencial (as mais antigas primeiro)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Aleatória';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Com a versão 3 do agendador, é melhor deixar isto em sequencial, e ajustar antes a ordem de recolha para as novas fichas.';

  @override
  String get deckOptionsEasyDaysTitle => 'Dias Fáceis';

  @override
  String get deckOptionsEasyDayMonday => 'Seg';

  @override
  String get deckOptionsEasyDayTuesday => 'Ter';

  @override
  String get deckOptionsEasyDayWednesday => 'Qua';

  @override
  String get deckOptionsEasyDayThursday => 'Qui';

  @override
  String get deckOptionsEasyDayFriday => 'Sex';

  @override
  String get deckOptionsEasyDaySaturday => 'Sáb';

  @override
  String get deckOptionsEasyDaySunday => 'Dom';

  @override
  String get deckOptionsEasyDayMinimum => 'Mínimo';

  @override
  String get deckOptionsEasyDayReduced => 'Reduzido';

  @override
  String get deckOptionsFsrsPresetTab => 'Predefinição';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Este baralho';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimizar todos os modelos';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => 'Optimizar todos os modelos';

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews revisões',
      one: '$reviews revisão',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Repetir';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Cancelar';

  @override
  String get deckQuestionAction => 'Acção da pergunta';

  @override
  String get deckAnswerAction => 'Acção da resposta';

  @override
  String get deckSecondsToShowQuestion =>
      'Número de segundos para mostrar a pergunta';

  @override
  String get deckSecondsToShowAnswer =>
      'O número de segundos para mostrar a resposta';

  @override
  String get deckAutoAdvanceShowAnswer => 'Mostrar resposta';

  @override
  String get deckAutoAdvanceShowReminder => 'Mostrar Lembrete';

  @override
  String get deckAutoAdvanceBuryCard => 'Ocultar ficha';

  @override
  String get deckOptionsDiscardTitle => 'Descartar alterações?';

  @override
  String get deckOptionsDiscard => 'Descartar';

  @override
  String get customStudy => 'Estudo Personalizado';

  @override
  String get exportDeck => 'Exportar baralho';

  @override
  String get exportDialogTitle => 'Exportar baralho';

  @override
  String get exportFormat => 'Formato a exportar';

  @override
  String get exportScope => 'Baralhos';

  @override
  String get allDecks => 'Todos os Baralhos';

  @override
  String get exportCollection => 'Pacote de coleção de Anki';

  @override
  String get exportApkg => 'Pacote Anki Baralho';

  @override
  String get exportNotes => 'Notas em Texto Puro';

  @override
  String get exportCards => 'Fichas em texto simples';

  @override
  String get export => 'Exportar';

  @override
  String get importDeck => 'Importar';

  @override
  String get exportReadyTitle => 'Exportação pronta';

  @override
  String get exportSave => 'Guardar';

  @override
  String get exportShare => 'Partilhar';

  @override
  String get includeScheduling => 'Incluir informações de agendamento';

  @override
  String get includeDeckConfigs => 'Incluir os modelos dos baralhos';

  @override
  String get includeMedia => 'Incluir média';

  @override
  String get includeTags => 'Incluir etiquetas';

  @override
  String get includeDeckName => 'Incluir o nome do baralho';

  @override
  String get unbury => 'Cancelar Adiamento/Suspensão';

  @override
  String get createShortcut => 'Criar atalho';

  @override
  String get deckShortcutUnsupported =>
      'O seu ecrã de início não permite que o AnkiDroid adicione atalhos.';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Erro ao adicionar atalho: $error';
  }

  @override
  String get editDeckDescription => 'Editar descrição';

  @override
  String get deckDescriptionLabel => 'Descrição';

  @override
  String get deckDescriptionDiscardTitle => 'Descartar alterações?';

  @override
  String get deckDescriptionDiscardMessage => 'Descartar alterações?';

  @override
  String get deckDescriptionDiscard => 'Descartar';

  @override
  String get deleteDeck => 'Eliminar baralho';

  @override
  String get browserSearchHint => 'Procurar';

  @override
  String get browserManageColumns => 'Gerir colunas';

  @override
  String get browserColumnOptions => 'Gerir colunas';

  @override
  String get browserRemoveColumn => 'Excluir coluna';

  @override
  String get browserHistoryAllCards => 'Todas as fichas';

  @override
  String get browserHistoryClear => 'Apagar histórico';

  @override
  String get browserAllDecks => 'Coleção inteira';

  @override
  String get browserFilterDecks => 'Baralhos';

  @override
  String get browserFilterNoteTypes => 'Tipos de Nota';

  @override
  String get browserFilterTags => 'Etiquetas';

  @override
  String get browserFilterFlags => 'Bandeiras';

  @override
  String get browserFilterCardStates => 'Estado da Ficha';

  @override
  String get browserFilterFlagNone => 'Sem Bandeira';

  @override
  String get browserFilterFlagRed => 'Vermelha';

  @override
  String get browserFilterFlagOrange => 'Laranja';

  @override
  String get browserFilterFlagGreen => 'Verde';

  @override
  String get browserFilterFlagBlue => 'Azul';

  @override
  String get browserFilterFlagPink => 'Rosa';

  @override
  String get browserFilterFlagTurquoise => 'Turquesa';

  @override
  String get browserFilterFlagPurple => 'Roxa';

  @override
  String get browserFilterCardStateNew => 'Nova';

  @override
  String get browserFilterCardStateLearning => 'Aprendizagem';

  @override
  String get browserFilterCardStateReview => 'Revisão';

  @override
  String get browserFilterCardStateBuried => 'Ocultas';

  @override
  String get browserFilterCardStateSuspended => 'Suspenso';

  @override
  String get browserSaveSearch => 'Guardar procura';

  @override
  String get browserSavedSearches => 'Minhas procuras';

  @override
  String get browserSavedSearchName => 'Nome para a procura atual';

  @override
  String get browserSavedSearchDuplicate => 'Nome já existe';

  @override
  String get browserColumnQuestion => 'Questão';

  @override
  String get browserColumnAnswer => 'Resposta';

  @override
  String get browserColumnSortField => 'Classificar Campo';

  @override
  String get browserColumnDeck => 'Baralho';

  @override
  String get browserColumnTags => 'Etiquetas';

  @override
  String get browserColumnCards => 'Fichas';

  @override
  String get browserColumnCardType => 'Tipo de ficha';

  @override
  String get browserColumnNoteType => 'Tipo de Nota';

  @override
  String get browserColumnDue => 'Pendentes';

  @override
  String get browserColumnEase => 'Dificuldade';

  @override
  String get browserColumnAverageEase => 'Dificuldade média';

  @override
  String get browserColumnCardModified => 'Alterado';

  @override
  String get browserColumnCreated => 'Criado';

  @override
  String get browserColumnNoteModified => 'Editado';

  @override
  String get browserColumnInterval => 'Intervalo';

  @override
  String get browserColumnAverageInterval => 'Intervalo médio';

  @override
  String get browserColumnLapses => 'Erros';

  @override
  String get browserColumnReviews => 'Revisões';

  @override
  String get browserColumnFsrsDifficulty => 'Dificuldade';

  @override
  String get browserColumnFsrsRetrievability => 'Facilidade em Relembrar';

  @override
  String get browserColumnFsrsStability => 'Estabilidade';

  @override
  String get browserColumnOriginalPosition => 'Posição';

  @override
  String get browserDueFiltered => '(filtrado)';

  @override
  String get browserNew => 'Nova';

  @override
  String browserDueNew(int count) {
    return 'Nova n° $count';
  }

  @override
  String get browserLearning => '(estudando)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount segundo';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count segundos',
      one: '$count segundo',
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
      other: '$count minutos',
      one: '$count minuto',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount hora';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count horas',
      one: '$count hora',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount dia';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count dias',
      one: '$count dia',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mês';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count meses',
      one: '$count mês',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount ano';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count anos',
      one: '$count ano',
    );
    return '$_temp0';
  }

  @override
  String get browserMode => 'Alternar entre Fichas e Notas';

  @override
  String get browserModeCards => 'Fichas';

  @override
  String get browserModeNotes => 'Notas';

  @override
  String get reviewerTitle => 'Estudar';

  @override
  String get reviewerShowAnswer => 'Mostrar resposta';

  @override
  String get reviewerRecordVoice => 'Gravar';

  @override
  String get reviewerStopVoiceRecording => 'Interromper';

  @override
  String get reviewerReplayVoice => 'Reproduzir';

  @override
  String get reviewerAgain => 'Novamente';

  @override
  String get reviewerHard => 'Difícil';

  @override
  String get reviewerGood => 'Bom';

  @override
  String get reviewerEasy => 'Fácil';

  @override
  String get reviewerTimeboxTitle => 'Limite de Tempo Atingido';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps fichas estudadas em $duration',
      one: '$reps ficha estudada em $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '$minutes minuto',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Continuar';

  @override
  String get reviewerTimeboxFinish => 'Terminar';

  @override
  String get browserPreviewMark => 'Marcar/Desmarcar';

  @override
  String get browserPreviewFlag => 'Bandeira';

  @override
  String get browserPreviewEdit => 'Editar nota';

  @override
  String get browserPreviewFlagNone => 'Sem Bandeira';

  @override
  String get browserPreviewPrevious => 'Anterior';

  @override
  String get browserPreviewNext => 'Próxima';

  @override
  String get browserPreviewShowAnswer => 'Mostrar resposta';

  @override
  String get browserPreviewBackSideOnly => 'Activar/desactivar apenas o verso';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current de $total';
  }

  @override
  String get browserPreview => 'Pré-visualizar';

  @override
  String get browserEdit => 'Editar';

  @override
  String browserCollectionOperationUndone(String action) {
    return '$action anulado/a';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Anular $action';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action anulado/a';
  }

  @override
  String get browserUndoBulkAction => 'Anular';

  @override
  String get browserRedoBulkAction => 'Refazer';

  @override
  String get browserSuspend => 'Suspenso';

  @override
  String get browserBury => 'Ocultar';

  @override
  String get browserDelete => 'Eliminar';

  @override
  String get browserSort => 'Escolher a ordem de exibição';

  @override
  String get browserSortActiveSection => 'Activas';

  @override
  String get browserSortOtherSection => 'Disponíveis';

  @override
  String get noteEditorTitle => 'Editar nota';

  @override
  String get noteEditorAddTitle => 'Adicionar nota';

  @override
  String get noteEditorSaving => 'A guardar nota';

  @override
  String get noteEditorManageTypes => 'Gerir tipos de nota';

  @override
  String get noteEditorTags => 'Etiquetas';

  @override
  String get noteEditorEditTags => 'Editar etiquetas';

  @override
  String get noteEditorAddTag => 'Adicionar etiqueta';

  @override
  String get noteEditorFilterTags => 'Filtrar etiquetas';

  @override
  String get noteEditorDeck => 'Baralho';

  @override
  String get noteEditorChooseDeck => 'Seleccionar Baralho';

  @override
  String get noteEditorFilterDecks => 'Procurar baralhos';

  @override
  String get noteEditorFirstFieldEmpty => 'O primeiro campo está vazio.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Omissões só funcionam em notas do tipo Omissão';

  @override
  String get noteEditorFieldNotCloze =>
      'Omissões só podem ser usadas em campos que usem o filtro \'omissão\'. Normalmente, este é o primeiro campo.';

  @override
  String get done => 'Concluída';

  @override
  String get deletingDeck => 'A eliminar o baralho…';

  @override
  String get undoDeckDeletion => 'Anular';

  @override
  String get redoDeckDeletion => 'Refazer';

  @override
  String get undoDeckUnbury => 'Anular';

  @override
  String get redoDeckUnbury => 'Refazer';

  @override
  String get customStudyCardStateOrTag =>
      'Estudar pelo estado da ficha ou etiqueta';

  @override
  String get customStudyNewCardsOnly => 'Somente fichas novas';

  @override
  String get customStudyDueCardsOnly => 'Apenas fichas pendentes';

  @override
  String get customStudyReviewCardsRandom =>
      'Todas as fichas por rever ordenadas aleatoriamente';

  @override
  String get customStudyAllCardsRandom =>
      'Fichas ordenadas aleatoriamente (não reagendar)';

  @override
  String get reviewAhead => 'Antecipar a revisão';

  @override
  String get reviewAheadDays => 'Antecipar a revisão dos próximos';

  @override
  String get forgottenCards => 'Rever as fichas esquecidas';

  @override
  String get forgottenCardsDays =>
      'Rever as fichas esquecidas no/a(s) último/a(s)';

  @override
  String get previewNewCards => 'Pré-visualizar fichas novas';

  @override
  String get previewNewCardsDays =>
      'Pré-visualizar fichas novas criadas no/a(s) último/a(s)';

  @override
  String get increaseTodaysNewLimit =>
      'Aumentar o limite de fichas novas para hoje';

  @override
  String get increaseTodaysReviewLimit =>
      'Aumentar o limite de fichas a rever hoje';

  @override
  String availableNewCards(String countString) {
    return 'Novas fichas disponíveis: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Fichas por rever disponíveis: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count em sub-baralhos)';
  }

  @override
  String get ok => 'ACEITAR';

  @override
  String get deckPickerOk => 'ACEITAR';

  @override
  String get customStudyNoCards =>
      'Nenhuma ficha corresponde aos seus critérios.';

  @override
  String get day => 'dia';

  @override
  String get days => 'dias';

  @override
  String get fsrsSimulatorMaxInterval => 'Intervalo máximo';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Fichas novas ignoram o limite de revisões';

  @override
  String get fsrsSimulatorLeechThreshold => 'Limite de sanguessuga';

  @override
  String get fsrsSimulatorEasyDays => 'Dias Fáceis';

  @override
  String get fsrsSimulatorRetentionAxis => 'Retenção Real';

  @override
  String get fsrsSimulatorReviewOrder => 'Ordem das revisões';

  @override
  String get fsrsReviewOrderDay => 'Data de revisão, depois aleatória';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Data de revisão, depois baralho';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Baralho, depois data de revisão';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervalos crescentes';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervalos decrescentes';

  @override
  String get fsrsReviewOrderEaseAscending => 'Aumentando a facilidade';

  @override
  String get fsrsReviewOrderEaseDescending => 'Diminuindo a facilidade';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Facilidade em relembrar ascendente';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Facilidade em relembrar descendente';

  @override
  String get fsrsReviewOrderRandom => 'Aleatória';

  @override
  String get deckOptionsDisplayOrderTitle => 'Ordem de exibição';

  @override
  String get deckOptionsNewGatherPriority =>
      'Ordem de recolha para novas fichas';

  @override
  String get deckOptionsGatherDeck => 'Baralho';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Baralho, depois notas aleatórias';

  @override
  String get deckOptionsGatherLowestPosition => 'Crescente';

  @override
  String get deckOptionsGatherHighestPosition => 'Descendente';

  @override
  String get deckOptionsGatherRandomNotes => 'Notas aleatórias';

  @override
  String get deckOptionsGatherRandomCards => 'Fichas aleatórias';

  @override
  String get deckOptionsNewCardSortOrder => 'Ordem para fichas novas';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Tipo de ficha, depois ordem obtida';

  @override
  String get deckOptionsSortGather => 'Ordem de recolha';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Tipo de ficha, depois aleatório';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Nota aleatória, depois tipo de ficha';

  @override
  String get deckOptionsSortRandom => 'Aleatória';

  @override
  String get deckOptionsNewReviewMix => 'Ordem novas/revisão';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Ordem de fichas em aprendizagem entre dias/revisão';

  @override
  String get deckOptionsMixWithReviews => 'Misturar com revisões';

  @override
  String get deckOptionsMixAfterReviews => 'Mostrar depois das revisões';

  @override
  String get deckOptionsMixBeforeReviews => 'Mostrar antes das revisões';

  @override
  String get deckOptionsReviewOrder => 'Ordem das revisões';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Data de revisão, depois aleatória';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Data de revisão, depois baralho';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Baralho, depois data de revisão';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervalos crescentes';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervalos decrescentes';

  @override
  String get deckOptionsReviewEaseAscending => 'Aumentando a facilidade';

  @override
  String get deckOptionsReviewEaseDescending => 'Diminuindo a facilidade';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Fichas fáceis primeiro';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Fichas difíceis primeiro';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Facilidade em relembrar ascendente';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Facilidade em relembrar descendente';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Atrasos relativos';

  @override
  String get deckOptionsReviewRandom => 'Aleatória';

  @override
  String get deckOptionsReviewAdded => 'Criados há mais tempo';

  @override
  String get deckOptionsReviewReverseAdded => 'Criados há menos tempo';

  @override
  String get deckOptionsAdvancedTitle => 'Avançadas';

  @override
  String get deckOptionsMaximumInterval => 'Intervalo máximo';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'O número máximo de dias que uma revisão deve aguardar. Quando o número\nde revisões atingiu o limite, `Difícil`, `Bom` e `Fácil` vão todos adicionar o mesmo atraso.\nQuanto menor for este valor, maior será a sua carga.';

  @override
  String get deckOptionsStartingEase => 'Multiplicador de dias';

  @override
  String get deckOptionsStartingEaseDescription =>
      'O multiplicador de facilidade com que as novas fichas começam. Por defeito, o botão `Bom` numa\nficha recém aprendida vai programar a próxima revisão para daí a 2.5x o atraso anterior.';

  @override
  String get deckOptionsEasyBonus => 'Bónus por ser Fácil';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Um multiplicador extra que é aplicado ao intervalo duma ficha quando\nesta é classificada como `Fácil`.';

  @override
  String get deckOptionsIntervalModifier => 'Modificar o intervalo';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Este multiplicador é aplicado a todas as revisões, e pequenos ajustes permitem\nque o Anki seja mais conservador ou mais agressivo no seu planeamento. Por favor\nconsulte o manual antes de alterar esta opção.';

  @override
  String get deckOptionsNewInterval => 'Novo intervalo';

  @override
  String get noteEditorSave => 'Guardar';

  @override
  String get noteEditorCancel => 'Cancelar';

  @override
  String get noteEditorDone => 'Confirmar';

  @override
  String get cardInfoCardSection => 'Ficha';

  @override
  String get cardInfoCardId => 'ID da ficha';

  @override
  String get cardInfoNoteId => 'ID nota';

  @override
  String get cardInfoDeck => 'Baralho';

  @override
  String get cardInfoInterval => 'Intervalo';

  @override
  String get cardInfoReviews => 'Revisões';

  @override
  String get cardInfoLapses => 'Erros';

  @override
  String get cardInfoTags => 'Etiquetas';

  @override
  String get cardInfoAdded => 'Adicionado';

  @override
  String get cardInfoFirstReview => 'Primeira Revisão';

  @override
  String get cardInfoLatestReview => 'Revisão mais recente';

  @override
  String get cardInfoDueDate => 'A rever';

  @override
  String get cardInfoStatsInterval => 'Intervalo';

  @override
  String get cardInfoEase => 'Dificuldade';

  @override
  String get cardInfoStatsReviews => 'Revisões';

  @override
  String get cardInfoStatsLapses => 'Erros';

  @override
  String get cardInfoAverageTime => 'Tempo médio de resposta';

  @override
  String get cardInfoTotalTime => 'Tempo Total';

  @override
  String get cardInfoStatsType => 'Tipo de ficha';

  @override
  String get cardInfoNotetype => 'Tipo de Nota';

  @override
  String get cardInfoRating => 'Classificação';

  @override
  String get mediaCheck => 'Verificação e Mídia';

  @override
  String get mediaCheckLoading => 'A verificar multimédia…';

  @override
  String get mediaCheckConfirmTrash => 'Eliminar média não utilizada?';

  @override
  String get mediaCheckRetry => 'Verificação e Mídia';

  @override
  String get statisticsToday => 'Hoje';

  @override
  String get statisticsYesterday => 'Ontem';

  @override
  String get statisticsEaseGraph => 'Botões de resposta';

  @override
  String get statisticsDifficultyGraph => 'Dificuldade';

  @override
  String get statisticsRetrievabilityGraph => 'Facilidade em Relembrar';

  @override
  String get statisticsStabilityGraph => 'Estabilidade';

  @override
  String get statisticsRangeFilter => 'intervalo';

  @override
  String get statisticsGraphDailyLoad => 'Carga diária';

  @override
  String get statisticsPeriodYesterday => 'Ontem';

  @override
  String get statisticsPeriodWeek => 'Na última semana';

  @override
  String get statisticsPeriodMonth => 'No último mês';

  @override
  String get statisticsPeriodYear => 'No último ano';

  @override
  String get statisticsPeriodAllTime => 'Sempre';

  @override
  String get statisticsTypeLearning => 'Aprendizagem';

  @override
  String get statisticsTypeRelearning => 'Reaprendizagem';

  @override
  String get statisticsTypeYoung => 'Jovem';

  @override
  String get statisticsTypeMature => 'Maduro';

  @override
  String get statisticsTypeFiltered => 'Filtradas';

  @override
  String get statisticsRetentionPassed => 'Certo';

  @override
  String get statisticsRetentionFailed => 'Errado';

  @override
  String get statisticsSavePdf => 'Guardar PDF';

  @override
  String get statisticsPrintAverage => 'Média';

  @override
  String get statisticsPrintYes => 'Sim';

  @override
  String get statisticsPrintNo => 'Não';

  @override
  String get emptyCardsTitle => 'Fichas Vazias';

  @override
  String get emptyCardsNotFound => 'Sem fichas vazias.';

  @override
  String get emptyCardsDelete => 'Eliminar fichas vazias';

  @override
  String get emptyCardsDeleting => 'A eliminar...';
}
