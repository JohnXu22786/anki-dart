// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Oriya (`or`).
class AppLocalizationsOr extends AppLocalizations {
  AppLocalizationsOr([String locale = 'or']) : super(locale);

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
  String get reviewerBack => 'ପଛ';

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
  String get collectionOpenFailed => 'ସଂଗ୍ରହ ଖୋଲାଯାଇନାହିଁ';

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
  String get collectionDefaultDeck => 'ଡିଫଲ୍ଟ';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'ମୌଳିକ (ଏବଂ ଓଲଟା ପତ୍ର)';

  @override
  String get collectionBasicOptionalReversed => 'ମୌଳିକ (ବୈକଲ୍ପିକ ଓଲଟା ପତ୍ର)';

  @override
  String get collectionCloze => 'କ୍ଲୋଜ୍';

  @override
  String get collectionFront => 'ସାମ୍ନା';

  @override
  String get collectionBack => 'ପଛ';

  @override
  String get collectionAddReverse => 'ଓଲଟା ଯୋଡ଼ନ୍ତୁ';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'ପଛ ଅତିରିକ୍ତ';

  @override
  String get collectionComments => 'ମନ୍ତବ୍ୟ';

  @override
  String get collectionCardOne => 'ପତ୍ର 1';

  @override
  String get collectionCardTwo => 'ପତ୍ର 2';

  @override
  String get collectionImageOcclusion => 'ପ୍ରତିଛବି ଅନ୍ତର୍ଦ୍ଧାନ';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'ପ୍ରତିଛବି';

  @override
  String get collectionHeader => 'ଶୀର୍ଷ ଲେଖା';

  @override
  String get collectionToggleMasks => 'ଆବେଷ୍ଟନ ଟୋଗଲ୍ କରିବା';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'ଅଗ୍ରାଧିକାରସମୂହ';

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
  String get preferencesGeneral => 'ସାଧାରଣ';

  @override
  String get preferencesTheme => 'ଥିମ୍';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'ହାଲୁକା';

  @override
  String get preferencesThemeDark => 'ଗାଢ଼';

  @override
  String get preferencesLanguage => 'ଭାଷା';

  @override
  String get preferencesLanguageSystem => 'ସିଷ୍ଟମ୍ ଭାଷା';

  @override
  String get preferencesAccessibility => 'ଅଭିଗମ୍ୟତା';

  @override
  String get preferencesBrowser => 'ପତ୍ର ବ୍ରାଉଜର୍';

  @override
  String get preferencesBrowserFontSize => 'ପତ୍ର ବ୍ରାଉଜର୍ ଫଣ୍ଟ ସ୍କେଲିଂ';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'ପତ୍ର ବ୍ରାଉଜର୍‌ରେ ଫାଇଲ୍‌ନାମ ସବୁ ଦର୍ଶାଇବା';

  @override
  String get preferencesControls => 'ନିୟନ୍ତ୍ରଣ';

  @override
  String get preferencesGestures => 'ଅଙ୍ଗଭଙ୍ଗୀ ସକ୍ଷମ କରନ୍ତୁ';

  @override
  String get preferencesGesturesSummary =>
      'ପତ୍ରଗୁଡ଼ିକର ଉତ୍ତର ଏବଂ ସମ୍ପାଦନ କରିବା ଭଳି କାର୍ଯ୍ୟରେ ଅଙ୍ଗଭଙ୍ଗୀ ନ୍ୟସ୍ତ କରନ୍ତୁ';

  @override
  String get preferencesReviewer => 'ଅଧ୍ୟୟନ ପରଦା';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'Show answer buttons';

  @override
  String get preferencesHideHardAndEasy =>
      '‘କଠିନ’ ଏବଂ ‘ସହଜ’ ଉତ୍ତର ବଟନ୍ ଲୁଚାଇବା';

  @override
  String get preferencesCenterVertically => 'କେନ୍ଦ୍ର ଶ୍ରେଣୀବଦ୍ଧତା';

  @override
  String get preferencesAnswerButtonPosition => 'ଉତ୍ତର ବଟନ୍ ଅଵସ୍ଥାନ';

  @override
  String get preferencesPositionTop => 'ଶୀର୍ଷ';

  @override
  String get preferencesPositionBottom => 'ତଳ';

  @override
  String get preferencesPositionHidden => 'କିଛି ନୁହେଁ';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '୯-ଅଙ୍କ ସ୍ପର୍ଶ';

  @override
  String get preferencesCornerGesturesSummary =>
      'ସ୍କ୍ରୀନ୍ କୋଣରେ ସ୍ପର୍ଶ ଅଙ୍ଗଭଙ୍ଗୀକୁ ଅନୁମତି ଦିଅନ୍ତୁ';

  @override
  String get preferencesSwipeSensitivity => 'ସ୍ୱାଇପ୍ ସମ୍ବେଦନଶୀଳତା';

  @override
  String get preferencesDoubleTapTimeout => 'ଡବଲ୍ ଟ୍ୟାପ୍ ସମୟ ଅନ୍ତରାଳ';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'ପ୍ରୋଫାଇଲ୍‍ ଗୁଡ଼ିକ';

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
  String get add => 'ଯୋଡ଼ନ୍ତୁ';

  @override
  String get deckPickerAdd => 'ଯୋଡ଼ିବା';

  @override
  String get save => 'ସଞ୍ଚୟ';

  @override
  String get cardTemplateEditorTitle => 'ପତ୍ର ପ୍ରକାର';

  @override
  String get cardTemplate => 'ଟେମ୍ପଲେଟ୍';

  @override
  String get cardTemplateFrontTab => 'ପ୍ରଶ୍ନ';

  @override
  String get cardTemplateBackTab => 'ଉତ୍ତର';

  @override
  String get cardTemplateStylingTab => 'ଶୈଳୀକରଣ';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'କ୍ଷେତ୍ର ସନ୍ନିବେଶ କରନ୍ତୁ';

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
  String get cardTemplateQuestion => 'ସାମ୍ନା ଟେମ୍ପଲେଟ୍';

  @override
  String get cardTemplateAnswer => 'ପଛ ଟେମ୍ପଲେଟ୍';

  @override
  String get cardTemplateCss => 'ଶୈଳୀକରଣ';

  @override
  String get cardTemplateSaved => 'ପରିବର୍ତ୍ତନଗୁଡିକ ସଞ୍ଚୟ ହୋଇଛି।';

  @override
  String get cardTemplateDiscardTitle => 'ପରିବର୍ତ୍ତନଗୁଡ଼ିକୁ ପରିତ୍ୟାଗ କରିବେ କି?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'Discard changes';

  @override
  String get editCardTemplates => 'ପତ୍ରଗୁଡ଼ିକୁ ସମ୍ପାଦନ କରନ୍ତୁ';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'ବାତିଲ୍ କରିବା';

  @override
  String get deckPickerCancel => 'ବାତିଲ୍ କରିବା';

  @override
  String get rename => 'ନାମ ବଦଳାଇବା';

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
  String get close => 'ବନ୍ଦ';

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
  String get deckPickerTitle => 'ଡେକଗୁଡ଼ିକ';

  @override
  String get deckPickerSyncAccount => 'ସୀଙ୍କ୍ ଖାତା';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'ଡେକଗୁଡ଼ିକ';

  @override
  String get searchDecks => 'କେରୀ ସନ୍ଧାନ କରିବା';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'ବନ୍ଦ କରନ୍ତୁ';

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
  String get addReminder => 'ସ୍ମାରକ ଯୋଡ଼ିବା';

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
  String get addDeckReminder => 'ସ୍ମାରକ ଯୋଡ଼ିବା';

  @override
  String get addAllDecksReminder => 'ସ୍ମାରକ ଯୋଡ଼ିବା';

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
  String get checkDatabase => 'ଡାଟାବେସ୍ ଯାଞ୍ଚ';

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
  String get databaseCheckProgressTitle => 'ଡାଟାବେସ୍ ଯାଞ୍ଚ';

  @override
  String get databaseCheckStageIntegrity => 'ସଂଗ୍ରହ ଯାଞ୍ଚ କରୁଛି...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'ପତ୍ରଗୁଡ଼ିକ ଯାଞ୍ଚ କରୁଛି...';

  @override
  String get databaseCheckStageNotes => 'ନୋଟ୍ ଗୁଡ଼ିକ ଯାଞ୍ଚ କରୁଛି...';

  @override
  String get databaseCheckStageHistory => 'ଇତିବୃତ୍ତି ଯାଞ୍ଚ କରୁଅଛି...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt =>
      'ଡାଟାବେସ୍ ପୁନଃନିର୍ମାଣ ଏବଂ ଅପ୍ଟିମାଇଜ୍ ହୋଇଛି।';

  @override
  String get databaseCheckCorrupt =>
      'ସଂଗ୍ରହ ଫାଇଲ୍ ତ୍ରୁଟିଗ୍ରସ୍ତ। ଦୟାକରି ଏକ ସ୍ୱୟଂଚାଳିତ ବ୍ୟାକଅପ୍ ରୁ ପୁନରୁଦ୍ଧାର କରନ୍ତୁ।';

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
      other: '$countଟି ଅବୈଧ ପତ୍ର ଗୁଣଧର୍ମ ସ୍ଥିର ହୋଇଛି।',
      one: '$countଟିଏ ଅବୈଧ ପତ୍ର ଗୁଣଧର୍ମ ସ୍ଥିର ହୋଇଛି।',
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
      other: 'ନିଖୋଜ ନୋଟ୍ ସହିତ $countଟି ପତ୍ର ବିଲୋପ କରାଯାଇଛିି।',
      one: 'ନିଖୋଜ ନୋଟ୍ ସହିତ $countଟିଏ ପତ୍ର ବିଲୋପ କରାଯାଇଛିି।',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countଟି ନିଖୋଜ ଡେକ୍ ସ୍ଥିର ହୋଇଛି।',
      one: '$countଟିଏ ନିଖୋଜ ଡେକ୍ ସ୍ଥିର ହୋଇଛି।',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ଭୁଲ୍ କ୍ଷେତ୍ର ଗଣନା ସହିତ $countଟି ନୋଟ୍ ସ୍ଥିର ହୋଇଛି।',
      one: 'ଭୁଲ୍ କ୍ଷେତ୍ର ଗଣନା ସହିତ $countଟିଏ ନୋଟ୍ ସ୍ଥିର ହୋଇଛି।',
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
      other: 'ନକଲି ଟେମ୍ପଲେଟ୍ ସହ $countଟି ପତ୍ର ବିଲୋପ ହୋଇଛି।',
      one: 'ନକଲି ଟେମ୍ପଲେଟ୍ ସହ $countଟିଏ ପତ୍ର ବିଲୋପ ହୋଇଛି।',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ନିଖୋଜ ଟେମ୍ପଲେଟ୍ ସହିତ $countଟି ପତ୍ର ବିଲୋପ କରାଯାଇଛି।',
      one: 'ନିଖୋଜ ଟେମ୍ପଲେଟ୍ ସହିତ $countଟିଏ ପତ୍ର ବିଲୋପ କରାଯାଇଛି।',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ଅବୈଧ ଗୁଣଧର୍ମ ସହ $countଟି ସମୀକ୍ଷା ଏଣ୍ଟ୍ରି ସ୍ଥିର ହୋଇଛି।',
      one: 'ଅବୈଧ ଗୁଣଧର୍ମ ସହ $countଟିଏ ସମୀକ୍ଷା ଏଣ୍ଟ୍ରି ସ୍ଥିର ହୋଇଛି।',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ଅବୈଧ UTF-8 ବର୍ଣ୍ଣ ସହିତ $countଟି ନୋଟ୍ ସ୍ଥିର ହୋଇଛି।',
      one: 'ଅବୈଧ UTF-8 ବର୍ଣ୍ଣ ସହିତ $countଟିଏ ନୋଟ୍ ସ୍ଥିର ହୋଇଛି।',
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
  String get statisticsDecks => 'ଡେକଗୁଡ଼ିକ';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'ଦୟାକରି ଡାଟାବେସ୍ ଯାଞ୍ଚ କ୍ରିୟା ବ୍ୟବହାର କରନ୍ତୁ, ତାପରେ ପୁନଃଚେଷ୍ଟା କରନ୍ତୁ।';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'ଅଧ୍ୟୟନ';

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
  String get newCards => 'ନୂଆ';

  @override
  String get learningCards => 'ଶିଖୁଛନ୍ତି';

  @override
  String get reviewCards => 'ବାକି';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'ଅଂଶିଦାରୀ କେରୀ ପାଆନ୍ତୁ';

  @override
  String get createDeck => 'ଡେକ୍ ସୃଷ୍ଟି କରନ୍ତୁ';

  @override
  String get createFilteredDeck => 'ଶୋଧିତ କେରୀ ସୃଷ୍ଟି କରିବା';

  @override
  String get create => 'ସୃଷ୍ଟି କରନ୍ତୁ';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'ନୂତନ ନାମ:';

  @override
  String get deckNameExists => 'A deck with this name already exists';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'ପ୍ରଥମେ ସର୍ବପୁରାତନ';

  @override
  String get filteredDeckOrderRandom => 'ଅନିୟମିତ';

  @override
  String get filteredDeckOrderIntervalsAscending => 'ବଢ଼ୁଥିବା ଅନ୍ତରାଳ';

  @override
  String get filteredDeckOrderIntervalsDescending => 'କମୁଥିବା ଅନ୍ତରାଳ';

  @override
  String get filteredDeckOrderLapses => 'ସବୁଠୁ ଅଧିକ ଲାପ୍ସ ହୋଇଥିବା';

  @override
  String get filteredDeckOrderAdded => 'ଯୋଡ଼ାଯିବା କ୍ରମାନୁସାରେ';

  @override
  String get filteredDeckOrderDue => 'ବାକି';

  @override
  String get filteredDeckOrderReverseAdded => 'ସର୍ବଶେଷରେ ଯୋଡ଼ା ଯାଇଥିବା ପ୍ରଥମେ';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'Retrievability ascending';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'Retrievability descending';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'ଆପେକ୍ଷିକ ଅତ୍ୟଧିକତା';

  @override
  String get filter => 'ଶୋଧନ କରନ୍ତୁ';

  @override
  String get search => 'ଖୋଜନ୍ତୁ';

  @override
  String get limitTo => 'ଏତିକିରେ ସୀମିତ ରଖ';

  @override
  String get cardsSelectedBy => 'ଏହି ଆଧାରରେ ପତ୍ରଗୁଡ଼ିକ ଚୟନ କରାଯାଏ';

  @override
  String get orderAdded => 'ଯୋଡ଼ାଯିବା କ୍ରମାନୁସାରେ';

  @override
  String get orderDue => 'ଧାର୍ଯ୍ୟ କ୍ରମାନୁସାରେ';

  @override
  String get orderRandom => 'ଅନିୟମିତ';

  @override
  String get enableSecondFilter => 'ଦ୍ୱିତୀୟ ଶୋଧକ ସକ୍ଷମ କରନ୍ତୁ';

  @override
  String get secondSearch => 'ଶୋଧକ 2';

  @override
  String get secondLimit => 'ଏତିକିରେ ସୀମିତ ରଖ';

  @override
  String get options => 'ଵିକଳ୍ପ';

  @override
  String get rescheduleCards => 'Reschedule cards based on answers';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'Create this deck even if empty';

  @override
  String get build => 'ନିର୍ମାଣ କରନ୍ତୁ';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'ନୋଟ୍ ଯୋଡ଼ନ୍ତୁ';

  @override
  String get browseCards => 'ପତ୍ରଗୁଡ଼ିକ ଖେଳାଇବା';

  @override
  String get rebuildFilteredDeck => 'ପୁନଃନିର୍ମାଣ';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'ଡେକ୍ ନାମ ବଦଳାନ୍ତୁ';

  @override
  String get createSubdeck => 'ଉପ-କେରୀ ସୃଷ୍ଟି କରିବା';

  @override
  String get deckOptions => 'ଡେକ୍ ବିକଳ୍ପଗୁଡ଼ିକ';

  @override
  String get deckOptionsNewLimit => 'ନୂତନ ପତ୍ର/ଦିନ';

  @override
  String get deckOptionsReviewLimit => 'ସର୍ବାଧିକ ସମୀକ୍ଷା/ଦିନ';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'ନୂତନ ପତ୍ର/ଦିନ';

  @override
  String get deckOptionsReviewDeckLimit => 'ସର୍ବାଧିକ ସମୀକ୍ଷା/ଦିନ';

  @override
  String get deckOptionsNewTodayLimit => 'ନୂତନ ପତ୍ର/ଦିନ';

  @override
  String get deckOptionsReviewTodayLimit => 'ସର୍ବାଧିକ ସମୀକ୍ଷା/ଦିନ';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'New cards ignore review limit';

  @override
  String get deckOptionsApplyAllParentLimits => 'Apply all parent limits';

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
  String get deckOptionsLearningStepsTitle => 'ଶିଖିବା ପାହୁଣ୍ଡ';

  @override
  String get deckOptionsLearningStepsDescription =>
      'Set the wait times for new cards while they are being learned. Use s for seconds, m for minutes, h for hours, and d for days.';

  @override
  String get deckOptionsLearningStepsRevert => 'Restore default learning steps';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'The graduating interval should be longer than the final learning step.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'ସ୍ନାତକୋତ୍ତର ଅନ୍ତରାଳ';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'ସହଜ ଅନ୍ତରାଳ';

  @override
  String get deckOptionsGraduatingIntervalRevert => 'Restore default interval';

  @override
  String get deckOptionsBurySiblingsTitle => 'ସ୍ଥଗିତ କରିବା';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'ସମାନ ନୋଟର ଅନ୍ୟ ପତ୍ରଗୁଡ଼ିକ (ଯଥା ଓଲଟା ପତ୍ର,\nସଂଲଗ୍ନ କ୍ଲୋଜ୍ ବିଲୋପ) ପରଦିନ ପର୍ଯ୍ୟନ୍ତ ବିଳମ୍ବ ହେବ କି ନାହିଁ।';

  @override
  String get deckOptionsBurySiblingsRevert => 'Restore default bury settings';

  @override
  String get deckOptionsBuryNew =>
      'ସମ୍ପୃକ୍ତ ନୂତନ ପତ୍ରଗୁଡ଼ିକୁ ତା\' ବାସିଦିନ ପର୍ଯ୍ୟନ୍ତ ସ୍ଥଗିତ କରନ୍ତୁ';

  @override
  String get deckOptionsBuryNewDescription =>
      'ସମ୍ପୃକ୍ତ ନୂତନ ପତ୍ରଗୁଡ଼ିକୁ ତା\' ବାସିଦିନ ପର୍ଯ୍ୟନ୍ତ ସ୍ଥଗିତ କରନ୍ତୁ';

  @override
  String get deckOptionsBuryReviews =>
      'ସମ୍ପୃକ୍ତ ସମୀକ୍ଷାଗୁଡ଼ିକୁ ତା\' ବାସିଦିନ ପର୍ଯ୍ୟନ୍ତ ସ୍ଥଗିତ କରନ୍ତୁ';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'ସମ୍ପୃକ୍ତ ସମୀକ୍ଷାଗୁଡ଼ିକୁ ତା\' ବାସିଦିନ ପର୍ଯ୍ୟନ୍ତ ସ୍ଥଗିତ କରନ୍ତୁ';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Bury interday learning siblings';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'Hide related cards in interday learning until the next day after studying a card.';

  @override
  String get deckOptionsAudioTitle => 'ଅଡ଼ିଓ';

  @override
  String get deckOptionsAudioRevert => 'Restore default audio settings';

  @override
  String get deckOptionsDisableAutoplay =>
      'ସ୍ୱୟଂଚାଳିତ ଭାବରେ ଅଡ଼ିଓ ଚଲାନ୍ତୁ ନାହିଁ';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'When enabled, Anki will not play audio automatically. It can be played manually by clicking/tapping on an audio icon, or by using the Replay action.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'ଉତ୍ତର ପୁନଃଚାଳନ କରିବା ସମୟରେ ପ୍ରଶ୍ନ ସ୍କିପ୍ କରନ୍ତୁ';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'ଏକ ପତ୍ରର ଉତ୍ତର ପାର୍ଶ୍ୱକୁ ଦେଖିବାବେଳେ ରିପ୍ଲେ କ୍ରିୟା ବ୍ୟବହୃତ ହେଲେ\nପ୍ରଶ୍ନ ଅଡ଼ିଓ ଅନ୍ତର୍ଭୁକ୍ତ ହେବା ଉଚିତ କି ନୁହେଁ।';

  @override
  String get deckOptionsTimerTitle => 'ଟାଇମର୍';

  @override
  String get deckOptionsTimerRevert => 'Restore default timer settings';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'ସର୍ବାଧିକ ଉତ୍ତର ସେକେଣ୍ଡ';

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
  String get deckOptionsShowAnswerTimer => 'ଉତ୍ତର ଟାଇମର୍ ଦେଖାନ୍ତୁ';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'ସମୀକ୍ଷା ସ୍କ୍ରିନରେ, ଏକ ଟାଇମର୍ ଦେଖାନ୍ତୁ ଯାହା ପ୍ରତ୍ୟେକ ପତ୍ର ସମୀକ୍ଷା କରିବାକୁ ଆପଣ\nନେଉଥିବା ସେକେଣ୍ଡର ସଂଖ୍ୟା ଗଣନା କରେ।';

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
  String get deckOptionsLapsesTitle => 'ଲାପ୍ସ ସଂଖ୍ୟା';

  @override
  String get deckOptionsRelearningSteps => 'Relearning steps';

  @override
  String get deckOptionsMinimumLapseInterval => 'ସର୍ବନିମ୍ନ ଅନ୍ତରାଳ';

  @override
  String get deckOptionsLeechThreshold => 'ଜୋକ (leech) ଦୁଆରସୀମା';

  @override
  String get deckOptionsLeechAction => 'ଜୋକ (leech) କାର୍ଯ୍ୟ';

  @override
  String get deckOptionsLeechSuspendCard => 'ପତ୍ର ନିଲମ୍ବିତ କରନ୍ତୁ';

  @override
  String get deckOptionsLeechTagOnly => 'କେବଳ ଟ୍ୟାଗ୍ କରନ୍ତୁ';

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
  String get deckOptionsNewCardOrderTitle => 'ସନ୍ନିବେଶ କ୍ରମ';

  @override
  String get deckOptionsNewCardOrderDue => 'କ୍ରମିକ (ପ୍ରଥମେ ପୁରାତନ ପତ୍ର)';

  @override
  String get deckOptionsNewCardOrderRandom => 'Random';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'Random insertion can conflict with the v3 scheduler. Sequential order is recommended.';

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
  String get deckOptionsFsrsPresetTab => 'Preset';

  @override
  String get deckOptionsFsrsThisDeckTab => 'ଏହି ତାସଖଣ୍ଡ';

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
      other: '$reviewsଟି ସମୀକ୍ଷା',
      one: '$reviewsଟିଏ ସମୀକ୍ଷା',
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
  String get deckOptionsFsrsHealthCheckRetry => 'ପୁନଃ ଚେଷ୍ଟା କରିବା';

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
  String get deckOptionsFsrsLegacyCancel => 'ବାତିଲ୍ କର';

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
  String get deckAutoAdvanceShowAnswer => 'ଉତ୍ତର ଦେଖାଅ';

  @override
  String get deckAutoAdvanceShowReminder => 'Show reminder';

  @override
  String get deckAutoAdvanceBuryCard => 'ପତ୍ର ସ୍ଥଗିତ କରନ୍ତୁ';

  @override
  String get deckAutoAdvanceAnswerAgain => 'Answer Again';

  @override
  String get deckAutoAdvanceAnswerGood => 'Answer Good';

  @override
  String get deckAutoAdvanceAnswerHard => 'Answer Hard';

  @override
  String get deckOptionsDiscardTitle => 'ପରିବର୍ତ୍ତନଗୁଡ଼ିକୁ ପରିତ୍ୟାଗ କରିବେ କି?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'ପରିତ୍ୟାଗ କରିବା';

  @override
  String get customStudy => 'କଷ୍ଟମ୍ ଅଧ୍ୟୟନ';

  @override
  String get exportDeck => 'କେରୀ ରପ୍ତାନି କରିବା';

  @override
  String get exportDialogTitle => 'କେରୀ ରପ୍ତାନି କରିବା';

  @override
  String get exportFormat => 'ରପ୍ତାନି ଫର୍ମାଟ୍';

  @override
  String get exportScope => 'ଡେକଗୁଡ଼ିକ';

  @override
  String get allDecks => 'ସମସ୍ତ ଡେକ୍';

  @override
  String get exportCollection => 'Anki ସଂଗ୍ରହ ପ୍ୟାକେଜ୍';

  @override
  String get exportApkg => 'Anki ଡେକ୍ ପ୍ୟାକେଜ୍';

  @override
  String get exportNotes => 'ସାଧା ପାଠ୍ୟରେ ନୋଟ୍';

  @override
  String get exportCards => 'ସାଧା ପାଠ୍ୟରେ ପତ୍ର';

  @override
  String get export => 'ରପ୍ତାନି';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'ଆମଦାନୀ';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'ଫାଇଲ୍ ଆମଦାନି କରୁଅଛି...';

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
  String get exportReadyTitle => 'ରପ୍ତାନି ପ୍ରସ୍ତୁତ ହୋଇଅଛି';

  @override
  String get exportSave => 'ସଞ୍ଚୟ';

  @override
  String get exportShare => 'ଅଂଶୀଦାର କରିବା';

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
  String get includeScheduling => 'କାର୍ଯ୍ୟସୁଚୀସୂଚନା ଅନ୍ତର୍ଭୁକ୍ତ କରନ୍ତୁ';

  @override
  String get includeDeckConfigs => 'Include deck configurations';

  @override
  String get includeMedia => 'Media ଅନ୍ତର୍ଭୂକ୍ତ କରନ୍ତୁ';

  @override
  String get includeLegacy => 'Support older Anki versions';

  @override
  String get includeHtml => 'HTML ଏବଂ media reference ଅନ୍ତର୍ଭୁକ୍ତ କରନ୍ତୁ';

  @override
  String get includeTags => 'ଟ୍ୟାଗ୍ ଅନ୍ତର୍ଭୁକ୍ତ କରନ୍ତୁ';

  @override
  String get includeDeckName => 'Include deck';

  @override
  String get includeNotetypeName => 'Include note type';

  @override
  String get includeGuid => 'Include GUID';

  @override
  String get unbury => 'ସ୍ଥଗିତରୁ ଫେରାଇ ଆଣ/ଅନିଲମ୍ବିତ କରନ୍ତୁ';

  @override
  String get createShortcut => 'ସର୍ଟ୍‌କଟ୍ ସୃଷ୍ଟି କରିବା';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'ଆପଣଙ୍କ ଗୃହସ୍କ୍ରୀନ୍ AnkiDroidକୁ ସର୍ଟ୍‌କଟ୍ ଯୋଡ଼ିବାର ଅନୁମତି ଦିଏ ନାହିଁ';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'ସର୍ଟ୍‌କଟ୍ ଯୋଡ଼ିବାରେ ତ୍ରୁଟି: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'ବର୍ଣ୍ଣନା ସମ୍ପାଦନା';

  @override
  String get deckDescriptionLabel => 'ବର୍ଣ୍ଣନା';

  @override
  String get deckDescriptionMarkdown => 'Format as Markdown';

  @override
  String get deckDescriptionSaved => 'ବର୍ଣ୍ଣନା ଅଦ୍ୟତନ କରାଗଲା';

  @override
  String get deckDescriptionDiscardTitle =>
      'ପରିବର୍ତ୍ତନଗୁଡ଼ିକୁ ପରିତ୍ୟାଗ କରିବେ କି?';

  @override
  String get deckDescriptionDiscardMessage =>
      'ପରିବର୍ତ୍ତନଗୁଡ଼ିକୁ ପରିତ୍ୟାଗ କରିବେ କି?';

  @override
  String get deckDescriptionDiscard => 'ପରିତ୍ୟାଗ କରିବା';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'ଡେକ୍ ବିଲୋପ କରନ୍ତୁ';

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
  String get browserSearchHint => 'ସନ୍ଧାନ';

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
  String get browserHistoryAllCards => 'ସବୁ ପତ୍ର';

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
  String get browserAllDecks => 'ପୁରା ସଂଗ୍ରହ';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'ଡେକଗୁଡ଼ିକ';

  @override
  String get browserFilterNoteTypes => 'ନୋଟ୍ ପ୍ରକାରଗୁଡ଼ିକ';

  @override
  String get browserFilterTags => 'ଟ୍ୟାଗ୍';

  @override
  String get browserFilterFlags => 'ପତାକା';

  @override
  String get browserFilterCardStates => 'ପତ୍ର ଅବସ୍ଥା';

  @override
  String get browserFilterFlagNone => 'ପତାକା ନାହିଁ';

  @override
  String get browserFilterFlagRed => 'ନାଲି';

  @override
  String get browserFilterFlagOrange => 'କମଳା';

  @override
  String get browserFilterFlagGreen => 'ସବୁଜ';

  @override
  String get browserFilterFlagBlue => 'ନୀଳ';

  @override
  String get browserFilterFlagPink => 'ଗୋଲାପୀ';

  @override
  String get browserFilterFlagTurquoise => 'ଫୀରୋଜା';

  @override
  String get browserFilterFlagPurple => 'ବାଇଗଣୀ';

  @override
  String get browserFilterCardStateNew => 'ନୂଆ';

  @override
  String get browserFilterCardStateLearning => 'ଶିଖୁଛନ୍ତି';

  @override
  String get browserFilterCardStateReview => 'ସମୀକ୍ଷା';

  @override
  String get browserFilterCardStateBuried => 'ସ୍ଥଗିତ ଅଛି';

  @override
  String get browserFilterCardStateSuspended => 'ନିଲମ୍ବିତ ଅଛି';

  @override
  String get browserSaveSearch => 'ସନ୍ଧାନ ସଂରକ୍ଷିତ କର';

  @override
  String get browserSavedSearches => 'ମୋ ସନ୍ଧାନଗୁଡ଼ିକ';

  @override
  String get browserSavedSearchName => 'ସାମ୍ପ୍ରତିକ ସନ୍ଧାନ ପାଇଁ ନାମ';

  @override
  String get browserSavedSearchDuplicate => 'ନାଁଟି ଵିଦ୍ୟମାନ ଅଛି';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'ପ୍ରଶ୍ନ';

  @override
  String get browserColumnAnswer => 'ଉତ୍ତର';

  @override
  String get browserColumnSortField => 'ସଜାଇବା କ୍ଷେତ୍ର';

  @override
  String get browserColumnDeck => 'ଡେକ୍';

  @override
  String get browserColumnTags => 'ଟ୍ୟାଗ୍';

  @override
  String get browserColumnCards => 'ପତ୍ର';

  @override
  String get browserColumnCardType => 'ପତ୍ର ପ୍ରକାର';

  @override
  String get browserColumnNoteType => 'ନୋଟ୍ ପ୍ରକାର';

  @override
  String get browserColumnDue => 'ବାକି';

  @override
  String get browserColumnEase => 'ସହଜତା';

  @override
  String get browserColumnAverageEase => 'ହାରାହାରି ସହଜତା';

  @override
  String get browserColumnCardModified => 'ପତ୍ର ସଂଶୋଧିତ';

  @override
  String get browserColumnCreated => 'ସୃଷ୍ଟି ହୋଇଛି';

  @override
  String get browserColumnNoteModified => 'ନୋଟ୍ ସଂଶୋଧିତ';

  @override
  String get browserColumnInterval => 'ଅନ୍ତରାଳ';

  @override
  String get browserColumnAverageInterval => 'ହାରାହାରି ଅନ୍ତରାଳ';

  @override
  String get browserColumnLapses => 'ଲାପ୍ସ ସଂଖ୍ୟା';

  @override
  String get browserColumnReviews => 'Reviews';

  @override
  String get browserColumnFsrsDifficulty => 'FSRS difficulty';

  @override
  String get browserColumnFsrsRetrievability => 'FSRS retrievability';

  @override
  String get browserColumnFsrsStability => 'FSRS stability';

  @override
  String get browserColumnOriginalPosition => 'ଅଵସ୍ଥିତି';

  @override
  String get browserDueFiltered => '(ଶୋଧିତ)';

  @override
  String get browserNew => 'ନୂଆ';

  @override
  String browserDueNew(int count) {
    return 'ନୂତନ #$count';
  }

  @override
  String get browserLearning => '(ଶିଖୁଛନ୍ତି)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount ସେକେଣ୍ଡ';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ସେକେଣ୍ଡ',
      one: '$count ସେକେଣ୍ଡ',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount ମିନିଟ୍';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ମିନିଟ୍',
      one: '$count ମିନିଟ୍',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount ଘଣ୍ଟା';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ଘଣ୍ଟା',
      one: '$count ଘଣ୍ଟା',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount ଦିନ';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ଦିନ',
      one: '$count ଦିନ',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMonth(String amount) {
    return '$amount ମାସ';
  }

  @override
  String browserTimespanMonths(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ମାସ',
      one: '$count ମାସ',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanYear(String amount) {
    return '$amount ବର୍ଷ';
  }

  @override
  String browserTimespanYears(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ବର୍ଷ',
      one: '$count ବର୍ଷ',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'ପତ୍ର/ନୋଟ୍ ଦେଖାଇବା ଟୋଗଲ୍ କରିବା';

  @override
  String get browserModeCards => 'ପତ୍ର';

  @override
  String get browserModeNotes => 'ନୋଟ୍';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'ଅଧ୍ୟୟନ';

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
  String get reviewerShowAnswer => 'ଉତ୍ତର ଦେଖାଅ';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'Record voice answer';

  @override
  String get reviewerStopVoiceRecording => 'Stop voice recording';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'ଚାଳନ କରିବା';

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
  String get reviewerAgain => 'ପୁଣି';

  @override
  String get reviewerHard => 'କଠିନ';

  @override
  String get reviewerGood => 'ଭଲ';

  @override
  String get reviewerEasy => 'ସହଜ';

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
  String get reviewerTimeboxTitle => 'ସମୟବାକ୍ସ ପହଞ୍ଚିଛି';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$repsଟି ପତ୍ର $duration‌ରେ ଅଧ୍ୟୟନ କଲେ',
      one: '$repsଟିଏ ପତ୍ର $duration‌ରେ ଅଧ୍ୟୟନ କଲେ',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes ମିନିଟ୍',
      one: '$minutes ମିନିଟ୍',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'ଜାରି ରଖନ୍ତୁ';

  @override
  String get reviewerTimeboxFinish => 'ସମାପ୍ତ';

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
  String get browserPreviewMark => 'ଚିହ୍ନ ଟୋଗଲ୍ କରନ୍ତୁ';

  @override
  String get browserPreviewFlag => 'ପତାକା';

  @override
  String get browserPreviewEdit => 'ନୋଟ୍ ସମ୍ପାଦନା';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'ପତାକା ନାହିଁ';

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
  String get browserPreviewPrevious => 'ପଛ';

  @override
  String get browserPreviewNext => 'ପରବର୍ତ୍ତୀ';

  @override
  String get browserPreviewShowAnswer => 'ଉତ୍ତର ଦେଖାଅ';

  @override
  String get browserPreviewBackSideOnly => 'Show answers only';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$total ର $current';
  }

  @override
  String get browserPreview => 'ପୂର୍ଵାଵଲୋକନ';

  @override
  String get browserEdit => 'ସମ୍ପାଦନା';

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
    return '$action ପୂର୍ବବତ୍ ହୋଇଛି';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return '$action ପୂର୍ବବତ୍ କରନ୍ତୁ';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '$action ପୁନଃକରଣ କରନ୍ତୁ';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action ପୂର୍ବବତ୍ ହୋଇଛି';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '$action ପୁନଃକରଣ କରନ୍ତୁ';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'ପୂର୍ଵଵତ୍';

  @override
  String get browserRedoBulkAction => 'ପୁନଃକରଣ';

  @override
  String get browserSuspend => 'ନିଲମ୍ବନ କରନ୍ତୁ';

  @override
  String get browserBury => 'ସ୍ଥଗିତ ରଖନ୍ତୁ';

  @override
  String get browserDelete => 'ଵିଲୋପ';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'ପ୍ରଦର୍ଶନ କ୍ରମ ପରିବର୍ତ୍ତନ କରନ୍ତୁ';

  @override
  String get browserSortNoOrdering => 'No sorting';

  @override
  String get browserSortActiveSection => 'ସକ୍ରିୟ';

  @override
  String get browserSortOtherSection => 'ଉପଲବ୍ଧ';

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
  String get noteEditorTitle => 'ନୋଟ୍ ସମ୍ପାଦନା';

  @override
  String get noteEditorAddTitle => 'ନୋଟ୍ ଯୋଡ଼ିବା';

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
  String get noteEditorSaving => 'ନୋଟ୍ ସଂରକ୍ଷିତ କରାଯାଉଛି';

  @override
  String get noteEditorSaved => 'Saved';

  @override
  String get noteEditorManageTypes => 'ନୋଟ୍ ପ୍ରକାରଗୁଡ଼ିକର ପରିଚାଳନା';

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
  String get noteEditorTags => 'ଟ୍ୟାଗ୍';

  @override
  String get noteEditorEditTags => 'ଟ୍ୟାଗ୍ ସମ୍ପାଦନା';

  @override
  String get noteEditorAddTag => 'ଟ୍ୟାଗ୍ ଯୋଡ଼ିବା';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'This tag already exists';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'ଟ୍ୟାଗ୍ ଶୋଧନ';

  @override
  String get noteEditorDeck => 'ଡେକ୍';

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
  String get noteEditorChooseDeck => 'Choose deck';

  @override
  String get noteEditorFilterDecks => 'କେରୀ ସନ୍ଧାନ କରିବା';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'ପ୍ରଥମ କ୍ଷେତ୍ର ଖାଲି ଅଛି।';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'ଯୋଡ଼ିବାରେ ଅସମର୍ଥ। ହୁଏତ ଆପଣ କୌଣସି ଅନ୍ତର୍ଦ୍ଧାନ ଯୋଡ଼ି ନାହାଁନ୍ତି, କିମ୍ବା ପ୍ରଥମ କ୍ଷେତ୍ର ଖାଲି ଅଛି।';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'କ୍ଲୋଜ ବିଲୋପ କେବଳ କ୍ଲୋଜ ନୋଟ ପ୍ରକାରରେ ହିଁ କାମ କରେ';

  @override
  String get noteEditorFieldNotCloze =>
      'କ୍ଲୋଜ୍ ବିଲୋପ କେବଳ ସେହି କ୍ଷେତ୍ରରେ ବ୍ୟବହୃତ ହୋଇପାରିବ ଯାହା \'cloze:\' ଫିଲ୍ଟର୍ ବ୍ୟବହାର କରେ। ଏହା ସାଧାରଣତଃ ପ୍ରଥମ କ୍ଷେତ୍ର ଅଟେ।';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'ହେଲା';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'କେରୀ ଵିଲୋପ ଚାଲିଛି…';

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
  String get undoDeckDeletion => 'ପୂର୍ଵଵତ୍';

  @override
  String get redoDeckDeletion => 'ପୁନଃକରଣ';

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
  String get undoDeckUnbury => 'ପୂର୍ଵଵତ୍';

  @override
  String get redoDeckUnbury => 'ପୁନଃକରଣ';

  @override
  String get customStudyCardStateOrTag =>
      'ପତ୍ର ଅବସ୍ଥା କିମ୍ବା ଟ୍ୟାଗ୍ ଅନୁଯାୟୀ ଅଧ୍ୟୟନ କରନ୍ତୁ';

  @override
  String get customStudyNewCardsOnly => 'କେବଳ ନୂତନ ପତ୍ରଗୁଡ଼ିକ';

  @override
  String get customStudyDueCardsOnly => 'କେବଳ ବଳକା ପତ୍ର';

  @override
  String get customStudyReviewCardsRandom =>
      'ସମସ୍ତ ସମୀକ୍ଷା ପତ୍ରଗୁଡ଼ିକ ଅନିୟମିତ କ୍ରମରେ';

  @override
  String get customStudyAllCardsRandom =>
      'ସମସ୍ତ ପତ୍ର ଅନିୟମିତ କ୍ରମରେ (ପୁନଃନିର୍ଦ୍ଧାରଣ କରନ୍ତୁ ନାହିଁ)';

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
  String get reviewAhead => 'ପୂର୍ବରୁ ସମୀକ୍ଷା କରନ୍ତୁ';

  @override
  String get reviewAheadDays => 'ଏହି ଅବଧି ପୂର୍ବରୁ ସମୀକ୍ଷା କରନ୍ତୁ:';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'ଭୁଲିଯାଇଥିବା ପତ୍ରଗୁଡ଼ିକୁ ସମୀକ୍ଷା କରନ୍ତୁ';

  @override
  String get forgottenCardsDays =>
      'ଶେଷରେ ଭୁଲିଯାଇଥିବା ପତ୍ରଗୁଡ଼ିକର ସମୀକ୍ଷା କରନ୍ତୁ';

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
  String get previewNewCards => 'ନୂତନ ପତ୍ରଗୁଡ଼ିକୁ ପୂର୍ବାବଲୋକନ କରନ୍ତୁ';

  @override
  String get previewNewCardsDays =>
      'ଯୋଡ଼ା ଯାଇଥିବା ନୂତନ ପତ୍ରଗୁଡ଼ିକର ଶେଷରେ ପୂର୍ବାବଲୋକନ କରନ୍ତୁ';

  @override
  String get increaseTodaysNewLimit => 'ଆଜିର ନୂତନ ପତ୍ର ସୀମା ବୃଦ୍ଧି କରନ୍ତୁ';

  @override
  String get increaseTodaysReviewLimit =>
      'ଆଜିର ପତ୍ର ସମୀକ୍ଷା ସୀମା ବୃଦ୍ଧି କରନ୍ତୁ';

  @override
  String availableNewCards(String countString) {
    return 'ଉପଲବ୍ଧ ନୂଆ ପତ୍ର: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'ଉପଲବ୍ଧ ସମୀକ୍ଷା ପତ୍ର: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count in subdecks)';
  }

  @override
  String get ok => 'ଠିକ୍ ଅଛି';

  @override
  String get deckPickerOk => 'ଠିକ୍ ଅଛି';

  @override
  String get customStudyNoCards =>
      'ଆପଣ ପ୍ରଦାନ କରିଥିବା ମାନଦଣ୍ଡ ସହ କୌଣସି ପତ୍ର ମେଳ ଖାଉ ନାହିଁ।';

  @override
  String get day => 'ଦିନ';

  @override
  String get days => 'ଦିନ';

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
  String get fsrsSimulatorMaxInterval => 'ସର୍ବାଧିକ ଅନ୍ତରାଳ';

  @override
  String get fsrsSimulatorIgnoreReviewLimit => 'New cards ignore review limit';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspend leeches';

  @override
  String get fsrsSimulatorLeechThreshold => 'ଜୋକ (leech) ଦୁଆରସୀମା';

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
  String get fsrsSimulatorReviewOrder => 'Review order';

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
  String get fsrsReviewOrderDay => 'Due date';

  @override
  String get fsrsReviewOrderDayThenDeck => 'Due date, then deck';

  @override
  String get fsrsReviewOrderDeckThenDay => 'Deck, then due date';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'ଆରୋହଣ ଅନ୍ତରାଳ';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'ଅବରୋହଣ ଅନ୍ତରାଳ';

  @override
  String get fsrsReviewOrderEaseAscending => 'ଆରୋହଣ ସହଜତା';

  @override
  String get fsrsReviewOrderEaseDescending => 'ଅବରୋହଣ ସହଜତା';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'Retrievability, lowest first';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'Retrievability, highest first';

  @override
  String get fsrsReviewOrderRandom => 'Random';

  @override
  String get deckOptionsDisplayOrderTitle => 'ପ୍ରଦର୍ଶନ କ୍ରମ';

  @override
  String get deckOptionsNewGatherPriority => 'New card gather order';

  @override
  String get deckOptionsGatherDeck => 'ଡେକ୍';

  @override
  String get deckOptionsGatherDeckThenRandomNotes => 'Deck, then random notes';

  @override
  String get deckOptionsGatherLowestPosition => 'ଆରୋହଣ ପୋଜିସନ୍';

  @override
  String get deckOptionsGatherHighestPosition => 'ଅବରୋହଣ ପୋଜିସନ୍';

  @override
  String get deckOptionsGatherRandomNotes => 'Random notes';

  @override
  String get deckOptionsGatherRandomCards => 'Random cards';

  @override
  String get deckOptionsNewCardSortOrder => 'ନୂତନ ପତ୍ର ସଜାଇବା କ୍ରମ';

  @override
  String get deckOptionsSortTemplateThenGather => 'ପତ୍ର ଟେମ୍ପଲେଟ୍';

  @override
  String get deckOptionsSortGather => 'Order gathered';

  @override
  String get deckOptionsSortTemplateThenRandom => 'Card type, then random';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'Random note, then card type';

  @override
  String get deckOptionsSortRandom => 'Random';

  @override
  String get deckOptionsNewReviewMix => 'ନୂତନ/ସମୀକ୍ଷା କ୍ରମ';

  @override
  String get deckOptionsInterdayLearningMix => 'Interday learning/review order';

  @override
  String get deckOptionsMixWithReviews => 'ସମୀକ୍ଷାଗୁଡ଼ିକ ସହ ମିଶ୍ରଣ କରନ୍ତୁ';

  @override
  String get deckOptionsMixAfterReviews => 'ସମୀକ୍ଷା ପରେ ଦେଖାନ୍ତୁ';

  @override
  String get deckOptionsMixBeforeReviews => 'ସମୀକ୍ଷା ପୂର୍ବରୁ ଦେଖାନ୍ତୁ';

  @override
  String get deckOptionsReviewOrder => 'Review sort order';

  @override
  String get deckOptionsReviewDueDateThenRandom => 'Due date, then random';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'Due date, then deck';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'Deck, then due date';

  @override
  String get deckOptionsReviewIntervalsAscending => 'ଆରୋହଣ ଅନ୍ତରାଳ';

  @override
  String get deckOptionsReviewIntervalsDescending => 'ଅବରୋହଣ ଅନ୍ତରାଳ';

  @override
  String get deckOptionsReviewEaseAscending => 'ଆରୋହଣ ସହଜତା';

  @override
  String get deckOptionsReviewEaseDescending => 'ଅବରୋହଣ ସହଜତା';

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
  String get deckOptionsReviewRelativeOverdueness => 'ଆପେକ୍ଷିକ ଅତ୍ୟଧିକତା';

  @override
  String get deckOptionsReviewRandom => 'Random';

  @override
  String get deckOptionsReviewAdded => 'ଯୋଡ଼ାଯିବା କ୍ରମାନୁସାରେ';

  @override
  String get deckOptionsReviewReverseAdded => 'ସର୍ବଶେଷରେ ଯୋଡ଼ା ଯାଇଥିବା ପ୍ରଥମେ';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'ଵିକଶିତ';

  @override
  String get deckOptionsAdvancedRevert => 'Restore default advanced setting';

  @override
  String get deckOptionsCustomScheduling => 'Custom scheduling';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'ସମଗ୍ର ସଂଗ୍ରହକୁ ପ୍ରଭାବିତ କରେ। ଆପଣଙ୍କ ନିଜ ଦାୟିତ୍ୱରେ ବ୍ୟବହାର କରନ୍ତୁ!';

  @override
  String get deckOptionsMaximumInterval => 'ସର୍ବାଧିକ ଅନ୍ତରାଳ';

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
      'The maximum number of days a review card will wait. When reviews have reached the limit, `Hard`, `Good` and `Easy` will all give the same delay. The shorter you set this, the greater your workload will be.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'A maximum interval less than 6 months is not recommended.';

  @override
  String get deckOptionsStartingEase => 'ପ୍ରାରମ୍ଭିକ ସହଜତା';

  @override
  String get deckOptionsStartingEaseDescription =>
      'ସେହି ଗୁଣକ ଯାହା ସହିତ ନୂତନ ପତ୍ର ଆରମ୍ଭ ହୁଏ। ଡିଫଲ୍ଟ ଭାବରେ, ଏକ ନୂଆରେ ଶିଖିଥିବା ପତ୍ରରେ `ଭଲ` ବଟନ୍\nପରବର୍ତ୍ତୀ ସମୀକ୍ଷାକୁ ପୂର୍ବ ବିଳମ୍ବର 2.5 ଗୁଣ ବିଳମ୍ବ କରିବ।';

  @override
  String get deckOptionsEasyBonus => 'Easy bonus';

  @override
  String get deckOptionsEasyBonusDescription =>
      'ଏକ ଅତିରିକ୍ତ ଗୁଣକ ଯାହା ଏକ ସମୀକ୍ଷା ପତ୍ରର ଅନ୍ତରାଳରେ ପ୍ରୟୋଗ କରାଯାଏ ଯେତେବେଳେ ଆପଣ ଏହାକୁ\n`ସହଜ` ବୋଲି ମୂଲ୍ୟାଙ୍କନ କରନ୍ତି।';

  @override
  String get deckOptionsIntervalModifier => 'ଅନ୍ତରାଳ ସଂଶୋଧକ';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'ଏହି ଗୁଣକ ସମସ୍ତ ସମୀକ୍ଷାରେ ପ୍ରୟୋଗ କରାଯାଏ, ଏବଂ Ankiକୁ ନିଜର ନିର୍ଦ୍ଧାରଣରେ ଅଧିକ ରକ୍ଷଣଶୀଳ କିମ୍ବା ଆକ୍ରମଣାତ୍ମକ କରିବା ପାଇଁ\nସାମାନ୍ୟ ଆଡଜଷ୍ଟମେଣ୍ଟ ବ୍ୟବହାର କରାଯାଇପାରିବ। ଏହି ବିକଳ୍ପ ପରିବର୍ତ୍ତନ କରିବା ପୂର୍ବରୁ ଦୟାକରି\nମାନୁଆଲ୍ ଦେଖନ୍ତୁ।';

  @override
  String get deckOptionsHardInterval => 'କଠିନ ଅନ୍ତରାଳ';

  @override
  String get deckOptionsHardIntervalDescription =>
      '`କଠିନ` ଉତ୍ତର ଦେବା ମାତ୍ରେ ଏକ ସମୀକ୍ଷା ଅନ୍ତରାଳରେ ପ୍ରୟୋଗ କରାଯାଉଥିବା ଗୁଣକ।';

  @override
  String get deckOptionsNewInterval => 'ନୂତନ ଅନ୍ତରାଳ';

  @override
  String get deckOptionsNewIntervalDescription =>
      '`ପୁଣି` ଉତ୍ତର ଦେବା ମାତ୍ରେ ଏକ ସମୀକ୍ଷା ଅନ୍ତରାଳରେ ପ୍ରୟୋଗ କରାଯାଉଥିବା ଗୁଣକ।';

  @override
  String get noteEditorSave => 'ସଞ୍ଚୟ';

  @override
  String get noteEditorCancel => 'ବାତିଲ୍ କରିବା';

  @override
  String get noteEditorAdd => 'Add';

  @override
  String get noteEditorDone => 'ନିଶ୍ଚିତ କରିବା';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'ପତ୍ର';

  @override
  String get cardInfoCardId => 'ପତ୍ର ID';

  @override
  String get cardInfoNoteId => 'ନୋଟ୍ ID';

  @override
  String get cardInfoDeck => 'ଡେକ୍';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'ଅନ୍ତରାଳ';

  @override
  String get cardInfoReviews => 'Reviews';

  @override
  String get cardInfoLapses => 'ଲାପ୍ସ';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'ଟ୍ୟାଗ୍';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'ଯୋଗ କରାଯାଇଛି';

  @override
  String get cardInfoFirstReview => 'ପ୍ରଥମ ସମୀକ୍ଷା';

  @override
  String get cardInfoLatestReview => 'ସର୍ବଶେଷ ସମୀକ୍ଷା';

  @override
  String get cardInfoDueDate => 'ଧାର୍ଯ୍ୟ ତାରିଖ';

  @override
  String get cardInfoStatsInterval => 'ଅନ୍ତରାଳ';

  @override
  String get cardInfoEase => 'ସହଜତା';

  @override
  String get cardInfoStatsReviews => 'ସମୀକ୍ଷା';

  @override
  String get cardInfoStatsLapses => 'ଲାପ୍ସ';

  @override
  String get cardInfoAverageTime => 'ହାରାହାରି ଉତ୍ତର ସମୟ';

  @override
  String get cardInfoTotalTime => 'ମୋଟ ସମୟ';

  @override
  String get cardInfoStatsType => 'ପତ୍ର ପ୍ରକାର';

  @override
  String get cardInfoNotetype => 'ନୋଟ୍ ପ୍ରକାର';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'ମୂଲ୍ୟାୟନ';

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
  String get mediaCheck => 'ମିଡ଼ିଆ ଯାଞ୍ଚ';

  @override
  String get mediaCheckLoading => 'ମିଡ଼ିଆ ଯାଞ୍ଚ ଚାଲିଛି…';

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
  String get mediaCheckDeleteUnused => 'ଅବ୍ୟବହୃତ ବିଲୋପ କରନ୍ତୁ';

  @override
  String get mediaCheckConfirmTrash => 'ଅବ୍ୟବହୃତ ମିଡ଼ିଆ ବିଲୋପ କରିବେ କି?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'ବିଲୋପ ହୋଇଥିବା ପୁନରୁଦ୍ଧାର କରନ୍ତୁ';

  @override
  String get mediaCheckEmptyTrash => 'ଆବର୍ଜନା ଖାଲି କରନ୍ତୁ';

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
  String get mediaCheckRetry => 'ମିଡ଼ିଆ ଯାଞ୍ଚ';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'ଆଜି';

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
  String get statisticsEaseGraph => 'ଉତ୍ତର ବଟନ୍';

  @override
  String get statisticsDifficultyGraph => 'Difficulty';

  @override
  String get statisticsRetrievabilityGraph => 'Retrievability';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'Stability';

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
  String get statisticsGraphBacklog => 'ବ୍ୟାକ୍‍‌ଲଗ୍';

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
  String get statisticsTypeLearning => 'ଶିଖୁଛନ୍ତି';

  @override
  String get statisticsTypeRelearning => 'ପୁନଃ ଶିକ୍ଷାଧିନ';

  @override
  String get statisticsTypeYoung => 'ଯୁବ';

  @override
  String get statisticsTypeMature => 'ପରିପକ୍ୱ';

  @override
  String get statisticsTypeFiltered => 'ଶୋଧିତ';

  @override
  String get statisticsHoursTotal => 'ମୋଟ';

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
  String get statisticsSavePdf => 'PDF ସଂରକ୍ଷଣ କରନ୍ତୁ';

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
  String get statisticsPrintAverage => 'ହାରାହାରି';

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
  String get statisticsPrintYes => 'ହଁ';

  @override
  String get statisticsPrintNo => 'ନା';

  @override
  String get emptyCardsTitle => 'ଖାଲି ପତ୍ରଗୁଡ଼ିକ';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'କୌଣସି ଖାଲି ପତ୍ର ନାହିଁ।';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'ଖାଲି ପତ୍ରଗୁଡ଼ିକୁ ଅପସାରଣ କରନ୍ତୁ';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'ଅପସାରଣ କରୁଅଛି...';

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
