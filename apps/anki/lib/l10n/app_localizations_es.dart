// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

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
  String get collectionDefaultDeck => 'Predeterminado';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Básico (y tarjeta invertida)';

  @override
  String get collectionBasicOptionalReversed =>
      'Básico (tarjeta invertida opcional)';

  @override
  String get collectionCloze => 'Respuesta anidada';

  @override
  String get collectionFront => 'Anverso';

  @override
  String get collectionBack => 'Back';

  @override
  String get collectionAddReverse => 'Añadir reverso';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Reverso Extra';

  @override
  String get collectionComments => 'Comentarios';

  @override
  String get collectionCardOne => 'Tarjeta 1';

  @override
  String get collectionCardTwo => 'Tarjeta 2';

  @override
  String get collectionImageOcclusion => 'Image Occlusion';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Imagen';

  @override
  String get collectionHeader => 'Encabezado';

  @override
  String get collectionToggleMasks => 'Mostrar/esconder las máscaras';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Preferencias';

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
  String get profiles => 'Perfiles';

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
  String get add => 'Añadir';

  @override
  String get deckPickerAdd => 'Añadir';

  @override
  String get save => 'Save';

  @override
  String get cardTemplateEditorTitle => 'Card types';

  @override
  String get cardTemplate => 'Plantilla';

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
  String get cardTemplateQuestion => 'Plantilla del anverso';

  @override
  String get cardTemplateAnswer => 'Plantilla del reverso';

  @override
  String get cardTemplateCss => 'Estilo';

  @override
  String get cardTemplateSaved => 'Cambios guardados.';

  @override
  String get cardTemplateDiscardTitle => '¿Quieres descartar los cambios?';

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
  String get deckPickerTitle => 'Mazos';

  @override
  String get deckPickerSyncAccount => 'Sync account';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Mazos';

  @override
  String get searchDecks => 'Buscar mazos';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Cerrar';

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
  String get checkDatabase => 'Verificar base de datos';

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
  String get databaseCheckProgressTitle => 'Verificar base de datos';

  @override
  String get databaseCheckStageIntegrity => 'Comprobando colección…';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Comprobando tarjetas…';

  @override
  String get databaseCheckStageNotes => 'Comprobando notas…';

  @override
  String get databaseCheckStageHistory => 'Comprobando historial…';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'Base de datos reconstruida y optimizada.';

  @override
  String get databaseCheckCorrupt =>
      'La colección esta corrompida. Por favor, reestablécela desde un respaldo.';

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
      other: '$count tarjetas con propiedades erróneas corregidas.',
      one: '$count tarjeta con propiedades erróneas corregida.',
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
      other: 'Se eliminaron $count tarjetas sin nota.',
      one: 'Se eliminó $count tarjeta sin nota.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se corrigieron $count mazos faltantes.',
      one: 'Se corrigió $count mazo faltante.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarjetas con número erróneo de campos corregidas.',
      one: '$count tarjeta con número erróneo de campos corregida.',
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
      other: 'Se eliminaron $count tarjetas con plantilla duplicada.',
      one: 'Se eliminó $count tarjeta con plantilla duplicada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarjetas sin plantilla eliminadas.',
      one: '$count tarjeta sin plantilla eliminada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se corrigieron $count entradas de revisión con propiedades no válidas.',
      one: 'Se corrigió $count entrada de revisión con propiedades no válidas.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se corrigieron $count notas con caracteres utf8 inválidos.',
      one: 'Se corrigió $count nota con caracteres utf8 inválidos.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se corrigieron $count objetos con marcas de tiempo en el futuro.',
      one: 'Se corrigió $count objeto con marcas de tiempo en el futuro.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Estadísticas';

  @override
  String get statisticsDecks => 'Mazos';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Por favor, utiliza la acción Comprobar base de datos, y luego vuelve a intentarlo.';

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
  String get learningCards => 'Aprendiendo';

  @override
  String get reviewCards => 'Due';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Add shared deck';

  @override
  String get createDeck => 'Crear mazo';

  @override
  String get createFilteredDeck => 'Crear mazo filtrado';

  @override
  String get create => 'Create';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Nuevo nombre:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Mostrar antes las vistas hace más tiempo';

  @override
  String get filteredDeckOrderRandom => 'Aleatorio';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Intervalos crecientes';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Intervalos decrecientes';

  @override
  String get filteredDeckOrderLapses => 'Más veces olvidadas';

  @override
  String get filteredDeckOrderAdded => 'Orden añadido';

  @override
  String get filteredDeckOrderDue => 'Due';

  @override
  String get filteredDeckOrderReverseAdded => 'Últimas añadidas primero';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Recordabilidad ascendente';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Recordabilidad descendente';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Atraso relativo';

  @override
  String get filter => 'Filtrar';

  @override
  String get search => 'Buscar';

  @override
  String get limitTo => 'Limitar a';

  @override
  String get cardsSelectedBy => 'tarjetas seleccionadas por';

  @override
  String get orderAdded => 'Orden añadido';

  @override
  String get orderDue => 'Orden de revisión';

  @override
  String get orderRandom => 'Aleatorio';

  @override
  String get enableSecondFilter => 'Activar el filtro secundario';

  @override
  String get secondSearch => 'Filtro 2';

  @override
  String get secondLimit => 'Limitar a';

  @override
  String get options => 'Options';

  @override
  String get rescheduleCards =>
      'Reprogramar tarjetas en función de mis respuestas en este mazo';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Crear/actualizar este mazo incluso si está vacío';

  @override
  String get build => 'Construir';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Añadir nota';

  @override
  String get browseCards => 'Browse cards';

  @override
  String get rebuildFilteredDeck => 'Reconstruir';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Renombrar mazo';

  @override
  String get createSubdeck => 'Crear submazo';

  @override
  String get deckOptions => 'Opciones del mazo';

  @override
  String get deckOptionsNewLimit => 'Tarjetas nuevas/día';

  @override
  String get deckOptionsReviewLimit => 'Repasos máximos/día';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Tarjetas nuevas/día';

  @override
  String get deckOptionsReviewDeckLimit => 'Repasos máximos/día';

  @override
  String get deckOptionsNewTodayLimit => 'Tarjetas nuevas/día';

  @override
  String get deckOptionsReviewTodayLimit => 'Repasos máximos/día';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Las tarjetas nuevas ignoran el límite de revisión';

  @override
  String get deckOptionsApplyAllParentLimits => 'Límites empiezan desde arriba';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Retención deseada';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Ignorar tarjetas repasadas antes de';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Si la opción es habilitada, tarjetas repasadas antes de la fecha proporcionada serán excluidas cuando optimices los parámetros FSRS.\nEsta opción puede ser útil si importaste los datos de programación de otra persona, o si cambiaste la manera en la que usas los botones de respuesta.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Reprogramar tarjetas tras el cambio';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Dependiendo en tu retención deseada, esto puede resultar en una gran cantidad de tarjetas que tendrás que repasar, asi que no se recomienda si es la primera vez que usas FSRS.\nUsa esta opción con prudencia, ya que añadirá una entrada de repaso a tus tarjetas, y aumentará el tamaño de tu colección.';

  @override
  String get deckOptionsLearningStepsTitle =>
      'Pasos en la etapa de aprendizaje';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Uno o más intervalos, separados por espacios. El primer intervalo, que por\ndefecto es de 1 minuto, será usado cuando usted presione el botón \'Otra vez\'\nen una nueva tarjeta. El botón \'Bien\' avanzará al siguiente paso, que es de\n10 minutos por defecto. Una vez superados todos los pasos, la tarjeta se\nconvertirá en una tarjeta de revisión, y aparecerá en un día diferente. Los intervalos suelen ser minutos (por ejemplo, \'1m\') o días (por ejemplo, \'2d\'), pero también se admiten horas (por ejemplo, \'1h\') y segundos (por ejemplo, \'30s\').';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'El intervalo de graduación debe ser al menos tan largo como el último paso de la etapa de aprendizaje.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Intervalo de graduación';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Intervalo para fácil';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Enterrar';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Los hermanos son otras tarjetas de la misma nota (por ejemplo, tarjetas de adelante/atrás,\nu otras eliminaciones de cloze del mismo texto).\n\nCuando esta opción está desactivada, es posible que se vean varias tarjetas de la misma nota\nen el mismo día. Cuando está activada, Anki automáticamente enterrará a los hermanos,\nocultándolos hasta el próximo día. Esta opción te permite elegir qué tipos de tarjetas pueden\nser enterradas cuando respondes a uno de sus hermanos.\n\nCuando se utiliza el programador V3, las tarjetas de aprendizaje interdía también pueden ser\nenterradas. Las tarjetas de aprendizaje interdía son tarjetas con un paso de aprendizaje actual\nde uno o más días.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsBuryNew =>
      'Enterrar tarjetas hermanas nuevas (de la nota) hasta el día siguiente.';

  @override
  String get deckOptionsBuryNewDescription =>
      'Enterrar tarjetas nuevas relacionadas hasta el día siguiente';

  @override
  String get deckOptionsBuryReviews =>
      'Enterrar tarjetas hermanas (de la nota).';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Enterrar repasos relacionados hasta el día siguiente';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Enterrar a las tarjetas hermanas (de la nota) de aprendizaje entre días.';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Si hay otras tarjetas de `aprendizaje` de la misma nota con intervalo mayor a 1 día\nse retrasará hasta el día siguiente.';

  @override
  String get deckOptionsAudioTitle => 'Audio';

  @override
  String get deckOptionsAudioRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsDisableAutoplay =>
      'No reproducir audio automáticamente';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Cuando está habilitado, Anki no reproducirá audio automáticamente.\nSe puede reproducir manualmente haciendo clic/tocando en un ícono de audio, o usando la acción de reproducción de audio.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Saltar la pregunta al repetir la respuesta';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Si el audio de la pregunta debe incluirse cuando se usa la acción Reproducir mientras se mira el lado de la respuesta de una tarjeta.';

  @override
  String get deckOptionsTimerTitle => 'Temporizador';

  @override
  String get deckOptionsTimerRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Tiempo máximo de respuesta en segundos';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'El número máximo de segundos registrados para una sola revisión. Si la respuesta excede\neste tiempo (por ejemplo cuando sales de la pantalla), el tiempo empleado en la tarjeta se\nregistrará hasta el límite que establezca.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Hacer preguntas breves (cortas, pequeñas) permite que Anki pueda programar sus revisiones de manera más eficiente.';

  @override
  String get deckOptionsShowAnswerTimer => 'Mostrar temporizador de respuesta';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Mostrar un cronómetro en la pantalla de estudio, que muestra el número de segundos que\nte demoras en contestar una tarjeta.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Detener temporizador al responder';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Determina si el temporizador se detiene cuando se muestre la respuesta.\nEsta opción no afecta las estatísticas.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'El intervalo fácil debe ser al menos tan largo como el intervalo de graduación.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Cuando el FSRS está activado, no se recomiendan pasos de 1 día o más.';

  @override
  String get deckOptionsLapsesTitle => 'olvidos';

  @override
  String get deckOptionsRelearningSteps => 'Pasos de reaprendizaje';

  @override
  String get deckOptionsMinimumLapseInterval => 'Intervalo mínimo';

  @override
  String get deckOptionsLeechThreshold => 'Umbral para olvidadas';

  @override
  String get deckOptionsLeechAction => 'Acción para olvidadas';

  @override
  String get deckOptionsLeechSuspendCard => 'Suspender tarjeta';

  @override
  String get deckOptionsLeechTagOnly => 'Solo etiquetar';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Cuando el FSRS está activado, no se recomiendan pasos de 1 día o más.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'El intervalo mínimo debería ser al menos tan largo como el último paso de la etapa de reaprendizaje.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Orden de inserción';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Secuencial (las tarjetas más antiguas primero)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Aleatorio';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Cuando el planificador v3 está habilitado, es mejor mantener seleccionado\nla opción \"Secuencial\" y en su lugar, ajustar el orden de visualización.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Dias fáciles';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Lunes';

  @override
  String get deckOptionsEasyDayTuesday => 'Martes';

  @override
  String get deckOptionsEasyDayWednesday => 'Miércoles';

  @override
  String get deckOptionsEasyDayThursday => 'Jueves';

  @override
  String get deckOptionsEasyDayFriday => 'Viernes';

  @override
  String get deckOptionsEasyDaySaturday => 'Sábado';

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
  String get deckOptionsEasyDaySunday => 'Domingo';

  @override
  String get deckOptionsEasyDayMinimum => 'Mínimo';

  @override
  String get deckOptionsEasyDayReduced => 'Reducido';

  @override
  String get deckOptionsEasyDayNormal => 'Normal';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Al menos un día debería establecerse como  \'Normal\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Los repasos actuales no serán reprogramados a menos que  \'Reprogramar tarjetas tras el cambio\' esté habilitado en los ajustes de FSRS.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Configuración';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Este mazo';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimizar todos los preajustes';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Optimizar todos los preajustes';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Optimizar los parámetros FSRS';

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
    return 'Optimizando preajustes $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews repasos',
      one: '$reviews repaso',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Optimizar los parámetros FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Parámetros FSRS';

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
      'Los parametros FSRS introducidos son inválidos. Deja los campos vacios para usar los parametros por defecto.';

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
      'Parece que los parámetros FSRS son óptimos.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'No se encontraron repasos. Por favor, comprueba que este preajuste sea asignado a los mazos que quieras optimizar (incluyendo sub-mazos) e intentalo de nuevo.';

  @override
  String get deckOptionsFsrsGoodFit => 'The FSRS health check passed.';

  @override
  String get deckOptionsFsrsBadFit =>
      'The FSRS health check suggests a poor fit.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Evaluar';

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
      'No se encontraron repasos. Por favor, comprueba que este preajuste sea asignado a los mazos que quieras optimizar (incluyendo sub-mazos) e intentalo de nuevo.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'No hay suficientes repasos en el historial para ejecutar esta operación.';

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
  String get deckQuestionAction => 'Acción de pregunta';

  @override
  String get deckAnswerAction => 'Acción de respuesta';

  @override
  String get deckSecondsToShowQuestion =>
      'La cantidad de segundos que se mostrará la pregunta';

  @override
  String get deckSecondsToShowAnswer =>
      'La cantidad de segundos que se mostrará la pregunta';

  @override
  String get deckWaitForAudio => 'Esperar al audio';

  @override
  String get deckAutoAdvanceShowAnswer => 'Show answer';

  @override
  String get deckAutoAdvanceShowReminder => 'Mostrar recordatorio';

  @override
  String get deckAutoAdvanceBuryCard => 'Enterrar tarjeta';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Otra Vez';

  @override
  String get deckAutoAdvanceAnswerGood => 'Bien';

  @override
  String get deckAutoAdvanceAnswerHard => 'Difícil';

  @override
  String get deckOptionsDiscardTitle => '¿Quieres descartar los cambios?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Discard';

  @override
  String get customStudy => 'Estudio personalizado';

  @override
  String get exportDeck => 'Export deck';

  @override
  String get exportDialogTitle => 'Export deck';

  @override
  String get exportFormat => 'Formato de exportación';

  @override
  String get exportScope => 'Mazos';

  @override
  String get allDecks => 'Todos los mazos';

  @override
  String get exportCollection => 'Paquete de colección de Anki';

  @override
  String get exportApkg => 'Paquete de mazos Anki';

  @override
  String get exportNotes => 'Notas en texto plano';

  @override
  String get exportCards => 'Tarjetas en texto plano';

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
  String get importInProgress => 'Importando archivo…';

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
  String get includeScheduling => 'Incluir información de programación';

  @override
  String get includeDeckConfigs => 'Incluir las configuraciones del mazo';

  @override
  String get includeMedia => 'Incluir archivos multimedia';

  @override
  String get includeLegacy =>
      'Compatibilidad con versiones anteriores de Anki (archivos más lentos/más grandes)';

  @override
  String get includeHtml => 'Incluir HTML y archivos multimedia';

  @override
  String get includeTags => 'Incluir etiquetas';

  @override
  String get includeDeckName => 'Incluir el nombre del mazo';

  @override
  String get includeNotetypeName => 'Incluir el nombre del tipo de nota';

  @override
  String get includeGuid => 'Incluir el identificador único';

  @override
  String get unbury => 'Desenterrar/Anular la suspensión';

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
  String get deckDescriptionDiscardTitle => '¿Quieres descartar los cambios?';

  @override
  String get deckDescriptionDiscardMessage => '¿Quieres descartar los cambios?';

  @override
  String get deckDescriptionDiscard => 'Discard';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Eliminar mazo';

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
  String get browserAllDecks => 'Colección entera';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Mazos';

  @override
  String get browserFilterNoteTypes => 'Tipos de notas';

  @override
  String get browserFilterTags => 'Tags';

  @override
  String get browserFilterFlags => 'Flags';

  @override
  String get browserFilterCardStates => 'Estado de la tarjeta';

  @override
  String get browserFilterFlagNone => 'Sin marcador';

  @override
  String get browserFilterFlagRed => 'Rojo';

  @override
  String get browserFilterFlagOrange => 'Naranja';

  @override
  String get browserFilterFlagGreen => 'Verde';

  @override
  String get browserFilterFlagBlue => 'Azul';

  @override
  String get browserFilterFlagPink => 'Rosado';

  @override
  String get browserFilterFlagTurquoise => 'Turquesa';

  @override
  String get browserFilterFlagPurple => 'Morado';

  @override
  String get browserFilterCardStateNew => 'New';

  @override
  String get browserFilterCardStateLearning => 'Aprendiendo';

  @override
  String get browserFilterCardStateReview => 'Repasar';

  @override
  String get browserFilterCardStateBuried => 'Enterrados';

  @override
  String get browserFilterCardStateSuspended => 'Suspendidas';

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
  String get browserColumnSortField => 'Campo para ordenar';

  @override
  String get browserColumnDeck => 'Mazo';

  @override
  String get browserColumnTags => 'Tags';

  @override
  String get browserColumnCards => 'Cards';

  @override
  String get browserColumnCardType => 'Tipo de tarjeta';

  @override
  String get browserColumnNoteType => 'Tipo de nota';

  @override
  String get browserColumnDue => 'Due';

  @override
  String get browserColumnEase => 'Facilidad';

  @override
  String get browserColumnAverageEase => 'Facilidad promedio';

  @override
  String get browserColumnCardModified => 'Modificada';

  @override
  String get browserColumnCreated => 'Creada';

  @override
  String get browserColumnNoteModified => 'Editado';

  @override
  String get browserColumnInterval => 'Intervalo';

  @override
  String get browserColumnAverageInterval => 'Intervalo promedio';

  @override
  String get browserColumnLapses => 'Olvidos';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'Dificultad';

  @override
  String get browserColumnFsrsRetrievability => 'Recuperabilidad';

  @override
  String get browserColumnFsrsStability => 'Estabilidad';

  @override
  String get browserColumnOriginalPosition => 'Posición';

  @override
  String get browserDueFiltered => '(filtrada)';

  @override
  String get browserNew => 'New';

  @override
  String browserDueNew(int count) {
    return 'New $count';
  }

  @override
  String get browserLearning => '(aprendizaje)';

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
    return '$amount día';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count días',
      one: '$count día',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mes';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count meses',
      one: '$count mes',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount año';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count años',
      one: '$count año',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Alternar entre mostrar Tarjetas/Notas';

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
  String get reviewerQuestionReminder => 'Tiempo de pregunta transcurrido';

  @override
  String get reviewerAnswerReminder => 'Tiempo de repuesta transcurrido';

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
  String get reviewerTimeboxFinish => 'Finalizar';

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
  String get browserPreviewMark => 'Marcar sí/no';

  @override
  String get browserPreviewFlag => 'Marcador';

  @override
  String get browserPreviewEdit => 'Edit note';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Sin marcador';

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
    return '$action deshecho';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Deshacer $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Rehacer $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action deshecho';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Rehacer $action';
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
  String get browserSuspend => 'Suspender';

  @override
  String get browserBury => 'Enterrar';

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
  String get noteEditorDeck => 'Mazo';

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
  String get noteEditorNoteType => 'Tipo de nota';

  @override
  String get noteEditorChooseDeck => 'Seleccionar mazo';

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
  String get noteEditorFirstFieldEmpty => 'El primer campo está vacío.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Incapaz de añadir: No tapaste ningún elemento, o el primer campo esta vacío.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Cloze deletions will only work on a Cloze note type';

  @override
  String get noteEditorFieldNotCloze =>
      'El anidamiento de una respuesta solo se puede usar en campos que usan el filtro “cloze:”. Este suele ser el primer campo.';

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
      'Estudiar según estado o etiqueta de la tarjeta';

  @override
  String get customStudyNewCardsOnly => 'Sólo tarjetas nuevas';

  @override
  String get customStudyDueCardsOnly => 'Solo tarjetas pendientes';

  @override
  String get customStudyReviewCardsRandom =>
      'Todas las tarjetas en repaso en orden aleatorio';

  @override
  String get customStudyAllCardsRandom =>
      'Todas las tarjetas en orden aleatorio (sin reprogramar)';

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
  String get reviewAhead => 'Repasar por adelantado';

  @override
  String get reviewAheadDays => 'Repasar por adelantado en';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Repasar tarjetas olvidadas';

  @override
  String get forgottenCardsDays => 'Repasar tarjetas olvidadas en los últimos';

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
  String get previewNewCards => 'Previsualizar tarjetas nuevas';

  @override
  String get previewNewCardsDays =>
      'Previsualizar las tarjetas nuevas añadidas en los últimos';

  @override
  String get increaseTodaysNewLimit =>
      'Aumentar el límite de tarjetas nuevas para hoy';

  @override
  String get increaseTodaysReviewLimit =>
      'Aumentar el límite de repasos para hoy';

  @override
  String availableNewCards(String countString) {
    return 'Nuevas tarjetas disponibles: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Tarjetas de revisión disponibles: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count en submazos)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Ninguna tarjeta coincide con los criterios que has indicado.';

  @override
  String get day => 'day';

  @override
  String get days => 'days';

  @override
  String get fsrsSimulatorTitle => 'Simulador FSRS (experimental)';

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
  String get fsrsSimulatorDays => 'Días de simulación';

  @override
  String get fsrsSimulatorExtraCards => 'Tarjetas adicionales a simular';

  @override
  String get fsrsSimulatorDesiredRetention => 'Retención deseada';

  @override
  String get fsrsSimulatorAdvanced => 'Ajustes avanzados';

  @override
  String get fsrsSimulatorMaxInterval => 'Intervalo máximo';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Las tarjetas nuevas ignoran el límite de revisión';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspender sanguijuelas';

  @override
  String get fsrsSimulatorLeechThreshold => 'Umbral para olvidadas';

  @override
  String get fsrsSimulatorSmooth => 'Smooth graph';

  @override
  String get fsrsSimulatorEasyDays => 'Dias fáciles';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simular';

  @override
  String get fsrsSimulatorClearLast => 'Borrar la última simulación';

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
  String get fsrsSimulatorTime => 'Hora/Día de repaso';

  @override
  String get fsrsSimulatorMemorized => 'Memorizado';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Retención actual';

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
  String get fsrsSimulatorReviewOrder => 'Revisar orden de clasificación';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Calcular la retención mínima recomendada';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Calcular la retención mínima recomendada';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteración: $count...';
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
      'Tu retención deseada está por debajo de la óptima. Es recomendado aumentarla.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'No se ha podido determinar una retención minima recomendada.';

  @override
  String get fsrsReviewOrderDay => 'Fecha de revisión, luego aleatorio';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Fecha de revisión, luego mazo';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Mazo, luego fecha de revisión';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervalos ascendentes';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervalos descendentes';

  @override
  String get fsrsReviewOrderEaseAscending => 'Facilidad ascendente';

  @override
  String get fsrsReviewOrderEaseDescending => 'Facilidad descendente';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Recordabilidad ascendente';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Recordabilidad descendente';

  @override
  String get fsrsReviewOrderRandom => 'Aleatorio';

  @override
  String get deckOptionsDisplayOrderTitle => 'Orden de visualización';

  @override
  String get deckOptionsNewGatherPriority =>
      'Nuevo orden de recolección de tarjetas';

  @override
  String get deckOptionsGatherDeck => 'Mazo';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Mazo, luego notas aleatorias';

  @override
  String get deckOptionsGatherLowestPosition => 'Posición ascendente';

  @override
  String get deckOptionsGatherHighestPosition => 'Posición descendente';

  @override
  String get deckOptionsGatherRandomNotes => 'Notas aleatorias';

  @override
  String get deckOptionsGatherRandomCards => 'Tarjeta aleatoria';

  @override
  String get deckOptionsNewCardSortOrder =>
      'Nuevo orden de clasificación de tarjetas';

  @override
  String get deckOptionsSortTemplateThenGather => 'Plantilla de tarjeta';

  @override
  String get deckOptionsSortGather => 'Orden de recolección';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Plantilla de tarjeta, luego aleatoria';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Nota aleatoria, luego plantilla de tarjeta';

  @override
  String get deckOptionsSortRandom => 'Aleatorio';

  @override
  String get deckOptionsNewReviewMix => 'Nuevos/revisiones (orden de estudio)';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Aprendizaje entre días/revisiones (orden de estudio)';

  @override
  String get deckOptionsMixWithReviews =>
      'Mezclar con las tarjetas para revisar';

  @override
  String get deckOptionsMixAfterReviews =>
      'Mostrar después de las tarjetas para revisar';

  @override
  String get deckOptionsMixBeforeReviews =>
      'Mostrar antes de las tarjetas para revisar';

  @override
  String get deckOptionsReviewOrder => 'Revisar orden de clasificación';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Fecha de revisión, luego aleatorio';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Fecha de revisión, luego mazo';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Mazo, luego fecha de revisión';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervalos ascendentes';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervalos descendentes';

  @override
  String get deckOptionsReviewEaseAscending => 'Facilidad ascendente';

  @override
  String get deckOptionsReviewEaseDescending => 'Facilidad descendente';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Tarjetas fáciles primero';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Tarjetas difíciles primero';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Recordabilidad ascendente';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Recordabilidad descendente';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Atraso relativo';

  @override
  String get deckOptionsReviewRandom => 'Aleatorio';

  @override
  String get deckOptionsReviewAdded => 'Orden añadido';

  @override
  String get deckOptionsReviewReverseAdded => 'Últimas añadidas primero';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Advanced';

  @override
  String get deckOptionsAdvancedRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsCustomScheduling => 'Planificación personalizada';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Afecta a toda la colección. ¡Úselo bajo su propio riesgo!';

  @override
  String get deckOptionsMaximumInterval => 'Intervalo máximo';

  @override
  String get deckOptionsHistoricalRetention => 'Retención histórica';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Cuando falte parte de tu historial de repasos, FSRS necesita llenar los huecos. Por defecto, asumirá que cuando hiciste previos repasos, recordaste 90% de la información. Si tu vieja retención era mucho más o mucho menos que 90%, ajustar esta opción permitirá a FSRS a aproximar de una manera mejor los repasos que faltan.\n\nTu historal de repasos puede estar incompleto por una de estas dos razones:\n1. Porque estás usando la opción \'ignorar tarjetas repasadas previamente\'.\n2. Porque eliminaste el historial de repaso para liberar espacio, o importaste información de una aplicación de programación de repetición espaciada (SRS) distinta.\n\nEl segundo caso es bastante inusual, asi que a menos que esté utilizando la primera opción, probablemente no necesite ajustar esta opción.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'El número máximo de días que esperará una tarjeta de revisión. Cuando las revisiones\nhayan alcanzado el límite, `Difícil`, `Buena` y `Fácil` darán el mismo retraso. Cuanto\nmás corto establezca esto, mayor será su carga de trabajo.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'In intervalo máximo de menos de 6 meses no es recomendable.';

  @override
  String get deckOptionsStartingEase => 'Facilidad inicial';

  @override
  String get deckOptionsStartingEaseDescription =>
      'El multiplicador de facilidad con el que comienzan las nuevas tarjetas. De forma\npredeterminada, el botón \'Bien\' en una tarjeta recién aprendida retrasará la\npróxima revisión en 2,5 veces la demora anterior.';

  @override
  String get deckOptionsEasyBonus => 'Bonus para fácil';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Un multiplicador adicional que se aplica al intervalo de revisión de una tarjeta al responder `Fácil`.';

  @override
  String get deckOptionsIntervalModifier => 'Modificador de intervalo';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Este multiplicador se aplica a todas las revisiones y se pueden usar ajustes menores\npara hacer que Anki sea más conservador o agresivo en su planificación. Por favor,\nconsulte el manual antes de cambiar esta opción.';

  @override
  String get deckOptionsHardInterval => 'Intervalo para difícil';

  @override
  String get deckOptionsHardIntervalDescription =>
      'El multiplicador aplicado a un intervalo de revisión al responder \'Difícil\'.';

  @override
  String get deckOptionsNewInterval => 'Intervalo para nuevas';

  @override
  String get deckOptionsNewIntervalDescription =>
      'El multiplicador aplicado a un intervalo de revisión al responder `Otra vez`.';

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
  String get cardInfoCardSection => 'Tarjeta';

  @override
  String get cardInfoCardId => 'ID de tarjeta';

  @override
  String get cardInfoNoteId => 'ID de nota';

  @override
  String get cardInfoDeck => 'Mazo';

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
  String get cardInfoLapses => 'Olvidos';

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
  String get cardInfoAdded => 'Añadidas';

  @override
  String get cardInfoFirstReview => 'Primer repaso';

  @override
  String get cardInfoLatestReview => 'Último repaso';

  @override
  String get cardInfoDueDate => 'Programadas';

  @override
  String get cardInfoStatsInterval => 'Intervalo';

  @override
  String get cardInfoEase => 'Facilidad';

  @override
  String get cardInfoStatsReviews => 'Repasos';

  @override
  String get cardInfoStatsLapses => 'Olvidos';

  @override
  String get cardInfoAverageTime => 'Tiempo de respuesta promedio';

  @override
  String get cardInfoTotalTime => 'Tiempo total';

  @override
  String get cardInfoStatsType => 'Tipo de tarjeta';

  @override
  String get cardInfoNotetype => 'Tipo de nota';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Valoración';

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
  String get mediaCheck => 'Verificar archivos multimedia';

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
  String get mediaCheckDeleteUnused => 'Eliminar no utilizadas';

  @override
  String get mediaCheckConfirmTrash =>
      '¿Eliminar los archivos multimedia sin usar?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Restaurar Eliminadas';

  @override
  String get mediaCheckEmptyTrash => 'Vacíar Papelera';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Etiquetar Faltantes';

  @override
  String get mediaCheckMissingTag => 'falta-multimedia';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Verificar archivos multimedia';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Hoy';

  @override
  String get statisticsYesterday => 'Ayer';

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
  String get statisticsDifficultyGraph => 'Dificultad';

  @override
  String get statisticsRetrievabilityGraph => 'Recuperabilidad';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Estabilidad';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Intervalo';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Carga diaria';

  @override
  String get statisticsGraphBacklog => 'Acumulación';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Ayer';

  @override
  String get statisticsPeriodWeek => 'La semana pasada';

  @override
  String get statisticsPeriodMonth => 'El mes pasado';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'El año pasado';

  @override
  String get statisticsPeriodAllTime => 'Periodo entero';

  @override
  String get statisticsTypeLearning => 'Aprendiendo';

  @override
  String get statisticsTypeRelearning => 'Reaprendiendo';

  @override
  String get statisticsTypeYoung => 'Jóvenes';

  @override
  String get statisticsTypeMature => 'Maduras';

  @override
  String get statisticsTypeFiltered => 'Filtrado';

  @override
  String get statisticsHoursTotal => 'Total';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Acertadas';

  @override
  String get statisticsRetentionFailed => 'Fallidas';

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
  String get statisticsPrintAverage => 'Promedio';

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
  String get emptyCardsTitle => 'Tarjetas vacías';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'No hay tarjetas vacías.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Eliminar tarjetas vacías…';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Eliminando…';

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

/// The translations for Spanish Castilian, as used in Argentina (`es_AR`).
class AppLocalizationsEsAr extends AppLocalizationsEs {
  AppLocalizationsEsAr() : super('es_AR');

  @override
  String get reviewerBack => 'Anterior';

  @override
  String get tryAgain => 'Try again';

  @override
  String get collectionOpenFailed => 'La colección no fue abierta';

  @override
  String get collectionDefaultDeck => 'Predeterminado';

  @override
  String get collectionBasicReversed => 'Básico (y tarjeta invertida)';

  @override
  String get collectionBasicOptionalReversed =>
      'Básico (tarjeta invertida opcional)';

  @override
  String get collectionCloze => 'Respuesta anidada';

  @override
  String get collectionFront => 'Anverso';

  @override
  String get collectionBack => 'Atrás';

  @override
  String get collectionAddReverse => 'Añadir reverso';

  @override
  String get collectionBackExtra => 'Reverso Extra';

  @override
  String get collectionComments => 'Comentarios';

  @override
  String get collectionCardOne => 'Tarjeta 1';

  @override
  String get collectionCardTwo => 'Tarjeta 2';

  @override
  String get collectionImageOcclusion => 'Oclusión de imagen';

  @override
  String get collectionImage => 'Imagen';

  @override
  String get collectionHeader => 'Encabezado';

  @override
  String get collectionToggleMasks => 'Mostrar/esconder las máscaras';

  @override
  String get preferencesTitle => 'Preferencias';

  @override
  String get preferencesTheme => 'Tema';

  @override
  String get preferencesThemeLight => 'Claro';

  @override
  String get preferencesThemeDark => 'Oscuro';

  @override
  String get preferencesLanguage => 'Idioma';

  @override
  String get preferencesLanguageSystem => 'Idioma del sistema';

  @override
  String get preferencesAccessibility => 'Accesibilidad';

  @override
  String get preferencesBrowser => 'Explorador de tarjetas';

  @override
  String get preferencesBrowserFontSize =>
      'Escalado de fuentes del explorador de tarjetas';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Mostrar nombres de archivo en el navegador de tarjetas';

  @override
  String get preferencesControls => 'Controles';

  @override
  String get preferencesGestures => 'Habilitar gestos';

  @override
  String get preferencesGesturesSummary =>
      'Asignar gestos a acciones tales como contestar o editar tarjetas.';

  @override
  String get preferencesReviewer => 'Pantalla de Estudio';

  @override
  String get preferencesShowAnswerButtons => 'Mostrar botones de respuesta';

  @override
  String get preferencesHideHardAndEasy =>
      'Ocultar los botones \"Difícil\" y \"Fácil\"';

  @override
  String get preferencesCenterVertically => 'Alinear al centro';

  @override
  String get preferencesAnswerButtonPosition =>
      'Posición de los botones de respuesta';

  @override
  String get preferencesPositionTop => 'Arriba';

  @override
  String get preferencesPositionBottom => 'Abajo';

  @override
  String get preferencesPositionHidden => 'Ninguno';

  @override
  String get preferencesCornerGestures => 'Toque de 9 puntos';

  @override
  String get preferencesCornerGesturesSummary =>
      'Permitir gestos táctiles en las esquinas de pantalla';

  @override
  String get preferencesSwipeSensitivity => 'Sensibilidad de deslizado';

  @override
  String get preferencesDoubleTapTimeout =>
      'Intervalo de tiempo de doble toque';

  @override
  String get profiles => 'Perfiles';

  @override
  String get addProfile => 'Añadir perfil';

  @override
  String get add => 'Añadir';

  @override
  String get deckPickerAdd => 'Añadir';

  @override
  String get save => 'Guardar';

  @override
  String get cardTemplateEditorTitle => 'Tipos de tarjeta';

  @override
  String get cardTemplate => 'Plantilla';

  @override
  String get cardTemplateFrontTab => 'Pregunta';

  @override
  String get cardTemplateBackTab => 'Respuesta';

  @override
  String get cardTemplateStylingTab => 'Estilo';

  @override
  String get cardTemplateInsertField => 'Insertar campo';

  @override
  String get cardTemplateQuestion => 'Plantilla del anverso';

  @override
  String get cardTemplateAnswer => 'Plantilla del reverso';

  @override
  String get cardTemplateCss => 'Estilo';

  @override
  String get cardTemplateSaved => 'Cambios guardados.';

  @override
  String get cardTemplateDiscardTitle => '¿Quieres descartar los cambios?';

  @override
  String get discardChanges => 'Descartar';

  @override
  String get editCardTemplates => 'Editar tarjetas';

  @override
  String get cancel => 'Cancelar';

  @override
  String get deckPickerCancel => 'Cancelar';

  @override
  String get rename => 'Renombrar';

  @override
  String get close => 'Cerrar';

  @override
  String get deckPickerTitle => 'Mazos';

  @override
  String get deckPickerSyncAccount => 'Cuenta de sincronización';

  @override
  String get openDecks => 'Mazos';

  @override
  String get searchDecks => 'Buscar mazos';

  @override
  String get closeSearch => 'Cerrar';

  @override
  String get addReminder => 'Añadir recordatorio';

  @override
  String get editReminder => 'Editar recordatorio de revisión';

  @override
  String get addDeckReminder => 'Añadir recordatorio';

  @override
  String get addAllDecksReminder => 'Añadir recordatorio';

  @override
  String get checkDatabase => 'Verificar base de datos';

  @override
  String get databaseCheckProgressTitle => 'Verificar base de datos';

  @override
  String get databaseCheckStageIntegrity => 'Comprobando colección…';

  @override
  String get databaseCheckStageCards => 'Comprobando tarjetas…';

  @override
  String get databaseCheckStageNotes => 'Comprobando notas…';

  @override
  String get databaseCheckStageHistory => 'Comprobando historial…';

  @override
  String get databaseCheckRebuilt => 'Base de datos reconstruida y optimizada.';

  @override
  String get databaseCheckCorrupt =>
      'La colección esta corrompida. Por favor, reestablécela desde un respaldo.';

  @override
  String databaseCheckCardPropertiesFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarjetas con propiedades erróneas corregidas.',
      one: '$count tarjeta con propiedades erróneas corregida.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminaron $count tarjetas sin nota.',
      one: 'Se eliminó $count tarjeta sin nota.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se corrigieron $count mazos faltantes.',
      one: 'Se corrigió $count mazo faltante.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarjetas con número erróneo de campos corregidas.',
      one: '$count tarjeta con número erróneo de campos corregida.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDuplicateCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminaron $count tarjetas con plantilla duplicada.',
      one: 'Se eliminó $count tarjeta con plantilla duplicada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarjetas sin plantilla eliminadas.',
      one: '$count tarjeta sin plantilla eliminada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se corrigieron $count entradas de revisión con propiedades no válidas.',
      one: 'Se corrigió $count entrada de revisión con propiedades no válidas.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se corrigieron $count notas con caracteres utf8 inválidos.',
      one: 'Se corrigió $count nota con caracteres utf8 inválidos.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se corrigieron $count objetos con marcas de tiempo en el futuro.',
      one: 'Se corrigió $count objeto con marcas de tiempo en el futuro.',
    );
    return '$_temp0';
  }

  @override
  String get statistics => 'Estadísticas';

  @override
  String get statisticsDecks => 'Mazos';

  @override
  String get browserDatabaseCheckRequired =>
      'Por favor, utiliza la acción Comprobar base de datos, y luego vuelve a intentarlo.';

  @override
  String get study => 'Estudiar';

  @override
  String get newCards => 'Nuevas';

  @override
  String get learningCards => 'Aprendiendo';

  @override
  String get reviewCards => 'Programadas';

  @override
  String get addSharedDeck => 'Obtener mazos compartidos';

  @override
  String get createDeck => 'Crear mazo';

  @override
  String get createFilteredDeck => 'Crear mazo filtrado';

  @override
  String get create => 'Crear';

  @override
  String get newDeckName => 'Nuevo nombre:';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Mostrar antes las vistas hace más tiempo';

  @override
  String get filteredDeckOrderRandom => 'Aleatorio';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Intervalos crecientes';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Intervalos decrecientes';

  @override
  String get filteredDeckOrderLapses => 'Más veces olvidadas';

  @override
  String get filteredDeckOrderAdded => 'Orden añadido';

  @override
  String get filteredDeckOrderDue => 'Programadas';

  @override
  String get filteredDeckOrderReverseAdded => 'Últimas añadidas primero';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Recordabilidad ascendente';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Recordabilidad descendente';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Atraso relativo';

  @override
  String get filter => 'Filtrar';

  @override
  String get search => 'Buscar';

  @override
  String get limitTo => 'Limitar a';

  @override
  String get cardsSelectedBy => 'tarjetas seleccionadas por';

  @override
  String get orderAdded => 'Orden añadido';

  @override
  String get orderDue => 'Orden de revisión';

  @override
  String get orderRandom => 'Aleatorio';

  @override
  String get enableSecondFilter => 'Activar el filtro secundario';

  @override
  String get secondSearch => 'Filtro 2';

  @override
  String get secondLimit => 'Limitar a';

  @override
  String get options => 'Opciones';

  @override
  String get rescheduleCards =>
      'Reprogramar tarjetas en función de mis respuestas en este mazo';

  @override
  String get createEvenIfEmpty =>
      'Crear/actualizar este mazo incluso si está vacío';

  @override
  String get build => 'Construir';

  @override
  String get addCard => 'Añadir nota';

  @override
  String get browseCards => 'Buscar tarjetas';

  @override
  String get rebuildFilteredDeck => 'Reconstruir';

  @override
  String get renameDeck => 'Renombrar mazo';

  @override
  String get createSubdeck => 'Crear submazo';

  @override
  String get deckOptions => 'Opciones del mazo';

  @override
  String get deckOptionsNewLimit => 'Tarjetas nuevas/día';

  @override
  String get deckOptionsReviewLimit => 'Repasos máximos/día';

  @override
  String get deckOptionsNewDeckLimit => 'Tarjetas nuevas/día';

  @override
  String get deckOptionsReviewDeckLimit => 'Repasos máximos/día';

  @override
  String get deckOptionsNewTodayLimit => 'Tarjetas nuevas/día';

  @override
  String get deckOptionsReviewTodayLimit => 'Repasos máximos/día';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Las tarjetas nuevas ignoran el límite de revisión';

  @override
  String get deckOptionsApplyAllParentLimits => 'Límites empiezan desde arriba';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Retención deseada';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Ignorar tarjetas repasadas antes de';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Si la opción es habilitada, tarjetas repasadas antes de la fecha proporcionada serán excluidas cuando optimices los parámetros FSRS.\nEsta opción puede ser útil si importaste los datos de programación de otra persona, o si cambiaste la manera en la que usas los botones de respuesta.';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Reprogramar tarjetas tras el cambio';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Dependiendo en tu retención deseada, esto puede resultar en una gran cantidad de tarjetas que tendrás que repasar, asi que no se recomienda si es la primera vez que usas FSRS.\nUsa esta opción con prudencia, ya que añadirá una entrada de repaso a tus tarjetas, y aumentará el tamaño de tu colección.';

  @override
  String get deckOptionsLearningStepsTitle =>
      'Pasos en la etapa de aprendizaje';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Uno o más intervalos, separados por espacios. El primer intervalo, que por\ndefecto es de 1 minuto, será usado cuando usted presione el botón \'Otra vez\'\nen una nueva tarjeta. El botón \'Bien\' avanzará al siguiente paso, que es de\n10 minutos por defecto. Una vez superados todos los pasos, la tarjeta se\nconvertirá en una tarjeta de revisión, y aparecerá en un día diferente. Los intervalos suelen ser minutos (por ejemplo, \'1m\') o días (por ejemplo, \'2d\'), pero también se admiten horas (por ejemplo, \'1h\') y segundos (por ejemplo, \'30s\').';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'El intervalo de graduación debe ser al menos tan largo como el último paso de la etapa de aprendizaje.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Intervalo de graduación';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Intervalo para fácil';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Enterrar';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Los hermanos son otras tarjetas de la misma nota (por ejemplo, tarjetas de adelante/atrás,\nu otras eliminaciones de cloze del mismo texto).\n\nCuando esta opción está desactivada, es posible que se vean varias tarjetas de la misma nota\nen el mismo día. Cuando está activada, Anki automáticamente enterrará a los hermanos,\nocultándolos hasta el próximo día. Esta opción te permite elegir qué tipos de tarjetas pueden\nser enterradas cuando respondes a uno de sus hermanos.\n\nCuando se utiliza el programador V3, las tarjetas de aprendizaje interdía también pueden ser\nenterradas. Las tarjetas de aprendizaje interdía son tarjetas con un paso de aprendizaje actual\nde uno o más días.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsBuryNew =>
      'Enterrar tarjetas hermanas nuevas (de la nota) hasta el día siguiente.';

  @override
  String get deckOptionsBuryNewDescription =>
      'Enterrar tarjetas nuevas relacionadas hasta el día siguiente';

  @override
  String get deckOptionsBuryReviews =>
      'Enterrar tarjetas hermanas (de la nota).';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Enterrar repasos relacionados hasta el día siguiente';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Enterrar a las tarjetas hermanas (de la nota) de aprendizaje entre días.';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Si hay otras tarjetas de `aprendizaje` de la misma nota con intervalo mayor a 1 día\nse retrasará hasta el día siguiente.';

  @override
  String get deckOptionsAudioRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsDisableAutoplay =>
      'No reproducir audio automáticamente';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Cuando está habilitado, Anki no reproducirá audio automáticamente.\nSe puede reproducir manualmente haciendo clic/tocando en un ícono de audio, o usando la acción de reproducción de audio.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Saltar la pregunta al repetir la respuesta';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Si el audio de la pregunta debe incluirse cuando se usa la acción Reproducir mientras se mira el lado de la respuesta de una tarjeta.';

  @override
  String get deckOptionsTimerTitle => 'Temporizador';

  @override
  String get deckOptionsTimerRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Tiempo máximo de respuesta en segundos';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'El número máximo de segundos registrados para una sola revisión. Si la respuesta excede\neste tiempo (por ejemplo cuando sales de la pantalla), el tiempo empleado en la tarjeta se\nregistrará hasta el límite que establezca.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Hacer preguntas breves (cortas, pequeñas) permite que Anki pueda programar sus revisiones de manera más eficiente.';

  @override
  String get deckOptionsShowAnswerTimer => 'Mostrar temporizador de respuesta';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Mostrar un cronómetro en la pantalla de estudio, que muestra el número de segundos que\nte demoras en contestar una tarjeta.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Detener temporizador al responder';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Determina si el temporizador se detiene cuando se muestre la respuesta.\nEsta opción no afecta las estatísticas.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'El intervalo fácil debe ser al menos tan largo como el intervalo de graduación.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Cuando el FSRS está activado, no se recomiendan pasos de 1 día o más.';

  @override
  String get deckOptionsLapsesTitle => 'olvidos';

  @override
  String get deckOptionsRelearningSteps => 'Pasos de reaprendizaje';

  @override
  String get deckOptionsMinimumLapseInterval => 'Intervalo mínimo';

  @override
  String get deckOptionsLeechThreshold => 'Umbral para olvidadas';

  @override
  String get deckOptionsLeechAction => 'Acción para olvidadas';

  @override
  String get deckOptionsLeechSuspendCard => 'Suspender tarjeta';

  @override
  String get deckOptionsLeechTagOnly => 'Solo etiquetar';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Cuando el FSRS está activado, no se recomiendan pasos de 1 día o más.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'El intervalo mínimo debería ser al menos tan largo como el último paso de la etapa de reaprendizaje.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Orden de inserción';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Secuencial (las tarjetas más antiguas primero)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Aleatorio';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Cuando el planificador v3 está habilitado, es mejor mantener seleccionado\nla opción \"Secuencial\" y en su lugar, ajustar el orden de visualización.';

  @override
  String get deckOptionsEasyDaysTitle => 'Dias fáciles';

  @override
  String get deckOptionsEasyDayMonday => 'Lunes';

  @override
  String get deckOptionsEasyDayTuesday => 'Martes';

  @override
  String get deckOptionsEasyDayWednesday => 'Miércoles';

  @override
  String get deckOptionsEasyDayThursday => 'Jueves';

  @override
  String get deckOptionsEasyDayFriday => 'Viernes';

  @override
  String get deckOptionsEasyDaySaturday => 'Sábado';

  @override
  String get deckOptionsEasyDaySunday => 'Domingo';

  @override
  String get deckOptionsEasyDayMinimum => 'Mínimo';

  @override
  String get deckOptionsEasyDayReduced => 'Reducido';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Al menos un día debería establecerse como  \'Normal\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Los repasos actuales no serán reprogramados a menos que  \'Reprogramar tarjetas tras el cambio\' esté habilitado en los ajustes de FSRS.';

  @override
  String get deckOptionsFsrsPresetTab => 'Configuración';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Este mazo';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimizar todos los preajustes';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Optimizar todos los preajustes';

  @override
  String get deckOptionsFsrsUndoLabel => 'Optimizar los parámetros FSRS';

  @override
  String deckOptionsFsrsPresetProgress(int current, int total) {
    return 'Optimizando preajustes $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews repasos',
      one: '$reviews repaso',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Optimizar los parámetros FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Parámetros FSRS';

  @override
  String get deckOptionsFsrsInvalidValues =>
      'Los parametros FSRS introducidos son inválidos. Deja los campos vacios para usar los parametros por defecto.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Intentar nuevamente';

  @override
  String get deckOptionsFsrsParamsOptimal =>
      'Parece que los parámetros FSRS son óptimos.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'No se encontraron repasos. Por favor, comprueba que este preajuste sea asignado a los mazos que quieras optimizar (incluyendo sub-mazos) e intentalo de nuevo.';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Evaluar';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Cancelar';

  @override
  String get deckOptionsFsrsLegacyNoReviews =>
      'No se encontraron repasos. Por favor, comprueba que este preajuste sea asignado a los mazos que quieras optimizar (incluyendo sub-mazos) e intentalo de nuevo.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'No hay suficientes repasos en el historial para ejecutar esta operación.';

  @override
  String get deckQuestionAction => 'Acción de pregunta';

  @override
  String get deckAnswerAction => 'Acción de respuesta';

  @override
  String get deckSecondsToShowQuestion =>
      'La cantidad de segundos que se mostrará la pregunta';

  @override
  String get deckSecondsToShowAnswer =>
      'La cantidad de segundos que se mostrará la pregunta';

  @override
  String get deckWaitForAudio => 'Esperar al audio';

  @override
  String get deckAutoAdvanceShowAnswer => 'Mostrar respuesta';

  @override
  String get deckAutoAdvanceShowReminder => 'Mostrar recordatorio';

  @override
  String get deckAutoAdvanceBuryCard => 'Enterrar tarjeta';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Otra Vez';

  @override
  String get deckAutoAdvanceAnswerGood => 'Bien';

  @override
  String get deckAutoAdvanceAnswerHard => 'Difícil';

  @override
  String get deckOptionsDiscardTitle => '¿Quieres descartar los cambios?';

  @override
  String get deckOptionsDiscard => 'Desechar';

  @override
  String get customStudy => 'Estudio personalizado';

  @override
  String get exportDeck => 'Exportar mazo';

  @override
  String get exportDialogTitle => 'Exportar mazo';

  @override
  String get exportFormat => 'Formato de exportación';

  @override
  String get exportScope => 'Mazos';

  @override
  String get allDecks => 'Todos los mazos';

  @override
  String get exportCollection => 'Paquete de colección de Anki';

  @override
  String get exportApkg => 'Paquete de mazos Anki';

  @override
  String get exportNotes => 'Notas en texto plano';

  @override
  String get exportCards => 'Tarjetas en texto plano';

  @override
  String get export => 'Exportar';

  @override
  String get importDeck => 'Importar';

  @override
  String get importInProgress => 'Importando archivo…';

  @override
  String get exportReadyTitle => 'Exportación preparada';

  @override
  String get exportSave => 'Guardar';

  @override
  String get exportShare => 'Compartir';

  @override
  String get includeScheduling => 'Incluir información de programación';

  @override
  String get includeDeckConfigs => 'Incluir las configuraciones del mazo';

  @override
  String get includeMedia => 'Incluir archivos multimedia';

  @override
  String get includeLegacy =>
      'Compatibilidad con versiones anteriores de Anki (archivos más lentos/más grandes)';

  @override
  String get includeHtml => 'Incluir HTML y archivos multimedia';

  @override
  String get includeTags => 'Incluir etiquetas';

  @override
  String get includeDeckName => 'Incluir el nombre del mazo';

  @override
  String get includeNotetypeName => 'Incluir el nombre del tipo de nota';

  @override
  String get includeGuid => 'Incluir el identificador único';

  @override
  String get unbury => 'Desenterrar/Anular la suspensión';

  @override
  String get createShortcut => 'Crear acceso directo';

  @override
  String get deckShortcutUnsupported =>
      'Tu pantalla de inicio no permite que AnkiDroid añada accesos directos';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Error al añadir acceso directo: $error';
  }

  @override
  String get editDeckDescription => 'Editar descripción';

  @override
  String get deckDescriptionLabel => 'Descripción';

  @override
  String get deckDescriptionSaved => 'Descripción actualizada';

  @override
  String get deckDescriptionDiscardTitle => '¿Quieres descartar los cambios?';

  @override
  String get deckDescriptionDiscardMessage => '¿Quieres descartar los cambios?';

  @override
  String get deckDescriptionDiscard => 'Desechar';

  @override
  String get deleteDeck => 'Eliminar mazo';

  @override
  String get browserSearchHint => 'Buscar';

  @override
  String get browserManageColumns => 'Administrar columnas';

  @override
  String get browserColumnOptions => 'Administrar columnas';

  @override
  String get browserRemoveColumn => 'Excluir columna';

  @override
  String get browserHistoryAllCards => 'Todas las tarjetas';

  @override
  String get browserHistoryShowMore => 'Mostrar más';

  @override
  String get browserHistoryShowLess => 'Mostrar menos';

  @override
  String get browserHistoryClear => 'Limpiar historial';

  @override
  String get browserAllDecks => 'Colección entera';

  @override
  String get browserFilterDecks => 'Mazos';

  @override
  String get browserFilterNoteTypes => 'Tipos de notas';

  @override
  String get browserFilterTags => 'Etiquetas';

  @override
  String get browserFilterFlags => 'Banderas';

  @override
  String get browserFilterCardStates => 'Estado de la tarjeta';

  @override
  String get browserFilterFlagNone => 'Sin marcador';

  @override
  String get browserFilterFlagRed => 'Rojo';

  @override
  String get browserFilterFlagOrange => 'Naranja';

  @override
  String get browserFilterFlagGreen => 'Verde';

  @override
  String get browserFilterFlagBlue => 'Azul';

  @override
  String get browserFilterFlagPink => 'Rosado';

  @override
  String get browserFilterFlagTurquoise => 'Turquesa';

  @override
  String get browserFilterFlagPurple => 'Morado';

  @override
  String get browserFilterCardStateNew => 'Nuevas';

  @override
  String get browserFilterCardStateLearning => 'Aprendiendo';

  @override
  String get browserFilterCardStateReview => 'Repasar';

  @override
  String get browserFilterCardStateBuried => 'Enterrados';

  @override
  String get browserFilterCardStateSuspended => 'Suspendidas';

  @override
  String get browserSaveSearch => 'Guardar búsqueda';

  @override
  String get browserSavedSearches => 'Mis búsquedas';

  @override
  String get browserSavedSearchName => 'Nombre para la búsqueda actual';

  @override
  String get browserSavedSearchDuplicate => '¡El nombre ya existe!';

  @override
  String get browserColumnQuestion => 'Pregunta';

  @override
  String get browserColumnAnswer => 'Respuesta';

  @override
  String get browserColumnSortField => 'Campo para ordenar';

  @override
  String get browserColumnDeck => 'Mazo';

  @override
  String get browserColumnTags => 'Etiquetas';

  @override
  String get browserColumnCards => 'Tarjetas';

  @override
  String get browserColumnCardType => 'Tipo de tarjeta';

  @override
  String get browserColumnNoteType => 'Tipo de nota';

  @override
  String get browserColumnDue => 'Programadas';

  @override
  String get browserColumnEase => 'Facilidad';

  @override
  String get browserColumnAverageEase => 'Facilidad promedio';

  @override
  String get browserColumnCardModified => 'Modificada';

  @override
  String get browserColumnCreated => 'Creada';

  @override
  String get browserColumnNoteModified => 'Editado';

  @override
  String get browserColumnInterval => 'Intervalo';

  @override
  String get browserColumnAverageInterval => 'Intervalo promedio';

  @override
  String get browserColumnLapses => 'Olvidos';

  @override
  String get browserColumnReviews => 'Reseñas';

  @override
  String get browserColumnFsrsDifficulty => 'Dificultad';

  @override
  String get browserColumnFsrsRetrievability => 'Recuperabilidad';

  @override
  String get browserColumnFsrsStability => 'Estabilidad';

  @override
  String get browserColumnOriginalPosition => 'Posición';

  @override
  String get browserDueFiltered => '(filtrada)';

  @override
  String get browserNew => 'Nuevas';

  @override
  String get browserLearning => '(aprendizaje)';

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
    return '$amount día';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count días',
      one: '$count día',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mes';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count meses',
      one: '$count mes',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount año';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count años',
      one: '$count año',
    );
    return '$_temp0';
  }

  @override
  String get browserMode => 'Alternar entre mostrar Tarjetas/Notas';

  @override
  String get browserModeCards => 'Tarjetas';

  @override
  String get browserModeNotes => 'Notas';

  @override
  String get reviewerTitle => 'Estudiar';

  @override
  String get reviewerQuestionReminder => 'Tiempo de pregunta transcurrido';

  @override
  String get reviewerAnswerReminder => 'Tiempo de repuesta transcurrido';

  @override
  String get reviewerShowAnswer => 'Mostrar respuesta';

  @override
  String get reviewerRecordVoice => 'Grabar';

  @override
  String get reviewerStopVoiceRecording => 'Detener';

  @override
  String get reviewerReplayVoice => 'Reproducir';

  @override
  String get reviewerAgain => 'Otra vez';

  @override
  String get reviewerHard => 'Difícil';

  @override
  String get reviewerGood => 'Bien';

  @override
  String get reviewerEasy => 'Fácil';

  @override
  String get reviewerTimeboxTitle => 'Límite de tiempo alcanzado';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps tarjetas estudiadas en $duration',
      one: '$reps tarjeta estudiada en $duration',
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
  String get reviewerTimeboxFinish => 'Finalizar';

  @override
  String get browserPreviewMark => 'Marcar sí/no';

  @override
  String get browserPreviewFlag => 'Marcador';

  @override
  String get browserPreviewEdit => 'Editar nota';

  @override
  String get browserPreviewFlagNone => 'Sin marcador';

  @override
  String get browserPreviewPrevious => 'Anterior';

  @override
  String get browserPreviewNext => 'Siguiente';

  @override
  String get browserPreviewShowAnswer => 'Mostrar respuesta';

  @override
  String get browserPreviewBackSideOnly =>
      'Activar/desactivar solo la parte trasera';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current de $total';
  }

  @override
  String get browserPreview => 'Vista previa';

  @override
  String get browserEdit => 'Editar';

  @override
  String browserCollectionOperationUndone(String action) {
    return '$action deshecho';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Deshacer $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Rehacer $action';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action deshecho';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Rehacer $action';
  }

  @override
  String get browserUndoBulkAction => 'Deshacer';

  @override
  String get browserRedoBulkAction => 'Volver';

  @override
  String get browserSuspend => 'Suspender';

  @override
  String get browserBury => 'Enterrar';

  @override
  String get browserDelete => 'Eliminar';

  @override
  String get browserSort => 'Elija el orden de presentación';

  @override
  String get browserSortNoOrdering => 'Sin clasificación';

  @override
  String get browserSortActiveSection => 'Activo';

  @override
  String get browserSortOtherSection => 'Disponible';

  @override
  String get browserSortUnavailableSection => 'No disponible';

  @override
  String get browserSortUseField =>
      'El contenido de la tarjeta no puede ser ordenado. Utilice el campo de ordenación';

  @override
  String get browserSortCardsOnly => 'Sólo disponible en el modo tarjetas';

  @override
  String get browserSortNumericAscending => 'De menor a mayor';

  @override
  String get browserSortNumericDescending => 'De mayor a menor';

  @override
  String get browserSortDateAscending => 'Los más antiguos primero';

  @override
  String get browserSortDateDescending => 'Los más nuevos primero';

  @override
  String get noteEditorTitle => 'Editar nota';

  @override
  String get noteEditorAddTitle => 'Añadir nota';

  @override
  String get noteEditorSaving => 'Guardando nota';

  @override
  String get noteEditorSaved => 'Nota guardada';

  @override
  String get noteEditorManageTypes => 'Gestionar tipos de nota';

  @override
  String get noteEditorTags => 'Etiquetas';

  @override
  String get noteEditorEditTags => 'Editar etiquetas';

  @override
  String get noteEditorAddTag => 'Añadir etiqueta';

  @override
  String get noteEditorFilterTags => 'Filtrar etiquetas';

  @override
  String get noteEditorDeck => 'Mazo';

  @override
  String get noteEditorNoteType => 'Tipo de nota';

  @override
  String get noteEditorChooseDeck => 'Seleccionar mazo';

  @override
  String get noteEditorFilterDecks => 'Buscar mazos';

  @override
  String get noteEditorFirstFieldEmpty => 'El primer campo está vacío.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Incapaz de añadir: No tapaste ningún elemento, o el primer campo esta vacío.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Las preguntas anidadas sólo funcionarán en un tipo de nota de Pregunta anidada (Cloze)';

  @override
  String get noteEditorFieldNotCloze =>
      'El anidamiento de una respuesta solo se puede usar en campos que usan el filtro “cloze:”. Este suele ser el primer campo.';

  @override
  String get done => 'Hecho';

  @override
  String get deletingDeck => 'Eliminando mazo…\nPor favor aguarde.';

  @override
  String get undoDeckDeletion => 'Deshacer';

  @override
  String get redoDeckDeletion => 'Volver';

  @override
  String get undoDeckUnbury => 'Deshacer';

  @override
  String get redoDeckUnbury => 'Volver';

  @override
  String get customStudyCardStateOrTag =>
      'Estudiar según estado o etiqueta de la tarjeta';

  @override
  String get customStudyNewCardsOnly => 'Sólo tarjetas nuevas';

  @override
  String get customStudyDueCardsOnly => 'Solo tarjetas pendientes';

  @override
  String get customStudyReviewCardsRandom =>
      'Todas las tarjetas en repaso en orden aleatorio';

  @override
  String get customStudyAllCardsRandom =>
      'Todas las tarjetas en orden aleatorio (sin reprogramar)';

  @override
  String get reviewAhead => 'Repasar por adelantado';

  @override
  String get reviewAheadDays => 'Repasar por adelantado en';

  @override
  String get forgottenCards => 'Repasar tarjetas olvidadas';

  @override
  String get forgottenCardsDays => 'Repasar tarjetas olvidadas en los últimos';

  @override
  String get previewNewCards => 'Previsualizar tarjetas nuevas';

  @override
  String get previewNewCardsDays =>
      'Previsualizar las tarjetas nuevas añadidas en los últimos';

  @override
  String get increaseTodaysNewLimit =>
      'Aumentar el límite de tarjetas nuevas para hoy';

  @override
  String get increaseTodaysReviewLimit =>
      'Aumentar el límite de repasos para hoy';

  @override
  String availableNewCards(String countString) {
    return 'Nuevas tarjetas disponibles: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Tarjetas de revisión disponibles: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count en submazos)';
  }

  @override
  String get customStudyNoCards =>
      'Ninguna tarjeta coincide con los criterios que has indicado.';

  @override
  String get day => 'día';

  @override
  String get days => 'días';

  @override
  String get fsrsSimulatorTitle => 'Simulador FSRS (experimental)';

  @override
  String get fsrsSimulatorDays => 'Días de simulación';

  @override
  String get fsrsSimulatorExtraCards => 'Tarjetas adicionales a simular';

  @override
  String get fsrsSimulatorDesiredRetention => 'Retención deseada';

  @override
  String get fsrsSimulatorAdvanced => 'Ajustes avanzados';

  @override
  String get fsrsSimulatorMaxInterval => 'Intervalo máximo';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Las tarjetas nuevas ignoran el límite de revisión';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspender sanguijuelas';

  @override
  String get fsrsSimulatorLeechThreshold => 'Umbral para olvidadas';

  @override
  String get fsrsSimulatorEasyDays => 'Dias fáciles';

  @override
  String get fsrsSimulatorRun => 'Simular';

  @override
  String get fsrsSimulatorClearLast => 'Borrar la última simulación';

  @override
  String get fsrsSimulatorTime => 'Hora/Día de repaso';

  @override
  String get fsrsSimulatorMemorized => 'Memorizado';

  @override
  String get fsrsSimulatorRetentionAxis => 'Retención actual';

  @override
  String get fsrsSimulatorReviewOrder => 'Revisar orden de clasificación';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Calcular la retención mínima recomendada';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Calcular la retención mínima recomendada';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteración: $count...';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Tu retención deseada está por debajo de la óptima. Es recomendado aumentarla.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'No se ha podido determinar una retención minima recomendada.';

  @override
  String get fsrsReviewOrderDay => 'Fecha de revisión, luego aleatorio';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Fecha de revisión, luego mazo';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Mazo, luego fecha de revisión';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervalos ascendentes';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervalos descendentes';

  @override
  String get fsrsReviewOrderEaseAscending => 'Facilidad ascendente';

  @override
  String get fsrsReviewOrderEaseDescending => 'Facilidad descendente';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Recordabilidad ascendente';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Recordabilidad descendente';

  @override
  String get fsrsReviewOrderRandom => 'Aleatorio';

  @override
  String get deckOptionsDisplayOrderTitle => 'Orden de visualización';

  @override
  String get deckOptionsNewGatherPriority =>
      'Nuevo orden de recolección de tarjetas';

  @override
  String get deckOptionsGatherDeck => 'Mazo';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Mazo, luego notas aleatorias';

  @override
  String get deckOptionsGatherLowestPosition => 'Posición ascendente';

  @override
  String get deckOptionsGatherHighestPosition => 'Posición descendente';

  @override
  String get deckOptionsGatherRandomNotes => 'Notas aleatorias';

  @override
  String get deckOptionsGatherRandomCards => 'Tarjeta aleatoria';

  @override
  String get deckOptionsNewCardSortOrder =>
      'Nuevo orden de clasificación de tarjetas';

  @override
  String get deckOptionsSortTemplateThenGather => 'Plantilla de tarjeta';

  @override
  String get deckOptionsSortGather => 'Orden de recolección';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Plantilla de tarjeta, luego aleatoria';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Nota aleatoria, luego plantilla de tarjeta';

  @override
  String get deckOptionsSortRandom => 'Aleatorio';

  @override
  String get deckOptionsNewReviewMix => 'Nuevos/revisiones (orden de estudio)';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Aprendizaje entre días/revisiones (orden de estudio)';

  @override
  String get deckOptionsMixWithReviews =>
      'Mezclar con las tarjetas para revisar';

  @override
  String get deckOptionsMixAfterReviews =>
      'Mostrar después de las tarjetas para revisar';

  @override
  String get deckOptionsMixBeforeReviews =>
      'Mostrar antes de las tarjetas para revisar';

  @override
  String get deckOptionsReviewOrder => 'Revisar orden de clasificación';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Fecha de revisión, luego aleatorio';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Fecha de revisión, luego mazo';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Mazo, luego fecha de revisión';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervalos ascendentes';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervalos descendentes';

  @override
  String get deckOptionsReviewEaseAscending => 'Facilidad ascendente';

  @override
  String get deckOptionsReviewEaseDescending => 'Facilidad descendente';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Tarjetas fáciles primero';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Tarjetas difíciles primero';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Recordabilidad ascendente';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Recordabilidad descendente';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Atraso relativo';

  @override
  String get deckOptionsReviewRandom => 'Aleatorio';

  @override
  String get deckOptionsReviewAdded => 'Orden añadido';

  @override
  String get deckOptionsReviewReverseAdded => 'Últimas añadidas primero';

  @override
  String get deckOptionsAdvancedTitle => 'Avanzado';

  @override
  String get deckOptionsAdvancedRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsCustomScheduling => 'Planificación personalizada';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Afecta a toda la colección. ¡Úselo bajo su propio riesgo!';

  @override
  String get deckOptionsMaximumInterval => 'Intervalo máximo';

  @override
  String get deckOptionsHistoricalRetention => 'Retención histórica';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Cuando falte parte de tu historial de repasos, FSRS necesita llenar los huecos. Por defecto, asumirá que cuando hiciste previos repasos, recordaste 90% de la información. Si tu vieja retención era mucho más o mucho menos que 90%, ajustar esta opción permitirá a FSRS a aproximar de una manera mejor los repasos que faltan.\n\nTu historal de repasos puede estar incompleto por una de estas dos razones:\n1. Porque estás usando la opción \'ignorar tarjetas repasadas previamente\'.\n2. Porque eliminaste el historial de repaso para liberar espacio, o importaste información de una aplicación de programación de repetición espaciada (SRS) distinta.\n\nEl segundo caso es bastante inusual, asi que a menos que esté utilizando la primera opción, probablemente no necesite ajustar esta opción.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'El número máximo de días que esperará una tarjeta de revisión. Cuando las revisiones\nhayan alcanzado el límite, `Difícil`, `Buena` y `Fácil` darán el mismo retraso. Cuanto\nmás corto establezca esto, mayor será su carga de trabajo.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'In intervalo máximo de menos de 6 meses no es recomendable.';

  @override
  String get deckOptionsStartingEase => 'Facilidad inicial';

  @override
  String get deckOptionsStartingEaseDescription =>
      'El multiplicador de facilidad con el que comienzan las nuevas tarjetas. De forma\npredeterminada, el botón \'Bien\' en una tarjeta recién aprendida retrasará la\npróxima revisión en 2,5 veces la demora anterior.';

  @override
  String get deckOptionsEasyBonus => 'Bonus para fácil';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Un multiplicador adicional que se aplica al intervalo de revisión de una tarjeta al responder `Fácil`.';

  @override
  String get deckOptionsIntervalModifier => 'Modificador de intervalo';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Este multiplicador se aplica a todas las revisiones y se pueden usar ajustes menores\npara hacer que Anki sea más conservador o agresivo en su planificación. Por favor,\nconsulte el manual antes de cambiar esta opción.';

  @override
  String get deckOptionsHardInterval => 'Intervalo para difícil';

  @override
  String get deckOptionsHardIntervalDescription =>
      'El multiplicador aplicado a un intervalo de revisión al responder \'Difícil\'.';

  @override
  String get deckOptionsNewInterval => 'Intervalo para nuevas';

  @override
  String get deckOptionsNewIntervalDescription =>
      'El multiplicador aplicado a un intervalo de revisión al responder `Otra vez`.';

  @override
  String get noteEditorSave => 'Guardar';

  @override
  String get noteEditorCancel => 'Cancelar';

  @override
  String get noteEditorAdd => 'Añadir';

  @override
  String get noteEditorDone => 'Confirmar';

  @override
  String get cardInfoCardSection => 'Tarjeta';

  @override
  String get cardInfoCardId => 'ID de tarjeta';

  @override
  String get cardInfoNoteId => 'ID de nota';

  @override
  String get cardInfoDeck => 'Mazo';

  @override
  String get cardInfoInterval => 'Intervalo';

  @override
  String get cardInfoReviews => 'Reseñas';

  @override
  String get cardInfoLapses => 'Olvidos';

  @override
  String get cardInfoTags => 'Etiquetas';

  @override
  String get cardInfoAdded => 'Añadidas';

  @override
  String get cardInfoFirstReview => 'Primer repaso';

  @override
  String get cardInfoLatestReview => 'Último repaso';

  @override
  String get cardInfoDueDate => 'Programadas';

  @override
  String get cardInfoStatsInterval => 'Intervalo';

  @override
  String get cardInfoEase => 'Facilidad';

  @override
  String get cardInfoStatsReviews => 'Repasos';

  @override
  String get cardInfoStatsLapses => 'Olvidos';

  @override
  String get cardInfoAverageTime => 'Tiempo de respuesta promedio';

  @override
  String get cardInfoTotalTime => 'Tiempo total';

  @override
  String get cardInfoStatsType => 'Tipo de tarjeta';

  @override
  String get cardInfoNotetype => 'Tipo de nota';

  @override
  String get cardInfoRating => 'Valoración';

  @override
  String get mediaCheck => 'Verificar archivos multimedia';

  @override
  String get mediaCheckLoading => 'Comprobando archivos multimedia…';

  @override
  String get mediaCheckDeleteUnused => 'Eliminar no utilizadas';

  @override
  String get mediaCheckConfirmTrash =>
      '¿Eliminar los archivos multimedia sin usar?';

  @override
  String get mediaCheckRestoreTrash => 'Restaurar Eliminadas';

  @override
  String get mediaCheckEmptyTrash => 'Vacíar Papelera';

  @override
  String get mediaCheckTagMissing => 'Etiquetar Faltantes';

  @override
  String get mediaCheckMissingTag => 'falta-multimedia';

  @override
  String get mediaCheckRetry => 'Verificar archivos multimedia';

  @override
  String get statisticsToday => 'Hoy';

  @override
  String get statisticsYesterday => 'Ayer';

  @override
  String get statisticsEaseGraph => 'Botones de respuesta';

  @override
  String get statisticsDifficultyGraph => 'Dificultad';

  @override
  String get statisticsRetrievabilityGraph => 'Recuperabilidad';

  @override
  String get statisticsStabilityGraph => 'Estabilidad';

  @override
  String get statisticsRangeFilter => 'Intervalo';

  @override
  String get statisticsGraphDailyLoad => 'Carga diaria';

  @override
  String get statisticsGraphBacklog => 'Acumulación';

  @override
  String get statisticsPeriodYesterday => 'Ayer';

  @override
  String get statisticsPeriodWeek => 'La semana pasada';

  @override
  String get statisticsPeriodMonth => 'El mes pasado';

  @override
  String get statisticsPeriodYear => 'El año pasado';

  @override
  String get statisticsPeriodAllTime => 'Periodo entero';

  @override
  String get statisticsTypeLearning => 'Aprendiendo';

  @override
  String get statisticsTypeRelearning => 'Reaprendiendo';

  @override
  String get statisticsTypeYoung => 'Jóvenes';

  @override
  String get statisticsTypeMature => 'Maduras';

  @override
  String get statisticsTypeFiltered => 'Filtrado';

  @override
  String get statisticsRetentionPassed => 'Acertadas';

  @override
  String get statisticsRetentionFailed => 'Fallidas';

  @override
  String get statisticsSavePdf => 'Guardar PDF';

  @override
  String get statisticsPrintAverage => 'Promedio';

  @override
  String get statisticsPrintYes => 'Sí';

  @override
  String get emptyCardsTitle => 'Tarjetas vacías';

  @override
  String get emptyCardsNotFound => 'No hay tarjetas vacías.';

  @override
  String get emptyCardsDelete => 'Eliminar tarjetas vacías…';

  @override
  String get emptyCardsDeleting => 'Eliminando…';
}

/// The translations for Spanish Castilian, as used in Spain (`es_ES`).
class AppLocalizationsEsEs extends AppLocalizationsEs {
  AppLocalizationsEsEs() : super('es_ES');

  @override
  String get reviewerBack => 'Anterior';

  @override
  String get tryAgain => 'Try again';

  @override
  String get collectionOpenFailed => 'La colección no se abrió';

  @override
  String get collectionDefaultDeck => 'Predeterminado';

  @override
  String get collectionBasicReversed => 'Básico (y tarjeta invertida)';

  @override
  String get collectionBasicOptionalReversed =>
      'Básico (tarjeta invertida opcional)';

  @override
  String get collectionCloze => 'Respuesta anidada';

  @override
  String get collectionFront => 'Anverso';

  @override
  String get collectionBack => 'Reverso';

  @override
  String get collectionAddReverse => 'Añadir reverso';

  @override
  String get collectionBackExtra => 'Reverso Extra';

  @override
  String get collectionComments => 'Comentarios';

  @override
  String get collectionCardOne => 'Tarjeta 1';

  @override
  String get collectionCardTwo => 'Tarjeta 2';

  @override
  String get collectionImageOcclusion => 'Oclusión de imagen';

  @override
  String get collectionImage => 'Imagen';

  @override
  String get collectionHeader => 'Encabezado';

  @override
  String get collectionToggleMasks => 'Mostrar/esconder las máscaras';

  @override
  String get preferencesTitle => 'Preferencias';

  @override
  String get preferencesTheme => 'Tema';

  @override
  String get preferencesThemeLight => 'Claro';

  @override
  String get preferencesThemeDark => 'Oscuro';

  @override
  String get preferencesLanguage => 'Idioma';

  @override
  String get preferencesLanguageSystem => 'Idioma del sistema';

  @override
  String get preferencesAccessibility => 'Accesibilidad';

  @override
  String get preferencesBrowser => 'Explorador de tarjetas';

  @override
  String get preferencesBrowserFontSize => 'Escalado de fuentes del explorador';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Mostrar nombres de archivo en el navegador de tarjetas';

  @override
  String get preferencesControls => 'Controles';

  @override
  String get preferencesGestures => 'Habilitar gestos';

  @override
  String get preferencesGesturesSummary =>
      'Asignar gestos a acciones tales como contestar o editar tarjetas.';

  @override
  String get preferencesReviewer => 'Pantalla de Estudio';

  @override
  String get preferencesShowAnswerButtons => 'Mostrar botones de respuesta';

  @override
  String get preferencesHideHardAndEasy =>
      'Ocultar los botones \"Difícil\" y \"Fácil\"';

  @override
  String get preferencesCenterVertically => 'Alinear al centro';

  @override
  String get preferencesAnswerButtonPosition =>
      'Posición de botones de respuesta';

  @override
  String get preferencesPositionTop => 'Arriba';

  @override
  String get preferencesPositionBottom => 'Abajo';

  @override
  String get preferencesPositionHidden => 'Ninguno';

  @override
  String get preferencesCornerGestures => 'Toque de 9 puntos';

  @override
  String get preferencesCornerGesturesSummary =>
      'Permitir gestos táctiles en las esquinas de pantalla';

  @override
  String get preferencesSwipeSensitivity => 'Sensibilidad de deslizado';

  @override
  String get preferencesDoubleTapTimeout =>
      'Intervalo de tiempo de doble toque';

  @override
  String get profiles => 'Perfiles';

  @override
  String get addProfile => 'Añadir perfil';

  @override
  String get add => 'Añadir';

  @override
  String get deckPickerAdd => 'Añadir';

  @override
  String get save => 'Guardar';

  @override
  String get cardTemplateEditorTitle => 'Tipos de tarjeta';

  @override
  String get cardTemplate => 'Plantilla';

  @override
  String get cardTemplateFrontTab => 'Pregunta';

  @override
  String get cardTemplateBackTab => 'Respuesta';

  @override
  String get cardTemplateStylingTab => 'Estilo';

  @override
  String get cardTemplateInsertField => 'Insertar campo';

  @override
  String get cardTemplateQuestion => 'Plantilla del anverso';

  @override
  String get cardTemplateAnswer => 'Plantilla del reverso';

  @override
  String get cardTemplateCss => 'Estilo';

  @override
  String get cardTemplateSaved => 'Cambios guardados.';

  @override
  String get cardTemplateDiscardTitle => '¿Quieres descartar los cambios?';

  @override
  String get discardChanges => 'Descartar';

  @override
  String get editCardTemplates => 'Editar tarjetas';

  @override
  String get cancel => 'Cancelar';

  @override
  String get deckPickerCancel => 'Cancelar';

  @override
  String get rename => 'Renombrar';

  @override
  String get close => 'Cerrar';

  @override
  String get deckPickerTitle => 'Mazos';

  @override
  String get deckPickerSyncAccount => 'Cuenta de sincronización';

  @override
  String get openDecks => 'Mazos';

  @override
  String get searchDecks => 'Buscar mazos';

  @override
  String get closeSearch => 'Cerrar';

  @override
  String get addReminder => 'Añadir recordatorio';

  @override
  String get editReminder => 'Editar recordatorio de revisión';

  @override
  String get addDeckReminder => 'Añadir recordatorio';

  @override
  String get addAllDecksReminder => 'Añadir recordatorio';

  @override
  String get checkDatabase => 'Verificar base de datos';

  @override
  String get databaseCheckProgressTitle => 'Verificar base de datos';

  @override
  String get databaseCheckStageIntegrity => 'Comprobando colección…';

  @override
  String get databaseCheckStageCards => 'Comprobando tarjetas…';

  @override
  String get databaseCheckStageNotes => 'Comprobando notas…';

  @override
  String get databaseCheckStageHistory => 'Comprobando historial…';

  @override
  String get databaseCheckRebuilt => 'Base de datos reconstruida y optimizada.';

  @override
  String get databaseCheckCorrupt =>
      'La colección esta corrompida. Por favor, reestablécela desde un respaldo.';

  @override
  String databaseCheckCardPropertiesFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarjetas con propiedades erróneas corregidas.',
      one: '$count tarjeta con propiedades erróneas corregida.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminaron $count tarjetas sin nota.',
      one: 'Se eliminó $count tarjeta sin nota.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se corrigieron $count mazos faltantes.',
      one: 'Se corrigió $count mazo faltante.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarjetas con número erróneo de campos corregidas.',
      one: '$count tarjeta con número erróneo de campos corregida.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDuplicateCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminaron $count tarjetas con plantilla duplicada.',
      one: 'Se eliminó $count tarjeta con plantilla duplicada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tarjetas sin plantilla eliminadas.',
      one: '$count tarjeta sin plantilla eliminada.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se corrigieron $count entradas de revisión con propiedades no válidas.',
      one: 'Se corrigió $count entrada de revisión con propiedades no válidas.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se corrigieron $count notas con caracteres utf8 inválidos.',
      one: 'Se corrigió $count nota con caracteres utf8 inválidos.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se corrigieron $count objetos con marcas de tiempo en el futuro.',
      one: 'Se corrigió $count objeto con marcas de tiempo en el futuro.',
    );
    return '$_temp0';
  }

  @override
  String get statistics => 'Estadísticas';

  @override
  String get statisticsDecks => 'Mazos';

  @override
  String get browserDatabaseCheckRequired =>
      'Por favor, utiliza la acción Comprobar base de datos, y luego vuelve a intentarlo.';

  @override
  String get study => 'Estudiar';

  @override
  String get newCards => 'Nuevo';

  @override
  String get learningCards => 'Aprendiendo';

  @override
  String get reviewCards => 'Pendientes';

  @override
  String get addSharedDeck => 'Obtener mazos compartidos';

  @override
  String get createDeck => 'Crear mazo';

  @override
  String get createFilteredDeck => 'Crear mazo filtrado';

  @override
  String get create => 'Crear';

  @override
  String get newDeckName => 'Nuevo nombre:';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Mostrar antes las vistas hace más tiempo';

  @override
  String get filteredDeckOrderRandom => 'Aleatorio';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Intervalos crecientes';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Intervalos decrecientes';

  @override
  String get filteredDeckOrderLapses => 'Más veces olvidadas';

  @override
  String get filteredDeckOrderAdded => 'Orden añadido';

  @override
  String get filteredDeckOrderDue => 'Pendientes';

  @override
  String get filteredDeckOrderReverseAdded => 'Últimas añadidas primero';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Recordabilidad ascendente';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Recordabilidad descendente';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Atraso relativo';

  @override
  String get filter => 'Filtrar';

  @override
  String get search => 'Buscar';

  @override
  String get limitTo => 'Limitar a';

  @override
  String get cardsSelectedBy => 'tarjetas seleccionadas por';

  @override
  String get orderAdded => 'Orden añadido';

  @override
  String get orderDue => 'Orden de revisión';

  @override
  String get orderRandom => 'Aleatorio';

  @override
  String get enableSecondFilter => 'Activar el filtro secundario';

  @override
  String get secondSearch => 'Filtro 2';

  @override
  String get secondLimit => 'Limitar a';

  @override
  String get options => 'Opciones';

  @override
  String get rescheduleCards =>
      'Reprogramar tarjetas en función de mis respuestas en este mazo';

  @override
  String get createEvenIfEmpty =>
      'Crear/actualizar este mazo incluso si está vacío';

  @override
  String get build => 'Construir';

  @override
  String get addCard => 'Añadir nota';

  @override
  String get browseCards => 'Buscar cartas';

  @override
  String get rebuildFilteredDeck => 'Reconstruir';

  @override
  String get renameDeck => 'Renombrar mazo';

  @override
  String get createSubdeck => 'Crear submazo';

  @override
  String get deckOptions => 'Opciones del mazo';

  @override
  String get deckOptionsNewLimit => 'Tarjetas nuevas/día';

  @override
  String get deckOptionsReviewLimit => 'Repasos máximos/día';

  @override
  String get deckOptionsNewDeckLimit => 'Tarjetas nuevas/día';

  @override
  String get deckOptionsReviewDeckLimit => 'Repasos máximos/día';

  @override
  String get deckOptionsNewTodayLimit => 'Tarjetas nuevas/día';

  @override
  String get deckOptionsReviewTodayLimit => 'Repasos máximos/día';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Las tarjetas nuevas ignoran el límite de revisión';

  @override
  String get deckOptionsApplyAllParentLimits => 'Límites empiezan desde arriba';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Retención deseada';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Ignorar tarjetas repasadas antes de';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Si la opción es habilitada, tarjetas repasadas antes de la fecha proporcionada serán excluidas cuando optimices los parámetros FSRS.\nEsta opción puede ser útil si importaste los datos de programación de otra persona, o si cambiaste la manera en la que usas los botones de respuesta.';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Reprogramar tarjetas tras el cambio';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Dependiendo en tu retención deseada, esto puede resultar en una gran cantidad de tarjetas que tendrás que repasar, asi que no se recomienda si es la primera vez que usas FSRS.\nUsa esta opción con prudencia, ya que añadirá una entrada de repaso a tus tarjetas, y aumentará el tamaño de tu colección.';

  @override
  String get deckOptionsLearningStepsTitle =>
      'Pasos en la etapa de aprendizaje';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Uno o más intervalos, separados por espacios. El primer intervalo, que por\ndefecto es de 1 minuto, será usado cuando usted presione el botón \'Otra vez\'\nen una nueva tarjeta. El botón \'Bien\' avanzará al siguiente paso, que es de\n10 minutos por defecto. Una vez superados todos los pasos, la tarjeta se\nconvertirá en una tarjeta de revisión, y aparecerá en un día diferente. Los intervalos suelen ser minutos (por ejemplo, \'1m\') o días (por ejemplo, \'2d\'), pero también se admiten horas (por ejemplo, \'1h\') y segundos (por ejemplo, \'30s\').';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'El intervalo de graduación debe ser al menos tan largo como el último paso de la etapa de aprendizaje.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Intervalo de graduación';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Intervalo para fácil';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Enterrar';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Los hermanos son otras tarjetas de la misma nota (por ejemplo, tarjetas de adelante/atrás,\nu otras eliminaciones de cloze del mismo texto).\n\nCuando esta opción está desactivada, es posible que se vean varias tarjetas de la misma nota\nen el mismo día. Cuando está activada, Anki automáticamente enterrará a los hermanos,\nocultándolos hasta el próximo día. Esta opción te permite elegir qué tipos de tarjetas pueden\nser enterradas cuando respondes a uno de sus hermanos.\n\nCuando se utiliza el programador V3, las tarjetas de aprendizaje interdía también pueden ser\nenterradas. Las tarjetas de aprendizaje interdía son tarjetas con un paso de aprendizaje actual\nde uno o más días.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsBuryNew =>
      'Enterrar tarjetas hermanas nuevas (de la nota) hasta el día siguiente.';

  @override
  String get deckOptionsBuryNewDescription =>
      'Enterrar tarjetas nuevas relacionadas hasta el día siguiente';

  @override
  String get deckOptionsBuryReviews =>
      'Enterrar tarjetas hermanas (de la nota).';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Enterrar repasos relacionados hasta el día siguiente';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Enterrar a las tarjetas hermanas (de la nota) de aprendizaje entre días.';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Si hay otras tarjetas de `aprendizaje` de la misma nota con intervalo mayor a 1 día\nse retrasará hasta el día siguiente.';

  @override
  String get deckOptionsAudioRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsDisableAutoplay =>
      'No reproducir audio automáticamente';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Cuando está habilitado, Anki no reproducirá audio automáticamente.\nSe puede reproducir manualmente haciendo clic/tocando en un ícono de audio, o usando la acción de reproducción de audio.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Saltar la pregunta al repetir la respuesta';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Si el audio de la pregunta debe incluirse cuando se usa la acción Reproducir mientras se mira el lado de la respuesta de una tarjeta.';

  @override
  String get deckOptionsTimerTitle => 'Temporizador';

  @override
  String get deckOptionsTimerRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Tiempo máximo de respuesta en segundos';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'El número máximo de segundos registrados para una sola revisión. Si la respuesta excede\neste tiempo (por ejemplo cuando sales de la pantalla), el tiempo empleado en la tarjeta se\nregistrará hasta el límite que establezca.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Hacer preguntas breves (cortas, pequeñas) permite que Anki pueda programar sus revisiones de manera más eficiente.';

  @override
  String get deckOptionsShowAnswerTimer => 'Mostrar temporizador de respuesta';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Mostrar un cronómetro en la pantalla de estudio, que muestra el número de segundos que\nte demoras en contestar una tarjeta.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Detener temporizador al responder';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Determina si el temporizador se detiene cuando se muestre la respuesta.\nEsta opción no afecta las estatísticas.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'El intervalo fácil debe ser al menos tan largo como el intervalo de graduación.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Cuando el FSRS está activado, no se recomiendan pasos de 1 día o más.';

  @override
  String get deckOptionsLapsesTitle => 'olvidos';

  @override
  String get deckOptionsRelearningSteps => 'Pasos de reaprendizaje';

  @override
  String get deckOptionsMinimumLapseInterval => 'Intervalo mínimo';

  @override
  String get deckOptionsLeechThreshold => 'Umbral para olvidadas';

  @override
  String get deckOptionsLeechAction => 'Acción para olvidadas';

  @override
  String get deckOptionsLeechSuspendCard => 'Suspender tarjeta';

  @override
  String get deckOptionsLeechTagOnly => 'Solo etiquetar';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Cuando el FSRS está activado, no se recomiendan pasos de 1 día o más.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'El intervalo mínimo debería ser al menos tan largo como el último paso de la etapa de reaprendizaje.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Orden de inserción';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Secuencial (las tarjetas más antiguas primero)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Aleatorio';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Cuando el planificador v3 está habilitado, es mejor mantener seleccionado\nla opción \"Secuencial\" y en su lugar, ajustar el orden de visualización.';

  @override
  String get deckOptionsEasyDaysTitle => 'Dias fáciles';

  @override
  String get deckOptionsEasyDayMonday => 'Lunes';

  @override
  String get deckOptionsEasyDayTuesday => 'Martes';

  @override
  String get deckOptionsEasyDayWednesday => 'Miércoles';

  @override
  String get deckOptionsEasyDayThursday => 'Jueves';

  @override
  String get deckOptionsEasyDayFriday => 'Viernes';

  @override
  String get deckOptionsEasyDaySaturday => 'Sábado';

  @override
  String get deckOptionsEasyDaySunday => 'Domingo';

  @override
  String get deckOptionsEasyDayMinimum => 'Mínimo';

  @override
  String get deckOptionsEasyDayReduced => 'Reducido';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Al menos un día debería establecerse como  \'Normal\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Los repasos actuales no serán reprogramados a menos que  \'Reprogramar tarjetas tras el cambio\' esté habilitado en los ajustes de FSRS.';

  @override
  String get deckOptionsFsrsPresetTab => 'Configuración';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Este mazo';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimizar todos los preajustes';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Optimizar todos los preajustes';

  @override
  String get deckOptionsFsrsUndoLabel => 'Optimizar los parámetros FSRS';

  @override
  String deckOptionsFsrsPresetProgress(int current, int total) {
    return 'Optimizando preajustes $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews repasos',
      one: '$reviews repaso',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Optimizar los parámetros FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Parámetros FSRS';

  @override
  String get deckOptionsFsrsInvalidValues =>
      'Los parametros FSRS introducidos son inválidos. Deja los campos vacios para usar los parametros por defecto.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Reintentar';

  @override
  String get deckOptionsFsrsParamsOptimal =>
      'Parece que los parámetros FSRS son óptimos.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'No se encontraron repasos. Por favor, comprueba que este preajuste sea asignado a los mazos que quieras optimizar (incluyendo sub-mazos) e intentalo de nuevo.';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Evaluar';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Cancelar';

  @override
  String get deckOptionsFsrsLegacyNoReviews =>
      'No se encontraron repasos. Por favor, comprueba que este preajuste sea asignado a los mazos que quieras optimizar (incluyendo sub-mazos) e intentalo de nuevo.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'No hay suficientes repasos en el historial para ejecutar esta operación.';

  @override
  String get deckQuestionAction => 'Acción de pregunta';

  @override
  String get deckAnswerAction => 'Acción de respuesta';

  @override
  String get deckSecondsToShowQuestion =>
      'La cantidad de segundos que se mostrará la pregunta';

  @override
  String get deckSecondsToShowAnswer =>
      'La cantidad de segundos que se mostrará la pregunta';

  @override
  String get deckWaitForAudio => 'Esperar al audio';

  @override
  String get deckAutoAdvanceShowAnswer => 'Mostrar respuesta';

  @override
  String get deckAutoAdvanceShowReminder => 'Mostrar recordatorio';

  @override
  String get deckAutoAdvanceBuryCard => 'Enterrar tarjeta';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Otra Vez';

  @override
  String get deckAutoAdvanceAnswerGood => 'Bien';

  @override
  String get deckAutoAdvanceAnswerHard => 'Difícil';

  @override
  String get deckOptionsDiscardTitle => '¿Quieres descartar los cambios?';

  @override
  String get deckOptionsDiscard => 'Borrar';

  @override
  String get customStudy => 'Estudio personalizado';

  @override
  String get exportDeck => 'Exportar mazo';

  @override
  String get exportDialogTitle => 'Exportar mazo';

  @override
  String get exportFormat => 'Formato de exportación';

  @override
  String get exportScope => 'Mazos';

  @override
  String get allDecks => 'Todos los mazos';

  @override
  String get exportCollection => 'Paquete de colección de Anki';

  @override
  String get exportApkg => 'Paquete de mazos Anki';

  @override
  String get exportNotes => 'Notas en texto plano';

  @override
  String get exportCards => 'Tarjetas en texto plano';

  @override
  String get export => 'Exportar';

  @override
  String get importDeck => 'Importar';

  @override
  String get importInProgress => 'Importando archivo…';

  @override
  String get exportReadyTitle => 'Exportación preparada';

  @override
  String get exportSave => 'Guardar';

  @override
  String get exportShare => 'Compartir';

  @override
  String get includeScheduling => 'Incluir información de programación';

  @override
  String get includeDeckConfigs => 'Incluir las configuraciones del mazo';

  @override
  String get includeMedia => 'Incluir archivos multimedia';

  @override
  String get includeLegacy =>
      'Compatibilidad con versiones anteriores de Anki (archivos más lentos/más grandes)';

  @override
  String get includeHtml => 'Incluir HTML y archivos multimedia';

  @override
  String get includeTags => 'Incluir etiquetas';

  @override
  String get includeDeckName => 'Incluir el nombre del mazo';

  @override
  String get includeNotetypeName => 'Incluir el nombre del tipo de nota';

  @override
  String get includeGuid => 'Incluir el identificador único';

  @override
  String get unbury => 'Desenterrar/Anular la suspensión';

  @override
  String get createShortcut => 'Crear acceso directo';

  @override
  String get deckShortcutUnsupported =>
      'Tu pantalla de inicio no permite que AnkiDroid añada accesos directos';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Error al añadir acceso directo: $error';
  }

  @override
  String get editDeckDescription => 'Editar descripción';

  @override
  String get deckDescriptionLabel => 'Descripción';

  @override
  String get deckDescriptionSaved => 'Descripción actualizada';

  @override
  String get deckDescriptionDiscardTitle => '¿Quieres descartar los cambios?';

  @override
  String get deckDescriptionDiscardMessage => '¿Quieres descartar los cambios?';

  @override
  String get deckDescriptionDiscard => 'Borrar';

  @override
  String get deleteDeck => 'Eliminar mazo';

  @override
  String get browserSearchHint => 'Buscar';

  @override
  String get browserManageColumns => 'Administrar columnas';

  @override
  String get browserColumnOptions => 'Administrar columnas';

  @override
  String get browserRemoveColumn => 'Excluir columna';

  @override
  String get browserHistoryAllCards => 'Todas las tarjetas';

  @override
  String get browserHistoryShowMore => 'Mostrar más';

  @override
  String get browserHistoryShowLess => 'Mostrar menos';

  @override
  String get browserHistoryClear => 'Vaciar historia';

  @override
  String get browserAllDecks => 'Colección entera';

  @override
  String get browserFilterDecks => 'Mazos';

  @override
  String get browserFilterNoteTypes => 'Tipos de notas';

  @override
  String get browserFilterTags => 'Etiquetas';

  @override
  String get browserFilterFlags => 'Banderas';

  @override
  String get browserFilterCardStates => 'Estado de la tarjeta';

  @override
  String get browserFilterFlagNone => 'Sin marcador';

  @override
  String get browserFilterFlagRed => 'Rojo';

  @override
  String get browserFilterFlagOrange => 'Naranja';

  @override
  String get browserFilterFlagGreen => 'Verde';

  @override
  String get browserFilterFlagBlue => 'Azul';

  @override
  String get browserFilterFlagPink => 'Rosado';

  @override
  String get browserFilterFlagTurquoise => 'Turquesa';

  @override
  String get browserFilterFlagPurple => 'Morado';

  @override
  String get browserFilterCardStateNew => 'Nuevo';

  @override
  String get browserFilterCardStateLearning => 'Aprendiendo';

  @override
  String get browserFilterCardStateReview => 'Repasar';

  @override
  String get browserFilterCardStateBuried => 'Enterrados';

  @override
  String get browserFilterCardStateSuspended => 'Suspendidas';

  @override
  String get browserSaveSearch => 'Guardar búsqueda';

  @override
  String get browserSavedSearches => 'Mis búsquedas';

  @override
  String get browserSavedSearchName => 'Nombre para la búsqueda actual';

  @override
  String get browserSavedSearchDuplicate => 'Nombre existe';

  @override
  String get browserColumnQuestion => 'Pregunta';

  @override
  String get browserColumnAnswer => 'Respuesta';

  @override
  String get browserColumnSortField => 'Campo para ordenar';

  @override
  String get browserColumnDeck => 'Mazo';

  @override
  String get browserColumnTags => 'Etiquetas';

  @override
  String get browserColumnCards => 'Tarjetas';

  @override
  String get browserColumnCardType => 'Tipo de tarjeta';

  @override
  String get browserColumnNoteType => 'Tipo de nota';

  @override
  String get browserColumnDue => 'Pendientes';

  @override
  String get browserColumnEase => 'Facilidad';

  @override
  String get browserColumnAverageEase => 'Facilidad promedio';

  @override
  String get browserColumnCardModified => 'Modificada';

  @override
  String get browserColumnCreated => 'Creada';

  @override
  String get browserColumnNoteModified => 'Editado';

  @override
  String get browserColumnInterval => 'Intervalo';

  @override
  String get browserColumnAverageInterval => 'Intervalo promedio';

  @override
  String get browserColumnLapses => 'Olvidos';

  @override
  String get browserColumnReviews => 'Reseñas';

  @override
  String get browserColumnFsrsDifficulty => 'Dificultad';

  @override
  String get browserColumnFsrsRetrievability => 'Recuperabilidad';

  @override
  String get browserColumnFsrsStability => 'Estabilidad';

  @override
  String get browserColumnOriginalPosition => 'Posición';

  @override
  String get browserDueFiltered => '(filtrada)';

  @override
  String get browserNew => 'Nuevo';

  @override
  String get browserLearning => '(aprendizaje)';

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
    return '$amount día';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count días',
      one: '$count día',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mes';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count meses',
      one: '$count mes',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount año';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count años',
      one: '$count año',
    );
    return '$_temp0';
  }

  @override
  String get browserMode => 'Alternar entre mostrar Tarjetas/Notas';

  @override
  String get browserModeCards => 'Tarjetas';

  @override
  String get browserModeNotes => 'Notas';

  @override
  String get reviewerTitle => 'Estudiar';

  @override
  String get reviewerQuestionReminder => 'Tiempo de pregunta transcurrido';

  @override
  String get reviewerAnswerReminder => 'Tiempo de repuesta transcurrido';

  @override
  String get reviewerShowAnswer => 'Mostrar respuesta';

  @override
  String get reviewerRecordVoice => 'Grabar';

  @override
  String get reviewerStopVoiceRecording => 'Detener';

  @override
  String get reviewerReplayVoice => 'Reproducir';

  @override
  String get reviewerAgain => 'Otra vez';

  @override
  String get reviewerHard => 'Difícil';

  @override
  String get reviewerGood => 'Bien';

  @override
  String get reviewerEasy => 'Fácil';

  @override
  String get reviewerTimeboxTitle => 'Límite de tiempo alcanzado';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps tarjetas estudiadas en $duration',
      one: '$reps tarjeta estudiada en $duration',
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
  String get reviewerTimeboxFinish => 'Finalizar';

  @override
  String get browserPreviewMark => 'Marcar sí/no';

  @override
  String get browserPreviewFlag => 'Marcador';

  @override
  String get browserPreviewEdit => 'Editar nota';

  @override
  String get browserPreviewFlagNone => 'Sin marcador';

  @override
  String get browserPreviewPrevious => 'Anterior';

  @override
  String get browserPreviewNext => 'Siguiente';

  @override
  String get browserPreviewShowAnswer => 'Mostrar respuesta';

  @override
  String get browserPreviewBackSideOnly =>
      'Activar/desactivar solo la parte trasera';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current de $total';
  }

  @override
  String get browserPreview => 'Vista Previa';

  @override
  String get browserEdit => 'Editar';

  @override
  String browserCollectionOperationUndone(String action) {
    return '$action deshecho';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Deshacer $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Rehacer $action';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action deshecho';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Rehacer $action';
  }

  @override
  String get browserUndoBulkAction => 'Deshacer';

  @override
  String get browserRedoBulkAction => 'Rehacer';

  @override
  String get browserSuspend => 'Suspender';

  @override
  String get browserBury => 'Enterrar';

  @override
  String get browserDelete => 'Eliminar';

  @override
  String get browserSort => 'Elige el orden de presentación';

  @override
  String get browserSortNoOrdering => 'Sin clasificación';

  @override
  String get browserSortActiveSection => 'Activas';

  @override
  String get browserSortOtherSection => 'Disponibles';

  @override
  String get browserSortUnavailableSection => 'No disponible';

  @override
  String get browserSortUseField =>
      'El contenido de la tarjeta no puede ser ordenado. Utilice el campo de ordenación';

  @override
  String get browserSortCardsOnly => 'Sólo disponible en el modo tarjetas';

  @override
  String get browserSortNumericAscending => 'De menor a mayor';

  @override
  String get browserSortNumericDescending => 'De mayor a menor';

  @override
  String get browserSortDateAscending => 'Los más antiguos primero';

  @override
  String get browserSortDateDescending => 'Los más nuevos primero';

  @override
  String get noteEditorTitle => 'Editar nota';

  @override
  String get noteEditorAddTitle => 'Añadir nota';

  @override
  String get noteEditorSaving => 'Guardando nota';

  @override
  String get noteEditorSaved => 'Nota guardada';

  @override
  String get noteEditorManageTypes => 'Gestionar tipos de nota';

  @override
  String get noteEditorTags => 'Etiquetas';

  @override
  String get noteEditorEditTags => 'Editar etiquetas';

  @override
  String get noteEditorAddTag => 'Añadir etiqueta';

  @override
  String get noteEditorFilterTags => 'Filtrar etiquetas';

  @override
  String get noteEditorDeck => 'Mazo';

  @override
  String get noteEditorNoteType => 'Tipo de nota';

  @override
  String get noteEditorChooseDeck => 'Seleccionar mazo';

  @override
  String get noteEditorFilterDecks => 'Buscar mazos';

  @override
  String get noteEditorFirstFieldEmpty => 'El primer campo está vacío.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Incapaz de añadir: No tapaste ningún elemento, o el primer campo esta vacío.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Las preguntas anidadas sólo funcionarán en un tipo de nota de Pregunta anidada (Cloze)';

  @override
  String get noteEditorFieldNotCloze =>
      'El anidamiento de una respuesta solo se puede usar en campos que usan el filtro “cloze:”. Este suele ser el primer campo.';

  @override
  String get done => 'Hecho';

  @override
  String get deletingDeck => 'Eliminando mazo…';

  @override
  String get undoDeckDeletion => 'Deshacer';

  @override
  String get redoDeckDeletion => 'Rehacer';

  @override
  String get undoDeckUnbury => 'Deshacer';

  @override
  String get redoDeckUnbury => 'Rehacer';

  @override
  String get customStudyCardStateOrTag =>
      'Estudiar según estado o etiqueta de la tarjeta';

  @override
  String get customStudyNewCardsOnly => 'Sólo tarjetas nuevas';

  @override
  String get customStudyDueCardsOnly => 'Solo tarjetas pendientes';

  @override
  String get customStudyReviewCardsRandom =>
      'Todas las tarjetas en repaso en orden aleatorio';

  @override
  String get customStudyAllCardsRandom =>
      'Todas las tarjetas en orden aleatorio (sin reprogramar)';

  @override
  String get reviewAhead => 'Repasar por adelantado';

  @override
  String get reviewAheadDays => 'Repasar por adelantado en';

  @override
  String get forgottenCards => 'Repasar tarjetas olvidadas';

  @override
  String get forgottenCardsDays => 'Repasar tarjetas olvidadas en los últimos';

  @override
  String get previewNewCards => 'Previsualizar tarjetas nuevas';

  @override
  String get previewNewCardsDays =>
      'Previsualizar las tarjetas nuevas añadidas en los últimos';

  @override
  String get increaseTodaysNewLimit =>
      'Aumentar el límite de tarjetas nuevas para hoy';

  @override
  String get increaseTodaysReviewLimit =>
      'Aumentar el límite de repasos para hoy';

  @override
  String availableNewCards(String countString) {
    return 'Nuevas tarjetas disponibles: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Tarjetas de revisión disponibles: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count en submazos)';
  }

  @override
  String get ok => 'Aceptar';

  @override
  String get deckPickerOk => 'Aceptar';

  @override
  String get customStudyNoCards =>
      'Ninguna tarjeta coincide con los criterios que has indicado.';

  @override
  String get day => 'día';

  @override
  String get days => 'días';

  @override
  String get fsrsSimulatorTitle => 'Simulador FSRS (experimental)';

  @override
  String get fsrsSimulatorDays => 'Días de simulación';

  @override
  String get fsrsSimulatorExtraCards => 'Tarjetas adicionales a simular';

  @override
  String get fsrsSimulatorDesiredRetention => 'Retención deseada';

  @override
  String get fsrsSimulatorAdvanced => 'Ajustes avanzados';

  @override
  String get fsrsSimulatorMaxInterval => 'Intervalo máximo';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Las tarjetas nuevas ignoran el límite de revisión';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspender sanguijuelas';

  @override
  String get fsrsSimulatorLeechThreshold => 'Umbral para olvidadas';

  @override
  String get fsrsSimulatorEasyDays => 'Dias fáciles';

  @override
  String get fsrsSimulatorRun => 'Simular';

  @override
  String get fsrsSimulatorClearLast => 'Borrar la última simulación';

  @override
  String get fsrsSimulatorTime => 'Hora/Día de repaso';

  @override
  String get fsrsSimulatorMemorized => 'Memorizado';

  @override
  String get fsrsSimulatorRetentionAxis => 'Retención actual';

  @override
  String get fsrsSimulatorReviewOrder => 'Revisar orden de clasificación';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Calcular la retención mínima recomendada';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Calcular la retención mínima recomendada';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteración: $count...';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Tu retención deseada está por debajo de la óptima. Es recomendado aumentarla.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'No se ha podido determinar una retención minima recomendada.';

  @override
  String get fsrsReviewOrderDay => 'Fecha de revisión, luego aleatorio';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Fecha de revisión, luego mazo';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Mazo, luego fecha de revisión';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervalos ascendentes';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervalos descendentes';

  @override
  String get fsrsReviewOrderEaseAscending => 'Facilidad ascendente';

  @override
  String get fsrsReviewOrderEaseDescending => 'Facilidad descendente';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Recordabilidad ascendente';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Recordabilidad descendente';

  @override
  String get fsrsReviewOrderRandom => 'Aleatorio';

  @override
  String get deckOptionsDisplayOrderTitle => 'Orden de visualización';

  @override
  String get deckOptionsNewGatherPriority =>
      'Nuevo orden de recolección de tarjetas';

  @override
  String get deckOptionsGatherDeck => 'Mazo';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Mazo, luego notas aleatorias';

  @override
  String get deckOptionsGatherLowestPosition => 'Posición ascendente';

  @override
  String get deckOptionsGatherHighestPosition => 'Posición descendente';

  @override
  String get deckOptionsGatherRandomNotes => 'Notas aleatorias';

  @override
  String get deckOptionsGatherRandomCards => 'Tarjeta aleatoria';

  @override
  String get deckOptionsNewCardSortOrder =>
      'Nuevo orden de clasificación de tarjetas';

  @override
  String get deckOptionsSortTemplateThenGather => 'Plantilla de tarjeta';

  @override
  String get deckOptionsSortGather => 'Orden de recolección';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Plantilla de tarjeta, luego aleatoria';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Nota aleatoria, luego plantilla de tarjeta';

  @override
  String get deckOptionsSortRandom => 'Aleatorio';

  @override
  String get deckOptionsNewReviewMix => 'Nuevos/revisiones (orden de estudio)';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Aprendizaje entre días/revisiones (orden de estudio)';

  @override
  String get deckOptionsMixWithReviews =>
      'Mezclar con las tarjetas para revisar';

  @override
  String get deckOptionsMixAfterReviews =>
      'Mostrar después de las tarjetas para revisar';

  @override
  String get deckOptionsMixBeforeReviews =>
      'Mostrar antes de las tarjetas para revisar';

  @override
  String get deckOptionsReviewOrder => 'Revisar orden de clasificación';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Fecha de revisión, luego aleatorio';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Fecha de revisión, luego mazo';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Mazo, luego fecha de revisión';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervalos ascendentes';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervalos descendentes';

  @override
  String get deckOptionsReviewEaseAscending => 'Facilidad ascendente';

  @override
  String get deckOptionsReviewEaseDescending => 'Facilidad descendente';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Tarjetas fáciles primero';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Tarjetas difíciles primero';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Recordabilidad ascendente';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Recordabilidad descendente';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Atraso relativo';

  @override
  String get deckOptionsReviewRandom => 'Aleatorio';

  @override
  String get deckOptionsReviewAdded => 'Orden añadido';

  @override
  String get deckOptionsReviewReverseAdded => 'Últimas añadidas primero';

  @override
  String get deckOptionsAdvancedTitle => 'Avanzado';

  @override
  String get deckOptionsAdvancedRevert =>
      'Restaure esta configuración a su valor predeterminado.';

  @override
  String get deckOptionsCustomScheduling => 'Planificación personalizada';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Afecta a toda la colección. ¡Úselo bajo su propio riesgo!';

  @override
  String get deckOptionsMaximumInterval => 'Intervalo máximo';

  @override
  String get deckOptionsHistoricalRetention => 'Retención histórica';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Cuando falte parte de tu historial de repasos, FSRS necesita llenar los huecos. Por defecto, asumirá que cuando hiciste previos repasos, recordaste 90% de la información. Si tu vieja retención era mucho más o mucho menos que 90%, ajustar esta opción permitirá a FSRS a aproximar de una manera mejor los repasos que faltan.\n\nTu historal de repasos puede estar incompleto por una de estas dos razones:\n1. Porque estás usando la opción \'ignorar tarjetas repasadas previamente\'.\n2. Porque eliminaste el historial de repaso para liberar espacio, o importaste información de una aplicación de programación de repetición espaciada (SRS) distinta.\n\nEl segundo caso es bastante inusual, asi que a menos que esté utilizando la primera opción, probablemente no necesite ajustar esta opción.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'El número máximo de días que esperará una tarjeta de revisión. Cuando las revisiones\nhayan alcanzado el límite, `Difícil`, `Buena` y `Fácil` darán el mismo retraso. Cuanto\nmás corto establezca esto, mayor será su carga de trabajo.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'In intervalo máximo de menos de 6 meses no es recomendable.';

  @override
  String get deckOptionsStartingEase => 'Facilidad inicial';

  @override
  String get deckOptionsStartingEaseDescription =>
      'El multiplicador de facilidad con el que comienzan las nuevas tarjetas. De forma\npredeterminada, el botón \'Bien\' en una tarjeta recién aprendida retrasará la\npróxima revisión en 2,5 veces la demora anterior.';

  @override
  String get deckOptionsEasyBonus => 'Bonus para fácil';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Un multiplicador adicional que se aplica al intervalo de revisión de una tarjeta al responder `Fácil`.';

  @override
  String get deckOptionsIntervalModifier => 'Modificador de intervalo';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Este multiplicador se aplica a todas las revisiones y se pueden usar ajustes menores\npara hacer que Anki sea más conservador o agresivo en su planificación. Por favor,\nconsulte el manual antes de cambiar esta opción.';

  @override
  String get deckOptionsHardInterval => 'Intervalo para difícil';

  @override
  String get deckOptionsHardIntervalDescription =>
      'El multiplicador aplicado a un intervalo de revisión al responder \'Difícil\'.';

  @override
  String get deckOptionsNewInterval => 'Intervalo para nuevas';

  @override
  String get deckOptionsNewIntervalDescription =>
      'El multiplicador aplicado a un intervalo de revisión al responder `Otra vez`.';

  @override
  String get noteEditorSave => 'Guardar';

  @override
  String get noteEditorCancel => 'Cancelar';

  @override
  String get noteEditorAdd => 'Añadir';

  @override
  String get noteEditorDone => 'Confirmar';

  @override
  String get cardInfoCardSection => 'Tarjeta';

  @override
  String get cardInfoCardId => 'ID de tarjeta';

  @override
  String get cardInfoNoteId => 'ID de nota';

  @override
  String get cardInfoDeck => 'Mazo';

  @override
  String get cardInfoInterval => 'Intervalo';

  @override
  String get cardInfoReviews => 'Reseñas';

  @override
  String get cardInfoLapses => 'Olvidos';

  @override
  String get cardInfoTags => 'Etiquetas';

  @override
  String get cardInfoAdded => 'Añadidas';

  @override
  String get cardInfoFirstReview => 'Primer repaso';

  @override
  String get cardInfoLatestReview => 'Último repaso';

  @override
  String get cardInfoDueDate => 'Programadas';

  @override
  String get cardInfoStatsInterval => 'Intervalo';

  @override
  String get cardInfoEase => 'Facilidad';

  @override
  String get cardInfoStatsReviews => 'Repasos';

  @override
  String get cardInfoStatsLapses => 'Olvidos';

  @override
  String get cardInfoAverageTime => 'Tiempo de respuesta promedio';

  @override
  String get cardInfoTotalTime => 'Tiempo total';

  @override
  String get cardInfoStatsType => 'Tipo de tarjeta';

  @override
  String get cardInfoNotetype => 'Tipo de nota';

  @override
  String get cardInfoRating => 'Valoración';

  @override
  String get mediaCheck => 'Verificar archivos multimedia';

  @override
  String get mediaCheckLoading => 'Comprobando archivos multimedia…';

  @override
  String get mediaCheckDeleteUnused => 'Eliminar no utilizadas';

  @override
  String get mediaCheckConfirmTrash =>
      '¿Eliminar los archivos multimedia sin usar?';

  @override
  String get mediaCheckRestoreTrash => 'Restaurar Eliminadas';

  @override
  String get mediaCheckEmptyTrash => 'Vacíar Papelera';

  @override
  String get mediaCheckTagMissing => 'Etiquetar Faltantes';

  @override
  String get mediaCheckMissingTag => 'falta-multimedia';

  @override
  String get mediaCheckRetry => 'Verificar archivos multimedia';

  @override
  String get statisticsToday => 'Hoy';

  @override
  String get statisticsYesterday => 'Ayer';

  @override
  String get statisticsEaseGraph => 'Botones de respuesta';

  @override
  String get statisticsDifficultyGraph => 'Dificultad';

  @override
  String get statisticsRetrievabilityGraph => 'Recuperabilidad';

  @override
  String get statisticsStabilityGraph => 'Estabilidad';

  @override
  String get statisticsRangeFilter => 'Intervalo';

  @override
  String get statisticsGraphDailyLoad => 'Carga diaria';

  @override
  String get statisticsGraphBacklog => 'Acumulación';

  @override
  String get statisticsPeriodYesterday => 'Ayer';

  @override
  String get statisticsPeriodWeek => 'La semana pasada';

  @override
  String get statisticsPeriodMonth => 'El mes pasado';

  @override
  String get statisticsPeriodYear => 'El año pasado';

  @override
  String get statisticsPeriodAllTime => 'Periodo entero';

  @override
  String get statisticsTypeLearning => 'Aprendiendo';

  @override
  String get statisticsTypeRelearning => 'Reaprendiendo';

  @override
  String get statisticsTypeYoung => 'Jóvenes';

  @override
  String get statisticsTypeMature => 'Maduras';

  @override
  String get statisticsTypeFiltered => 'Filtrado';

  @override
  String get statisticsRetentionPassed => 'Acertadas';

  @override
  String get statisticsRetentionFailed => 'Fallidas';

  @override
  String get statisticsSavePdf => 'Guardar PDF';

  @override
  String get statisticsPrintAverage => 'Promedio';

  @override
  String get statisticsPrintYes => 'Sí';

  @override
  String get emptyCardsTitle => 'Tarjetas vacías';

  @override
  String get emptyCardsNotFound => 'No hay tarjetas vacías.';

  @override
  String get emptyCardsDelete => 'Eliminar tarjetas vacías…';

  @override
  String get emptyCardsDeleting => 'Eliminando…';
}
