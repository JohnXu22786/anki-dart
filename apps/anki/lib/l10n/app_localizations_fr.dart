// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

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
  String get reviewerBack => 'Précédent';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'Commencer';

  @override
  String get tryAgain => 'Essayez à nouveau';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'La collection n’est pas ouverte';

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
  String get collectionDefaultDeck => 'Par défaut';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Généralités (deux sens)';

  @override
  String get collectionBasicOptionalReversed =>
      'Basique (carte inversée optionnelle)';

  @override
  String get collectionCloze => 'Texte à trous';

  @override
  String get collectionFront => 'Recto';

  @override
  String get collectionBack => 'Verso';

  @override
  String get collectionAddReverse => 'Ajouter le verso';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Verso Extra';

  @override
  String get collectionComments => 'Commentaires';

  @override
  String get collectionCardOne => 'Carte 1';

  @override
  String get collectionCardTwo => 'Carte 2';

  @override
  String get collectionImageOcclusion => 'Schéma à remplir';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Image';

  @override
  String get collectionHeader => 'En-tête';

  @override
  String get collectionToggleMasks => 'Activer/Désactiver les Masques';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Préférences';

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
  String get preferencesGeneral => 'Général';

  @override
  String get preferencesTheme => 'Thème';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Lumineux';

  @override
  String get preferencesThemeDark => 'Sombre';

  @override
  String get preferencesLanguage => 'Langue';

  @override
  String get preferencesLanguageSystem => 'Langue du système';

  @override
  String get preferencesAccessibility => 'Accessibilité';

  @override
  String get preferencesBrowser => 'Navigateur de cartes';

  @override
  String get preferencesBrowserFontSize =>
      'Échelle de la police de l’explorateur';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Afficher les noms de fichiers dans le navigateur de cartes';

  @override
  String get preferencesControls => 'Contrôles';

  @override
  String get preferencesGestures => 'Activer les gestes';

  @override
  String get preferencesGesturesSummary =>
      'Assigner des gestes à des actions comme répondre et éditer des cartes.';

  @override
  String get preferencesReviewer => 'Écran de révision';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Afficher les boutons réponse';

  @override
  String get preferencesHideHardAndEasy =>
      'Masquer les boutons « dur» et « facile»';

  @override
  String get preferencesCenterVertically => 'Aligner au centre';

  @override
  String get preferencesAnswerButtonPosition =>
      'Position des boutons de réponse';

  @override
  String get preferencesPositionTop => 'Haut';

  @override
  String get preferencesPositionBottom => 'Bas';

  @override
  String get preferencesPositionHidden => 'Aucun';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'Écran tactile à 9 points';

  @override
  String get preferencesCornerGesturesSummary =>
      'Autoriser les gestes dans les coins de l\'écran';

  @override
  String get preferencesSwipeSensitivity => 'Sensibilité des gestes';

  @override
  String get preferencesDoubleTapTimeout =>
      'Temps d\'intervalle de l\'appui double';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Comptes';

  @override
  String get switchProfileTitle => 'Changer de profil';

  @override
  String get addProfile => 'Ajouter un profil';

  @override
  String get profileName => 'Nom du profil';

  @override
  String get profileNameEmptyError => 'Le nom du profil ne peut pas être vide';

  @override
  String profileNameTooLongError(int limit) {
    return 'Le nom du profil doit compter  $limit caractères ou moins.';
  }

  @override
  String get add => 'Ajouter';

  @override
  String get deckPickerAdd => 'Ajouter';

  @override
  String get save => 'Enregistrer';

  @override
  String get cardTemplateEditorTitle => 'Types de cartes';

  @override
  String get cardTemplate => 'Modèle';

  @override
  String get cardTemplateFrontTab => 'Question';

  @override
  String get cardTemplateBackTab => 'Réponse';

  @override
  String get cardTemplateStylingTab => 'Styles';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Ajouter un champ';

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
  String get cardTemplateQuestion => 'Modèle du recto';

  @override
  String get cardTemplateAnswer => 'Modèle du verso';

  @override
  String get cardTemplateCss => 'Styles';

  @override
  String get cardTemplateSaved => 'Changements sauvegardés.';

  @override
  String get cardTemplateDiscardTitle => 'Perdre les changements ?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Abandonner';

  @override
  String get editCardTemplates => 'Modifier les cartes';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Annuler';

  @override
  String get deckPickerCancel => 'Annuler';

  @override
  String get rename => 'Renommer';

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
  String get close => 'Fermer';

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
  String get deckPickerTitle => 'Paquets';

  @override
  String get deckPickerSyncAccount => 'Compte de synchronisation';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Paquets';

  @override
  String get searchDecks => 'Rechercher dans les paquets';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Fermer';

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
  String get addReminder => 'Ajouter un rappel';

  @override
  String get editReminder => 'Modifier le rappel de révision';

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
  String get addDeckReminder => 'Ajouter un rappel';

  @override
  String get addAllDecksReminder => 'Ajouter un rappel';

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
  String get checkDatabase => 'Vérifier la base de données';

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
  String get databaseCheckProgressTitle => 'Vérifier la base de données';

  @override
  String get databaseCheckStageIntegrity => 'Vérification de la collection...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Vérification des cartes...';

  @override
  String get databaseCheckStageNotes => 'Vérification des notes...';

  @override
  String get databaseCheckStageHistory => 'Vérification de l\'historique...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'La base de données est reconstruite et optimisée.';

  @override
  String get databaseCheckCorrupt =>
      'Le fichier de la collection est corrompu. Restaurez le à partir d\'une sauvegarde automatique.';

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
      other: 'Corrigé $count cartes invalides.',
      one: 'Corrigé $count carte invalide.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ajouté l\'heure de la dernière révision à $count cartes.',
      one: 'Ajouté l\'heure de la dernière révision à $count carte.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cartes $count supprimées avec une note manquante.',
      one: 'Carte $count supprimée avec une note manquante.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count decks manquants réparés.',
      one: 'Un deck manquant réparé.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count notes fixées car elles avaient un mauvais nombre de champs.',
      one: 'Une note fixée car elle avait un mauvais nombre de champs.',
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
      other: '$count cartes supprimées car leurs types étaient en double.',
      one: 'Une carte supprimée car son type était en double.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartes sans modèle supprimées.',
      one: '$count carte sans modèle supprimée.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count revues ont été réparés car leurs propriétés étaient invalides.',
      one: 'Une revue a été réparé car ses propriétés étaient invalides.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'notes réparées avec des caractères utf8 invalides',
      one: 'note réparée avec des caractères utf8 invalides',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objets corrigés avec un horodatage dans le futur.',
      one: '$count objet corrigé avec un horodatage dans le futur.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statistiques';

  @override
  String get statisticsDecks => 'Paquets';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'S\'il vous plaît, essayez la fonction \"Vérifier la base de données\", et réessayez à nouveau.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Réviser';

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
  String get newCards => 'Nouvelle';

  @override
  String get learningCards => 'À repasser';

  @override
  String get reviewCards => 'À faire';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Télécharger des paquets partagés';

  @override
  String get createDeck => 'Créer un paquet';

  @override
  String get createFilteredDeck => 'Créer un paquet filtré';

  @override
  String get create => 'Créer';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Nouveau nom :';

  @override
  String get deckNameExists => 'Le nom existe déjà';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Les plus anciennement vues d’abord';

  @override
  String get filteredDeckOrderRandom => 'Au hasard';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Intervalles croissants';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Intervalles décroissants';

  @override
  String get filteredDeckOrderLapses =>
      'Les plus difficiles (en nombre de faux pas)';

  @override
  String get filteredDeckOrderAdded => 'Ordre d’ajout';

  @override
  String get filteredDeckOrderDue => 'À faire';

  @override
  String get filteredDeckOrderReverseAdded => 'Les derniers ajouts d’abord';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Retrouvabilité ascendante';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Retrouvabilité descendante';

  @override
  String get filteredDeckOrderRelativeOverdueness =>
      'Échéance dépassée relative';

  @override
  String get filter => 'Filtrer';

  @override
  String get search => 'Chercher';

  @override
  String get limitTo => 'Limiter à';

  @override
  String get cardsSelectedBy => 'cartes sélectionnées par';

  @override
  String get orderAdded => 'Ordre d’ajout';

  @override
  String get orderDue => 'Ordre des échéances';

  @override
  String get orderRandom => 'Au hasard';

  @override
  String get enableSecondFilter => 'Activer un second filtre';

  @override
  String get secondSearch => 'Filtre 2';

  @override
  String get secondLimit => 'Limiter à';

  @override
  String get options => 'Options';

  @override
  String get rescheduleCards =>
      'Replanifier les cartes selon mes réponses dans ce paquet';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Créer/Mettre à jour ce paquet même s\'il est vide';

  @override
  String get build => 'Générer';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Ajouter une note';

  @override
  String get browseCards => 'Parcourir les cartes';

  @override
  String get rebuildFilteredDeck => 'Reconstruire';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Renommer le paquet';

  @override
  String get createSubdeck => 'Créer un sous-paquet';

  @override
  String get deckOptions => 'Options du paquet';

  @override
  String get deckOptionsNewLimit => 'Nouvelles cartes par jour';

  @override
  String get deckOptionsReviewLimit => 'Quota de révisions journalières';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Nouvelles cartes par jour';

  @override
  String get deckOptionsReviewDeckLimit => 'Quota de révisions journalières';

  @override
  String get deckOptionsNewTodayLimit => 'Nouvelles cartes par jour';

  @override
  String get deckOptionsReviewTodayLimit => 'Quota de révisions journalières';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Les nouvelles cartes ignorent la limite de révisions';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'Les limites commencent à partir du paquet parent';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Rétention souhaitée';

  @override
  String get deckOptionsIgnoreBeforeDate => 'Ignorer les révisions avant';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Si cette option est activée, les cartes examinées avant la date indiquée seront ignorées lors de l\'optimisation des paramètres FSRS.\nCela peut être utile si vous avez importé les données de planification de quelqu\'un d\'autre ou si vous avez changé la façon dont vous utilisez les boutons de réponse.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Replanifier les cartes lors d\'un changement';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'En fonction de la rétention souhaitée, cette option peut entraîner l\'arrivée à échéance immédiate d\'un grand nombre de cartes. Elle n\'est donc pas recommandée lorsque vous passez pour la première fois de SM2 à FSRS.\nUtilisez cette option avec parcimonie, car elle ajoutera une entrée de révision à chacune de vos cartes et augmentera la taille de votre collection.';

  @override
  String get deckOptionsLearningStepsTitle => 'Étapes d\'apprentissage';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Un ou plusieurs délais, séparés par des espaces. Le premier délai (par défaut 1 minute) sera appliqué quand vous noterez une nouvelle carte comme étant `À revoir`. Le bouton `Correct` passera à l\'étape suivante (par défaut 10 minutes). Une fois ces étapes franchies, la carte deviendra une carte de révision, et apparaîtra un autre jour. Les délais peuvent être en minutes (par ex. `5m`), ou en jours (par ex. `2d`), mais les heures (par ex. `1h`) ou les secondes (par ex. `30s`) sont également valides.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Restaurer les paramètres par défauts.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'L\'intervalle de graduation devrait être au moins aussi long que votre dernière étape d\'apprentissage.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Intervalle de passe';

  @override
  String get deckOptionsGraduatingIntervalEasy =>
      'Intervalle pour les cartes faciles';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Restaurer les paramètres par défauts.';

  @override
  String get deckOptionsBurySiblingsTitle => 'Enfouissement';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Dans quelle mesure les autres cartes liées à la même note (par ex. cartes inversées, mots de textes à trous adjacents) doivent être retardées jusqu\'au lendemain.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Restaurer les paramètres par défauts.';

  @override
  String get deckOptionsBuryNew => 'Enfouir les nouvelles cartes sœurs';

  @override
  String get deckOptionsBuryNewDescription =>
      'Enfouir les nouvelles cartes associées jusqu’au prochain jour';

  @override
  String get deckOptionsBuryReviews => 'Enfouir les cartes sœurs à réviser';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Enfouir les cartes à réviser associées jusqu’au prochain jour';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Enfouir les cartes sœurs en cours d\'apprentissage';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Dans quelle mesure les autres cartes `en apprentissage` liées à la même note\navec un intervalle supérieur à 1 jour doivent être retardées jusqu\'au lendemain.';

  @override
  String get deckOptionsAudioTitle => 'Audio';

  @override
  String get deckOptionsAudioRevert => 'Restaurer les paramètres par défauts.';

  @override
  String get deckOptionsDisableAutoplay =>
      'Ne pas lire les fichiers audio automatiquement';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Si activé, Anki ne jouera pas les sons automatiquement.\nCela peut être effectué manuellement en cliquant/appuyant sur une icône sonore, ou en utilisant l\'action de réécoute audio.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Passer la question quand la réponse est rejouée';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Si le son de la question doit être inclus lorsque l\'action Replay est\nutilisée pendant que l\'on regarde le côté réponse d\'une carte.';

  @override
  String get deckOptionsTimerTitle => 'Chronomètre';

  @override
  String get deckOptionsTimerRevert => 'Restaurer les paramètres par défauts.';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'Temps de réponse maximum';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Le nombre maximum de secondes à enregistrer pour une seule révision. Si une réponse\ndépasse ce temps (parce que vous vous êtes éloigné de l\'écran par exemple),\nle temps pris sera enregistré comme la limite que vous avez fixée.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki peut planifier vos révisions plus efficacement lorsque vous gardez chaque question courte.';

  @override
  String get deckOptionsShowAnswerTimer => 'Afficher le chronomètre';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Dans l\'écran de révision, affichez une minuterie qui compte le nombre de secondes que vous\npassez pour revoir chaque carte.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Arrêter le chronomètre avec la réponse';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'S\'il faut arrêter le chronomètre quand réponse est révélée.\nCela n\'affecte pas les statistiques.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'L\'intervalle facile devrait être au moins aussi long que l\'intervalle gradué.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Lorsque le FSRS est activé, les étapes d\'1 jour ou plus ne sont pas recommandées.';

  @override
  String get deckOptionsLapsesTitle => 'faux pas';

  @override
  String get deckOptionsRelearningSteps => 'Étapes de ré-apprentissage';

  @override
  String get deckOptionsMinimumLapseInterval => 'Intervalle minimum';

  @override
  String get deckOptionsLeechThreshold => 'Seuil de pénibilité';

  @override
  String get deckOptionsLeechAction => 'Traitement des pénibles';

  @override
  String get deckOptionsLeechSuspendCard => 'Suspendre la carte';

  @override
  String get deckOptionsLeechTagOnly => 'Taguer (*)';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Restaurer les paramètres par défauts.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Lorsque le FSRS est activé, les étapes d\'1 jour ou plus ne sont pas recommandées.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'L\'intervalle minimal devrait être au moins aussi long que votre étape finale de réapprentissage.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Ordre d\'insertion';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Séquentiel (les plus anciennes cartes d\'abord)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Aléatoire';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Avec le planificateur v3, il est préférable de laisser ce paramètre en séquentiel, et d\'ajuster plutôt le nouvel ordre de rassemblement des cartes.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Jours faciles';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Lundi';

  @override
  String get deckOptionsEasyDayTuesday => 'Mardi';

  @override
  String get deckOptionsEasyDayWednesday => 'Mercredi';

  @override
  String get deckOptionsEasyDayThursday => 'Jeudi';

  @override
  String get deckOptionsEasyDayFriday => 'Vendredi';

  @override
  String get deckOptionsEasyDaySaturday => 'Samedi';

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
  String get deckOptionsEasyDaySunday => 'Dimanche';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimum';

  @override
  String get deckOptionsEasyDayReduced => 'Réduit';

  @override
  String get deckOptionsEasyDayNormal => 'Normal';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Au moins un jour doit être paramétré sur \"Normal\".';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Les révisions existantes ne seront pas re-planifiées sauf si \'Replanifier les cartes lors d\'un changement\' est activé dans les options FSRS.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Préréglage';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Ce paquet';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimiser tous les préréglages';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Optimiser tous les préréglages';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Optimiser les paramètres du FSRS';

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
      other: '$percent% de $reviews révisions',
      one: '$percent% de $reviews révision',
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
    return 'Optimisation des préréglages $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews révisions',
      one: '$reviews révision',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent =>
      'Optimiser les paramètres du FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Paramètres du FSRS';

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
      'Les paramètres FSRS fournis sont invalides. Laissez les vides pour utiliser les paramètres par défaut.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Vérifier la santé lors de l\'optimisation';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Réessayer';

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
      'Les paramètres du FSRS semblent actuellement être optimaux.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Aucune révision trouvée. Merci de vérifier que ce préréglage est assigné à tous les paquets que vous souhaitez optimiser (sous-paquets compris) et réessayez.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Bilan de santé :\nFSRS peut bien s\'adapter à votre mémoire.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Bilan de santé:\nVotre mémoire est difficile à prévoir pour FSRS. Recommandations :\n- Suspendez ou reformulez les cartes que vous oubliez constamment.\n- Utilisez les boutons de réponse de manière cohérente. Gardez à l\'esprit que \"Difficile\" est une note passable, pas une note d\'échec.\n- Comprenez avant de mémoriser.\nSi vous suivez ces suggestions, les performances s\'amélioreront généralement dans les prochains mois.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Évaluer';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Annuler';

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
      'Aucune révision trouvée. Merci de vérifier que ce préréglage est assigné à tous les paquets que vous souhaitez optimiser (sous-paquets compris) et réessayez.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'L\'historique des révisions est insuffisant pour effectuer cette opération.';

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
  String get deckQuestionAction => 'Action de la question';

  @override
  String get deckAnswerAction => 'Action de la réponse';

  @override
  String get deckSecondsToShowQuestion =>
      'Temps d\'affichage de la question en secondes';

  @override
  String get deckSecondsToShowAnswer =>
      'Temps d\'affichage de la réponse en secondes';

  @override
  String get deckWaitForAudio => 'Attendre l\'audio';

  @override
  String get deckAutoAdvanceShowAnswer => 'Afficher la réponse';

  @override
  String get deckAutoAdvanceShowReminder => 'Afficher le rappel';

  @override
  String get deckAutoAdvanceBuryCard => 'Enfouir la carte';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Réponse à revoir';

  @override
  String get deckAutoAdvanceAnswerGood => 'Réponse correcte';

  @override
  String get deckAutoAdvanceAnswerHard => 'Réponse difficile';

  @override
  String get deckOptionsDiscardTitle => 'Perdre les changements ?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Jeter';

  @override
  String get customStudy => 'Révisions personnalisées';

  @override
  String get exportDeck => 'Exporter le paquet';

  @override
  String get exportDialogTitle => 'Exporter le paquet';

  @override
  String get exportFormat => 'Format d’exportation';

  @override
  String get exportScope => 'Paquets';

  @override
  String get allDecks => 'Tous les paquets';

  @override
  String get exportCollection => 'Collection des paquets Anki';

  @override
  String get exportApkg => 'Paquet de paquets Anki';

  @override
  String get exportNotes => 'Notes en texte';

  @override
  String get exportCards => 'Cartes avec texte en clair';

  @override
  String get export => 'Exporter';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Importer';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Importation du fichier...';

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
  String get exportReadyTitle => 'Exportation prête';

  @override
  String get exportSave => 'Enregistrer';

  @override
  String get exportShare => 'Partager';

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
  String get includeScheduling => 'Inclure les données de planification';

  @override
  String get includeDeckConfigs => 'Inclure les préréglages';

  @override
  String get includeMedia => 'Inclure les médias';

  @override
  String get includeLegacy =>
      'Gérer la compatibilité avec les versions antérieures d\'Anki (fichiers plus lents et/ou plus lourds)';

  @override
  String get includeHtml => 'Inclure le HTML et les références vers les médias';

  @override
  String get includeTags => 'Inclure les étiquettes';

  @override
  String get includeDeckName => 'Inclure le nom du paquet';

  @override
  String get includeNotetypeName => 'Inclure le nom du type de note';

  @override
  String get includeGuid => 'Inclure l\'identifiant unique';

  @override
  String get unbury => 'Déterrer/Enlever la suspension';

  @override
  String get createShortcut => 'Créer un raccourci';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Votre écran d\'accueil ne permet pas à AnkiDroid d\'ajouter des raccourcis';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Erreur lors de l\'ajout du raccourci : $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Modifier la description';

  @override
  String get deckDescriptionLabel => 'Description';

  @override
  String get deckDescriptionMarkdown => 'Formater en Markdown';

  @override
  String get deckDescriptionSaved => 'Description mise à jour';

  @override
  String get deckDescriptionDiscardTitle => 'Perdre les changements ?';

  @override
  String get deckDescriptionDiscardMessage => 'Perdre les changements ?';

  @override
  String get deckDescriptionDiscard => 'Jeter';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Supprimer le paquet';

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
  String get browserSearchHint => 'Recherche';

  @override
  String get browserManageColumns => 'Gérer les colonnes';

  @override
  String get browserColumnOptions => 'Gérer les colonnes';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Exclure la colonne';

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
  String get browserHistoryAllCards => 'Toutes les cartes';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'Voir plus';

  @override
  String get browserHistoryShowLess => 'Voir moins';

  @override
  String get browserHistoryClear => 'Supprimer l\'historique';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Toute la collection';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Paquets';

  @override
  String get browserFilterNoteTypes => 'Types de notes';

  @override
  String get browserFilterTags => 'Étiquettes';

  @override
  String get browserFilterFlags => 'Marqueurs';

  @override
  String get browserFilterCardStates => 'État de la carte';

  @override
  String get browserFilterFlagNone => 'Aucun marqueur';

  @override
  String get browserFilterFlagRed => 'Rouge';

  @override
  String get browserFilterFlagOrange => 'Orange';

  @override
  String get browserFilterFlagGreen => 'Vert';

  @override
  String get browserFilterFlagBlue => 'Bleu';

  @override
  String get browserFilterFlagPink => 'Rose';

  @override
  String get browserFilterFlagTurquoise => 'Turquoise';

  @override
  String get browserFilterFlagPurple => 'Violet';

  @override
  String get browserFilterCardStateNew => 'Nouvelle';

  @override
  String get browserFilterCardStateLearning => 'À repasser';

  @override
  String get browserFilterCardStateReview => 'Révision';

  @override
  String get browserFilterCardStateBuried => 'Enfouies';

  @override
  String get browserFilterCardStateSuspended => 'Suspendues';

  @override
  String get browserSaveSearch => 'Enregistrer la recherche';

  @override
  String get browserSavedSearches => 'Mes recherches';

  @override
  String get browserSavedSearchName => 'Nom de la recherche en cours';

  @override
  String get browserSavedSearchDuplicate => 'Ce nom existe déjà !';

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
  String get browserColumnAnswer => 'Réponse';

  @override
  String get browserColumnSortField => 'Trier selon le champ';

  @override
  String get browserColumnDeck => 'Paquet';

  @override
  String get browserColumnTags => 'Étiquettes';

  @override
  String get browserColumnCards => 'Cartes';

  @override
  String get browserColumnCardType => 'Type de carte';

  @override
  String get browserColumnNoteType => 'Type de note';

  @override
  String get browserColumnDue => 'À faire';

  @override
  String get browserColumnEase => 'Facilité';

  @override
  String get browserColumnAverageEase => 'Facilité moyenne';

  @override
  String get browserColumnCardModified => 'Carte modifiée';

  @override
  String get browserColumnCreated => 'Créée';

  @override
  String get browserColumnNoteModified => 'Note modifiée';

  @override
  String get browserColumnInterval => 'Intervalle';

  @override
  String get browserColumnAverageInterval => 'Intervalle moyen';

  @override
  String get browserColumnLapses => 'Echecs';

  @override
  String get browserColumnReviews => 'Révisions';

  @override
  String get browserColumnFsrsDifficulty => 'Difficulté';

  @override
  String get browserColumnFsrsRetrievability => 'Retrouvabilité';

  @override
  String get browserColumnFsrsStability => 'Stabilité';

  @override
  String get browserColumnOriginalPosition => 'Position';

  @override
  String get browserDueFiltered => '(filtrée)';

  @override
  String get browserNew => 'Nouvelle';

  @override
  String browserDueNew(int count) {
    return 'Nouvelle n°$count';
  }

  @override
  String get browserLearning => '(apprentissage)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount seconde';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count secondes',
      one: '$count seconde',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount minute';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count minutes',
      one: '$count minute',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount heure';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count heures',
      one: '$count heure',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount jour';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count jours',
      one: '$count jour',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount mois';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count mois',
      one: '$count mois',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount an';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ans',
      one: '$count an',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Afficher les cartes/notes';

  @override
  String get browserModeCards => 'Cartes';

  @override
  String get browserModeNotes => 'Notes';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Réviser';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Temps écoulé pour la question';

  @override
  String get reviewerAnswerReminder => 'Temps de réponse écoulé';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Afficher la réponse';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Enregistrer';

  @override
  String get reviewerStopVoiceRecording => 'Arrêter';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Lecture';

  @override
  String get reviewerStopVoicePlayback => 'Stop voice playback';

  @override
  String get reviewerVoiceSaved => 'Voice recording saved for this card.';

  @override
  String get reviewerVoiceSaveFailed => 'Voice recording could not be saved.';

  @override
  String get reviewerVoicePermissionDenied =>
      'Accès au micro refusé. Autorisez l’accès dans les réglages de l’application';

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
  String get reviewerAgain => 'Encore';

  @override
  String get reviewerHard => 'Difficile';

  @override
  String get reviewerGood => 'Correct';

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
  String get reviewerTimeboxTitle => 'Le temps imparti est écoulé';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps cartes étudiées en $duration',
      one: '$reps carte étudiée en $duration',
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
  String get reviewerTimeboxContinue => 'Continuer';

  @override
  String get reviewerTimeboxFinish => 'Terminer';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'Essayez à nouveau';

  @override
  String get browserPreviewMark => 'Marquer/démarquer';

  @override
  String get browserPreviewFlag => 'Marquer';

  @override
  String get browserPreviewEdit => 'Modifier la note';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Aucun marqueur';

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
  String get browserPreviewPrevious => 'Précédent';

  @override
  String get browserPreviewNext => 'Suivant';

  @override
  String get browserPreviewShowAnswer => 'Afficher la réponse';

  @override
  String get browserPreviewBackSideOnly => 'Activer uniquement le verso';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current sur $total';
  }

  @override
  String get browserPreview => 'Aperçu';

  @override
  String get browserEdit => 'Modifier';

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
    return '$action annulée';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Annuler $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Rétablir $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action annulée';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Rétablir $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Annuler';

  @override
  String get browserRedoBulkAction => 'Rétablir';

  @override
  String get browserSuspend => 'Suspendre';

  @override
  String get browserBury => 'Enfouir';

  @override
  String get browserDelete => 'Supprimer';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Choisir l\'ordre d\'affichage';

  @override
  String get browserSortNoOrdering => 'Aucun tri';

  @override
  String get browserSortActiveSection => 'Actif';

  @override
  String get browserSortOtherSection => 'Disponible';

  @override
  String get browserSortUnavailableSection => 'Indisponible';

  @override
  String get browserSortUseField =>
      'Le contenu des cartes ne peut pas être trié. Utiliser le tri par champ';

  @override
  String get browserSortCardsOnly => 'Seulement disponible dans le mode carte';

  @override
  String get browserSortTextAscending => 'A to Z';

  @override
  String get browserSortTextDescending => 'Z to A';

  @override
  String get browserSortNumericAscending => 'Croissant';

  @override
  String get browserSortNumericDescending => 'Décroissant';

  @override
  String get browserSortDateAscending => 'Plus ancien en premier';

  @override
  String get browserSortDateDescending => 'Plus récent en premier';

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
  String get noteEditorTitle => 'Modifier la note';

  @override
  String get noteEditorAddTitle => 'Ajouter une note';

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
  String get noteEditorSaving => 'Enregistrer la note';

  @override
  String get noteEditorSaved => 'Note sauvegardée';

  @override
  String get noteEditorManageTypes => 'Gérer les types de note';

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
  String get noteEditorTags => 'Étiquettes';

  @override
  String get noteEditorEditTags => 'Modifier les étiquettes';

  @override
  String get noteEditorAddTag => 'Ajouter une étiquette';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Le mot-clé existe déjà';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filtrer les étiquettes';

  @override
  String get noteEditorDeck => 'Paquet';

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
  String get noteEditorNoteType => 'Type de note';

  @override
  String get noteEditorChooseDeck => 'Choisir le paquet';

  @override
  String get noteEditorFilterDecks => 'Rechercher dans les paquets';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Le premier champ est vide';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Impossible d\'ajouter. Soit vous n\'avez pas ajouté d\'occlusion, soit le premier champ est vide.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Les textes à trous ne fonctionneront que sur une carte de type Cloze';

  @override
  String get noteEditorFieldNotCloze =>
      'Vous pouvez uniquement cacher des mots dans un champs qui utilise le filtre \'cloze:\'. C\'est généralement le premier champ.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Terminé';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Suppression du paquet…';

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
  String get undoDeckDeletion => 'Annuler';

  @override
  String get redoDeckDeletion => 'Rétablir';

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
  String get undoDeckUnbury => 'Annuler';

  @override
  String get redoDeckUnbury => 'Rétablir';

  @override
  String get customStudyCardStateOrTag => 'Étude par carte ou par étiquette';

  @override
  String get customStudyNewCardsOnly => 'Seulement les nouvelles cartes';

  @override
  String get customStudyDueCardsOnly => 'Seulement les cartes dues';

  @override
  String get customStudyReviewCardsRandom =>
      'Toutes les cartes à revoir dans un ordre aléatoire';

  @override
  String get customStudyAllCardsRandom =>
      'Toutes les cartes dans un ordre aléatoire (ne pas replanifier)';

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
  String get reviewAhead => 'Avancer la révision';

  @override
  String get reviewAheadDays => 'Avancer la révision de';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Revoir les cartes oubliées';

  @override
  String get forgottenCardsDays =>
      'Revoir les cartes oubliées la dernière fois';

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
  String get previewNewCards => 'Aperçu des nouvelles cartes';

  @override
  String get previewNewCardsDays =>
      'Prévisualiser les nouvelles cartes ajoutées ces derniers';

  @override
  String get increaseTodaysNewLimit => 'Accroître le quota de nouvelles cartes';

  @override
  String get increaseTodaysReviewLimit =>
      'Accroître le quota de cartes à revoir';

  @override
  String availableNewCards(String countString) {
    return 'Nouvelles cartes disponibles : $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Cartes à réviser disponibles : $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count dans les sous-paquets)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Aucune carte ne remplit les critères demandés.';

  @override
  String get day => 'jour';

  @override
  String get days => 'jours';

  @override
  String get fsrsSimulatorTitle => 'Simulateur FSRS (expérimental)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'Simulateur de rétention souhaitée FSRS (Expérimental)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Nombre de jours à simuler';

  @override
  String get fsrsSimulatorExtraCards => 'Cartes supplémentaires à simuler';

  @override
  String get fsrsSimulatorDesiredRetention => 'Rétention souhaitée';

  @override
  String get fsrsSimulatorAdvanced => 'Paramètres avancés';

  @override
  String get fsrsSimulatorMaxInterval => 'Intervalle maximum';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Les nouvelles cartes ignorent la limite de révisions';

  @override
  String get fsrsSimulatorSuspendLeeches =>
      'Suspendre les cartes pénibles (cartes « sangsue »)';

  @override
  String get fsrsSimulatorLeechThreshold => 'Seuil de pénibilité';

  @override
  String get fsrsSimulatorSmooth => 'Lisser le graphique';

  @override
  String get fsrsSimulatorEasyDays => 'Jours faciles';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simuler';

  @override
  String get fsrsSimulatorClearLast => 'Supprimer la dernière simulation';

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
  String get fsrsSimulatorMemorized => 'Mémorisées';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Rétention Réelle';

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
      'Ordre de classement des cartes à réviser';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Calculer la rétention minimum recommandée';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Calculer la rétention minimum recommandée';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Itération : $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Rétention minimum recommandée: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Votre taux de rétention souhaité est inférieur à la valeur optimale. Il est recommandé de l\'augmenter.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Impossible de déterminer la rétention optimale.';

  @override
  String get fsrsReviewOrderDay => 'Date d\'échéance, puis aléatoirement';

  @override
  String get fsrsReviewOrderDayThenDeck =>
      'Date d\'échéance, puis dans l\'ordre du paquet';

  @override
  String get fsrsReviewOrderDeckThenDay =>
      'Dans l\'ordre du paquet, puis par date d\'échéance';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Intervalles croissants';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Intervalles décroissants';

  @override
  String get fsrsReviewOrderEaseAscending => 'Facilité croissante';

  @override
  String get fsrsReviewOrderEaseDescending => 'Facilité décroissante';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Retrouvabilité ascendante';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Retrouvabilité descendante';

  @override
  String get fsrsReviewOrderRandom => 'Aléatoirement';

  @override
  String get deckOptionsDisplayOrderTitle => 'Ordre d\'Affichage';

  @override
  String get deckOptionsNewGatherPriority =>
      'Ordre de collecte des nouvelles cartes';

  @override
  String get deckOptionsGatherDeck => 'Paquet';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Paquet puis notes aléatoires';

  @override
  String get deckOptionsGatherLowestPosition => 'Ordre croissant';

  @override
  String get deckOptionsGatherHighestPosition => 'Ordre décroissant';

  @override
  String get deckOptionsGatherRandomNotes => 'Notes aléatoires';

  @override
  String get deckOptionsGatherRandomCards => 'Cartes aléatoires';

  @override
  String get deckOptionsNewCardSortOrder =>
      'Ordre de classement des nouvelles cartes';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Modèle de carte, puis dans l\'ordre de la collecte';

  @override
  String get deckOptionsSortGather => 'Dans l\'ordre collectée';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Modèle de carte, puis aléatoirement';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Carte aléatoire. puis type de carte';

  @override
  String get deckOptionsSortRandom => 'Aléatoirement';

  @override
  String get deckOptionsNewReviewMix => 'Ordre nouvelle/à réviser';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Ordre d\'apprentissage/de révision interjournalier';

  @override
  String get deckOptionsMixWithReviews => 'Mélanger avec les cartes à réviser';

  @override
  String get deckOptionsMixAfterReviews =>
      'Afficher après les cartes à réviser';

  @override
  String get deckOptionsMixBeforeReviews =>
      'Afficher avant les cartes à réviser';

  @override
  String get deckOptionsReviewOrder =>
      'Ordre de classement des cartes à réviser';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Date d\'échéance, puis aléatoirement';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Date d\'échéance, puis dans l\'ordre du paquet';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Dans l\'ordre du paquet, puis par date d\'échéance';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Intervalles croissants';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Intervalles décroissants';

  @override
  String get deckOptionsReviewEaseAscending => 'Facilité croissante';

  @override
  String get deckOptionsReviewEaseDescending => 'Facilité décroissante';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Difficulté croissante';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Difficulté décroissante';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Retrouvabilité ascendante';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Retrouvabilité descendante';

  @override
  String get deckOptionsReviewRelativeOverdueness =>
      'Échéance dépassée relative';

  @override
  String get deckOptionsReviewRandom => 'Aléatoirement';

  @override
  String get deckOptionsReviewAdded => 'Ordre d’ajout';

  @override
  String get deckOptionsReviewReverseAdded => 'Les derniers ajouts d’abord';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Avancé';

  @override
  String get deckOptionsAdvancedRevert =>
      'Restaurer les paramètres par défauts.';

  @override
  String get deckOptionsCustomScheduling => 'Planification personnalisée';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Cela affecte la totalité de la collection. À utiliser à vos risques et périls !';

  @override
  String get deckOptionsMaximumInterval => 'Intervalle maximum';

  @override
  String get deckOptionsHistoricalRetention => 'Rétention historique';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Lorsqu\'une partie de votre historique de révision est manquante, le FSRS doit combler ce manque. Par défaut, il suppose que lorsque vous avez effectué ces anciennes révisions, vous vous souveniez de 90 % du contenu. Si votre ancienne rétention était en réalité sensiblement supérieure ou inférieure à 90 %, le réglage de cette option permettra au FSRS d\'obtenir une meilleure approximation des révisions manquantes.\n\nVotre historique d\'examens pourrait être incomplet pour deux raisons :\n1. Parce que vous avez utilisé l\'option \"ignorer les révisions précédentes\".\n2. Parce que vous avez supprimé des logs de révision pour libérer de l\'espace, ou parce que vous avez importé du matériel à partir d\'un autre programme de SRS.\n\nCe dernier cas étant assez rare, vous n\'avez probablement pas besoin d\'ajuster ce paramètre, à moins que vous n\'ayez utilisé la première option.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Le nombre maximum de jours d\'attente pour une carte de révision. Lorsque les révisions ont\natteint la limite, `difficile`, `correct` et `facile` donneront tous le même délai.\nPlus vous raccourcissez ce délai, plus votre charge de travail sera importante.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Un intervalle maximal inférieur à 6 mois n\'est pas recommandé.';

  @override
  String get deckOptionsStartingEase => 'Facilité initiale';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Le multiplicateur de facilité avec lequel les nouvelles cartes commencent. Par défaut, le bouton \"Bien\" d\'une carte\nnouvellement apprise retardera le prochain examen de 2,5 fois le délai précédent.';

  @override
  String get deckOptionsEasyBonus => 'Facilité bonus';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Un facteur supplémentaire qui est appliqué à l\'intervalle d\'une carte à réviser quand on répond \'Facile\'.';

  @override
  String get deckOptionsIntervalModifier => 'Modificateur d’intervalle';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Ce multiplicateur est appliqué à toutes les révisions, et des ajustements mineurs peuvent être utilisés pour rendre Anki plus conservateur ou agressif dans sa planification. Veuillez consulter le manuel avant de modifier cette option.';

  @override
  String get deckOptionsHardInterval => 'Intervalle difficile';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Le facteur appliqué à l\'intervalle d\'une carte à réviser quand on répond \'Difficile\'.';

  @override
  String get deckOptionsNewInterval => 'Nouvel intervalle';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Le facteur appliqué à l\'intervalle d\'une carte à réviser quand on répond \'À revoir\'.';

  @override
  String get noteEditorSave => 'Enregistrer';

  @override
  String get noteEditorCancel => 'Annuler';

  @override
  String get noteEditorAdd => 'Ajouter';

  @override
  String get noteEditorDone => 'Confirmer';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Carte';

  @override
  String get cardInfoCardId => 'Identifiant carte';

  @override
  String get cardInfoNoteId => 'Identifiant note';

  @override
  String get cardInfoDeck => 'Paquet';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'Intervalle';

  @override
  String get cardInfoReviews => 'Révisions';

  @override
  String get cardInfoLapses => 'Échecs';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Étiquettes';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Ajouté';

  @override
  String get cardInfoFirstReview => 'Première révision';

  @override
  String get cardInfoLatestReview => 'Dernière révision';

  @override
  String get cardInfoDueDate => 'Due';

  @override
  String get cardInfoStatsInterval => 'Intervalle';

  @override
  String get cardInfoEase => 'Facilité';

  @override
  String get cardInfoStatsReviews => 'Révisions';

  @override
  String get cardInfoStatsLapses => 'Échecs';

  @override
  String get cardInfoAverageTime => 'Durée de réponse moyenne';

  @override
  String get cardInfoTotalTime => 'Durée totale';

  @override
  String get cardInfoStatsType => 'Type de carte';

  @override
  String get cardInfoNotetype => 'Type de note';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Évaluation';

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
  String get mediaCheck => 'Vérification des médias';

  @override
  String get mediaCheckLoading => 'Vérification des médias…';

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
  String get mediaCheckDeleteUnused => 'Supprimer les fichiers inutilisés';

  @override
  String get mediaCheckConfirmTrash => 'Supprimer les médias inutilisés ?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Restaurer les fichiers supprimés';

  @override
  String get mediaCheckEmptyTrash => 'Vider la corbeille';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Étiqueter les manques';

  @override
  String get mediaCheckMissingTag => 'média-manquant';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Vérifier les médias';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Aujourd’hui';

  @override
  String get statisticsYesterday => 'Hier';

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
  String get statisticsEaseGraph => 'Boutons de réponse';

  @override
  String get statisticsDifficultyGraph => 'Difficulté';

  @override
  String get statisticsRetrievabilityGraph => 'Retrouvabilité';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Stabilité';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Intervalle';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Charge journalière';

  @override
  String get statisticsGraphBacklog => 'cumul';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Hier';

  @override
  String get statisticsPeriodWeek => 'Semaine dernière';

  @override
  String get statisticsPeriodMonth => 'Mois dernier';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Année passée';

  @override
  String get statisticsPeriodAllTime => 'Depuis le début';

  @override
  String get statisticsTypeLearning => 'À repasser';

  @override
  String get statisticsTypeRelearning => 'Réapprentissage';

  @override
  String get statisticsTypeYoung => 'Récentes';

  @override
  String get statisticsTypeMature => 'Matures';

  @override
  String get statisticsTypeFiltered => 'Filtrées';

  @override
  String get statisticsHoursTotal => 'Total';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Réussite';

  @override
  String get statisticsRetentionFailed => 'Échec';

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
  String get statisticsSavePdf => 'Enregistrer en PDF';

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
  String get statisticsPrintAverage => 'Moyenne';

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
  String get statisticsPrintYes => 'Oui';

  @override
  String get statisticsPrintNo => 'Non';

  @override
  String get emptyCardsTitle => 'Cartes vides';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Aucune carte vide.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'supprimer les cartes vides';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'supression...';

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
