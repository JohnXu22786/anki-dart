// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get displayImportInvalid => 'قيمة غير صالحة';

  @override
  String get displayImportDuplicate => 'إعداد مكرر';

  @override
  String get displayImportKeep => 'الاحتفاظ بالإعداد الحالي';

  @override
  String get noteMediaRecovery =>
      'تُحفظ الصور بشكل منفصل. إذا ألغيت التعديل، فتحقق من الملفات غير المستخدمة عبر فحص الوسائط قبل حذف أي ملف.';

  @override
  String get htmlPasteFailed =>
      'تعذّر لصق HTML. اسمح بالوصول إلى الحافظة وانسخ مصدر HTML يحتوي على صور محلية فقط بحجم لا يتجاوز 1 ميبيبايت.';

  @override
  String get displayUnknownKeys => 'إعدادات غير معروفة';

  @override
  String get displaySkippedKeys => 'غير صالحة أو مكررة أو مضبوطة مسبقًا';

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
  String get displayHeading => 'القراءة والعرض';

  @override
  String get displayCard => 'حجم نص البطاقة';

  @override
  String get displayImage => 'حجم الصورة';

  @override
  String get displayButtons => 'حجم أزرار الإجابة';

  @override
  String get displayAwake => 'إبقاء الشاشة مضاءة أثناء المراجعة';

  @override
  String get displayAwakeHelp =>
      'يسري هذا الخيار عند ظهور المراجعة فقط. قد تتجاوز إعدادات توفير الطاقة في الجهاز أو المتصفح هذا الخيار.';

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
  String get reviewerBack => 'السابق';

  @override
  String get welcomeTitle => 'Welcome to Anki';

  @override
  String get welcomeBody =>
      'Set up storage to create your first profile and begin using Anki.';

  @override
  String get setupAnki => 'ابدأ';

  @override
  String get tryAgain => 'إعادة المحاولة';

  @override
  String get storageSetupFailed => 'Storage setup failed';

  @override
  String get collectionOpenFailed => 'لم تُفتَح المجموعة';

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
  String get collectionDefaultDeck => 'افتراضية';

  @override
  String get collectionBasic => 'Basic';

  @override
  String get collectionBasicTyping => 'Basic (type answer)';

  @override
  String get collectionBasicReversed => 'أساسي (وبطاقة معكوسة)';

  @override
  String get collectionBasicOptionalReversed =>
      'أساسي (وبطاقة معكوسة اختيارية)';

  @override
  String get collectionCloze => 'ملء فراغات';

  @override
  String get collectionFront => 'أمام';

  @override
  String get collectionBack => 'الظَّهر';

  @override
  String get collectionAddReverse => 'إضافة بطاقة معكوسة';

  @override
  String get collectionText => 'Text';

  @override
  String get collectionBackExtra => 'إضافي خلفي';

  @override
  String get collectionComments => 'تعليقات';

  @override
  String get collectionCardOne => 'البطاقة 1';

  @override
  String get collectionCardTwo => 'البطاقة 2';

  @override
  String get collectionImageOcclusion => 'صورة مُعَمَّاة';

  @override
  String get collectionOcclusions => 'Occlusions';

  @override
  String get collectionImage => 'صورة';

  @override
  String get collectionHeader => 'مقدمة';

  @override
  String get collectionToggleMasks => 'إظهار/إخفاء الأغطية';

  @override
  String get collectionImageOcclusionError => 'Error loading Image Occlusion';

  @override
  String get startupCheckFailed => 'Startup setup status could not be checked';

  @override
  String get profileLoadFailed => 'Profiles could not be loaded';

  @override
  String get homeTitle => 'Anki';

  @override
  String get preferencesTitle => 'تفضيلات';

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
  String get preferencesGeneral => 'عام';

  @override
  String get preferencesTheme => 'السمة';

  @override
  String get preferencesThemeSystem => 'System default';

  @override
  String get preferencesThemeLight => 'ساطع';

  @override
  String get preferencesThemeDark => 'داكن';

  @override
  String get preferencesLanguage => 'اللغة';

  @override
  String get preferencesLanguageSystem => 'لغة النظام';

  @override
  String get preferencesAccessibility => 'إمكانية الوصول';

  @override
  String get preferencesBrowser => 'متصفح البطاقات';

  @override
  String get preferencesBrowserFontSize => 'نسبة تضخيم حجم خط متصفح البطاقات';

  @override
  String get preferencesShowBrowserMediaFilenames =>
      'عرض أسماء الملفات في متصفح البطاقات';

  @override
  String get preferencesControls => 'عناصر التحكم';

  @override
  String get preferencesGestures => 'تفعيل الإيماءات';

  @override
  String get preferencesGesturesSummary =>
      'تعيين إيماءات إلى إجراءات مثل إجابة البطاقات وتحريرها.';

  @override
  String get preferencesReviewer => 'شاشة الدراسة';

  @override
  String get preferencesShowAudioPlayButtons => 'Show audio replay control';

  @override
  String get preferencesShowAudioPlayButtonsSummary =>
      'Show the replay control when the current card side has audio.';

  @override
  String get preferencesShowAnswerButtons => 'أظهِر أزرار الإجابة';

  @override
  String get preferencesHideHardAndEasy => 'أخفِ زري «صعب» و«سهل»';

  @override
  String get preferencesCenterVertically => 'محاذاة للوسط';

  @override
  String get preferencesAnswerButtonPosition => 'موضع أزرار الإجابة';

  @override
  String get preferencesPositionTop => 'في الأعلى';

  @override
  String get preferencesPositionBottom => 'في الأسفل';

  @override
  String get preferencesPositionHidden => 'مخفية';

  @override
  String get preferencesShowTopbar => 'Show Reviewer toolbar';

  @override
  String get preferencesCornerGestures => '٩ مواضع للنقر';

  @override
  String get preferencesCornerGesturesSummary =>
      'السماح بإيماءات النقر في زوايا الشاشة';

  @override
  String get preferencesSwipeSensitivity => 'حساسية السحب';

  @override
  String get preferencesDoubleTapTimeout => 'الفاصل الزمني للنقر المزدوج';

  @override
  String activeProfile(String name) {
    return 'Active profile: $name';
  }

  @override
  String get profiles => 'ملفات شخصية';

  @override
  String get switchProfileTitle => 'تبديل الملف الشخصي';

  @override
  String get addProfile => 'إضافة مِلَفّ شخصي';

  @override
  String get profileName => 'Profile name';

  @override
  String get profileNameEmptyError => 'Profile name can’t be empty';

  @override
  String profileNameTooLongError(int limit) {
    return 'Profile name must be $limit characters or fewer';
  }

  @override
  String get add => 'إضافة';

  @override
  String get deckPickerAdd => 'إضافة';

  @override
  String get save => 'حفظ';

  @override
  String get cardTemplateEditorTitle => 'أنواع البطاقات';

  @override
  String get cardTemplate => 'القالب';

  @override
  String get cardTemplateFrontTab => 'سؤال';

  @override
  String get cardTemplateBackTab => 'جواب';

  @override
  String get cardTemplateStylingTab => 'التنسيق';

  @override
  String get cardTemplateMoveUp => 'Move up';

  @override
  String get cardTemplateMoveDown => 'Move down';

  @override
  String get cardTemplateInsertField => 'إدراج حقل';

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
  String get cardTemplateQuestion => 'القالب الأمامي';

  @override
  String get cardTemplateAnswer => 'القالب الخلفي';

  @override
  String get cardTemplateCss => 'التنسيق';

  @override
  String get cardTemplateSaved => 'حُفِظت التغييرات.';

  @override
  String get cardTemplateDiscardTitle => 'هل تريد تجاهل التغييرات؟';

  @override
  String get cardTemplateDiscardBody =>
      'Your card template edits have not been saved.';

  @override
  String get discardChanges => 'تجاهل';

  @override
  String get editCardTemplates => 'تحرير البطاقات';

  @override
  String get cardTemplateSaveUnavailable =>
      'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.';

  @override
  String get cardTemplateTargetChangedMessage =>
      'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get deckPickerCancel => 'إلغاء';

  @override
  String get rename => 'إعادة تسمية';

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
  String get close => 'أغلق';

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
  String get deckPickerTitle => 'رزم';

  @override
  String get deckPickerSyncAccount => 'مزامنة الحساب';

  @override
  String get unavailableFeatures => 'Unavailable features';

  @override
  String get syncUnavailable =>
      'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.';

  @override
  String get openDecks => 'رزم';

  @override
  String get searchDecks => 'بحث في الرزم';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'إغلاق';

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
  String get addReminder => 'إضافة تنبيه';

  @override
  String get editReminder => 'تعديل تنبيه المراجعة';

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
  String get addDeckReminder => 'إضافة تنبيه';

  @override
  String get addAllDecksReminder => 'إضافة تنبيه';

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
  String get checkDatabase => 'فحص قاعدة البيانات';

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
  String get databaseCheckProgressTitle => 'فحص قاعدة البيانات';

  @override
  String get databaseCheckStageIntegrity => 'يجري فحص المجموعة...';

  @override
  String get databaseCheckStageOptimize => 'Optimizing database';

  @override
  String get databaseCheckStageCards => 'يجري فحص البطاقات...';

  @override
  String get databaseCheckStageNotes => 'يجري فحص الملحوظات...';

  @override
  String get databaseCheckStageHistory => 'يجري فحص السجل...';

  @override
  String databaseCheckNotesProgress(Object current, Object total) {
    return 'Processing notes $current of $total';
  }

  @override
  String get databaseCheckRebuilt => 'تمت إعادة بناء قاعدة البيانات وتحسينها.';

  @override
  String get databaseCheckCorrupt =>
      'ملف المجموعة تالف. الرجاء استرجاعه من نسخة احتياطية تلقائية.';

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
      other: 'تم إصلاح $count خاصية بطاقة غير صالحة.',
      many: 'تم إصلاح $count خاصية بطاقة غير صالحة.',
      few: 'تم إصلاح $count خاصية بطاقة غير صالحة.',
      two: 'تم إصلاح خاصيتين بطاقة غير صالحتين.',
      one: 'تم إصلاح خاصية بطاقة غير صالحة واحدة.',
      zero: 'لم يتم إصلاح أي خاصية بطاقة غير صالحة.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckLastReviewTimeFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أضيف وقت المراجعة الأخيرة إلى $count بطاقة.',
      many: 'أضيف وقت المراجعة الأخيرة إلى $count بطاقة.',
      few: 'أضيف وقت المراجعة الأخيرة إلى $count بطاقات.',
      two: 'أضيف وقت المراجعة الأخيرة إلى بطاقتين $count.',
      one: 'أضيف وقت المراجعة الأخيرة إلى بطاقة $count.',
      zero: 'أضيف وقت المراجعة الأخيرة إلى $count بطاقة.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckOrphanCardsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم حذف $count بطاقة لها ملحوظة مفقودة.',
      many: 'تم حذف $count بطاقة لها ملحوظة مفقودة.',
      few: 'تم حذف $count بطاقة لها ملحوظة مفقودة.',
      two: 'تم حذف بطاقتين لهما ملحوظة مفقودة.',
      one: 'تم حذف بطاقة واحدة لها ملحوظة مفقودة.',
      zero: 'لم يتم حذف أي بطاقة لها ملحوظة مفقودة.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckDecksRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم إصلاح $count رزمة مفقودة.',
      many: 'تم إصلاح $count رزمة مفقودة.',
      few: 'تم إصلاح $count رزمة مفقودة.',
      two: 'تم إصلاح رزمتين مفقودتين.',
      one: 'تم إصلاح رزمة مفقودة واحدة.',
      zero: 'لم يتم إصلاح أي رزمة مفقودة.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckNoteFieldCountsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم إصلاح $count ملحوظة لها عدد حقول خاطئ.',
      many: 'تم إصلاح $count ملحوظة لها عدد حقول خاطئ.',
      few: 'تم إصلاح $count ملحوظة لها عدد حقول خاطئ.',
      two: 'تم إصلاح ملحوظتين لهما عدد حقول خاطئ.',
      one: 'تم إصلاح ملحوظة واحدة لها عدد حقول خاطئ.',
      zero: 'لم يتم إصلاح أي ملحوظة لها عدد حقول خاطئ.',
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
      other: 'تم حذف $count بطاقة لها قالب مكرر.',
      many: 'تم حذف $count بطاقة لها قالب مكرر.',
      few: 'تم حذف $count بطاقات لها قالب مكرر.',
      two: 'تم حذف بطاقتين لهما قالب مكرر.',
      one: 'تم حذف بطاقة واحدة لها قالب مكرر.',
      zero: 'لم يتم حذف أي بطاقة لها قالب مكرر.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckCardsWithoutTemplateRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم حذف $count بطاقة بقالب مفقود.',
      many: 'تم حذف $count بطاقة بقالب مفقود.',
      few: 'تم حذف $count بطاقة بقالب مفقود.',
      two: 'تم حذف بطاقتين بقالب مفقود.',
      one: 'تم حذف بطاقة واحدة بقالب مفقود.',
      zero: 'لم يتم حذف أي بطاقة بقالب مفقود.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckRevlogFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم إصلاح $count مفردة مراجعة لها خصائص غير صالحة.',
      many: 'تم إصلاح $count مفردة مراجعة لها خصائص غير صالحة.',
      few: 'تم إصلاح $count مفردة مراجعة لها خصائص غير صالحة.',
      two: 'تم إصلاح مفردتي مراجعة لهما خصائص غير صالحة.',
      one: 'تم إصلاح مفردة مراجعة واحدة لها خصائص غير صالحة.',
      zero: 'لم يتم إصلاح أي مفردة مراجعة لها خصائص غير صالحة.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidUtf8Fixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُصلِحت $count ملحوظة فيها حروف utf8 غير صالحة.',
      many: 'أُصلِحت $count ملحوظة فيها حروف utf8 غير صالحة.',
      few: 'أُصلِحت $count ملحوظات فيها حروف utf8 غير صالحة.',
      two: 'أُصلِحت ملحوظتان فيهما حروف utf8 غير صالحة.',
      one: 'أُصلِحت ملحوظة واحدة فيها حروف utf8 غير صالحة.',
      zero: 'لم تُصلَح أي ملحوظة فيها حروف utf8 غير صالحة.',
    );
    return '$_temp0';
  }

  @override
  String databaseCheckInvalidIdsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم إصلاح $count عنصر يحتوي على أوقات مستقبلية.',
      many: 'تم إصلاح $count عنصر يحتوي على أوقات مستقبلية.',
      few: 'تم إصلاح $count عناصر تحتوي على أوقات مستقبلية.',
      two: 'تم إصلاح عنصرين يحتويان على أوقات مستقبلية.',
      one: 'تم إصلاح عنصر واحد يحتوي على أوقات مستقبلية.',
      zero: 'لم يتم إصلاح أي عنصر يحتوي على أوقات مستقبلية.',
    );
    return '$_temp0';
  }

  @override
  String get databaseCheckNextPositionFixed =>
      'Corrected the next new card position';

  @override
  String get loadingDecks => 'Loading decks…';

  @override
  String get statistics => 'إحصائيات';

  @override
  String get statisticsDecks => 'رزم';

  @override
  String get decksUnavailable =>
      'Decks are unavailable until a collection service is connected.';

  @override
  String get browserDatabaseCheckRequired =>
      'استخدم ميزة فحص قاعدة البيانات ثم حاول مجددًا.';

  @override
  String get deckLoadFailed => 'Decks could not be loaded';

  @override
  String get noDecks => 'No decks yet';

  @override
  String get noDeckMatches => 'No decks match this search';

  @override
  String get study => 'دراسة';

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
  String get newCards => 'الجديدة';

  @override
  String get learningCards => 'في طور التعلم';

  @override
  String get reviewCards => 'المستحقة';

  @override
  String deckActions(String name) {
    return 'More actions for $name';
  }

  @override
  String get addSharedDeck => 'احصل على رزم مشاركة';

  @override
  String get createDeck => 'رزمة جديدة';

  @override
  String get createFilteredDeck => 'إنشاء رِزمة مفروزة';

  @override
  String get create => 'إنشاء';

  @override
  String get deckName => 'Deck name';

  @override
  String get newDeckName => 'الاسم الجديد:';

  @override
  String get deckNameExists => 'الاِسم موجود';

  @override
  String get deckActionFailed => 'Deck action could not be completed';

  @override
  String get filteredDeckOptions => 'Filtered deck options';

  @override
  String get filteredDeckOrderOldestReviewedFirst => 'الأقدم أولًا';

  @override
  String get filteredDeckOrderRandom => 'عشوائي';

  @override
  String get filteredDeckOrderIntervalsAscending => 'فواصل متزايدة';

  @override
  String get filteredDeckOrderIntervalsDescending => 'فواصل متناقصة';

  @override
  String get filteredDeckOrderLapses => 'الأكثر سقطات';

  @override
  String get filteredDeckOrderAdded => 'تاريخ الإضافة';

  @override
  String get filteredDeckOrderDue => 'المستحقة';

  @override
  String get filteredDeckOrderReverseAdded => 'المضافة مؤخرًا أولًا';

  @override
  String get filteredDeckOrderRetrievabilityAscending =>
      'إمكانية الاسترجاع تصاعديًا';

  @override
  String get filteredDeckOrderRetrievabilityDescending =>
      'إمكانية الاسترجاع تنازليًا';

  @override
  String get filteredDeckOrderRelativeOverdueness => 'التأخر النسبي';

  @override
  String get filter => 'فلتر';

  @override
  String get search => 'بحث';

  @override
  String get limitTo => 'عدد البطاقات الأقصى';

  @override
  String get cardsSelectedBy => 'بطاقة محددة حسب';

  @override
  String get orderAdded => 'تاريخ الإضافة';

  @override
  String get orderDue => 'في ترتيب تاريخ الاستحقاق';

  @override
  String get orderRandom => 'عشوائي';

  @override
  String get enableSecondFilter => 'تفعيل فلتر ثانٍ';

  @override
  String get secondSearch => 'فلتر 2';

  @override
  String get secondLimit => 'عدد البطاقات الأقصى';

  @override
  String get options => 'الخيارات';

  @override
  String get rescheduleCards =>
      'إعادة جدولة البطاقات بناءً على أجوبتي في هذه الرزمة';

  @override
  String get delayAgain => 'Delay for again (seconds)';

  @override
  String get delayHard => 'Delay for hard (seconds)';

  @override
  String get delayGood => 'Delay for good (seconds)';

  @override
  String get createEvenIfEmpty => 'أنشئ/حدث هذه الرزمة حتى لو كانت فارغة';

  @override
  String get build => 'إنشاء';

  @override
  String get filteredDeckBuildFailed => 'Filtered deck could not be built';

  @override
  String get addCard => 'إضافة ملحوظة';

  @override
  String get browseCards => 'تصفح البطاقات';

  @override
  String get rebuildFilteredDeck => 'إعادة إنشاء';

  @override
  String get emptyFilteredDeck => 'Empty filtered deck';

  @override
  String get renameDeck => 'تغيير اسم الرزمة';

  @override
  String get createSubdeck => 'إنشاء رِزمة فرعية';

  @override
  String get deckOptions => 'خيارات الرزمة';

  @override
  String get deckOptionsNewLimit => 'عدد البطاقات الجديدة في اليوم';

  @override
  String get deckOptionsReviewLimit => 'عدد المراجعات الأقصى في اليوم';

  @override
  String get deckOptionsDeckLimitOverrides => 'This deck\'s limit overrides';

  @override
  String get deckOptionsNewDeckLimit => 'عدد البطاقات الجديدة في اليوم';

  @override
  String get deckOptionsReviewDeckLimit => 'عدد المراجعات الأقصى في اليوم';

  @override
  String get deckOptionsNewTodayLimit => 'عدد البطاقات الجديدة في اليوم';

  @override
  String get deckOptionsReviewTodayLimit => 'عدد المراجعات الأقصى في اليوم';

  @override
  String get deckOptionsNewCardsIgnoreReviewLimit =>
      'تتجاهل البطاقات الجديدة حد المراجعات';

  @override
  String get deckOptionsApplyAllParentLimits => 'الحدود تبدأ من الأعلى';

  @override
  String get deckOptionsTodayLimitsNotSaved =>
      'The collection day changed while saving, so today\'s limits were not applied.';

  @override
  String get deckOptionsFsrsDesiredRetention => 'معدل التذكر المرغوب فيه';

  @override
  String get deckOptionsIgnoreBeforeDate => 'تجاهل المراجعات قبل';

  @override
  String get deckOptionsIgnoreBeforeDateDescription =>
      'إذا ضبطت هذا، سيتم تجاهل المراجعات قبل التاريخ المحدد عند تحسين عوامل FSRS.\nهذا مفيد عندما تكون قد استوردت بيانات مراجعة شخص آخر، أو غيرت طريقة استخدامك لأزرار الإجابة.';

  @override
  String get deckOptionsIgnoreBeforeDateHint => 'YYYY-MM-DD';

  @override
  String get deckOptionsClearIgnoreBeforeDate => 'Clear date';

  @override
  String get deckOptionsFsrsRescheduleOnChange =>
      'إعادة جدولة البطاقات عند التغيير';

  @override
  String get deckOptionsFsrsRescheduleWarning =>
      'اعتمادًا على معدل التذكر المرغوب فيه، يمكن أن يؤدي ذلك إلى\nاستحقاق عدد كبير من البطاقات، لذلك لا يوصى به عند التبديل لأول مرة من SM2';

  @override
  String get deckOptionsLearningStepsTitle => 'خطوات التعلم';

  @override
  String get deckOptionsLearningStepsDescription =>
      'فاصل زمني واحد أو أكثر، مفصولة بفراغات. يستخدم الفاصل الأول\nعندما تضغط على زر «مجددًا» على بطاقة جديدة، وهو دقيقة واحدة بشكل افتراضي.\nزر «جيد» يتقدم إلى الخطوة التالية، وهي 10 دقائق بشكل افتراضي.\nبعد أن تمر كل الخطوات، تصبح البطاقة بطاقة مراجعة،\nوتظهر في يوم مختلف. الفواصل عادة ما تكون بالدقائق (`1m` مثلًا)، لكن الساعات (`1h` مثلًا) والثواني (`30s` مثلًا) مدعومة أيضًا.';

  @override
  String get deckOptionsLearningStepsRevert =>
      'استرجاع قيمة الإعداد الافتراضية.';

  @override
  String get deckOptionsLearningStepsAboveGraduating =>
      'فاصل التخرج يجب أن يكون على الأقل بطول خطوة التعلم الأخيرة.';

  @override
  String get deckOptionsGraduatingIntervalGood => 'فاصل التخرج';

  @override
  String get deckOptionsGraduatingIntervalEasy => 'فاصل البطاقات السهلة';

  @override
  String get deckOptionsGraduatingIntervalRevert =>
      'استرجاع قيمة الإعداد الافتراضية.';

  @override
  String get deckOptionsBurySiblingsTitle => 'الدفن';

  @override
  String get deckOptionsBurySiblingsDescription =>
      'الشقيقات هي البطاقات الأخرى التابعة للملحوظة نفسها (مثل بطاقات أمام/خلف،\nأو عبارات ملء الفراغات من النص نفسه).\n\nعندما يكون هذا الخيار غير مفعل، يمكن أن تظهر بطاقات متعددة تابعة للملحوظة نفسها في اليوم نفسه.\nعندما يكون مفعلًا، أنكي *يدفن* الشقيقات تلقائيًا، ويخفيها حتى اليوم التالي.\nيسمح لك هذا الخيار باختيار أنواع البطاقات التي ستُدفن عندما تراجع واحدة من شقيقاتها.\n\nعند استخدام مجدول V3، يمكن أيضا دفن بطاقات التعلم ذات خطوات تتجاوز اليوم الواحد.';

  @override
  String get deckOptionsBurySiblingsRevert =>
      'استرجاع قيمة الإعداد الافتراضية.';

  @override
  String get deckOptionsBuryNew =>
      'دفن البطاقات الشقيقة الجديدة حتى اليوم التالي';

  @override
  String get deckOptionsBuryNewDescription =>
      'دفن البطاقات الجديدة ذات الصلة حتى اليوم التالي';

  @override
  String get deckOptionsBuryReviews =>
      'دفن بطاقات المراجعة الشقيقة حتى اليوم التالي';

  @override
  String get deckOptionsBuryReviewsDescription =>
      'دفن المراجعات ذات الصلة حتى اليوم التالي';

  @override
  String get deckOptionsBuryInterdayLearning =>
      'دفن بطاقات التعلم الشقيقة التي تتجاوز خطواتها اليوم';

  @override
  String get deckOptionsBuryInterdayLearningDescription =>
      'يحدد ما إذا كان يجب تأخير بطاقات \"التعلم\" الأخرى المنتمية للملحوظة نفسها\nذات الفواصل التي تتجاوز اليوم الواحد إلى اليوم التالي.';

  @override
  String get deckOptionsAudioTitle => 'الصوت';

  @override
  String get deckOptionsAudioRevert => 'استرجاع قيمة الإعداد الافتراضية.';

  @override
  String get deckOptionsDisableAutoplay => 'لا تشغل الصوت تلقائيًا';

  @override
  String get deckOptionsDisableAutoplayDescription =>
      'عندما يكون هذا مفعلًا، لن يشغل أنكي المقاطع الصوتية تلقائيًا.\nيمكن تشغيل المقاطع الصوتية يدويًا بالضغط على أيقونة الصوت، أو استخدام خيار إعادة تشغيل الصوت.';

  @override
  String get deckOptionsSkipQuestionWhenReplaying =>
      'تجاهل أصوات جانب السؤال عند تشغيل أصوات جانب الجواب';

  @override
  String get deckOptionsSkipQuestionWhenReplayingDescription =>
      'ما إذا كان يجب تضمين أصوات السؤال عند الضغط على زر إعادة تشغيل الصوت\nفي جانب السؤال من بطاقة.';

  @override
  String get deckOptionsTimerTitle => 'مؤقت';

  @override
  String get deckOptionsTimerRevert => 'استرجاع قيمة الإعداد الافتراضية.';

  @override
  String get deckOptionsMaximumAnswerSeconds => 'المدة القصوى للإجابة بالثواني';

  @override
  String get deckOptionsMaximumAnswerSecondsDescription =>
      'عدد الثواني الأقصى المسجل لمراجعة واحدة. إذا كانت مدة الإجابة\nتفوق هذا الوقت (لأنك تركت جهازك مثلًا)، يُسجل الوقت المأخوذ\nكهذا الحد.';

  @override
  String get deckOptionsMaximumAnswerSecondsInvalid =>
      'Enter a value between 1 and 7200 seconds.';

  @override
  String get deckOptionsMaximumAnswerSecondsWarning =>
      'يجدول أنكي مراجعاتك بشكل أكثر فعالية عندما تكون الأسئلة قصيرة.';

  @override
  String get deckOptionsShowAnswerTimer => 'إظهار مؤقت الإجابة';

  @override
  String get deckOptionsShowAnswerTimerDescription =>
      'في شاشة المراجعة، يظهر مؤقتًا يعد الثواني\nالمأخوذة لإجابة كل بطاقة.';

  @override
  String get deckOptionsStopTimerOnAnswer => 'إيقاف الموقت عند الإجابة';

  @override
  String get deckOptionsStopTimerOnAnswerDescription =>
      'ما إذا كان يجب إيقاف المؤقت عندما يظهر الحواب.\nلا يؤثر هذا بالإحصائيات.';

  @override
  String get deckOptionsGoodIntervalAboveEasy =>
      'يجب أن يكون فاصل البطاقات السهلة على الأقل بطول فاصل التخرج.';

  @override
  String get deckOptionsLearningStepsTooLargeForFsrs =>
      'عند تمكين FSRS، لا يوصى بخطوات (إعادة) التعلم بين الأيام.';

  @override
  String get deckOptionsLapsesTitle => 'سقطات';

  @override
  String get deckOptionsRelearningSteps => 'خطوات إعادة التعلم';

  @override
  String get deckOptionsMinimumLapseInterval => 'الفاصل الأصغر';

  @override
  String get deckOptionsLeechThreshold => 'عتبة البطاقات المستعصية';

  @override
  String get deckOptionsLeechAction => 'تدبير البطاقات المستعصية';

  @override
  String get deckOptionsLeechSuspendCard => 'تعليق البطاقة';

  @override
  String get deckOptionsLeechTagOnly => 'وسم فقط';

  @override
  String get deckOptionsLapseSettingsRevert =>
      'استرجاع قيمة الإعداد الافتراضية.';

  @override
  String get deckOptionsRelearningStepsTooLargeForFsrs =>
      'عند تمكين FSRS، لا يوصى بخطوات (إعادة) التعلم بين الأيام.';

  @override
  String get deckOptionsRelearningStepsInvalid =>
      'Enter relearning steps as numbers with optional s, m, h, or d suffixes.';

  @override
  String get deckOptionsRelearningStepsAboveMinimumInterval =>
      'فاصل السقطات الأقصر يجب أن يكون على الأقل بطول خطوة إعادة التعلم الأخيرة.';

  @override
  String get deckOptionsNewCardOrderTitle => 'ترتيب الإضافة';

  @override
  String get deckOptionsNewCardOrderDue => 'متسلسل (البطاقات الأقدم أولًا)';

  @override
  String get deckOptionsNewCardOrderRandom => 'عشوائي';

  @override
  String get deckOptionsNewCardOrderRandomWarning =>
      'إذا كان مجدول V3 مفعلًا، من الأفضل ترك هذا الخيار مضبوطًا إلى الترتيب المتسلسل،\nوتغيير ترتيب جلب البطاقات الجديدة بدلًا منه.';

  @override
  String deckOptionsNewCardOrderUnknown(int code) {
    return 'Unrecognized saved order ($code); it will be kept until changed.';
  }

  @override
  String get deckOptionsEasyDaysTitle => 'الأيام السهلة';

  @override
  String get deckOptionsEasyDaysDescription =>
      'Choose how often cards are scheduled on each day of the week.';

  @override
  String get deckOptionsEasyDayMonday => 'الاثنين';

  @override
  String get deckOptionsEasyDayTuesday => 'الثلاثاء';

  @override
  String get deckOptionsEasyDayWednesday => 'الأربعاء';

  @override
  String get deckOptionsEasyDayThursday => 'الخميس';

  @override
  String get deckOptionsEasyDayFriday => 'الجمعة';

  @override
  String get deckOptionsEasyDaySaturday => 'السبت';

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
  String get deckOptionsEasyDaySunday => 'الأحد';

  @override
  String get deckOptionsEasyDayMinimum => 'أدنى';

  @override
  String get deckOptionsEasyDayReduced => 'مخفض';

  @override
  String get deckOptionsEasyDayNormal => 'عادي';

  @override
  String get deckOptionsEasyDaysNoNormalWarning =>
      'يجب ضبط يوم واحد على الأقل إلى \'عادي\'.';

  @override
  String get deckOptionsEasyDaysRescheduleWarning =>
      'المراجعات الموجودة لا يتم إعادة جدولتها إلا إذا كان خيار \'إعادة جدولة البطاقات عند التغيير\' في إعدادت FSRS مفعلًا.';

  @override
  String get deckOptionsFsrsParamSearch => 'Parameter search';

  @override
  String get deckOptionsFsrsDesiredRetentionInvalid =>
      'Enter a desired retention between 70% and 99%.';

  @override
  String get deckOptionsFsrsPresetTab => 'مجموعة الخيارات';

  @override
  String get deckOptionsFsrsThisDeckTab => 'هذه الرزمة';

  @override
  String get deckOptionsSaved => 'Deck options saved';

  @override
  String get deckOptionsSaveFailed => 'Could not save deck options.';

  @override
  String get deckOptionsFsrsOptimizeAll => 'تحسين كل المجموعات';

  @override
  String get deckOptionsFsrsSaveAndOptimizeAll => 'تحسين كل المجموعات';

  @override
  String get deckOptionsFsrsOptimizeFailed =>
      'Could not optimize FSRS parameters.';

  @override
  String get deckOptionsFsrsOptimized =>
      'FSRS parameters optimized for all presets.';

  @override
  String get deckOptionsFsrsUndoLabel => 'تحسين عوامل FSRS';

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
      other: '$percent من أصل $reviews مراجعة',
      many: '$percent من أصل $reviews مراجعة',
      few: '$percent من أصل $reviews مراجعات',
      two: '$percent من أصل مراجعتين',
      one: '$percent من أصل مراجعة واحدة',
      zero: '$percent من أصل $reviews مراجعة',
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
    return 'حساب المعاملات المثالية لمجموعة الخيارات $current/$total...';
  }

  @override
  String deckOptionsFsrsReviewCount(int reviews) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews مراجعة',
      many: '$reviews مراجعة',
      few: '$reviews مراجعات',
      two: 'مراجعتين',
      one: 'مراجعة واحدة',
      zero: '$reviews مراجعة',
    );
    return '$_temp0';
  }

  @override
  String get deckOptionsFsrsComputeCurrent => 'تحسين عوامل FSRS';

  @override
  String get deckOptionsFsrsParameters => 'عوامل FSRS';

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
      'عوامل FSRS المزودة غير صالحة. أبق الحقل فارغًا لاستخدام العوامل الافتراضية.';

  @override
  String get deckOptionsFsrsComputeFailed =>
      'Could not compute FSRS parameters.';

  @override
  String get deckOptionsFsrsHealthCheck => 'فحص الدقة عند التحسين';

  @override
  String get deckOptionsFsrsHealthCheckCollectionWide =>
      'Shared across this collection; only current-preset computation runs the health check.';

  @override
  String get deckOptionsFsrsHealthCheckSaveFailed =>
      'Could not save the FSRS health-check setting.';

  @override
  String get deckOptionsFsrsHealthCheckRetry => 'إعادة المحاولة';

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
  String get deckOptionsFsrsParamsOptimal => 'يبدو أن عوامل FSRS محسنة بالفعل.';

  @override
  String get deckOptionsFsrsNoReviews =>
      'لا توجد مراجعات. تأكد من أن هذه المجموعة مضبوطة لكل الرزم التي تريد تحسينها (بما يتضمن الرزم الفرعية) ثم حاول مجددًا.';

  @override
  String get deckOptionsFsrsGoodFit =>
      'فحص الدقة:\nيستطيع FSRS التكيف مع ذاكرتك بشكل جيد.';

  @override
  String get deckOptionsFsrsBadFit =>
      'فحص الدقة:\nيصعب على FSRS فهم ذاكرتك. نصائح:\n\n- علق البطاقات المستعصية أو أعد صياغتها.\n- استخدم أزرار الإجابة بشكل صحيح. لاحظ أن \"صعب\" تقييم نجاح وليس فشل.\n- افهم قبل الحفظ.\n\nسيتحسن أداؤك في غضون أشهر قليلة غالبًا إذا طبقت هذه النصائح.';

  @override
  String get deckOptionsFsrsParametersUnsaved =>
      'Computed FSRS parameters, unsaved';

  @override
  String get deckOptionsFsrsLegacyEvaluate => 'تقييم';

  @override
  String get deckOptionsFsrsLegacyCancel => 'إلغاء';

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
      'لا توجد مراجعات. تأكد من أن هذه المجموعة مضبوطة لكل الرزم التي تريد تحسينها (بما يتضمن الرزم الفرعية) ثم حاول مجددًا.';

  @override
  String get deckOptionsFsrsLegacyNotEnoughData =>
      'محفوظات المراجعة غير كافية لتنفيذ هذه العملية.';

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
  String get deckQuestionAction => 'إجراء السؤال';

  @override
  String get deckAnswerAction => 'إجراء الإجابة';

  @override
  String get deckSecondsToShowQuestion => 'عدد ثواني ظهور السؤال';

  @override
  String get deckSecondsToShowAnswer => 'عدد الثواني ظهور الجواب';

  @override
  String get deckWaitForAudio => 'انتظار الصوت';

  @override
  String get deckAutoAdvanceShowAnswer => 'أظهر الإجابة';

  @override
  String get deckAutoAdvanceShowReminder => 'إظهار تذكير';

  @override
  String get deckAutoAdvanceBuryCard => 'دفن البطاقة';

  @override
  String get deckAutoAdvanceAnswerAgain => 'الإجابة بـ«مجددًا»';

  @override
  String get deckAutoAdvanceAnswerGood => 'الإجابة بـ«جيد»';

  @override
  String get deckAutoAdvanceAnswerHard => 'الإجابة بـ«صعب»';

  @override
  String get deckOptionsDiscardTitle => 'هل تريد تجاهل التغييرات؟';

  @override
  String get deckOptionsDiscardMessage =>
      'Your deck option changes have not been saved.';

  @override
  String get deckOptionsDiscard => 'تجاهل';

  @override
  String get customStudy => 'دراسة مخصصة';

  @override
  String get exportDeck => 'تصدير الرِزمة';

  @override
  String get exportDialogTitle => 'تصدير الرِزمة';

  @override
  String get exportFormat => 'صيغة التصدير';

  @override
  String get exportScope => 'رزم';

  @override
  String get allDecks => 'كل الرزم';

  @override
  String get exportCollection => 'حزمة مجموعة أنكي';

  @override
  String get exportApkg => 'حزمة رزمة أنكي';

  @override
  String get exportNotes => 'ملحوظات بصيغة نصية';

  @override
  String get exportCards => 'بطاقات بصيغة نصية';

  @override
  String get export => 'تصدير';

  @override
  String get exportUnsupported => 'This export format is not supported yet.';

  @override
  String get importDeck => 'استيراد';

  @override
  String get importUnavailable =>
      'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.';

  @override
  String get importInProgress => 'يجري استيراد الملف...';

  @override
  String importComplete(String summary) {
    return 'اكتمل الاستيراد: $summary';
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
  String get importFailed => 'فشل الاستيراد. تحقّق من الملف ثم أعد المحاولة.';

  @override
  String get importRetry => 'Choose file again';

  @override
  String get exportReadyTitle => 'المُصَدَّر مُعدّ';

  @override
  String get exportSave => 'حفظ';

  @override
  String get exportShare => 'مشاركة';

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
  String get includeScheduling => 'تضمين معلومات الجدولة';

  @override
  String get includeDeckConfigs => 'تضمين مجموعات خيارات الرزم';

  @override
  String get includeMedia => 'تضمين الوسائط';

  @override
  String get includeLegacy =>
      'يدعم إصدارات أنكي القديمة (أبطأ وينتج ملفات أكبر)';

  @override
  String get includeHtml => 'تضمين HTML ومراجع الوسائط';

  @override
  String get includeTags => 'تضمين الوسوم';

  @override
  String get includeDeckName => 'تضمين اسم الرزمة';

  @override
  String get includeNotetypeName => 'تضمين اسم نوع الملحوظة';

  @override
  String get includeGuid => 'تضمين المعرف الفريد';

  @override
  String get unbury => 'نكش/تفعيل';

  @override
  String get createShortcut => 'إنشاء اختصار';

  @override
  String get deckShortcutRequestSent =>
      'Shortcut request sent. Complete the confirmation on your launcher to add it.';

  @override
  String get deckShortcutUnsupported =>
      'لا تسمح شاشتك الرئيسة لآنكي درويد بإضافة اختصارات';

  @override
  String deckShortcutRequestFailed(String error) {
    return 'خلل في إضافة الاختصار: $error';
  }

  @override
  String deckShortcutSupportFailed(String error) {
    return 'Shortcut support could not be checked: $error';
  }

  @override
  String get editDeckDescription => 'تعديل الوصف';

  @override
  String get deckDescriptionLabel => 'الوصف';

  @override
  String get deckDescriptionMarkdown => 'تنسيق كـ Markdown';

  @override
  String get deckDescriptionSaved => 'تم تعديل الوصف';

  @override
  String get deckDescriptionDiscardTitle => 'هل تريد تجاهل التغييرات؟';

  @override
  String get deckDescriptionDiscardMessage => 'هل تريد تجاهل التغييرات؟';

  @override
  String get deckDescriptionDiscard => 'تجاهل';

  @override
  String get deckDescriptionSaveFailed => 'Deck description could not be saved';

  @override
  String get scheduleReminders => 'Schedule review reminders';

  @override
  String get deleteDeck => 'حذف الرزمة';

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
  String get browserSearchHint => 'بحث';

  @override
  String get browserManageColumns => 'إدارة الأعمدة';

  @override
  String get browserColumnOptions => 'إدارة الأعمدة';

  @override
  String browserColumnOptionsForColumn(String column) {
    return 'Column options: $column';
  }

  @override
  String get browserRemoveColumn => 'إخفاء العمود';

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
  String get browserHistoryAllCards => 'كل البطاقات';

  @override
  String get browserHistoryFiltered => 'Filtered search';

  @override
  String get browserHistoryEdit => 'Edit search';

  @override
  String get browserHistoryRemove => 'Remove from history';

  @override
  String get browserHistoryShowMore => 'عرض المزيد';

  @override
  String get browserHistoryShowLess => 'عرض القليل';

  @override
  String get browserHistoryClear => 'محو السجل';

  @override
  String get browserFilters => 'Filters';

  @override
  String get browserAllDecks => 'كل المجموعة';

  @override
  String browserSelectedDeck(String name) {
    return 'Deck: $name';
  }

  @override
  String get browserFilterDecks => 'رزم';

  @override
  String get browserFilterNoteTypes => 'أنواع ملحوظات';

  @override
  String get browserFilterTags => 'وسوم';

  @override
  String get browserFilterFlags => 'الأعلام';

  @override
  String get browserFilterCardStates => 'حالة البطاقة';

  @override
  String get browserFilterFlagNone => 'لا مؤشر';

  @override
  String get browserFilterFlagRed => 'أحمر';

  @override
  String get browserFilterFlagOrange => 'برتقالي';

  @override
  String get browserFilterFlagGreen => 'أخضر';

  @override
  String get browserFilterFlagBlue => 'أزرق';

  @override
  String get browserFilterFlagPink => 'زهري';

  @override
  String get browserFilterFlagTurquoise => 'فيرزوي';

  @override
  String get browserFilterFlagPurple => 'بنفسجي';

  @override
  String get browserFilterCardStateNew => 'الجديدة';

  @override
  String get browserFilterCardStateLearning => 'في طور التعلم';

  @override
  String get browserFilterCardStateReview => 'مراجعة';

  @override
  String get browserFilterCardStateBuried => 'مدفونة';

  @override
  String get browserFilterCardStateSuspended => 'معلقة';

  @override
  String get browserSaveSearch => 'حفظ عبارة البحث';

  @override
  String get browserSavedSearches => 'عبارات البحث الخاصة بي';

  @override
  String get browserSavedSearchName => 'اسم عبارة البحث الحالية';

  @override
  String get browserSavedSearchDuplicate => 'الاسم موجود';

  @override
  String get browserNoSavedSearches => 'No saved searches';

  @override
  String get browserSubmitSavedSearch => 'Search with this query';

  @override
  String get browserApplySavedSearch => 'Apply query for editing';

  @override
  String get browserNoCards => 'No cards found';

  @override
  String get browserColumnQuestion => 'سؤال';

  @override
  String get browserColumnAnswer => 'جواب';

  @override
  String get browserColumnSortField => 'حقل الفرز';

  @override
  String get browserColumnDeck => 'رزمة';

  @override
  String get browserColumnTags => 'وسوم';

  @override
  String get browserColumnCards => 'بطاقات';

  @override
  String get browserColumnCardType => 'نوع البطاقة';

  @override
  String get browserColumnNoteType => 'نوع الملحوظة';

  @override
  String get browserColumnDue => 'المستحقة';

  @override
  String get browserColumnEase => 'سهولة';

  @override
  String get browserColumnAverageEase => 'معدل السهولة';

  @override
  String get browserColumnCardModified => 'تاريخ تعديل البطاقة';

  @override
  String get browserColumnCreated => 'تاريخ الإنشاء';

  @override
  String get browserColumnNoteModified => 'تاريخ تعديل الملحوظة';

  @override
  String get browserColumnInterval => 'فاصل زمني';

  @override
  String get browserColumnAverageInterval => 'معدل الفاصل الزمني';

  @override
  String get browserColumnLapses => 'سقطات';

  @override
  String get browserColumnReviews => 'المراجعات';

  @override
  String get browserColumnFsrsDifficulty => 'صعوبة';

  @override
  String get browserColumnFsrsRetrievability => 'إمكانية الاسترجاع';

  @override
  String get browserColumnFsrsStability => 'استقرار';

  @override
  String get browserColumnOriginalPosition => 'الموضع';

  @override
  String get browserDueFiltered => '(مفلترة)';

  @override
  String get browserNew => 'الجديدة';

  @override
  String browserDueNew(int count) {
    return 'جديدة #$count';
  }

  @override
  String get browserLearning => '(في طور التعلم)';

  @override
  String browserTimespanSecond(String amount) {
    return '$amount ثانية';
  }

  @override
  String browserTimespanSeconds(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ثانية',
      many: '$count ثانية',
      few: '$count ثواني',
      two: '$count ثانية',
      one: '$count ثانية',
      zero: '$count ثانية',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanMinute(String amount) {
    return '$amount دقيقة';
  }

  @override
  String browserTimespanMinutes(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقائق',
      two: '$count دقيقة',
      one: '$count دقيقة',
      zero: '$count دقيقة',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanHour(String amount) {
    return '$amount ساعة';
  }

  @override
  String browserTimespanHours(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count ساعة',
      many: '$count ساعة',
      few: '$count ساعات',
      two: '$count ساعة',
      one: '$count ساعة',
      zero: '$count ساعة',
    );
    return '$_temp0';
  }

  @override
  String browserTimespanDay(String amount) {
    return '$amount يوم';
  }

  @override
  String browserTimespanDays(num amount, String count) {
    String _temp0 = intl.Intl.pluralLogic(
      amount,
      locale: localeName,
      other: '$count يوم',
      many: '$count يوما',
      few: '$count ايام',
      two: 'يومين ($count)',
      one: '$count يوم',
      zero: '$count يوم',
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
      other: '$count شهر',
      many: '$count شهرًا',
      few: '$count شهور',
      two: 'شهران',
      one: 'شهر واحد',
      zero: '$count شهر',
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
      other: '$count عام',
      many: '$count عامًا',
      few: '$count أعوام',
      two: 'عامان',
      one: 'عام واحد',
      zero: '$count عام',
    );
    return '$_temp0';
  }

  @override
  String get browserNoNotes => 'No notes found';

  @override
  String get browserMode => 'تبديل عرض البطاقات/الملحوظات';

  @override
  String get browserModeCards => 'بطاقات';

  @override
  String get browserModeNotes => 'ملحوظات';

  @override
  String get browserLoadFailed => 'Could not load cards';

  @override
  String get browserActionFailed => 'The browser action could not be completed';

  @override
  String get browserPreviewTitle => 'Card Preview';

  @override
  String get reviewerTitle => 'دراسة';

  @override
  String get reviewerAutoAdvance => 'Auto advance';

  @override
  String get reviewerAutoAdvanceActivated => 'Auto advance activated';

  @override
  String get reviewerAutoAdvanceDeactivated => 'Auto advance deactivated';

  @override
  String get reviewerQuestionReminder => 'نفذ وقت السؤال';

  @override
  String get reviewerAnswerReminder => 'مضى وقت الإجابة';

  @override
  String reviewerAnswerTimerSemantics(String time) {
    return 'Time elapsed: $time';
  }

  @override
  String get reviewerShowAnswer => 'أظهر الإجابة';

  @override
  String get reviewerReplayAudio => 'Replay audio';

  @override
  String get reviewerRecordVoice => 'تسجيل';

  @override
  String get reviewerStopVoiceRecording => 'إيقاف';

  @override
  String get reviewerSaveVoice => 'Save voice recording';

  @override
  String get reviewerReplayVoice => 'تشغيل';

  @override
  String get reviewerStopVoicePlayback => 'Stop voice playback';

  @override
  String get reviewerVoiceSaved => 'Voice recording saved for this card.';

  @override
  String get reviewerVoiceSaveFailed => 'Voice recording could not be saved.';

  @override
  String get reviewerVoicePermissionDenied =>
      'رُفض إذن الميكروفون. رجاءًا امنحه من إعدادات التطبيق.';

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
  String get reviewerAgain => 'مجددًا';

  @override
  String get reviewerHard => 'صعب';

  @override
  String get reviewerGood => 'جيد';

  @override
  String get reviewerEasy => 'سهل';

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
  String get reviewerTimeboxTitle => 'انتهت مهلة التأطير الزمني';

  @override
  String reviewerTimeboxBody(int reps, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: 'درست $reps بطاقة خلال $duration',
      many: 'درست $reps بطاقة خلال $duration',
      few: 'درست $reps بطاقات خلال $duration',
      two: 'درست $reps بطاقة خلال $duration',
      one: 'درست $reps بطاقة خلال $duration',
      zero: 'درست $reps بطاقة خلال $duration',
    );
    return '$_temp0';
  }

  @override
  String reviewerTimeboxDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة',
      many: '$minutes دقيقة',
      few: '$minutes دقائق',
      two: '$minutes دقيقة',
      one: '$minutes دقيقة',
      zero: '$minutes دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get reviewerTimeboxContinue => 'استمرار';

  @override
  String get reviewerTimeboxFinish => 'إنهاء';

  @override
  String get backToDecks => 'Back to decks';

  @override
  String get back => 'Back';

  @override
  String get browserPreviewLoadFailed =>
      'This preview could not be loaded. The card or collection may have changed.';

  @override
  String get browserPreviewRetry => 'إعادة المحاولة';

  @override
  String get browserPreviewMark => 'وضع/إزالة علامة';

  @override
  String get browserPreviewFlag => 'تأشير';

  @override
  String get browserPreviewEdit => 'تحرير الملحوظة';

  @override
  String get browserPreviewActionFailed =>
      'The preview action could not be completed.';

  @override
  String get browserPreviewFlagNone => 'لا مؤشر';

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
  String get browserPreviewPrevious => 'السابق';

  @override
  String get browserPreviewNext => 'التالي';

  @override
  String get browserPreviewShowAnswer => 'أظهر الإجابة';

  @override
  String get browserPreviewBackSideOnly => 'تفعيل أو تعطيل وضع الإجابة';

  @override
  String browserPreviewProgress(int current, int total) {
    return '$current من $total';
  }

  @override
  String get browserPreview => 'معاينة';

  @override
  String get browserEdit => 'تحرير';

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
    return 'تم التراجع عن $action';
  }

  @override
  String browserCollectionOperationUndo(String action) {
    return 'تراجع عن $action';
  }

  @override
  String browserCollectionOperationRedo(String action) {
    return 'إعادة تطبيق $action';
  }

  @override
  String collectionOperationCompleted(String action) {
    return '$action completed';
  }

  @override
  String collectionOperationUndone(String action) {
    return 'تم التراجع عن $action';
  }

  @override
  String collectionOperationUndo(String action) {
    return 'Undo $action';
  }

  @override
  String collectionOperationRedo(String action) {
    return 'إعادة تطبيق $action';
  }

  @override
  String collectionUndoCustomOperation(String operation) {
    return 'Custom: $operation';
  }

  @override
  String get browserUndoBulkAction => 'تراجع';

  @override
  String get browserRedoBulkAction => 'إعادة إجراء';

  @override
  String get browserSuspend => 'تعليق';

  @override
  String get browserBury => 'دفن';

  @override
  String get browserDelete => 'حذف';

  @override
  String browserSelectRow(String name) {
    return 'Select $name';
  }

  @override
  String get browserSelectAll => 'تحديد كل النتائج';

  @override
  String get browserLoading => 'Loading cards…';

  @override
  String get browserSort => 'اختيار ترتيب العرض';

  @override
  String get browserSortNoOrdering => 'لا ترتيب';

  @override
  String get browserSortActiveSection => 'مُفَعَّل';

  @override
  String get browserSortOtherSection => 'متوفر';

  @override
  String get browserSortUnavailableSection => 'غير متاح';

  @override
  String get browserSortUseField =>
      'لا يمكن ترتيب محتوى البطاقة. استخدم حقل الترتيب';

  @override
  String get browserSortCardsOnly => 'متاح فقط في وضع البطاقات';

  @override
  String get browserSortTextAscending => 'أ–ي';

  @override
  String get browserSortTextDescending => 'ي–أ';

  @override
  String get browserSortNumericAscending => 'أصغر إلى أكبر';

  @override
  String get browserSortNumericDescending => 'أكبر إلى أصغر';

  @override
  String get browserSortDateAscending => 'الأقدم أولًا';

  @override
  String get browserSortDateDescending => 'الأحدث أولًا';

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
  String get noteEditorTitle => 'تحرير الملحوظة';

  @override
  String get noteEditorAddTitle => 'إضافة ملحوظة';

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
  String get noteEditorSaving => 'يتم حِفظ الملحوظة';

  @override
  String get noteEditorSaved => 'تم حفظ الملحوظة';

  @override
  String get noteEditorManageTypes => 'إدارة أنواع الملحوظات';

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
  String get noteEditorTags => 'وسوم';

  @override
  String get noteEditorEditTags => 'تعديل الوسوم';

  @override
  String get noteEditorAddTag => 'إضافة وسم';

  @override
  String get noteEditorTagName => 'Tag name';

  @override
  String get noteEditorDuplicateTag => 'الوسم موجود';

  @override
  String get noteEditorEmptyTag => 'Enter a tag name';

  @override
  String get noteEditorFilterTags => 'فرز الوسوم';

  @override
  String get noteEditorDeck => 'رزمة';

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
  String get noteEditorNoteType => 'نوع الملحوظة';

  @override
  String get noteEditorChooseDeck => 'تحديد الرزمة';

  @override
  String get noteEditorFilterDecks => 'بحث في الرزم';

  @override
  String get noteEditorDeckLoadError => 'Decks could not be loaded.';

  @override
  String get noteEditorNoDecks => 'No selectable decks are available.';

  @override
  String get noteEditorNoDeckMatches => 'No decks match your search.';

  @override
  String get noteEditorValidationError => 'The note fields are invalid.';

  @override
  String get noteEditorFirstFieldEmpty => 'الحقل الأول فارغ.';

  @override
  String get noteEditorImageOcclusionEmpty =>
      'غير قادر على الإضافة. إما أنك لم تقم بإضافة أي صورة معماة، أو أن الحقل الأول فارغ.';

  @override
  String get noteEditorMissingCloze =>
      'You have a cloze note type but have not made any cloze deletions.';

  @override
  String get noteEditorNoteTypeNotCloze =>
      'لا تعمل الفراغات إلا إذا كانت الملحوظة من نوع ملءَ الفراغات';

  @override
  String get noteEditorFieldNotCloze =>
      'يمكن استخدام عبارات ملء الفراغات في الحقول التي تستخدم فلتر \'cloze:\' فقط. يكون هذا الحقل الأول عادةً.';

  @override
  String noteEditorAddedCards(int count) {
    return 'Added note. Cards created: $count';
  }

  @override
  String get done => 'تم';

  @override
  String get browserUndoNoteEdit => 'Undo note edit';

  @override
  String get deletingDeck => 'جارٍ حذف الرزمة…';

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
  String get undoDeckDeletion => 'تراجع';

  @override
  String get redoDeckDeletion => 'إعادة إجراء';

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
  String get undoDeckUnbury => 'تراجع';

  @override
  String get redoDeckUnbury => 'إعادة إجراء';

  @override
  String get customStudyCardStateOrTag => 'دراسة حسب حالة البطاقة أو الوسم';

  @override
  String get customStudyNewCardsOnly => 'البطاقات الجديدة فقط';

  @override
  String get customStudyDueCardsOnly => 'البطاقات المستحقة فقط';

  @override
  String get customStudyReviewCardsRandom =>
      'كل البطاقات التي تحتاج مراجعة بترتيب عشوائي';

  @override
  String get customStudyAllCardsRandom =>
      'كل البطاقات بترتيب عشوائي (بدون إعادة جدولة)';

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
  String get reviewAhead => 'المراجعة مبكرًا';

  @override
  String get reviewAheadDays => 'المراجعة مبكرًا بمدة';

  @override
  String get reviewAheadMinimumDays => 'Enter at least 1 day.';

  @override
  String get forgottenCards => 'مراجعة البطاقات المنسية';

  @override
  String get forgottenCardsDays => 'مراجعة البطاقات المنسية في آخر';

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
  String get previewNewCards => 'معاينة البطاقات الجديدة';

  @override
  String get previewNewCardsDays => 'معاينة البطاقات الجديدة المضافة في آخر';

  @override
  String get increaseTodaysNewLimit => 'رفع حد البطاقات الجديدة لليوم';

  @override
  String get increaseTodaysReviewLimit => 'رفع حد مراجعات اليوم';

  @override
  String availableNewCards(String countString) {
    return 'البطاقات الجديدة المتوفرة: $countString';
  }

  @override
  String availableReviewCards(String countString) {
    return 'بطاقات المراجعة المتوفرة: $countString';
  }

  @override
  String inSubdecks(int count) {
    return '($count في الرزم الفرعية)';
  }

  @override
  String get ok => 'حسنًا';

  @override
  String get deckPickerOk => 'حسنًا';

  @override
  String get customStudyNoCards => 'لم تطابق أي بطاقة الشروط التي طلبتها.';

  @override
  String get day => 'يوم';

  @override
  String get days => 'أيام';

  @override
  String get fsrsSimulatorTitle => 'محاكي FSRS (تجريبي)';

  @override
  String get fsrsSimulatorWorkloadTitle => 'Compare desired retention workload';

  @override
  String get fsrsSimulatorOpen => 'محاكي الاحتفاظ المطلوب FSRS (تجريبي)';

  @override
  String get fsrsSimulatorCompare => 'Compare workload';

  @override
  String get fsrsSimulatorSingleMode => 'Single retention';

  @override
  String get fsrsSimulatorWorkloadMode => 'Workload comparison';

  @override
  String get fsrsSimulatorDays => 'عدد الأيام المطلوب محاكاتها';

  @override
  String get fsrsSimulatorExtraCards => 'بطاقات جديدة إضافية للمحاكاة';

  @override
  String get fsrsSimulatorDesiredRetention => 'معدل التذكر المرغوب فيه';

  @override
  String get fsrsSimulatorAdvanced => 'الإعدادات المتقدمة';

  @override
  String get fsrsSimulatorMaxInterval => 'الفاصل الأقصى';

  @override
  String get fsrsSimulatorIgnoreReviewLimit =>
      'تتجاهل البطاقات الجديدة حد المراجعات';

  @override
  String get fsrsSimulatorSuspendLeeches => 'البطاقات المستعصية المعلقة';

  @override
  String get fsrsSimulatorLeechThreshold => 'عتبة البطاقات المستعصية';

  @override
  String get fsrsSimulatorSmooth => 'رسم بياني سلس';

  @override
  String get fsrsSimulatorEasyDays => 'الأيام السهلة';

  @override
  String get fsrsSimulatorDay => 'Day';

  @override
  String get fsrsSimulatorRun => 'محاكاة';

  @override
  String get fsrsSimulatorClearLast => 'مسح المحاكاة الأخيرة';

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
  String get fsrsSimulatorTime => 'وقت المراجعة/اليوم';

  @override
  String get fsrsSimulatorMemorized => 'المحفوظ';

  @override
  String get fsrsSimulatorEfficiency => 'Efficiency';

  @override
  String get fsrsSimulatorChartDescription =>
      'Simulation result graph. Values are also listed in the results table.';

  @override
  String get fsrsSimulatorResults => 'Simulation results';

  @override
  String get fsrsSimulatorRetentionAxis => 'التذكر الحقيقي';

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
  String get fsrsSimulatorReviewOrder => 'ترتيب فرز المراجعات';

  @override
  String get fsrsSimulatorOptimalRetention => 'حساب معدل التذكر الأمثل';

  @override
  String get fsrsSimulatorComputeOptimalRetention => 'حساب معدل التذكر الأمثل';

  @override
  String fsrsSimulatorRetentionIterations(int count) {
    return 'التكرار: $count...';
  }

  @override
  String fsrsSimulatorRecommendedRetention(String retention) {
    return 'معدل التذكر الأدنى المستحسن: $retention';
  }

  @override
  String fsrsSimulatorCurrentRetention(String retention) {
    return 'Current desired retention: $retention%';
  }

  @override
  String get fsrsSimulatorRetentionBelowRecommendation =>
      'معدل التذكر المرغوب فيه أقل من المستحسن. ينصح برفعه.';

  @override
  String get fsrsSimulatorRetentionFailed => 'فشل تعيين معدل تذكر أمثل.';

  @override
  String get fsrsReviewOrderDay => 'تاريخ الاستحقاق، ثم عشوائي';

  @override
  String get fsrsReviewOrderDayThenDeck => 'تاريخ الاستحقاق، ثم الرزمة';

  @override
  String get fsrsReviewOrderDeckThenDay => 'الرزمة، ثم تاريخ الاستحقاق';

  @override
  String get fsrsReviewOrderIntervalsAscending => 'فواصل متزايدة';

  @override
  String get fsrsReviewOrderIntervalsDescending => 'فواصل متناقصة';

  @override
  String get fsrsReviewOrderEaseAscending => 'سهولة متصاعدة';

  @override
  String get fsrsReviewOrderEaseDescending => 'سهولة متناقصة';

  @override
  String get fsrsReviewOrderRetrievabilityAscending =>
      'إمكانية الاسترجاع تصاعديًا';

  @override
  String get fsrsReviewOrderRetrievabilityDescending =>
      'إمكانية الاسترجاع تنازليًا';

  @override
  String get fsrsReviewOrderRandom => 'عشوائي';

  @override
  String get deckOptionsDisplayOrderTitle => 'ترتيب العرض';

  @override
  String get deckOptionsNewGatherPriority => 'ترتيب جلب البطاقات الجديدة';

  @override
  String get deckOptionsGatherDeck => 'الرزمة';

  @override
  String get deckOptionsGatherDeckThenRandomNotes =>
      'الرزمة ثم ملحوظات عشوائية';

  @override
  String get deckOptionsGatherLowestPosition => 'مواضع متصاعدة';

  @override
  String get deckOptionsGatherHighestPosition => 'مواضع متناقصة';

  @override
  String get deckOptionsGatherRandomNotes => 'جلب الملحوظات عشوائيًا';

  @override
  String get deckOptionsGatherRandomCards => 'جلب البطاقات عشوائيًا';

  @override
  String get deckOptionsNewCardSortOrder => 'ترتيب فرز البطاقات الجديدة';

  @override
  String get deckOptionsSortTemplateThenGather => 'نوع البطاقة';

  @override
  String get deckOptionsSortGather => 'ترتيب الجلب';

  @override
  String get deckOptionsSortTemplateThenRandom => 'نوع البطاقة، ثم عشوائي';

  @override
  String get deckOptionsSortRandomNoteThenTemplate =>
      'فرز الملحوظات عشوائيًا، ثم نوع البطاقة';

  @override
  String get deckOptionsSortRandom => 'عشوائي';

  @override
  String get deckOptionsNewReviewMix => 'ترتيب البطاقات الجديدة/المراجعات';

  @override
  String get deckOptionsInterdayLearningMix =>
      'ترتيب بطاقات التعلم ذات الخطوات التي تتجاوز اليوم الواحد والمراجعات';

  @override
  String get deckOptionsMixWithReviews => 'خلط مع المراجعات';

  @override
  String get deckOptionsMixAfterReviews => 'إظهار بعد المراجعات';

  @override
  String get deckOptionsMixBeforeReviews => 'إظهار قبل المراجعات';

  @override
  String get deckOptionsReviewOrder => 'ترتيب فرز المراجعات';

  @override
  String get deckOptionsReviewDueDateThenRandom => 'تاريخ الاستحقاق، ثم عشوائي';

  @override
  String get deckOptionsReviewDueDateThenDeck => 'تاريخ الاستحقاق، ثم الرزمة';

  @override
  String get deckOptionsReviewDeckThenDueDate => 'الرزمة، ثم تاريخ الاستحقاق';

  @override
  String get deckOptionsReviewIntervalsAscending => 'فواصل متزايدة';

  @override
  String get deckOptionsReviewIntervalsDescending => 'فواصل متناقصة';

  @override
  String get deckOptionsReviewEaseAscending => 'سهولة متصاعدة';

  @override
  String get deckOptionsReviewEaseDescending => 'سهولة متناقصة';

  @override
  String get deckOptionsReviewDifficultyEasyFirst => 'البطاقات السهلة أولًا';

  @override
  String get deckOptionsReviewDifficultyDifficultFirst =>
      'البطاقات الصعبة أولًا';

  @override
  String get deckOptionsReviewRetrievabilityAscending =>
      'إمكانية الاسترجاع تصاعديًا';

  @override
  String get deckOptionsReviewRetrievabilityDescending =>
      'إمكانية الاسترجاع تنازليًا';

  @override
  String get deckOptionsReviewRelativeOverdueness => 'التأخر النسبي';

  @override
  String get deckOptionsReviewRandom => 'عشوائي';

  @override
  String get deckOptionsReviewAdded => 'تاريخ الإضافة';

  @override
  String get deckOptionsReviewReverseAdded => 'المضافة مؤخرًا أولًا';

  @override
  String deckOptionsUnknownDisplayOrder(int value) {
    return 'Unknown value ($value)';
  }

  @override
  String get deckOptionsAdvancedTitle => 'خيارات متقدمة';

  @override
  String get deckOptionsAdvancedRevert => 'استرجاع قيمة الإعداد الافتراضية.';

  @override
  String get deckOptionsCustomScheduling => 'جدولة مخصصة';

  @override
  String get deckOptionsCustomSchedulingTooltip =>
      'يؤثر بكل المجموعة. استخدم على مسؤوليتك الخاصة!';

  @override
  String get deckOptionsMaximumInterval => 'الفاصل الأقصى';

  @override
  String get deckOptionsHistoricalRetention => 'معدل التذكر التاريخي';

  @override
  String get deckOptionsHistoricalRetentionDescription =>
      'عدما يكون قسم من سجل مراجعاتك مفقودًا، تحتاج FSRS لملء الفراغات.\nيفترض أنك تذكرتك 90% من المعلومات في المراجعات القديمة افتراضيًا.\nإذا كان معدل تذكرك أكبر بكثير من 90% أو أقل، يسمح ضبط هذا الخيار لـFSRS  بتقريب\nالمراجعات الناقصة بشكل أفضل.\n\nقد يكون سجل مراجعاتك ناقصًا لسببين:\n1. لأنك استخدمت خيار \"تجاهل المراجعات قبل\".\n2. لأنك حذفت مراجعات لحفظ المساحة، أو استردت مواد من برنامج تكرار متباعد آخر.\n\nالسبب الأخير نادر لحد ما، لذلك من المرجح أنك لن تحتاج لضبط هذا الخيار إلا إذا استخدمت الخيار السابق.';

  @override
  String get deckOptionsHistoricalRetentionInvalid =>
      'Enter a historical retention between 50% and 100%.';

  @override
  String get deckOptionsMaximumIntervalDescription =>
      'عدد الأيام الأقصى لانتظار بطاقة مراجعة. عندما تجتاز المراجعات هذا الحد،\nيعطي كل من زري «جيد» و«سهل» الفاصل نفسه.\nكلما كان الحد أقصر، كان عبء المراجعة أكبر.';

  @override
  String get deckOptionsMaximumIntervalTooShort =>
      'لا يستحسن ضبط الفاصل الأقصى لمدة أقصر من 6 شهور.';

  @override
  String get deckOptionsStartingEase => 'السهولة الأولية';

  @override
  String get deckOptionsStartingEaseDescription =>
      'مضاعف السهولة التي تبدأ به البطاقات السهلة. بشكل افتراضي، زر «جيد»\nفي بطاقة متعلمة حديثًا يؤخر المراجعة التالية بـ 2.5 أضعاف الفاصل السابق.';

  @override
  String get deckOptionsEasyBonus => 'مكافأة البطاقات السهلة';

  @override
  String get deckOptionsEasyBonusDescription =>
      'مضاعف إضافي يطبق على فاصل بطاقة مراجعة عند\nتقييمها كسهلة.';

  @override
  String get deckOptionsIntervalModifier => 'مضاعف الفاصل';

  @override
  String get deckOptionsIntervalModifierDescription =>
      'يطبق هذا المضاعف على كل المراجعات، ويمكن تعديله بشكل طفيف\nلجعل أنكي أكثر تحفظًا أو اندفاعًا في الجدولة. انظر دليل الاستخدام\nقبل تغيير هذا الخيار.';

  @override
  String get deckOptionsHardInterval => 'فاصل البطاقات الصعبة';

  @override
  String get deckOptionsHardIntervalDescription =>
      'المضاعف المطبق على فاصل بطاقة مراجعة عند الضغط على «صعب».';

  @override
  String get deckOptionsNewInterval => 'الفاصل الجديد';

  @override
  String get deckOptionsNewIntervalDescription =>
      'المضاعف المطبق على فاصل بطاقة مراجعة عند الضغط على «مجددًا».';

  @override
  String get noteEditorSave => 'حفظ';

  @override
  String get noteEditorCancel => 'إلغاء';

  @override
  String get noteEditorAdd => 'إضافة';

  @override
  String get noteEditorDone => 'تأكيد';

  @override
  String get cardInfoTitle => 'Card info';

  @override
  String get cardInfoLoadFailed => 'Could not load card information';

  @override
  String get cardInfoNotFound => 'Card not found';

  @override
  String get cardInfoCardSection => 'بطاقة';

  @override
  String get cardInfoCardId => 'مُعرّف البطاقة';

  @override
  String get cardInfoNoteId => 'مُعرّف الملحوظة';

  @override
  String get cardInfoDeck => 'رزمة';

  @override
  String get cardInfoTemplate => 'Template index';

  @override
  String get cardInfoType => 'Card type code';

  @override
  String get cardInfoQueue => 'Queue code';

  @override
  String get cardInfoDue => 'Due value';

  @override
  String get cardInfoInterval => 'الفاصل الزمني';

  @override
  String get cardInfoReviews => 'المراجعات';

  @override
  String get cardInfoLapses => 'سقطات';

  @override
  String get cardInfoNoteSection => 'Note fields';

  @override
  String cardInfoField(int number) {
    return 'Field $number';
  }

  @override
  String get cardInfoTags => 'وسوم';

  @override
  String get cardInfoReviewHistory => 'Review history';

  @override
  String get cardInfoStatsSection => 'Core card statistics';

  @override
  String get cardInfoAdded => 'تاريخ الإضافة';

  @override
  String get cardInfoFirstReview => 'أول مراجعة';

  @override
  String get cardInfoLatestReview => 'آخر مراجعة';

  @override
  String get cardInfoDueDate => 'تاريخ الاستحقاق';

  @override
  String get cardInfoStatsInterval => 'الفاصل الزمني';

  @override
  String get cardInfoEase => 'سهولة';

  @override
  String get cardInfoStatsReviews => 'مراجعات';

  @override
  String get cardInfoStatsLapses => 'سقطات';

  @override
  String get cardInfoAverageTime => 'معدل زمن الإجابة';

  @override
  String get cardInfoTotalTime => 'الوقت الكلي';

  @override
  String get cardInfoStatsType => 'نوع البطاقة';

  @override
  String get cardInfoNotetype => 'نوع الملحوظة';

  @override
  String get cardInfoNoReviewHistory => 'No review history';

  @override
  String get cardInfoRating => 'التقييم';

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
  String get mediaCheck => 'فحص الوسائط';

  @override
  String get mediaCheckLoading => 'يتم فحص الوسائط…';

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
  String get mediaCheckDeleteUnused => 'احذف الملفات غير المستخدمة';

  @override
  String get mediaCheckConfirmTrash => 'هل تريد حذف الوسائط غير المستخدمة؟';

  @override
  String get mediaCheckTrashAvailable => 'Deleted media is in the trash.';

  @override
  String get mediaCheckRestoreTrash => 'استرجع الملفات المحذوفة';

  @override
  String get mediaCheckEmptyTrash => 'أفرغ مجلد المهملات';

  @override
  String get mediaCheckConfirmEmptyTrash =>
      'Permanently delete all files in media trash?';

  @override
  String get mediaCheckActionFailed => 'Media action failed.';

  @override
  String get mediaCheckTagMissing => 'وسم الملحوظات بوسائط مفقودة';

  @override
  String get mediaCheckMissingTag => 'وسائط-مفقودة';

  @override
  String mediaCheckTagged(int count) {
    return 'Tagged $count notes with the missing media tag.';
  }

  @override
  String get mediaCheckRetry => 'فحص الوسائط';

  @override
  String get statisticsReviewHistory => 'Review history';

  @override
  String get statisticsToday => 'اليوم';

  @override
  String get statisticsYesterday => 'البارحة';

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
  String get statisticsEaseGraph => 'أزرار الإجابة';

  @override
  String get statisticsDifficultyGraph => 'صعوبة';

  @override
  String get statisticsRetrievabilityGraph => 'إمكانية الاسترجاع';

  @override
  String get statisticsFutureDueGraph => 'Future due';

  @override
  String get statisticsHoursGraph => 'Answers by hour';

  @override
  String get statisticsReviewCountsGraph => 'Reviews by day';

  @override
  String get statisticsReviewTimeGraph => 'Review time by day';

  @override
  String get statisticsStabilityGraph => 'استقرار';

  @override
  String get statisticsTrueRetentionGraph => 'True retention';

  @override
  String get statisticsSearchHint => 'Filter with an Anki search';

  @override
  String get statisticsDeckFilter => 'Deck';

  @override
  String get statisticsAllDecks => 'All decks';

  @override
  String get statisticsRangeFilter => 'النطاق';

  @override
  String get statisticsGraphBuried => 'Buried cards';

  @override
  String get statisticsGraphSuspended => 'Suspended cards';

  @override
  String get statisticsGraphDailyLoad => 'العبء اليومي';

  @override
  String get statisticsGraphBacklog => 'المتراكمات';

  @override
  String get statisticsPeriodToday => 'Today';

  @override
  String get statisticsPeriodYesterday => 'البارحة';

  @override
  String get statisticsPeriodWeek => 'آخر أسبوع';

  @override
  String get statisticsPeriodMonth => 'آخر شهر';

  @override
  String get statisticsPeriodThreeMonths => '3 months';

  @override
  String get statisticsPeriodYear => 'آخر سنة';

  @override
  String get statisticsPeriodAllTime => 'كل الوقت';

  @override
  String get statisticsTypeLearning => 'في طور التعلم';

  @override
  String get statisticsTypeRelearning => 'في طور إعادة التعلم';

  @override
  String get statisticsTypeYoung => 'يافعة';

  @override
  String get statisticsTypeMature => 'ناضجة';

  @override
  String get statisticsTypeFiltered => 'مفلتر';

  @override
  String get statisticsHoursTotal => 'إجمالي';

  @override
  String get statisticsHoursCorrect => 'Correct';

  @override
  String get statisticsRetentionPassed => 'ناجح';

  @override
  String get statisticsRetentionFailed => 'فاشل';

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
  String get statisticsSavePdf => 'حفظ كـ PDF';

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
  String get statisticsPrintAverage => 'المعدل';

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
  String get statisticsPrintYes => 'نعم';

  @override
  String get statisticsPrintNo => 'لا';

  @override
  String get emptyCardsTitle => 'بطاقات فارغة';

  @override
  String get emptyCardsFindingReport => 'Looking for empty cards…';

  @override
  String get emptyCardsNotFound => 'لا بطاقات فارغة.';

  @override
  String get emptyCardsPreserveNotes =>
      'Keep one card for notes with no valid cards';

  @override
  String get emptyCardsDelete => 'احذف البطاقات الفارغة';

  @override
  String get emptyCardsDeleteConfirmation =>
      'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.';

  @override
  String get emptyCardsDeleting => 'يجري الحذف...';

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
