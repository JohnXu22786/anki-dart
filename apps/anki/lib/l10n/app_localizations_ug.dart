// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uighur Uyghur (`ug`).
class AppLocalizationsUg extends AppLocalizations {
  AppLocalizationsUg([String locale = 'ug']) : super(locale);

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
  String get reviewerBack => 'قايت';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'باشلاش';

  @override
  String get tryAgain => 'قايتا سىنا';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'توپلام ئېچىلمىدى';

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
  String get collectionDefaultDeck => 'كۆڭۈلدىكى';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'ئاساسى (ئۆرۈلىدىغان كارتا)';

  @override
  String get collectionBasicOptionalReversed =>
      'ئاساسى (تاللاشچان ئۆرۈلىدىغان كارتا)';

  @override
  String get collectionCloze => 'بوش ئورۇن تولدۇرۇش';

  @override
  String get collectionFront => 'خەت نۇسخا';

  @override
  String get collectionBack => 'قايت';

  @override
  String get collectionAddReverse => 'ئەكسىچە كارتا قوش';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'ئارقا تەرەپ قوشۇمچە مەزمۇن';

  @override
  String get collectionComments => 'ئىزاھات';

  @override
  String get collectionCardOne => '1-كارتا';

  @override
  String get collectionCardTwo => '2-كارتا';

  @override
  String get collectionImageOcclusion => 'سۈرەت دالدىلاش';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'سۈرەت';

  @override
  String get collectionHeader => 'بەت قاش';

  @override
  String get collectionToggleMasks => 'نىقاب ئالماشتۇر';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'مايىللىق';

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
  String get preferencesGeneral => 'ئادەتتىكى';

  @override
  String get preferencesTheme => 'ئۆرنەك';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'يورۇق';

  @override
  String get preferencesThemeDark => 'قاراڭغۇ';

  @override
  String get preferencesLanguage => 'تىل';

  @override
  String get preferencesLanguageSystem => 'سىستېما تىلى';

  @override
  String get preferencesAccessibility => 'قوشۇمچە ئىقتىدار';

  @override
  String get preferencesBrowser => 'كارتا كۆرگۈچ';

  @override
  String get preferencesBrowserFontSize => 'كارتا كۆرگۈچ خەت ئۆلچىمى';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'كارتا كۆرگۈچتە ھۆججەت ئاتىنى كۆرسىتىدۇ';

  @override
  String get preferencesControls => 'تىزگىنلەر';

  @override
  String get preferencesGestures => 'قول ئىشارەتنى قوزغات';

  @override
  String get preferencesGesturesSummary =>
      'جاۋاب ۋە كارتا تەھرىرلەشكە ئوخشاش مەشغۇلاتقا قول ئىشارىتى بەلگىلەيدۇ.';

  @override
  String get preferencesReviewer => 'ئۆگىنىش ئېكرانى';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'جاۋاب توپچەنى كۆرسەت';

  @override
  String get preferencesHideHardAndEasy => '«تەس» ۋە «ئاسان» توپچەنى يوشۇر';

  @override
  String get preferencesCenterVertically => 'ئۇتتۇرىغا توغرىلا';

  @override
  String get preferencesAnswerButtonPosition => 'جاۋاب توپچەنىڭ ئورنى';

  @override
  String get preferencesPositionTop => 'چوققا';

  @override
  String get preferencesPositionBottom => 'ئاستى';

  @override
  String get preferencesPositionHidden => 'يوق';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9 نۇقتا سەزگۈچ';

  @override
  String get preferencesCornerGesturesSummary =>
      'ئېكران بۇلۇڭلىرى تېگىشىش قول ئىشارىتىگە يول قويىدۇ';

  @override
  String get preferencesSwipeSensitivity => 'سۈرۈش سەزگۈرلۈكى';

  @override
  String get preferencesDoubleTapTimeout => 'ۋاقىت ئارىلىقى قوش چېكىلىدۇ';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'تەرجىمىھال';

  @override
  String get switchProfileTitle => 'تەرجىمىھال ئالماشتۇر';

  @override
  String get addProfile => 'تەرجىمىھال قوش';

  @override
  String get profileName => 'تەرجىمىھال ئىسمى';

  @override
  String get profileNameEmptyError => 'تەرجىمىھال ئىسمى بوش قالمايدۇ';

  @override
  String profileNameTooLongError(int limit) {
    return 'تەرجىمىھال ئىسمى چوقۇم $limit ھەر ياكى ئۇنىڭدىن قىسقا بولىدۇ';
  }

  @override
  String get add => 'قوش';

  @override
  String get deckPickerAdd => 'قوش';

  @override
  String get save => 'ساقلا';

  @override
  String get cardTemplateEditorTitle => 'كارتا تۈرى';

  @override
  String get cardTemplate => 'قېلىپ';

  @override
  String get cardTemplateFrontTab => 'سوئال';

  @override
  String get cardTemplateBackTab => 'جاۋاب';

  @override
  String get cardTemplateStylingTab => 'ئۇسلۇب';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'بۆلەك قىستۇر';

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
  String get cardTemplateQuestion => 'ئالدى قېلىپ';

  @override
  String get cardTemplateAnswer => 'كەينى قېلىپ';

  @override
  String get cardTemplateCss => 'ئۇسلۇب';

  @override
  String get cardTemplateSaved => 'ئۆزگىرىش ساقلاندى.';

  @override
  String get cardTemplateDiscardTitle => 'ئۆزگىرىشنى تاشلىۋېتەمدۇ؟';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'تاشلىۋەت';

  @override
  String get editCardTemplates => 'كارتا تەھرىر';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'ۋاز كەچ';

  @override
  String get deckPickerCancel => 'ۋاز كەچ';

  @override
  String get rename => 'ئات ئۆزگەرت';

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
  String get close => 'ياپ';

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
  String get deckPickerTitle => 'دەستە';

  @override
  String get deckPickerSyncAccount => 'ھېساباتنى قەدەمداشلا';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'دەستە';

  @override
  String get searchDecks => 'دەستە ئىزدە';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'ياپ';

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
  String get addReminder => 'ئەسكەرتىش قوش';

  @override
  String get editReminder => 'تەكرارلاش ئەسكەرتىشى تەھرىر';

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
  String get addDeckReminder => 'ئەسكەرتىش قوش';

  @override
  String get addAllDecksReminder => 'ئەسكەرتىش قوش';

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
  String get checkDatabase => 'ساندان تەكشۈر';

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
  String get databaseCheckProgressTitle => 'ساندان تەكشۈر';

  @override
  String get databaseCheckStageIntegrity => 'توپلامنى تەكشۈرۈۋاتىدۇ…';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'كارتىنى تەكشۈرۈۋاتىدۇ…';

  @override
  String get databaseCheckStageNotes => 'خاتىرە تەكشۈرۈۋاتىدۇ…';

  @override
  String get databaseCheckStageHistory => 'تارىخنى تەكشۈرۈۋاتىدۇ…';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'ساندان قايتا  قۇرۇلۇپ ئەلالاشتۇرۇلدى.';

  @override
  String get databaseCheckCorrupt =>
      'توپلام ھۆججىتى بۇزۇلغان. ئۆزلۈكىدىن زاپاسلانغاندىن ئەسلىگە قايتۇرۇڭ.';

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
      other: 'ئىناۋەتسىز كارتا خاسلىقىدىن $count ئوڭشالدى.',
      one: 'ئىناۋەتسىز كارتا خاسلىقىدىن $count ئوڭشالدى.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count كارتىغا ئاخىرقى قېتىم تەكشۈرگەن ۋاقىت قوشۇلدى.',
      one: '$count كارتىغا ئاخىرقى قېتىم تەكشۈرگەن ۋاقىت قوشۇلدى.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'خاتىرىسى يوقالغان $count كارتا ئۆچۈرۈلدى.',
      one: 'خاتىرىسى يوقالغان $count كارتا ئۆچۈرۈلدى.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كەم دەستەدىن $count ئوڭشالدى.',
      one: 'كەم دەستەدىن $count ئوڭشالدى.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بۆلەك سانى خاتا بولغان $count خاتىرە ئوڭشالدى.',
      one: 'بۆلەك سانى خاتا بولغان $count خاتىرە ئوڭشالدى.',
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
      other: 'قېلىپى تەكرارلانغان $count كارتا ئۆچۈرۈلدى.',
      one: 'قېلىپى تەكرارلانغان $count كارتا ئۆچۈرۈلدى.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قېلىپى يوق $count كارتا ئۆچۈرۈلدى.',
      one: 'قېلىپى يوق $count كارتا ئۆچۈرۈلدى.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'خاسلىقى ئىناۋەتسىز تەكرار قىلىنغان كارتىدىن $count ئوڭشالدى',
      one: 'خاسلىقى ئىناۋەتسىز تەكرار قىلىنغان كارتىدىن $count ئوڭشالدى',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ئىناۋەتسىز utf8 ھەرپ بار خاتىرىدىن $count ئوڭشالدى',
      one: 'ئىناۋەتسىز utf8 ھەرپ بار خاتىرىدىن $count ئوڭشالدى',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كەلگۈسى ۋاقىت تامغىسى بار $count ئوبيېكت ئوڭشالدى.',
      one: 'كەلگۈسى ۋاقىت تامغىسى بار $count ئوبيېكت ئوڭشالدى.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'ئىستاتىستىكا سانلىق مەلۇمات';

  @override
  String get statisticsDecks => 'دەستە';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'ساندان تەكشۈرۈش مەشغۇلاتىنى ئىشلىتىپ ئاندىن قايتا سىناڭ.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'ئۆگىنىش';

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
  String get newCards => 'يېڭى';

  @override
  String get learningCards => 'ئۆگىنىۋاتىدۇ';

  @override
  String get reviewCards => 'مۆھلەت';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'ھەمبەھىر دەستىگە ئېرىشىش';

  @override
  String get createDeck => 'دەستە قۇر';

  @override
  String get createFilteredDeck => 'سۈزۈلگەن دەستە قۇر';

  @override
  String get create => 'قۇر';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'يېڭى ئات:';

  @override
  String get deckNameExists => 'ئاتى مەۋجۇد';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'باشقا كۆرگىنى ئالدىدا';

  @override
  String get filteredDeckOrderRandom => 'خالىغانچە';

  @override
  String get filteredDeckOrderIntervalsAscending => 'ئۆسكۈچى مەزگىل';

  @override
  String get filteredDeckOrderIntervalsDescending => 'كېمەيگۈچى مەزگىل';

  @override
  String get filteredDeckOrderLapses => 'كۆپ ئۇنتۇلىدىغان';

  @override
  String get filteredDeckOrderAdded => 'قوشۇلغان تەرتىپتە';

  @override
  String get filteredDeckOrderDue => 'مۆھلەت';

  @override
  String get filteredDeckOrderReverseAdded => 'ئاخىرىدا قوشۇلغىنى ئالدىدا';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'ئۆسكۈچى ئەستە تۇتۇشچانلىق';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'كېڭەيگۈچى ئەستە تۇتۇشچانلىق';

  @override
  String get filteredDeckOrderRelativeOverdueness =>
      'نىسپىي ۋاقىت ھالقىشچانلىقى بويىچە';

  @override
  String get filter => 'سۈزگۈچ';

  @override
  String get search => 'ئىزدە';

  @override
  String get limitTo => 'چېكى';

  @override
  String get cardsSelectedBy => 'كارتا تاللاش ئۇسۇلى';

  @override
  String get orderAdded => 'قوشۇلغان تەرتىپتە';

  @override
  String get orderDue => 'مۆھلەت تەرتىپىدە';

  @override
  String get orderRandom => 'خالىغانچە';

  @override
  String get enableSecondFilter => 'ئىككىنچى سۈزگۈچنى قوزغات';

  @override
  String get secondSearch => '2-سۈزگۈچ';

  @override
  String get secondLimit => 'چېكى';

  @override
  String get options => 'تاللانما';

  @override
  String get rescheduleCards =>
      'بۇ دەستىدىكى جاۋاب بېرىش ئەھۋالىمغا ئاساسەن كارتىنى قايتىدىن كۈنتەرتىپكە تىزىدۇ.';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty =>
      'ئەگەر بوش بولغان تەقدىردىمۇ بۇ دەستەنى قۇرىدۇ/يېڭىلايدۇ';

  @override
  String get build => 'قۇر';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'خاتىرە قوش';

  @override
  String get browseCards => 'كارتا كۆرسەت';

  @override
  String get rebuildFilteredDeck => 'قايتا قۇر';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'دەستە ئاتىنى ئۆزگەرت';

  @override
  String get createSubdeck => 'تارماق دەستە قۇر';

  @override
  String get deckOptions => 'دەستە تاللانما';

  @override
  String get deckOptionsNewLimit => 'يېڭى كارتا/كۈن';

  @override
  String get deckOptionsReviewLimit =>
      'كۈندىلىك تەكرارلاش يۇقىرى چېكى(كارتا/كۈن)';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'يېڭى كارتا/كۈن';

  @override
  String get deckOptionsReviewDeckLimit =>
      'كۈندىلىك تەكرارلاش يۇقىرى چېكى(كارتا/كۈن)';

  @override
  String get deckOptionsNewTodayLimit => 'يېڭى كارتا/كۈن';

  @override
  String get deckOptionsReviewTodayLimit =>
      'كۈندىلىك تەكرارلاش يۇقىرى چېكى(كارتا/كۈن)';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'يېڭى كارتا تەكرارلاش چېكىنىڭ تەسىرىگە ئۇچرىمايدۇ';

  @override
  String get deckOptionsApplyAllParentLimits => 'چوققىسىدىن باشلاش چېكى';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention =>
      'ئارزۇدىكى ئەستە ساقلاش نىسبىتى';

  @override
  String get deckOptionsIgnoreBeforeDate =>
      'ئىلگىرىكى تەكرارلاش خاتىرىسىگە پەرۋا قىلما';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'ئەگەر تەڭشەلسە، FSRS پارامېتىرىنى ئەلالاشتۇرۇش بېرىلگەن چېسلادىن ئىلگىرىكى كارتا تەكرارلاش خاتىرىسىگە پەرۋا قىلمايدۇ. بۇ تاللانما باشقىلارنىڭ كۈنتەرتىپىدىكى سانلىق مەلۇماتنى ئەكىرگەندە ئىشلىتىشكە بولىدۇ ياكى ھەر قايسى جاۋاب توپچە ئۇسۇلىنى ئۆزگەرتكەندە ماس كېلىدۇ.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'ئۆزگەرگەندە كارتىنى قايتا كۈنتەرتىپكە تىزىدۇ';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'سىز تەڭشىگەن ئەستە ساقلاش نىسبىتىگە ئاساسەن، كۆپ مىقداردىكى كارتىنىڭ مۆھلىتى توشۇشى مۇمكىن. شۇڭلاشقا تۇنجى قېتىم SM2 دىن ئالماشتۇرغاندا بۇ تاللانمىنى قوزغىتىش تەۋسىيە قىلىنمايدۇ.\n\nبۇ تاللانما تاللانسا ھەر بىر خاتىرىگە تەكرارلاش خاتىرىسى قوشۇلىدۇ ھەمدە توپلامنىڭ سىغىمىنى ئاشۇرىدۇ، شۇڭا ئېھتىيات بىلەن ئىشلىتىڭ.';

  @override
  String get deckOptionsLearningStepsTitle => 'ئۆگىنىش باسقۇچى';

  @override
  String get deckOptionsLearningStepsDescription =>
      'بىر ياكى بىر قانچە كېچىكتۈرۈش بوشلۇق بىلەن ئايرىلىدۇ. بىرىنچى كېچىكتۈرۈش يېڭى كارتا ئۆگەنگەندە، «تەكرار» نى تاللىغاندىن كېيىن كارتا قايتا كۆرۈنىدىغان ۋاقىت ئارىلىقى (كۆڭۈلدىكى قىممىتى 1 مىنۇت). ئىككىنچى كېچىكتۈرۈش يېڭى كارتا ئۆگەنگەندە، «ياخشى» نى تاللىغاندىن كېيىن كېيىنكى باسقۇچتىكى ۋاقىت ئارىلىقى (كۆڭۈلدىكى قىممىتى 10 مىنۇت). ھەممە باسقۇچتىن كېيىن، كارتا تەكرارلايدىغان كارتىغا ئۆزگىرىپ ئوخشاش بولمىغان كۈنلەردە كۆرۈنىدۇ. كېچىكتۈرۈلۈش ۋاقتى ئادەتتە مىنۇت (مەسىلەن «1m») ياكى كۈن (مەسىلەن «2d») قىلىپ تەڭشىلىدۇ ئەمما سائەت (مەسىلەن «1h») ۋە سېكۇنت (مەسىلەن «30s») نىمۇ قوللايدۇ.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'بۇ تەڭشەكنى كۆڭۈلدىكى قىممەتكە ئەسلىگە قايتۇرىدۇ.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'ئوقۇش پۈتتۈرۈش كارتىسىنىڭ قايتا كۆرۈنۈش مەزگىلى ئەڭ ئاخىرقى قېتىملىق ئۆگىنىش باسقۇچىنىڭ ئۇزۇنلۇقىدىن كەم بولماسلىقى كېرەك.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'ئوقۇش پۈتتۈرۈش مەزگىلى';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'ئاسانلىق مەزگىلى';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'بۇ تەڭشەكنى كۆڭۈلدىكى قىممەتكە ئەسلىگە قايتۇرىدۇ.';

  @override
  String get deckOptionsBurySiblingsTitle => 'يوشۇرۇش';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'ئالاقىدا ر كارتا ئوخشاش بىر خاتىرىنىڭ باشقا كارتىسى (مەسىلەن، ئالدى يۈز ياكى ئارقا يۈز كارتا، ئوخشاش بىر بوش ئورۇننى تولدۇرۇش خاتىرىسىدىكى باشقا بوش ئورۇن تولدۇرۇش كارتىسى).\n\nبۇ تاللانما تاقالغاندىن كېيىن، بىر خاتىرىنىڭ كۆپ كارتىسى ئوخشاش بىر كۈندە كۆرۈنۈشى مۇمكىن. بۇ تاللانما قوزغىتىلغاندىن كېيىن، ئوخشاش بىر كۈندىكى ئالاقىدار كارتىلار ئۆزلۈكىدىن يوشۇرۇلىدۇ. بۇ تاللانما يەنە جاۋاب بەرگەندىن كېيىن ئالاقىدار كارتىنىڭ تۈرىنى يوشۇرۇشقا يول قويىدۇ.\nV3 كۈنتەرتىپلىگۈچ ئىشلەتكەندە، كۈن ئاتلىغان ئۆگىنىش كارتىسى يوشۇرۇلىدۇ. كۈن ئاتلىغان ئۆگىنىش كارتىسى ئۆگىنىش باسقۇچى بىرىنچى كۈنى ياكى بىر قانچە كۈن بولغان كارتىنى كۆرسىتىدۇ.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'بۇ تەڭشەكنى كۆڭۈلدىكى قىممەتكە ئەسلىگە قايتۇرىدۇ.';

  @override
  String get deckOptionsBuryNew => 'يېڭى ئالاقىدار كارتىنى يوشۇر';

  @override
  String get deckOptionsBuryNewDescription =>
      'ئەتىگىچە مۇناسىۋەتلىك يېڭى كارتىنى يوشۇرىدۇ';

  @override
  String get deckOptionsBuryReviews => 'تەكرارلايدىغان ئالاقىدار كارتىنى يوشۇر';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'ئەتىگىچە مۇناسىۋەتلىك تەكرارلاشنى يوشۇرىدۇ';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'كۈن ئاتلاپ ئۆگىنىدىغان ئالاقىدار كارتىنى يوشۇر';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'ئوخشاش بىر خاتىرەدىكى باشقا ئۆگىنىش ۋاقتى 1 كۈندىن يۇقىرى بولغان «تەكرارلايدىغان» كارتا ئەتىسىگىچە كېچىكتۈرۈلەمدۇ يوق.';

  @override
  String get deckOptionsAudioTitle => 'ئۈن';

  @override
  String get deckOptionsAudioRevert =>
      'بۇ تەڭشەكنى كۆڭۈلدىكى قىممەتكە ئەسلىگە قايتۇرىدۇ.';

  @override
  String get deckOptionsDisableAutoplay => 'ئۈننى ئۆزلۈكىدىن قويما';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'قوزغىتىلسا Anki ئۈننى ئۆزلۈكىدىن قويمايدۇ. ئۈن قويۇش توپچىنى چېكىپ/نوقۇپ ياكى قايتا قويۇش مەشغۇلاتى ئارقىلىق ئۈننى قويغىلى بولىدۇ.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'جاۋابنى تەكرارلىغاندا سوئالدىن ئاتلا';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'ئەگەر جاۋابنى كۆرگەندە قايتا قويۇش مەشغۇلاتىن ئېلىپ بېرىلغان بولسا، سوئالنىڭ ئاۋازىنى ئۆز ئىچىگە ئالامدۇ يوق.';

  @override
  String get deckOptionsTimerTitle => 'ۋاقىت خاتىرىلىگۈچ';

  @override
  String get deckOptionsTimerRevert =>
      'بۇ تەڭشەكنى كۆڭۈلدىكى قىممەتكە ئەسلىگە قايتۇرىدۇ.';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'ئەڭ ئۇزۇن جاۋاب ۋاقتى سېكۇنت';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'بىر قېتىم تەكرارلىغاندا خاتىرىلىگىلى بولىدىغان ئەڭ ئۇزۇن سېكۇنت سانى. ئەگەر جاۋاب بېرىش ۋاقتى بۇ ۋاقىتتىن ئېشىپ كەتسە (چۈنكى ئېكراندىن ئايرىلىشتىن ئىلگىرى)، كارتىنىڭ جاۋاب بېرىش ۋاقتى مەزكۇر تەڭشەكتە بەلگىلەنگەن ۋاقىت بويىچە خاتىرىلىنىدۇ.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'ھەر بىر سوئالغا جاۋاب بېرىش ۋاقتى قىسقا بولغاندا، Anki تەكرارلاش كۈنتەرتىپىنى تېخىمۇ ئۈنۈملۈك ئورۇنلاشتۇرالايدۇ.';

  @override
  String get deckOptionsShowAnswerTimer => 'جاۋاب ۋاقىت خاتىرىلىگۈچنى كۆرسەت';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'تەكرارلاش ئېكرانىدا ۋاقىت خاتىرىلىگۈچتىن بىرنى كۆرسىتىپ، ھەر بىر كارتىنى تەكرارلىغاندا سەرپ قىلغان ۋاقىتنى خاتىرىلەيدۇ.';

  @override
  String get deckOptionsStopTimerOnAnswer =>
      'جاۋابنى كۆرسەتكەندە ۋاقىت خاتىرىلىگۈچ توختايدۇ';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'جاۋاب كۆرۈنگەندە ۋاقىت خاتىرىلىگۈچ توختامدۇ يوق. ئىستاتىستىكا سانلىق مەلۇماتىغا تەسىر كۆرسەتمەيدۇ.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'ئاسان كارتىنىڭ قايتا كۆرۈنۈش مەزگىلى ئوقۇش پۈتتۈرۈش كارتىسىنىڭ قايتا كۆرۈنۈش ئارىلىقىدىن كەم بولماسلىقى كېرەك.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'FSRS قوزغىتىلغاندا، 1 كۈندىن ئارتۇق ئۆگىنىش باسقۇچى ئارىلىقىنى تەڭشەش تەۋسىيە قىلىنمايدۇ.';

  @override
  String get deckOptionsLapsesTitle => 'ئۇنتۇلۇشى';

  @override
  String get deckOptionsRelearningSteps => 'قايتا ئۆگىنىش باسقۇچى';

  @override
  String get deckOptionsMinimumLapseInterval => 'ئەڭ قىسقا مەزگىل';

  @override
  String get deckOptionsLeechThreshold => 'ئۇنتۇلغاق كارتا بوسۇغا قىممىتى';

  @override
  String get deckOptionsLeechAction => 'ئۇنتۇلغاق كارتا مەشغۇلاتى';

  @override
  String get deckOptionsLeechSuspendCard => 'كارتىنى كېچىكتۈر';

  @override
  String get deckOptionsLeechTagOnly => 'بەلگىلا قوش';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'بۇ تەڭشەكنى كۆڭۈلدىكى قىممەتكە ئەسلىگە قايتۇرىدۇ.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'FSRS قوزغىتىلغاندا، 1 كۈندىن ئارتۇق ئۆگىنىش باسقۇچى ئارىلىقىنى تەڭشەش تەۋسىيە قىلىنمايدۇ.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'ئەڭ قىسقا ئۇنتۇش مەزگىلى ئاخىرقى قېتىملىق قايتا ئۆگىنىش باسقۇچىدىن كەم بولماسلىقى كېرەك.';

  @override
  String get deckOptionsNewCardOrderTitle => 'قىستۇرۇش تەرتىپى';

  @override
  String get deckOptionsNewCardOrderDue => 'تەرتىپلىك (كونا كارتا ئالدىدا)';

  @override
  String get deckOptionsNewCardOrderRandom => 'خالىغانچە';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'V3 كۈنتەرتىپ ھېسابلاش ئۇسۇلىنى ئىشلەتكەندە، تەرتىپ بويىچە قىستۇرۇشنىڭ ئورنىغا يېڭى كارتا توپلاش تەرتىپى تاللانمىسى تەڭشەلگىنى ياخشى.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'ھەر كۈنى';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'دۈشەنبە';

  @override
  String get deckOptionsEasyDayTuesday => 'سەيشەنبە';

  @override
  String get deckOptionsEasyDayWednesday => 'چارشەنبە';

  @override
  String get deckOptionsEasyDayThursday => 'پەيشەنبە';

  @override
  String get deckOptionsEasyDayFriday => 'جۈمە';

  @override
  String get deckOptionsEasyDaySaturday => 'شەنبە';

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
  String get deckOptionsEasyDaySunday => 'يەكشەنبە';

  @override
  String get deckOptionsEasyDayMinimum => 'ئەڭ ئاز';

  @override
  String get deckOptionsEasyDayReduced => 'ئازايتىلدى';

  @override
  String get deckOptionsEasyDayNormal => 'ئادەتتىكى';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'كەم دېگەندە بىر كۈن «ئادەتتىكى» دەپ تەڭشىلىشى كېرەك.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'مەۋجۇت تەكرارلايدىغانلار FSRS تاللانمىسىدىكى «ئۆزگەرگەندە كارتىنى قايتا كۈنتەرتىپكە تىزىدۇ» قوزغىتىلمىغۇچە قايتا كۈنتەرتىپلەنمەيدۇ.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'ئالدىن سەپلەش';

  @override
  String get deckOptionsFsrsThisDeckTab => 'بۇ دەستە';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'بارلىق ئالدىن تەڭشەكنى ئەلالاشتۇر';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll =>
      'بارلىق ئالدىن تەڭشەكنى ئەلالاشتۇر';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'FSRS پارامېتىرنى ئەلالاشتۇرۇش';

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
      other: '$reviews نىڭ تەكرارالىنىشى $percent%',
      one: '$reviews نىڭ تەكرارالىنىشى $percent%',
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
    return 'ئالدىن تەڭشەكنى ئەلالاشتۇرۇۋاتىدۇ $current/$total…';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews تەكرارلاش',
      one: '$reviews تەكرارلاش',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'FSRS پارامېتىرنى ئەلالاشتۇرۇش';

  @override
  String get deckOptionsFsrsParameters => 'FSRS پارامېتىر';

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
      'تەمىنلەنگەن FSRS پارامېتىرى ئىناۋەتسىز. كۆڭۈلدىكى پارامېتىرنى ئىشلىتىش ئۈچۈن ئۇلار بوش قالدۇرۇلسا بولىدۇ.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck =>
      'ئەلالاشتۇرغاندا ساغلاملىق ئەھۋالىنى تەكشۈرىدۇ';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'قايتا سىنا';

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
      'نۆۋەتتە FSRS نىڭ پارامېتىرلىرى ئەلالاشتۇرۇلغان.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'تەكرارلاش خاتىرىسىنى تاپالمىدى. بارلىق ئەلالاشتۇرۇشقا تېگىشلىك دەستە (تارماق دەستىمۇ ئىچىدە) نىڭ ھەممىسى نۆۋەتتىكى ئالدىن تەڭشەكنى ئىشلىتىۋاتقانلىقىنى تەكشۈرۈپ ئاندىن قايتا سىناڭ.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'FSRS ئەستە ساقلاش ھالىتىڭىزگە ياخشى ماسلاشتى.';

  @override
  String get deckOptionsFsrsBadFit =>
      'FSRS ئەستە ساقلاش قانۇنىيىتىڭىزنى مۆلچەرلىيەلمىدى. تەكلىپ:\n\n- ئەستە ساقلاش تەس كارتىنى ۋاقىتلىق توختىتىڭ ياكى ئەسلىگە قايتۇرۇڭ.\n- جاۋاب توپچىنى ئىشلىتىشتە بىردەكلىكنى ساقلاڭ. «تەس» ئۆتكەنلىكىنى ئەمما مەغلۇپ بولغانلىقىنى بىلدۈرمەيدۇ.\n- ئاۋۋال چۈشىنىپ ئاندىن ئەستە تۇتۇڭ.\n\nئەگەر بۇ تەكلىپكە ئەگەشسىڭىز، بىر قانچە ئايدا ئۈنۈمىنى كۆرىسىز.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'باھالاش';

  @override
  String get deckOptionsFsrsLegacyCancel => 'ۋاز كەچ';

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
      'تەكرارلاش خاتىرىسىنى تاپالمىدى. بارلىق ئەلالاشتۇرۇشقا تېگىشلىك دەستە (تارماق دەستىمۇ ئىچىدە) نىڭ ھەممىسى نۆۋەتتىكى ئالدىن تەڭشەكنى ئىشلىتىۋاتقانلىقىنى تەكشۈرۈپ ئاندىن قايتا سىناڭ.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'تەكرارلاش تارىخ خاتىرىسى بەك ئاز، بۇ مەشغۇلاتنى ئىجرا قىلالمايدۇ.';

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
  String get deckQuestionAction => 'سوئالدىن كېيىن مەشغۇلات';

  @override
  String get deckAnswerAction => 'جاۋابتىن كېيىن مەشغۇلات';

  @override
  String get deckSecondsToShowQuestion =>
      'جاۋابنى ئۆزلۈكىدىن كۆرسىتىشتىن ئىلگىرى كۈتىدىغان سېكۇنت سانى';

  @override
  String get deckSecondsToShowAnswer =>
      'جاۋابنى كۆرسەتكەندىن كېيىن ئاپتوماتىك مەشغۇلات قىلىشتىن ئىلگىرىكى كۈتۈش ۋاقتى';

  @override
  String get deckWaitForAudio => 'ئۈن قويۇلۇشىنى كۈتىدۇ';

  @override
  String get deckAutoAdvanceShowAnswer => 'جاۋابنى كۆرسەت';

  @override
  String get deckAutoAdvanceShowReminder => 'ئەسكەرتىشنى كۆرسەت';

  @override
  String get deckAutoAdvanceBuryCard => 'يوشۇرغان كارتا';

  @override
  String get deckAutoAdvanceAnswerAgain => 'جاۋابى قايتا';

  @override
  String get deckAutoAdvanceAnswerGood => 'جاۋابى ياخشى';

  @override
  String get deckAutoAdvanceAnswerHard => 'جاۋابى تەس';

  @override
  String get deckOptionsDiscardTitle => 'ئۆزگىرىشنى تاشلىۋېتەمدۇ؟';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'تاشلىۋەت';

  @override
  String get customStudy => 'ئىختىيارى ئۆگىنىش';

  @override
  String get exportDeck => 'دەستە چىقار';

  @override
  String get exportDialogTitle => 'دەستە چىقار';

  @override
  String get exportFormat => 'چىقىرىش پىچىمى';

  @override
  String get exportScope => 'دەستە';

  @override
  String get allDecks => 'ھەممە دەستە';

  @override
  String get exportCollection => 'Anki توپلام بوغچە';

  @override
  String get exportApkg => 'Anki دەستە بوغچىسى';

  @override
  String get exportNotes => 'ساپ تېكىست خاتىرە';

  @override
  String get exportCards => 'ساپ تېكىستلىق كارتا';

  @override
  String get export => 'چىقار';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'ئەكىر';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'ھۆججەت ئەكىرىۋاتىدۇ…';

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
  String get exportReadyTitle => 'چىقىرىشقا تەييار';

  @override
  String get exportSave => 'ساقلا';

  @override
  String get exportShare => 'ھەمبەھىر';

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
  String get includeScheduling => 'كۈنتەرتىپتىكى ئۇچۇرلار ئىچىدە';

  @override
  String get includeDeckConfigs => 'دەستە ئالدىن تەڭشەك ئىچىدە';

  @override
  String get includeMedia => 'ۋاسىتە ئىچىدە';

  @override
  String get includeLegacy =>
      'كونىراق Anki نەشرىنى قوللايدۇ (ئاستا/ھۆججەت چوڭ)';

  @override
  String get includeHtml => 'HTML ۋە نەقىل ۋاسىتىلەرنى ئۆز ئىچىگە ئالىدۇ';

  @override
  String get includeTags => 'بەلگە ئىچىدە';

  @override
  String get includeDeckName => 'دەستە ئاتى ئىچىدە';

  @override
  String get includeNotetypeName => 'خاتىرە تۈرى ئاتى ئىچىدە';

  @override
  String get includeGuid => 'بىردىنبىر كىملىك ئىچىدە';

  @override
  String get unbury => 'يوشۇرما/كېچىكتۈرمە';

  @override
  String get createShortcut => 'تېزلەتمە قۇر';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'باش ئېكرانىڭىز AnkiDroid نىڭ تېزلەتمە قوشۇشىغا يول قويمايدۇ';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'تېزلەتمە قوشۇش خاتالىقى: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'چۈشەندۈرۈش تەھرىر';

  @override
  String get deckDescriptionLabel => 'چۈشەندۈرۈش';

  @override
  String get deckDescriptionMarkdown => 'Markdown سۈپىتىدە پىچىملاندۇرىدۇ';

  @override
  String get deckDescriptionSaved => 'چۈشەندۈرۈش يېڭىلاندى';

  @override
  String get deckDescriptionDiscardTitle => 'ئۆزگىرىشنى تاشلىۋېتەمدۇ؟';

  @override
  String get deckDescriptionDiscardMessage => 'ئۆزگىرىشنى تاشلىۋېتەمدۇ؟';

  @override
  String get deckDescriptionDiscard => 'تاشلىۋەت';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'دەستە ئۆچۈر';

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
  String get browserSearchHint => 'ئىزدە';

  @override
  String get browserManageColumns => 'رەت باشقۇرۇش';

  @override
  String get browserColumnOptions => 'رەت باشقۇرۇش';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'رەت سىرتىدا';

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
  String get browserHistoryAllCards => 'ھەممە كارتا';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'تېخىمۇ كۆپ كۆرسەت';

  @override
  String get browserHistoryShowLess => 'ئازراق كۆرسەت';

  @override
  String get browserHistoryClear => 'تارىخ خاتىرىسىنى تازىلا';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'پۈتكۈل توپلام';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'دەستە';

  @override
  String get browserFilterNoteTypes => 'خاتىرە تۈرى';

  @override
  String get browserFilterTags => 'بەلگە';

  @override
  String get browserFilterFlags => 'بايراق';

  @override
  String get browserFilterCardStates => 'كارتا ھالىتى';

  @override
  String get browserFilterFlagNone => 'بايراق يوق';

  @override
  String get browserFilterFlagRed => 'قىزىل';

  @override
  String get browserFilterFlagOrange => 'قىزغۇچ سېرىق';

  @override
  String get browserFilterFlagGreen => 'يېشىل';

  @override
  String get browserFilterFlagBlue => 'كۆك';

  @override
  String get browserFilterFlagPink => 'ھالرەڭ';

  @override
  String get browserFilterFlagTurquoise => 'توق يېشىل';

  @override
  String get browserFilterFlagPurple => 'بىنەپشە';

  @override
  String get browserFilterCardStateNew => 'يېڭى';

  @override
  String get browserFilterCardStateLearning => 'ئۆگىنىۋاتىدۇ';

  @override
  String get browserFilterCardStateReview => 'تەكرار';

  @override
  String get browserFilterCardStateBuried => 'يوشۇرۇلدى';

  @override
  String get browserFilterCardStateSuspended => 'كېچىكتۈرۈلدى';

  @override
  String get browserSaveSearch => 'ئىزدەشنى ساقلا';

  @override
  String get browserSavedSearches => 'ئىزدىگەنلىرىم';

  @override
  String get browserSavedSearchName => 'نۆۋەتتىكى ئىزدەشنىڭ ئاتى';

  @override
  String get browserSavedSearchDuplicate => 'ئات مەۋجۇت';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'سوئال';

  @override
  String get browserColumnAnswer => 'جاۋاب';

  @override
  String get browserColumnSortField => 'بۆلەك تەرتىپلە';

  @override
  String get browserColumnDeck => 'دەستە';

  @override
  String get browserColumnTags => 'بەلگە';

  @override
  String get browserColumnCards => 'كارتا';

  @override
  String get browserColumnCardType => 'كارتا تۈرى';

  @override
  String get browserColumnNoteType => 'خاتىرە تۈرى';

  @override
  String get browserColumnDue => 'مۆھلەت';

  @override
  String get browserColumnEase => 'ئاسانلىقى';

  @override
  String get browserColumnAverageEase => 'ئوتتۇرىچە ئاسانلىقى';

  @override
  String get browserColumnCardModified => 'كارتا ئۆزگەرگەن ۋاقىت';

  @override
  String get browserColumnCreated => 'قۇرغان ۋاقىت';

  @override
  String get browserColumnNoteModified => 'خاتىرە ئۆزگەرگەن ۋاقىت';

  @override
  String get browserColumnInterval => 'مەزگىل';

  @override
  String get browserColumnAverageInterval => 'ئوتتۇرىچە مەزگىلى';

  @override
  String get browserColumnLapses => 'ئۇنتۇلۇشى';

  @override
  String get browserColumnReviews => 'تەكرارلاش';

  @override
  String get browserColumnFsrsDifficulty => 'قىيىنلىقى';

  @override
  String get browserColumnFsrsRetrievability => 'ئەستە تۇرۇشچانلىقى';

  @override
  String get browserColumnFsrsStability => 'ئەستە ساقلىنىشچانلىقى';

  @override
  String get browserColumnOriginalPosition => 'ئورنى';

  @override
  String get browserDueFiltered => '(سۈزۈلگەن)';

  @override
  String get browserNew => 'يېڭى';

  @override
  String browserDueNew(int count) {
    return 'يېڭى #$count';
  }

  @override
  String get browserLearning => '(ئۆگىنىۋاتىدۇ)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount سېكۇنت';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count سېكۇنت',
      one: '$count سېكۇنت',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount مىنۇت';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count مىنۇت',
      one: '$count مىنۇت',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount سائەت';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count سائەت',
      one: '$count سائەت',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount كۈن';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count كۈن',
      one: '$count كۈن',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount ئاي';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ئاي',
      one: '$count ئاي',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount يىل';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count يىل',
      one: '$count يىل',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'كارتا/خاتىرە ئالماشتۇر';

  @override
  String get browserModeCards => 'كارتا';

  @override
  String get browserModeNotes => 'خاتىرە';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'ئۆگىنىش';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'سوئال كۆرسىتىش ۋاقتى توشتى';

  @override
  String get reviewerAnswerReminder => 'جاۋاب كۆرسىتىش ۋاقتى توشتى';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'جاۋابنى كۆرسەت';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'خاتىرىلە';

  @override
  String get reviewerStopVoiceRecording => 'توختا';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'قوي';

  @override
  String get reviewerStopVoicePlayback => 'Stop voice playback';

  @override
  String get reviewerVoiceSaved => 'Voice recording saved for this card.';

  @override
  String get reviewerVoiceSaveFailed => 'Voice recording could not be saved.';

  @override
  String get reviewerVoicePermissionDenied =>
      'مىكروفون ئىجازىتى رەت قىلىندى. ئەپ تەڭشىكىدە ئىجازەت بېرىڭ.';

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
  String get reviewerAgain => 'تەكرار';

  @override
  String get reviewerHard => 'تەس';

  @override
  String get reviewerGood => 'ياخشى';

  @override
  String get reviewerEasy => 'ئاسان';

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
  String get reviewerTimeboxTitle => 'مۆھلەتكە يەتتى';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '‏‎$reps كارتا $duration تا ئۆگىنىلدى',
      one: '‏‎$reps كارتا $duration تا ئۆگىنىلدى',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes مىنۇت',
      one: '$minutes مىنۇت',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'داۋاملاشتۇر';

  @override
  String get reviewerTimeboxFinish => 'تامام';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'قايتا سىنا';

  @override
  String get browserPreviewMark => 'بەلگە ئالماشتۇر';

  @override
  String get browserPreviewFlag => 'بايراق';

  @override
  String get browserPreviewEdit => 'خاتىرە تەھرىر';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'بايراق يوق';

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
  String get browserPreviewPrevious => 'قايت';

  @override
  String get browserPreviewNext => 'كېيىنكى';

  @override
  String get browserPreviewShowAnswer => 'جاۋابنى كۆرسەت';

  @override
  String get browserPreviewBackSideOnly => 'ئارقا تەرىپىنىلا ئالماشتۇر';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current/$total';
  }

  @override
  String get browserPreview => 'ئالدىن كۆزەت';

  @override
  String get browserEdit => 'تەھرىر';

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
    return '$action يېنىۋال';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'يېنىۋال $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'قايتىلا $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action يېنىۋال';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'قايتىلا $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'يېنىۋال';

  @override
  String get browserRedoBulkAction => 'قايتىلا';

  @override
  String get browserSuspend => 'كېچىكتۈر';

  @override
  String get browserBury => 'يوشۇر';

  @override
  String get browserDelete => 'ئۆچۈر';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'كۆرسىتىش تەرتىپى تاللىنىدۇ';

  @override
  String get browserSortNoOrdering => 'تەرتىپى يوق';

  @override
  String get browserSortActiveSection => 'ئاكتىپ';

  @override
  String get browserSortOtherSection => 'ئىشلىتىلىشچان';

  @override
  String get browserSortUnavailableSection => 'ئىشلەتكىلى بولمايدۇ';

  @override
  String get browserSortUseField =>
      'كارتا مەزمۇنىنى تەرتىپلىگىلى بولمايدۇ. تەرتىپلەش بۆلىكىنى ئىشلىتىش كېرەك';

  @override
  String get browserSortCardsOnly => 'كارتا ھالىتىدىلا ئىشلەتكىلى بولىدۇ';

  @override
  String get browserSortTextAscending => 'A to Z';

  @override
  String get browserSortTextDescending => 'Z to A';

  @override
  String get browserSortNumericAscending => 'تۆۋەندىن يۇقىرىغا';

  @override
  String get browserSortNumericDescending => 'يۇقىرىدىن تۆۋەنگە';

  @override
  String get browserSortDateAscending => 'كونىسى ئالدىدا';

  @override
  String get browserSortDateDescending => 'يېڭىسى ئالدىدا';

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
  String get noteEditorTitle => 'خاتىرە تەھرىر';

  @override
  String get noteEditorAddTitle => 'خاتىرە قوش';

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
  String get noteEditorSaving => 'خاتىرە ساقلاش';

  @override
  String get noteEditorSaved => 'خاتىرە ساقلاندى';

  @override
  String get noteEditorManageTypes => 'خاتىرە تۈرىنى باشقۇرۇش';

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
  String get noteEditorTags => 'بەلگە';

  @override
  String get noteEditorEditTags => 'بەلگە تەھرىر';

  @override
  String get noteEditorAddTag => 'بەلگە قوش';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'بەلگە مەۋجۇت';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'بەلگە سۈزگۈچ';

  @override
  String get noteEditorDeck => 'دەستە';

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
  String get noteEditorNoteType => 'خاتىرە تۈرى';

  @override
  String get noteEditorChooseDeck => 'دەستە تاللا';

  @override
  String get noteEditorFilterDecks => 'دەستە ئىزدە';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'تۇنجى بۆلەك بوش.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'خاتىرە قوشالمايدۇ. چۈنكى ھېچقانداق سۈرەت دالدىلاشنى قوشمىدىڭىز ياكى تۇنجى بۆلەك بوش.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'بوش ئورۇننى تولدۇرۇش پەقەت بوش ئورۇننى تولدۇرۇش خاتىرە تۈرىدىلا ئىشلەيدۇ';

  @override
  String get noteEditorFieldNotCloze =>
      'پەقەت «cloze:» سۈزگۈچى بار بۆلەكتە  بوشلۇق تەڭشىگىلى بولىدۇ. ئادەتتە تۇنجى سۆز بۆلىكى.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'تامام';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'دەستە ئۆچۈرۈۋاتىدۇ…';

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
  String get undoDeckDeletion => 'يېنىۋال';

  @override
  String get redoDeckDeletion => 'قايتىلا';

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
  String get undoDeckUnbury => 'يېنىۋال';

  @override
  String get redoDeckUnbury => 'قايتىلا';

  @override
  String get customStudyCardStateOrTag =>
      'كارتا ھالىتى ياكى بەلگە بويىچە ئۆگىنىش';

  @override
  String get customStudyNewCardsOnly => 'پەقەت يېڭى كارتىلا';

  @override
  String get customStudyDueCardsOnly => 'پەقەت مۆھلىتى توشقان كارتىلا';

  @override
  String get customStudyReviewCardsRandom =>
      'بارلىق تەكرارلايدىغان كارتا ئىختىيارى تەرتىپتە';

  @override
  String get customStudyAllCardsRandom =>
      'بارلىق كارتا ئىختىيارىي تەرتىپتە (قايتا كۈنتەرتىپلەنمەيدۇ)';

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
  String get reviewAhead => 'ئالدىن تەكرارلا';

  @override
  String get reviewAheadDays => 'ئالدىن تەكرارلاش ۋاقتى';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'ئۇنتۇغان كارتىنى تەكرارلا';

  @override
  String get forgottenCardsDays => 'يېقىندا ئۇنتۇغان كارتىنى تەكرارلا';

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
  String get previewNewCards => 'يېڭى كارتىنى ئالدىن كۆزەت';

  @override
  String get previewNewCardsDays => 'يېقىندا قوشقان يېڭى كارتىنى ئالدىن كۆزەت';

  @override
  String get increaseTodaysNewLimit => 'بۈگۈننىڭ يېڭى كارتا چېكىنى ئاشۇر';

  @override
  String get increaseTodaysReviewLimit =>
      'بۈگۈننىڭ تەكرارلايدىغان كارتا چېكىنى ئاشۇر';

  @override
  String availableNewCards(String countString) {
    return 'ئىشلىتىشچان يېڭى كارتا سانى: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'ئىشلىتىلىشچان تەكرارلايدىغان كارتا سانى:$countString';
  }

  @override
  String inSubdecks(int count) {
    return '(تارماق دەستىدە $count)';
  }

  @override
  String get ok => 'جەزملە';

  @override
  String get deckPickerOk => 'جەزملە';

  @override
  String get customStudyNoCards => 'شەرتىڭىزگە ھېچقانداق كارتا ماس كەلمىدى.';

  @override
  String get day => 'كۈن';

  @override
  String get days => 'كۈن';

  @override
  String get fsrsSimulatorTitle => 'FSRS تەقلىدلىگۈچ (تەجرىبە)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen =>
      'FSRS ئۈمىد قىلغان ئەستە ساقلاش نىسبىتىنى تەقلىدلىگۈچ (تەجرىبە)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'تەقلىد كۈن';

  @override
  String get fsrsSimulatorExtraCards =>
      'تەقلىدلەيدىغان قوشۇمچە يېڭى كارتا سانى';

  @override
  String get fsrsSimulatorDesiredRetention => 'ئارزۇدىكى ئەستە ساقلاش نىسبىتى';

  @override
  String get fsrsSimulatorAdvanced => 'ئالىي تەڭشەك';

  @override
  String get fsrsSimulatorMaxInterval => 'ئەڭ ئۇزۇن مەزگىل';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'يېڭى كارتا تەكرارلاش چېكىنىڭ تەسىرىگە ئۇچرىمايدۇ';

  @override
  String get fsrsSimulatorSuspendLeeches =>
      'ئۈنۈمسىز كارتىنى ۋاقىتلىق توختىتىدۇ';

  @override
  String get fsrsSimulatorLeechThreshold => 'ئۇنتۇلغاق كارتا بوسۇغا قىممىتى';

  @override
  String get fsrsSimulatorSmooth => 'سىلىق گىرافىك';

  @override
  String get fsrsSimulatorEasyDays => 'ھەر كۈنى';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'تەقلىد';

  @override
  String get fsrsSimulatorClearLast => 'ئاخىرقى تەقلىدلەشنى تازىلا';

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
  String get fsrsSimulatorTime => 'تەكرارلىغان ۋاقىت/كۈن';

  @override
  String get fsrsSimulatorMemorized => 'ئەستە تۇتقان';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'ھەقىقىي ساقلىنىش';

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
  String get fsrsSimulatorReviewOrder => 'تەكرارلايدىغان كارتا تەرتىپى';

  @override
  String get fsrsSimulatorOptimalRetention =>
      'كومپيۇتېر تەۋسىيە قىلغان ئەڭ تۆۋەن ئەستە ساقلاش نىسبىتى';

  @override
  String get fsrsSimulatorComputeOptimalRetention =>
      'كومپيۇتېر تەۋسىيە قىلغان ئەڭ تۆۋەن ئەستە ساقلاش نىسبىتى';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'تەكرارلىنىشى: $count…';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'تەۋسىيە قىلىنغان ئەڭ تۆۋەن ئەستە ساقلاش نىسبىتى: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'ئارزۇيىڭىزدىكى ئەستە ساقلاش نىسبىتى ئەڭ ياخشى ئەستە ساقلاش نىسبىتىدىن تۆۋەن، كۆپەيتىش تەۋسىيە قىلىنىدۇ.';

  @override
  String get fsrsSimulatorRetentionFailed =>
      'تەۋسىيە قىلىنغان ئەڭ ئاز ئەستە ساقلاش نىسبىتىنى ھېسابلىيالمايدۇ';

  @override
  String get fsrsReviewOrderDay => 'ئاۋۋال مۆھلىتى توشقاننى ئاندىن خالىغانچە';

  @override
  String get fsrsReviewOrderDayThenDeck =>
      'ئاۋۋال مۆھلىتى توشقاننى ئاندىن دەستە';

  @override
  String get fsrsReviewOrderDeckThenDay =>
      'ئاۋۋال دەستە ئاندىن مۆھلىتى توشقاننى';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'مەزگىل ئۆسكۈچى';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'مەزگىل كېمەيگۈچى';

  @override
  String get fsrsReviewOrderEaseAscending => 'ئاسانلىق ئۆسكۈچى';

  @override
  String get fsrsReviewOrderEaseDescending => 'ئاسانلىق كېمەيگۈچى';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'ئۆسكۈچى ئەستە تۇتۇشچانلىق';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'كېڭەيگۈچى ئەستە تۇتۇشچانلىق';

  @override
  String get fsrsReviewOrderRandom => 'خالىغانچە';

  @override
  String get deckOptionsDisplayOrderTitle => 'كۆرسىتىش تەرتىپى';

  @override
  String get deckOptionsNewGatherPriority => 'يېڭى كارتىنى تارتىش تەرتىپى';

  @override
  String get deckOptionsGatherDeck => 'دەستە';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'دەستە ئاندىن خالىغان خاتىرە';

  @override
  String get deckOptionsGatherLowestPosition => 'ئۆسكۈچى تەرتىپ';

  @override
  String get deckOptionsGatherHighestPosition => 'كېمەيگۈچى تەرتىپ';

  @override
  String get deckOptionsGatherRandomNotes => 'خالىغان خاتىرە';

  @override
  String get deckOptionsGatherRandomCards => 'خالىغان كارتا';

  @override
  String get deckOptionsNewCardSortOrder => 'يېڭى كارتا تەرتىپلەش تەرتىپى';

  @override
  String get deckOptionsSortTemplateThenGather => 'كارتا تۈرى';

  @override
  String get deckOptionsSortGather => 'توپلاش تەرتىپى';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'كارتا تۈرى، ئاندىن خالىغانچە';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'خالىغانچە خاتىرە، ئاندىن كارتا تۈرى';

  @override
  String get deckOptionsSortRandom => 'خالىغانچە';

  @override
  String get deckOptionsNewReviewMix => 'يېڭى/تەكرارلاش تەرتىپى';

  @override
  String get deckOptionsInterdayLearningMix =>
      'كۈن ئاتلاپ ئۆگىنىش/تەكرارلايدىغان كارتا تەرتىپى';

  @override
  String get deckOptionsMixWithReviews =>
      'يېڭىسى بىلەن تەكرارلايدىغىنى ئارىلاش';

  @override
  String get deckOptionsMixAfterReviews =>
      'ئاۋۋال تەكرارلاپ ئاندىن يېڭىنى ئۆگىنىدۇ';

  @override
  String get deckOptionsMixBeforeReviews =>
      'ئاۋۋال يېڭىنى ئۆگىنىپ ئاندىن تەكرارلايدۇ';

  @override
  String get deckOptionsReviewOrder => 'تەكرارلايدىغان كارتا تەرتىپى';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'ئاۋۋال مۆھلىتى توشقاننى ئاندىن خالىغانچە';

  @override
  String get deckOptionsReviewDueDateThenDeck =>
      'ئاۋۋال مۆھلىتى توشقاننى ئاندىن دەستە';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'ئاۋۋال دەستە ئاندىن مۆھلىتى توشقاننى';

  @override
  String get deckOptionsReviewIntervalsAscending => 'مەزگىل ئۆسكۈچى';

  @override
  String get deckOptionsReviewIntervalsDescending => 'مەزگىل كېمەيگۈچى';

  @override
  String get deckOptionsReviewEaseAscending => 'ئاسانلىق ئۆسكۈچى';

  @override
  String get deckOptionsReviewEaseDescending => 'ئاسانلىق كېمەيگۈچى';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'قىيىنلىق ئۆسكۈچى';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => 'قىيىنلىق كېمەيگۈچى';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'ئۆسكۈچى ئەستە تۇتۇشچانلىق';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'كېڭەيگۈچى ئەستە تۇتۇشچانلىق';

  @override
  String get deckOptionsReviewRelativeOverdueness =>
      'نىسپىي ۋاقىت ھالقىشچانلىقى بويىچە';

  @override
  String get deckOptionsReviewRandom => 'خالىغانچە';

  @override
  String get deckOptionsReviewAdded => 'قوشۇلغان تەرتىپتە';

  @override
  String get deckOptionsReviewReverseAdded => 'ئاخىرىدا قوشۇلغىنى ئالدىدا';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'ئالىي';

  @override
  String get deckOptionsAdvancedRevert =>
      'بۇ تەڭشەكنى كۆڭۈلدىكى قىممەتكە ئەسلىگە قايتۇرىدۇ.';

  @override
  String get deckOptionsCustomScheduling => 'ئىختىيارى كۈنتەرتىپ';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'پۈتكۈل توپلامغا تەسىر كۆرسىتىدۇ، ئىشلىتىشتە ئېھتىيات قىلىڭ!';

  @override
  String get deckOptionsMaximumInterval => 'ئەڭ ئۇزۇن مەزگىل';

  @override
  String get deckOptionsHistoricalRetention => 'تارىختىكى ئەستە ساقلاش نىسبىتى';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'بەزى تەكرارلاش خاتىرىڭىز يوقالغاندا، FSRS بوشلۇقنى تولدۇرىدۇ. كۆڭۈلدىكى ئەھۋالدا ئىلگىرىكى كونا تەكرارىڭىزدا، %90 مەزمۇننى ئەستە تۇتتىڭىز. ئەگەر سىزنىڭ ئەستە تۇتۇش نىسبىتىڭىز %90 يۇقىرى ياكى تۆۋەن بولسا، تەڭشەكنى ئۆزگەرتىش ئارقىلىق كەم قالغان تەكرارلاش خاتىرىسىنى FSRS بىلەن مۆلچەرلىگىلى بولىدۇ.\n\nتەكرارلاش خاتىرىڭىز ئىككى سەۋەبتىن تولۇق بولماسلىقى مۇمكىن:\n1-«ئىلگىرىكى تەكرارلاش خاتىرىسىگە پەرۋا قىلما» تاللانمىسىنى ئىشلەتكەن.\n2-ئىلگىرى دىسكا بوشلۇقى تازىلىغاندا تەكرارلاش خاتىرىسىنى ئۆچۈرۈۋەتكەن ياكى ئوخشاش بولمىغان ۋاقىت ئارىلىقىدا تەكرار يۆتكەش SRS پىروگراممىسىدىن ماتېرىيال ئەكىرگەن.\n\nكېيىنكى ئىنتايىن ئاز ئۇچرايدۇ، شۇڭلاشقا ئالدىنقى تاللانمىنى ئىشلەتمىگەن بولسىڭىزلا، مەزكۇر تاللانمىنى تەڭشىشىڭىز ھاجەتسىز.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'تەكرارلايدىغان كارتىنىڭ ئەڭ ئۇزۇن كۈتۈش ۋاقتى كۈن. تەكرارلايدىغان كارتىنىڭ ئارىلىقى مۇشۇ كۈنگە يەتكەندە، «تەس»، «ياخشى» ۋە «ئاسان» نىڭ ئارىلىقى ئوخشاش بولىدۇ. بۇ ئارىلىق قانچە قىسقا بولسا ئىش مىقدارى شۇنچە كۆپ بولىدۇ.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'ئەڭ ئۇزۇن مەزگىلنى 6 ئايدىن قىسقا قىلىپ تەڭشەش تەۋسىيە قىلىنىدۇ.';

  @override
  String get deckOptionsStartingEase => 'باشلاش ئاسانلىقى';

  @override
  String get deckOptionsStartingEaseDescription =>
      'يېڭى كارتىنىڭ دەسلەپكى ئاسانلىق كۆپەيگۈچىسى. كۆڭۈلدىكى تەڭشەكتە، يېڭى ئۆگەنگەن كارتىغا «ياخشى» تاللانغاندىن كېيىن، كېيىنكى قېتىم تەكرارلاش ئارىلىقى ئالدىنقى قېتىمنىڭ 2.5x ھەسسىسى بولىدۇ.';

  @override
  String get deckOptionsEasyBonus => 'ئاسانلىق ھەسسىلىكى';

  @override
  String get deckOptionsEasyBonusDescription =>
      'قوشۇمچە كۆپەيگۈچى، كارتىنى تەكرارلىغاندا «ئاسان» تاللانغاندىن كېيىنكى ئارىلىقنى تەڭشەشكە قوللىنىلىدۇ.';

  @override
  String get deckOptionsIntervalModifier => 'مەزگىل ئۆزگەرتكۈچ';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'بۇ كۆپەيگۈچى تەكرارلايدىغان ھەممە كارتىغا قوللىنىلىدۇ، ئازراقلا تەڭشەلسە Anki كۈنتەرتىپى تېخىمۇ مۇتەئەسسىپ ياكى ئاشقۇن بولىدۇ. بۇ تاللانمىنى ئۆزگەرتىشتىن ئىلگىرى قوللانمىنى كۆرۈڭ.';

  @override
  String get deckOptionsHardInterval => 'قىيىن مەزگىلى';

  @override
  String get deckOptionsHardIntervalDescription =>
      '«تەس» تاللانغاندىن كېيىن تەكرارلاشنىڭ مەزگىلى.';

  @override
  String get deckOptionsNewInterval => 'يېڭى مەزگىل';

  @override
  String get deckOptionsNewIntervalDescription =>
      '«قايتا» تاللانغاندىن كېيىن تەكرارلاشنىڭ مەزگىلى.';

  @override
  String get noteEditorSave => 'ساقلا';

  @override
  String get noteEditorCancel => 'ۋاز كەچ';

  @override
  String get noteEditorAdd => 'قوش';

  @override
  String get noteEditorDone => 'جەزملە';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'كارتا';

  @override
  String get cardInfoCardId => 'كارتا كىملىكى';

  @override
  String get cardInfoNoteId => 'خاتىرە كىملىكى';

  @override
  String get cardInfoDeck => 'دەستە';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'مەزگىل';

  @override
  String get cardInfoReviews => 'تەكرارلاش';

  @override
  String get cardInfoLapses => 'ئۇنتۇلۇشى';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'بەلگە';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'قوشۇلدى';

  @override
  String get cardInfoFirstReview => 'تۇنجى تەكرار';

  @override
  String get cardInfoLatestReview => 'ئاخىرقى تەكرار';

  @override
  String get cardInfoDueDate => 'مۆھلەت';

  @override
  String get cardInfoStatsInterval => 'مەزگىل';

  @override
  String get cardInfoEase => 'ئاسانلىقى';

  @override
  String get cardInfoStatsReviews => 'تەكرارلىقى';

  @override
  String get cardInfoStatsLapses => 'ئۇنتۇلۇشى';

  @override
  String get cardInfoAverageTime => 'جاۋابقا كەتكەن ئوتتۇرىچە ۋاقىت';

  @override
  String get cardInfoTotalTime => 'جەمئى ۋاقىت';

  @override
  String get cardInfoStatsType => 'كارتا تۈرى';

  @override
  String get cardInfoNotetype => 'خاتىرە تۈرى';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'باھالاش';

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
  String get mediaCheck => 'ۋاسىتە تەكشۈر';

  @override
  String get mediaCheckLoading => 'ۋاسىتە تەكشۈرۈۋاتىدۇ…';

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
  String get mediaCheckDeleteUnused => 'ئىشلىتىلمىگەننى ئۆچۈر';

  @override
  String get mediaCheckConfirmTrash => 'ئىشلىتىلمىگەن ۋاسىتەنى ئۆچۈرەمدۇ؟';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'ئۆچۈرۈلگەننى ئەسلىگە قايتۇر';

  @override
  String get mediaCheckEmptyTrash => 'ئەخلەتخانىنى بوشات';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'يوقالغانغا بەلگە سال';

  @override
  String get mediaCheckMissingTag => 'يوقالغان ۋاسىتە';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'ۋاسىتە تەكشۈر';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'بۈگۈن';

  @override
  String get statisticsYesterday => 'تۈنۈگۈن';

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
  String get statisticsEaseGraph => 'جاۋاب توپچە';

  @override
  String get statisticsDifficultyGraph => 'قىيىنلىقى';

  @override
  String get statisticsRetrievabilityGraph => 'ئەستە تۇرۇشچانلىقى';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'ئەستە ساقلىنىشچانلىقى';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'دائىرە';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'كۈندىلىك يۈكلەش';

  @override
  String get statisticsGraphBacklog => 'يىغىلىپ قالغان كارتا';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'تۈنۈگۈن';

  @override
  String get statisticsPeriodWeek => 'ئۆتكەن ھەپتە';

  @override
  String get statisticsPeriodMonth => 'ئۆتكەن ئاي';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'ئۆتكەن يىل';

  @override
  String get statisticsPeriodAllTime => 'ھەممە ۋاقىت';

  @override
  String get statisticsTypeLearning => 'ئۆگىنىۋاتىدۇ';

  @override
  String get statisticsTypeRelearning => 'قايتا ئۆگىنىۋاتىدۇ';

  @override
  String get statisticsTypeYoung => 'خام';

  @override
  String get statisticsTypeMature => 'پىششىق';

  @override
  String get statisticsTypeFiltered => 'سۈزۈلگەن';

  @override
  String get statisticsHoursTotal => 'جەمئى';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'ئۆتكىنى';

  @override
  String get statisticsRetentionFailed => 'مەغلۇب بولغىنى';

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
  String get statisticsSavePdf => 'PDF ساقلا';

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
  String get statisticsPrintAverage => 'ئوتتۇرىچە';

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
  String get statisticsPrintYes => 'ھەئە';

  @override
  String get statisticsPrintNo => 'ياق';

  @override
  String get emptyCardsTitle => 'بوش كارتا';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'بوش كارتا يوق.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'بوش كارتىنى ئۆچۈر';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'ئۆچۈرۈۋاتىدۇ…';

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
