// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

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
  String get reviewerBack => 'Kembali';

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
  String get collectionOpenFailed => 'Koleksi tidak dibuka';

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
  String get collectionDefaultDeck => 'Bawaan';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Dasar (dan kartu bolak-balik)';

  @override
  String get collectionBasicOptionalReversed =>
      'Dasar (kartu bolak-balik opsional)';

  @override
  String get collectionCloze => 'Rumpang';

  @override
  String get collectionFront => 'Depan';

  @override
  String get collectionBack => 'Belakang';

  @override
  String get collectionAddReverse => 'Tambahkan bolak-balik';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Belakang ekstra';

  @override
  String get collectionComments => 'Komentar';

  @override
  String get collectionCardOne => 'Kartu 1';

  @override
  String get collectionCardTwo => 'Kartu 2';

  @override
  String get collectionImageOcclusion => 'Oklusi Gambar';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Gambar';

  @override
  String get collectionHeader => 'Header';

  @override
  String get collectionToggleMasks => 'Aktifkan Masker';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'Preferensi';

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
  String get preferencesGeneral => 'Umum';

  @override
  String get preferencesTheme => 'Tema';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'Terang';

  @override
  String get preferencesThemeDark => 'Gelap';

  @override
  String get preferencesLanguage => 'Bahasa';

  @override
  String get preferencesLanguageSystem => 'Bahasa sistem';

  @override
  String get preferencesAccessibility => 'Aksesibilitas';

  @override
  String get preferencesBrowser => 'Peramban Kartu';

  @override
  String get preferencesBrowserFontSize => 'Skala fon penelusur kartu';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'Tampilkan nama berkas di penelusur kartu';

  @override
  String get preferencesControls => 'Kontrol';

  @override
  String get preferencesGestures => 'Aktifkan gestur';

  @override
  String get preferencesGesturesSummary =>
      'Menerapkan gestur sebagai tindakan untuk menjawab dan mengedit kartu.';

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
  String get preferencesCenterVertically => 'Rata tengah';

  @override
  String get preferencesAnswerButtonPosition => 'Posisi tombol jawab';

  @override
  String get preferencesPositionTop => 'Atas';

  @override
  String get preferencesPositionBottom => 'Bawah';

  @override
  String get preferencesPositionHidden => 'Tidak ada';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => 'Mode sentuhan 9-poin';

  @override
  String get preferencesCornerGesturesSummary =>
      'Perbolehkan gestur sentuhan di bagian pojok layar';

  @override
  String get preferencesSwipeSensitivity => 'Sensitivitas usapan';

  @override
  String get preferencesDoubleTapTimeout => 'Selang sentuh dua kali';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'Profil';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => 'Tambah profil';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'Tambah';

  @override
  String get deckPickerAdd => 'Tambah';

  @override
  String get save => 'Simpan';

  @override
  String get cardTemplateEditorTitle => 'Tipe kartu';

  @override
  String get cardTemplate => 'Templat';

  @override
  String get cardTemplateFrontTab => 'Pertanyaan';

  @override
  String get cardTemplateBackTab => 'Jawaban';

  @override
  String get cardTemplateStylingTab => 'Penataan';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'Masukkan bidang';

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
  String get cardTemplateQuestion => 'Templat depan';

  @override
  String get cardTemplateAnswer => 'Templat Belakang';

  @override
  String get cardTemplateCss => 'Penataan';

  @override
  String get cardTemplateSaved => 'Perubahan disimpan.';

  @override
  String get cardTemplateDiscardTitle => 'Batalkan perubahan?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Batalkan';

  @override
  String get editCardTemplates => 'Edit kartu';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'Batal';

  @override
  String get deckPickerCancel => 'Batal';

  @override
  String get rename => 'Ubah nama';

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
  String get close => 'Tutup';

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
  String get deckPickerTitle => 'Dek';

  @override
  String get deckPickerSyncAccount => 'Sinkronisasi akun';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'Dek';

  @override
  String get searchDecks => 'Cari dek';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Tutup';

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
  String get checkDatabase => 'Mengecek Basis data...';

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
  String get databaseCheckProgressTitle => 'Mengecek Basis data...';

  @override
  String get databaseCheckStageIntegrity => 'Mengecek koleksi...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'Mengecek kartu...';

  @override
  String get databaseCheckStageNotes => 'Mengecek catatan...';

  @override
  String get databaseCheckStageHistory => 'Mengecek riwayat...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'Basis data telah dibangun ulang dan dioptimalkan.';

  @override
  String get databaseCheckCorrupt =>
      'Berkas koleksi rusak. Silakan pulihkan dari cadangan otomatis.';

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
    return '$count properti kartu telah diperbaiki.';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    return 'Menambahkan waktu ulasan terakhir ke $count kartu.';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    return '$count kartu tanpa catatan terhapus.';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    return '$count dek yang hilang telah diperbaiki.';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    return '$count dengan kolom yang salah diperbaiki.';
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
    return '$count kartu dengan templat duplikat telah dihapus.';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    return '$count kartu tanpa templat telah dihapus.';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    return '$count entri ulasan dengan properti tidak valid telah diperbaiki.';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    return '$count catatan dengan karakter utf8 tidak valid telah diperbaiki.';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count objek dengan stempel waktu yang akan datang telah diperbaiki.',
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
  String get statisticsDecks => 'Dek';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'Harap gunakan fungsi Periksa Basis Data, lalu coba lagi.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'Belajar';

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
  String get newCards => 'Baru';

  @override
  String get learningCards => 'Sedang dipelajari';

  @override
  String get reviewCards => 'Jatuh tempo';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'Cari dek yang telah dibagi';

  @override
  String get createDeck => 'Buat Dek';

  @override
  String get createFilteredDeck => 'Buat dek terfilter';

  @override
  String get create => 'Buat';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'Nama Baru:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'Yang tertua terlebih dahulu';

  @override
  String get filteredDeckOrderRandom => 'Acak';

  @override
  String get filteredDeckOrderIntervalsAscending => 'Interval yang meningkat';

  @override
  String get filteredDeckOrderIntervalsDescending => 'Interval yang menurun';

  @override
  String get filteredDeckOrderLapses => 'Jeda terjauh';

  @override
  String get filteredDeckOrderAdded => 'Urutan ditambahkan';

  @override
  String get filteredDeckOrderDue => 'Jatuh tempo';

  @override
  String get filteredDeckOrderReverseAdded =>
      'Yang baru saja ditambahkan terlebih dahulu';

  @override
  String get filteredDeckOrderRetrievabilityAscending => 'Keterambilan menaik';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Keterambilan menurun';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'Keterlambatan relatif';

  @override
  String get filter => 'Filter';

  @override
  String get search => 'Cari';

  @override
  String get limitTo => 'Batasi hingga';

  @override
  String get cardsSelectedBy => 'kartu terpilih';

  @override
  String get orderAdded => 'Urutan ditambahkan';

  @override
  String get orderDue => 'Urutan jatuh tempo';

  @override
  String get orderRandom => 'Acak';

  @override
  String get enableSecondFilter => 'Aktifkan filter kedua';

  @override
  String get secondSearch => 'Filter 2';

  @override
  String get secondLimit => 'Batasi hingga';

  @override
  String get options => 'Opsi';

  @override
  String get rescheduleCards =>
      'Jadwalkan ulang kartu-kartu berdasarkan jawaban saya di dek ini.';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'Buat/update dek ini meski kosong';

  @override
  String get build => 'Buat';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'Tambah Catatan';

  @override
  String get browseCards => 'Telusuri kartu';

  @override
  String get rebuildFilteredDeck => 'Rebuild';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'Rename Dek';

  @override
  String get createSubdeck => 'Buat subdek';

  @override
  String get deckOptions => 'Opsi Dek';

  @override
  String get deckOptionsNewLimit => 'Kartu baru/hari';

  @override
  String get deckOptionsReviewLimit => 'peninjauan/hari maksimal';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'Kartu baru/hari';

  @override
  String get deckOptionsReviewDeckLimit => 'peninjauan/hari maksimal';

  @override
  String get deckOptionsNewTodayLimit => 'Kartu baru/hari';

  @override
  String get deckOptionsReviewTodayLimit => 'peninjauan/hari maksimal';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'Kartu baru mengabaikan batas ulasan.';

  @override
  String get deckOptionsApplyAllParentLimits => 'Batas dimulai dari atas.';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'Retensi yang diinginkan';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'Abaikan kartu yang telah ditinjau sebelumnya';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'Jika diatur, kartu yang ditinjau sebelum tanggal yang diberikan akan diabaikan saat mengoptimalkan parameter FSRS. Ini dapat berguna jika Anda mengimpor data penjadwalan orang lain, atau telah mengubah cara Anda menggunakan tombol jawaban.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'Jadwalkan ulang kartu jika terjadi perubahan';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'Tergantung pada tingkat retensi yang Anda inginkan, ini dapat mengakibatkan sejumlah besar kartu menjadi jatuh tempo, sehingga tidak disarankan saat pertama kali beralih dari SM-2.\n\nGunakan opsi ini dengan bijak, karena akan menambahkan entri ulasan ke setiap kartu Anda, dan meningkatkan ukuran koleksi Anda.';

  @override
  String get deckOptionsLearningStepsTitle => 'Langkah pembelajaran';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Satu atau lebih jeda, dipisahkan dengan spasi. Jeda pertama digunakan saat Anda menekan tombol `Lagi` pada kartu baru, dan secara bawaan adalah 1 menit. Tombol `Lumayan` akan melanjutkan ke langkah berikutnya, yang secara bawaan adalah 10 menit. Setelah semua langkah dilalui, kartu akan menjadi kartu ulasan, dan akan muncul pada hari yang berbeda. Jeda umumnya dalam hitungan menit (misal, \'1m\') atau hari (misal, \'2d\'), tetapi jam (misal, \'1h\') dan detik (misal, \'30s\') juga didukung.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'Kembalikan pengaturan ini ke opsi defaultnya?';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'Interval kelulusan kartu baru setidaknya harus sama panjangnya dengan langkah pembelajaran terakhir Anda.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'Interval kelulusan';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'Interval mudah';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'Kembalikan pengaturan ini ke opsi defaultnya?';

  @override
  String get deckOptionsBurySiblingsTitle => 'Pendam';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'When you study a card, related cards of these types can be hidden until the next day.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'Kembalikan pengaturan ini ke opsi defaultnya?';

  @override
  String get deckOptionsBuryNew => 'Pendam kartu terkait';

  @override
  String get deckOptionsBuryNewDescription =>
      'Kubur kartu baru yang terkait hingga keesokan harinya';

  @override
  String get deckOptionsBuryReviews => 'Pendam kartu ulasan terkait';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'Kubur peninjauan yang terkait hingga keesokan harinya.';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Pendam kartu pembelajaran antar hari terkait';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Apakah kartu \'belajar\'  lain dari catatan yang sama dengan interval > 1 hari akan ditunda hingga hari berikutnya.';

  @override
  String get deckOptionsAudioTitle => 'Audio';

  @override
  String get deckOptionsAudioRevert =>
      'Kembalikan pengaturan ini ke opsi defaultnya?';

  @override
  String get deckOptionsDisableAutoplay => 'Jangan putar audio secara otomatis';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'Saat diaktifkan, Anki tidak akan memutar audio secara otomatis.\nAudio dapat diputar secara manual dengan mengklik/mengetuk ikon audio, atau dengan menggunakan tindakan Putar Ulang.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Lewati pertanyaan saat memutar ulang jawaban';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'Apakah audio pertanyaan harus disertakan ketika tindakan Putar Ulang digunakan saat melihat sisi jawaban kartu.';

  @override
  String get deckOptionsTimerTitle => 'Pengatur Waktu';

  @override
  String get deckOptionsTimerRevert =>
      'Kembalikan pengaturan ini ke opsi defaultnya?';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'Detik maksimal jawaban';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'Jumlah detik maksimal yang akan dicatat untuk satu kali ulasan. Jika waktu menjawab\nmelebihi batas ini (misalnya karena Anda meninggalkan layar),\nwaktu yang tercatat akan dibatasi pada nilai yang Anda tetapkan.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki dapat menjadwalkan sesi peninjauan Anda dengan lebih efisien jika setiap pertanyaan dibuat singkat.';

  @override
  String get deckOptionsShowAnswerTimer => 'Tampilkan timer waktu di layar';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'Pada layar Belajar, tampilkan pengatur waktu yang menghitung lama waktu Anda mempelajari setiap kartu.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'Hentikan pengatur waktu saat jawaban ditampilkan.';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Hentikan pengatur waktu saat jawaban ditampilkan.\nIni tidak mempengaruhi statistik';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'Interval mudah setidaknya harus sama panjangnya dengan interval kelulusan kartu baru.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'Saat FSRS diaktifkan, langkah waktu 1 hari atau lebih tidak disarankan.';

  @override
  String get deckOptionsLapsesTitle => 'selang';

  @override
  String get deckOptionsRelearningSteps => 'Langkah pembelajaran ulang';

  @override
  String get deckOptionsMinimumLapseInterval => 'Interval minimal';

  @override
  String get deckOptionsLeechThreshold => 'Ambang batas pemanfaatan';

  @override
  String get deckOptionsLeechAction => 'Aksi pemanfaatan';

  @override
  String get deckOptionsLeechSuspendCard => 'Tangguhkan Kartu';

  @override
  String get deckOptionsLeechTagOnly => 'Hanya Tag';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'Kembalikan pengaturan ini ke opsi defaultnya?';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'Saat FSRS diaktifkan, langkah waktu 1 hari atau lebih tidak disarankan.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'Interval jeda minimum setidaknya harus sama panjangnya dengan langkah kartu yang dipelajari ulang terakhir Anda.';

  @override
  String get deckOptionsNewCardOrderTitle => 'Urutan penyisipan';

  @override
  String get deckOptionsNewCardOrderDue =>
      'Berurutan (kartu paling lama terlebih dulu)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Acak';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Dengan scheduler v3, sebaiknya opsi ini dibiarkan pada pengaturan berurutan, dan sebagai gantinya menyesuaikan urutan pengambilan kartu baru.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Hari-hari Santai';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Senin';

  @override
  String get deckOptionsEasyDayTuesday => 'Selasa';

  @override
  String get deckOptionsEasyDayWednesday => 'Rabu';

  @override
  String get deckOptionsEasyDayThursday => 'Kamis';

  @override
  String get deckOptionsEasyDayFriday => 'Jumat';

  @override
  String get deckOptionsEasyDaySaturday => 'Sabtu';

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
  String get deckOptionsEasyDaySunday => 'Minggu';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimal';

  @override
  String get deckOptionsEasyDayReduced => 'Diringankan';

  @override
  String get deckOptionsEasyDayNormal => 'Normal';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'Setidaknya satu hari harus diatur ke \'Normal\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Tinjauan yang sudah ada tidak akan dijadwalkan ulang kecuali \'Jadwalkan ulang kartu jika terjadi perubahan\' diaktifkan dalam opsi FSRS.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'Prasetel';

  @override
  String get deckOptionsFsrsThisDeckTab => 'Dek ini';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'Optimalkan Semua Preset';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => 'Optimalkan Semua Preset';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'Optimalkan parameter FSRS';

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
    return '$percent% dari $reviews ulasan';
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
    return 'Mengoptimalkan preset $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews ulasan',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'Optimalkan parameter FSRS';

  @override
  String get deckOptionsFsrsParameters => 'Parameter FSRS';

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
      'Parameter FSRS yang diberikan tidak valid. Biarkan kosong untuk menggunakan parameter default.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'Periksa kondisi saat melakukan optimasi';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'Coba Lagi';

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
      'Parameter FSRS saat ini tampaknya sudah optimal.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'Tidak ada ulasan yang ditemukan. Pastikan preset ini diterapkan ke semua deck (termasuk subdeck) yang ingin Anda optimalkan, lalu coba lagi.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'Pemeriksaan Kesehatan:\nFSRS dapat beradaptasi dengan memori Anda dengan baik.';

  @override
  String get deckOptionsFsrsBadFit =>
      'Pemeriksaan Kesehatan:\nKemampuan ingatan Anda sulit diprediksi oleh FSRS. Rekomendasi:\n\n- Tangguhkan atau formulasikan ulang kartu apa pun yang terus-menerus Anda lupakan.\n- Gunakan tombol jawaban secara konsisten. Ingatlah bahwa \"Sulit\" adalah nilai lulus, bukan nilai gagal.\n- Pahami sebelum mengingat.\n\nJika Anda mengikuti saran-saran ini, kinerja biasanya akan meningkat dalam beberapa bulan ke depan.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'Evaluasikan';

  @override
  String get deckOptionsFsrsLegacyCancel => 'Batal';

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
      'Tidak ada ulasan yang ditemukan. Pastikan preset ini diterapkan ke semua deck (termasuk subdeck) yang ingin Anda optimalkan, lalu coba lagi.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'Riwayat peninjauan tidak mencukupi untuk melakukan operasi ini.';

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
  String get deckQuestionAction => 'Aksi pertanyaan';

  @override
  String get deckAnswerAction => 'Tindakan jawaban';

  @override
  String get deckSecondsToShowQuestion => 'Durasi tampilan pertanyaan (detik)';

  @override
  String get deckSecondsToShowAnswer => 'Durasi tampilan jawaban (detik)';

  @override
  String get deckWaitForAudio => 'Tunggu Audio';

  @override
  String get deckAutoAdvanceShowAnswer => 'Tampilkan jawaban';

  @override
  String get deckAutoAdvanceShowReminder => 'Tampilkan pengingat';

  @override
  String get deckAutoAdvanceBuryCard => 'Kubur Kartu';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Jawab Lagi';

  @override
  String get deckAutoAdvanceAnswerGood => 'Jawab Baik';

  @override
  String get deckAutoAdvanceAnswerHard => 'Jawab Sulit';

  @override
  String get deckOptionsDiscardTitle => 'Batalkan perubahan?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Buang';

  @override
  String get customStudy => 'Belajar Kustom';

  @override
  String get exportDeck => 'Ekspor dek';

  @override
  String get exportDialogTitle => 'Ekspor dek';

  @override
  String get exportFormat => 'Format ekspor';

  @override
  String get exportScope => 'Dek';

  @override
  String get allDecks => 'Semua Dek';

  @override
  String get exportCollection => 'Paket Koleksi Anki';

  @override
  String get exportApkg => 'Paket Dek Anki';

  @override
  String get exportNotes => 'Catatan-catatan dalam teks biasa';

  @override
  String get exportCards => 'Kartu-kartu dalam teks biasa';

  @override
  String get export => 'Ekspor';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'Impor';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'Mengimpor file...';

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
  String get exportReadyTitle => 'Ekspor siap';

  @override
  String get exportSave => 'Simpan';

  @override
  String get exportShare => 'Bagikan';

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
  String get includeScheduling => 'Sertakan informasi penjadwalan';

  @override
  String get includeDeckConfigs => 'Sertakan preset-preset dek';

  @override
  String get includeMedia => 'Sertakan media';

  @override
  String get includeLegacy =>
      'Dukungan untuk versi Anki yang lebih lama (lebih lambat/ukuran file lebih besar)';

  @override
  String get includeHtml => 'Sertakan HTML dan referensi media';

  @override
  String get includeTags => 'Sertakan tag';

  @override
  String get includeDeckName => 'Sertakan nama dek';

  @override
  String get includeNotetypeName => 'Sertakan nama jenis catatan';

  @override
  String get includeGuid => 'Sertakan pengidentifikasi unik';

  @override
  String get unbury => 'Bangkitkan kembali/Batal Tangguhan';

  @override
  String get createShortcut => 'Buat shortcut';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'Layar utama Anda tidak memperbolehkan AnkiDroid untuk menambah pintasan';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'Gagal menambah shortcut: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'Sunting deskripsi';

  @override
  String get deckDescriptionLabel => 'Deskripsi';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Deskripsi diperbarui';

  @override
  String get deckDescriptionDiscardTitle => 'Batalkan perubahan?';

  @override
  String get deckDescriptionDiscardMessage => 'Batalkan perubahan?';

  @override
  String get deckDescriptionDiscard => 'Buang';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'Hapus Dek';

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
  String get browserHistoryAllCards => 'Semua kartu';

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
  String get browserHistoryClear => 'Hapus riwayat';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'Semua Koleksi';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'Dek';

  @override
  String get browserFilterNoteTypes => 'Jenis Catatan';

  @override
  String get browserFilterTags => 'Tag';

  @override
  String get browserFilterFlags => 'Bendera';

  @override
  String get browserFilterCardStates => 'Status Kartu';

  @override
  String get browserFilterFlagNone => 'Tanpa Penanda';

  @override
  String get browserFilterFlagRed => 'Merah';

  @override
  String get browserFilterFlagOrange => 'Oranye';

  @override
  String get browserFilterFlagGreen => 'Hijau';

  @override
  String get browserFilterFlagBlue => 'Biru';

  @override
  String get browserFilterFlagPink => 'Pink';

  @override
  String get browserFilterFlagTurquoise => 'Pirus (Turquoise)';

  @override
  String get browserFilterFlagPurple => 'Ungu';

  @override
  String get browserFilterCardStateNew => 'Baru';

  @override
  String get browserFilterCardStateLearning => 'Sedang dipelajari';

  @override
  String get browserFilterCardStateReview => 'Ulasan';

  @override
  String get browserFilterCardStateBuried => 'Terkubur';

  @override
  String get browserFilterCardStateSuspended => 'Ditangguhkan';

  @override
  String get browserSaveSearch => 'Simpan pencarian';

  @override
  String get browserSavedSearches => 'Pencarianku';

  @override
  String get browserSavedSearchName => 'Nama untuk pencarian sekarang';

  @override
  String get browserSavedSearchDuplicate => 'Nama sudah ada';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'Pertanyaan';

  @override
  String get browserColumnAnswer => 'Jawaban';

  @override
  String get browserColumnSortField => 'Sortir Bidang';

  @override
  String get browserColumnDeck => 'Dek';

  @override
  String get browserColumnTags => 'Tag';

  @override
  String get browserColumnCards => 'Kartu';

  @override
  String get browserColumnCardType => 'Jenis Kartu';

  @override
  String get browserColumnNoteType => 'Jenis Catatan';

  @override
  String get browserColumnDue => 'Jatuh tempo';

  @override
  String get browserColumnEase => 'Ease';

  @override
  String get browserColumnAverageEase => 'Rata-rata tingkat kemudahan';

  @override
  String get browserColumnCardModified => 'Kartu dimodifikasi';

  @override
  String get browserColumnCreated => 'Dibuat';

  @override
  String get browserColumnNoteModified => 'Catatan dimodifikasi';

  @override
  String get browserColumnInterval => 'Interval';

  @override
  String get browserColumnAverageInterval => 'Rata-rata interval';

  @override
  String get browserColumnLapses => 'Selang';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'Tingkat Kesulitan';

  @override
  String get browserColumnFsrsRetrievability => 'Dapat-ambil-ulang';

  @override
  String get browserColumnFsrsStability => 'Stabilitas';

  @override
  String get browserColumnOriginalPosition => 'Posisi';

  @override
  String get browserDueFiltered => '(terfilter)';

  @override
  String get browserNew => 'Baru';

  @override
  String browserDueNew(int count) {
    return 'Baru #$count';
  }

  @override
  String get browserLearning => '(sedang dipelajari)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount second';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count detik',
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
      other: '$count menit',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount hour';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count jam',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount day';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count hari',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount month';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count bulan',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount year';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count tahun',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'Beralih Kartu/Catatan';

  @override
  String get browserModeCards => 'Kartu';

  @override
  String get browserModeNotes => 'Catatan';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'Belajar';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'Waktu pertanyaan telah berlalu';

  @override
  String get reviewerAnswerReminder => 'Waktu menjawab telah berlalu';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'Tampilkan jawaban';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Mulai rekam';

  @override
  String get reviewerStopVoiceRecording => 'Selesai rekam';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'Mainkan';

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
  String get reviewerAgain => 'Ulang';

  @override
  String get reviewerHard => 'Sulit';

  @override
  String get reviewerGood => 'Baik';

  @override
  String get reviewerEasy => 'Mudah';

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
  String get reviewerTimeboxTitle => 'Batas waktu telah tercapai';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps kartu dipelajari dalam $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes menit',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'Lanjut';

  @override
  String get reviewerTimeboxFinish => 'Selesai';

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
  String get browserPreviewMark => 'Muncul/sembunyikan Tanda';

  @override
  String get browserPreviewFlag => 'Penanda';

  @override
  String get browserPreviewEdit => 'Edit catatan';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'Tanpa Penanda';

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
  String get browserPreviewPrevious => 'Kembali';

  @override
  String get browserPreviewNext => 'Berikutnya';

  @override
  String get browserPreviewShowAnswer => 'Tampilkan jawaban';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current dari $total';
  }

  @override
  String get browserPreview => 'Pratinjau';

  @override
  String get browserEdit => 'Ubah';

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
    return '$action terurung';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'Urung $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'Ulangi $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action terurung';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'Ulangi $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'Urungkan';

  @override
  String get browserRedoBulkAction => 'Ulangi';

  @override
  String get browserSuspend => 'Tangguhkan';

  @override
  String get browserBury => 'Kubur';

  @override
  String get browserDelete => 'Hapus';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'Pilih urutan tampilan';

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
  String get noteEditorTitle => 'Edit catatan';

  @override
  String get noteEditorAddTitle => 'Tambah catatan';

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
  String get noteEditorSaving => 'Menyimpan catatan';

  @override
  String get noteEditorSaved => 'Catatan Disimpan';

  @override
  String get noteEditorManageTypes => 'Kelola tipe catatan';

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
  String get noteEditorTags => 'Tag';

  @override
  String get noteEditorEditTags => 'Edit tag';

  @override
  String get noteEditorAddTag => 'Tambah tag';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'This tag already exists';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'Filter tag';

  @override
  String get noteEditorDeck => 'Dek';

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
  String get noteEditorNoteType => 'Jenis Catatan';

  @override
  String get noteEditorChooseDeck => 'Pilih Dek';

  @override
  String get noteEditorFilterDecks => 'Cari dek';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'Bidang pertama kosong';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Tidak dapat menambahkan. Anda mungkin belum menambahkan oklusi apa pun, atau bidang pertama kosong.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'Kosongan Kloza hanya bekerja pada tipe catatan Kloza';

  @override
  String get noteEditorFieldNotCloze =>
      'Perumpangan hanya dapat digunakan pada bidang yang menggunakan filter \'rumpang:\'. Biasanya ada pada bidang pertama.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'Selesai';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'Menghapus dek…';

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
  String get undoDeckDeletion => 'Urungkan';

  @override
  String get redoDeckDeletion => 'Ulangi';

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
  String get undoDeckUnbury => 'Urungkan';

  @override
  String get redoDeckUnbury => 'Ulangi';

  @override
  String get customStudyCardStateOrTag =>
      'Belajar berdasarkan kondisi kartu atau label';

  @override
  String get customStudyNewCardsOnly => 'Hanya kartu baru';

  @override
  String get customStudyDueCardsOnly => 'Kartu masa jatuh tempo saja';

  @override
  String get customStudyReviewCardsRandom =>
      'Semua kartu ulasan berurutan acak';

  @override
  String get customStudyAllCardsRandom =>
      'Semua kartu berurutan acak (jangan diatur ulang)';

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
  String get reviewAhead => 'Tinjau lebih awal';

  @override
  String get reviewAheadDays => 'TInjau lebih awal ke depan sebanyak';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'TInjau kartu yang dilupakan';

  @override
  String get forgottenCardsDays => 'Tinjau kartu yang dilupakan terakhir kali';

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
  String get previewNewCards => 'Tinjau kartu baru';

  @override
  String get previewNewCardsDays =>
      'Tinjau kartu baru yang ditambahkan terakhir';

  @override
  String get increaseTodaysNewLimit => 'Tingkatkan batas kartu baru hari ini';

  @override
  String get increaseTodaysReviewLimit => 'Tingkatkan batas kartu ulasan';

  @override
  String availableNewCards(String countString) {
    return 'Kartu baru yang tersedia: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Kartu ulasan yang tersedia: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count di sub dek)';
  }

  @override
  String get ok => 'OK';

  @override
  String get deckPickerOk => 'OK';

  @override
  String get customStudyNoCards =>
      'Tidak ada kartu yang cocok dengan kriteria yang Anda berikan';

  @override
  String get day => 'day';

  @override
  String get days => 'hari';

  @override
  String get fsrsSimulatorTitle => 'Simulasi FSRS (Eksperimental)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'Tingkat retensi yang Diinginkan untuk simulasi FSRS (Eksperimental)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'Berapa hari untuk simulasi';

  @override
  String get fsrsSimulatorExtraCards => 'Kartu baru tambahan untuk simulasi';

  @override
  String get fsrsSimulatorDesiredRetention => 'Retensi yang diinginkan';

  @override
  String get fsrsSimulatorAdvanced => 'Pengaturan Tingkat Lanjut';

  @override
  String get fsrsSimulatorMaxInterval => 'Interval maksimal';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'Kartu baru mengabaikan batas ulasan.';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Tangguhkan kartu-kartu bandel';

  @override
  String get fsrsSimulatorLeechThreshold => 'Ambang batas pemanfaatan';

  @override
  String get fsrsSimulatorSmooth => 'Grafik halus';

  @override
  String get fsrsSimulatorEasyDays => 'Hari-hari Santai';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'Simulasikan';

  @override
  String get fsrsSimulatorClearLast => 'Hapus Simulasi Terakhir';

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
  String get fsrsSimulatorMemorized => 'Diingat';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'Retensi';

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
  String get fsrsSimulatorReviewOrder => 'Urutan penyortiran ulasan';

  @override
  String get fsrsSimulatorOptimalRetention => 'Compute optimal retention';

  @override
  String get fsrsSimulatorComputeOptimalRetention => 'Compute recommendation';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'Iterasi: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'Retensi minimum yang disarankan: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'Tingkat retensi yang Anda inginkan saat ini masih di bawah optimal. Disarankan untuk meningkatkannya.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'Tidak dapat menentukan retensi minimum yang direkomendasikan.';

  @override
  String get fsrsReviewOrderDay => 'Tenggat waktu, lalu acak';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Tenggat waktu, lalu dek';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Dek, lalu tenggat waktu';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'Interval menaik';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'Interval menurun';

  @override
  String get fsrsReviewOrderEaseAscending => 'Kemudahan menaik';

  @override
  String get fsrsReviewOrderEaseDescending => 'Kemudahan menurun';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => 'Keterambilan menaik';

  @override
  String get fsrsReviewOrderRetrievabilityDescending => 'Keterambilan menurun';

  @override
  String get fsrsReviewOrderRandom => 'Acak';

  @override
  String get deckOptionsDisplayOrderTitle => 'Urutan tampilan';

  @override
  String get deckOptionsNewGatherPriority => 'urutan pengambilan kartu baru';

  @override
  String get deckOptionsGatherDeck => 'Dek';

  @override
  String get deckOptionsGatherDeckThenRandomNotes => 'Dek, lalu catatan acak';

  @override
  String get deckOptionsGatherLowestPosition => 'Posisi urut naik';

  @override
  String get deckOptionsGatherHighestPosition => 'Posisi urut turun';

  @override
  String get deckOptionsGatherRandomNotes => 'Catatan acak';

  @override
  String get deckOptionsGatherRandomCards => 'Kartu acak';

  @override
  String get deckOptionsNewCardSortOrder => 'Urutan penyortiran kartu baru';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Jenis kartu, lalu urutan pengambilan';

  @override
  String get deckOptionsSortGather => 'Urutan pengambilan';

  @override
  String get deckOptionsSortTemplateThenRandom => 'Tipe kartu, lalu acak';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Catatan acak, lalu tipe kartu';

  @override
  String get deckOptionsSortRandom => 'Acak';

  @override
  String get deckOptionsNewReviewMix => 'Urutan baru/ulasan';

  @override
  String get deckOptionsInterdayLearningMix =>
      'Urutan pelajaran antar hari/ulasan';

  @override
  String get deckOptionsMixWithReviews => 'Campur dengan ulasan';

  @override
  String get deckOptionsMixAfterReviews => 'Tampilkan setelah ulasan';

  @override
  String get deckOptionsMixBeforeReviews => 'Tampilkan sebelum ulasan';

  @override
  String get deckOptionsReviewOrder => 'Urutan penyortiran ulasan';

  @override
  String get deckOptionsReviewDueDateThenRandom => 'Tenggat waktu, lalu acak';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Tenggat waktu, lalu dek';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Dek, lalu tenggat waktu';

  @override
  String get deckOptionsReviewIntervalsAscending => 'Interval menaik';

  @override
  String get deckOptionsReviewIntervalsDescending => 'Interval menurun';

  @override
  String get deckOptionsReviewEaseAscending => 'Kemudahan menaik';

  @override
  String get deckOptionsReviewEaseDescending => 'Kemudahan menurun';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Kartu termudah pertama';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Kartu tersulit pertama';

  @override
  String get deckOptionsReviewRetrievabilityAscending => 'Keterambilan menaik';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Keterambilan menurun';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'Keterlambatan relatif';

  @override
  String get deckOptionsReviewRandom => 'Acak';

  @override
  String get deckOptionsReviewAdded => 'Urutan ditambahkan';

  @override
  String get deckOptionsReviewReverseAdded =>
      'Yang baru saja ditambahkan terlebih dahulu';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'Tingkat lanjut';

  @override
  String get deckOptionsAdvancedRevert =>
      'Kembalikan pengaturan ini ke opsi defaultnya?';

  @override
  String get deckOptionsCustomScheduling => 'Penjadwalan khusus';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'Ini mempengaruhi seluruh koleksi dek Anda. Harap gunakan dengan bijak!';

  @override
  String get deckOptionsMaximumInterval => 'Interval maksimal';

  @override
  String get deckOptionsHistoricalRetention => 'Retensi historis';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'Ketika sebagian riwayat ulasan Anda hilang, FSRS perlu mengisi kekosongan tersebut. Secara default, FSRS akan menganggap bahwa ketika Anda melakukan ulasan lama tersebut, Anda mengingat sebanyak 90% dari materi itu.\nJika tingkat retensi lama Anda jauh lebih tinggi atau lebih rendah dari 90%, menyesuaikan opsi ini akan memungkinkan FSRS untuk memperkirakan ulasan yang hilang dengan lebih baik.\n\nRiwayat ulasan Anda mungkin tidak lengkap karena dua alasan:\n1. Karena Anda menggunakan opsi \'Abaikan kartu yang telah ditinjau sebelumnya\'.\n2. Karena Anda sebelumnya menghapus log ulasan untuk mengosongkan ruang, atau mengimpor materi dari program SRS yang berbeda.\n\nMasih ada lagi, tapi sisa-sisa itu cukup jarang terjadi, jadi kecuali Anda menggunakan opsi pertama, Anda mungkin tidak perlu menyesuaikan opsi ini.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'Jumlah hari maksimum yang akan ditunggu oleh kartu ulasan. Ketika ulasan telah mencapai batas, `Sulit`, `Baik`, dan `Mudah` semuanya akan memberikan penundaan yang sama.\n\nSemakin pendek Anda menetapkan ini, semakin besar beban studi Anda.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'Interval maksimal kurang dari 6 bulan tidak disarankan.';

  @override
  String get deckOptionsStartingEase => 'Kemudahan di awal';

  @override
  String get deckOptionsStartingEaseDescription =>
      'Pengali kemudahan yang akan digunakan kartu baru saat pertama kali dipelajari. Secara default, tombol `Baik` pada kartu yang baru dipelajari akan menunda ulasan berikutnya sebanyak 2,5 kali penundaan sebelumnya.';

  @override
  String get deckOptionsEasyBonus => 'Bonus mudah';

  @override
  String get deckOptionsEasyBonusDescription =>
      'Pengali tambahan yang diterapkan pada jeda kartu ulasan saat Anda memberi peringkat `Mudah`.';

  @override
  String get deckOptionsIntervalModifier => 'Pengubah interval';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'Pengali ini diterapkan pada semua ulasan, dan penyesuaian kecil dapat digunakan\nuntuk membuat Anki lebih konservatif atau agresif dalam penjadwalannya. Silakan lihat\npanduan manual sebelum mengubah opsi ini.';

  @override
  String get deckOptionsHardInterval => 'Interval sulit';

  @override
  String get deckOptionsHardIntervalDescription =>
      'Pengali yang diterapkan pada interval peninjauan saat menjawab `Sulit`.';

  @override
  String get deckOptionsNewInterval => 'Interval baru';

  @override
  String get deckOptionsNewIntervalDescription =>
      'Pengali yang diterapkan pada interval peninjauan saat menjawab `Lagi`.';

  @override
  String get noteEditorSave => 'Simpan';

  @override
  String get noteEditorCancel => 'Batal';

  @override
  String get noteEditorAdd => 'Tambahkan';

  @override
  String get noteEditorDone => 'Konfirmasi';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'Kartu';

  @override
  String get cardInfoCardId => 'ID Kartu';

  @override
  String get cardInfoNoteId => 'ID Catatan';

  @override
  String get cardInfoDeck => 'Dek';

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
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => 'Selang';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'Tag';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'Ditambahkan';

  @override
  String get cardInfoFirstReview => 'Ulasan pertama';

  @override
  String get cardInfoLatestReview => 'Ulasan Terbaru';

  @override
  String get cardInfoDueDate => 'Jatuh tempo';

  @override
  String get cardInfoStatsInterval => 'Interval';

  @override
  String get cardInfoEase => 'Ease';

  @override
  String get cardInfoStatsReviews => 'Ulasan';

  @override
  String get cardInfoStatsLapses => 'Selang';

  @override
  String get cardInfoAverageTime => 'Waktu respons rata-rata';

  @override
  String get cardInfoTotalTime => 'Total waktu';

  @override
  String get cardInfoStatsType => 'Jenis Kartu';

  @override
  String get cardInfoNotetype => 'Jenis Catatan';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'Rating';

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
  String get mediaCheck => 'Periksa Media';

  @override
  String get mediaCheckLoading => 'Memeriksa media…';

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
  String get mediaCheckDeleteUnused => 'Hapus yang tidak digunakan';

  @override
  String get mediaCheckConfirmTrash => 'Hapus media tidak terpakai?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash =>
      'Pulihkan kembali file yang telah dihapus';

  @override
  String get mediaCheckEmptyTrash => 'Kosongkan Sampah';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'Tag hilang';

  @override
  String get mediaCheckMissingTag => 'Media-hilang';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'Periksa Media';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'Hari ini';

  @override
  String get statisticsYesterday => 'Kemarin';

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
  String get statisticsEaseGraph => 'Tombol jawaban';

  @override
  String get statisticsDifficultyGraph => 'Tingkat Kesulitan';

  @override
  String get statisticsRetrievabilityGraph => 'Dapat-ambil-ulang';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Stabilitas';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Jangkauan';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Beban harian';

  @override
  String get statisticsGraphBacklog => 'Hutang';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Kemarin';

  @override
  String get statisticsPeriodWeek => 'Minggu lalu';

  @override
  String get statisticsPeriodMonth => 'Bulan lalu';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Tahun lalu';

  @override
  String get statisticsPeriodAllTime => 'Sepanjang masa';

  @override
  String get statisticsTypeLearning => 'Sedang dipelajari';

  @override
  String get statisticsTypeRelearning => 'Dipelajari ulang';

  @override
  String get statisticsTypeYoung => 'Belum matang';

  @override
  String get statisticsTypeMature => 'Matang';

  @override
  String get statisticsTypeFiltered => 'Ter-filter';

  @override
  String get statisticsHoursTotal => 'Total';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Lulus';

  @override
  String get statisticsRetentionFailed => 'Gagal';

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
  String get statisticsSavePdf => 'Simpan sebagai PDF';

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
  String get statisticsPrintAverage => 'Rata-rata';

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
  String get statisticsPrintYes => 'Ya';

  @override
  String get statisticsPrintNo => 'Tidak';

  @override
  String get emptyCardsTitle => 'Kartu kosong';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'Tidak ada kartu kosong.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'Hapus kartu-kartu kosong';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'Menghapus...';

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
