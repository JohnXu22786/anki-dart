// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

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
  String get reviewerBack => 'Orqaga';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'Set up Anki';

  @override
  String get tryAgain => 'Qayta urinib koʻrish';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'Kolleksiya ochilmadi';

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
  String get collectionDefaultDeck => 'Birlamchi';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Oddiy (va teskari karta)';

  @override
  String get collectionBasicOptionalReversed =>
      'Oddiy (va ixtiyoriy teskari karta)';

  @override
  String get collectionCloze => 'Boʻshliqni toʻldirish';

  @override
  String get collectionFront => 'Oldi';

  @override
  String get collectionBack => 'Orqasi';

  @override
  String get collectionAddReverse => 'Teskarisini qoʻshish';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Orqa qoʻshimcha';

  @override
  String get collectionComments => 'Izohlar';

  @override
  String get collectionCardOne => 'Karta 1';

  @override
  String get collectionCardTwo => 'Karta 2';

  @override
  String get collectionImageOcclusion => 'Rasmni qisman toʻsish';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Rasm';

  @override
  String get collectionHeader => 'Yuqori kolontitul';

  @override
  String get collectionToggleMasks => 'Niqoblarni yoqish/oʻchirish';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Sozlamalar';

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
  String get preferencesGeneral => 'Umumiy';

  @override
  String get preferencesTheme => 'Tema';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Yorugʻ';

  @override
  String get preferencesThemeDark => 'Qorongʻu';

  @override
  String get preferencesLanguage => 'Til';

  @override
  String get preferencesLanguageSystem => 'Tizim tili';

  @override
  String get preferencesAccessibility => 'Maxsus imkoniyatlar';

  @override
  String get preferencesBrowser => 'Karta brauzeri';

  @override
  String get preferencesBrowserFontSize => 'Karta brauzeri shrift masshtabi';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Karta brauzerda fayl nomlarini koʻrsatish';

  @override
  String get preferencesControls => 'Boshqaruvlar';

  @override
  String get preferencesGestures => 'Qoʻl ishoralarini yoqish';

  @override
  String get preferencesGesturesSummary =>
      'Javob berish va kartalarni tahrirlash kabi amallarga qoʻl ishoralarni belgilang.';

  @override
  String get preferencesReviewer => 'Oʻrganish ekrani';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Javob tugmalarini koʻrsatish';

  @override
  String get preferencesHideHardAndEasy =>
      '‘Qiyin’ va ‘Oson’ tugmalarini yashirish';

  @override
  String get preferencesCenterVertically => 'Markazga tenglashtirish';

  @override
  String get preferencesAnswerButtonPosition => 'Javob tugmalari joylashuvi';

  @override
  String get preferencesPositionTop => 'Yuqorida';

  @override
  String get preferencesPositionBottom => 'Pastda';

  @override
  String get preferencesPositionHidden => 'Hech qaysi';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9 bosish nuqtalari';

  @override
  String get preferencesCornerGesturesSummary =>
      'Ekran burchaklarida bosish ishoralariga ruxsat berish';

  @override
  String get preferencesSwipeSensitivity => 'Surish sezgirligi';

  @override
  String get preferencesDoubleTapTimeout => 'Ikki marta bosish intervali';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Profillar';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Profil qoʻshish';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Qoʻshish';

  @override
  String get deckPickerAdd => 'Qoʻshish';

  @override
  String get save => 'Saqlash';

  @override
  String get cardTemplateEditorTitle => 'Karta turlari';

  @override
  String get cardTemplate => 'Shablon';

  @override
  String get cardTemplateFrontTab => 'Savol';

  @override
  String get cardTemplateBackTab => 'Javob';

  @override
  String get cardTemplateStylingTab => 'Stil';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Maydon qoʻshish';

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
  String get cardTemplateQuestion => 'Oldi shabloni';

  @override
  String get cardTemplateAnswer => 'Orqa shabloni';

  @override
  String get cardTemplateCss => 'Stil';

  @override
  String get cardTemplateSaved => 'Oʻzgarishlar saqlandi.';

  @override
  String get cardTemplateDiscardTitle => 'Oʻzgarishlar bekor qilinsinmi?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Bekor qilish';

  @override
  String get editCardTemplates => 'Kartalarni tahrirlash';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Bekor qilish';

  @override
  String get deckPickerCancel => 'Bekor qilish';

  @override
  String get rename => 'Nomini oʻzgartirish';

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
  String get close => 'Yopish';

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
  String get deckPickerTitle => 'Dastalar';

  @override
  String get deckPickerSyncAccount => 'Akkauntni sinxronlash';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Dastalar';

  @override
  String get searchDecks => 'Dastalarni qidirish';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Yopish';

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
  String get addReminder => 'Bildirishnoma qoʻshish';

  @override
  String get editReminder => 'Takrorlash bildirishnomasini tahrirlash';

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
  String get addDeckReminder => 'Bildirishnoma qoʻshish';

  @override
  String get addAllDecksReminder => 'Bildirishnoma qoʻshish';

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
  String get checkDatabase => 'Maʼlumotlar bazasini tekshirish';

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
  String get databaseCheckProgressTitle => 'Maʼlumotlar bazasini tekshirish';

  @override
  String get databaseCheckStageIntegrity => 'Kolleksiya tekshirilmoqda...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Kartalar tekshirilmoqda...';

  @override
  String get databaseCheckStageNotes => 'Qaydlar tekshirilmoqda...';

  @override
  String get databaseCheckStageHistory => 'Tarix tekshirilmoqda...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'Maʼlumotlar bazasi qayta qurildi va optimallashtirildi.';

  @override
  String get databaseCheckCorrupt =>
      'Kolleksiya fayli buzilgan. Avtomatik zaxiradan qayta tiklang.';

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
      other: '$count ta yaroqsiz karta xususiyatlari tuzatildi.',
      one: '$count ta yaroqsiz karta xususiyatlari tuzatildi.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ta kartaga oxirgi takrorlash vaqti qoʻshildi.',
      one: '$count ta kartaga oxirgi takrorlash vaqti qoʻshildi.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ta qaydsiz karta oʻchirildi.',
      one: '$count ta qaydsiz karta oʻchirildi.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ta yoʻq dasta tuzatildi.',
      one: '$count ta yoʻq dasta tuzatildi.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notoʻgʻri maydonlar soniga ega $count ta qayd tuzatildi.',
      one: 'Notoʻgʻri maydonlar soniga ega $count ta qayd tuzatildi.',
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
      other: 'Shabloni takrorlangan $count ta karta oʻchirildi.',
      one: 'Shabloni takrorlangan $count ta karta oʻchirildi.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Shabloni yoʻq $count ta karta oʻchirildi.',
      one: 'Shabloni yoʻq $count ta karta oʻchirildi.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Xususiyatli yaroqsiz $count ta takrorlash yozuvlari tuzatildi.',
      one: 'Xususiyatli yaroqsiz $count ta takrorlash yozuvlari tuzatildi.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Yaroqsiz utf8 belgilari bor $count ta qayd tuzatildi.',
      one: 'Yaroqsiz utf8 belgilari bor $count ta qayd tuzatildi.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vaqti belgisi kelajakda boʻlgan $count ta obyekt tuzatildi.',
      one: 'Vaqti belgisi kelajakda boʻlgan $count ta obyekt tuzatildi.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'Statistika';

  @override
  String get statisticsDecks => 'Dastalar';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Maʼlumotlar bazasini tekshirish amalini ishlatgandan soʻng qayta urinib koʻring.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'O\'rganish';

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
  String get newCards => 'Yangi';

  @override
  String get learningCards => 'Oʻrganilmoqda';

  @override
  String get reviewCards => 'Muddati kelgan';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Dasta yuklab olish';

  @override
  String get createDeck => 'Dasta yaratish';

  @override
  String get createFilteredDeck => 'Filtrlangan dasta yaratish';

  @override
  String get create => 'Yaratish';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Yangi nomi:';

  @override
  String get deckNameExists => 'Ushbu nom allaqachon mavjud';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'Avval eng eskilar';

  @override
  String get filteredDeckOrderRandom => 'Tasodifiy';

  @override
  String get filteredDeckOrderIntervalsAscending =>
      'Interval oʻsib borish tartibi boʻyicha';

  @override
  String get filteredDeckOrderIntervalsDescending =>
      'Interval kamayib borish tartibi boʻyicha';

  @override
  String get filteredDeckOrderLapses => 'Eng koʻp unutishlar';

  @override
  String get filteredDeckOrderAdded => 'Qoʻshilgan tartibi boʻyicha';

  @override
  String get filteredDeckOrderDue => 'Muddati kelgan';

  @override
  String get filteredDeckOrderReverseAdded => 'Avval eng oxirigi qoʻshilganlar';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Xotirlanarlik oʻsib borish tartibi boʻyicha';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Xotirlanarlik kamayib borish tartibi boʻyicha';

  @override
  String get filteredDeckOrderRelativeOverdueness =>
      'Nisbiy muddati oʻtganligi boʻyicha';

  @override
  String get filter => 'Filtrlash';

  @override
  String get search => 'Qidirish';

  @override
  String get limitTo => 'Cheklash';

  @override
  String get cardsSelectedBy => 'karta tanlash usuli';

  @override
  String get orderAdded => 'Qoʻshilgan tartibi boʻyicha';

  @override
  String get orderDue => 'Muddati boʻyicha';

  @override
  String get orderRandom => 'Tasodifiy';

  @override
  String get enableSecondFilter => 'Ikkinchi filtrni yoqish';

  @override
  String get secondSearch => 'Filtr 2';

  @override
  String get secondLimit => 'Cheklash';

  @override
  String get options => 'Parametrlar';

  @override
  String get rescheduleCards =>
      'Ushbu dastadagi javoblarim asosida kartalarni qayta rejalashtirish';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'Boʻsh boʻlsa ham, ushbu dastani yaratish/yangilash';

  @override
  String get build => 'Qurish';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Qayd qoʻshish';

  @override
  String get browseCards => 'Kartalarni koʻrib chiqish';

  @override
  String get rebuildFilteredDeck => 'Qayta qurish';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Dasta nomini oʻzgartirish';

  @override
  String get createSubdeck => 'Ichki dasta yaratish';

  @override
  String get deckOptions => 'Dasta parametrlari';

  @override
  String get deckOptionsNewLimit => 'Yangi kartalar/kun';

  @override
  String get deckOptionsReviewLimit => 'Kuniga eng koʻp takrorlashlar';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Yangi kartalar/kun';

  @override
  String get deckOptionsReviewDeckLimit => 'Kuniga eng koʻp takrorlashlar';

  @override
  String get deckOptionsNewTodayLimit => 'Yangi kartalar/kun';

  @override
  String get deckOptionsReviewTodayLimit => 'Kuniga eng koʻp takrorlashlar';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Takrorlash limiti yangi kartalar limitiga taʼsir qilmaydi';

  @override
  String get deckOptionsApplyAllParentLimits => 'Limitlar yuqoridan boshlanadi';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention =>
      'Siz istagan eslab qolish nisbati';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Shu sanadan oldin takrorlangan kartalar inobatga olinmasin';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Agar yoqilsa, taqdim etilgan sanadan oldin takrorlangan kartalar FSRS parametrlarini optimallashtirishda eʼtiborga olinmaydi.\nAgar siz boshqa birovning rejalashtirish maʼlumotlarini import qilgan boʻlsangiz yoki javob tugmalaridan foydalanish uslubingizni oʻzgartirgan boʻlsangiz, bu sizga qoʻl kelishi mumkin.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Kartalar oʻzgarganda qayta rejalashtirish';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Siz istagan eslab qolish nisbatingizga qarab, bu koʻp sonli kartalar muddatli boʻlib qolishiga olib kelishi mumkin, shuning uchun SM-2 dan birinchi marotaba oʻtishda tavsiya etilmaydi.\n\nUshbu parametrni kamdan-kam hollarda ishlating, chunki u har bir kartangizga takrorlash yozuvini qoʻshadi va kolleksiyangiz hajmini oshiradi.';

  @override
  String get deckOptionsLearningStepsTitle => 'Oʻrganish bosqichlari';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Boʻshliqlar bilan ajratilgan holda bir nechta kechikishlarni kiriting. Birinchi kechikish yangi kartada `Qaytadan` tugmasini bosganingizda qoʻllaniladi va bu birlamchi sifatida 1 daqiqa.\n`Yaxshi` tugmasi kartani keyingi bosqichga oʻtkazadi, bu birlamchi sifatida 10 daqiqa.\nBarcha bosqichlar bajarilgandan soʻng, karta takrorlash kartasiga aylanadi va boshqa kunda koʻrsatiladi. Kechikishlar odatda daqiqalarda (masalan, `1m`) yoki kunlarda (masalan,`2d`) belgilanadi, lekin soatlarda (masalan,`1h`) yoki soniyalarda (masalan,`30s`) ham belgilash mumkin.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Bu sozlama birlamchi qiymatiga qaytarilsinmi?';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Bitiruv intervali kamida oxirgi oʻrganish bosqichiga teng boʻlishi kerak.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Bitiriuv intervali';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Oson interval';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Bu sozlama birlamchi qiymatiga qaytarilsinmi?';

  @override
  String get deckOptionsBurySiblingsTitle => 'Koʻmish';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'Siblings are other cards from the same note (eg forward/reverse cards, or\nother cloze deletions from the same text).\n\nWhen this option is off, multiple cards from the same note may be seen on the same\nday. When enabled, Anki will automatically *bury* siblings, hiding them until the next\nday. This option allows you to choose which kinds of cards may be buried when you answer\none of their siblings.\n\nWhen using the V3 scheduler, interday learning cards can also be buried. Interday\n\n\nlearning cards are cards with a current learning step of one or more days.\nGROUP COMMENT NO NEED TO TRANSLATE. This text is no longer used by Anki, and will be removed in the future.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Bu sozlama birlamchi qiymatiga qaytarilsinmi?';

  @override
  String get deckOptionsBuryNew => 'Yangilarga aloqadorlarni koʻmish';

  @override
  String get deckOptionsBuryNewDescription =>
      'Aloqador yangi kartalarni keyingi kungacha koʻmish';

  @override
  String get deckOptionsBuryReviews =>
      'Takrorlanganlarga aloqadorlarni koʻmish';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Aloqador takrorlash kartalarini keyingi kungacha koʻmish';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Aloqador kunlararo oʻrganilayotgan kartalarni koʻmish';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Bitta qaydning boshqa, intervali 1 kundan ortiq boʻlgan, `oʻrganish` kartalari keyingi kunga qoldiriladimi.';

  @override
  String get deckOptionsAudioTitle => 'Audio';

  @override
  String get deckOptionsAudioRevert =>
      'Bu sozlama birlamchi qiymatiga qaytarilsinmi?';

  @override
  String get deckOptionsDisableAutoplay =>
      'Audio avtomatik tarzda ijro etilmasin';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Yoqilganda, Anki audioni avtomatik tarzda ijro etmaydi.\nAudio belgisini bosish orqali yoki qayta ijro etish amali  orqali uni oʻzingiz qoʻlda ijro etishingiz mumkin.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Javob audiosi ijro etilganda savol audiosini oʻtkazib yuborish';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Kartaning javob tomoniga qaraganda qayta ijro etish amali qoʻllanilganda, savol audiosi ham ijro etilishi kerakmi.';

  @override
  String get deckOptionsTimerTitle => 'Taymerlar';

  @override
  String get deckOptionsTimerRevert =>
      'Bu sozlama birlamchi qiymatiga qaytarilsinmi?';

  @override
  String get deckOptionsMaximumAnswerSeconds =>
      'Javob berish uchun eng koʻp vaqt (soniyalarda)';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Bitta takrorlashni qayd etish uchun maksimal vaqt, soniyalarda. Agar javob bu vaqtdan oshib ketadigan boʻlsa (masalan, siz ekrandan uzoqlashganingiz sababli), qayd etilgan vaqt siz oʻrnatgan chegara sifatida yozib olinadi.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Har bir savol qisqa boʻlganda, Anki takrorlashlarni yanada samaraliroq rejalashtira oladi.';

  @override
  String get deckOptionsShowAnswerTimer => 'Javob taymerini koʻrsatish';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Oʻrganish ekranida har bir kartani oʻrganishga sarflagan vaqtingizni hisoblaydigan taymerni koʻrsatadi.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Javob berganda ekrandagi taymerni toʻxtatish';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Javob koʻrsatilganda ekrandagi taymerni toʻxtatilishi kerakmi.\nStatistikaga taʼsir qilmaydi.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Oson intervali kamida bitiruv intervaliga teng boʻlishi kerak.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'FSRS yoqilgan boʻlsa, 1 kun yoki undan ortiq bosqichlar tavsiya etilmaydi.';

  @override
  String get deckOptionsLapsesTitle => 'unutishlar';

  @override
  String get deckOptionsRelearningSteps => 'Qayta oʻrganish bosqichlari';

  @override
  String get deckOptionsMinimumLapseInterval => 'Minimal interval';

  @override
  String get deckOptionsLeechThreshold => 'Yopishqoq karta chegarasi';

  @override
  String get deckOptionsLeechAction => 'Yopishqoq karta amali';

  @override
  String get deckOptionsLeechSuspendCard => 'Kartani toʻxtatish';

  @override
  String get deckOptionsLeechTagOnly => 'Faqat teg qoʻyish';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Bu sozlama birlamchi qiymatiga qaytarilsinmi?';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'FSRS yoqilgan boʻlsa, 1 kun yoki undan ortiq bosqichlar tavsiya etilmaydi.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Eng kam unutishlar intervali hech boʻlmaganda oxirgi qayta oʻrganish bosqichiga teng boʻlishi kerak.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Kiritish tartibi';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Ketma-ket (avval eng eski kartalar)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Tasodifiy';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'V3 rejalashtiruvchisi uchun ketma-ket tartibni qoldirgani maʼqul va uni oʻrniga yangi kartalarni yigʻish tartibini sozlash yaxshiroqdir.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Yengil kunlar';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Dushanba';

  @override
  String get deckOptionsEasyDayTuesday => 'Seshanba';

  @override
  String get deckOptionsEasyDayWednesday => 'Chorshanba';

  @override
  String get deckOptionsEasyDayThursday => 'Payshanba';

  @override
  String get deckOptionsEasyDayFriday => 'Juma';

  @override
  String get deckOptionsEasyDaySaturday => 'Shanba';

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
  String get deckOptionsEasyDaySunday => 'Yakshanba';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimum';

  @override
  String get deckOptionsEasyDayReduced => 'Kamaytirilgan';

  @override
  String get deckOptionsEasyDayNormal => 'Normal';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Kamida bir kun \'Normal\' deb sozlangan boʻlishi kerak.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Agar \'Kartalar oʻzgarganda qayta rejalashtirish\' yoqilmagan boʻlsa, mavjud takrorlashlar qayta rejalashtiriladi.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Andoza';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Bu dasta';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll =>
      'Barcha andozalarni optimllashtirish';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'Barcha andozalarni optimllashtirish';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel =>
      'FSRS parametrlarini optimallashtirish';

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
      other: '$reviews ta takrorlashlardan $percent%',
      one: '$reviews ta takrorlashlardan $percent%',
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
    return '$current/$total andoza optimallashtirilmoqda...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews ta takrorlash',
      one: '$reviews ta takrorlash',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent =>
      'FSRS parametrlarini optimallashtirish';

  @override
  String get deckOptionsFsrsParameters => 'FSRS parametrlari';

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
      'Taqdim etilgan FSRS parametrlar yaroqsiz. Birlamchi parametrlardan foydalanish uchun ularni boʻsh qoldiring.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Optimallashtirishda sogʻliqni tekshirish';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Qayta urinib koʻrish';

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
      'Joriy FSRS parametrlari optimal koʻrinadi.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Hech qanday takrorlash yozuvi topilmadi. Ushbu andoza siz optimallashtirmoqchi boʻlgan barcha dastalarga (shu jumladan ichki dastalarga ham) oʻrnatilganligiga ishonch hosil qiling va qaytadan urinib koʻring.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Sogʻliqni tekshirish:\nFSRS xotirangizga yaxshi moslasha oladi.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Sogʻliqni tekshirish:\nSizning xotirangizni tahmin qilish FSRS uchun qiyin. Tavsiyalar:\n\n- Yopishqoq kartalarni toʻxtatib turish yoki qayta shakllantiring.\n- Javob tugmalaridan doimiy ravishda bir xil foydalaning. Yodda tutingki, \"Qiyin\" bu oʻtmaydigan baho emas, balki oʻtadigan bahodir.\n- Yodlashdan oldin materialni tushunib oling.\n\nAgar siz ushbu tavsiyalarga amal qilsangiz, keyingi bir necha oy ichida unumdorligingiz odatda yaxshilanadi.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Hisoblash';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Bekor qilish';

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
      'Hech qanday takrorlash yozuvi topilmadi. Ushbu andoza siz optimallashtirmoqchi boʻlgan barcha dastalarga (shu jumladan ichki dastalarga ham) oʻrnatilganligiga ishonch hosil qiling va qaytadan urinib koʻring.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Bu amalni bajarish uchun takrorlashlar tarixi yetarli emas.';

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
  String get deckQuestionAction => 'Savoldan keyingi amal';

  @override
  String get deckAnswerAction => 'Javobdan keyingi amal';

  @override
  String get deckSecondsToShowQuestion =>
      'Savolni koʻrsatilish vaqti (soniyalarda)';

  @override
  String get deckSecondsToShowAnswer =>
      'Javobni koʻrsatish vaqti (soniyalarda)';

  @override
  String get deckWaitForAudio => 'Audioni kutish';

  @override
  String get deckAutoAdvanceShowAnswer => 'Javobini koʻrish';

  @override
  String get deckAutoAdvanceShowReminder => 'Eslatma koʻrsatish';

  @override
  String get deckAutoAdvanceBuryCard => 'Kartani koʻmish';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Qaytadan deb javob berish';

  @override
  String get deckAutoAdvanceAnswerGood => 'Yaxshi deb javob berish';

  @override
  String get deckAutoAdvanceAnswerHard => 'Qiyin deb javob berish';

  @override
  String get deckOptionsDiscardTitle => 'Oʻzgarishlar bekor qilinsinmi?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Bekor qilish';

  @override
  String get customStudy => 'Maxsus oʻrganish';

  @override
  String get exportDeck => 'Dastani eksport qilish';

  @override
  String get exportDialogTitle => 'Dastani eksport qilish';

  @override
  String get exportFormat => 'Eksport formati';

  @override
  String get exportScope => 'Dastalar';

  @override
  String get allDecks => 'Barcha dastalar';

  @override
  String get exportCollection => 'Anki kolleksiya paketi';

  @override
  String get exportApkg => 'Anki dasta paketi';

  @override
  String get exportNotes => 'Qaydlar oddiy matnda';

  @override
  String get exportCards => 'Kartalar oddiy matnda';

  @override
  String get export => 'Eksport qilish';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Import qilish';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Fayl import qilinmoqda...';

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
  String get exportReadyTitle => 'Eksportga tayyor';

  @override
  String get exportSave => 'Saqlash';

  @override
  String get exportShare => 'Ulashish';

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
  String get includeScheduling => 'Rejalashtirish maʼlumotlari ichida';

  @override
  String get includeDeckConfigs => 'Dasta andozalari ichida';

  @override
  String get includeMedia => 'Media fayllar ichida';

  @override
  String get includeLegacy =>
      'Eski Anki versiyalarini qoʻllab quvvatlash (sekin ishlaydi/fayllar hajmi katta)';

  @override
  String get includeHtml => 'HTML va media fayllarga havolalar ichida';

  @override
  String get includeTags => 'Teglar ichida';

  @override
  String get includeDeckName => 'Dasta nomi ichida';

  @override
  String get includeNotetypeName => 'Qayd turi nomi ichida';

  @override
  String get includeGuid => 'Noyob identifikatori ichida';

  @override
  String get unbury => 'Koʻmishni/Toʻxtatib turishni bekor qilish';

  @override
  String get createShortcut => 'Yorliq yaratish';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Asosiy ekraningiz AnkiDroidʼga yorliqlar qoʻshishga ruxsat bermaydi';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Yorliq qoʻshishda xatolik: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Tavsifini tahrirlash';

  @override
  String get deckDescriptionLabel => 'Tavsif';

  @override
  String get deckDescriptionMarkdown => 'Markdown sifatida formatlash';

  @override
  String get deckDescriptionSaved => 'Tavsif yangilandi';

  @override
  String get deckDescriptionDiscardTitle => 'Oʻzgarishlar bekor qilinsinmi?';

  @override
  String get deckDescriptionDiscardMessage => 'Oʻzgarishlar bekor qilinsinmi?';

  @override
  String get deckDescriptionDiscard => 'Bekor qilish';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Dastani oʻchirish';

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
  String get browserSearchHint => 'Qidiruv';

  @override
  String get browserManageColumns => 'Ustunlarni boshqarish';

  @override
  String get browserColumnOptions => 'Ustunlarni boshqarish';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'Ustunni chiqarish';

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
  String get browserHistoryAllCards => 'Barcha kartalar';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'Koʻproq koʻrish';

  @override
  String get browserHistoryShowLess => 'Kamroq koʻrish';

  @override
  String get browserHistoryClear => 'Tarixni tozalash';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Butun kolleksiya';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Dastalar';

  @override
  String get browserFilterNoteTypes => 'Qayd turlari';

  @override
  String get browserFilterTags => 'Teglar';

  @override
  String get browserFilterFlags => 'Bayroqlar';

  @override
  String get browserFilterCardStates => 'Karta holati';

  @override
  String get browserFilterFlagNone => 'Bayroq yoʻq';

  @override
  String get browserFilterFlagRed => 'Qizil';

  @override
  String get browserFilterFlagOrange => 'Toʻq sariq';

  @override
  String get browserFilterFlagGreen => 'Yashil';

  @override
  String get browserFilterFlagBlue => 'Koʻk';

  @override
  String get browserFilterFlagPink => 'Pushti';

  @override
  String get browserFilterFlagTurquoise => 'Moviy';

  @override
  String get browserFilterFlagPurple => 'Binafsha';

  @override
  String get browserFilterCardStateNew => 'Yangi';

  @override
  String get browserFilterCardStateLearning => 'Oʻrganilmoqda';

  @override
  String get browserFilterCardStateReview => 'Takrorlash';

  @override
  String get browserFilterCardStateBuried => 'Koʻmilgan';

  @override
  String get browserFilterCardStateSuspended => 'Toʻxtatilgan';

  @override
  String get browserSaveSearch => 'Qidiruvni saqlash';

  @override
  String get browserSavedSearches => 'Qidiruvlarim';

  @override
  String get browserSavedSearchName => 'Qidiruv uchun nom';

  @override
  String get browserSavedSearchDuplicate => 'Bu nom allaqachon mavjud';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Savol';

  @override
  String get browserColumnAnswer => 'Javob';

  @override
  String get browserColumnSortField => 'Saralash maydoni';

  @override
  String get browserColumnDeck => 'Dasta';

  @override
  String get browserColumnTags => 'Teglar';

  @override
  String get browserColumnCards => 'Kartalar';

  @override
  String get browserColumnCardType => 'Karta turi';

  @override
  String get browserColumnNoteType => 'Qayd turi';

  @override
  String get browserColumnDue => 'Muddati kelgan';

  @override
  String get browserColumnEase => 'Osonlik';

  @override
  String get browserColumnAverageEase => 'Oʻrtacha osonlik';

  @override
  String get browserColumnCardModified => 'Karta oʻzgartirildi';

  @override
  String get browserColumnCreated => 'Yaratildi';

  @override
  String get browserColumnNoteModified => 'Qayd oʻzgartirildi';

  @override
  String get browserColumnInterval => 'Interval';

  @override
  String get browserColumnAverageInterval => 'Oʻrtacha interval';

  @override
  String get browserColumnLapses => 'Unutilishlar';

  @override
  String get browserColumnReviews => 'Takrorlashlar';

  @override
  String get browserColumnFsrsDifficulty => 'Qiyinlik';

  @override
  String get browserColumnFsrsRetrievability => 'Xotirlanarlik';

  @override
  String get browserColumnFsrsStability => 'Barqarorlik';

  @override
  String get browserColumnOriginalPosition => 'Oʻrni';

  @override
  String get browserDueFiltered => '(filtrlangan)';

  @override
  String get browserNew => 'Yangi';

  @override
  String browserDueNew(int count) {
    return 'Yangi #$count';
  }

  @override
  String get browserLearning => '(oʻrganilmoqda)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount soniya';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count soniya',
      one: '$count soniya',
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
      other: '$count minut',
      one: '$count minut',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount soat';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count soat',
      one: '$count soat',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount kun';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count kun',
      one: '$count kun',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount oy';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count oy',
      one: '$count oy',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount yil';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count yil',
      one: '$count yil',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Kartalar/qaydlar yoqish/oʻchirish';

  @override
  String get browserModeCards => 'Kartalar';

  @override
  String get browserModeNotes => 'Qaydlar';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'O\'rganish';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Savolga belgilangan vaqt oʻtdi';

  @override
  String get reviewerAnswerReminder => 'Javobga belgilangan vaqt oʻtdi';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Javobini koʻrish';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Ovoz yozish';

  @override
  String get reviewerStopVoiceRecording => 'Toʻxtatish';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Ijro etish';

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
  String get reviewerAgain => 'Qaytadan';

  @override
  String get reviewerHard => 'Qiyin';

  @override
  String get reviewerGood => 'Yaxshi';

  @override
  String get reviewerEasy => 'Oson';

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
  String get reviewerTimeboxTitle => 'Oʻrganish muddati tugadi';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$duration $reps ta karta oʻrganildi',
      one: '$duration $reps ta karta oʻrganildi',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes daqiqada',
      one: '$minutes daqiqada',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Davom etish';

  @override
  String get reviewerTimeboxFinish => 'Tugatish';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'Qayta urinib koʻrish';

  @override
  String get browserPreviewMark => 'Belgi qoʻyish/oʻchirish';

  @override
  String get browserPreviewFlag => 'Bayroq';

  @override
  String get browserPreviewEdit => 'Qaydni tahrirlash';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Bayroq yoʻq';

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
  String get browserPreviewPrevious => 'Orqaga';

  @override
  String get browserPreviewNext => 'Keyingi';

  @override
  String get browserPreviewShowAnswer => 'Javobini koʻrish';

  @override
  String get browserPreviewBackSideOnly => 'Faqat orqa tarafini koʻrsatish';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$total dan $current';
  }

  @override
  String get browserPreview => 'Oldindan koʻrish';

  @override
  String get browserEdit => 'Tahrirlash';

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
    return '$action bekor qilindi';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return '$action bekor qilish';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '$action qaytarish';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action bekor qilindi';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '$action qaytarish';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Bekor qilish';

  @override
  String get browserRedoBulkAction => 'Qaytarish';

  @override
  String get browserSuspend => 'Toʻxtatish';

  @override
  String get browserBury => 'Koʻmish';

  @override
  String get browserDelete => 'Oʻchirish';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Koʻrsatish tartibini oʻzgartirish';

  @override
  String get browserSortNoOrdering => 'Tartibsiz';

  @override
  String get browserSortActiveSection => 'Faol';

  @override
  String get browserSortOtherSection => 'Mavjud';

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
  String get browserSortDateAscending => 'Avval eskilari';

  @override
  String get browserSortDateDescending => 'Avval yangilari';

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
  String get noteEditorTitle => 'Qaydni tahrirlash';

  @override
  String get noteEditorAddTitle => 'Qayd qoʻshish';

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
  String get noteEditorSaving => 'Qayd saqlanmoqda';

  @override
  String get noteEditorSaved => 'Qayt saqlandi';

  @override
  String get noteEditorManageTypes => 'Qayd turlarini boshqarish';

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
  String get noteEditorTags => 'Teglar';

  @override
  String get noteEditorEditTags => 'Teglarni tahrirlash';

  @override
  String get noteEditorAddTag => 'Teg qoʻshish';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'Teg allaqachon mavjud';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Teglarni filtrlash';

  @override
  String get noteEditorDeck => 'Dasta';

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
  String get noteEditorNoteType => 'Qayd turi';

  @override
  String get noteEditorChooseDeck => 'Dastani tanlash';

  @override
  String get noteEditorFilterDecks => 'Dastalarni qidirish';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Birinchi maydon boʻsh.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Qoʻshib boʻlmadi. Yoki siz hech qanday rasm toʻsigʻini qoʻshmagansiz yoki birinchi maydon boʻsh.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Boʻshliqlarni toʻldirish faqat boʻshliqli qayd turlarida ishlaydi';

  @override
  String get noteEditorFieldNotCloze =>
      'Boʻshliqni toʻldirish faqat \'cloze:\' filtri bor maydonlarda qoʻllanishi mumkin. Bu odatda birinchi maydon.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Bajarildi';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Dasta oʻchirilmoqda…';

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
  String get undoDeckDeletion => 'Bekor qilish';

  @override
  String get redoDeckDeletion => 'Qaytarish';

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
  String get undoDeckUnbury => 'Bekor qilish';

  @override
  String get redoDeckUnbury => 'Qaytarish';

  @override
  String get customStudyCardStateOrTag =>
      'Karta holati yoki tegi boʻyicha oʻrganish';

  @override
  String get customStudyNewCardsOnly => 'Faqat yangi kartalar';

  @override
  String get customStudyDueCardsOnly => 'Faqat muddati kelgan kartalar';

  @override
  String get customStudyReviewCardsRandom =>
      'Barcha takrorlash kartalari tasodifiy tartibda';

  @override
  String get customStudyAllCardsRandom =>
      'Barcha kartalar tasofiy tartibda (qayta rejalashtirilmasin)';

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
  String get reviewAhead => 'Muddatdan oldin oʻrganish';

  @override
  String get reviewAheadDays => 'Muddatdan olsin oʻrganish. Muddat:';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'Unutilgan kartalarni takrorlash';

  @override
  String get forgottenCardsDays =>
      'Oxirgi kunlarda unutilgan kartalarni takrorlash. Oxirgi:';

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
  String get previewNewCards => 'Yangi kartalarga razm solish';

  @override
  String get previewNewCardsDays =>
      'Oxirgi kunlarda qoʻshilgan yangi kartalarga razm solish. Oxirgi:';

  @override
  String get increaseTodaysNewLimit =>
      'Bugungi yangi kartalar limitini oshirish';

  @override
  String get increaseTodaysReviewLimit =>
      'Bugungi takrorlash kartalar limitini oshirish';

  @override
  String availableNewCards(String countString) {
    return 'Mavjud yangi kartalar: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Mavjud takrorlash kartalari: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '(Ichki dastalarda $count ta)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Siz kiritgan mezonlarga hech qanday karta mos kelmadi.';

  @override
  String get day => 'kun';

  @override
  String get days => 'kun';

  @override
  String get fsrsSimulatorTitle => 'FSRS simulyatori (eksperimental)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS istalgan eslab qolish nisbati simulyatori (eksperimental)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Simuylatsiya uchun kunlar soni';

  @override
  String get fsrsSimulatorExtraCards =>
      'Simulyatsiya uchun qoʻshimcha yangi kartalar';

  @override
  String get fsrsSimulatorDesiredRetention =>
      'Siz istagan eslab qolish nisbati';

  @override
  String get fsrsSimulatorAdvanced => 'Kengaytirilgan sozlamalar';

  @override
  String get fsrsSimulatorMaxInterval => 'Maksimal interval';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Takrorlash limiti yangi kartalar limitiga taʼsir qilmaydi';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Yopishqoqlarni toʻxtatish';

  @override
  String get fsrsSimulatorLeechThreshold => 'Yopishqoq karta chegarasi';

  @override
  String get fsrsSimulatorSmooth => 'Tekis grafik';

  @override
  String get fsrsSimulatorEasyDays => 'Yengil kunlar';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simyulatsiya qilish';

  @override
  String get fsrsSimulatorClearLast => 'Oxirgi simulyatsiyani tozalash';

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
  String get fsrsSimulatorTime => 'Takorlash vaqti/kun';

  @override
  String get fsrsSimulatorMemorized => 'Yodlandi';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Eslab qolish nisbati';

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
      'Takrorlanadiganlarni saralash tartibi';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'Minimal tavsiya etilgan eslab qolish nisbatini hisoblash';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'Minimal tavsiya etilgan eslab qolish nisbatini hisoblash';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iteratsiya: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Minimal tavsiya etilgan eslab qolish nisbati: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Siz istagan eslab qolish nisbati optimal qiymatdan past. Uni oshirish tavsiya etiladi.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Minimal tavsiya etilgan eslab qolish nisbatini aniqlab boʻlmadi.';

  @override
  String get fsrsReviewOrderDay => 'Muddati boʻyicha, soʻng tasodify';

  @override
  String get fsrsReviewOrderDayThenDeck =>
      'Muddati boʻyicha, soʻng dasta boʻyicha';

  @override
  String get fsrsReviewOrderDeckThenDay =>
      'Dasta boʻyicha, soʻng muddati boʻyicha';

  @override
  String get fsrsReviewOrderIntervalsAscending =>
      'Interval oʻsib borish tartibi boʻyicha';

  @override
  String get fsrsReviewOrderIntervalsDescending =>
      'Interval kamayib borish tartibi boʻyicha';

  @override
  String get fsrsReviewOrderEaseAscending =>
      'Osonlik oʻsib borish tartibi boʻyicha';

  @override
  String get fsrsReviewOrderEaseDescending =>
      'Osonlik kamayib borish tartibi boʻyicha';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Xotirlanarlik oʻsib borish tartibi boʻyicha';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Xotirlanarlik kamayib borish tartibi boʻyicha';

  @override
  String get fsrsReviewOrderRandom => 'Tasodifiy';

  @override
  String get deckOptionsDisplayOrderTitle => 'Koʻrsatish tartibi';

  @override
  String get deckOptionsNewGatherPriority => 'Yangi kartalarni yigʻish tartibi';

  @override
  String get deckOptionsGatherDeck => 'Dasta';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'Dasta boʻyicha, soʻng tasodify qaydlar';

  @override
  String get deckOptionsGatherLowestPosition =>
      'Oʻrni oʻsib borish tartibi boʻyicha';

  @override
  String get deckOptionsGatherHighestPosition =>
      'Oʻrni kamayib borish tartibi boʻyicha';

  @override
  String get deckOptionsGatherRandomNotes => 'Tasodifiy qaydlar';

  @override
  String get deckOptionsGatherRandomCards => 'Tasodifiy kartalar';

  @override
  String get deckOptionsNewCardSortOrder => 'Yangi kartalar saralash tartibi';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Karta turi, keyin yig\'ish tartibi boʻyicha';

  @override
  String get deckOptionsSortGather => 'Yigʻish tartibi';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'Karta turi boʻyicha, soʻng tasodifiy';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Tasodify qaydlar, keyin karta turi boʻyicha';

  @override
  String get deckOptionsSortRandom => 'Tasodifiy';

  @override
  String get deckOptionsNewReviewMix => 'Yangi/takrorlash tartibi';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Kunlararo oʻrganish/takrorlash kartalar tartibi';

  @override
  String get deckOptionsMixWithReviews =>
      'Takrorlanadiganlar bilan aralashtirish';

  @override
  String get deckOptionsMixAfterReviews => 'Takrorlashdan keyin koʻrsatish';

  @override
  String get deckOptionsMixBeforeReviews => 'Takrorlashdan oldin koʻrsatish';

  @override
  String get deckOptionsReviewOrder => 'Takrorlanadiganlarni saralash tartibi';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'Muddati boʻyicha, soʻng tasodify';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'Muddati boʻyicha, soʻng dasta boʻyicha';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'Dasta boʻyicha, soʻng muddati boʻyicha';

  @override
  String get deckOptionsReviewIntervalsAscending =>
      'Interval oʻsib borish tartibi boʻyicha';

  @override
  String get deckOptionsReviewIntervalsDescending =>
      'Interval kamayib borish tartibi boʻyicha';

  @override
  String get deckOptionsReviewEaseAscending =>
      'Osonlik oʻsib borish tartibi boʻyicha';

  @override
  String get deckOptionsReviewEaseDescending =>
      'Osonlik kamayib borish tartibi boʻyicha';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Avval oson kartalar';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Avval qiyin kartalar';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Xotirlanarlik oʻsib borish tartibi boʻyicha';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Xotirlanarlik kamayib borish tartibi boʻyicha';

  @override
  String get deckOptionsReviewRelativeOverdueness =>
      'Nisbiy muddati oʻtganligi boʻyicha';

  @override
  String get deckOptionsReviewRandom => 'Tasodifiy';

  @override
  String get deckOptionsReviewAdded => 'Qoʻshilgan tartibi boʻyicha';

  @override
  String get deckOptionsReviewReverseAdded => 'Avval eng oxirigi qoʻshilganlar';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Kengaytirilgan';

  @override
  String get deckOptionsAdvancedRevert =>
      'Bu sozlama birlamchi qiymatiga qaytarilsinmi?';

  @override
  String get deckOptionsCustomScheduling => 'Rejalashtirishni moslash';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Butun kolleksiyaga taʼsir qiladi. Ishlatishda ehtiyot boʻling!';

  @override
  String get deckOptionsMaximumInterval => 'Maksimal interval';

  @override
  String get deckOptionsHistoricalRetention => 'Oldingi eslab qolish nisbati';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Takrorlash tarixining bir qismi yoʻq boʻlsa, FSRS shu boʻshliqlarni toʻldirishi kerak. Birlamchi sifatida, siz eski takrorlashlarni qilganingizda, materialning 90 foizini eslab qoldingiz deb hisoblaydi. Agar sizning eski eslab qolish nisbatingiz sezilarli darajada  90% dan yuqori yoki past boʻlsa, ushbu parametrni oʻzgartirish FSRSga yetishmayotgan takrorlashlarni yaxshiroq taxmin qilishga yordam beradi.\n\nTakrorlashlar tarixi ikki sababga koʻra toʻliq boʻlmasligi mumkin:\n1. Chunki siz \'Shu sanadan oldin takrorlangan kartalar inobatga olinmasin\' parametrini yoqgansiz.\n2. Joy boʻshatish uchun oldingi takrorlash jurnallarini oʻchirib tashlagansiz yoki boshqa SRS dasturidan material import qilgansiz.\n\nIkkinchisi juda kam uchraydi, shuning uchun siz birinchi variantni ishlatmasangiz, ehtimol bu variantni sozlashingiz shart emas.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Takrorlash kartasi kutadigan maksimal kunlar soni. Takrorlashlar limitiga yetganida, `Qiyin`, `Yaxshi` va `Oson` hammasi bir xil kechikishni beradi.\nBuni qanchalik qisqa oʻrnatsangiz, ish yukingiz shunchalik koʻp boʻladi.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      '6 oydan kam boʻlgan maksimal interval tavsiya etilmaydi.';

  @override
  String get deckOptionsStartingEase => 'Boshlangʻich osonlik';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Yangi kartalar uchun belgilangan osonlik koʻpaytiruvchisi. Birlamchi sifatida, yangi oʻrganilgan kartadagi `Yaxshi` tugmasi keyingi takrorlashni oldingi kechikishdan 2,5 baravar ortiq kechiktiradi.';

  @override
  String get deckOptionsEasyBonus => 'Osonlik bonusi';

  @override
  String get deckOptionsEasyBonusDescription =>
      '`Oson` deb baholaganingizda takrorlash kartasi intervaliga qoʻllaniladigan qoʻshimcha koʻpaytiruvchi.';

  @override
  String get deckOptionsIntervalModifier => 'Interval oʻzgartiruvchisi';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Ushbu koʻpaytiruvchi barcha takrorlashlar uchun qoʻllaniladi. Anki rejalashtiruvchisini yanada konservativ yoki aggressiv qilish uchun kichik tuzatishlar qilish mumkin. Ushbu parametrni oʻzgartirishdan oldin qoʻllanmani koʻring.';

  @override
  String get deckOptionsHardInterval => 'Qiyin interval';

  @override
  String get deckOptionsHardIntervalDescription =>
      '`Qiyin` deb javob berganda takrorlash intervaliga qoʻllaniladigan koʻpaytiruvchi.';

  @override
  String get deckOptionsNewInterval => 'Yangi interval';

  @override
  String get deckOptionsNewIntervalDescription =>
      '`Qaytadan` deb javob berganda takrorlash intervaliga qoʻllaniladigan koʻpaytiruvchi.';

  @override
  String get noteEditorSave => 'Saqlash';

  @override
  String get noteEditorCancel => 'Bekor qilish';

  @override
  String get noteEditorAdd => 'Qoʻshish';

  @override
  String get noteEditorDone => 'Tasdiqlash';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Karta';

  @override
  String get cardInfoCardId => 'Karta ID';

  @override
  String get cardInfoNoteId => 'Qayd ID';

  @override
  String get cardInfoDeck => 'Dasta';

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
  String get cardInfoReviews => 'Takrorlashlar';

  @override
  String get cardInfoLapses => 'Unutilishlar';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Teglar';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Qoʻshildi';

  @override
  String get cardInfoFirstReview => 'Birinchi takrorlash';

  @override
  String get cardInfoLatestReview => 'Oxirgi takrorlash';

  @override
  String get cardInfoDueDate => 'Muddat';

  @override
  String get cardInfoStatsInterval => 'Interval';

  @override
  String get cardInfoEase => 'Osonlik';

  @override
  String get cardInfoStatsReviews => 'Takrorlashlar';

  @override
  String get cardInfoStatsLapses => 'Unutilishlar';

  @override
  String get cardInfoAverageTime => 'Oʻrtacha javob berish vaqti';

  @override
  String get cardInfoTotalTime => 'Jami vaqt';

  @override
  String get cardInfoStatsType => 'Karta turi';

  @override
  String get cardInfoNotetype => 'Qayd turi';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Baho';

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
  String get mediaCheck => 'Media fayllarni tekshirish';

  @override
  String get mediaCheckLoading => 'Media fayllar tekshirilmoqda…';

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
  String get mediaCheckDeleteUnused => 'Ishlatilmaganlarni oʻchirish';

  @override
  String get mediaCheckConfirmTrash =>
      'Ishlatilmagan media fayllar oʻchirilsinmi?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'Oʻchirilganlarni qaytarish';

  @override
  String get mediaCheckEmptyTrash => 'Chiqitdonni boʻshatish';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Teg yoʻq';

  @override
  String get mediaCheckMissingTag => 'missing-media';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Media fayllarni tekshirish';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Bugun';

  @override
  String get statisticsYesterday => 'Kecha';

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
  String get statisticsEaseGraph => 'Javob tugmalari';

  @override
  String get statisticsDifficultyGraph => 'Qiyinlik';

  @override
  String get statisticsRetrievabilityGraph => 'Xotirlanarlik';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Barqarorlik';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Diapazon';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Kunlik yuklama';

  @override
  String get statisticsGraphBacklog => 'Muddati oʻtganlar';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Kecha';

  @override
  String get statisticsPeriodWeek => 'Oʻtgan hafta';

  @override
  String get statisticsPeriodMonth => 'Oʻtgan oy';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Oʻtgan yil';

  @override
  String get statisticsPeriodAllTime => 'Butun vaqt';

  @override
  String get statisticsTypeLearning => 'Oʻrganilmoqda';

  @override
  String get statisticsTypeRelearning => 'Qayta oʻrganilmoqda';

  @override
  String get statisticsTypeYoung => 'Yosh';

  @override
  String get statisticsTypeMature => 'Yetuk';

  @override
  String get statisticsTypeFiltered => 'Filtrlangan';

  @override
  String get statisticsHoursTotal => 'Jami';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Oʻtdi';

  @override
  String get statisticsRetentionFailed => 'Unutildi';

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
  String get statisticsSavePdf => 'PDF saqlash';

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
  String get statisticsPrintAverage => 'Oʻrtacha';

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
  String get statisticsPrintYes => 'Ha';

  @override
  String get statisticsPrintNo => 'Yoʻq';

  @override
  String get emptyCardsTitle => 'Boʻsh kartalar';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Boʻsh karta yoʻq.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Boʻsh kartalarni oʻchirish';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Oʻchirilmoqda...';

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
