// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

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
  String get reviewerBack => '뒤로가기';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => '시작하기';

  @override
  String get tryAgain => 'Try again';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => '컬렉션 열리지 않음';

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
  String get collectionDefaultDeck => '기본';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'Basic (and reversed card)';

  @override
  String get collectionBasicOptionalReversed =>
      'Basic (optional reversed card)';

  @override
  String get collectionCloze => 'Cloze';

  @override
  String get collectionFront => 'Front';

  @override
  String get collectionBack => '뒷면';

  @override
  String get collectionAddReverse => 'Add Reverse';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'Back Extra';

  @override
  String get collectionComments => 'Comments';

  @override
  String get collectionCardOne => '카드 1';

  @override
  String get collectionCardTwo => '카드 2';

  @override
  String get collectionImageOcclusion => 'Image Occlusion';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => '이미지';

  @override
  String get collectionHeader => '머릿글';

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
  String get preferencesTitle => '환경 설정';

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
  String get preferencesGeneral => '일반';

  @override
  String get preferencesTheme => '테마';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => '라이트';

  @override
  String get preferencesThemeDark => '다크';

  @override
  String get preferencesLanguage => '언어';

  @override
  String get preferencesLanguageSystem => '시스템 언어설정';

  @override
  String get preferencesAccessibility => '접근성';

  @override
  String get preferencesBrowser => '카드 탐색기';

  @override
  String get preferencesBrowserFontSize => '카드 탐색기 글꼴 크기 조정';

  @override
  String get preferencesShowBrowserMediaFilenames => '카드 탐색기에서 파일명 보기';

  @override
  String get preferencesControls => '컨트롤';

  @override
  String get preferencesGestures => '제스처 사용하기';

  @override
  String get preferencesGesturesSummary => '응답 및 카드 편집 등의 작업에 제스쳐 할당';

  @override
  String get preferencesReviewer => '학습 화면';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => '답변 버튼 표시';

  @override
  String get preferencesHideHardAndEasy => '\'어려움\', \'쉬움\' 버튼 숨기기';

  @override
  String get preferencesCenterVertically => '가운데 정렬';

  @override
  String get preferencesAnswerButtonPosition => '답변 버튼 위치';

  @override
  String get preferencesPositionTop => '상단';

  @override
  String get preferencesPositionBottom => '하단';

  @override
  String get preferencesPositionHidden => '없음';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '9점 터치';

  @override
  String get preferencesCornerGesturesSummary => '화면 모서리의 터치 제스쳐 허용';

  @override
  String get preferencesSwipeSensitivity => '밀기 동작 민감도';

  @override
  String get preferencesDoubleTapTimeout => '더블 탭 인식 간격';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => '프로필';

  @override
  String get switchProfileTitle => 'Switch profile';

  @override
  String get addProfile => '프로필 추가';

  @override
  String get profileName => '프로필 이름';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => '추가';

  @override
  String get deckPickerAdd => '추가';

  @override
  String get save => '저장';

  @override
  String get cardTemplateEditorTitle => '카드 유형';

  @override
  String get cardTemplate => '템플릿';

  @override
  String get cardTemplateFrontTab => '문제';

  @override
  String get cardTemplateBackTab => '정답';

  @override
  String get cardTemplateStylingTab => '스타일';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => '필드 삽입하기';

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
  String get cardTemplateQuestion => '앞면 서식';

  @override
  String get cardTemplateAnswer => '뒷면 서식';

  @override
  String get cardTemplateCss => '스타일';

  @override
  String get cardTemplateSaved => '변경 사항이 저장됨.';

  @override
  String get cardTemplateDiscardTitle => '변경 사항을 취소하시겠습니까?';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => '버리기';

  @override
  String get editCardTemplates => '카드 편집';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => '취소';

  @override
  String get deckPickerCancel => '취소';

  @override
  String get rename => '이름 바꾸기';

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
  String get close => '닫기';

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
  String get deckPickerTitle => '덱';

  @override
  String get deckPickerSyncAccount => '계정 동기화';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => '덱';

  @override
  String get searchDecks => '덱 검색하기';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => '닫기';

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
  String get addReminder => '리마인더 추가';

  @override
  String get editReminder => '복습 리마인더 편집';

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
  String get addDeckReminder => '리마인더 추가';

  @override
  String get addAllDecksReminder => '리마인더 추가';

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
  String get checkDatabase => '데이터베이스 확인';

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
  String get databaseCheckProgressTitle => '데이터베이스 확인';

  @override
  String get databaseCheckStageIntegrity => '컬렉션 확인 중...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => '카드 확인 중...';

  @override
  String get databaseCheckStageNotes => '노트 확인 중...';

  @override
  String get databaseCheckStageHistory => '기록 확인 중...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => '데이터베이스를 재구성하고 최적화했습니다.';

  @override
  String get databaseCheckCorrupt => '컬렉션 파일이 손상되었습니다. 자동으로 백업된 파일에서 복구하세요.';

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
    return '잘못된 설정을 가진 카드 $count개를 수정했습니다.';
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
    return '노트가 사라진 $count카드를 삭제했습니다.';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    return '누락된 덱 $count개를 고쳤습니다.';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '필드가 잘못된 노트 $count개를 삭제했습니다.',
      one: '필드가 잘못된 노트 $count개를 삭제했습니다.',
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
      other: '템플릿이 중복된 카드 $count개를 삭제했습니다.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    return '서식이 사라진 $count카드를 삭제했습니다.';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '잘못된 설정을 가진 복습 기록 $count개를 고쳤습니다.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '잘못된 utf-8 문자를 쓴 노트 $count개를 고쳤습니다.',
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
  String get statisticsDecks => '덱';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      '데이터베이스 확인 동작을 한 뒤에 다시 시도하시기 바랍니다.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => '학습';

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
  String get newCards => '신규';

  @override
  String get learningCards => '학습 카드';

  @override
  String get reviewCards => '예정';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => '공유된 덱 받기';

  @override
  String get createDeck => '덱 만들기';

  @override
  String get createFilteredDeck => '필터링된 덱 만들기';

  @override
  String get create => '만들기';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => '새 이름:';

  @override
  String get deckNameExists => '이름이 이미 존재합니다';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => '공부한 지 오래된 것부터';

  @override
  String get filteredDeckOrderRandom => '랜덤';

  @override
  String get filteredDeckOrderIntervalsAscending => '복습간격이 짧은 것부터';

  @override
  String get filteredDeckOrderIntervalsDescending => '복습간격이 긴 것부터';

  @override
  String get filteredDeckOrderLapses => '많이 틀린 순서대로';

  @override
  String get filteredDeckOrderAdded => '추가한 순서대로';

  @override
  String get filteredDeckOrderDue => '예정';

  @override
  String get filteredDeckOrderReverseAdded => '추가일자 내림차순';

  @override
  String get filteredDeckOrderRetrievabilityAscending => '오름차순 검색 가능성';

  @override
  String get filteredDeckOrderRetrievabilityDescending => '내림차순 검색 가능성';

  @override
  String get filteredDeckOrderRelativeOverdueness => '늦은 정도의 상대값';

  @override
  String get filter => '필터';

  @override
  String get search => '찾기';

  @override
  String get limitTo => '개수 제한';

  @override
  String get cardsSelectedBy => '카드, 선택 기준';

  @override
  String get orderAdded => '추가한 순서대로';

  @override
  String get orderDue => '만기 순서대로';

  @override
  String get orderRandom => '랜덤';

  @override
  String get enableSecondFilter => '두번째 필터 활성화';

  @override
  String get secondSearch => '필터 2';

  @override
  String get secondLimit => '개수 제한';

  @override
  String get options => '설정';

  @override
  String get rescheduleCards => '덱에서의 답변을 기준으로 카드 일정 조정하기';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'Create this deck even if empty';

  @override
  String get build => '모으기';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => '노트 추가';

  @override
  String get browseCards => '카드 찾아보기';

  @override
  String get rebuildFilteredDeck => '다시 모으기';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => '덱 이름 변경';

  @override
  String get createSubdeck => '하위 덱 만들기';

  @override
  String get deckOptions => '덱 옵션';

  @override
  String get deckOptionsNewLimit => '새 카드/일';

  @override
  String get deckOptionsReviewLimit => '최대 복습량/일';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => '새 카드/일';

  @override
  String get deckOptionsReviewDeckLimit => '최대 복습량/일';

  @override
  String get deckOptionsNewTodayLimit => '새 카드/일';

  @override
  String get deckOptionsReviewTodayLimit => '최대 복습량/일';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit => '새로운 카드들은 리뷰 제한을 무시합니다.';

  @override
  String get deckOptionsApplyAllParentLimits => '위에서부터 제한이 시작됩니다.';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => '목표 기억률';

  @override
  String get deckOptionsIgnoreBeforeDate => '이전에 리뷰된 카드들을 무시하기';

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
  String get deckOptionsLearningStepsTitle => '학습 단계';

  @override
  String get deckOptionsLearningStepsDescription =>
      '여러 복습간격 사이에 공백을 넣어 입력하세요. 첫번째 복습간격은\n새 카드의 `다시` 버튼을 누를 때 사용되며 기본적으로 1분입니다.\n`알맞음` 버튼을 누르면 다음 단계로 진행되며 기본적으로 10분입니다.\n모든 단계를 통과하면 카드는 복습 카드가 되고\n다른 날에 나타날 것입니다. 복습간격은 일반적으로 분(\'1m\') 또는 일(\'2d\')이지만 시간(\'1h\') 및 초(\'30s\')도 지원됩니다.';

  @override
  String get deckOptionsLearningStepsRevert => '이 설정을 기본값으로 복원';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      '졸업 주기는 적어도 최종 학습 간격만큼은 되어야 합니다.';

  @override
  String get deckOptionsGraduatingIntervalGood => '졸업 복습간격';

  @override
  String get deckOptionsGraduatingIntervalEasy => '쉬움 복습간격';

  @override
  String get deckOptionsGraduatingIntervalRevert => '이 설정을 기본값으로 복원';

  @override
  String get deckOptionsBurySiblingsTitle => '미루기';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'When you study a card, related cards of these types can be hidden until the next day.';

  @override
  String get deckOptionsBurySiblingsRevert => '이 설정을 기본값으로 복원';

  @override
  String get deckOptionsBuryNew => '같은 노트에 있는 새 카드 미루기';

  @override
  String get deckOptionsBuryNewDescription => '연관된 새 카드를 다음날까지 미루기';

  @override
  String get deckOptionsBuryReviews => '같은 노트에 있는 복습카드 미루기';

  @override
  String get deckOptionsBuryReviewsDescription => '연관된 복습 카드를 다음날까지 미루기';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'Bury interday learning siblings';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      '주기가 하루 이상인 동일한 노트의 다른 `학습` 카드를\n다음 날까지 미룰지 여부를 나타냅니다.';

  @override
  String get deckOptionsAudioTitle => '오디오';

  @override
  String get deckOptionsAudioRevert => '이 설정을 기본값으로 복원';

  @override
  String get deckOptionsDisableAutoplay => '오디오 자동 재생 끄기';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      '활성화하면 Anki가 오디오를 자동으로 재생하지 않습니다.\n오디오 아이콘을 클릭/탭하거나 오디오 재생 동작으로 수동으로 재생할 수 있습니다.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying => '답변 재생할 때 질문 건너뛰기';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      '카드의 답을 확인하면서 재생 동작을 사용할 때 질문 오디오도 재생해야 하는지를 나타냅니다.';

  @override
  String get deckOptionsTimerTitle => '타이머';

  @override
  String get deckOptionsTimerRevert => '이 설정을 기본값으로 복원';

  @override
  String get deckOptionsMaximumAnswerSeconds => '답할 최대 시간';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      '한 카드를 학습할 때 주어진 최대 시간(초)입니다.\n잠시 쉬느라 응답하는 데 시간을 넘겼다면,\n소요 시간은 설정된 최대치로 기록됩니다.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'Anki는 각 질문이 짧을수록 리뷰 일정을 더 효율적으로 잡을 수 있습니다.';

  @override
  String get deckOptionsShowAnswerTimer => '답변 시간 표시';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      '학습할 때 각 카드마다 걸리는 시간(초)을 기록하는 타이머를 표시합니다.';

  @override
  String get deckOptionsStopTimerOnAnswer => '답할 때 타이머 정지하기';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      '답을 할 때 타이머를 정지시킬지 안 시킬지를 밝힙니다. 이것은 통계에 영향을 미치지 않습니다.';

  @override
  String get deckOptionsGoodIntervalAboveEasy => '쉬움 주기는 적어도 졸업 주기만큼은 되어야 합니다.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'With FSRS enabled, learning steps of one day or longer are not recommended.';

  @override
  String get deckOptionsLapsesTitle => '실패';

  @override
  String get deckOptionsRelearningSteps => '재학습 단계';

  @override
  String get deckOptionsMinimumLapseInterval => '최소 복습주기';

  @override
  String get deckOptionsLeechThreshold => 'Leech 기준';

  @override
  String get deckOptionsLeechAction => 'Leech 처리';

  @override
  String get deckOptionsLeechSuspendCard => '카드 일시중단';

  @override
  String get deckOptionsLeechTagOnly => '태그만 달기';

  @override
  String get deckOptionsLapseSettingsRevert => '이 설정을 기본값으로 복원';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'When FSRS is enabled, steps of 1 day or more are not recommended.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      '최소 반복 주기는 적어도 최종 복습 간격만큼은 되어야 합니다.';

  @override
  String get deckOptionsNewCardOrderTitle => '삽입 순서';

  @override
  String get deckOptionsNewCardOrderDue => '순차적 (오래된 카드부터)';

  @override
  String get deckOptionsNewCardOrderRandom => '랜덤';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'V3 스케줄러를 쓰신다면 설정을 순차적으로 유지하되,\n새로운 카드의 수집 순서를 조정하는 걸 추천합니다.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => '쉬어가는 요일';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => '월요일';

  @override
  String get deckOptionsEasyDayTuesday => '화요일';

  @override
  String get deckOptionsEasyDayWednesday => '수요일';

  @override
  String get deckOptionsEasyDayThursday => '목요일';

  @override
  String get deckOptionsEasyDayFriday => '금요일';

  @override
  String get deckOptionsEasyDaySaturday => '토요일';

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
  String get deckOptionsEasyDaySunday => '일요일';

  @override
  String get deckOptionsEasyDayMinimum => '최소';

  @override
  String get deckOptionsEasyDayReduced => '감소';

  @override
  String get deckOptionsEasyDayNormal => '보통';

  @override
  String get deckOptionsEasyDaysNoNormalWarning => '적어도 하루는 \'보통\'로 설정되어야 합니다.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'Changing Easy Days can affect existing review schedules. To update them now, enable FSRS rescheduling before you save.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => '사전 설정';

  @override
  String get deckOptionsFsrsThisDeckTab => '현재 덱';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => '모든 사전 설정을 최적화하기';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => '모든 사전 설정을 최적화하기';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'FSRS 인자를 최적화하기';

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
      other: '$reviews복습',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'FSRS 인자를 최적화하기';

  @override
  String get deckOptionsFsrsParameters => 'FSRS 인자';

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
      'FSRS 인자가 유효하지 않습니다. 기본값을 사용하려면 칸을 비워두세요.';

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
  String get deckOptionsFsrsHealthCheckRetry => '재시도하기';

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
  String get deckOptionsFsrsLegacyEvaluate => '평가';

  @override
  String get deckOptionsFsrsLegacyCancel => '취소';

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
  String get deckQuestionAction => '질문 동작(action)';

  @override
  String get deckAnswerAction => '답 동작';

  @override
  String get deckSecondsToShowQuestion => '질문을 보여줄 시간(초)';

  @override
  String get deckSecondsToShowAnswer => '답을 보여줄 시간(초)';

  @override
  String get deckWaitForAudio => '오디오 기다리기';

  @override
  String get deckAutoAdvanceShowAnswer => '정답 보기';

  @override
  String get deckAutoAdvanceShowReminder => '남은 시간 보이기';

  @override
  String get deckAutoAdvanceBuryCard => '카드 미루기';

  @override
  String get deckAutoAdvanceAnswerAgain => '답 다시';

  @override
  String get deckAutoAdvanceAnswerGood => '답 괜찮음';

  @override
  String get deckAutoAdvanceAnswerHard => '답 어려움';

  @override
  String get deckOptionsDiscardTitle => '변경 사항을 취소하시겠습니까?';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => '삭제하기';

  @override
  String get customStudy => '맞춤 스터디';

  @override
  String get exportDeck => '덱 내보내기';

  @override
  String get exportDialogTitle => '덱 내보내기';

  @override
  String get exportFormat => '내보내기 형식';

  @override
  String get exportScope => '덱';

  @override
  String get allDecks => '모든 덱';

  @override
  String get exportCollection => 'Anki 컬렉션 패키지';

  @override
  String get exportApkg => 'Anki 덱 패키지';

  @override
  String get exportNotes => '텍스트 파일로 된 노트';

  @override
  String get exportCards => '텍스트 파일로 된 카드';

  @override
  String get export => '내보내기';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => '가져오기';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => '파일 가져오는 중...';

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
  String get exportReadyTitle => '내보내기 준비 완료';

  @override
  String get exportSave => '저장';

  @override
  String get exportShare => '공유하기';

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
  String get includeScheduling => '복습 일정 포함';

  @override
  String get includeDeckConfigs => '덱 사전설정 포함';

  @override
  String get includeMedia => '미디어 포함';

  @override
  String get includeLegacy => '과거 Anki 버전도 지원 (느림/파일이 커짐)';

  @override
  String get includeHtml => 'HTML과 미디어 참조 포함';

  @override
  String get includeTags => '태그 포함';

  @override
  String get includeDeckName => '덱 이름 포함';

  @override
  String get includeNotetypeName => '노트유형 이름 포함';

  @override
  String get includeGuid => '고유ID 포함';

  @override
  String get unbury => '미루기/일시중단 해제';

  @override
  String get createShortcut => '바로가기 만들기';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported => '홈 화면에 AnkiDroid 바로 가기를 추가할 수 없습니다.';

  @override
  String deckShortcutRequestFailed(String error) {
    return '바로가기 생성 오류: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => '설명 편집';

  @override
  String get deckDescriptionLabel => '설명';

  @override
  String get deckDescriptionMarkdown => '마크다운 형식';

  @override
  String get deckDescriptionSaved => '설명이 업데이트되었습니다.';

  @override
  String get deckDescriptionDiscardTitle => '변경 사항을 취소하시겠습니까?';

  @override
  String get deckDescriptionDiscardMessage => '변경 사항을 취소하시겠습니까?';

  @override
  String get deckDescriptionDiscard => '삭제하기';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => '덱 제거';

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
  String get browserSearchHint => '검색하기';

  @override
  String get browserManageColumns => '열 관리';

  @override
  String get browserColumnOptions => '열 관리';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => '열 제외하기';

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
  String get browserHistoryAllCards => '모든 카드';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => '더보기';

  @override
  String get browserHistoryShowLess => '간략히 보기';

  @override
  String get browserHistoryClear => '기록 삭제하기';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => '전체 컬렉션';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => '덱';

  @override
  String get browserFilterNoteTypes => '노트 유형';

  @override
  String get browserFilterTags => '태그';

  @override
  String get browserFilterFlags => '플래그';

  @override
  String get browserFilterCardStates => '카드 상태';

  @override
  String get browserFilterFlagNone => '플래그 없음';

  @override
  String get browserFilterFlagRed => '빨강';

  @override
  String get browserFilterFlagOrange => '주황';

  @override
  String get browserFilterFlagGreen => '초록';

  @override
  String get browserFilterFlagBlue => '파랑';

  @override
  String get browserFilterFlagPink => '분홍';

  @override
  String get browserFilterFlagTurquoise => '청록';

  @override
  String get browserFilterFlagPurple => '보라';

  @override
  String get browserFilterCardStateNew => '신규';

  @override
  String get browserFilterCardStateLearning => '학습 카드';

  @override
  String get browserFilterCardStateReview => '복습';

  @override
  String get browserFilterCardStateBuried => '미뤄짐';

  @override
  String get browserFilterCardStateSuspended => '일시중단됨';

  @override
  String get browserSaveSearch => '검색어 저장하기';

  @override
  String get browserSavedSearches => '저장된 검색어';

  @override
  String get browserSavedSearchName => '현재 검색어 이름';

  @override
  String get browserSavedSearchDuplicate => '이름이 이미 존재합니다!';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => '문제';

  @override
  String get browserColumnAnswer => '정답';

  @override
  String get browserColumnSortField => '정렬 필드';

  @override
  String get browserColumnDeck => '덱';

  @override
  String get browserColumnTags => '태그';

  @override
  String get browserColumnCards => '카드';

  @override
  String get browserColumnCardType => '카드 유형';

  @override
  String get browserColumnNoteType => '노트 유형';

  @override
  String get browserColumnDue => '예정';

  @override
  String get browserColumnEase => 'ease';

  @override
  String get browserColumnAverageEase => '평균 ease';

  @override
  String get browserColumnCardModified => '카드 수정됨';

  @override
  String get browserColumnCreated => '생성날짜';

  @override
  String get browserColumnNoteModified => '노트 수정됨';

  @override
  String get browserColumnInterval => '복습간격';

  @override
  String get browserColumnAverageInterval => '평균 복습간격';

  @override
  String get browserColumnLapses => '실패';

  @override
  String get browserColumnReviews => '복습';

  @override
  String get browserColumnFsrsDifficulty => '난이도';

  @override
  String get browserColumnFsrsRetrievability => '검색 가능성';

  @override
  String get browserColumnFsrsStability => '안정성';

  @override
  String get browserColumnOriginalPosition => '위치';

  @override
  String get browserDueFiltered => '(필터됨)';

  @override
  String get browserNew => '신규';

  @override
  String browserDueNew(int count) {
    return '신규 카드 #$count';
  }

  @override
  String get browserLearning => '(학습중)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount second';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count초',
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
      other: '$count분',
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
      other: '$count시간',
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
      other: '$count일',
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
      other: '$count개월',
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
      other: '$count년',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => '카드/노트 전환';

  @override
  String get browserModeCards => '카드';

  @override
  String get browserModeNotes => '메모';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => '학습';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => '답변 시간 초과';

  @override
  String get reviewerAnswerReminder => '응답 시간 초과';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => '정답 보기';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => '녹음';

  @override
  String get reviewerStopVoiceRecording => '중지';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => '재생';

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
  String get reviewerAgain => '다시';

  @override
  String get reviewerHard => '어려움';

  @override
  String get reviewerGood => '알맞음';

  @override
  String get reviewerEasy => '쉬움';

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
  String get reviewerTimeboxTitle => '시간 상자에 도달했습니다';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps 카드가 $duration에 학습됨',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes분',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => '계속하기';

  @override
  String get reviewerTimeboxFinish => '완료';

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
  String get browserPreviewMark => 'Mark(*) 하기';

  @override
  String get browserPreviewFlag => '플래그';

  @override
  String get browserPreviewEdit => '노트 편집하기';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => '플래그 없음';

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
  String get browserPreviewPrevious => '뒤로가기';

  @override
  String get browserPreviewNext => '다음';

  @override
  String get browserPreviewShowAnswer => '정답 보기';

  @override
  String get browserPreviewBackSideOnly => '뒷면만 보이도록 전환';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$total 중 $current';
  }

  @override
  String get browserPreview => '미리보기';

  @override
  String get browserEdit => '편집';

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
    return '$action 취소 완료';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return '$action 취소';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return '$action 다시 실행';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return '$action 취소 완료';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return '$action 다시 실행';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => '실행 취소';

  @override
  String get browserRedoBulkAction => '다시 실행';

  @override
  String get browserSuspend => '일시중단';

  @override
  String get browserBury => '미루기';

  @override
  String get browserDelete => '삭제';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'Select all results';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => '표시 순서를 선택하세요';

  @override
  String get browserSortNoOrdering => '정렬 없음';

  @override
  String get browserSortActiveSection => '활성';

  @override
  String get browserSortOtherSection => '사용가능';

  @override
  String get browserSortUnavailableSection => '사용할 수 없음';

  @override
  String get browserSortUseField => '카드 내용을 정렬할 수 없습니다. 정렬 필드를 사용하세요.';

  @override
  String get browserSortCardsOnly => '카드 모드에서만 가능합니다';

  @override
  String get browserSortTextAscending => '오름차순(A-Z)';

  @override
  String get browserSortTextDescending => '내림차순(Z-A)';

  @override
  String get browserSortNumericAscending => '오름차순';

  @override
  String get browserSortNumericDescending => '내림차순';

  @override
  String get browserSortDateAscending => '오래된 순';

  @override
  String get browserSortDateDescending => '최신 순';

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
  String get noteEditorTitle => '노트 편집하기';

  @override
  String get noteEditorAddTitle => '노트 추가';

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
  String get noteEditorSaving => '노트 저장 중';

  @override
  String get noteEditorSaved => '노트가 저장되었습니다.';

  @override
  String get noteEditorManageTypes => '노트 유형 관리';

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
  String get noteEditorTags => '태그';

  @override
  String get noteEditorEditTags => '태그 수정';

  @override
  String get noteEditorAddTag => '태그 추가';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => '태그가 이미 존재합니다';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => '태그 필터링';

  @override
  String get noteEditorDeck => '덱';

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
  String get noteEditorNoteType => '노트유형';

  @override
  String get noteEditorChooseDeck => '덱 선택';

  @override
  String get noteEditorFilterDecks => '덱 검색하기';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => '첫번째 필드가 비어있습니다.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'Unable to add. Either you have not added any occlusions, or the first field is empty.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      '빈칸 뚫기는 오직 빈칸 노트 유형(Cloze)에서만 작동합니다.';

  @override
  String get noteEditorFieldNotCloze =>
      '빈칸뚫기는 \'cloze:\' 필터를 사용하는 필드 내에서만 가능합니다. 일반적으로는 첫번째 필드입니다.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => '완료';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => '카드 묶음 삭제 중…\n 잠시만 기다리세요.';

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
  String get undoDeckDeletion => '실행 취소';

  @override
  String get redoDeckDeletion => '다시 실행';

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
  String get undoDeckUnbury => '실행 취소';

  @override
  String get redoDeckUnbury => '다시 실행';

  @override
  String get customStudyCardStateOrTag => '카드 상태 또는 태그별로 공부하기';

  @override
  String get customStudyNewCardsOnly => '새 카드만';

  @override
  String get customStudyDueCardsOnly => '만기인 카드만';

  @override
  String get customStudyReviewCardsRandom => '모든 복습 카드를 무작위 순서로';

  @override
  String get customStudyAllCardsRandom => '무작위 순서의 모든 카드';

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
  String get reviewAhead => '앞당겨 복습하기';

  @override
  String get reviewAheadDays => '이 기간만큼 앞당겨 복습하기:';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => '잊어버린 카드 복습하기';

  @override
  String get forgottenCardsDays => '이 기간 전부터 현재까지 잊어버린 카드 복습하기:';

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
  String get previewNewCards => '새 카드 미리 보기';

  @override
  String get previewNewCardsDays => '이 기간 전부터 현재까지 추가한 새 카드 미리보기:';

  @override
  String get increaseTodaysNewLimit => '오늘의 새 카드 제한 늘리기';

  @override
  String get increaseTodaysReviewLimit => '오늘의 복습 카드 제한 늘리기';

  @override
  String availableNewCards(String countString) {
    return '사용 가능한 새로운 카드: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return '사용 가능한 복습 카드: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '(하위 덱에 $count개)';
  }

  @override
  String get ok => '확인';

  @override
  String get deckPickerOk => '확인';

  @override
  String get customStudyNoCards => '제시한 기준에 맞는 카드가 없습니다.';

  @override
  String get day => 'day';

  @override
  String get days => '일';

  @override
  String get fsrsSimulatorTitle => 'FSRS 시물레이터 (실험적 기능)';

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
  String get fsrsSimulatorDays => '시뮬레이션 할 기간';

  @override
  String get fsrsSimulatorExtraCards => 'Additional new cards';

  @override
  String get fsrsSimulatorDesiredRetention => '목표 기억률';

  @override
  String get fsrsSimulatorAdvanced => 'Advanced settings';

  @override
  String get fsrsSimulatorMaxInterval => '최대 복습주기';

  @override
  String get fsrsSimulatorIgnoreReviewLimit => '새로운 카드들은 리뷰 제한을 무시합니다.';

  @override
  String get fsrsSimulatorSuspendLeeches => 'Suspend leeches';

  @override
  String get fsrsSimulatorLeechThreshold => 'Leech 기준';

  @override
  String get fsrsSimulatorSmooth => 'Smooth graph';

  @override
  String get fsrsSimulatorEasyDays => '쉬어가는 요일';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => '시뮬레이션 하기';

  @override
  String get fsrsSimulatorClearLast => '시뮬레이션 초기화';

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
  String get fsrsSimulatorReviewOrder => '복습 정렬 순서';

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
  String get fsrsReviewOrderDay => '만기 후 랜덤';

  @override
  String get fsrsReviewOrderDayThenDeck => '만기 후 덱';

  @override
  String get fsrsReviewOrderDeckThenDay => '덱 후 만기';

  @override
  String get fsrsReviewOrderIntervalsAscending => '복습간격이 짧은 것부터';

  @override
  String get fsrsReviewOrderIntervalsDescending => '복습간격이 긴 것부터';

  @override
  String get fsrsReviewOrderEaseAscending => 'ease 오름차순';

  @override
  String get fsrsReviewOrderEaseDescending => 'ease 내림차순';

  @override
  String get fsrsReviewOrderRetrievabilityAscending => '오름차순 검색 가능성';

  @override
  String get fsrsReviewOrderRetrievabilityDescending => '내림차순 검색 가능성';

  @override
  String get fsrsReviewOrderRandom => '랜덤';

  @override
  String get deckOptionsDisplayOrderTitle => '표시 순서';

  @override
  String get deckOptionsNewGatherPriority => '새로운 카드의 수집 순서';

  @override
  String get deckOptionsGatherDeck => '덱';

  @override
  String get deckOptionsGatherDeckThenRandomNotes => '덱, 이후 무작위 노트들';

  @override
  String get deckOptionsGatherLowestPosition => '오름차순';

  @override
  String get deckOptionsGatherHighestPosition => '내림차순';

  @override
  String get deckOptionsGatherRandomNotes => '랜덤 노트';

  @override
  String get deckOptionsGatherRandomCards => '랜덤 카드';

  @override
  String get deckOptionsNewCardSortOrder => '새로운 카드의 정렬 순서';

  @override
  String get deckOptionsSortTemplateThenGather => '카드 유형';

  @override
  String get deckOptionsSortGather => '수집 순서';

  @override
  String get deckOptionsSortTemplateThenRandom => '카드 유형 후 랜덤';

  @override
  String get deckOptionsSortRandomNoteThenTemplate => '랜덤 노트 후 카드 유형';

  @override
  String get deckOptionsSortRandom => '랜덤';

  @override
  String get deckOptionsNewReviewMix => '새/복습 카드 순서';

  @override
  String get deckOptionsInterdayLearningMix => 'interday 학습카드/복습카드 순서';

  @override
  String get deckOptionsMixWithReviews => '복습 카드와 섞기';

  @override
  String get deckOptionsMixAfterReviews => '복습한 뒤에 표시';

  @override
  String get deckOptionsMixBeforeReviews => '복습하기 전에 표시';

  @override
  String get deckOptionsReviewOrder => '복습 정렬 순서';

  @override
  String get deckOptionsReviewDueDateThenRandom => '만기 후 랜덤';

  @override
  String get deckOptionsReviewDueDateThenDeck => '만기 후 덱';

  @override
  String get deckOptionsReviewDeckThenDueDate => '덱 후 만기';

  @override
  String get deckOptionsReviewIntervalsAscending => '복습간격이 짧은 것부터';

  @override
  String get deckOptionsReviewIntervalsDescending => '복습간격이 긴 것부터';

  @override
  String get deckOptionsReviewEaseAscending => 'ease 오름차순';

  @override
  String get deckOptionsReviewEaseDescending => 'ease 내림차순';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => '쉬운 카드 우선';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst => '어려운 카드 우선';

  @override
  String get deckOptionsReviewRetrievabilityAscending => '오름차순 검색 가능성';

  @override
  String get deckOptionsReviewRetrievabilityDescending => '내림차순 검색 가능성';

  @override
  String get deckOptionsReviewRelativeOverdueness => '늦은 정도의 상대값';

  @override
  String get deckOptionsReviewRandom => '랜덤';

  @override
  String get deckOptionsReviewAdded => '추가한 순서대로';

  @override
  String get deckOptionsReviewReverseAdded => '추가일자 내림차순';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => '고급 설정';

  @override
  String get deckOptionsAdvancedRevert => '이 설정을 기본값으로 복원';

  @override
  String get deckOptionsCustomScheduling => '사용자 정의 스케줄링';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      '컬렉션 전체에 영향을 미칩니다. 위험을 인지하고 사용하시기 바랍니다!';

  @override
  String get deckOptionsMaximumInterval => '최대 복습주기';

  @override
  String get deckOptionsHistoricalRetention => '기억률 추정';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'When some of your review history is missing, FSRS needs to fill in the gaps. By default, it will assume that when you did those old reviews, you remembered 90% of the material. If your old retention was appreciably higher or lower than 90%, adjusting this option will allow FSRS to better approximate the missing reviews.\n\nYour review history may be incomplete for two reasons:\n1. Because you\'re using the \'ignore cards reviewed before\' option.\n2. Because you previously deleted review logs to free up space, or imported material from a different SRS program.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      '복습카드가 기다릴 최대 일수입니다. 최대 복습주기에 다다르면\n`어려움`, `알맞음`, `쉬움` 어느 것이든 동일한 복습주기를 나타냅니다.\n짧게 설정할수록 공부량이 늘어납니다.';

  @override
  String get deckOptionsMaximumIntervalTooShort => '6개월보다 짧은 최대 간격은 권장되지 않습니다.';

  @override
  String get deckOptionsStartingEase => '초기 ease';

  @override
  String get deckOptionsStartingEaseDescription =>
      '새 카드가 처음에 가질 ease 값입니다. 기본적으로, 새로운 카드에 `알맞음`\n버튼을 누르면 다음 복습간격은 직전 복습간격의 2.5배가 됩니다.';

  @override
  String get deckOptionsEasyBonus => '쉬움 보너스';

  @override
  String get deckOptionsEasyBonusDescription =>
      '카드를 \'쉬움\'으로 평가할 때 복습 카드의 주기에 적용되는 추가적인 승수입니다.';

  @override
  String get deckOptionsIntervalModifier => '복습주기 조정값';

  @override
  String get deckOptionsIntervalModifierDescription =>
      '이 승수는 모든 학습에 적용되며, 조금씩 바꾸면 Anki의 일정이\n느슨하게 또는 빡빡하게 조정될 수 있습니다. 이 옵션을\n변경하기 전에 설명서를 참조하시기 바랍니다.';

  @override
  String get deckOptionsHardInterval => '어려움 복습간격';

  @override
  String get deckOptionsHardIntervalDescription =>
      '카드를 \'어려움\'으로 평가할 때 복습 카드의 주기에 적용되는 승수입니다.';

  @override
  String get deckOptionsNewInterval => '새 복습주기';

  @override
  String get deckOptionsNewIntervalDescription =>
      '카드를 \'다시\'로 평가할 때 복습 카드의 주기에 적용되는 승수입니다.';

  @override
  String get noteEditorSave => '저장';

  @override
  String get noteEditorCancel => '취소';

  @override
  String get noteEditorAdd => '추가';

  @override
  String get noteEditorDone => '확인';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => '카드';

  @override
  String get cardInfoCardId => '카드 ID';

  @override
  String get cardInfoNoteId => '노트 ID';

  @override
  String get cardInfoDeck => '덱';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => '복습간격';

  @override
  String get cardInfoReviews => '복습';

  @override
  String get cardInfoLapses => '실패';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => '태그';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => '추가됨';

  @override
  String get cardInfoFirstReview => '첫 복습';

  @override
  String get cardInfoLatestReview => '최근 복습';

  @override
  String get cardInfoDueDate => '만기';

  @override
  String get cardInfoStatsInterval => '복습간격';

  @override
  String get cardInfoEase => 'ease';

  @override
  String get cardInfoStatsReviews => '복습횟수';

  @override
  String get cardInfoStatsLapses => '실패';

  @override
  String get cardInfoAverageTime => '평균 답변 시간';

  @override
  String get cardInfoTotalTime => '전체 시간';

  @override
  String get cardInfoStatsType => '카드 유형';

  @override
  String get cardInfoNotetype => '노트 유형';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => '평가';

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
  String get mediaCheck => '미디어 검사';

  @override
  String get mediaCheckLoading => '미디어 점검 중…';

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
  String get mediaCheckDeleteUnused => 'Delete Unused';

  @override
  String get mediaCheckConfirmTrash => '사용되지 않는 미디어 파일을 지울까요?';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => '삭제 파일 복구';

  @override
  String get mediaCheckEmptyTrash => 'Empty Trash';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => '태그 없음';

  @override
  String get mediaCheckMissingTag => '찾을 수 없는 미디어';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => '미디어 검사';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => '오늘';

  @override
  String get statisticsYesterday => '어제';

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
  String get statisticsEaseGraph => '답변 버튼';

  @override
  String get statisticsDifficultyGraph => '난이도';

  @override
  String get statisticsRetrievabilityGraph => '검색 가능성';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => '안정성';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => '범위';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'Daily load';

  @override
  String get statisticsGraphBacklog => '기일 초과';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => '어제';

  @override
  String get statisticsPeriodWeek => '지난 주';

  @override
  String get statisticsPeriodMonth => '지난 달';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => '작년';

  @override
  String get statisticsPeriodAllTime => '전체';

  @override
  String get statisticsTypeLearning => '학습 카드';

  @override
  String get statisticsTypeRelearning => '재학습 카드';

  @override
  String get statisticsTypeYoung => '어린 카드';

  @override
  String get statisticsTypeMature => '성숙 카드';

  @override
  String get statisticsTypeFiltered => '필터링됨';

  @override
  String get statisticsHoursTotal => '전체';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'Passed';

  @override
  String get statisticsRetentionFailed => '실패';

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
  String get statisticsSavePdf => 'PDF로 저장';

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
  String get statisticsPrintAverage => '평균';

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
  String get statisticsPrintYes => '예';

  @override
  String get statisticsPrintNo => '아니요';

  @override
  String get emptyCardsTitle => '빈 카드';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => '빈 카드 없음.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => '빈 카드 삭제';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => '삭제 중...';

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
