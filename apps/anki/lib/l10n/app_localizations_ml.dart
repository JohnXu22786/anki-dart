// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malayalam (`ml`).
class AppLocalizationsMl extends AppLocalizations {
  AppLocalizationsMl([String locale = 'ml']) : super(locale);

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
  String get collectionOpenFailed => 'ശേഖരം തുറന്നിട്ടില്ല';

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
  String get collectionDefaultDeck => 'സ്ഥിരസ്ഥിതി';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'അടിസ്ഥാനം (വിപരീത കാർഡും)';

  @override
  String get collectionBasicOptionalReversed =>
      'അടിസ്ഥാനം (ഓപ്‌ഷണൽ വിപരീത കാർഡ്)';

  @override
  String get collectionCloze => 'ക്ലോസ്';

  @override
  String get collectionFront => 'മുൻവശം';

  @override
  String get collectionBack => 'തിരികെ';

  @override
  String get collectionAddReverse => 'വിപരീതം ചേർക്കുക';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'പിൻവശം അധികം';

  @override
  String get collectionComments => 'Comments';

  @override
  String get collectionCardOne => 'കാർഡ് 1';

  @override
  String get collectionCardTwo => 'കാർഡ് 2';

  @override
  String get collectionImageOcclusion => 'Image Occlusion';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'Image';

  @override
  String get collectionHeader => 'ശീർഷകം';

  @override
  String get collectionToggleMasks => 'Toggle Masks';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'മുൻഗണനകൾ';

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
  String get preferencesGeneral => 'ജനറൽ';

  @override
  String get preferencesTheme => 'തീം';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'വെളിച്ചം';

  @override
  String get preferencesThemeDark => 'ഇരുട്ട്';

  @override
  String get preferencesLanguage => 'ഭാഷ';

  @override
  String get preferencesLanguageSystem => 'സിസ്റ്റത്തിലെ ഭാഷ';

  @override
  String get preferencesAccessibility => 'പ്രവേശനക്ഷമത';

  @override
  String get preferencesBrowser => 'കാർഡ് ബ്രൗസർ';

  @override
  String get preferencesBrowserFontSize =>
      'കാർഡ് ബ്ര browser സർ ഫോണ്ട് സ്കെയിലിംഗ്';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'കാർഡ് ബ്രൗസറിൽ ഫയൽനാമങ്ങൾ പ്രദർശിപ്പിക്കുക';

  @override
  String get preferencesControls => 'നിയന്ത്രണങ്ങൾ';

  @override
  String get preferencesGestures => 'ആംഗ്യങ്ങൾ പ്രവർത്തനക്ഷമമാക്കുക';

  @override
  String get preferencesGesturesSummary =>
      'കാർഡുകൾക്ക് ഉത്തരം നൽകൽ, എഡിറ്റുചെയ്യൽ എന്നിവ പോലുള്ള പ്രവർത്തനങ്ങൾക്ക് ആംഗ്യങ്ങൾ നൽകുക.';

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
  String get preferencesHideHardAndEasy =>
      '\'ഹാർഡ്\', \'എസി\' ബട്ടണുകൾ മറയ്ക്കുക';

  @override
  String get preferencesCenterVertically => 'സെന്റർ വിന്യാസം';

  @override
  String get preferencesAnswerButtonPosition => 'ഉത്തരം ബട്ടണുകളുടെ സ്ഥാനം';

  @override
  String get preferencesPositionTop => 'മുകളിൽ';

  @override
  String get preferencesPositionBottom => 'ചുവടെ';

  @override
  String get preferencesPositionHidden => 'ഒന്നുമില്ല';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9-പോയിൻ്റ് ടച്ച്';

  @override
  String get preferencesCornerGesturesSummary =>
      'സ്‌ക്രീൻ കോണുകളിൽ ടച്ച് സവിശേഷതകൾ അനുവദിക്കുക';

  @override
  String get preferencesSwipeSensitivity => 'സ്വൈപ്പ് സംവേദനക്ഷമത';

  @override
  String get preferencesDoubleTapTimeout => 'ഇരട്ട ടാപ്പ് സമയ ഇടവേള';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'പ്രൊഫൈലുകൾ';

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
  String get add => 'ചേര്‍ക്കുക';

  @override
  String get deckPickerAdd => 'ചേർക്കുക';

  @override
  String get save => 'രക്ഷിക്കും';

  @override
  String get cardTemplateEditorTitle => 'കാർഡ് തരങ്ങൾ';

  @override
  String get cardTemplate => 'ടെംപ്ലേറ്റ്';

  @override
  String get cardTemplateFrontTab => 'ചോദ്യം';

  @override
  String get cardTemplateBackTab => 'ഉത്തരം';

  @override
  String get cardTemplateStylingTab => 'ശൈലിയാക്കൽ';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'ഫീൽഡ് തിരുകുക';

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
  String get cardTemplateQuestion => 'ഫ്രണ്ട് ടെംപ്ലേറ്റ്';

  @override
  String get cardTemplateAnswer => 'പുറം ടെംപ്ലേറ്റ്';

  @override
  String get cardTemplateCss => 'ശൈലിയാക്കൽ';

  @override
  String get cardTemplateSaved => 'മാറ്റങ്ങൾ സംരക്ഷിച്ചു.';

  @override
  String get cardTemplateDiscardTitle => 'മാറ്റങ്ങൾ ഉപേക്ഷിക്കണോ?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'കളയുക';

  @override
  String get editCardTemplates => 'കാർഡുകൾ എഡിറ്റ് ചെയ്യുക';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'റദ്ദാക്കുക';

  @override
  String get deckPickerCancel => 'റദ്ദാക്കുക';

  @override
  String get rename => 'പേരുമാറ്റുക';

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
  String get close => 'അടയ്‌ക്കുക';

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
  String get deckPickerTitle => 'ഡെക്കുകൾ';

  @override
  String get deckPickerSyncAccount => 'അക്കൗണ്ട് സമന്വയിപ്പിക്കുക';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'ഡെക്കുകൾ';

  @override
  String get searchDecks => 'തിരയൽ ഡെക്കുകൾ';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'അവസാനിപ്പിക്കുക';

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
  String get checkDatabase => 'ഡാറ്റാബേസ് പരിശോധിക്കുക';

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
  String get databaseCheckProgressTitle => 'ഡാറ്റാബേസ് പരിശോധിക്കുക';

  @override
  String get databaseCheckStageIntegrity => 'ശേഖരം പരിശോധിക്കുന്നു ...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'കാർഡുകൾ പരിശോധിക്കുന്നു ...';

  @override
  String get databaseCheckStageNotes => 'കുറിപ്പുകൾ പരിശോധിക്കുന്നു ...';

  @override
  String get databaseCheckStageHistory => 'ചരിത്രം പരിശോധിക്കുന്നു ...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'ഡാറ്റാബേസ് പുനർനിർമ്മിക്കുകയും ഒപ്റ്റിമൈസ് ചെയ്യുകയും ചെയ്തു.';

  @override
  String get databaseCheckCorrupt =>
      'ശേഖരണ ഫയൽ കേടാണ്. ഒരു യാന്ത്രിക ബാക്കപ്പിൽ നിന്ന് പുനഃസ്ഥാപിക്കുക.';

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
      other: '$count അസാധുവായി കാർഡ് പ്രോപ്പർട്ടികൾ ശെരിയാക്കി',
      one: '$count അസാധുവായി കാർഡ് പ്രോപ്പർട്ടി ശെരിയാക്കി',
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
      other: 'കാണാതായ കുറിപ്പ് ഉള്ള $count കാർഡുകൾ ഇല്ലാതാക്കി',
      one: 'കാണാതായ കുറിപ്പ് ഉള്ള $count കാർഡ് ഇല്ലാതാക്കി',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count നഷ്ട്ടമായ ഡെക്കുകൾ ശെരിയാക്കി',
      one: '$count നഷ്‌ടമായ ഡെക്ക് ശരിയാക്കി.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'തെറ്റായ ഫീൽഡ് എണ്ണമുള്ള $count കുറിപ്പുകൾ പരിഹരിച്ചു.',
      one: 'തെറ്റായ ഫീൽഡ് എണ്ണമുള്ള $count കുറിപ്പ് പരിഹരിച്ചു.',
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
      other: 'ടെംപ്ലേറ്റിന്റെ തനിപ്പകർപ്പുള്ള $count കാർഡുകൾ ഇല്ലാതാക്കി',
      one: 'ടെംപ്ലേറ്റിന്റെ തനിപ്പകർപ്പുള്ള $count കാർഡ് ഇല്ലാതാക്കി.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'കാണാതായ ടെംപ്ലേറ്റ് ഉള്ള $count കാർഡുകൾ ഇല്ലാതാക്കി',
      one: 'കാണാതായ ടെംപ്ലേറ്റ് ഉള്ള $count കാർഡ് ഇല്ലാതാക്കി',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'അസാധുവായ പ്രോപ്പർട്ടികളുള്ള $count അവലോകന എൻട്രികൾ പരിഹരിച്ചു.',
      one: 'അസാധുവായ പ്രോപ്പർട്ടികളുള്ള $count അവലോകന എൻട്രി പരിഹരിച്ചു.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'അസാധുവായ utf8 പ്രതീകങ്ങളുള്ള $count കുറിപ്പുകൾ പരിഹരിച്ചു.',
      one: 'അസാധുവായ utf8 പ്രതീകങ്ങളുള്ള $count കുറിപ്പ് പരിഹരിച്ചു.',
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
  String get statistics => 'Statistics';

  @override
  String get statisticsDecks => 'ഡെക്കുകൾ';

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
  String get study => 'പഠനം';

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
  String get newCards => 'പുതിയത്';

  @override
  String get learningCards => 'പഠിച്ചുകൊണ്ടിരിക്കുന്നത്';

  @override
  String get reviewCards => 'കാരണം';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'പങ്കിട്ട ഡെക്കുകൾ നേടുക';

  @override
  String get createDeck => 'ഡെക്ക് സൃഷ്ടിക്കുക';

  @override
  String get createFilteredDeck => 'ഫിൽട്ടർ ചെയ്ത ഡെക്ക് സൃഷ്ടിക്കുക';

  @override
  String get create => 'സൃഷ്ടിച്ചു';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'പുതിയ പേര്:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst =>
      'ഏറ്റവും പഴയത് ആദ്യം കാണുക';

  @override
  String get filteredDeckOrderRandom => 'ക്രമരഹിതം';

  @override
  String get filteredDeckOrderIntervalsAscending => 'ഉയരുന്ന ഇടവേളകൾ';

  @override
  String get filteredDeckOrderIntervalsDescending => 'താഴ്ന്ന ഇടവേളകളിൽ';

  @override
  String get filteredDeckOrderLapses => 'ഏറ്റവും കൂടുതൽ വീഴ്ചകൾ';

  @override
  String get filteredDeckOrderAdded => 'ക്രമം ചേർത്തു';

  @override
  String get filteredDeckOrderDue => 'കാരണം';

  @override
  String get filteredDeckOrderReverseAdded => 'പുതുതായി ചേർത്തത് ആദ്യം';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Retrievability ascending';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Retrievability descending';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'ആപേക്ഷിക അമിതത്വം';

  @override
  String get filter => 'ഫിൽറ്റർ ചെയ്യുക';

  @override
  String get search => 'തിരയുക';

  @override
  String get limitTo => 'ഒതുക്കുക';

  @override
  String get cardsSelectedBy => 'കാർഡുകൾ തിരഞ്ഞെടുത്തതിന്റെ അടിസ്ഥാനം';

  @override
  String get orderAdded => 'ക്രമം ചേർത്തു';

  @override
  String get orderDue => 'ഓർഡർ നൽകേണ്ടതാണ്';

  @override
  String get orderRandom => 'ക്രമരഹിതം';

  @override
  String get enableSecondFilter => 'രണ്ടാമത്തെ ഫിൽറ്റർ പ്രാപ്തമാക്കുക';

  @override
  String get secondSearch => 'ഫിൽറ്റർ 2';

  @override
  String get secondLimit => 'ഒതുക്കുക';

  @override
  String get options => 'ഓപ്ഷനുകൾ';

  @override
  String get rescheduleCards =>
      'ഈ ഡെക്കിലെ എന്റെ ഉത്തരങ്ങളെ അടിസ്ഥാനമാക്കി കാർഡുകൾ വീണ്ടും ഷെഡ്യൂൾ ചെയ്യുക';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'Create this deck even if empty';

  @override
  String get build => 'നിർമിക്കുക';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'കുറിപ്പ് ചേർക്കുക';

  @override
  String get browseCards => 'കാർഡുകൾ ബ്രൗസ് ചെയ്യുക';

  @override
  String get rebuildFilteredDeck => 'വീണ്ടും പണിയുക';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'ഡെക്കിന്റെ പേര് മാറ്റുക';

  @override
  String get createSubdeck => 'സബ്ഡെക്ക് സൃഷ്ടിക്കുക';

  @override
  String get deckOptions => 'ഡെക്ക് ഓപ്ഷനുകൾ';

  @override
  String get deckOptionsNewLimit => 'പുതിയ കാർഡുകൾ / ദിവസം';

  @override
  String get deckOptionsReviewLimit => 'പരമാവധി അവലോകനങ്ങൾ / ദിവസം';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'പുതിയ കാർഡുകൾ / ദിവസം';

  @override
  String get deckOptionsReviewDeckLimit => 'പരമാവധി അവലോകനങ്ങൾ / ദിവസം';

  @override
  String get deckOptionsNewTodayLimit => 'പുതിയ കാർഡുകൾ / ദിവസം';

  @override
  String get deckOptionsReviewTodayLimit => 'പരമാവധി അവലോകനങ്ങൾ / ദിവസം';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'പുതിയ കാർഡുകൾ റിവ്യൂ ലിമിറ്റ് അവഗണിക്കുക';

  @override
  String get deckOptionsApplyAllParentLimits =>
      'ലിമിറ്റുകൾ മുകളിൽ നിന്ന് ആരംഭിക്കുക';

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
  String get deckOptionsLearningStepsTitle => 'പഠിക്കാനുള്ള ഘട്ടങ്ങൾ';

  @override
  String get deckOptionsLearningStepsDescription =>
      'ഒന്നോ അതിലധികമോ കാലതാമസങ്ങൾ, സ്‌പെയ്‌സുകൾ ഉപയോഗിച്ച് വേർതിരിച്ചിരിക്കുന്നു. ഒരു പുതിയ കാർഡിലെ `വീണ്ടും` ബട്ടൺ അമർത്തുമ്പോൾ ആദ്യ കാലതാമസം ഉപയോഗിക്കും, സ്ഥിരസ്ഥിതിയായി ഇത് 1 മിനിറ്റാണ്. `നല്ലത്` ബട്ടൺ അടുത്ത ഘട്ടത്തിലേക്ക് പോകും, ​​ഇത് സ്ഥിരസ്ഥിതിയായി 10 മിനിറ്റ്. എല്ലാ ഘട്ടങ്ങളും കടന്നു കഴിഞ്ഞാൽ, കാർഡ് ഒരു അവലോകന കാർഡായി മാറും, ശേഷം മറ്റൊരു ദിവസം ദൃശ്യമാകും. കാലതാമസം സാധാരണയായി മിനിറ്റുകൾ (ഉദാ. `1 മി`) അല്ലെങ്കിൽ ദിവസങ്ങൾ (ഉദാ.` 2 ഡി`) ആണ്, എന്നാൽ മണിക്കൂറുകളും (ഉദാ. `1 എച്ച്`) സെക്കൻഡും (ഉദാ.` 30 സെ`) പിന്തുണയ്‌ക്കുന്നു.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'ഈ ക്രമീകരണം അതിന്റെ സ്ഥിര മൂല്യത്തിലേക്ക് പുനഃസ്ഥാപിക്കുക.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'ബിരുദ ഇടവേള നിങ്ങളുടെ അവസാന പഠന ഘട്ടത്തിന്റെയത്ര നീണ്ടിരിക്കണം.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'ബിരുദ ഇടവേള';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'എളുപ്പമുള്ള ഇടവേള';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'ഈ ക്രമീകരണം അതിന്റെ സ്ഥിര മൂല്യത്തിലേക്ക് പുനഃസ്ഥാപിക്കുക.';

  @override
  String get deckOptionsBurySiblingsTitle => 'കുഴിച്ചിടുന്നു';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'സമാന കുറിപ്പിന്റെ മറ്റ് കാർഡുകൾ (ഉദാ: റിവേഴ്സ് കാർഡുകളിൽ, അടുത്തുള്ള ക്ലോസ് ഇല്ലാതാക്കലുകൾ) അടുത്ത ദിവസം വരെ വൈകും.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'ഈ ക്രമീകരണം അതിന്റെ സ്ഥിര മൂല്യത്തിലേക്ക് പുനഃസ്ഥാപിക്കുക.';

  @override
  String get deckOptionsBuryNew =>
      'പുതിയ സഹോദരങ്ങളെ അടുത്ത ദിവസം വരെ കുഴിച്ചിടുക';

  @override
  String get deckOptionsBuryNewDescription =>
      'ബന്ധപ്പെട്ട പുതിയ കാർഡുകൾ അടുത്ത ദിവസം വരെ കുഴിച്ചിടുക';

  @override
  String get deckOptionsBuryReviews =>
      'അവലോകന സഹോദരങ്ങളെ അടുത്ത ദിവസം വരെ കുഴിച്ചിടുക';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'അനുബന്ധ അവലോകനങ്ങൾ അടുത്ത ദിവസം വരെ കുഴിച്ചിടുക';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'ഇന്റർഡേ ലേണിംഗ് സിബ്ലിംഗുകളെ മാറ്റിവെക്കുക';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'ഒരേ കുറിപ്പിലുള്ള, `പഠിച്ചുകൊണ്ടിരിക്കുന്ന` മറ്റ് കാർഡുകളുടെ ഇടവേള ഒരു ദിവസത്തിൽ കൂടുതലാണെങ്കിൽ,\nഅവ അടുത്ത ദിവസത്തേക്ക് മാറ്റിവെക്കണോ എന്നത് തീരുമാനിക്കുക.';

  @override
  String get deckOptionsAudioTitle => 'ഓഡിയോ';

  @override
  String get deckOptionsAudioRevert =>
      'ഈ ക്രമീകരണം അതിന്റെ സ്ഥിര മൂല്യത്തിലേക്ക് പുനഃസ്ഥാപിക്കുക.';

  @override
  String get deckOptionsDisableAutoplay => 'ഓഡിയോ യാന്ത്രികമായി പ്ലേ ചെയ്യരുത്';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'When enabled, Anki will not play audio automatically. It can be played manually by clicking/tapping on an audio icon, or by using the Replay action.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'Skip question when replaying answer';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'ഒരു കാർഡിന്റെ ഉത്തര വശത്ത് നോക്കികൊണ്ട് റീപ്ലേ പ്രവർത്തനം ഉപയോഗിക്കുമ്പോൾ ചോദ്യ ഓഡിയോ ഉൾപ്പെടുത്തണമോ എന്ന്.';

  @override
  String get deckOptionsTimerTitle => 'ടൈമർ';

  @override
  String get deckOptionsTimerRevert =>
      'ഈ ക്രമീകരണം അതിന്റെ സ്ഥിര മൂല്യത്തിലേക്ക് പുനഃസ്ഥാപിക്കുക.';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'പരമാവധി ഉത്തര സെക്കൻഡ്';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'ഒരൊറ്റ അവലോകനം റെക്കോഡ് ചെയ്യാൻ ഉപയോഗിച്ച ഏറ്റവും കൂടുതൽ സമയം (സെക്കന്റുകളിൽ). ഇപ്പോൾ ഒരുത്തരത്തിനു സമയം അതിക്രമിച്ചാൽ (ഉദാഹരണത്തിന് നിങ്ങൾ സ്‌ക്രീനിൽ നിന്നും കുറച്ചു നേരത്തേക്ക് അകലേക്ക്‌ പോയാൽ), നിങ്ങൾ തീരുമാനിച്ച സമയമായിരിക്കും റെക്കോർഡ് ചെയ്യപ്പെടുന്നത്.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki can schedule your reviews more efficiently when you keep each question short.';

  @override
  String get deckOptionsShowAnswerTimer => 'ഉത്തര ടൈമർ പ്രദർശിപ്പിക്കുക';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'അവലോകന സ്‌ക്രീനിൽ, ഓരോ കാർഡും അവലോകനം ചെയ്യാൻ നിങ്ങൾ എടുക്കുന്ന സെക്കൻഡുകളുടെ എണ്ണം കണക്കാക്കുന്ന ഒരു ടൈമർ കാണിക്കുക.';

  @override
  String get deckOptionsStopTimerOnAnswer => 'Stop on-screen timer on answer';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'Whether to stop the on-screen timer when the answer is revealed. This doesn\'t affect statistics.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'എളുപ്പമുള്ള ഇടവേള കുറഞ്ഞത് ബിരുദ ഇടവേളയുടെയത്രയും നീണ്ടതായിരിക്കണം.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'With FSRS enabled, learning steps of one day or longer are not recommended.';

  @override
  String get deckOptionsLapsesTitle => 'വീഴ്ചകൾ';

  @override
  String get deckOptionsRelearningSteps => 'വീണ്ടും പഠിക്കാനുള്ള ഘട്ടങ്ങൾ';

  @override
  String get deckOptionsMinimumLapseInterval => 'കുറഞ്ഞ ഇടവേള';

  @override
  String get deckOptionsLeechThreshold => 'ലീച്ച് പരിധി';

  @override
  String get deckOptionsLeechAction => 'ലീച്ച് പ്രവർത്തനം';

  @override
  String get deckOptionsLeechSuspendCard => 'കാർഡ് താൽക്കാലികമായി നിർത്തുക';

  @override
  String get deckOptionsLeechTagOnly => 'ടാഗ് മാത്രം';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'ഈ ക്രമീകരണം അതിന്റെ സ്ഥിര മൂല്യത്തിലേക്ക് പുനഃസ്ഥാപിക്കുക.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'When FSRS is enabled, steps of 1 day or more are not recommended.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'ഏറ്റവും കുറഞ്ഞ വീഴ്ച്ചാ ഇടവേള  നിങ്ങളുടെ അവസാന റീലേർണിംഗ് ഘട്ടത്തിന്റെ അത്രയെങ്കിലും നീളമുള്ളതാകണം.';

  @override
  String get deckOptionsNewCardOrderTitle => 'ഉൾപ്പെടുത്തൽ ക്രമം';

  @override
  String get deckOptionsNewCardOrderDue => 'അനുക്രമം (ആദ്യം പഴയ കാർഡുകൾ)';

  @override
  String get deckOptionsNewCardOrderRandom => 'ക്രമമല്ലാതെ';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'v3 ഷെഡ്യൂളർ ഉപയോഗിക്കുമ്പോൾ, ഇത് \'സെക്വൻഷ്യൽ\' ആയി തന്നെ\nനിലനിർത്തുന്നതാണ് നല്ലത്; പകരം പുതിയ കാർഡുകൾ ശേഖരിക്കുന്ന\nക്രമത്തിൽ മാറ്റം വരുത്തുക.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'Easy Days';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'Monday';

  @override
  String get deckOptionsEasyDayTuesday => 'Tuesday';

  @override
  String get deckOptionsEasyDayWednesday => 'Wednesday';

  @override
  String get deckOptionsEasyDayThursday => 'Thursday';

  @override
  String get deckOptionsEasyDayFriday => 'Friday';

  @override
  String get deckOptionsEasyDaySaturday => 'Saturday';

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
  String get deckOptionsEasyDaySunday => 'Sunday';

  @override
  String get deckOptionsEasyDayMinimum => 'Minimum';

  @override
  String get deckOptionsEasyDayReduced => 'Reduced';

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
  String get deckOptionsFsrsPresetTab => 'പ്രീസെറ്റ്';

  @override
  String get deckOptionsFsrsThisDeckTab => 'ഈ ഡെക്ക്';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll =>
      'Optimize FSRS parameters for all presets';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => 'Save and optimize all';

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
      other: '$reviews അവലോകനങ്ങൾ',
      one: '$reviews അവലോകനം',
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
  String get deckOptionsFsrsHealthCheckRetry => 'വീണ്ടും ശ്രമിക്കുക';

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
  String get deckOptionsFsrsLegacyCancel => 'റദ്ദാക്കുക';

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
  String get deckWaitForAudio => 'Wait for audio';

  @override
  String get deckAutoAdvanceShowAnswer => 'ഉത്തരം കാണിക്കുക';

  @override
  String get deckAutoAdvanceShowReminder => 'Show reminder';

  @override
  String get deckAutoAdvanceBuryCard => 'കാർഡ് കുഴിച്ചിടുക';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Answer Again';

  @override
  String get deckAutoAdvanceAnswerGood => 'Answer Good';

  @override
  String get deckAutoAdvanceAnswerHard => 'Answer Hard';

  @override
  String get deckOptionsDiscardTitle => 'മാറ്റങ്ങൾ ഉപേക്ഷിക്കണോ?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'Discard';

  @override
  String get customStudy => 'ഇഷ്‌ടാനുസൃത പഠനം';

  @override
  String get exportDeck => 'കയറ്റുമതി ഡെക്ക്';

  @override
  String get exportDialogTitle => 'കയറ്റുമതി ഡെക്ക്';

  @override
  String get exportFormat => ' എക്‌സ്‌പോർട്ട് ഫോർമാറ്റ്';

  @override
  String get exportScope => 'ഡെക്കുകൾ';

  @override
  String get allDecks => 'എല്ലാ ഡെക്കുകളും';

  @override
  String get exportCollection => 'Anki ശേഖരണ പാക്കേജ്';

  @override
  String get exportApkg => 'Anki ഡെക്ക് പാക്കേജ്';

  @override
  String get exportNotes => 'പ്ലെയിൻ വാചകങ്ങളുള്ള കുറിപ്പുകൾ';

  @override
  String get exportCards => 'പ്ലെയിൻ വാചകങ്ങളുള്ള കാർഡുകൾ';

  @override
  String get export => 'കയറ്റുമതി';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'ഇറക്കുമതി';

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
  String get exportReadyTitle => 'കയറ്റുമതി തയ്യാറാണ്';

  @override
  String get exportSave => 'രക്ഷിക്കും';

  @override
  String get exportShare => 'പങ്കിടുക';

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
  String get includeScheduling => 'ഷെഡ്യൂളിംഗ് വിവരങ്ങൾ ഉൾപ്പെടുത്തുക';

  @override
  String get includeDeckConfigs => 'Include deck configurations';

  @override
  String get includeMedia => 'മീഡിയ ഉൾപ്പെടുത്തുക';

  @override
  String get includeLegacy => 'Support older Anki versions';

  @override
  String get includeHtml => 'HTML, മീഡിയ റഫറൻസുകൾ ഉൾപ്പെടുത്തുക';

  @override
  String get includeTags => 'ടാഗുകൾ ഉൾപ്പെടുത്തുക';

  @override
  String get includeDeckName => 'Include deck';

  @override
  String get includeNotetypeName => 'Include note type';

  @override
  String get includeGuid => 'Include GUID';

  @override
  String get unbury => 'അൺബറി / അൺസെസ്പെൻഡ്';

  @override
  String get createShortcut => 'കുറുക്കുവഴി സൃഷ്ടിക്കുക';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'കുറുക്കുവഴികൾ ചേർക്കാൻ നിങ്ങളുടെ ഹോം സ്‌ക്രീൻ AnkiDroid-നെ അനുവദിക്കുന്നില്ല';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'കുറുക്കുവഴി ചേർക്കുന്നതിൽ പിശക്: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'വിവരണം എഡിറ്റ് ചെയ്യുക';

  @override
  String get deckDescriptionLabel => 'വിവരണം';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'Deck description saved';

  @override
  String get deckDescriptionDiscardTitle => 'മാറ്റങ്ങൾ ഉപേക്ഷിക്കണോ?';

  @override
  String get deckDescriptionDiscardMessage => 'മാറ്റങ്ങൾ ഉപേക്ഷിക്കണോ?';

  @override
  String get deckDescriptionDiscard => 'Discard';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'ഡെക്ക് ഇല്ലാതാക്കുക';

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
  String get browserSearchHint => 'തിരയുക';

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
  String get browserHistoryAllCards => 'എല്ലാ കാർഡുകളും';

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
  String get browserHistoryClear => 'ചരിത്രം മായ്‌ക്കുക';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'മുഴുവൻ ശേഖരം';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'ഡെക്കുകൾ';

  @override
  String get browserFilterNoteTypes => 'കുറിപ്പ് തരങ്ങൾ';

  @override
  String get browserFilterTags => 'ടാഗുകൾ';

  @override
  String get browserFilterFlags => 'പതാകകൾ';

  @override
  String get browserFilterCardStates => 'കാർഡ് അവസ്ഥ';

  @override
  String get browserFilterFlagNone => 'ഫ്ലാഗ് ഇല്ല';

  @override
  String get browserFilterFlagRed => 'ചുവപ്പ്';

  @override
  String get browserFilterFlagOrange => 'ഓറഞ്ച്';

  @override
  String get browserFilterFlagGreen => 'പച്ച';

  @override
  String get browserFilterFlagBlue => 'നീല';

  @override
  String get browserFilterFlagPink => 'പിങ്ക്';

  @override
  String get browserFilterFlagTurquoise => 'നീലരത്നം';

  @override
  String get browserFilterFlagPurple => 'പര്‍പ്പിള്‍';

  @override
  String get browserFilterCardStateNew => 'പുതിയത്';

  @override
  String get browserFilterCardStateLearning => 'പഠിച്ചുകൊണ്ടിരിക്കുന്നത്';

  @override
  String get browserFilterCardStateReview => 'അവലോകനം';

  @override
  String get browserFilterCardStateBuried => 'കുഴിച്ചിട്ടത്';

  @override
  String get browserFilterCardStateSuspended => 'നിര്‍ത്തിവച്ചു';

  @override
  String get browserSaveSearch => 'തിരയൽ സംരക്ഷിക്കുക';

  @override
  String get browserSavedSearches => 'എൻ്റെ തിരയലുകൾ';

  @override
  String get browserSavedSearchName => 'നിലവിലെ തിരയലിൻ്റെ പേര്';

  @override
  String get browserSavedSearchDuplicate => 'പേര് നിലവിലുണ്ട്';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'ചോദ്യം';

  @override
  String get browserColumnAnswer => 'ഉത്തരം';

  @override
  String get browserColumnSortField => 'മണ്ഡലം അടുക്കുക';

  @override
  String get browserColumnDeck => 'ഡെക്ക്';

  @override
  String get browserColumnTags => 'ടാഗുകൾ';

  @override
  String get browserColumnCards => 'കാർഡുകൾ';

  @override
  String get browserColumnCardType => 'കാർഡ് തരം';

  @override
  String get browserColumnNoteType => 'കുറിപ്പ് തരം';

  @override
  String get browserColumnDue => 'കാരണം';

  @override
  String get browserColumnEase => 'സൗകര്യം';

  @override
  String get browserColumnAverageEase => 'ശരാശരി അനായാസം';

  @override
  String get browserColumnCardModified => 'കാർഡ് പരിഷ്‌ക്കരിച്ചു';

  @override
  String get browserColumnCreated => 'സൃഷ്ടിച്ചു';

  @override
  String get browserColumnNoteModified => 'കുറിപ്പ് പരിഷ്‌ക്കരിച്ചു';

  @override
  String get browserColumnInterval => 'ഇടവേള';

  @override
  String get browserColumnAverageInterval => 'ശരാശരി ഇടവേള';

  @override
  String get browserColumnLapses => 'വീഴ്ചകൾ';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'കാഠിന്യം';

  @override
  String get browserColumnFsrsRetrievability => 'ഓർത്തെടുക്കാനുള്ള കഴിവ്';

  @override
  String get browserColumnFsrsStability => 'സ്ഥിരത';

  @override
  String get browserColumnOriginalPosition => 'സ്ഥാനം';

  @override
  String get browserDueFiltered => '(ഫിൽറ്റർ ചെയ്തത്)';

  @override
  String get browserNew => 'പുതിയത്';

  @override
  String browserDueNew(int count) {
    return 'പുതിയ #$count';
  }

  @override
  String get browserLearning => '(പഠിച്ചുകൊണ്ടിരിക്കുന്നു)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount സെക്കൻഡ്';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count സെക്കൻഡുകൾ',
      one: '$count സെക്കൻഡ്',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount മിനിറ്റ്';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count മിനിറ്റുകൾ',
      one: '$count മിനിറ്റ്',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount മണിക്കൂർ';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count മണിക്കൂറുകൾ',
      one: '$count മണിക്കൂർ',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount ദിവസം';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ദിവസങ്ങൾ',
      one: '$count ദിവസം',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount മാസം';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count മാസങ്ങൾ',
      one: '$count മാസം',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount വർഷം';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count വർഷങ്ങൾ',
      one: '$count വർഷം',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'കാർഡുകൾ / കുറിപ്പുകൾ കാണിക്കുന്നത് ടോഗിൾ ചെയ്യുക';

  @override
  String get browserModeCards => 'കാർഡുകൾ';

  @override
  String get browserModeNotes => 'കുറിപ്പുകൾ';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'പഠനം';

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
  String get reviewerShowAnswer => 'ഉത്തരം കാണിക്കുക';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'അത് രേഖപ്പെടുത്തുക';

  @override
  String get reviewerStopVoiceRecording => 'നിർത്തുക';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'കളിക്കുക';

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
  String get reviewerAgain => 'വീണ്ടും';

  @override
  String get reviewerHard => 'കഠിനമാണ്';

  @override
  String get reviewerGood => 'നല്ലതാണ്';

  @override
  String get reviewerEasy => 'എളുപ്പമാണ്';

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
  String get reviewerTimeboxTitle => 'ടൈംബോക്സ് എത്തി';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps കാർഡുകൾ $duration ൽ പഠിച്ചു',
      one: '$reps കാർഡ്$duration ൽ പഠിച്ചു',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes മിനിറ്റുകൾ',
      one: '$minutes മിനിറ്റ്',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'തുടരുക';

  @override
  String get reviewerTimeboxFinish => 'പൂര്‍ത്തിയാക്കുക';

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
  String get browserPreviewMark => 'അടയാളം ടോഗിൾ ചെയ്യുക';

  @override
  String get browserPreviewFlag => 'ഫ്ലാഗ്';

  @override
  String get browserPreviewEdit => 'കുറിപ്പ് എഡിറ്റുചെയ്യുക';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'ഫ്ലാഗ് ഇല്ല';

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
  String get browserPreviewShowAnswer => 'ഉത്തരം കാണിക്കുക';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get browserPreview => 'പ്രിവ്യൂ';

  @override
  String get browserEdit => 'തിരുത്തുക';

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
    return '$action പഴയപടിയാക്കി';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return '$action പഴയപടിയാക്കുക';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '$action പുനര്‍നിര്‍വ്വഹിക്കുക';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action പഴയപടിയാക്കി';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '$action പുനര്‍നിര്‍വ്വഹിക്കുക';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'പഴയപടിയാക്കുക';

  @override
  String get browserRedoBulkAction => 'വീണ്ടും ചെയ്യുക';

  @override
  String get browserSuspend => 'സസ്‌പെൻഡ് ചെയ്യുക';

  @override
  String get browserBury => 'കുഴിച്ചിടുക';

  @override
  String get browserDelete => 'ഇല്ലാതാക്കുക';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'ഡിസ്പ്ലേ ഓർഡർ തിരഞ്ഞെടുക്കുക';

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
  String get noteEditorTitle => 'കുറിപ്പ് എഡിറ്റുചെയ്യുക';

  @override
  String get noteEditorAddTitle => 'കുറിപ്പ് ചേർക്കുക';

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
  String get noteEditorSaving => 'കുറിപ്പ് സംരക്ഷിക്കുന്നു';

  @override
  String get noteEditorSaved => 'Saved';

  @override
  String get noteEditorManageTypes => 'നോട്ട് തരങ്ങൾ നിയന്ത്രിക്കുക';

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
  String get noteEditorTags => 'ടാഗുകൾ';

  @override
  String get noteEditorEditTags => 'ടാഗുകൾ എഡിറ്റുചെയ്യുക';

  @override
  String get noteEditorAddTag => 'ടാഗ് ചേർക്കുക';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'This tag already exists';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'ടാഗുകൾ ഫിൽട്ടർ ചെയ്യുക';

  @override
  String get noteEditorDeck => 'ഡെക്ക്';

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
  String get noteEditorChooseDeck => 'ഡെക്ക് തിരഞ്ഞെടുക്കുക';

  @override
  String get noteEditorFilterDecks => 'തിരയൽ ഡെക്കുകൾ';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'ആദ്യത്തെ മണ്ഡലം ശൂന്യമാണ്.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Unable to add. Either you have not added any occlusions, or the first field is empty.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'ക്ലോസ് ഇല്ലാതാക്കലുകൾ ഒരു ക്ലോസ് കുറിപ്പ് തരത്തിൽ മാത്രമേ പ്രവർത്തിക്കൂ';

  @override
  String get noteEditorFieldNotCloze =>
      '\'ക്ലോസ്:\' ഫിൽട്ടർ ഉപയോഗിക്കുന്ന മണ്ഡലങ്ങളിൽ മാത്രമേ ക്ലോസ് നിരസിക്കൽ ചെയ്യാൻ കഴിയൂ. ഇത് സാധാരണയായി ആദ്യത്തെ മണ്ഡലമാണ്.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'ചെയ്തു';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'ഡെക്ക് ഇല്ലാതാക്കുന്നു…';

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
  String get undoDeckDeletion => 'പഴയപടിയാക്കുക';

  @override
  String get redoDeckDeletion => 'വീണ്ടും ചെയ്യുക';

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
  String get undoDeckUnbury => 'പഴയപടിയാക്കുക';

  @override
  String get redoDeckUnbury => 'വീണ്ടും ചെയ്യുക';

  @override
  String get customStudyCardStateOrTag =>
      'കാർഡിന്റെ അവസ്ഥയോ ടാഗോ അടിസ്ഥാനമാക്കി പഠിക്കുക';

  @override
  String get customStudyNewCardsOnly => 'പുതിയ കാർഡുകൾ മാത്രം';

  @override
  String get customStudyDueCardsOnly => 'ഡ്യൂ ആയ കാർഡുകൾ മാത്രം';

  @override
  String get customStudyReviewCardsRandom =>
      'എല്ലാ അവലോകന കാർഡുകളും ക്രമരഹിതമായി';

  @override
  String get customStudyAllCardsRandom =>
      'എല്ലാ കാർഡുകളും ക്രമരഹിതമായി (വീണ്ടും ഷെഡ്യൂൾ ചെയ്യരുത്)';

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
  String get reviewAhead => 'നേരത്തെ അവലോകനം നടത്തുക';

  @override
  String get reviewAheadDays => 'മുന്നോട്ട് അവലോകനം ചെയ്യുക';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'മറന്ന കാർഡുകൾ അവലോകനം ചെയ്യുക';

  @override
  String get forgottenCardsDays => 'അവലോകന കാർഡുകൾ അവസാനം മറന്നു';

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
  String get previewNewCards => 'പുതിയ കാർഡുകൾ പ്രിവ്യൂ ചെയ്യുക';

  @override
  String get previewNewCardsDays =>
      'അവസാനം ചേർത്ത പുതിയ കാർഡുകൾ പ്രിവ്യൂ ചെയ്യുക';

  @override
  String get increaseTodaysNewLimit =>
      'ഇന്നത്തെ പുതിയ കാർഡ് പരിധി വർദ്ധിപ്പിക്കുക';

  @override
  String get increaseTodaysReviewLimit =>
      'ഇന്നത്തെ അവലോകന കാർഡ് പരിധി വർദ്ധിപ്പിക്കുക';

  @override
  String availableNewCards(String countString) {
    return 'Available new cards: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'Available review cards: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count in subdecks)';
  }

  @override
  String get ok => 'ശരി';

  @override
  String get deckPickerOk => 'ശരി';

  @override
  String get customStudyNoCards =>
      'നിങ്ങൾ നൽകിയ മാനദണ്ഡങ്ങളുമായി കാർഡുകളൊന്നും പൊരുത്തപ്പെടുന്നില്ല.';

  @override
  String get day => 'ദിവസം';

  @override
  String get days => 'ദിവസങ്ങൾ';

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
  String get fsrsSimulatorMaxInterval => 'പരമാവധി ഇടവേള';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'പുതിയ കാർഡുകൾ റിവ്യൂ ലിമിറ്റ് അവഗണിക്കുക';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspend leeches';

  @override
  String get fsrsSimulatorLeechThreshold => 'ലീച്ച് പരിധി';

  @override
  String get fsrsSimulatorSmooth => 'Smooth graph';

  @override
  String get fsrsSimulatorEasyDays => 'Easy day percentages';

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
  String get fsrsSimulatorRetentionAxis => 'Retention';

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
  String get fsrsSimulatorReviewOrder => 'അടുക്കൽ ക്രമം അവലോകനം ചെയ്യുക';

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
  String get fsrsReviewOrderDay => 'അവസാന തീയതി, തുടർന്ന് ക്രമരഹിതം';

  @override
  String get fsrsReviewOrderDayThenDeck => 'അവസാന തീയതി, തുടർന്ന് ഡെക്ക്';

  @override
  String get fsrsReviewOrderDeckThenDay => 'ഡെക്ക്, തുടർന്ന് നിശ്ചിത തീയതി';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'ആരോഹണ ഇടവേളകൾ';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'അവരോഹണ ഇടവേളകൾ';

  @override
  String get fsrsReviewOrderEaseAscending => 'Ease, lowest first';

  @override
  String get fsrsReviewOrderEaseDescending => 'Ease, highest first';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Retrievability, lowest first';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Retrievability, highest first';

  @override
  String get fsrsReviewOrderRandom => 'ക്രമരഹിതം';

  @override
  String get deckOptionsDisplayOrderTitle => 'പ്രദർശന ക്രമം';

  @override
  String get deckOptionsNewGatherPriority =>
      'പുതിയ കാർഡ് മുൻ‌ഗണന ശേഖരിക്കുന്നു';

  @override
  String get deckOptionsGatherDeck => 'ഡെക്ക്';

  @override
  String get deckOptionsGatherDeckThenRandomNotes => 'Deck, then random notes';

  @override
  String get deckOptionsGatherLowestPosition =>
      'സ്ഥാനം (ആദ്യത്തേത് ഏറ്റവും താഴ്ന്നത്)';

  @override
  String get deckOptionsGatherHighestPosition =>
      'സ്ഥാനം (ഏറ്റവും ഉയർന്നത് ആദ്യം)';

  @override
  String get deckOptionsGatherRandomNotes => 'Random notes';

  @override
  String get deckOptionsGatherRandomCards => 'Random cards';

  @override
  String get deckOptionsNewCardSortOrder => 'പുതിയ കാർഡ് തരം ക്രമം';

  @override
  String get deckOptionsSortTemplateThenGather =>
      'Card type, then order gathered';

  @override
  String get deckOptionsSortGather => 'Order gathered';

  @override
  String get deckOptionsSortTemplateThenRandom =>
      'കാർഡ് ടെംപ്ലേറ്റ്, തുടർന്ന് ക്രമരഹിതം';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Random note, then card type';

  @override
  String get deckOptionsSortRandom => 'ക്രമരഹിതം';

  @override
  String get deckOptionsNewReviewMix => 'പുതിയ / അവലോകന മുൻ‌ഗണന';

  @override
  String get deckOptionsInterdayLearningMix =>
      'ഇന്റർഡേ ലേണിംഗ് / അവലോകന മുൻ‌ഗണന';

  @override
  String get deckOptionsMixWithReviews => 'അവലോകനങ്ങളുമായി മിക്സ് ചെയ്യുക';

  @override
  String get deckOptionsMixAfterReviews => 'അവലോകനങ്ങൾക്ക് ശേഷം കാണിക്കുക';

  @override
  String get deckOptionsMixBeforeReviews => 'അവലോകനങ്ങൾക്ക് മുമ്പ് കാണിക്കുക';

  @override
  String get deckOptionsReviewOrder => 'അടുക്കൽ ക്രമം അവലോകനം ചെയ്യുക';

  @override
  String get deckOptionsReviewDueDateThenRandom =>
      'അവസാന തീയതി, തുടർന്ന് ക്രമരഹിതം';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'അവസാന തീയതി, തുടർന്ന് ഡെക്ക്';

  @override
  String get deckOptionsReviewDeckThenDueDate =>
      'ഡെക്ക്, തുടർന്ന് നിശ്ചിത തീയതി';

  @override
  String get deckOptionsReviewIntervalsAscending => 'ആരോഹണ ഇടവേളകൾ';

  @override
  String get deckOptionsReviewIntervalsDescending => 'അവരോഹണ ഇടവേളകൾ';

  @override
  String get deckOptionsReviewEaseAscending => 'Ascending ease';

  @override
  String get deckOptionsReviewEaseDescending => 'Descending ease';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'Easy cards first';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'Difficult cards first';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'Ascending retrievability';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'Descending retrievability';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'ആപേക്ഷിക അമിതത്വം';

  @override
  String get deckOptionsReviewRandom => 'ക്രമരഹിതം';

  @override
  String get deckOptionsReviewAdded => 'ക്രമം ചേർത്തു';

  @override
  String get deckOptionsReviewReverseAdded => 'പുതുതായി ചേർത്തത് ആദ്യം';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'സംഗീർണതയുള്ളവ';

  @override
  String get deckOptionsAdvancedRevert =>
      'ഈ ക്രമീകരണം അതിന്റെ സ്ഥിര മൂല്യത്തിലേക്ക് പുനഃസ്ഥാപിക്കുക.';

  @override
  String get deckOptionsCustomScheduling => 'ഇഷ്‌ടാനുസൃത ഷെഡ്യൂളിംഗ്';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'മുഴുവൻ ശേഖരത്തെയും ബാധിക്കുന്നു. നിങ്ങളുടെ സ്വന്തം ഉത്തരവാദിത്വത്തിൽ ഉപയോഗിക്കുക!';

  @override
  String get deckOptionsMaximumInterval => 'പരമാവധി ഇടവേള';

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
      'ഒരു അവലോകന കാർഡ് കാത്തു നിൽക്കുന്ന ഏറ്റവും കൂടുതൽ ദിവസങ്ങൾ. അവലോകനങ്ങൾ അവയുടെ പരിധിയിലെത്തിയാൽ, `കഠിനം`, `നല്ലത്`, `എളുപ്പം` തുടങ്ങിയവയ്‌ക്കെല്ലാം ഒരേ കാലതാമസം ലഭിക്കും. ഇത് എത്രത്തോളം കുറച്ചു സജ്ജീകരിക്കുന്നുവോ, അത്രത്തോളം കൂടുതലായിരിക്കും നിങ്ങളുടെ പഠനഭാരം.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'A maximum interval less than 6 months is not recommended.';

  @override
  String get deckOptionsStartingEase => 'ആരംഭത്തിലെ എളുപ്പം';

  @override
  String get deckOptionsStartingEaseDescription =>
      'പുതിയ കാർഡുകൾ തുടങ്ങുമ്പോൾ ഉപയോഗിക്കുന്ന എളുപ്പ ഗുണിതം. സ്ഥിരസ്ഥിതിയിൽ, `നല്ലത്` ബട്ടൺ ഉപയോഗിച്ചാൽ പുതുതായി പഠിച്ച കാർഡിന്റെ കാലതാമസം മുൻപത്തെ കാലതാമസത്തിന്റെ 2.5x കൂടുതലാണ്.';

  @override
  String get deckOptionsEasyBonus => 'എളുപ്പമുള്ള ബോണസ്';

  @override
  String get deckOptionsEasyBonusDescription =>
      'ഒരു അവലോകന കാർഡ് `എളുപ്പം` എന്ന് നിർണയിക്കുമ്പോൾ അതിന്റെ ഇടവേളയിൽ ഗുണനം ചെയ്യപ്പെടുന്ന അധിക സംഖ്യ.';

  @override
  String get deckOptionsIntervalModifier => 'ഇടവേള പരിഷ്കരണി';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'ഈ ഗുണിതം എല്ലാ അവലോകങ്ങൾക്കും ബാധകമാണ്; ഇതിന്റെ നേരിയ വ്യതിയാനങ്ങൾ ഉപയോഗിച്ച് Anki-യെ കൂടുതൽ യാഥാസ്ഥിതികമോ അല്ലെങ്കിൽ ആക്രമണാത്മകമോ ആക്കി ഷെഡ്യൂൾ ചെയ്യാൻ സാധിക്കും. ഈ ഓപ്ഷൻ മാറ്റുന്നതിന് മുൻപ് മാന്വൽ സന്ദർശിക്കുക.';

  @override
  String get deckOptionsHardInterval => 'കഠിന ഇടവേള';

  @override
  String get deckOptionsHardIntervalDescription =>
      '`കഠിനം` എന്ന് ഉത്തരം നൽകുമ്പോൾ അവലോകന ഇടവേളയിൽ പ്രയോഗിച്ച ഗുണിതം.';

  @override
  String get deckOptionsNewInterval => 'പുതിയ ഇടവേള';

  @override
  String get deckOptionsNewIntervalDescription =>
      '`വീണ്ടും` എന്ന് ഉത്തരം നൽകുമ്പോൾ അവലോകന ഇടവേളയിൽ പ്രയോഗിച്ച ഗുണിതം.';

  @override
  String get noteEditorSave => 'രക്ഷിക്കും';

  @override
  String get noteEditorCancel => 'റദ്ദാക്കുക';

  @override
  String get noteEditorAdd => 'Add';

  @override
  String get noteEditorDone => 'സ്ഥിരീകരിക്കുക';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'കാർഡ്';

  @override
  String get cardInfoCardId => 'കാർഡ് ഐഡി';

  @override
  String get cardInfoNoteId => 'കുറിപ്പ് ഐഡി';

  @override
  String get cardInfoDeck => 'ഡെക്ക്';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'ഇടവേള';

  @override
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => 'വീഴ്ചകൾ';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'ടാഗുകൾ';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'ചേർത്തു';

  @override
  String get cardInfoFirstReview => 'ആദ്യ അവലോകനം';

  @override
  String get cardInfoLatestReview => 'ഏറ്റവും പുതിയ അവലോകനം';

  @override
  String get cardInfoDueDate => 'അവസാന തീയതി';

  @override
  String get cardInfoStatsInterval => 'ഇടവേള';

  @override
  String get cardInfoEase => 'അനായാസം';

  @override
  String get cardInfoStatsReviews => 'അവലോകനങ്ങൾ';

  @override
  String get cardInfoStatsLapses => 'വീഴ്ചകൾ';

  @override
  String get cardInfoAverageTime => 'ശരാശരി ഉത്തര സമയം';

  @override
  String get cardInfoTotalTime => 'ആകെ സമയം';

  @override
  String get cardInfoStatsType => 'കാർഡ് തരം';

  @override
  String get cardInfoNotetype => 'കുറിപ്പ് തരം';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'റേറ്റിംഗ്';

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
  String get mediaCheck => 'മീഡിയ പരിശോധിക്കുക';

  @override
  String get mediaCheckLoading => 'മീഡിയ പരിശോധിക്കുന്നു…';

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
  String get mediaCheckDeleteUnused => 'ഉപയോഗിക്കാത്തവ ഇല്ലാതാക്കുക';

  @override
  String get mediaCheckConfirmTrash => 'ഉപയോഗിക്കാത്ത മീഡിയ ഇല്ലാതാക്കണോ?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'ഇല്ലാതാക്കിയത് പുനഃസ്ഥാപിക്കുക';

  @override
  String get mediaCheckEmptyTrash => 'ട്രാഷ് ശൂന്യമാക്കുക';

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
  String get mediaCheckRetry => 'മീഡിയ പരിശോധിക്കുക';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'ഇന്ന്';

  @override
  String get statisticsYesterday => 'Yesterday';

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
  String get statisticsEaseGraph => 'ഉത്തരം ബട്ടണുകൾ';

  @override
  String get statisticsDifficultyGraph => 'കാഠിന്യം';

  @override
  String get statisticsRetrievabilityGraph => 'ഓർത്തെടുക്കാനുള്ള കഴിവ്';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'സ്ഥിരത';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'Range';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Daily load';

  @override
  String get statisticsGraphBacklog => 'ബാക്ക്‌ലോഗ്';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'Yesterday';

  @override
  String get statisticsPeriodWeek => 'Week';

  @override
  String get statisticsPeriodMonth => 'Month';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'Year';

  @override
  String get statisticsPeriodAllTime => 'All time';

  @override
  String get statisticsTypeLearning => 'പഠിച്ചുകൊണ്ടിരിക്കുന്നത്';

  @override
  String get statisticsTypeRelearning => 'വീണ്ടും പഠിച്ചുകൊണ്ടിരിക്കുന്നത്';

  @override
  String get statisticsTypeYoung => 'പ്രായം-കുറഞ്ഞത്';

  @override
  String get statisticsTypeMature => 'പക്വതയെത്തിയത്';

  @override
  String get statisticsTypeFiltered => 'Filtered';

  @override
  String get statisticsHoursTotal => 'മൊത്തം';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Passed';

  @override
  String get statisticsRetentionFailed => 'Failed';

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
  String get statisticsSavePdf => 'PDF സംരക്ഷിക്കുക';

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
  String get statisticsPrintAverage => 'ശരാശരി';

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
  String get statisticsPrintYes => 'അതെ';

  @override
  String get statisticsPrintNo => 'No (വേണ്ട)';

  @override
  String get emptyCardsTitle => 'ശൂന്യമായ കാർഡുകൾ';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'ശൂന്യമായ കാർഡുകൾ ഇല്ല';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'ശൂന്യമായ കാർഡുകൾ ഇല്ലാതാക്കുക';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'ഇല്ലാതാക്കുന്നു…';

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
