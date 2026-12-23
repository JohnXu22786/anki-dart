// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Galician (`gl`).
class AppLocalizationsGl extends AppLocalizations {
  AppLocalizationsGl([String locale = 'gl']) : super(locale);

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
  String get reviewerBack => 'Reverso';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'Comeza agora';

  @override
  String get tryAgain => 'Téntao de novo';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'Colección non aberta';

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
  String get collectionBasicReversed => 'Básica (e tarxeta invertida)';

  @override
  String get collectionBasicOptionalReversed =>
      'Básica (tarxeta invertida opcional)';

  @override
  String get collectionCloze => 'Oco';

  @override
  String get collectionFront => 'Anverso';

  @override
  String get collectionBack => 'Reverso';

  @override
  String get collectionAddReverse => 'Engadir reverso';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Reverso Extra';

  @override
  String get collectionComments => 'Comentarios';

  @override
  String get collectionCardOne => 'Tarxeta 1';

  @override
  String get collectionCardTwo => 'Tarxeta 2';

  @override
  String get collectionImageOcclusion => 'Oclusión de imaxe';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Imaxe';

  @override
  String get collectionHeader => 'Cabeceira';

  @override
  String get collectionToggleMasks => 'Alternar máscaras';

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
  String get preferencesGeneral => 'Xeral';

  @override
  String get preferencesTheme => 'Esquema de cores';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Claro';

  @override
  String get preferencesThemeDark => 'Escuro';

  @override
  String get preferencesLanguage => 'Idioma';

  @override
  String get preferencesLanguageSystem => 'Idioma do sistema';

  @override
  String get preferencesAccessibility => 'Accesibilidade';

  @override
  String get preferencesBrowser => 'Explorador de tarxetas';

  @override
  String get preferencesBrowserFontSize =>
      'Escalado do texto do explorador de tarxetas';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Amosar nomes dos ficheiros no explorador';

  @override
  String get preferencesControls => 'Controis';

  @override
  String get preferencesGestures => 'Activar xestos';

  @override
  String get preferencesGesturesSummary =>
      'Asignar xestos a accións como responder ou editar tarxetas';

  @override
  String get preferencesReviewer => 'Pantalla de estudo';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Amosar botóns de resposta';

  @override
  String get preferencesHideHardAndEasy =>
      'Ocultar botóns \"Difícil\" e \"Doado\"';

  @override
  String get preferencesCenterVertically => 'Aliñar ao centro';

  @override
  String get preferencesAnswerButtonPosition =>
      'Posición dos botóns de resposta';

  @override
  String get preferencesPositionTop => 'Enriba';

  @override
  String get preferencesPositionBottom => 'Embaixo';

  @override
  String get preferencesPositionHidden => 'Ningún';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'Toque de 9 puntos';

  @override
  String get preferencesCornerGesturesSummary =>
      'Permitir xestos nas esquinas da pantalla';

  @override
  String get preferencesSwipeSensitivity => 'Sensibilidade do esvarado';

  @override
  String get preferencesDoubleTapTimeout => 'Intervalo de tempo do dobre toque';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Perfiles';

  @override
  String get switchProfileTitle => 'Cambiar de perfil';

  @override
  String get addProfile => 'Engadir perfil';

  @override
  String get profileName => 'Nome do perfil';

  @override
  String get profileNameEmptyError => 'O nome do perfil non pode estar baleiro';

  @override
  String profileNameTooLongError(int limit) {
    return 'O nome do perfil debe ter $limit caracteres ou menos';
  }

  @override
  String get add => 'Engadir';

  @override
  String get deckPickerAdd => 'Engadir';

  @override
  String get save => 'Gardar';

  @override
  String get cardTemplateEditorTitle => 'Tipos de tarxetas';

  @override
  String get cardTemplate => 'Modelo';

  @override
  String get cardTemplateFrontTab => 'Pregunta';

  @override
  String get cardTemplateBackTab => 'Resposta';

  @override
  String get cardTemplateStylingTab => 'Estilo';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Inserir campo';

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
  String get cardTemplateQuestion => 'Modelo do anverso';

  @override
  String get cardTemplateAnswer => 'Modelo do reverso';

  @override
  String get cardTemplateCss => 'Estilo';

  @override
  String get cardTemplateSaved => 'Gardáronse os cambios.';

  @override
  String get cardTemplateDiscardTitle => 'Queres descartar os cambios?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Descartar';

  @override
  String get editCardTemplates => 'Editar tarxetas';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get deckPickerCancel => 'Cancelar';

  @override
  String get rename => 'Renomear';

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
  String get close => 'Pechar';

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
  String get deckPickerTitle => 'Barallas';

  @override
  String get deckPickerSyncAccount => 'Sincronizar conta';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Barallas';

  @override
  String get searchDecks => 'Buscar barallas';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Pechar';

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
  String get addReminder => 'Engadir recordatorio';

  @override
  String get editReminder => 'Editar recordatorio de repaso';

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
  String get addDeckReminder => 'Engadir recordatorio';

  @override
  String get addAllDecksReminder => 'Engadir recordatorio';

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
  String get checkDatabase => 'Comprobar base de datos';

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
  String get databaseCheckProgressTitle => 'Comprobar base de datos';

  @override
  String get databaseCheckStageIntegrity => 'Comprobando colección...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Comprobando tarxetas...';

  @override
  String get databaseCheckStageNotes => 'Comprobando notas...';

  @override
  String get databaseCheckStageHistory => 'Comprobando historial...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'Base de datos reconstruída e optimizada.';

  @override
  String get databaseCheckCorrupt => 'The collection database is corrupt.';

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
      other: 'Arranxáronse $count tarxetas con propiedades non válidas.',
      one: 'Arranxouse $count tarxeta con propiedades non válidas.',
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
      other: 'Elimináronse $count tarxetas sen nota.',
      one: 'Eliminouse $count tarxeta sen nota.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixed $count missing decks.',
      one: 'Fixed $count missing deck.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixed $count notes with wrong field count.',
      one: 'Fixed $count note with wrong field count.',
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
      other: 'Elimináronse $count tarxetas sen modelo.',
      one: 'Eliminouse $count tarxeta sen modelo.',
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
      other: 'Fixed $count notes with invalid utf8 characters.',
      one: 'Fixed $count note with invalid utf8 characters.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Repaired $count objects with future timestamps.',
      one: 'Repaired one object with a future timestamp.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Estatísticas';

  @override
  String get statisticsDecks => 'Barallas';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Usa a acción «Comprobar base de datos» e téntao de novo.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Estudar';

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
  String get newCards => 'Novo';

  @override
  String get learningCards => 'Aprendendo';

  @override
  String get reviewCards => 'Pendentes';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Obter barallas compartidas';

  @override
  String get createDeck => 'Crear baralla';

  @override
  String get createFilteredDeck => 'Crear baralla filtrada';

  @override
  String get create => 'Crear';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Novo nome:';

  @override
  String get deckNameExists => 'O nome xa existe';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'Máis antigas primeiro';

  @override
  String get filteredDeckOrderRandom => 'Ao chou';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Intervalos crecentes';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Intervalos decrecentes';

  @override
  String get filteredDeckOrderLapses => 'Máis esquecementos';

  @override
  String get filteredDeckOrderAdded => 'Engadidas hai máis tempo';

  @override
  String get filteredDeckOrderDue => 'Pendentes';

  @override
  String get filteredDeckOrderReverseAdded => 'Últimas engadidas primeiro';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Recuperabilidade crecente';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Recuperabilidade decrecente';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Atraso relativo';

  @override
  String get filter => 'Filtrar';

  @override
  String get search => 'Busca';

  @override
  String get limitTo => 'Limitar a';

  @override
  String get cardsSelectedBy => 'tarxetas seleccionadas por';

  @override
  String get orderAdded => 'Engadidas hai máis tempo';

  @override
  String get orderDue => 'Repaso máis próximo';

  @override
  String get orderRandom => 'Ao chou';

  @override
  String get enableSecondFilter => 'Activar un segundo filtro';

  @override
  String get secondSearch => 'Filtro 2';

  @override
  String get secondLimit => 'Limitar a';

  @override
  String get options => 'Opcións';

  @override
  String get rescheduleCards =>
      'Reprogramar tarxetas en función das miñas escollas nesta baralla';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Crear/actualizar esta baralla mesmo se estivese baleira';

  @override
  String get build => 'Compilación';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Engadir nota';

  @override
  String get browseCards => 'Explorar tarxetas';

  @override
  String get rebuildFilteredDeck => 'Reconstruír';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Renomear baralla';

  @override
  String get createSubdeck => 'Crear baralla secundaria';

  @override
  String get deckOptions => 'Opcións da baralla';

  @override
  String get deckOptionsNewLimit => 'Tarxetas novas/día';

  @override
  String get deckOptionsReviewLimit => 'Repasos máximo/día';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Tarxetas novas/día';

  @override
  String get deckOptionsReviewDeckLimit => 'Repasos máximo/día';

  @override
  String get deckOptionsNewTodayLimit => 'Tarxetas novas/día';

  @override
  String get deckOptionsReviewTodayLimit => 'Repasos máximo/día';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'As novas tarxetas ignoran o límite de repasos';

  @override
  String get deckOptionsApplyAllParentLimits => 'Apply all parent limits';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Retención desexada';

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
  String get deckOptionsLearningStepsTitle => 'Etapas de aprendizaxe';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Set the wait times for new cards while they are being learned. Use s for seconds, m for minutes, h for hours, and d for days.';

  @override
  String get deckOptionsLearningStepsRevert => 'Restore default learning steps';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'The graduating interval should be longer than the final learning step.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Intervalo para pasar';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Intervalo para fácil';

  @override
  String get deckOptionsGraduatingIntervalRevert => 'Restore default interval';

  @override
  String get deckOptionsBurySiblingsTitle => 'Agochar';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'When you study a card, related cards of these types can be hidden until the next day.';

  @override
  String get deckOptionsBurySiblingsRevert => 'Restore default bury settings';

  @override
  String get deckOptionsBuryNew => 'Agochar as tarxetas relacionadas novas';

  @override
  String get deckOptionsBuryNewDescription =>
      'Descarta as novas tarxetas relacionadas ata o día seguinte';

  @override
  String get deckOptionsBuryReviews =>
      'Agochar as tarxetas relacionadas por repasar';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Soterrar as revisións relativas ata o próximo día.';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Agochar as tarxetas relacionadas entre días';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Hide related cards in interday learning until the next day after studying a card.';

  @override
  String get deckOptionsAudioTitle => 'Son';

  @override
  String get deckOptionsAudioRevert => 'Restore default audio settings';

  @override
  String get deckOptionsDisableAutoplay =>
      'Non reproducir sons automaticamente';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'When enabled, Anki will not play audio automatically. It can be played manually by clicking/tapping on an audio icon, or by using the Replay action.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Omitir pregunta ao repetir a resposta';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Whether the question audio should be included when the Replay action is used while looking at the answer side of a card.';

  @override
  String get deckOptionsTimerTitle => 'Timers';

  @override
  String get deckOptionsTimerRevert => 'Restore default timer settings';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'Maximum answer seconds';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'The maximum number of seconds to record for a single review. If an answer exceeds this time (because you stepped away from the screen for example), the time taken will be recorded as the limit you have set.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki can schedule your reviews more efficiently when you keep each question short.';

  @override
  String get deckOptionsShowAnswerTimer => 'Amosar o temporizador de respostas';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'On the Study screen, show a timer that counts the time you\'re taking to study each card.';

  @override
  String get deckOptionsStopTimerOnAnswer => 'Stop on-screen timer on answer';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Whether to stop the on-screen timer when the answer is revealed. This doesn\'t affect statistics.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'The Good interval should not exceed the Easy interval.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'With FSRS enabled, learning steps of one day or longer are not recommended.';

  @override
  String get deckOptionsLapsesTitle => 'períodos';

  @override
  String get deckOptionsRelearningSteps => 'Etapas de reaprendizaxe';

  @override
  String get deckOptionsMinimumLapseInterval => 'Intervalo mínimo';

  @override
  String get deckOptionsLeechThreshold => 'Limiar para samesugas';

  @override
  String get deckOptionsLeechAction => 'Acción de samesugas';

  @override
  String get deckOptionsLeechSuspendCard => 'Suspender tarxeta';

  @override
  String get deckOptionsLeechTagOnly => 'Só as etiquetas';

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
      'The minimum lapse interval should be at least as long as your final relearning step.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Orde de inserción';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Secuencial (tarxetas máis antigas primeiro)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Ao chou';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Random insertion can conflict with the v3 scheduler. Sequential order is recommended.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Días de descanso';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Luns';

  @override
  String get deckOptionsEasyDayTuesday => 'Martes';

  @override
  String get deckOptionsEasyDayWednesday => 'Mércores';

  @override
  String get deckOptionsEasyDayThursday => 'Xoves';

  @override
  String get deckOptionsEasyDayFriday => 'Venres';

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
  String get deckOptionsFsrsPresetTab => 'Perfil de estudo';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Esta baralla';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll =>
      'Optimizar todos os perfís de estudo';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Optimizar todos os perfís de estudo';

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
      other: '$percent% de $reviews repasos',
      one: '$percent% de $reviews repaso',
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
    return 'Preset $current of $total';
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
  String get deckOptionsFsrsHealthCheckRetry => 'Tentar de novo';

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
  String get deckOptionsFsrsLegacyEvaluate => 'Avaliar';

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
  String get deckQuestionAction => 'Question action';

  @override
  String get deckAnswerAction => 'Answer action';

  @override
  String get deckSecondsToShowQuestion => 'Seconds to show question';

  @override
  String get deckSecondsToShowAnswer => 'Seconds to show answer';

  @override
  String get deckWaitForAudio => 'Esperar polo son';

  @override
  String get deckAutoAdvanceShowAnswer => 'Amosar resposta';

  @override
  String get deckAutoAdvanceShowReminder => 'Amosar recordatorio';

  @override
  String get deckAutoAdvanceBuryCard => 'Agochar tarxeta';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Answer Again';

  @override
  String get deckAutoAdvanceAnswerGood => 'Answer Good';

  @override
  String get deckAutoAdvanceAnswerHard => 'Answer Hard';

  @override
  String get deckOptionsDiscardTitle => 'Queres descartar os cambios?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Descartar';

  @override
  String get customStudy => 'Estudo personalizado';

  @override
  String get exportDeck => 'Exportar baralla';

  @override
  String get exportDialogTitle => 'Exportar baralla';

  @override
  String get exportFormat => 'Formato de exportación';

  @override
  String get exportScope => 'Barallas';

  @override
  String get allDecks => 'Todas as barallas';

  @override
  String get exportCollection => 'Anki collection package (.colpkg)';

  @override
  String get exportApkg => 'Baralla Anki';

  @override
  String get exportNotes => 'Notas en texto simple';

  @override
  String get exportCards => 'Tarxetas en texto simple';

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
  String get exportReadyTitle => 'Listo para exportar';

  @override
  String get exportSave => 'Gardar';

  @override
  String get exportShare => 'Compartir';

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
  String get includeScheduling => 'Incluír información de planificación';

  @override
  String get includeDeckConfigs => 'Incluír perfil de estudo da baralla';

  @override
  String get includeMedia => 'Incluír os ficheiros multimedia';

  @override
  String get includeLegacy => 'Support older Anki versions';

  @override
  String get includeHtml => 'Incluír HTML e referencias multimedia';

  @override
  String get includeTags => 'Incluír etiquetas';

  @override
  String get includeDeckName => 'Incluír nome da baralla';

  @override
  String get includeNotetypeName => 'Incluír nome do tipo de nota';

  @override
  String get includeGuid => 'Incluír identificador único';

  @override
  String get unbury => 'Desagochar/anular suspensión';

  @override
  String get createShortcut => 'Crear atallo';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'A túa pantalla de inicio non permite que AnkiDroid engada atallos';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Erro ao engadir atallo: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Editar descrición';

  @override
  String get deckDescriptionLabel => 'Descrición';

  @override
  String get deckDescriptionMarkdown => 'Dar formato Markdown';

  @override
  String get deckDescriptionSaved => 'Actualizouse a descrición';

  @override
  String get deckDescriptionDiscardTitle => 'Queres descartar os cambios?';

  @override
  String get deckDescriptionDiscardMessage => 'Queres descartar os cambios?';

  @override
  String get deckDescriptionDiscard => 'Descartar';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Eliminar baralla';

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
  String get browserSearchHint => 'Buscar';

  @override
  String get browserManageColumns => 'Xestionar columnas';

  @override
  String get browserColumnOptions => 'Xestionar columnas';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Excluír columna';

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
  String get browserHistoryAllCards => 'Todas as tarxetas';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'Ver máis';

  @override
  String get browserHistoryShowLess => 'Ver menos';

  @override
  String get browserHistoryClear => 'Limpar historial';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Colección enteira';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Barallas';

  @override
  String get browserFilterNoteTypes => 'Tipos de nota';

  @override
  String get browserFilterTags => 'Etiquetas';

  @override
  String get browserFilterFlags => 'Bandeiras';

  @override
  String get browserFilterCardStates => 'Estado da tarxeta';

  @override
  String get browserFilterFlagNone => 'Sen bandeira';

  @override
  String get browserFilterFlagRed => 'Vermella';

  @override
  String get browserFilterFlagOrange => 'Laranxa';

  @override
  String get browserFilterFlagGreen => 'Verde';

  @override
  String get browserFilterFlagBlue => 'Azul';

  @override
  String get browserFilterFlagPink => 'Rosa';

  @override
  String get browserFilterFlagTurquoise => 'Turquesa';

  @override
  String get browserFilterFlagPurple => 'Morada';

  @override
  String get browserFilterCardStateNew => 'Novo';

  @override
  String get browserFilterCardStateLearning => 'Aprendendo';

  @override
  String get browserFilterCardStateReview => 'Repasando';

  @override
  String get browserFilterCardStateBuried => 'Agochadas';

  @override
  String get browserFilterCardStateSuspended => 'Suspendidas';

  @override
  String get browserSaveSearch => 'Gardar a busca';

  @override
  String get browserSavedSearches => 'As miñas buscas';

  @override
  String get browserSavedSearchName => 'Nome para a busca actual';

  @override
  String get browserSavedSearchDuplicate => 'O nome xa existe';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Pregunta';

  @override
  String get browserColumnAnswer => 'Resposta';

  @override
  String get browserColumnSortField => 'Campo ordenado';

  @override
  String get browserColumnDeck => 'Baralla';

  @override
  String get browserColumnTags => 'Etiquetas';

  @override
  String get browserColumnCards => 'Tarxetas';

  @override
  String get browserColumnCardType => 'Tipo de tarxeta';

  @override
  String get browserColumnNoteType => 'Tipo de nota';

  @override
  String get browserColumnDue => 'Pendentes';

  @override
  String get browserColumnEase => 'Facilidade';

  @override
  String get browserColumnAverageEase => 'Facilidade media';

  @override
  String get browserColumnCardModified => 'Tarxeta modificada';

  @override
  String get browserColumnCreated => 'Creado';

  @override
  String get browserColumnNoteModified => 'Nota modificada';

  @override
  String get browserColumnInterval => 'Intervalo';

  @override
  String get browserColumnAverageInterval => 'Intervalo medio';

  @override
  String get browserColumnLapses => 'Períodos';

  @override
  String get browserColumnReviews => 'Repasos';

  @override
  String get browserColumnFsrsDifficulty => 'Dificultade';

  @override
  String get browserColumnFsrsRetrievability => 'Recuperabilidade';

  @override
  String get browserColumnFsrsStability => 'Estabilidade';

  @override
  String get browserColumnOriginalPosition => 'Posición';

  @override
  String get browserDueFiltered => '(filtrada)';

  @override
  String get browserNew => 'Novo';

  @override
  String browserDueNew(int count) {
    return 'Nova #$count';
  }

  @override
  String get browserLearning => '(aprendizaxe)';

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
  String get browserMode => 'Alternar tarxetas/notas';

  @override
  String get browserModeCards => 'Tarxetas';

  @override
  String get browserModeNotes => 'Notas';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Estudar';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Esgotouse o tempo de pregunta';

  @override
  String get reviewerAnswerReminder => 'Esgotouse o tempo de resposta';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Amosar resposta';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Gravar';

  @override
  String get reviewerStopVoiceRecording => 'Deter';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Reproducir';

  @override
  String get reviewerStopVoicePlayback => 'Stop voice playback';

  @override
  String get reviewerVoiceSaved => 'Voice recording saved for this card.';

  @override
  String get reviewerVoiceSaveFailed => 'Voice recording could not be saved.';

  @override
  String get reviewerVoicePermissionDenied =>
      'Denegáronse os permisos de micrófono. Por favor, concédeo na aplicación de axustes.';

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
  String get reviewerAgain => 'De novo';

  @override
  String get reviewerHard => 'Difícil';

  @override
  String get reviewerGood => 'Ben';

  @override
  String get reviewerEasy => 'Doado';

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
  String get reviewerTimeboxTitle => 'Límite de tempo acadado';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps cartóns estudados en $duration',
      one: '$reps tarxeta estudada en $duration',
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
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'Téntao de novo';

  @override
  String get browserPreviewMark => 'Marcar';

  @override
  String get browserPreviewFlag => 'Bandeira';

  @override
  String get browserPreviewEdit => 'Editar nota';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Sen bandeira';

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
  String get browserPreviewPrevious => 'Reverso';

  @override
  String get browserPreviewNext => 'Seguinte';

  @override
  String get browserPreviewShowAnswer => 'Amosar resposta';

  @override
  String get browserPreviewBackSideOnly => 'Alternar só reverso';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current de $total';
  }

  @override
  String get browserPreview => 'Vista previa';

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
    return '$action desfeito';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Desfacer $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Refacer $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action desfeito';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Refacer $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Desfacer';

  @override
  String get browserRedoBulkAction => 'Refacer';

  @override
  String get browserSuspend => 'Suspender';

  @override
  String get browserBury => 'Agochar';

  @override
  String get browserDelete => 'Eliminar';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Seleccionar orde de presentación';

  @override
  String get browserSortNoOrdering => 'Sen ordenar';

  @override
  String get browserSortActiveSection => 'Activo';

  @override
  String get browserSortOtherSection => 'Dispoñíbeis';

  @override
  String get browserSortUnavailableSection => 'Non dispoñíbel';

  @override
  String get browserSortUseField =>
      'Non se puido ordenar o contido da tarxeta. Usa o campo ordenado';

  @override
  String get browserSortCardsOnly => 'Só dispoñíbel no modo tarxetas';

  @override
  String get browserSortTextAscending => 'A to Z';

  @override
  String get browserSortTextDescending => 'Z to A';

  @override
  String get browserSortNumericAscending => 'Menor a maior';

  @override
  String get browserSortNumericDescending => 'Maior a menor';

  @override
  String get browserSortDateAscending => 'Máis antigas primeiro';

  @override
  String get browserSortDateDescending => 'Máis novas primeiro';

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
  String get noteEditorTitle => 'Editar nota';

  @override
  String get noteEditorAddTitle => 'Engadir nota';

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
  String get noteEditorSaving => 'Gardando a nota';

  @override
  String get noteEditorSaved => 'Nota gardada';

  @override
  String get noteEditorManageTypes => 'Xestionar tipos de notas';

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
  String get noteEditorTags => 'Etiquetas';

  @override
  String get noteEditorEditTags => 'Editar etiquetas';

  @override
  String get noteEditorAddTag => 'Engadir etiqueta';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Esta etiqueta xa existe';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filtrar etiquetas';

  @override
  String get noteEditorDeck => 'Baralla';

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
  String get noteEditorChooseDeck => 'Seleccionar baralla';

  @override
  String get noteEditorFilterDecks => 'Buscar barallas';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'O primeiro campo está baleiro.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Non se puido engadir: ou non ocultaches ningún elemento, ou o primeiro campo está baleiro.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Os ocos só funcionan en notas de tipo ocos';

  @override
  String get noteEditorFieldNotCloze =>
      'O aniñamento dunha resposta só se pode usar en campos que usan o filtro «cloze:». Este é normalmente o primeiro campo.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Feito';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Eliminando a baralla…';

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
  String get undoDeckDeletion => 'Desfacer';

  @override
  String get redoDeckDeletion => 'Refacer';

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
  String get undoDeckUnbury => 'Desfacer';

  @override
  String get redoDeckUnbury => 'Refacer';

  @override
  String get customStudyCardStateOrTag =>
      'Estudar segundo o estado ou a etiqueta da tarxeta';

  @override
  String get customStudyNewCardsOnly => 'Só tarxetas novas';

  @override
  String get customStudyDueCardsOnly => 'Só as tarxetas pendentes';

  @override
  String get customStudyReviewCardsRandom =>
      'Tódalas tarxetas de repaso ao chou';

  @override
  String get customStudyAllCardsRandom =>
      'Tódalas tarxetas ao chou (non reprogramar)';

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
  String get reviewAhead => 'Adiantar o repaso';

  @override
  String get reviewAheadDays => 'Adiantar o repaso por';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Repasar tarxetas esquecidas';

  @override
  String get forgottenCardsDays => 'Repasar as tarxetas esquecidas nos últimos';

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
  String get previewNewCards => 'Vista previa das tarxetas novas';

  @override
  String get previewNewCardsDays =>
      'Vista previa das tarxetas novas engadidas nos últimos';

  @override
  String get increaseTodaysNewLimit =>
      'Aumentar o límite de tarxetas novas para hoxe';

  @override
  String get increaseTodaysReviewLimit =>
      'Aumentar o límite de repasos para hoxe';

  @override
  String availableNewCards(String countString) {
    return 'Tarxetas novas dispoñíbeis: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Tarxetas dispoñíbeis para repasar: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count en barallas secundarias)';
  }

  @override
  String get ok => 'Aceptar';

  @override
  String get deckPickerOk => 'Aceptar';

  @override
  String get customStudyNoCards =>
      'Ningunha tarxeta coincide cos criterios indicados.';

  @override
  String get day => 'día';

  @override
  String get days => 'días';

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
  String get fsrsSimulatorDesiredRetention => 'Retención desexada';

  @override
  String get fsrsSimulatorAdvanced => 'Configuración avanzada';

  @override
  String get fsrsSimulatorMaxInterval => 'Intervalo máximo';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'As novas tarxetas ignoran o límite de repasos';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Samesugas suspensas';

  @override
  String get fsrsSimulatorLeechThreshold => 'Limiar para samesugas';

  @override
  String get fsrsSimulatorSmooth => 'Smooth graph';

  @override
  String get fsrsSimulatorEasyDays => 'Días de descanso';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simular';

  @override
  String get fsrsSimulatorClearLast => 'Limpar última simulación';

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
  String get fsrsSimulatorRetentionAxis => 'Retención';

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
  String get fsrsSimulatorReviewOrder => 'Clasificación dos repasos';

  @override
  String get fsrsSimulatorOptimalRetention => 'Compute optimal retention';

  @override
  String get fsrsSimulatorComputeOptimalRetention => 'Compute recommendation';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteración: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Retención mínima recomendada: $retention';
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
      'Non se puido determinar unha retención mínima recomendada.';

  @override
  String get fsrsReviewOrderDay => 'Data de repaso, logo ao chou';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Data de repaso, logo baralla';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Baralla, logo data de repaso';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervalos ascendentes';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervalos decrecentes';

  @override
  String get fsrsReviewOrderEaseAscending => 'Facilidade ascentente';

  @override
  String get fsrsReviewOrderEaseDescending => 'Facilidade descendente';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Recuperabilidade crecente';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Recuperabilidade decrecente';

  @override
  String get fsrsReviewOrderRandom => 'Ao chou';

  @override
  String get deckOptionsDisplayOrderTitle => 'Orde de visualización';

  @override
  String get deckOptionsNewGatherPriority => 'Recompilación das tarxetas novas';

  @override
  String get deckOptionsGatherDeck => 'Baralla';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Baralla, logo tarxetas ao chou';

  @override
  String get deckOptionsGatherLowestPosition => 'Posición ascendente';

  @override
  String get deckOptionsGatherHighestPosition => 'Posición descendente';

  @override
  String get deckOptionsGatherRandomNotes => 'Notas ao chou';

  @override
  String get deckOptionsGatherRandomCards => 'Tarxetas ao chou';

  @override
  String get deckOptionsNewCardSortOrder => 'Clasificación das tarxetas novas';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Tipo de tarxeta, logo orde de recompilación';

  @override
  String get deckOptionsSortGather => 'Orde de recompilación';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Tipo de tarxeta, logo ao chou';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Nota ao chou, logo tipo de tarxeta';

  @override
  String get deckOptionsSortRandom => 'Ao chou';

  @override
  String get deckOptionsNewReviewMix => 'Orde das tarxetas novas ao repasar';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Orde das tarxetas en aprendizaxe ao repasar';

  @override
  String get deckOptionsMixWithReviews => 'Mesturar cos repasos';

  @override
  String get deckOptionsMixAfterReviews => 'Amosar despois dos repasos';

  @override
  String get deckOptionsMixBeforeReviews => 'Amosar antes dos repasos';

  @override
  String get deckOptionsReviewOrder => 'Clasificación dos repasos';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Data de repaso, logo ao chou';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Data de repaso, logo baralla';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Baralla, logo data de repaso';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervalos ascendentes';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervalos decrecentes';

  @override
  String get deckOptionsReviewEaseAscending => 'Facilidade ascentente';

  @override
  String get deckOptionsReviewEaseDescending => 'Facilidade descendente';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Tarxetas doadas primeiro';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Tarxetas difíciles primeiro';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Recuperabilidade crecente';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Recuperabilidade decrecente';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Atraso relativo';

  @override
  String get deckOptionsReviewRandom => 'Ao chou';

  @override
  String get deckOptionsReviewAdded => 'Engadidas hai máis tempo';

  @override
  String get deckOptionsReviewReverseAdded => 'Últimas engadidas primeiro';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Avanzado';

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
  String get deckOptionsHistoricalRetention => 'Retención histórica';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'When some of your review history is missing, FSRS needs to fill in the gaps. By default, it will assume that when you did those old reviews, you remembered 90% of the material. If your old retention was appreciably higher or lower than 90%, adjusting this option will allow FSRS to better approximate the missing reviews.\n\nYour review history may be incomplete for two reasons:\n1. Because you\'re using the \'ignore cards reviewed before\' option.\n2. Because you previously deleted review logs to free up space, or imported material from a different SRS program.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'The maximum number of days a review card will wait. When reviews have reached the limit, `Hard`, `Good` and `Easy` will all give the same delay. The shorter you set this, the greater your workload will be.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'A maximum interval less than 6 months is not recommended.';

  @override
  String get deckOptionsStartingEase => 'Facilidade inicial';

  @override
  String get deckOptionsStartingEaseDescription =>
      'The ease multiplier new cards start with. By default, the `Good` button on a newly-learned card will delay the next review by 2.5x the previous delay.';

  @override
  String get deckOptionsEasyBonus => 'Bonus por seren fácil';

  @override
  String get deckOptionsEasyBonusDescription =>
      'An extra multiplier that is applied to a review card\'s interval when you rate it `Easy`.';

  @override
  String get deckOptionsIntervalModifier => 'Modificador do intervalo';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'This multiplier is applied to all reviews, and minor adjustments can be used to make Anki more conservative or aggressive in its scheduling. Please see the manual before changing this option.';

  @override
  String get deckOptionsHardInterval => 'Intervalo para difícil';

  @override
  String get deckOptionsHardIntervalDescription =>
      'The multiplier applied to a review interval when answering `Hard`.';

  @override
  String get deckOptionsNewInterval => 'Intervalo novo';

  @override
  String get deckOptionsNewIntervalDescription =>
      'The multiplier applied to a review interval when answering `Again`.';

  @override
  String get noteEditorSave => 'Gardar';

  @override
  String get noteEditorCancel => 'Cancelar';

  @override
  String get noteEditorAdd => 'Engadir';

  @override
  String get noteEditorDone => 'Confirmar';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Tarxeta';

  @override
  String get cardInfoCardId => 'ID da tarxeta';

  @override
  String get cardInfoNoteId => 'ID da nota';

  @override
  String get cardInfoDeck => 'Baralla';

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
  String get cardInfoReviews => 'Repasos';

  @override
  String get cardInfoLapses => 'Esquecementos';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Etiquetas';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Engadida';

  @override
  String get cardInfoFirstReview => 'Primeiro repaso';

  @override
  String get cardInfoLatestReview => 'Último repaso';

  @override
  String get cardInfoDueDate => 'Programada';

  @override
  String get cardInfoStatsInterval => 'Intervalo';

  @override
  String get cardInfoEase => 'Facilidade';

  @override
  String get cardInfoStatsReviews => 'Repasos';

  @override
  String get cardInfoStatsLapses => 'Esquecementos';

  @override
  String get cardInfoAverageTime => 'Tempo medio de resposta';

  @override
  String get cardInfoTotalTime => 'Tempo total';

  @override
  String get cardInfoStatsType => 'Tipo de tarxeta';

  @override
  String get cardInfoNotetype => 'Tipo de nota';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Cualificación';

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
  String get mediaCheck => 'Comprobar multimedia';

  @override
  String get mediaCheckLoading => 'Verificando multimedia…';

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
  String get mediaCheckDeleteUnused => 'Eliminar non usados';

  @override
  String get mediaCheckConfirmTrash =>
      'Eliminar os ficheiros multimedia non usados?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Restaurar eliminados';

  @override
  String get mediaCheckEmptyTrash => 'Baleirar papeleira';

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
  String get mediaCheckRetry => 'Comprobar multimedia';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Hoxe';

  @override
  String get statisticsYesterday => 'Onte';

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
  String get statisticsEaseGraph => 'Botóns de resposta';

  @override
  String get statisticsDifficultyGraph => 'Dificultade';

  @override
  String get statisticsRetrievabilityGraph => 'Recuperabilidade';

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
  String get statisticsRangeFilter => 'Intervalo';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Carga cotiá';

  @override
  String get statisticsGraphBacklog => 'Acumulado';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Onte';

  @override
  String get statisticsPeriodWeek => 'A semana pasada';

  @override
  String get statisticsPeriodMonth => 'O mes pasado';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'O ano pasado';

  @override
  String get statisticsPeriodAllTime => 'Sempre';

  @override
  String get statisticsTypeLearning => 'Aprendendo';

  @override
  String get statisticsTypeRelearning => 'Reaprendendo';

  @override
  String get statisticsTypeYoung => 'Mozas';

  @override
  String get statisticsTypeMature => 'Maduras';

  @override
  String get statisticsTypeFiltered => 'Filtradas';

  @override
  String get statisticsHoursTotal => 'Total';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Atinadas';

  @override
  String get statisticsRetentionFailed => 'Falladas';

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
  String get statisticsSavePdf => 'Gardar en PDF';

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
  String get statisticsPrintNo => 'Non';

  @override
  String get emptyCardsTitle => 'Tarxetas baleiras';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Non hai tarxetas baleiras.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Eliminar as tarxetas baleiras';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Eliminando...';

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
