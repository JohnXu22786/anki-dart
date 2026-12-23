// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_af.dart';
import 'app_localizations_am.dart';
import 'app_localizations_ar.dart';
import 'app_localizations_az.dart';
import 'app_localizations_be.dart';
import 'app_localizations_bg.dart';
import 'app_localizations_bn.dart';
import 'app_localizations_ca.dart';
import 'app_localizations_ckb.dart';
import 'app_localizations_cs.dart';
import 'app_localizations_da.dart';
import 'app_localizations_de.dart';
import 'app_localizations_el.dart';
import 'app_localizations_en.dart';
import 'app_localizations_eo.dart';
import 'app_localizations_es.dart';
import 'app_localizations_et.dart';
import 'app_localizations_eu.dart';
import 'app_localizations_fa.dart';
import 'app_localizations_fi.dart';
import 'app_localizations_fil.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_fy.dart';
import 'app_localizations_ga.dart';
import 'app_localizations_gl.dart';
import 'app_localizations_got.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_he.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_hr.dart';
import 'app_localizations_hu.dart';
import 'app_localizations_hy.dart';
import 'app_localizations_id.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ka.dart';
import 'app_localizations_kk.dart';
import 'app_localizations_km.dart';
import 'app_localizations_kn.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_ku.dart';
import 'app_localizations_ky.dart';
import 'app_localizations_lt.dart';
import 'app_localizations_lv.dart';
import 'app_localizations_mk.dart';
import 'app_localizations_ml.dart';
import 'app_localizations_mn.dart';
import 'app_localizations_mr.dart';
import 'app_localizations_ms.dart';
import 'app_localizations_my.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_nn.dart';
import 'app_localizations_no.dart';
import 'app_localizations_or.dart';
import 'app_localizations_pa.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ro.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_sat.dart';
import 'app_localizations_sc.dart';
import 'app_localizations_sk.dart';
import 'app_localizations_sl.dart';
import 'app_localizations_sq.dart';
import 'app_localizations_sr.dart';
import 'app_localizations_sv.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_te.dart';
import 'app_localizations_th.dart';
import 'app_localizations_ti.dart';
import 'app_localizations_tl.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_tt.dart';
import 'app_localizations_ug.dart';
import 'app_localizations_uk.dart';
import 'app_localizations_ur.dart';
import 'app_localizations_uz.dart';
import 'app_localizations_vi.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('af'),
    Locale('am'),
    Locale('ar'),
    Locale('az'),
    Locale('be'),
    Locale('bg'),
    Locale('bn'),
    Locale('ca'),
    Locale('ckb'),
    Locale('cs'),
    Locale('da'),
    Locale('de'),
    Locale('el'),
    Locale('en'),
    Locale('eo'),
    Locale('es'),
    Locale('es', 'AR'),
    Locale('es', 'ES'),
    Locale('et'),
    Locale('eu'),
    Locale('fa'),
    Locale('fi'),
    Locale('fil'),
    Locale('fr'),
    Locale('fy'),
    Locale('ga'),
    Locale('gl'),
    Locale('got'),
    Locale('gu'),
    Locale('he'),
    Locale('hi'),
    Locale('hr'),
    Locale('hu'),
    Locale('hy'),
    Locale('id'),
    Locale('it'),
    Locale('ja'),
    Locale('ka'),
    Locale('kk'),
    Locale('km'),
    Locale('kn'),
    Locale('ko'),
    Locale('ku'),
    Locale('ky'),
    Locale('lt'),
    Locale('lv'),
    Locale('mk'),
    Locale('ml'),
    Locale('mn'),
    Locale('mr'),
    Locale('ms'),
    Locale('my'),
    Locale('nl'),
    Locale('nn'),
    Locale('no'),
    Locale('or'),
    Locale('pa'),
    Locale('pl'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('pt', 'PT'),
    Locale('ro'),
    Locale('ru'),
    Locale('sat'),
    Locale('sc'),
    Locale('sk'),
    Locale('sl'),
    Locale('sq'),
    Locale('sr'),
    Locale('sv'),
    Locale('ta'),
    Locale('te'),
    Locale('th'),
    Locale('ti'),
    Locale('tl'),
    Locale('tr'),
    Locale('tt'),
    Locale('ug'),
    Locale('uk'),
    Locale('ur'),
    Locale('uz'),
    Locale('vi'),
    Locale('zh'),
    Locale('zh', 'CN'),
    Locale('zh', 'TW'),
  ];

  /// No description provided for @displayImportInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid value'**
  String get displayImportInvalid;

  /// No description provided for @displayImportDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate setting'**
  String get displayImportDuplicate;

  /// No description provided for @displayImportKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep current setting'**
  String get displayImportKeep;

  /// No description provided for @noteMediaRecovery.
  ///
  /// In en, this message translates to:
  /// **'Images are stored separately. If you discard this edit, check for unused files in Media Check before removing anything.'**
  String get noteMediaRecovery;

  /// No description provided for @htmlPasteFailed.
  ///
  /// In en, this message translates to:
  /// **'Cannot paste HTML. Allow clipboard access or copy HTML source (up to 1 MiB, local images only).'**
  String get htmlPasteFailed;

  /// No description provided for @displayUnknownKeys.
  ///
  /// In en, this message translates to:
  /// **'Unknown settings'**
  String get displayUnknownKeys;

  /// No description provided for @displaySkippedKeys.
  ///
  /// In en, this message translates to:
  /// **'Invalid, duplicate or already configured'**
  String get displaySkippedKeys;

  /// No description provided for @reviewResetProgress.
  ///
  /// In en, this message translates to:
  /// **'Reset progress'**
  String get reviewResetProgress;

  /// No description provided for @controlsBuryNote.
  ///
  /// In en, this message translates to:
  /// **'Bury note'**
  String get controlsBuryNote;

  /// No description provided for @controlsShowHint.
  ///
  /// In en, this message translates to:
  /// **'Show hint'**
  String get controlsShowHint;

  /// No description provided for @controlsAllHints.
  ///
  /// In en, this message translates to:
  /// **'Show all hints'**
  String get controlsAllHints;

  /// No description provided for @controlsPageUp.
  ///
  /// In en, this message translates to:
  /// **'Page up'**
  String get controlsPageUp;

  /// No description provided for @controlsPageDown.
  ///
  /// In en, this message translates to:
  /// **'Page down'**
  String get controlsPageDown;

  /// No description provided for @displayHeading.
  ///
  /// In en, this message translates to:
  /// **'Reading and display'**
  String get displayHeading;

  /// No description provided for @displayCard.
  ///
  /// In en, this message translates to:
  /// **'Card text size'**
  String get displayCard;

  /// No description provided for @displayImage.
  ///
  /// In en, this message translates to:
  /// **'Image size'**
  String get displayImage;

  /// No description provided for @displayButtons.
  ///
  /// In en, this message translates to:
  /// **'Answer button size'**
  String get displayButtons;

  /// No description provided for @displayAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep screen on during review'**
  String get displayAwake;

  /// No description provided for @displayAwakeHelp.
  ///
  /// In en, this message translates to:
  /// **'Only while the review is visible. Device and browser power settings may override this.'**
  String get displayAwakeHelp;

  /// No description provided for @displayUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device could not change the screen wake lock.'**
  String get displayUnavailable;

  /// No description provided for @displayDefault.
  ///
  /// In en, this message translates to:
  /// **'Reset to 100%'**
  String get displayDefault;

  /// No description provided for @controlsFlip.
  ///
  /// In en, this message translates to:
  /// **'Flip current card'**
  String get controlsFlip;

  /// No description provided for @controlsCapture.
  ///
  /// In en, this message translates to:
  /// **'Press a key (A–Z, 1–7 or F5)'**
  String get controlsCapture;

  /// No description provided for @controlsUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported action. Only listed commands are available. Script commands are disabled.'**
  String get controlsUnsupported;

  /// No description provided for @controlsTitle.
  ///
  /// In en, this message translates to:
  /// **'Review and preview controls'**
  String get controlsTitle;

  /// No description provided for @controlsHelp.
  ///
  /// In en, this message translates to:
  /// **'Custom shortcuts replace the same input on both sides. Reset restores previous bindings. Enable gestures separately for review.'**
  String get controlsHelp;

  /// No description provided for @controlsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset shortcuts and toolbar'**
  String get controlsReset;

  /// No description provided for @controlsToolbar.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get controlsToolbar;

  /// No description provided for @controlsMark.
  ///
  /// In en, this message translates to:
  /// **'Toggle mark'**
  String get controlsMark;

  /// No description provided for @controlsUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo review'**
  String get controlsUndo;

  /// No description provided for @controlsRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo review'**
  String get controlsRedo;

  /// No description provided for @controlsBury.
  ///
  /// In en, this message translates to:
  /// **'Bury card'**
  String get controlsBury;

  /// No description provided for @controlsSuspendNote.
  ///
  /// In en, this message translates to:
  /// **'Suspend note'**
  String get controlsSuspendNote;

  /// No description provided for @controlsSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend card'**
  String get controlsSuspend;

  /// No description provided for @controlsLeft.
  ///
  /// In en, this message translates to:
  /// **'Swipe left'**
  String get controlsLeft;

  /// No description provided for @controlsRight.
  ///
  /// In en, this message translates to:
  /// **'Swipe right'**
  String get controlsRight;

  /// No description provided for @controlsDouble.
  ///
  /// In en, this message translates to:
  /// **'Double tap'**
  String get controlsDouble;

  /// No description provided for @controlsOriginal.
  ///
  /// In en, this message translates to:
  /// **'Use original binding'**
  String get controlsOriginal;

  /// No description provided for @controlsReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace this shortcut on both sides?'**
  String get controlsReplace;

  /// No description provided for @controlsApply.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get controlsApply;

  /// No description provided for @controlsReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay first audio track'**
  String get controlsReplay;

  /// No description provided for @boardWidth.
  ///
  /// In en, this message translates to:
  /// **'Stroke width'**
  String get boardWidth;

  /// No description provided for @boardPosition.
  ///
  /// In en, this message translates to:
  /// **'Toolbar position'**
  String get boardPosition;

  /// No description provided for @boardLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get boardLeft;

  /// No description provided for @boardRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get boardRight;

  /// No description provided for @boardOpen.
  ///
  /// In en, this message translates to:
  /// **'Whiteboard'**
  String get boardOpen;

  /// No description provided for @boardHide.
  ///
  /// In en, this message translates to:
  /// **'Hide whiteboard'**
  String get boardHide;

  /// No description provided for @boardPen.
  ///
  /// In en, this message translates to:
  /// **'Pen color'**
  String get boardPen;

  /// No description provided for @boardErase.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get boardErase;

  /// No description provided for @boardUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo stroke'**
  String get boardUndo;

  /// No description provided for @boardRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo stroke'**
  String get boardRedo;

  /// No description provided for @boardClear.
  ///
  /// In en, this message translates to:
  /// **'Clear whiteboard'**
  String get boardClear;

  /// No description provided for @boardStylus.
  ///
  /// In en, this message translates to:
  /// **'Stylus only'**
  String get boardStylus;

  /// No description provided for @boardSave.
  ///
  /// In en, this message translates to:
  /// **'Save drawing as PNG'**
  String get boardSave;

  /// No description provided for @boardFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the drawing.'**
  String get boardFailed;

  /// No description provided for @boardBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get boardBlue;

  /// No description provided for @boardRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get boardRed;

  /// No description provided for @boardGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get boardGreen;

  /// No description provided for @sharedOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser.'**
  String get sharedOpenFailed;

  /// No description provided for @sharedDownloadHelp.
  ///
  /// In en, this message translates to:
  /// **'Download a shared deck in your browser, then select the saved .apkg file here.'**
  String get sharedDownloadHelp;

  /// No description provided for @maskRectangle.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get maskRectangle;

  /// No description provided for @maskPolygonHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap at least three corners in order, then save.'**
  String get maskPolygonHelp;

  /// No description provided for @maskTransform.
  ///
  /// In en, this message translates to:
  /// **'Transform image'**
  String get maskTransform;

  /// No description provided for @maskClockwise.
  ///
  /// In en, this message translates to:
  /// **'Rotate clockwise'**
  String get maskClockwise;

  /// No description provided for @maskHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Flip horizontally'**
  String get maskHorizontal;

  /// No description provided for @maskVertical.
  ///
  /// In en, this message translates to:
  /// **'Flip vertically'**
  String get maskVertical;

  /// No description provided for @maskTrim.
  ///
  /// In en, this message translates to:
  /// **'Crop to all masks'**
  String get maskTrim;

  /// No description provided for @maskEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit masks'**
  String get maskEdit;

  /// No description provided for @maskNext.
  ///
  /// In en, this message translates to:
  /// **'Next mask'**
  String get maskNext;

  /// No description provided for @maskResize.
  ///
  /// In en, this message translates to:
  /// **'Resize mask'**
  String get maskResize;

  /// No description provided for @maskUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get maskUndo;

  /// No description provided for @maskRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get maskRedo;

  /// No description provided for @maskEllipse.
  ///
  /// In en, this message translates to:
  /// **'Ellipse'**
  String get maskEllipse;

  /// No description provided for @maskPolygon.
  ///
  /// In en, this message translates to:
  /// **'Polygon'**
  String get maskPolygon;

  /// No description provided for @maskText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get maskText;

  /// No description provided for @maskGroup.
  ///
  /// In en, this message translates to:
  /// **'Card group'**
  String get maskGroup;

  /// No description provided for @maskError.
  ///
  /// In en, this message translates to:
  /// **'Select a readable image and supported masks. The draft was left unchanged.'**
  String get maskError;

  /// No description provided for @templateLocate.
  ///
  /// In en, this message translates to:
  /// **'Show template error'**
  String get templateLocate;

  /// No description provided for @templateRenderFailed.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable. Check the sample note and template support.'**
  String get templateRenderFailed;

  /// No description provided for @templateLive.
  ///
  /// In en, this message translates to:
  /// **'Live preview'**
  String get templateLive;

  /// No description provided for @templateSyntax.
  ///
  /// In en, this message translates to:
  /// **'Check the highlighted template tag and its matching delimiter.'**
  String get templateSyntax;

  /// No description provided for @reviewerBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get reviewerBack;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Anki'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Set up storage to create your first profile and begin using Anki.'**
  String get welcomeBody;

  /// No description provided for @setupAnki.
  ///
  /// In en, this message translates to:
  /// **'Set up Anki'**
  String get setupAnki;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @storageSetupFailed.
  ///
  /// In en, this message translates to:
  /// **'Storage setup failed'**
  String get storageSetupFailed;

  /// No description provided for @collectionOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Collection could not be opened'**
  String get collectionOpenFailed;

  /// No description provided for @webProfileSecureOriginRequired.
  ///
  /// In en, this message translates to:
  /// **'Anki Web needs a secure browser origin (HTTPS or localhost) to safely open browser-local collection data. Browser storage is scoped to the exact scheme, host, and port, so opening this app at a different URL will not move your collection. Keep this origin’s site data intact until you have a migration plan; your collection remains stored in this browser profile.'**
  String get webProfileSecureOriginRequired;

  /// No description provided for @webProfileLocksUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This browser does not support the tab locks Anki Web needs to protect browser-local collection data. Use a current browser on the same secure origin. Browser storage is scoped to the exact scheme, host, and port; keep this origin’s site data intact until you have a migration plan. Your collection remains stored in this browser profile.'**
  String get webProfileLocksUnavailable;

  /// No description provided for @webProfileAlreadyOpen.
  ///
  /// In en, this message translates to:
  /// **'This profile is already open in another browser tab. Close that tab before opening this collection here.'**
  String get webProfileAlreadyOpen;

  /// No description provided for @automaticBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup failed: {error}'**
  String automaticBackupFailed(Object error);

  /// No description provided for @backupHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get backupHistoryTitle;

  /// No description provided for @backupHistorySummary.
  ///
  /// In en, this message translates to:
  /// **'View and create collection backups'**
  String get backupHistorySummary;

  /// No description provided for @backupWebSummary.
  ///
  /// In en, this message translates to:
  /// **'Browser-local collection snapshots'**
  String get backupWebSummary;

  /// No description provided for @portableNotice.
  ///
  /// In en, this message translates to:
  /// **'Unencrypted backups include media. Restore .ankibackup (128 MiB) or schema 18 .colpkg (64 MiB, 16 MiB per media file). Restoring replaces the entire profile collection and media.'**
  String get portableNotice;

  /// No description provided for @csvPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get csvPreviewTitle;

  /// No description provided for @csvPreviewDelimiter.
  ///
  /// In en, this message translates to:
  /// **'Delimiter'**
  String get csvPreviewDelimiter;

  /// No description provided for @csvPreviewTab.
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get csvPreviewTab;

  /// No description provided for @csvPreviewComma.
  ///
  /// In en, this message translates to:
  /// **'Comma'**
  String get csvPreviewComma;

  /// No description provided for @csvPreviewSemicolon.
  ///
  /// In en, this message translates to:
  /// **'Semicolon'**
  String get csvPreviewSemicolon;

  /// No description provided for @csvPreviewPipe.
  ///
  /// In en, this message translates to:
  /// **'Pipe'**
  String get csvPreviewPipe;

  /// No description provided for @csvPreviewColon.
  ///
  /// In en, this message translates to:
  /// **'Colon'**
  String get csvPreviewColon;

  /// No description provided for @csvPreviewSpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get csvPreviewSpace;

  /// No description provided for @csvPreviewPreviewError.
  ///
  /// In en, this message translates to:
  /// **'Could not preview this delimiter: {error}'**
  String csvPreviewPreviewError(Object error);

  /// No description provided for @csvPreviewDuplicates.
  ///
  /// In en, this message translates to:
  /// **'Duplicate notes'**
  String get csvPreviewDuplicates;

  /// No description provided for @csvPreviewUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update existing notes'**
  String get csvPreviewUpdate;

  /// No description provided for @csvPreviewKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep existing notes'**
  String get csvPreviewKeep;

  /// No description provided for @csvPreviewDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Import as duplicates'**
  String get csvPreviewDuplicate;

  /// No description provided for @csvPreviewDeckId.
  ///
  /// In en, this message translates to:
  /// **'Destination deck ID'**
  String get csvPreviewDeckId;

  /// No description provided for @csvPreviewNoteTypeId.
  ///
  /// In en, this message translates to:
  /// **'Note type ID'**
  String get csvPreviewNoteTypeId;

  /// No description provided for @csvPreviewFields.
  ///
  /// In en, this message translates to:
  /// **'Field columns (1-based, comma separated)'**
  String get csvPreviewFields;

  /// No description provided for @csvPreviewUnmapped.
  ///
  /// In en, this message translates to:
  /// **'Use 0 for an unmapped field.'**
  String get csvPreviewUnmapped;

  /// No description provided for @csvPreviewSubmit.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get csvPreviewSubmit;

  /// No description provided for @csvDeckColumn.
  ///
  /// In en, this message translates to:
  /// **'Deck (per row)'**
  String get csvDeckColumn;

  /// No description provided for @csvTypeColumn.
  ///
  /// In en, this message translates to:
  /// **'Note type (per row)'**
  String get csvTypeColumn;

  /// No description provided for @csvColumns.
  ///
  /// In en, this message translates to:
  /// **'Columns: {labels}'**
  String csvColumns(String labels);

  /// No description provided for @csvDestinationError.
  ///
  /// In en, this message translates to:
  /// **'Check the deck, note type and field mapping for CSV row {row}.'**
  String csvDestinationError(int row);

  /// No description provided for @coreReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace collection?'**
  String get coreReplaceTitle;

  /// No description provided for @coreReplaceWarning.
  ///
  /// In en, this message translates to:
  /// **'This replaces the active collection. Wait for Anki Core to finish. If the import fails, some media files may already have changed.'**
  String get coreReplaceWarning;

  /// No description provided for @coreReplaceAction.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get coreReplaceAction;

  /// No description provided for @packageUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This device cannot import Anki packages.'**
  String get packageUnsupported;

  /// No description provided for @restoreCollectionHint.
  ///
  /// In en, this message translates to:
  /// **'To replace the collection, open Backup history and choose Restore from file.'**
  String get restoreCollectionHint;

  /// No description provided for @importDeckConflict.
  ///
  /// In en, this message translates to:
  /// **'Row {row} targets {deck}. Remove the conflicting deck override in the card template before importing.'**
  String importDeckConflict(int row, String deck);

  /// No description provided for @packageRecovery.
  ///
  /// In en, this message translates to:
  /// **'The collection is closed. Reload when browser storage is available to reopen it.'**
  String get packageRecovery;

  /// No description provided for @packageLimitCards.
  ///
  /// In en, this message translates to:
  /// **'APKG limit: 200,000 cards. Reduce the count or split the export.'**
  String get packageLimitCards;

  /// No description provided for @packageLimitNotes.
  ///
  /// In en, this message translates to:
  /// **'APKG limit: 100,000 notes. Reduce the count or split the export.'**
  String get packageLimitNotes;

  /// No description provided for @packageLimitDecks.
  ///
  /// In en, this message translates to:
  /// **'APKG limit: 10,000 decks. Reduce the count or split the export.'**
  String get packageLimitDecks;

  /// No description provided for @packageLimitTypes.
  ///
  /// In en, this message translates to:
  /// **'APKG limit: 100 note types. Reduce the count or split the export.'**
  String get packageLimitTypes;

  /// No description provided for @packageLimitTags.
  ///
  /// In en, this message translates to:
  /// **'APKG limit: 500,000 tags. Reduce the count or split the export.'**
  String get packageLimitTags;

  /// No description provided for @packageLimitNoteTags.
  ///
  /// In en, this message translates to:
  /// **'APKG limit: 10,000 tags per note. Reduce the count or split the export.'**
  String get packageLimitNoteTags;

  /// No description provided for @packageLimitFields.
  ///
  /// In en, this message translates to:
  /// **'APKG limit: 200 fields and 200 templates across the entire package. Reduce the count or split the export.'**
  String get packageLimitFields;

  /// No description provided for @packageEntries.
  ///
  /// In en, this message translates to:
  /// **'Packages support 2,048 entries, including up to 2,044 media files in modern packages. Reduce the media count or use a portable backup.'**
  String get packageEntries;

  /// No description provided for @packageCapacity.
  ///
  /// In en, this message translates to:
  /// **'Check available browser storage. The limits are 64 MiB for packages, 16 MiB per package media file and 128 MiB for portable backups.'**
  String get packageCapacity;

  /// No description provided for @packageScheduling.
  ///
  /// In en, this message translates to:
  /// **'Restore a full COLPKG to keep scheduling and history, or export the deck without scheduling.'**
  String get packageScheduling;

  /// No description provided for @packageDecks.
  ///
  /// In en, this message translates to:
  /// **'Create matching normal decks before importing. Cards of one note must stay in one deck.'**
  String get packageDecks;

  /// No description provided for @packageTypes.
  ///
  /// In en, this message translates to:
  /// **'Create matching note types with the same field order and templates before importing.'**
  String get packageTypes;

  /// No description provided for @packageInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the backup format and integrity. Only schema 18 packages are supported.'**
  String get packageInvalid;

  /// No description provided for @packageConflict.
  ///
  /// In en, this message translates to:
  /// **'Package media would overwrite an existing file. Resolve the name conflict and try again.'**
  String get packageConflict;

  /// No description provided for @packageSize.
  ///
  /// In en, this message translates to:
  /// **'APKG files are limited to 64 MiB.'**
  String get packageSize;

  /// No description provided for @downloadColpkg.
  ///
  /// In en, this message translates to:
  /// **'Download Anki collection (.colpkg)'**
  String get downloadColpkg;

  /// No description provided for @portableDownload.
  ///
  /// In en, this message translates to:
  /// **'Download with media'**
  String get portableDownload;

  /// No description provided for @portableImport.
  ///
  /// In en, this message translates to:
  /// **'Restore from file'**
  String get portableImport;

  /// No description provided for @portableReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace this profile’s collection and media? Unsaved changes will be lost. Only open a trusted backup.'**
  String get portableReplace;

  /// No description provided for @backupWebNotice.
  ///
  /// In en, this message translates to:
  /// **'Snapshots stay in this browser profile. Regular snapshots omit media. Browser storage limits apply. Download a backup with media and keep it outside this browser.'**
  String get backupWebNotice;

  /// No description provided for @backupCreateNow.
  ///
  /// In en, this message translates to:
  /// **'Create backup now'**
  String get backupCreateNow;

  /// No description provided for @backupHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No backups found for this profile.'**
  String get backupHistoryEmpty;

  /// No description provided for @backupHistoryLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load backups: {error}'**
  String backupHistoryLoadFailed(Object error);

  /// No description provided for @backupCreated.
  ///
  /// In en, this message translates to:
  /// **'Backup created'**
  String get backupCreated;

  /// No description provided for @backupSkipped.
  ///
  /// In en, this message translates to:
  /// **'No backup was created; the latest backup is still current.'**
  String get backupSkipped;

  /// No description provided for @backupCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create backup: {error}'**
  String backupCreateFailed(Object error);

  /// No description provided for @backupRestoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore backup?'**
  String get backupRestoreConfirmTitle;

  /// No description provided for @backupRestoreConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Restore {name} from {date}? This no-media backup replaces the collection\'s current data.'**
  String backupRestoreConfirmBody(Object date, Object name);

  /// No description provided for @backupRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestoreAction;

  /// No description provided for @backupRestoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get backupRestoreSuccess;

  /// No description provided for @backupRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore backup: {error}'**
  String backupRestoreFailed(Object error);

  /// No description provided for @backupFileSize.
  ///
  /// In en, this message translates to:
  /// **'{size} · {date}'**
  String backupFileSize(Object date, Object size);

  /// No description provided for @collectionDefaultDeck.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get collectionDefaultDeck;

  /// No description provided for @collectionBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get collectionBasic;

  /// No description provided for @collectionBasicTyping.
  ///
  /// In en, this message translates to:
  /// **'Basic (type answer)'**
  String get collectionBasicTyping;

  /// No description provided for @collectionBasicReversed.
  ///
  /// In en, this message translates to:
  /// **'Basic (and reversed card)'**
  String get collectionBasicReversed;

  /// No description provided for @collectionBasicOptionalReversed.
  ///
  /// In en, this message translates to:
  /// **'Basic (optional reversed card)'**
  String get collectionBasicOptionalReversed;

  /// No description provided for @collectionCloze.
  ///
  /// In en, this message translates to:
  /// **'Cloze'**
  String get collectionCloze;

  /// No description provided for @collectionFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get collectionFront;

  /// No description provided for @collectionBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get collectionBack;

  /// No description provided for @collectionAddReverse.
  ///
  /// In en, this message translates to:
  /// **'Add Reverse'**
  String get collectionAddReverse;

  /// No description provided for @collectionText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get collectionText;

  /// No description provided for @collectionBackExtra.
  ///
  /// In en, this message translates to:
  /// **'Back Extra'**
  String get collectionBackExtra;

  /// No description provided for @collectionComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get collectionComments;

  /// No description provided for @collectionCardOne.
  ///
  /// In en, this message translates to:
  /// **'Card 1'**
  String get collectionCardOne;

  /// No description provided for @collectionCardTwo.
  ///
  /// In en, this message translates to:
  /// **'Card 2'**
  String get collectionCardTwo;

  /// No description provided for @collectionImageOcclusion.
  ///
  /// In en, this message translates to:
  /// **'Image Occlusion'**
  String get collectionImageOcclusion;

  /// No description provided for @collectionOcclusions.
  ///
  /// In en, this message translates to:
  /// **'Occlusions'**
  String get collectionOcclusions;

  /// No description provided for @collectionImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get collectionImage;

  /// No description provided for @collectionHeader.
  ///
  /// In en, this message translates to:
  /// **'Header'**
  String get collectionHeader;

  /// No description provided for @collectionToggleMasks.
  ///
  /// In en, this message translates to:
  /// **'Toggle Masks'**
  String get collectionToggleMasks;

  /// No description provided for @collectionImageOcclusionError.
  ///
  /// In en, this message translates to:
  /// **'Error loading Image Occlusion'**
  String get collectionImageOcclusionError;

  /// No description provided for @startupCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Startup setup status could not be checked'**
  String get startupCheckFailed;

  /// No description provided for @profileLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Profiles could not be loaded'**
  String get profileLoadFailed;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Anki'**
  String get homeTitle;

  /// No description provided for @preferencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferencesTitle;

  /// No description provided for @preferencesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading preferences'**
  String get preferencesLoading;

  /// No description provided for @preferencesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Preferences could not be loaded: {error}'**
  String preferencesLoadFailed(String error);

  /// No description provided for @preferencesSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Preference could not be saved: {error}'**
  String preferencesSaveFailed(String error);

  /// No description provided for @preferencesGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get preferencesGeneral;

  /// No description provided for @preferencesTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get preferencesTheme;

  /// No description provided for @preferencesThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get preferencesThemeSystem;

  /// No description provided for @preferencesThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get preferencesThemeLight;

  /// No description provided for @preferencesThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get preferencesThemeDark;

  /// No description provided for @preferencesLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get preferencesLanguage;

  /// No description provided for @preferencesLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get preferencesLanguageSystem;

  /// No description provided for @preferencesAccessibility.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get preferencesAccessibility;

  /// No description provided for @preferencesBrowser.
  ///
  /// In en, this message translates to:
  /// **'Card Browser'**
  String get preferencesBrowser;

  /// No description provided for @preferencesBrowserFontSize.
  ///
  /// In en, this message translates to:
  /// **'Browser font size'**
  String get preferencesBrowserFontSize;

  /// No description provided for @preferencesShowBrowserMediaFilenames.
  ///
  /// In en, this message translates to:
  /// **'Display media filenames in Browser fields'**
  String get preferencesShowBrowserMediaFilenames;

  /// No description provided for @preferencesControls.
  ///
  /// In en, this message translates to:
  /// **'Controls'**
  String get preferencesControls;

  /// No description provided for @preferencesGestures.
  ///
  /// In en, this message translates to:
  /// **'Enable gestures'**
  String get preferencesGestures;

  /// No description provided for @preferencesGesturesSummary.
  ///
  /// In en, this message translates to:
  /// **'Use configured touch gestures to operate the Reviewer.'**
  String get preferencesGesturesSummary;

  /// No description provided for @preferencesReviewer.
  ///
  /// In en, this message translates to:
  /// **'Study screen'**
  String get preferencesReviewer;

  /// No description provided for @preferencesShowAudioPlayButtons.
  ///
  /// In en, this message translates to:
  /// **'Show audio replay control'**
  String get preferencesShowAudioPlayButtons;

  /// No description provided for @preferencesShowAudioPlayButtonsSummary.
  ///
  /// In en, this message translates to:
  /// **'Show the replay control when the current card side has audio.'**
  String get preferencesShowAudioPlayButtonsSummary;

  /// No description provided for @preferencesShowAnswerButtons.
  ///
  /// In en, this message translates to:
  /// **'Show answer buttons'**
  String get preferencesShowAnswerButtons;

  /// No description provided for @preferencesHideHardAndEasy.
  ///
  /// In en, this message translates to:
  /// **'Hide Hard and Easy buttons'**
  String get preferencesHideHardAndEasy;

  /// No description provided for @preferencesCenterVertically.
  ///
  /// In en, this message translates to:
  /// **'Center card content vertically'**
  String get preferencesCenterVertically;

  /// No description provided for @preferencesAnswerButtonPosition.
  ///
  /// In en, this message translates to:
  /// **'Answer button position'**
  String get preferencesAnswerButtonPosition;

  /// No description provided for @preferencesPositionTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get preferencesPositionTop;

  /// No description provided for @preferencesPositionBottom.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get preferencesPositionBottom;

  /// No description provided for @preferencesPositionHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get preferencesPositionHidden;

  /// No description provided for @preferencesShowTopbar.
  ///
  /// In en, this message translates to:
  /// **'Show Reviewer toolbar'**
  String get preferencesShowTopbar;

  /// No description provided for @preferencesCornerGestures.
  ///
  /// In en, this message translates to:
  /// **'Nine-point touch gestures'**
  String get preferencesCornerGestures;

  /// No description provided for @preferencesCornerGesturesSummary.
  ///
  /// In en, this message translates to:
  /// **'Enable tap gestures in the corners and center of the card.'**
  String get preferencesCornerGesturesSummary;

  /// No description provided for @preferencesSwipeSensitivity.
  ///
  /// In en, this message translates to:
  /// **'Swipe sensitivity'**
  String get preferencesSwipeSensitivity;

  /// No description provided for @preferencesDoubleTapTimeout.
  ///
  /// In en, this message translates to:
  /// **'Double tap time interval'**
  String get preferencesDoubleTapTimeout;

  /// No description provided for @activeProfile.
  ///
  /// In en, this message translates to:
  /// **'Active profile: {name}'**
  String activeProfile(String name);

  /// No description provided for @profiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get profiles;

  /// No description provided for @switchProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch profile'**
  String get switchProfileTitle;

  /// No description provided for @addProfile.
  ///
  /// In en, this message translates to:
  /// **'Add profile'**
  String get addProfile;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Profile name'**
  String get profileName;

  /// No description provided for @profileNameEmptyError.
  ///
  /// In en, this message translates to:
  /// **'Profile name can’t be empty'**
  String get profileNameEmptyError;

  /// No description provided for @profileNameTooLongError.
  ///
  /// In en, this message translates to:
  /// **'Profile name must be {limit} characters or fewer'**
  String profileNameTooLongError(int limit);

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// AnkiDroid 2.25.3 resource menu_add from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get deckPickerAdd;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// AnkiDroid 2.25.3 title_activity_template_editor from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Card types'**
  String get cardTemplateEditorTitle;

  /// No description provided for @cardTemplate.
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get cardTemplate;

  /// No description provided for @cardTemplateFrontTab.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get cardTemplateFrontTab;

  /// No description provided for @cardTemplateBackTab.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get cardTemplateBackTab;

  /// No description provided for @cardTemplateStylingTab.
  ///
  /// In en, this message translates to:
  /// **'Styling'**
  String get cardTemplateStylingTab;

  /// Flutter-owned template ordering control; no exact matching AnkiDroid source resource.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get cardTemplateMoveUp;

  /// Flutter-owned template ordering control; no exact matching AnkiDroid source resource.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get cardTemplateMoveDown;

  /// AnkiDroid 2.25.3 resource card_template_editor_insert_field from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Insert field'**
  String get cardTemplateInsertField;

  /// Flutter-owned template editor action; no exact matching AnkiDroid source resource.
  ///
  /// In en, this message translates to:
  /// **'Restore stock templates'**
  String get cardTemplateRestoreStock;

  /// Flutter-owned confirmation copy for the template editor.
  ///
  /// In en, this message translates to:
  /// **'Restore the original stock templates?'**
  String get cardTemplateRestoreStockConfirm;

  /// No description provided for @previewMediaUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Some media cannot be played here.'**
  String get previewMediaUnavailable;

  /// No description provided for @reviewScriptUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Card scripts do not run during review.'**
  String get reviewScriptUnavailable;

  /// No description provided for @previewScriptWarning.
  ///
  /// In en, this message translates to:
  /// **'This preview runs JavaScript and may load external content. Only open content you trust.'**
  String get previewScriptWarning;

  /// No description provided for @previewAllowScript.
  ///
  /// In en, this message translates to:
  /// **'Run this preview'**
  String get previewAllowScript;

  /// No description provided for @templateOverrides.
  ///
  /// In en, this message translates to:
  /// **'Deck and browser formats'**
  String get templateOverrides;

  /// No description provided for @templateTarget.
  ///
  /// In en, this message translates to:
  /// **'Deck for new cards'**
  String get templateTarget;

  /// No description provided for @templateBrowserHelp.
  ///
  /// In en, this message translates to:
  /// **'Browser only. Leave a side blank to use the regular template.'**
  String get templateBrowserHelp;

  /// No description provided for @cardTemplateQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question template'**
  String get cardTemplateQuestion;

  /// No description provided for @cardTemplateAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer template'**
  String get cardTemplateAnswer;

  /// No description provided for @cardTemplateCss.
  ///
  /// In en, this message translates to:
  /// **'Template CSS'**
  String get cardTemplateCss;

  /// No description provided for @cardTemplateSaved.
  ///
  /// In en, this message translates to:
  /// **'Card templates saved.'**
  String get cardTemplateSaved;

  /// No description provided for @cardTemplateDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved changes?'**
  String get cardTemplateDiscardTitle;

  /// No description provided for @cardTemplateDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Your card template edits have not been saved.'**
  String get cardTemplateDiscardBody;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get discardChanges;

  /// AnkiDroid 2.25.3 model_browser_template from 17-model-manager.xml.
  ///
  /// In en, this message translates to:
  /// **'Edit cards'**
  String get editCardTemplates;

  /// No description provided for @cardTemplateSaveUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.'**
  String get cardTemplateSaveUnavailable;

  /// No description provided for @cardTemplateTargetChangedMessage.
  ///
  /// In en, this message translates to:
  /// **'The selected note type changed while you had unsaved edits. Your current draft is kept; close the editor to switch.'**
  String get cardTemplateTargetChangedMessage;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// AnkiDroid 2.25.3 resource dialog_cancel from 03-dialogs.xml.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get deckPickerCancel;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// Validation shown when renaming a card template to an empty name.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get cardTemplateNameEmpty;

  /// Validation shown when a renamed card template conflicts with another template.
  ///
  /// In en, this message translates to:
  /// **'A card template with this name already exists.'**
  String get cardTemplateNameExists;

  /// Validation shown when a card template is renamed to its current name.
  ///
  /// In en, this message translates to:
  /// **'Enter a different name.'**
  String get cardTemplateNameSame;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile {name}'**
  String editProfile(String name);

  /// No description provided for @profileOperationFailed.
  ///
  /// In en, this message translates to:
  /// **'Profile could not be saved'**
  String get profileOperationFailed;

  /// No description provided for @profileSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Profile could not be switched'**
  String get profileSwitchFailed;

  /// No description provided for @profileSwitchBlocked.
  ///
  /// In en, this message translates to:
  /// **'Profile switching is unavailable while Anki is busy'**
  String get profileSwitchBlocked;

  /// App-owned startup diagnostic shown when profile reminder notifications could not be restored.
  ///
  /// In en, this message translates to:
  /// **'Profile loaded, but reminder notifications could not be restored: {error}'**
  String profileLoadedReminderRestoreFailed(String error);

  /// App-owned profile-switch diagnostic shown when reminder notifications could not be reconciled.
  ///
  /// In en, this message translates to:
  /// **'Profile changed, but reminder notifications could not be reconciled: {error}'**
  String profileChangedReminderReconcileFailed(String error);

  /// App-owned profile-switch diagnostic shown when opening the collection and reconciling reminders both fail.
  ///
  /// In en, this message translates to:
  /// **'{collectionError} Reminder notifications could not be reconciled: {error}'**
  String collectionOpenReminderReconcileFailed(
    String collectionError,
    String error,
  );

  /// App-owned startup message shown when reminder storage is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Reminder storage is not configured.'**
  String get reminderStorageNotConfigured;

  /// App-owned startup message shown when restored reminder destination data is invalid.
  ///
  /// In en, this message translates to:
  /// **'The saved reminder destination is invalid.'**
  String get reminderDestinationInvalid;

  /// No description provided for @invalidReminderNotification.
  ///
  /// In en, this message translates to:
  /// **'Invalid reminder notification.'**
  String get invalidReminderNotification;

  /// No description provided for @reminderProfileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The reminder profile is no longer available.'**
  String get reminderProfileUnavailable;

  /// No description provided for @reminderTapReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read reminder notification: {error}'**
  String reminderTapReadFailed(String error);

  /// No description provided for @reminderProfileOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open reminder profile: {error}'**
  String reminderProfileOpenFailed(String error);

  /// No description provided for @reminderProfileOpenedRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Profile opened, but reminder notifications could not be restored: {error}'**
  String reminderProfileOpenedRestoreFailed(String error);

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @bridgeHint.
  ///
  /// In en, this message translates to:
  /// **'Same-origin snapshot bridge. This replaces entire collections and media without merging changes. Use a separate bridge for each profile.'**
  String get bridgeHint;

  /// No description provided for @bridgeUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload snapshot'**
  String get bridgeUpload;

  /// No description provided for @bridgeDownload.
  ///
  /// In en, this message translates to:
  /// **'Download snapshot'**
  String get bridgeDownload;

  /// No description provided for @bridgeToken.
  ///
  /// In en, this message translates to:
  /// **'Bridge access token'**
  String get bridgeToken;

  /// No description provided for @bridgeOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Send this collection and its media to the bridge and replace its current snapshot?'**
  String get bridgeOverwrite;

  /// No description provided for @bridgeReplace.
  ///
  /// In en, this message translates to:
  /// **'Back up this profile locally, then replace its collection and media with the downloaded snapshot?'**
  String get bridgeReplace;

  /// No description provided for @bridgeDone.
  ///
  /// In en, this message translates to:
  /// **'Snapshot transfer completed.'**
  String get bridgeDone;

  /// No description provided for @bridgeFailed.
  ///
  /// In en, this message translates to:
  /// **'Transfer could not be verified. Check the token, storage and remote version before retrying.'**
  String get bridgeFailed;

  /// No description provided for @privateSyncSaved.
  ///
  /// In en, this message translates to:
  /// **'A session is saved. Sync to connect, or forget it to change servers.'**
  String get privateSyncSaved;

  /// No description provided for @privateSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Self-hosted sync'**
  String get privateSyncTitle;

  /// No description provided for @privateSyncHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a server you trust. Do not enter AnkiWeb credentials. Full transfers require a local backup.'**
  String get privateSyncHint;

  /// No description provided for @privateSyncServer.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get privateSyncServer;

  /// No description provided for @privateSyncBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed. No transfer started.'**
  String get privateSyncBackupFailed;

  /// No description provided for @deckPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Decks'**
  String get deckPickerTitle;

  /// AnkiDroid 2.25.3 resource menu_my_account from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Sync account'**
  String get deckPickerSyncAccount;

  /// No description provided for @unavailableFeatures.
  ///
  /// In en, this message translates to:
  /// **'Unavailable features'**
  String get unavailableFeatures;

  /// No description provided for @syncUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.'**
  String get syncUnavailable;

  /// No description provided for @openDecks.
  ///
  /// In en, this message translates to:
  /// **'Open decks'**
  String get openDecks;

  /// AnkiDroid 2.25.3 resource search_decks from 02-strings.xml.
  ///
  /// In en, this message translates to:
  /// **'Search decks'**
  String get searchDecks;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @closeSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// No description provided for @refreshDecks.
  ///
  /// In en, this message translates to:
  /// **'Refresh decks'**
  String get refreshDecks;

  /// No description provided for @editReminderAtTime.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder at {time}'**
  String editReminderAtTime(String time);

  /// No description provided for @deleteReminderAtTime.
  ///
  /// In en, this message translates to:
  /// **'Delete reminder at {time}'**
  String deleteReminderAtTime(String time);

  /// No description provided for @enableReminderAtTime.
  ///
  /// In en, this message translates to:
  /// **'Enable reminder at {time}'**
  String enableReminderAtTime(String time);

  /// No description provided for @reviewRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Review reminders'**
  String get reviewRemindersTitle;

  /// No description provided for @reminderTimePickerHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose reminder time'**
  String get reminderTimePickerHelp;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get addReminder;

  /// No description provided for @editReminder.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get editReminder;

  /// No description provided for @minimumDueCards.
  ///
  /// In en, this message translates to:
  /// **'Minimum due cards'**
  String get minimumDueCards;

  /// No description provided for @reminderThresholdHelp.
  ///
  /// In en, this message translates to:
  /// **'0 reminds regardless of due card count'**
  String get reminderThresholdHelp;

  /// No description provided for @reminderThresholdInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of zero or more.'**
  String get reminderThresholdInvalid;

  /// No description provided for @retryNotificationPermission.
  ///
  /// In en, this message translates to:
  /// **'Try notification permission again'**
  String get retryNotificationPermission;

  /// No description provided for @reviewRemindersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load reminders.'**
  String get reviewRemindersLoadFailed;

  /// No description provided for @allDecksScope.
  ///
  /// In en, this message translates to:
  /// **'All decks'**
  String get allDecksScope;

  /// No description provided for @deckReminderScope.
  ///
  /// In en, this message translates to:
  /// **'Deck {deckId} · {dueCount} due cards'**
  String deckReminderScope(String deckId, int dueCount);

  /// No description provided for @addDeckReminder.
  ///
  /// In en, this message translates to:
  /// **'Add deck reminder'**
  String get addDeckReminder;

  /// No description provided for @addAllDecksReminder.
  ///
  /// In en, this message translates to:
  /// **'Add all-decks reminder'**
  String get addAllDecksReminder;

  /// No description provided for @reminderSavedScheduled.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved. Delivery depends on the notification settings shown here.'**
  String get reminderSavedScheduled;

  /// No description provided for @reminderSavedPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved, but Android notification or exact-alarm access is off. Enable both in system settings, then retry.'**
  String get reminderSavedPermissionDenied;

  /// No description provided for @reminderSavedUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved. {availability}'**
  String reminderSavedUnsupported(String availability);

  /// No description provided for @reminderSavedDisabled.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved and disabled.'**
  String get reminderSavedDisabled;

  /// No description provided for @reminderSchedulingFailed.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved, but scheduling failed: {error}'**
  String reminderSchedulingFailed(String error);

  /// No description provided for @reminderPersistenceFailed.
  ///
  /// In en, this message translates to:
  /// **'Reminder may not have been saved: {error}'**
  String reminderPersistenceFailed(String error);

  /// No description provided for @reminderSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save reminder: {error}'**
  String reminderSaveFailed(String error);

  /// No description provided for @reminderDeleted.
  ///
  /// In en, this message translates to:
  /// **'Reminder deleted.'**
  String get reminderDeleted;

  /// No description provided for @reminderDeleteSchedulingFailed.
  ///
  /// In en, this message translates to:
  /// **'Reminder was retained because cancellation failed. Retry the delete: {error}'**
  String reminderDeleteSchedulingFailed(String error);

  /// No description provided for @reminderDeletePersistenceFailed.
  ///
  /// In en, this message translates to:
  /// **'Reminder could not be deleted: {error}'**
  String reminderDeletePersistenceFailed(String error);

  /// No description provided for @reminderTogglePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved, but notification permission was denied.'**
  String get reminderTogglePermissionDenied;

  /// No description provided for @reminderUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update reminder: {error}'**
  String reminderUpdateFailed(String error);

  /// No description provided for @reminderPermissionGranted.
  ///
  /// In en, this message translates to:
  /// **'Notification permission granted. Enable or save a reminder to schedule it.'**
  String get reminderPermissionGranted;

  /// No description provided for @reminderPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission is still denied. Enable notifications in system settings.'**
  String get reminderPermissionDenied;

  /// No description provided for @reminderPermissionUnsupported.
  ///
  /// In en, this message translates to:
  /// **'{availability}'**
  String reminderPermissionUnsupported(String availability);

  /// No description provided for @reviewReminderNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Review time'**
  String get reviewReminderNotificationTitle;

  /// No description provided for @reviewReminderNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Open Anki to review your cards.'**
  String get reviewReminderNotificationBody;

  /// No description provided for @reviewReminderChannelName.
  ///
  /// In en, this message translates to:
  /// **'Review reminders'**
  String get reviewReminderChannelName;

  /// No description provided for @reviewReminderChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Daily reminders to review cards.'**
  String get reviewReminderChannelDescription;

  /// No description provided for @reviewReminderAvailable.
  ///
  /// In en, this message translates to:
  /// **'Android reminders check due cards and review history when they fire.'**
  String get reviewReminderAvailable;

  /// No description provided for @reviewReminderWebUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Keep this tab open and allow browser notifications. Reminders are checked when you return.'**
  String get reviewReminderWebUnavailable;

  /// No description provided for @reviewReminderLinuxUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Reminders are checked while the app is open and when you return. The system must allow notifications.'**
  String get reviewReminderLinuxUnavailable;

  /// No description provided for @studyHistory.
  ///
  /// In en, this message translates to:
  /// **'Estimated removals from automatic backups. Manual and legacy copies are protected. Actual results depend on the next backup date.'**
  String get studyHistory;

  /// No description provided for @studyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete listed automatic snapshots'**
  String get studyDelete;

  /// No description provided for @studyDeleteWarning.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes only the listed automatic snapshots. The latest automatic snapshot will be checked again.'**
  String get studyDeleteWarning;

  /// No description provided for @studySettings.
  ///
  /// In en, this message translates to:
  /// **'Study and backup settings'**
  String get studySettings;

  /// No description provided for @studyRollover.
  ///
  /// In en, this message translates to:
  /// **'Start of day (local hour, 0–23)'**
  String get studyRollover;

  /// No description provided for @studyAhead.
  ///
  /// In en, this message translates to:
  /// **'Learn ahead (seconds)'**
  String get studyAhead;

  /// No description provided for @studyLimit.
  ///
  /// In en, this message translates to:
  /// **'Session time limit (seconds, 0 disables)'**
  String get studyLimit;

  /// No description provided for @studyInterval.
  ///
  /// In en, this message translates to:
  /// **'Minimum backup interval (minutes)'**
  String get studyInterval;

  /// No description provided for @studyDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily backups to keep'**
  String get studyDaily;

  /// No description provided for @studyWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly backups to keep'**
  String get studyWeekly;

  /// No description provided for @studyMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly backups to keep'**
  String get studyMonthly;

  /// No description provided for @studyWebHours.
  ///
  /// In en, this message translates to:
  /// **'Automatic snapshot interval (hours, 0 disables)'**
  String get studyWebHours;

  /// No description provided for @studyWebDays.
  ///
  /// In en, this message translates to:
  /// **'Review snapshots older than (days)'**
  String get studyWebDays;

  /// No description provided for @studyWebHelp.
  ///
  /// In en, this message translates to:
  /// **'Browser snapshots run when opening the collection. The retention preview excludes manual backups and protects the newest automatic snapshot. Nothing is deleted automatically.'**
  String get studyWebHelp;

  /// No description provided for @studyPrune.
  ///
  /// In en, this message translates to:
  /// **'Allow automatic cleanup for this profile'**
  String get studyPrune;

  /// No description provided for @studyCoreHelp.
  ///
  /// In en, this message translates to:
  /// **'Only automatic backups made with cleanup enabled are eligible. Core applies the limits on a later backup while enabled. With cleanup off, copies accumulate and use disk space.'**
  String get studyCoreHelp;

  /// No description provided for @studyPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview backup retention'**
  String get studyPreview;

  /// No description provided for @studyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm change'**
  String get studyConfirm;

  /// No description provided for @studyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No automatic snapshots are eligible.'**
  String get studyEmpty;

  /// No description provided for @studyClock.
  ///
  /// In en, this message translates to:
  /// **'Day boundaries follow collection scheduling. Time limits apply to the next review session.'**
  String get studyClock;

  /// No description provided for @reviewReminderWindowsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Reminders are checked while the app is open and when you return. The system must allow notifications.'**
  String get reviewReminderWindowsUnavailable;

  /// No description provided for @reviewReminderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Scheduled reminders are unavailable on this target.'**
  String get reviewReminderUnavailable;

  /// No description provided for @reviewReminderUnsupportedThreshold.
  ///
  /// In en, this message translates to:
  /// **'Reminders are saved, but alerts stay off because this app cannot evaluate due cards and review history in the background. Re-enable alerts once background collection evaluation is supported.'**
  String get reviewReminderUnsupportedThreshold;

  /// No description provided for @reviewReminderNotificationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Notification scheduling is unavailable on this target. Reminders are saved but will not alert.'**
  String get reviewReminderNotificationUnavailable;

  /// No description provided for @reviewReminderSchedulingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Scheduled notifications are unavailable.'**
  String get reviewReminderSchedulingUnavailable;

  /// No description provided for @retryNotificationPermissionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not request notification permission. Retry: {error}'**
  String retryNotificationPermissionFailed(String error);

  /// No description provided for @checkDatabase.
  ///
  /// In en, this message translates to:
  /// **'Check Database'**
  String get checkDatabase;

  /// No description provided for @databaseCheckConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Anki will check the collection database and repair problems it finds. This may take a long time.'**
  String get databaseCheckConfirmation;

  /// No description provided for @databaseCheckCapacityReference.
  ///
  /// In en, this message translates to:
  /// **'approximately 150 MB when the database size cannot be read'**
  String get databaseCheckCapacityReference;

  /// No description provided for @databaseCheckCapacityBytes.
  ///
  /// In en, this message translates to:
  /// **'{count} bytes'**
  String databaseCheckCapacityBytes(String count);

  /// No description provided for @databaseCheckCapacityInsufficient.
  ///
  /// In en, this message translates to:
  /// **'The database check may need {requiredSpace}. Only {availableBytes} bytes are available on this volume.'**
  String databaseCheckCapacityInsufficient(
    String requiredSpace,
    String availableBytes,
  );

  /// No description provided for @databaseCheckCapacityUnknown.
  ///
  /// In en, this message translates to:
  /// **'The available space on the database volume could not be verified. The database check may need {requiredSpace}.'**
  String databaseCheckCapacityUnknown(String requiredSpace);

  /// No description provided for @databaseCheckCapacityContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue anyway'**
  String get databaseCheckCapacityContinue;

  /// No description provided for @databaseCheckProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Checking database'**
  String get databaseCheckProgressTitle;

  /// No description provided for @databaseCheckStageIntegrity.
  ///
  /// In en, this message translates to:
  /// **'Checking database integrity'**
  String get databaseCheckStageIntegrity;

  /// No description provided for @databaseCheckStageOptimize.
  ///
  /// In en, this message translates to:
  /// **'Optimizing database'**
  String get databaseCheckStageOptimize;

  /// No description provided for @databaseCheckStageCards.
  ///
  /// In en, this message translates to:
  /// **'Checking cards'**
  String get databaseCheckStageCards;

  /// No description provided for @databaseCheckStageNotes.
  ///
  /// In en, this message translates to:
  /// **'Checking notes'**
  String get databaseCheckStageNotes;

  /// No description provided for @databaseCheckStageHistory.
  ///
  /// In en, this message translates to:
  /// **'Checking review history'**
  String get databaseCheckStageHistory;

  /// No description provided for @databaseCheckNotesProgress.
  ///
  /// In en, this message translates to:
  /// **'Processing notes {current} of {total}'**
  String databaseCheckNotesProgress(Object current, Object total);

  /// No description provided for @databaseCheckRebuilt.
  ///
  /// In en, this message translates to:
  /// **'Database rebuilt'**
  String get databaseCheckRebuilt;

  /// No description provided for @databaseCheckCorrupt.
  ///
  /// In en, this message translates to:
  /// **'The collection database is corrupt.'**
  String get databaseCheckCorrupt;

  /// No description provided for @databaseCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Database check failed: {error}'**
  String databaseCheckFailed(Object error);

  /// No description provided for @databaseCheckNotetypesRecovered.
  ///
  /// In en, this message translates to:
  /// **'Recovered {count} missing note type(s)'**
  String databaseCheckNotetypesRecovered(Object count);

  /// No description provided for @databaseCheckNewCardsFixed.
  ///
  /// In en, this message translates to:
  /// **'Corrected due positions for {count} new card(s)'**
  String databaseCheckNewCardsFixed(Object count);

  /// No description provided for @databaseCheckCardPropertiesFixed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Fixed {count} invalid card property.} other{Fixed {count} invalid card properties.}}'**
  String databaseCheckCardPropertiesFixed(int count);

  /// No description provided for @databaseCheckLastReviewTimeFixed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Added last review time to {count} card.} other{Added last review time to {count} cards.}}'**
  String databaseCheckLastReviewTimeFixed(int count);

  /// No description provided for @databaseCheckOrphanCardsRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Deleted {count} card with missing note.} other{Deleted {count} cards with missing note.}}'**
  String databaseCheckOrphanCardsRemoved(int count);

  /// No description provided for @databaseCheckDecksRecovered.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Fixed {count} missing deck.} other{Fixed {count} missing decks.}}'**
  String databaseCheckDecksRecovered(int count);

  /// No description provided for @databaseCheckNoteFieldCountsFixed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Fixed {count} note with wrong field count.} other{Fixed {count} notes with wrong field count.}}'**
  String databaseCheckNoteFieldCountsFixed(int count);

  /// No description provided for @databaseCheckNoteTagsFixed.
  ///
  /// In en, this message translates to:
  /// **'Normalized tags on {count} note(s)'**
  String databaseCheckNoteTagsFixed(int count);

  /// No description provided for @databaseCheckFutureNoteModificationTimesFixed.
  ///
  /// In en, this message translates to:
  /// **'{count, select, 1{Corrected future modification times for one note} other{Corrected future modification times for {count} notes}}'**
  String databaseCheckFutureNoteModificationTimesFixed(String count);

  /// No description provided for @databaseCheckDuplicateCardsRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Deleted {count} card with duplicate template.} other{Deleted {count} cards with duplicate template.}}'**
  String databaseCheckDuplicateCardsRemoved(int count);

  /// No description provided for @databaseCheckCardsWithoutTemplateRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Deleted {count} card with missing template.} other{Deleted {count} cards with missing template.}}'**
  String databaseCheckCardsWithoutTemplateRemoved(int count);

  /// No description provided for @databaseCheckRevlogFixed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Fixed {count} review entry with invalid properties.} other{Fixed {count} review entries with invalid properties.}}'**
  String databaseCheckRevlogFixed(int count);

  /// No description provided for @databaseCheckInvalidUtf8Fixed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Fixed {count} note with invalid utf8 characters.} other{Fixed {count} notes with invalid utf8 characters.}}'**
  String databaseCheckInvalidUtf8Fixed(int count);

  /// No description provided for @databaseCheckInvalidIdsFixed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Repaired one object with a future timestamp.} other{Repaired {count} objects with future timestamps.}}'**
  String databaseCheckInvalidIdsFixed(int count);

  /// No description provided for @databaseCheckNextPositionFixed.
  ///
  /// In en, this message translates to:
  /// **'Corrected the next new card position'**
  String get databaseCheckNextPositionFixed;

  /// No description provided for @loadingDecks.
  ///
  /// In en, this message translates to:
  /// **'Loading decks…'**
  String get loadingDecks;

  /// No description provided for @statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// No description provided for @statisticsDecks.
  ///
  /// In en, this message translates to:
  /// **'Decks'**
  String get statisticsDecks;

  /// No description provided for @decksUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Decks are unavailable until a collection service is connected.'**
  String get decksUnavailable;

  /// No description provided for @browserDatabaseCheckRequired.
  ///
  /// In en, this message translates to:
  /// **'Please use the Check Database action, then try again.'**
  String get browserDatabaseCheckRequired;

  /// No description provided for @deckLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Decks could not be loaded'**
  String get deckLoadFailed;

  /// No description provided for @noDecks.
  ///
  /// In en, this message translates to:
  /// **'No decks yet'**
  String get noDecks;

  /// No description provided for @noDeckMatches.
  ///
  /// In en, this message translates to:
  /// **'No decks match this search'**
  String get noDeckMatches;

  /// No description provided for @study.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get study;

  /// No description provided for @studyDeck.
  ///
  /// In en, this message translates to:
  /// **'Study {name}'**
  String studyDeck(String name);

  /// No description provided for @databaseCheckMissingCardsRegenerated.
  ///
  /// In en, this message translates to:
  /// **'Regenerated {count} missing card(s)'**
  String databaseCheckMissingCardsRegenerated(int count);

  /// No description provided for @deckCounts.
  ///
  /// In en, this message translates to:
  /// **'{newCount} new • {learningCount} learning • {reviewCount} due'**
  String deckCounts(int newCount, int learningCount, int reviewCount);

  /// No description provided for @newCards.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newCards;

  /// No description provided for @learningCards.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get learningCards;

  /// No description provided for @reviewCards.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get reviewCards;

  /// No description provided for @deckActions.
  ///
  /// In en, this message translates to:
  /// **'More actions for {name}'**
  String deckActions(String name);

  /// No description provided for @addSharedDeck.
  ///
  /// In en, this message translates to:
  /// **'Add shared deck'**
  String get addSharedDeck;

  /// No description provided for @createDeck.
  ///
  /// In en, this message translates to:
  /// **'Create deck'**
  String get createDeck;

  /// AnkiDroid 2.25.3 resource new_dynamic_deck from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Create filtered deck'**
  String get createFilteredDeck;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @deckName.
  ///
  /// In en, this message translates to:
  /// **'Deck name'**
  String get deckName;

  /// No description provided for @newDeckName.
  ///
  /// In en, this message translates to:
  /// **'New name'**
  String get newDeckName;

  /// No description provided for @deckNameExists.
  ///
  /// In en, this message translates to:
  /// **'A deck with this name already exists'**
  String get deckNameExists;

  /// No description provided for @deckActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Deck action could not be completed'**
  String get deckActionFailed;

  /// No description provided for @filteredDeckOptions.
  ///
  /// In en, this message translates to:
  /// **'Filtered deck options'**
  String get filteredDeckOptions;

  /// No description provided for @filteredDeckOrderOldestReviewedFirst.
  ///
  /// In en, this message translates to:
  /// **'Oldest reviewed first'**
  String get filteredDeckOrderOldestReviewedFirst;

  /// No description provided for @filteredDeckOrderRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get filteredDeckOrderRandom;

  /// No description provided for @filteredDeckOrderIntervalsAscending.
  ///
  /// In en, this message translates to:
  /// **'Intervals ascending'**
  String get filteredDeckOrderIntervalsAscending;

  /// No description provided for @filteredDeckOrderIntervalsDescending.
  ///
  /// In en, this message translates to:
  /// **'Intervals descending'**
  String get filteredDeckOrderIntervalsDescending;

  /// No description provided for @filteredDeckOrderLapses.
  ///
  /// In en, this message translates to:
  /// **'Lapses'**
  String get filteredDeckOrderLapses;

  /// No description provided for @filteredDeckOrderAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get filteredDeckOrderAdded;

  /// No description provided for @filteredDeckOrderDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get filteredDeckOrderDue;

  /// No description provided for @filteredDeckOrderReverseAdded.
  ///
  /// In en, this message translates to:
  /// **'Reverse added'**
  String get filteredDeckOrderReverseAdded;

  /// No description provided for @filteredDeckOrderRetrievabilityAscending.
  ///
  /// In en, this message translates to:
  /// **'Retrievability ascending'**
  String get filteredDeckOrderRetrievabilityAscending;

  /// No description provided for @filteredDeckOrderRetrievabilityDescending.
  ///
  /// In en, this message translates to:
  /// **'Retrievability descending'**
  String get filteredDeckOrderRetrievabilityDescending;

  /// No description provided for @filteredDeckOrderRelativeOverdueness.
  ///
  /// In en, this message translates to:
  /// **'Relative overdueness'**
  String get filteredDeckOrderRelativeOverdueness;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @limitTo.
  ///
  /// In en, this message translates to:
  /// **'Limit to'**
  String get limitTo;

  /// No description provided for @cardsSelectedBy.
  ///
  /// In en, this message translates to:
  /// **'Cards selected by'**
  String get cardsSelectedBy;

  /// No description provided for @orderAdded.
  ///
  /// In en, this message translates to:
  /// **'Order added'**
  String get orderAdded;

  /// No description provided for @orderDue.
  ///
  /// In en, this message translates to:
  /// **'Order due'**
  String get orderDue;

  /// No description provided for @orderRandom.
  ///
  /// In en, this message translates to:
  /// **'Random order'**
  String get orderRandom;

  /// No description provided for @enableSecondFilter.
  ///
  /// In en, this message translates to:
  /// **'Enable second filter'**
  String get enableSecondFilter;

  /// No description provided for @secondSearch.
  ///
  /// In en, this message translates to:
  /// **'Second search'**
  String get secondSearch;

  /// No description provided for @secondLimit.
  ///
  /// In en, this message translates to:
  /// **'Second limit'**
  String get secondLimit;

  /// No description provided for @options.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get options;

  /// No description provided for @rescheduleCards.
  ///
  /// In en, this message translates to:
  /// **'Reschedule cards based on answers'**
  String get rescheduleCards;

  /// No description provided for @delayAgain.
  ///
  /// In en, this message translates to:
  /// **'Delay for again (seconds)'**
  String get delayAgain;

  /// No description provided for @delayHard.
  ///
  /// In en, this message translates to:
  /// **'Delay for hard (seconds)'**
  String get delayHard;

  /// No description provided for @delayGood.
  ///
  /// In en, this message translates to:
  /// **'Delay for good (seconds)'**
  String get delayGood;

  /// No description provided for @createEvenIfEmpty.
  ///
  /// In en, this message translates to:
  /// **'Create this deck even if empty'**
  String get createEvenIfEmpty;

  /// No description provided for @build.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get build;

  /// No description provided for @filteredDeckBuildFailed.
  ///
  /// In en, this message translates to:
  /// **'Filtered deck could not be built'**
  String get filteredDeckBuildFailed;

  /// No description provided for @addCard.
  ///
  /// In en, this message translates to:
  /// **'Add card'**
  String get addCard;

  /// No description provided for @browseCards.
  ///
  /// In en, this message translates to:
  /// **'Browse cards'**
  String get browseCards;

  /// No description provided for @rebuildFilteredDeck.
  ///
  /// In en, this message translates to:
  /// **'Rebuild filtered deck'**
  String get rebuildFilteredDeck;

  /// No description provided for @emptyFilteredDeck.
  ///
  /// In en, this message translates to:
  /// **'Empty filtered deck'**
  String get emptyFilteredDeck;

  /// No description provided for @renameDeck.
  ///
  /// In en, this message translates to:
  /// **'Rename deck'**
  String get renameDeck;

  /// AnkiDroid 2.25.3 resource create_subdeck from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Create subdeck'**
  String get createSubdeck;

  /// No description provided for @deckOptions.
  ///
  /// In en, this message translates to:
  /// **'Deck options'**
  String get deckOptions;

  /// No description provided for @deckOptionsNewLimit.
  ///
  /// In en, this message translates to:
  /// **'New cards per day'**
  String get deckOptionsNewLimit;

  /// No description provided for @deckOptionsReviewLimit.
  ///
  /// In en, this message translates to:
  /// **'Review cards per day'**
  String get deckOptionsReviewLimit;

  /// No description provided for @deckOptionsDeckLimitOverrides.
  ///
  /// In en, this message translates to:
  /// **'This deck\'s limit overrides'**
  String get deckOptionsDeckLimitOverrides;

  /// No description provided for @deckOptionsNewDeckLimit.
  ///
  /// In en, this message translates to:
  /// **'New cards for this deck'**
  String get deckOptionsNewDeckLimit;

  /// No description provided for @deckOptionsReviewDeckLimit.
  ///
  /// In en, this message translates to:
  /// **'Review cards for this deck'**
  String get deckOptionsReviewDeckLimit;

  /// No description provided for @deckOptionsNewTodayLimit.
  ///
  /// In en, this message translates to:
  /// **'New cards today'**
  String get deckOptionsNewTodayLimit;

  /// No description provided for @deckOptionsReviewTodayLimit.
  ///
  /// In en, this message translates to:
  /// **'Review cards today'**
  String get deckOptionsReviewTodayLimit;

  /// Collection-wide scheduler option shown in Deck Options.
  ///
  /// In en, this message translates to:
  /// **'New cards ignore review limit'**
  String get deckOptionsNewCardsIgnoreReviewLimit;

  /// Collection-wide scheduler option shown in Deck Options.
  ///
  /// In en, this message translates to:
  /// **'Apply all parent limits'**
  String get deckOptionsApplyAllParentLimits;

  /// No description provided for @deckOptionsTodayLimitsNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The collection day changed while saving, so today\'s limits were not applied.'**
  String get deckOptionsTodayLimitsNotSaved;

  /// No description provided for @deckOptionsFsrsDesiredRetention.
  ///
  /// In en, this message translates to:
  /// **'Desired retention'**
  String get deckOptionsFsrsDesiredRetention;

  /// No description provided for @deckOptionsIgnoreBeforeDate.
  ///
  /// In en, this message translates to:
  /// **'Ignore cards reviewed before'**
  String get deckOptionsIgnoreBeforeDate;

  /// No description provided for @deckOptionsIgnoreBeforeDateDescription.
  ///
  /// In en, this message translates to:
  /// **'If set, cards reviewed before the provided date will be ignored when optimizing FSRS parameters. This can be useful if you imported someone else\'s scheduling data, or have changed the way you use the answer buttons.'**
  String get deckOptionsIgnoreBeforeDateDescription;

  /// No description provided for @deckOptionsIgnoreBeforeDateHint.
  ///
  /// In en, this message translates to:
  /// **'YYYY-MM-DD'**
  String get deckOptionsIgnoreBeforeDateHint;

  /// No description provided for @deckOptionsClearIgnoreBeforeDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get deckOptionsClearIgnoreBeforeDate;

  /// No description provided for @deckOptionsFsrsRescheduleOnChange.
  ///
  /// In en, this message translates to:
  /// **'Reschedule cards on change'**
  String get deckOptionsFsrsRescheduleOnChange;

  /// No description provided for @deckOptionsFsrsRescheduleWarning.
  ///
  /// In en, this message translates to:
  /// **'Rescheduling adds a review entry to each affected card and may make many cards due. Use sparingly.'**
  String get deckOptionsFsrsRescheduleWarning;

  /// No description provided for @deckOptionsLearningStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'Learning steps'**
  String get deckOptionsLearningStepsTitle;

  /// No description provided for @deckOptionsLearningStepsDescription.
  ///
  /// In en, this message translates to:
  /// **'Set the wait times for new cards while they are being learned. Use s for seconds, m for minutes, h for hours, and d for days.'**
  String get deckOptionsLearningStepsDescription;

  /// No description provided for @deckOptionsLearningStepsRevert.
  ///
  /// In en, this message translates to:
  /// **'Restore default learning steps'**
  String get deckOptionsLearningStepsRevert;

  /// No description provided for @deckOptionsLearningStepsAboveGraduating.
  ///
  /// In en, this message translates to:
  /// **'The graduating interval should be longer than the final learning step.'**
  String get deckOptionsLearningStepsAboveGraduating;

  /// No description provided for @deckOptionsGraduatingIntervalGood.
  ///
  /// In en, this message translates to:
  /// **'Graduating interval (Good)'**
  String get deckOptionsGraduatingIntervalGood;

  /// No description provided for @deckOptionsGraduatingIntervalEasy.
  ///
  /// In en, this message translates to:
  /// **'Graduating interval (Easy)'**
  String get deckOptionsGraduatingIntervalEasy;

  /// No description provided for @deckOptionsGraduatingIntervalRevert.
  ///
  /// In en, this message translates to:
  /// **'Restore default interval'**
  String get deckOptionsGraduatingIntervalRevert;

  /// No description provided for @deckOptionsBurySiblingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Bury related cards'**
  String get deckOptionsBurySiblingsTitle;

  /// No description provided for @deckOptionsBurySiblingsDescription.
  ///
  /// In en, this message translates to:
  /// **'When you study a card, related cards of these types can be hidden until the next day.'**
  String get deckOptionsBurySiblingsDescription;

  /// No description provided for @deckOptionsBurySiblingsRevert.
  ///
  /// In en, this message translates to:
  /// **'Restore default bury settings'**
  String get deckOptionsBurySiblingsRevert;

  /// No description provided for @deckOptionsBuryNew.
  ///
  /// In en, this message translates to:
  /// **'Bury new siblings'**
  String get deckOptionsBuryNew;

  /// No description provided for @deckOptionsBuryNewDescription.
  ///
  /// In en, this message translates to:
  /// **'Hide related new cards until the next day after studying a card.'**
  String get deckOptionsBuryNewDescription;

  /// No description provided for @deckOptionsBuryReviews.
  ///
  /// In en, this message translates to:
  /// **'Bury review siblings'**
  String get deckOptionsBuryReviews;

  /// No description provided for @deckOptionsBuryReviewsDescription.
  ///
  /// In en, this message translates to:
  /// **'Hide related review cards until the next day after studying a card.'**
  String get deckOptionsBuryReviewsDescription;

  /// No description provided for @deckOptionsBuryInterdayLearning.
  ///
  /// In en, this message translates to:
  /// **'Bury interday learning siblings'**
  String get deckOptionsBuryInterdayLearning;

  /// No description provided for @deckOptionsBuryInterdayLearningDescription.
  ///
  /// In en, this message translates to:
  /// **'Hide related cards in interday learning until the next day after studying a card.'**
  String get deckOptionsBuryInterdayLearningDescription;

  /// No description provided for @deckOptionsAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get deckOptionsAudioTitle;

  /// No description provided for @deckOptionsAudioRevert.
  ///
  /// In en, this message translates to:
  /// **'Restore default audio settings'**
  String get deckOptionsAudioRevert;

  /// No description provided for @deckOptionsDisableAutoplay.
  ///
  /// In en, this message translates to:
  /// **'Don\'t play audio automatically'**
  String get deckOptionsDisableAutoplay;

  /// No description provided for @deckOptionsDisableAutoplayDescription.
  ///
  /// In en, this message translates to:
  /// **'When enabled, Anki will not play audio automatically. It can be played manually by clicking/tapping on an audio icon, or by using the Replay action.'**
  String get deckOptionsDisableAutoplayDescription;

  /// No description provided for @deckOptionsSkipQuestionWhenReplaying.
  ///
  /// In en, this message translates to:
  /// **'Skip question when replaying answer'**
  String get deckOptionsSkipQuestionWhenReplaying;

  /// No description provided for @deckOptionsSkipQuestionWhenReplayingDescription.
  ///
  /// In en, this message translates to:
  /// **'Whether the question audio should be included when the Replay action is used while looking at the answer side of a card.'**
  String get deckOptionsSkipQuestionWhenReplayingDescription;

  /// No description provided for @deckOptionsTimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Timers'**
  String get deckOptionsTimerTitle;

  /// No description provided for @deckOptionsTimerRevert.
  ///
  /// In en, this message translates to:
  /// **'Restore default timer settings'**
  String get deckOptionsTimerRevert;

  /// No description provided for @deckOptionsMaximumAnswerSeconds.
  ///
  /// In en, this message translates to:
  /// **'Maximum answer seconds'**
  String get deckOptionsMaximumAnswerSeconds;

  /// No description provided for @deckOptionsMaximumAnswerSecondsDescription.
  ///
  /// In en, this message translates to:
  /// **'The maximum number of seconds to record for a single review. If an answer exceeds this time (because you stepped away from the screen for example), the time taken will be recorded as the limit you have set.'**
  String get deckOptionsMaximumAnswerSecondsDescription;

  /// No description provided for @deckOptionsMaximumAnswerSecondsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a value between 1 and 7200 seconds.'**
  String get deckOptionsMaximumAnswerSecondsInvalid;

  /// No description provided for @deckOptionsMaximumAnswerSecondsWarning.
  ///
  /// In en, this message translates to:
  /// **'Anki can schedule your reviews more efficiently when you keep each question short.'**
  String get deckOptionsMaximumAnswerSecondsWarning;

  /// No description provided for @deckOptionsShowAnswerTimer.
  ///
  /// In en, this message translates to:
  /// **'Show on-screen timer'**
  String get deckOptionsShowAnswerTimer;

  /// No description provided for @deckOptionsShowAnswerTimerDescription.
  ///
  /// In en, this message translates to:
  /// **'On the Study screen, show a timer that counts the time you\'re taking to study each card.'**
  String get deckOptionsShowAnswerTimerDescription;

  /// No description provided for @deckOptionsStopTimerOnAnswer.
  ///
  /// In en, this message translates to:
  /// **'Stop on-screen timer on answer'**
  String get deckOptionsStopTimerOnAnswer;

  /// No description provided for @deckOptionsStopTimerOnAnswerDescription.
  ///
  /// In en, this message translates to:
  /// **'Whether to stop the on-screen timer when the answer is revealed. This doesn\'t affect statistics.'**
  String get deckOptionsStopTimerOnAnswerDescription;

  /// No description provided for @deckOptionsGoodIntervalAboveEasy.
  ///
  /// In en, this message translates to:
  /// **'The Good interval should not exceed the Easy interval.'**
  String get deckOptionsGoodIntervalAboveEasy;

  /// No description provided for @deckOptionsLearningStepsTooLargeForFsrs.
  ///
  /// In en, this message translates to:
  /// **'With FSRS enabled, learning steps of one day or longer are not recommended.'**
  String get deckOptionsLearningStepsTooLargeForFsrs;

  /// No description provided for @deckOptionsLapsesTitle.
  ///
  /// In en, this message translates to:
  /// **'Lapses'**
  String get deckOptionsLapsesTitle;

  /// No description provided for @deckOptionsRelearningSteps.
  ///
  /// In en, this message translates to:
  /// **'Relearning steps'**
  String get deckOptionsRelearningSteps;

  /// No description provided for @deckOptionsMinimumLapseInterval.
  ///
  /// In en, this message translates to:
  /// **'Minimum interval'**
  String get deckOptionsMinimumLapseInterval;

  /// No description provided for @deckOptionsLeechThreshold.
  ///
  /// In en, this message translates to:
  /// **'Leech threshold'**
  String get deckOptionsLeechThreshold;

  /// No description provided for @deckOptionsLeechAction.
  ///
  /// In en, this message translates to:
  /// **'Leech action'**
  String get deckOptionsLeechAction;

  /// No description provided for @deckOptionsLeechSuspendCard.
  ///
  /// In en, this message translates to:
  /// **'Suspend Card'**
  String get deckOptionsLeechSuspendCard;

  /// No description provided for @deckOptionsLeechTagOnly.
  ///
  /// In en, this message translates to:
  /// **'Tag Only'**
  String get deckOptionsLeechTagOnly;

  /// No description provided for @deckOptionsLapseSettingsRevert.
  ///
  /// In en, this message translates to:
  /// **'Restore default lapse settings'**
  String get deckOptionsLapseSettingsRevert;

  /// No description provided for @deckOptionsRelearningStepsTooLargeForFsrs.
  ///
  /// In en, this message translates to:
  /// **'When FSRS is enabled, steps of 1 day or more are not recommended.'**
  String get deckOptionsRelearningStepsTooLargeForFsrs;

  /// No description provided for @deckOptionsRelearningStepsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter relearning steps as numbers with optional s, m, h, or d suffixes.'**
  String get deckOptionsRelearningStepsInvalid;

  /// No description provided for @deckOptionsRelearningStepsAboveMinimumInterval.
  ///
  /// In en, this message translates to:
  /// **'The minimum lapse interval should be at least as long as your final relearning step.'**
  String get deckOptionsRelearningStepsAboveMinimumInterval;

  /// No description provided for @deckOptionsNewCardOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'New-card insertion order'**
  String get deckOptionsNewCardOrderTitle;

  /// No description provided for @deckOptionsNewCardOrderDue.
  ///
  /// In en, this message translates to:
  /// **'Sequential (oldest cards first)'**
  String get deckOptionsNewCardOrderDue;

  /// No description provided for @deckOptionsNewCardOrderRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get deckOptionsNewCardOrderRandom;

  /// No description provided for @deckOptionsNewCardOrderRandomWarning.
  ///
  /// In en, this message translates to:
  /// **'Random insertion can conflict with the v3 scheduler. Sequential order is recommended.'**
  String get deckOptionsNewCardOrderRandomWarning;

  /// No description provided for @deckOptionsNewCardOrderUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unrecognized saved order ({code}); it will be kept until changed.'**
  String deckOptionsNewCardOrderUnknown(int code);

  /// No description provided for @deckOptionsEasyDaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Easy Days'**
  String get deckOptionsEasyDaysTitle;

  /// No description provided for @deckOptionsEasyDaysDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose how often cards are scheduled on each day of the week.'**
  String get deckOptionsEasyDaysDescription;

  /// No description provided for @deckOptionsEasyDayMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get deckOptionsEasyDayMonday;

  /// No description provided for @deckOptionsEasyDayTuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get deckOptionsEasyDayTuesday;

  /// No description provided for @deckOptionsEasyDayWednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get deckOptionsEasyDayWednesday;

  /// No description provided for @deckOptionsEasyDayThursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get deckOptionsEasyDayThursday;

  /// No description provided for @deckOptionsEasyDayFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get deckOptionsEasyDayFriday;

  /// No description provided for @deckOptionsEasyDaySaturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get deckOptionsEasyDaySaturday;

  /// No description provided for @incomingTitle.
  ///
  /// In en, this message translates to:
  /// **'Open shared content?'**
  String get incomingTitle;

  /// No description provided for @incomingPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste table'**
  String get incomingPaste;

  /// No description provided for @incomingText.
  ///
  /// In en, this message translates to:
  /// **'Paste tab-separated fields, one note per line.'**
  String get incomingText;

  /// No description provided for @incomingHint.
  ///
  /// In en, this message translates to:
  /// **'Drop one deck or table here, or use Import to select a file.'**
  String get incomingHint;

  /// No description provided for @incomingInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use one APKG, COLPKG, CSV, TSV or TXT file, or paste a table.'**
  String get incomingInvalid;

  /// No description provided for @deckOptionsEasyDaySunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get deckOptionsEasyDaySunday;

  /// No description provided for @deckOptionsEasyDayMinimum.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get deckOptionsEasyDayMinimum;

  /// No description provided for @deckOptionsEasyDayReduced.
  ///
  /// In en, this message translates to:
  /// **'Reduced'**
  String get deckOptionsEasyDayReduced;

  /// No description provided for @deckOptionsEasyDayNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get deckOptionsEasyDayNormal;

  /// No description provided for @deckOptionsEasyDaysNoNormalWarning.
  ///
  /// In en, this message translates to:
  /// **'Set at least one day to Normal so reviews can be scheduled.'**
  String get deckOptionsEasyDaysNoNormalWarning;

  /// No description provided for @deckOptionsEasyDaysRescheduleWarning.
  ///
  /// In en, this message translates to:
  /// **'Changing Easy Days can affect existing review schedules. To update them now, enable FSRS rescheduling before you save.'**
  String get deckOptionsEasyDaysRescheduleWarning;

  /// No description provided for @deckOptionsFsrsParamSearch.
  ///
  /// In en, this message translates to:
  /// **'Parameter search'**
  String get deckOptionsFsrsParamSearch;

  /// No description provided for @deckOptionsFsrsDesiredRetentionInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a desired retention between 70% and 99%.'**
  String get deckOptionsFsrsDesiredRetentionInvalid;

  /// No description provided for @deckOptionsFsrsPresetTab.
  ///
  /// In en, this message translates to:
  /// **'Preset'**
  String get deckOptionsFsrsPresetTab;

  /// No description provided for @deckOptionsFsrsThisDeckTab.
  ///
  /// In en, this message translates to:
  /// **'This deck'**
  String get deckOptionsFsrsThisDeckTab;

  /// No description provided for @deckOptionsSaved.
  ///
  /// In en, this message translates to:
  /// **'Deck options saved'**
  String get deckOptionsSaved;

  /// No description provided for @deckOptionsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save deck options.'**
  String get deckOptionsSaveFailed;

  /// No description provided for @deckOptionsFsrsOptimizeAll.
  ///
  /// In en, this message translates to:
  /// **'Optimize FSRS parameters for all presets'**
  String get deckOptionsFsrsOptimizeAll;

  /// No description provided for @deckOptionsFsrsSaveAndOptimizeAll.
  ///
  /// In en, this message translates to:
  /// **'Save and optimize all'**
  String get deckOptionsFsrsSaveAndOptimizeAll;

  /// No description provided for @deckOptionsFsrsOptimizeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not optimize FSRS parameters.'**
  String get deckOptionsFsrsOptimizeFailed;

  /// No description provided for @deckOptionsFsrsOptimized.
  ///
  /// In en, this message translates to:
  /// **'FSRS parameters optimized for all presets.'**
  String get deckOptionsFsrsOptimized;

  /// No description provided for @deckOptionsFsrsUndoLabel.
  ///
  /// In en, this message translates to:
  /// **'optimize FSRS parameters'**
  String get deckOptionsFsrsUndoLabel;

  /// No description provided for @deckOptionsFsrsOptimizationCancelled.
  ///
  /// In en, this message translates to:
  /// **'FSRS optimization cancelled.'**
  String get deckOptionsFsrsOptimizationCancelled;

  /// No description provided for @deckOptionsFsrsOptimizationCancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling FSRS optimization…'**
  String get deckOptionsFsrsOptimizationCancelling;

  /// No description provided for @deckOptionsFsrsOptimizationProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'FSRS optimization progress'**
  String get deckOptionsFsrsOptimizationProgressLabel;

  /// No description provided for @deckOptionsFsrsProgressReviews.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of {reviews, plural, one{{reviews} review} other{{reviews} reviews}}'**
  String deckOptionsFsrsProgressReviews(String percent, int reviews);

  /// No description provided for @deckOptionsFsrsCheckingImprovement.
  ///
  /// In en, this message translates to:
  /// **'Checking for improvement · {reviews, plural, one{{reviews} review} other{{reviews} reviews}}'**
  String deckOptionsFsrsCheckingImprovement(int reviews);

  /// No description provided for @deckOptionsFsrsPresetProgress.
  ///
  /// In en, this message translates to:
  /// **'Preset {current} of {total}'**
  String deckOptionsFsrsPresetProgress(int current, int total);

  /// No description provided for @deckOptionsFsrsReviewCount.
  ///
  /// In en, this message translates to:
  /// **'{reviews, plural, one{{reviews} review} other{{reviews} reviews}}'**
  String deckOptionsFsrsReviewCount(int reviews);

  /// No description provided for @deckOptionsFsrsComputeCurrent.
  ///
  /// In en, this message translates to:
  /// **'Compute FSRS parameters for this preset'**
  String get deckOptionsFsrsComputeCurrent;

  /// No description provided for @deckOptionsFsrsParameters.
  ///
  /// In en, this message translates to:
  /// **'FSRS parameters'**
  String get deckOptionsFsrsParameters;

  /// No description provided for @deckOptionsFsrsParametersHint.
  ///
  /// In en, this message translates to:
  /// **'Comma-separated values (0, 17, 19, or 21 values)'**
  String get deckOptionsFsrsParametersHint;

  /// No description provided for @deckOptionsFsrsUnlockParameters.
  ///
  /// In en, this message translates to:
  /// **'Unlock manual editing (activate 3 times quickly)'**
  String get deckOptionsFsrsUnlockParameters;

  /// No description provided for @deckOptionsFsrsManualEditWarning.
  ///
  /// In en, this message translates to:
  /// **'Manual FSRS parameter editing is unlocked. Changing these values can affect scheduling. Save applies them to this preset; closing the form locks editing again.'**
  String get deckOptionsFsrsManualEditWarning;

  /// No description provided for @deckOptionsFsrsRelockParameters.
  ///
  /// In en, this message translates to:
  /// **'Relock manual editing'**
  String get deckOptionsFsrsRelockParameters;

  /// No description provided for @deckOptionsFsrsInvalidLength.
  ///
  /// In en, this message translates to:
  /// **'Enter 0, 17, 19, or 21 comma-separated FSRS parameters.'**
  String get deckOptionsFsrsInvalidLength;

  /// No description provided for @deckOptionsFsrsInvalidValues.
  ///
  /// In en, this message translates to:
  /// **'FSRS parameters must be finite numbers that fit in Float32.'**
  String get deckOptionsFsrsInvalidValues;

  /// No description provided for @deckOptionsFsrsComputeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not compute FSRS parameters.'**
  String get deckOptionsFsrsComputeFailed;

  /// No description provided for @deckOptionsFsrsHealthCheck.
  ///
  /// In en, this message translates to:
  /// **'Check health when computing current-preset parameters'**
  String get deckOptionsFsrsHealthCheck;

  /// No description provided for @deckOptionsFsrsHealthCheckCollectionWide.
  ///
  /// In en, this message translates to:
  /// **'Shared across this collection; only current-preset computation runs the health check.'**
  String get deckOptionsFsrsHealthCheckCollectionWide;

  /// No description provided for @deckOptionsFsrsHealthCheckSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the FSRS health-check setting.'**
  String get deckOptionsFsrsHealthCheckSaveFailed;

  /// No description provided for @deckOptionsFsrsHealthCheckRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get deckOptionsFsrsHealthCheckRetry;

  /// No description provided for @deckOptionsFsrsComputeCancelled.
  ///
  /// In en, this message translates to:
  /// **'FSRS parameter computation cancelled.'**
  String get deckOptionsFsrsComputeCancelled;

  /// No description provided for @deckOptionsFsrsComputeCancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling FSRS parameter computation…'**
  String get deckOptionsFsrsComputeCancelling;

  /// No description provided for @deckOptionsFsrsComputeProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'FSRS parameter computation progress'**
  String get deckOptionsFsrsComputeProgressLabel;

  /// No description provided for @deckOptionsFsrsParamsOptimal.
  ///
  /// In en, this message translates to:
  /// **'FSRS parameters are already optimal.'**
  String get deckOptionsFsrsParamsOptimal;

  /// No description provided for @deckOptionsFsrsNoReviews.
  ///
  /// In en, this message translates to:
  /// **'No review history is available for FSRS computation.'**
  String get deckOptionsFsrsNoReviews;

  /// No description provided for @deckOptionsFsrsGoodFit.
  ///
  /// In en, this message translates to:
  /// **'The FSRS health check passed.'**
  String get deckOptionsFsrsGoodFit;

  /// No description provided for @deckOptionsFsrsBadFit.
  ///
  /// In en, this message translates to:
  /// **'The FSRS health check suggests a poor fit.'**
  String get deckOptionsFsrsBadFit;

  /// No description provided for @deckOptionsFsrsParametersUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Computed FSRS parameters, unsaved'**
  String get deckOptionsFsrsParametersUnsaved;

  /// No description provided for @deckOptionsFsrsLegacyEvaluate.
  ///
  /// In en, this message translates to:
  /// **'Evaluate legacy FSRS parameters'**
  String get deckOptionsFsrsLegacyEvaluate;

  /// No description provided for @deckOptionsFsrsLegacyCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel legacy FSRS evaluation'**
  String get deckOptionsFsrsLegacyCancel;

  /// No description provided for @deckOptionsFsrsLegacyCancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling legacy FSRS evaluation…'**
  String get deckOptionsFsrsLegacyCancelling;

  /// No description provided for @deckOptionsFsrsLegacyCancelled.
  ///
  /// In en, this message translates to:
  /// **'Legacy FSRS evaluation cancelled.'**
  String get deckOptionsFsrsLegacyCancelled;

  /// No description provided for @deckOptionsFsrsLegacyProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Legacy FSRS evaluation progress'**
  String get deckOptionsFsrsLegacyProgressLabel;

  /// No description provided for @deckOptionsFsrsLegacyNoReviews.
  ///
  /// In en, this message translates to:
  /// **'No review history is available for legacy FSRS evaluation.'**
  String get deckOptionsFsrsLegacyNoReviews;

  /// No description provided for @deckOptionsFsrsLegacyNotEnoughData.
  ///
  /// In en, this message translates to:
  /// **'There is not enough review data to evaluate these FSRS parameters.'**
  String get deckOptionsFsrsLegacyNotEnoughData;

  /// No description provided for @deckOptionsFsrsLegacyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not evaluate legacy FSRS parameters.'**
  String get deckOptionsFsrsLegacyFailed;

  /// No description provided for @deckOptionsFsrsLegacyResult.
  ///
  /// In en, this message translates to:
  /// **'Log loss: {logLoss}, RMSE (bins): {rmse}%. Smaller is better.'**
  String deckOptionsFsrsLegacyResult(String logLoss, String rmse);

  /// No description provided for @deckOptionsSavedButFsrsReloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Deck options were saved, but FSRS parameters could not be reloaded.'**
  String get deckOptionsSavedButFsrsReloadFailed;

  /// No description provided for @deckOptionsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter whole numbers between 0 and 9999 and non-negative seconds.'**
  String get deckOptionsInvalid;

  /// No description provided for @deckQuestionAction.
  ///
  /// In en, this message translates to:
  /// **'Question action'**
  String get deckQuestionAction;

  /// No description provided for @deckAnswerAction.
  ///
  /// In en, this message translates to:
  /// **'Answer action'**
  String get deckAnswerAction;

  /// No description provided for @deckSecondsToShowQuestion.
  ///
  /// In en, this message translates to:
  /// **'Seconds to show question'**
  String get deckSecondsToShowQuestion;

  /// No description provided for @deckSecondsToShowAnswer.
  ///
  /// In en, this message translates to:
  /// **'Seconds to show answer'**
  String get deckSecondsToShowAnswer;

  /// No description provided for @deckWaitForAudio.
  ///
  /// In en, this message translates to:
  /// **'Wait for audio'**
  String get deckWaitForAudio;

  /// No description provided for @deckAutoAdvanceShowAnswer.
  ///
  /// In en, this message translates to:
  /// **'Show answer'**
  String get deckAutoAdvanceShowAnswer;

  /// No description provided for @deckAutoAdvanceShowReminder.
  ///
  /// In en, this message translates to:
  /// **'Show reminder'**
  String get deckAutoAdvanceShowReminder;

  /// No description provided for @deckAutoAdvanceBuryCard.
  ///
  /// In en, this message translates to:
  /// **'Bury card'**
  String get deckAutoAdvanceBuryCard;

  /// No description provided for @deckAutoAdvanceAnswerAgain.
  ///
  /// In en, this message translates to:
  /// **'Answer Again'**
  String get deckAutoAdvanceAnswerAgain;

  /// No description provided for @deckAutoAdvanceAnswerGood.
  ///
  /// In en, this message translates to:
  /// **'Answer Good'**
  String get deckAutoAdvanceAnswerGood;

  /// No description provided for @deckAutoAdvanceAnswerHard.
  ///
  /// In en, this message translates to:
  /// **'Answer Hard'**
  String get deckAutoAdvanceAnswerHard;

  /// No description provided for @deckOptionsDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get deckOptionsDiscardTitle;

  /// No description provided for @deckOptionsDiscardMessage.
  ///
  /// In en, this message translates to:
  /// **'Your deck option changes have not been saved.'**
  String get deckOptionsDiscardMessage;

  /// No description provided for @deckOptionsDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get deckOptionsDiscard;

  /// No description provided for @customStudy.
  ///
  /// In en, this message translates to:
  /// **'Custom study'**
  String get customStudy;

  /// No description provided for @exportDeck.
  ///
  /// In en, this message translates to:
  /// **'Export deck'**
  String get exportDeck;

  /// No description provided for @exportDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Export deck'**
  String get exportDialogTitle;

  /// No description provided for @exportFormat.
  ///
  /// In en, this message translates to:
  /// **'Export format'**
  String get exportFormat;

  /// No description provided for @exportScope.
  ///
  /// In en, this message translates to:
  /// **'Decks'**
  String get exportScope;

  /// No description provided for @allDecks.
  ///
  /// In en, this message translates to:
  /// **'All decks'**
  String get allDecks;

  /// No description provided for @exportCollection.
  ///
  /// In en, this message translates to:
  /// **'Anki collection package (.colpkg)'**
  String get exportCollection;

  /// No description provided for @exportApkg.
  ///
  /// In en, this message translates to:
  /// **'Anki deck package (.apkg)'**
  String get exportApkg;

  /// No description provided for @exportNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes in plain text (.txt)'**
  String get exportNotes;

  /// No description provided for @exportCards.
  ///
  /// In en, this message translates to:
  /// **'Cards in plain text (.txt)'**
  String get exportCards;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @exportUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This export format is not supported yet.'**
  String get exportUnsupported;

  /// No description provided for @importDeck.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importDeck;

  /// No description provided for @importUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.'**
  String get importUnavailable;

  /// No description provided for @importInProgress.
  ///
  /// In en, this message translates to:
  /// **'Importing file…'**
  String get importInProgress;

  /// No description provided for @importComplete.
  ///
  /// In en, this message translates to:
  /// **'Import complete: {summary}'**
  String importComplete(String summary);

  /// No description provided for @collectionImportCommittedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Import finished, but the collection could not reopen. Reopen it without importing again.'**
  String get collectionImportCommittedUnavailable;

  /// No description provided for @collectionImportReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen collection'**
  String get collectionImportReopen;

  /// No description provided for @collectionImportReopenFailed.
  ///
  /// In en, this message translates to:
  /// **'The imported collection still could not open. You can try reopening it again without importing.'**
  String get collectionImportReopenFailed;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be imported. Check the file and try again.'**
  String get importFailed;

  /// No description provided for @importRetry.
  ///
  /// In en, this message translates to:
  /// **'Choose file again'**
  String get importRetry;

  /// No description provided for @exportReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Export ready'**
  String get exportReadyTitle;

  /// No description provided for @exportSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get exportSave;

  /// No description provided for @exportShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get exportShare;

  /// No description provided for @exportDeliveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not deliver the export. Try again.'**
  String get exportDeliveryFailed;

  /// No description provided for @exportTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This export is too large to keep ready. Try a smaller deck.'**
  String get exportTooLarge;

  /// No description provided for @exportPendingStoreFull.
  ///
  /// In en, this message translates to:
  /// **'Too many exports are waiting. Finish or close a pending export and try again.'**
  String get exportPendingStoreFull;

  /// No description provided for @exportShareTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This export is too large to share from Linux. Use Save instead.'**
  String get exportShareTooLarge;

  /// No description provided for @exportBinaryShareUnsupported.
  ///
  /// In en, this message translates to:
  /// **'File sharing is unavailable on Linux for this export. Use Save instead.'**
  String get exportBinaryShareUnsupported;

  /// No description provided for @includeScheduling.
  ///
  /// In en, this message translates to:
  /// **'Include scheduling information'**
  String get includeScheduling;

  /// No description provided for @includeDeckConfigs.
  ///
  /// In en, this message translates to:
  /// **'Include deck configurations'**
  String get includeDeckConfigs;

  /// No description provided for @includeMedia.
  ///
  /// In en, this message translates to:
  /// **'Include media'**
  String get includeMedia;

  /// No description provided for @includeLegacy.
  ///
  /// In en, this message translates to:
  /// **'Support older Anki versions'**
  String get includeLegacy;

  /// No description provided for @includeHtml.
  ///
  /// In en, this message translates to:
  /// **'Include HTML and media references'**
  String get includeHtml;

  /// No description provided for @includeTags.
  ///
  /// In en, this message translates to:
  /// **'Include tags'**
  String get includeTags;

  /// No description provided for @includeDeckName.
  ///
  /// In en, this message translates to:
  /// **'Include deck'**
  String get includeDeckName;

  /// No description provided for @includeNotetypeName.
  ///
  /// In en, this message translates to:
  /// **'Include note type'**
  String get includeNotetypeName;

  /// No description provided for @includeGuid.
  ///
  /// In en, this message translates to:
  /// **'Include GUID'**
  String get includeGuid;

  /// No description provided for @unbury.
  ///
  /// In en, this message translates to:
  /// **'Unbury cards'**
  String get unbury;

  /// AnkiDroid 2.25.3 resource create_shortcut from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Create shortcut'**
  String get createShortcut;

  /// The Android host accepted a pinned-shortcut request; the user may still need to confirm it.
  ///
  /// In en, this message translates to:
  /// **'Shortcut request sent. Complete the confirmation on your launcher to add it.'**
  String get deckShortcutRequestSent;

  /// AnkiDroid 2.25.3 resource create_shortcut_failed from 02-strings.xml.
  ///
  /// In en, this message translates to:
  /// **'Your home screen does not allow AnkiDroid to add shortcuts'**
  String get deckShortcutUnsupported;

  /// AnkiDroid 2.25.3 resource create_shortcut_error from 02-strings.xml; the Android %s error detail maps to {error}.
  ///
  /// In en, this message translates to:
  /// **'Error adding shortcut: {error}'**
  String deckShortcutRequestFailed(String error);

  /// Checking whether pinned shortcuts are supported failed.
  ///
  /// In en, this message translates to:
  /// **'Shortcut support could not be checked: {error}'**
  String deckShortcutSupportFailed(String error);

  /// No description provided for @editDeckDescription.
  ///
  /// In en, this message translates to:
  /// **'Edit deck description'**
  String get editDeckDescription;

  /// No description provided for @deckDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get deckDescriptionLabel;

  /// No description provided for @deckDescriptionMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Format as Markdown'**
  String get deckDescriptionMarkdown;

  /// No description provided for @deckDescriptionSaved.
  ///
  /// In en, this message translates to:
  /// **'Deck description saved'**
  String get deckDescriptionSaved;

  /// No description provided for @deckDescriptionDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get deckDescriptionDiscardTitle;

  /// No description provided for @deckDescriptionDiscardMessage.
  ///
  /// In en, this message translates to:
  /// **'Your unsaved description changes will be lost.'**
  String get deckDescriptionDiscardMessage;

  /// No description provided for @deckDescriptionDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get deckDescriptionDiscard;

  /// No description provided for @deckDescriptionSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Deck description could not be saved'**
  String get deckDescriptionSaveFailed;

  /// No description provided for @scheduleReminders.
  ///
  /// In en, this message translates to:
  /// **'Schedule review reminders'**
  String get scheduleReminders;

  /// No description provided for @deleteDeck.
  ///
  /// In en, this message translates to:
  /// **'Delete deck'**
  String get deleteDeck;

  /// No description provided for @expandDeck.
  ///
  /// In en, this message translates to:
  /// **'Expand {name}'**
  String expandDeck(String name);

  /// No description provided for @collapseDeck.
  ///
  /// In en, this message translates to:
  /// **'Collapse {name}'**
  String collapseDeck(String name);

  /// No description provided for @cardBrowserTitle.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get cardBrowserTitle;

  /// No description provided for @browserSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search cards'**
  String get browserSearchHint;

  /// No description provided for @browserManageColumns.
  ///
  /// In en, this message translates to:
  /// **'Manage columns'**
  String get browserManageColumns;

  /// No description provided for @browserColumnOptions.
  ///
  /// In en, this message translates to:
  /// **'Column options'**
  String get browserColumnOptions;

  /// No description provided for @browserColumnOptionsForColumn.
  ///
  /// In en, this message translates to:
  /// **'Column options: {column}'**
  String browserColumnOptionsForColumn(String column);

  /// No description provided for @browserRemoveColumn.
  ///
  /// In en, this message translates to:
  /// **'Remove column'**
  String get browserRemoveColumn;

  /// No description provided for @browserMoveColumnUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get browserMoveColumnUp;

  /// No description provided for @browserMoveColumnDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get browserMoveColumnDown;

  /// No description provided for @browserAdvancedFieldSearch.
  ///
  /// In en, this message translates to:
  /// **'Advanced field search'**
  String get browserAdvancedFieldSearch;

  /// No description provided for @browserAdvancedSearchType.
  ///
  /// In en, this message translates to:
  /// **'Search type'**
  String get browserAdvancedSearchType;

  /// No description provided for @browserAdvancedSearchField.
  ///
  /// In en, this message translates to:
  /// **'Field'**
  String get browserAdvancedSearchField;

  /// No description provided for @browserAdvancedSearchText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get browserAdvancedSearchText;

  /// No description provided for @browserAdvancedSearchInsert.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get browserAdvancedSearchInsert;

  /// No description provided for @browserAdvancedSearchNamedField.
  ///
  /// In en, this message translates to:
  /// **'Search a named field'**
  String get browserAdvancedSearchNamedField;

  /// No description provided for @browserAdvancedSearchExactField.
  ///
  /// In en, this message translates to:
  /// **'Search a named field (exact text match)'**
  String get browserAdvancedSearchExactField;

  /// No description provided for @browserAdvancedSearchEmptyField.
  ///
  /// In en, this message translates to:
  /// **'Notes with an empty field'**
  String get browserAdvancedSearchEmptyField;

  /// No description provided for @browserAdvancedSearchNonEmptyField.
  ///
  /// In en, this message translates to:
  /// **'Notes with a non-empty field'**
  String get browserAdvancedSearchNonEmptyField;

  /// No description provided for @browserAdvancedSearchEitherEmptyField.
  ///
  /// In en, this message translates to:
  /// **'Notes with a field (empty or non-empty)'**
  String get browserAdvancedSearchEitherEmptyField;

  /// No description provided for @browserApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get browserApply;

  /// No description provided for @browserHistoryAllCards.
  ///
  /// In en, this message translates to:
  /// **'All cards'**
  String get browserHistoryAllCards;

  /// No description provided for @browserHistoryFiltered.
  ///
  /// In en, this message translates to:
  /// **'Filtered search'**
  String get browserHistoryFiltered;

  /// No description provided for @browserHistoryEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit search'**
  String get browserHistoryEdit;

  /// No description provided for @browserHistoryRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get browserHistoryRemove;

  /// No description provided for @browserHistoryShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get browserHistoryShowMore;

  /// No description provided for @browserHistoryShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get browserHistoryShowLess;

  /// No description provided for @browserHistoryClear.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get browserHistoryClear;

  /// No description provided for @browserFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get browserFilters;

  /// No description provided for @browserAllDecks.
  ///
  /// In en, this message translates to:
  /// **'All decks'**
  String get browserAllDecks;

  /// No description provided for @browserSelectedDeck.
  ///
  /// In en, this message translates to:
  /// **'Deck: {name}'**
  String browserSelectedDeck(String name);

  /// No description provided for @browserFilterDecks.
  ///
  /// In en, this message translates to:
  /// **'Decks'**
  String get browserFilterDecks;

  /// No description provided for @browserFilterNoteTypes.
  ///
  /// In en, this message translates to:
  /// **'Note types'**
  String get browserFilterNoteTypes;

  /// No description provided for @browserFilterTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get browserFilterTags;

  /// No description provided for @browserFilterFlags.
  ///
  /// In en, this message translates to:
  /// **'Flags'**
  String get browserFilterFlags;

  /// No description provided for @browserFilterCardStates.
  ///
  /// In en, this message translates to:
  /// **'Card states'**
  String get browserFilterCardStates;

  /// No description provided for @browserFilterFlagNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get browserFilterFlagNone;

  /// No description provided for @browserFilterFlagRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get browserFilterFlagRed;

  /// No description provided for @browserFilterFlagOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get browserFilterFlagOrange;

  /// No description provided for @browserFilterFlagGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get browserFilterFlagGreen;

  /// No description provided for @browserFilterFlagBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get browserFilterFlagBlue;

  /// No description provided for @browserFilterFlagPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get browserFilterFlagPink;

  /// No description provided for @browserFilterFlagTurquoise.
  ///
  /// In en, this message translates to:
  /// **'Turquoise'**
  String get browserFilterFlagTurquoise;

  /// No description provided for @browserFilterFlagPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get browserFilterFlagPurple;

  /// No description provided for @browserFilterCardStateNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get browserFilterCardStateNew;

  /// No description provided for @browserFilterCardStateLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get browserFilterCardStateLearning;

  /// No description provided for @browserFilterCardStateReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get browserFilterCardStateReview;

  /// No description provided for @browserFilterCardStateBuried.
  ///
  /// In en, this message translates to:
  /// **'Buried'**
  String get browserFilterCardStateBuried;

  /// No description provided for @browserFilterCardStateSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get browserFilterCardStateSuspended;

  /// No description provided for @browserSaveSearch.
  ///
  /// In en, this message translates to:
  /// **'Save search'**
  String get browserSaveSearch;

  /// No description provided for @browserSavedSearches.
  ///
  /// In en, this message translates to:
  /// **'Saved searches'**
  String get browserSavedSearches;

  /// No description provided for @browserSavedSearchName.
  ///
  /// In en, this message translates to:
  /// **'Search name'**
  String get browserSavedSearchName;

  /// No description provided for @browserSavedSearchDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A saved search already has that name'**
  String get browserSavedSearchDuplicate;

  /// No description provided for @browserNoSavedSearches.
  ///
  /// In en, this message translates to:
  /// **'No saved searches'**
  String get browserNoSavedSearches;

  /// No description provided for @browserSubmitSavedSearch.
  ///
  /// In en, this message translates to:
  /// **'Search with this query'**
  String get browserSubmitSavedSearch;

  /// No description provided for @browserApplySavedSearch.
  ///
  /// In en, this message translates to:
  /// **'Apply query for editing'**
  String get browserApplySavedSearch;

  /// No description provided for @browserNoCards.
  ///
  /// In en, this message translates to:
  /// **'No cards found'**
  String get browserNoCards;

  /// No description provided for @browserColumnQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get browserColumnQuestion;

  /// No description provided for @browserColumnAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get browserColumnAnswer;

  /// No description provided for @browserColumnSortField.
  ///
  /// In en, this message translates to:
  /// **'Sort field'**
  String get browserColumnSortField;

  /// No description provided for @browserColumnDeck.
  ///
  /// In en, this message translates to:
  /// **'Deck'**
  String get browserColumnDeck;

  /// No description provided for @browserColumnTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get browserColumnTags;

  /// No description provided for @browserColumnCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get browserColumnCards;

  /// No description provided for @browserColumnCardType.
  ///
  /// In en, this message translates to:
  /// **'Card type'**
  String get browserColumnCardType;

  /// No description provided for @browserColumnNoteType.
  ///
  /// In en, this message translates to:
  /// **'Note type'**
  String get browserColumnNoteType;

  /// No description provided for @browserColumnDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get browserColumnDue;

  /// No description provided for @browserColumnEase.
  ///
  /// In en, this message translates to:
  /// **'Ease'**
  String get browserColumnEase;

  /// No description provided for @browserColumnAverageEase.
  ///
  /// In en, this message translates to:
  /// **'Average ease'**
  String get browserColumnAverageEase;

  /// No description provided for @browserColumnCardModified.
  ///
  /// In en, this message translates to:
  /// **'Card modified'**
  String get browserColumnCardModified;

  /// No description provided for @browserColumnCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get browserColumnCreated;

  /// No description provided for @browserColumnNoteModified.
  ///
  /// In en, this message translates to:
  /// **'Note modified'**
  String get browserColumnNoteModified;

  /// No description provided for @browserColumnInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get browserColumnInterval;

  /// No description provided for @browserColumnAverageInterval.
  ///
  /// In en, this message translates to:
  /// **'Average interval'**
  String get browserColumnAverageInterval;

  /// No description provided for @browserColumnLapses.
  ///
  /// In en, this message translates to:
  /// **'Lapses'**
  String get browserColumnLapses;

  /// No description provided for @browserColumnReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get browserColumnReviews;

  /// No description provided for @browserColumnFsrsDifficulty.
  ///
  /// In en, this message translates to:
  /// **'FSRS difficulty'**
  String get browserColumnFsrsDifficulty;

  /// No description provided for @browserColumnFsrsRetrievability.
  ///
  /// In en, this message translates to:
  /// **'FSRS retrievability'**
  String get browserColumnFsrsRetrievability;

  /// No description provided for @browserColumnFsrsStability.
  ///
  /// In en, this message translates to:
  /// **'FSRS stability'**
  String get browserColumnFsrsStability;

  /// No description provided for @browserColumnOriginalPosition.
  ///
  /// In en, this message translates to:
  /// **'New card position'**
  String get browserColumnOriginalPosition;

  /// No description provided for @browserDueFiltered.
  ///
  /// In en, this message translates to:
  /// **'Filtered'**
  String get browserDueFiltered;

  /// No description provided for @browserNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get browserNew;

  /// No description provided for @browserDueNew.
  ///
  /// In en, this message translates to:
  /// **'New {count}'**
  String browserDueNew(int count);

  /// No description provided for @browserLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get browserLearning;

  /// No description provided for @browserTimespanSecond.
  ///
  /// In en, this message translates to:
  /// **'{amount} second'**
  String browserTimespanSecond(String amount);

  /// No description provided for @browserTimespanSeconds.
  ///
  /// In en, this message translates to:
  /// **'{amount, plural, one{{count} second} other{{count} seconds}}'**
  String browserTimespanSeconds(num amount, String count);

  /// No description provided for @browserTimespanMinute.
  ///
  /// In en, this message translates to:
  /// **'{amount} minute'**
  String browserTimespanMinute(String amount);

  /// No description provided for @browserTimespanMinutes.
  ///
  /// In en, this message translates to:
  /// **'{amount, plural, one{{count} minute} other{{count} minutes}}'**
  String browserTimespanMinutes(num amount, String count);

  /// No description provided for @browserTimespanHour.
  ///
  /// In en, this message translates to:
  /// **'{amount} hour'**
  String browserTimespanHour(String amount);

  /// No description provided for @browserTimespanHours.
  ///
  /// In en, this message translates to:
  /// **'{amount, plural, one{{count} hour} other{{count} hours}}'**
  String browserTimespanHours(num amount, String count);

  /// No description provided for @browserTimespanDay.
  ///
  /// In en, this message translates to:
  /// **'{amount} day'**
  String browserTimespanDay(String amount);

  /// No description provided for @browserTimespanDays.
  ///
  /// In en, this message translates to:
  /// **'{amount, plural, one{{count} day} other{{count} days}}'**
  String browserTimespanDays(num amount, String count);

  /// No description provided for @browserTimespanMonth.
  ///
  /// In en, this message translates to:
  /// **'{amount} month'**
  String browserTimespanMonth(String amount);

  /// No description provided for @browserTimespanMonths.
  ///
  /// In en, this message translates to:
  /// **'{amount, plural, one{{count} month} other{{count} months}}'**
  String browserTimespanMonths(num amount, String count);

  /// No description provided for @browserTimespanYear.
  ///
  /// In en, this message translates to:
  /// **'{amount} year'**
  String browserTimespanYear(String amount);

  /// No description provided for @browserTimespanYears.
  ///
  /// In en, this message translates to:
  /// **'{amount, plural, one{{count} year} other{{count} years}}'**
  String browserTimespanYears(num amount, String count);

  /// No description provided for @browserNoNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes found'**
  String get browserNoNotes;

  /// No description provided for @browserMode.
  ///
  /// In en, this message translates to:
  /// **'Browser mode'**
  String get browserMode;

  /// No description provided for @browserModeCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get browserModeCards;

  /// No description provided for @browserModeNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get browserModeNotes;

  /// No description provided for @browserLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load cards'**
  String get browserLoadFailed;

  /// No description provided for @browserActionFailed.
  ///
  /// In en, this message translates to:
  /// **'The browser action could not be completed'**
  String get browserActionFailed;

  /// No description provided for @browserPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Card Preview'**
  String get browserPreviewTitle;

  /// AnkiDroid 2.25.3 studyoptions_start from 01-core.xml; its comment identifies it as the Reviewer activity title and launch button.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get reviewerTitle;

  /// No description provided for @reviewerAutoAdvance.
  ///
  /// In en, this message translates to:
  /// **'Auto advance'**
  String get reviewerAutoAdvance;

  /// No description provided for @reviewerAutoAdvanceActivated.
  ///
  /// In en, this message translates to:
  /// **'Auto advance activated'**
  String get reviewerAutoAdvanceActivated;

  /// No description provided for @reviewerAutoAdvanceDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Auto advance deactivated'**
  String get reviewerAutoAdvanceDeactivated;

  /// No description provided for @reviewerQuestionReminder.
  ///
  /// In en, this message translates to:
  /// **'Question time elapsed'**
  String get reviewerQuestionReminder;

  /// No description provided for @reviewerAnswerReminder.
  ///
  /// In en, this message translates to:
  /// **'Answer time elapsed'**
  String get reviewerAnswerReminder;

  /// No description provided for @reviewerAnswerTimerSemantics.
  ///
  /// In en, this message translates to:
  /// **'Time elapsed: {time}'**
  String reviewerAnswerTimerSemantics(String time);

  /// AnkiDroid 2.25.3 show_answer from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Show answer'**
  String get reviewerShowAnswer;

  /// No description provided for @reviewerReplayAudio.
  ///
  /// In en, this message translates to:
  /// **'Replay audio'**
  String get reviewerReplayAudio;

  /// No description provided for @reviewerRecordVoice.
  ///
  /// In en, this message translates to:
  /// **'Record voice answer'**
  String get reviewerRecordVoice;

  /// No description provided for @reviewerStopVoiceRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop voice recording'**
  String get reviewerStopVoiceRecording;

  /// No description provided for @reviewerSaveVoice.
  ///
  /// In en, this message translates to:
  /// **'Save voice recording'**
  String get reviewerSaveVoice;

  /// No description provided for @reviewerReplayVoice.
  ///
  /// In en, this message translates to:
  /// **'Replay voice recording'**
  String get reviewerReplayVoice;

  /// No description provided for @reviewerStopVoicePlayback.
  ///
  /// In en, this message translates to:
  /// **'Stop voice playback'**
  String get reviewerStopVoicePlayback;

  /// No description provided for @reviewerVoiceSaved.
  ///
  /// In en, this message translates to:
  /// **'Voice recording saved for this card.'**
  String get reviewerVoiceSaved;

  /// No description provided for @reviewerVoiceSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Voice recording could not be saved.'**
  String get reviewerVoiceSaveFailed;

  /// No description provided for @reviewerVoicePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required to record a voice answer.'**
  String get reviewerVoicePermissionDenied;

  /// No description provided for @reviewerVoiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice recording is unavailable on this device.'**
  String get reviewerVoiceUnavailable;

  /// No description provided for @reviewerTypeAnswerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Typed answer checking is unavailable for this collection.'**
  String get reviewerTypeAnswerUnavailable;

  /// No description provided for @reviewerTypeAnswerFailed.
  ///
  /// In en, this message translates to:
  /// **'Typed answer checking failed. Please try again or reveal the answer.'**
  String get reviewerTypeAnswerFailed;

  /// No description provided for @reviewerAudioPlay.
  ///
  /// In en, this message translates to:
  /// **'Play audio'**
  String get reviewerAudioPlay;

  /// No description provided for @reviewerAudioStop.
  ///
  /// In en, this message translates to:
  /// **'Stop audio'**
  String get reviewerAudioStop;

  /// No description provided for @reviewerVideoPlay.
  ///
  /// In en, this message translates to:
  /// **'Play video'**
  String get reviewerVideoPlay;

  /// No description provided for @reviewerVideoPause.
  ///
  /// In en, this message translates to:
  /// **'Pause video'**
  String get reviewerVideoPause;

  /// No description provided for @reviewerVideoMute.
  ///
  /// In en, this message translates to:
  /// **'Mute video'**
  String get reviewerVideoMute;

  /// No description provided for @reviewerVideoUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute video'**
  String get reviewerVideoUnmute;

  /// No description provided for @reviewerVideoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Video unavailable'**
  String get reviewerVideoUnavailable;

  /// AnkiDroid 2.25.3 ease_button_again from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Again'**
  String get reviewerAgain;

  /// AnkiDroid 2.25.3 ease_button_hard from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get reviewerHard;

  /// AnkiDroid 2.25.3 ease_button_good from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get reviewerGood;

  /// AnkiDroid 2.25.3 ease_button_easy from 01-core.xml.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get reviewerEasy;

  /// No description provided for @reviewerNoCards.
  ///
  /// In en, this message translates to:
  /// **'No cards are available to study in this deck.'**
  String get reviewerNoCards;

  /// No description provided for @reviewerCardInfoActions.
  ///
  /// In en, this message translates to:
  /// **'Card information actions'**
  String get reviewerCardInfoActions;

  /// No description provided for @reviewerPreviousCardInfo.
  ///
  /// In en, this message translates to:
  /// **'Previous card info'**
  String get reviewerPreviousCardInfo;

  /// No description provided for @reviewerPreviousCardInfoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No card to display'**
  String get reviewerPreviousCardInfoUnavailable;

  /// No description provided for @reviewerActionFailed.
  ///
  /// In en, this message translates to:
  /// **'The review action could not be completed.'**
  String get reviewerActionFailed;

  /// AnkiDroid 2.25.3 timebox_reached_title from 02-strings.xml.
  ///
  /// In en, this message translates to:
  /// **'Timebox reached'**
  String get reviewerTimeboxTitle;

  /// AnkiDroid 2.25.3 timebox_reached plural from 02-strings.xml. duration is the localized in_minutes plural.
  ///
  /// In en, this message translates to:
  /// **'{reps, plural, one{{reps} card studied in {duration}} other{{reps} cards studied in {duration}}}'**
  String reviewerTimeboxBody(int reps, String duration);

  /// AnkiDroid 2.25.3 in_minutes plural from 02-strings.xml.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, one{{minutes} minute} other{{minutes} minutes}}'**
  String reviewerTimeboxDuration(int minutes);

  /// AnkiDroid 2.25.3 dialog_continue from 03-dialogs.xml, used as the Timebox continue action.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get reviewerTimeboxContinue;

  /// No description provided for @reviewerTimeboxFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get reviewerTimeboxFinish;

  /// No description provided for @backToDecks.
  ///
  /// In en, this message translates to:
  /// **'Back to decks'**
  String get backToDecks;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @browserPreviewLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'This preview could not be loaded. The card or collection may have changed.'**
  String get browserPreviewLoadFailed;

  /// No description provided for @browserPreviewRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get browserPreviewRetry;

  /// No description provided for @browserPreviewMark.
  ///
  /// In en, this message translates to:
  /// **'Toggle mark'**
  String get browserPreviewMark;

  /// No description provided for @browserPreviewFlag.
  ///
  /// In en, this message translates to:
  /// **'Set flag'**
  String get browserPreviewFlag;

  /// No description provided for @browserPreviewEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get browserPreviewEdit;

  /// No description provided for @browserPreviewActionFailed.
  ///
  /// In en, this message translates to:
  /// **'The preview action could not be completed.'**
  String get browserPreviewActionFailed;

  /// No description provided for @browserPreviewFlagNone.
  ///
  /// In en, this message translates to:
  /// **'No flag'**
  String get browserPreviewFlagNone;

  /// No description provided for @browserPreviewFlagRed.
  ///
  /// In en, this message translates to:
  /// **'Red flag'**
  String get browserPreviewFlagRed;

  /// No description provided for @browserPreviewFlagOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange flag'**
  String get browserPreviewFlagOrange;

  /// No description provided for @browserPreviewFlagGreen.
  ///
  /// In en, this message translates to:
  /// **'Green flag'**
  String get browserPreviewFlagGreen;

  /// No description provided for @browserPreviewFlagBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue flag'**
  String get browserPreviewFlagBlue;

  /// No description provided for @browserPreviewFlagPink.
  ///
  /// In en, this message translates to:
  /// **'Pink flag'**
  String get browserPreviewFlagPink;

  /// No description provided for @browserPreviewFlagTurquoise.
  ///
  /// In en, this message translates to:
  /// **'Turquoise flag'**
  String get browserPreviewFlagTurquoise;

  /// No description provided for @browserPreviewFlagPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple flag'**
  String get browserPreviewFlagPurple;

  /// No description provided for @browserPreviewPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous card'**
  String get browserPreviewPrevious;

  /// No description provided for @browserPreviewNext.
  ///
  /// In en, this message translates to:
  /// **'Next card'**
  String get browserPreviewNext;

  /// No description provided for @browserPreviewShowAnswer.
  ///
  /// In en, this message translates to:
  /// **'Show answer'**
  String get browserPreviewShowAnswer;

  /// No description provided for @browserPreviewBackSideOnly.
  ///
  /// In en, this message translates to:
  /// **'Show answers only'**
  String get browserPreviewBackSideOnly;

  /// No description provided for @browserPreviewProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String browserPreviewProgress(int current, int total);

  /// No description provided for @browserPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get browserPreview;

  /// No description provided for @browserEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit selected'**
  String get browserEdit;

  /// No description provided for @browserBulkActions.
  ///
  /// In en, this message translates to:
  /// **'Actions for selected cards'**
  String get browserBulkActions;

  /// No description provided for @browserBulkActionCompleted.
  ///
  /// In en, this message translates to:
  /// **'Browser action completed'**
  String get browserBulkActionCompleted;

  /// No description provided for @browserBulkActionUndone.
  ///
  /// In en, this message translates to:
  /// **'Browser action undone'**
  String get browserBulkActionUndone;

  /// No description provided for @browserCollectionAction.
  ///
  /// In en, this message translates to:
  /// **'collection action'**
  String get browserCollectionAction;

  /// No description provided for @collectionUndoLabelEditNote.
  ///
  /// In en, this message translates to:
  /// **'edit note'**
  String get collectionUndoLabelEditNote;

  /// No description provided for @collectionUndoLabelSuspendCards.
  ///
  /// In en, this message translates to:
  /// **'suspend cards'**
  String get collectionUndoLabelSuspendCards;

  /// No description provided for @collectionUndoLabelBuryCards.
  ///
  /// In en, this message translates to:
  /// **'bury cards'**
  String get collectionUndoLabelBuryCards;

  /// No description provided for @collectionUndoLabelDeleteCards.
  ///
  /// In en, this message translates to:
  /// **'delete cards'**
  String get collectionUndoLabelDeleteCards;

  /// No description provided for @collectionUndoLabelUnburyCards.
  ///
  /// In en, this message translates to:
  /// **'unbury cards'**
  String get collectionUndoLabelUnburyCards;

  /// No description provided for @collectionUndoLabelEmptyFilteredDeck.
  ///
  /// In en, this message translates to:
  /// **'empty filtered deck'**
  String get collectionUndoLabelEmptyFilteredDeck;

  /// No description provided for @collectionUndoLabelBuildFilteredDeck.
  ///
  /// In en, this message translates to:
  /// **'build filtered deck'**
  String get collectionUndoLabelBuildFilteredDeck;

  /// No description provided for @collectionUndoLabelExtendStudyLimits.
  ///
  /// In en, this message translates to:
  /// **'extend today\'s study limits'**
  String get collectionUndoLabelExtendStudyLimits;

  /// No description provided for @collectionUndoLabelChangeDeckDescription.
  ///
  /// In en, this message translates to:
  /// **'change deck description'**
  String get collectionUndoLabelChangeDeckDescription;

  /// No description provided for @collectionUndoLabelChangeDeckLimits.
  ///
  /// In en, this message translates to:
  /// **'change deck limits'**
  String get collectionUndoLabelChangeDeckLimits;

  /// No description provided for @collectionUndoLabelChangeDeckOptions.
  ///
  /// In en, this message translates to:
  /// **'change deck options'**
  String get collectionUndoLabelChangeDeckOptions;

  /// No description provided for @collectionUndoLabelCreateDeck.
  ///
  /// In en, this message translates to:
  /// **'create deck'**
  String get collectionUndoLabelCreateDeck;

  /// No description provided for @collectionUndoLabelDeleteDeck.
  ///
  /// In en, this message translates to:
  /// **'delete deck'**
  String get collectionUndoLabelDeleteDeck;

  /// No description provided for @collectionUndoLabelRenameDeck.
  ///
  /// In en, this message translates to:
  /// **'rename deck'**
  String get collectionUndoLabelRenameDeck;

  /// No description provided for @collectionUndoLabelSetCardFlag.
  ///
  /// In en, this message translates to:
  /// **'set card flag'**
  String get collectionUndoLabelSetCardFlag;

  /// No description provided for @browserCollectionOperationCompleted.
  ///
  /// In en, this message translates to:
  /// **'{action} completed'**
  String browserCollectionOperationCompleted(String action);

  /// No description provided for @browserCollectionOperationUndone.
  ///
  /// In en, this message translates to:
  /// **'{action} undone'**
  String browserCollectionOperationUndone(String action);

  /// No description provided for @browserCollectionOperationUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo {action}'**
  String browserCollectionOperationUndo(String action);

  /// No description provided for @browserCollectionOperationRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo {action}'**
  String browserCollectionOperationRedo(String action);

  /// No description provided for @collectionOperationCompleted.
  ///
  /// In en, this message translates to:
  /// **'{action} completed'**
  String collectionOperationCompleted(String action);

  /// No description provided for @collectionOperationUndone.
  ///
  /// In en, this message translates to:
  /// **'{action} undone'**
  String collectionOperationUndone(String action);

  /// No description provided for @collectionOperationUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo {action}'**
  String collectionOperationUndo(String action);

  /// No description provided for @collectionOperationRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo {action}'**
  String collectionOperationRedo(String action);

  /// No description provided for @collectionUndoCustomOperation.
  ///
  /// In en, this message translates to:
  /// **'Custom: {operation}'**
  String collectionUndoCustomOperation(String operation);

  /// No description provided for @browserUndoBulkAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get browserUndoBulkAction;

  /// No description provided for @browserRedoBulkAction.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get browserRedoBulkAction;

  /// No description provided for @browserSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get browserSuspend;

  /// No description provided for @browserBury.
  ///
  /// In en, this message translates to:
  /// **'Bury'**
  String get browserBury;

  /// No description provided for @browserDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get browserDelete;

  /// No description provided for @browserSelectRow.
  ///
  /// In en, this message translates to:
  /// **'Select {name}'**
  String browserSelectRow(String name);

  /// No description provided for @browserSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all results'**
  String get browserSelectAll;

  /// No description provided for @browserLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading cards…'**
  String get browserLoading;

  /// No description provided for @browserSort.
  ///
  /// In en, this message translates to:
  /// **'Sort cards'**
  String get browserSort;

  /// No description provided for @browserSortNoOrdering.
  ///
  /// In en, this message translates to:
  /// **'No sorting'**
  String get browserSortNoOrdering;

  /// No description provided for @browserSortActiveSection.
  ///
  /// In en, this message translates to:
  /// **'Active columns'**
  String get browserSortActiveSection;

  /// No description provided for @browserSortOtherSection.
  ///
  /// In en, this message translates to:
  /// **'Other sortable columns'**
  String get browserSortOtherSection;

  /// No description provided for @browserSortUnavailableSection.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get browserSortUnavailableSection;

  /// No description provided for @browserSortUseField.
  ///
  /// In en, this message translates to:
  /// **'Use Sort Field instead'**
  String get browserSortUseField;

  /// No description provided for @browserSortCardsOnly.
  ///
  /// In en, this message translates to:
  /// **'Available in Cards mode only'**
  String get browserSortCardsOnly;

  /// No description provided for @browserSortTextAscending.
  ///
  /// In en, this message translates to:
  /// **'A to Z'**
  String get browserSortTextAscending;

  /// No description provided for @browserSortTextDescending.
  ///
  /// In en, this message translates to:
  /// **'Z to A'**
  String get browserSortTextDescending;

  /// No description provided for @browserSortNumericAscending.
  ///
  /// In en, this message translates to:
  /// **'Low to high'**
  String get browserSortNumericAscending;

  /// No description provided for @browserSortNumericDescending.
  ///
  /// In en, this message translates to:
  /// **'High to low'**
  String get browserSortNumericDescending;

  /// No description provided for @browserSortDateAscending.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get browserSortDateAscending;

  /// No description provided for @browserSortDateDescending.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get browserSortDateDescending;

  /// No description provided for @editToolbar.
  ///
  /// In en, this message translates to:
  /// **'Formatting toolbar'**
  String get editToolbar;

  /// No description provided for @editBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get editBold;

  /// No description provided for @editItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get editItalic;

  /// No description provided for @editUnderline.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get editUnderline;

  /// No description provided for @controlsUndoFormatting.
  ///
  /// In en, this message translates to:
  /// **'Undo formatting'**
  String get controlsUndoFormatting;

  /// No description provided for @noteEditorSticky.
  ///
  /// In en, this message translates to:
  /// **'Keep this field for the next note'**
  String get noteEditorSticky;

  /// No description provided for @noteEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get noteEditorTitle;

  /// No description provided for @noteEditorAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get noteEditorAddTitle;

  /// No description provided for @noteEditorLoadError.
  ///
  /// In en, this message translates to:
  /// **'This note could not be loaded from the active collection.'**
  String get noteEditorLoadError;

  /// No description provided for @noteEditorSaveError.
  ///
  /// In en, this message translates to:
  /// **'Changes could not be saved. Try again.'**
  String get noteEditorSaveError;

  /// No description provided for @noteEditorInsertImage.
  ///
  /// In en, this message translates to:
  /// **'Insert image'**
  String get noteEditorInsertImage;

  /// No description provided for @noteEditorMediaUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image insertion requires a Core-managed collection.'**
  String get noteEditorMediaUnavailable;

  /// No description provided for @noteEditorMediaInsertError.
  ///
  /// In en, this message translates to:
  /// **'The image could not be added to the collection.'**
  String get noteEditorMediaInsertError;

  /// No description provided for @noteEditorDraftImageLimit.
  ///
  /// In en, this message translates to:
  /// **'Too many draft images, or the images are too large. Use a smaller file or finish this draft before adding more images.'**
  String get noteEditorDraftImageLimit;

  /// No description provided for @noteEditorDraftImageConflict.
  ///
  /// In en, this message translates to:
  /// **'An image name is no longer available. Remove its image markup and insert the image again before saving.'**
  String get noteEditorDraftImageConflict;

  /// No description provided for @noteEditorDraftImageUncertain.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm that an image was saved. Do not retry with the same image markup. Your edits are still here; you can remove the markup or close the editor and check the collection.'**
  String get noteEditorDraftImageUncertain;

  /// No description provided for @noteEditorDraftImageNoteFailure.
  ///
  /// In en, this message translates to:
  /// **'The note save could not be confirmed. Your edits are still here. Retry saving the note without reinserting images.'**
  String get noteEditorDraftImageNoteFailure;

  /// No description provided for @noteEditorDraftImageCommittedChanged.
  ///
  /// In en, this message translates to:
  /// **'The note was committed, but its image could not be confirmed after the media library changed. Close this editor and inspect the saved note and its image. Saving again here is disabled to avoid adding duplicates.'**
  String get noteEditorDraftImageCommittedChanged;

  /// No description provided for @noteEditorDraftImageConvert.
  ///
  /// In en, this message translates to:
  /// **'Save the note or remove its draft images before changing this note type.'**
  String get noteEditorDraftImageConvert;

  /// No description provided for @noteEditorReplaceImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace image?'**
  String get noteEditorReplaceImageTitle;

  /// No description provided for @noteEditorReplaceImageMasks.
  ///
  /// In en, this message translates to:
  /// **'Existing occlusion masks will remain. Recheck their alignment after replacing the image.'**
  String get noteEditorReplaceImageMasks;

  /// No description provided for @noteEditorContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get noteEditorContinue;

  /// No description provided for @noteEditorCommittedRetryError.
  ///
  /// In en, this message translates to:
  /// **'The note was added, but saving it to storage failed. Retry Save before leaving.'**
  String get noteEditorCommittedRetryError;

  /// No description provided for @noteEditorPendingRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Save still pending'**
  String get noteEditorPendingRecoveryTitle;

  /// No description provided for @noteEditorPendingRecoveryMessage.
  ///
  /// In en, this message translates to:
  /// **'This note may already be in the collection, but its save is still pending. Retry Save to resume recovery; leaving now could leave the note incomplete.'**
  String get noteEditorPendingRecoveryMessage;

  /// No description provided for @noteEditorLeaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Leave anyway'**
  String get noteEditorLeaveAnyway;

  /// No description provided for @noteEditorSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get noteEditorSaving;

  /// No description provided for @noteEditorSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get noteEditorSaved;

  /// No description provided for @noteEditorManageTypes.
  ///
  /// In en, this message translates to:
  /// **'Manage note types'**
  String get noteEditorManageTypes;

  /// No description provided for @noteEditorAddBasicType.
  ///
  /// In en, this message translates to:
  /// **'Add Basic note type'**
  String get noteEditorAddBasicType;

  /// No description provided for @noteEditorAddClozeType.
  ///
  /// In en, this message translates to:
  /// **'Add Cloze note type'**
  String get noteEditorAddClozeType;

  /// No description provided for @noteEditorAddImageOcclusionType.
  ///
  /// In en, this message translates to:
  /// **'Add Image Occlusion note type'**
  String get noteEditorAddImageOcclusionType;

  /// No description provided for @noteEditorRemoveCurrentType.
  ///
  /// In en, this message translates to:
  /// **'Remove current note type'**
  String get noteEditorRemoveCurrentType;

  /// No description provided for @noteEditorRestoreCurrentType.
  ///
  /// In en, this message translates to:
  /// **'Restore current note type'**
  String get noteEditorRestoreCurrentType;

  /// No description provided for @noteEditorTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get noteEditorTags;

  /// No description provided for @noteEditorEditTags.
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get noteEditorEditTags;

  /// No description provided for @noteEditorAddTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get noteEditorAddTag;

  /// No description provided for @noteEditorTagName.
  ///
  /// In en, this message translates to:
  /// **'Tag name'**
  String get noteEditorTagName;

  /// No description provided for @noteEditorDuplicateTag.
  ///
  /// In en, this message translates to:
  /// **'This tag already exists'**
  String get noteEditorDuplicateTag;

  /// No description provided for @noteEditorEmptyTag.
  ///
  /// In en, this message translates to:
  /// **'Enter a tag name'**
  String get noteEditorEmptyTag;

  /// No description provided for @noteEditorFilterTags.
  ///
  /// In en, this message translates to:
  /// **'Filter tags'**
  String get noteEditorFilterTags;

  /// No description provided for @noteEditorDeck.
  ///
  /// In en, this message translates to:
  /// **'Deck'**
  String get noteEditorDeck;

  /// No description provided for @mappingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Changing an existing note type requires a native Anki Core collection.'**
  String get mappingUnavailable;

  /// No description provided for @mappingNone.
  ///
  /// In en, this message translates to:
  /// **'No source'**
  String get mappingNone;

  /// No description provided for @mappingFields.
  ///
  /// In en, this message translates to:
  /// **'Fields'**
  String get mappingFields;

  /// No description provided for @mappingCards.
  ///
  /// In en, this message translates to:
  /// **'Card templates'**
  String get mappingCards;

  /// No description provided for @mappingInvalid.
  ///
  /// In en, this message translates to:
  /// **'Map the first field and use each source at most once.'**
  String get mappingInvalid;

  /// No description provided for @mappingLoss.
  ///
  /// In en, this message translates to:
  /// **'I understand that fields or cards and their history may be lost.'**
  String get mappingLoss;

  /// No description provided for @noteEditorNoteType.
  ///
  /// In en, this message translates to:
  /// **'Note type'**
  String get noteEditorNoteType;

  /// No description provided for @noteEditorChooseDeck.
  ///
  /// In en, this message translates to:
  /// **'Choose deck'**
  String get noteEditorChooseDeck;

  /// No description provided for @noteEditorFilterDecks.
  ///
  /// In en, this message translates to:
  /// **'Filter decks'**
  String get noteEditorFilterDecks;

  /// No description provided for @noteEditorDeckLoadError.
  ///
  /// In en, this message translates to:
  /// **'Decks could not be loaded.'**
  String get noteEditorDeckLoadError;

  /// No description provided for @noteEditorNoDecks.
  ///
  /// In en, this message translates to:
  /// **'No selectable decks are available.'**
  String get noteEditorNoDecks;

  /// No description provided for @noteEditorNoDeckMatches.
  ///
  /// In en, this message translates to:
  /// **'No decks match your search.'**
  String get noteEditorNoDeckMatches;

  /// No description provided for @noteEditorValidationError.
  ///
  /// In en, this message translates to:
  /// **'The note fields are invalid.'**
  String get noteEditorValidationError;

  /// No description provided for @noteEditorFirstFieldEmpty.
  ///
  /// In en, this message translates to:
  /// **'The first field is empty.'**
  String get noteEditorFirstFieldEmpty;

  /// No description provided for @noteEditorImageOcclusionEmpty.
  ///
  /// In en, this message translates to:
  /// **'Unable to add. Either you have not added any occlusions, or the first field is empty.'**
  String get noteEditorImageOcclusionEmpty;

  /// No description provided for @noteEditorMissingCloze.
  ///
  /// In en, this message translates to:
  /// **'You have a cloze note type but have not made any cloze deletions.'**
  String get noteEditorMissingCloze;

  /// No description provided for @noteEditorNoteTypeNotCloze.
  ///
  /// In en, this message translates to:
  /// **'Cloze deletions will only work on a Cloze note type'**
  String get noteEditorNoteTypeNotCloze;

  /// No description provided for @noteEditorFieldNotCloze.
  ///
  /// In en, this message translates to:
  /// **'Cloze deletion can only be used in fields which use the \'cloze:\' filter. This is typically the first field.'**
  String get noteEditorFieldNotCloze;

  /// No description provided for @noteEditorAddedCards.
  ///
  /// In en, this message translates to:
  /// **'Added note. Cards created: {count}'**
  String noteEditorAddedCards(int count);

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @browserUndoNoteEdit.
  ///
  /// In en, this message translates to:
  /// **'Undo note edit'**
  String get browserUndoNoteEdit;

  /// No description provided for @deletingDeck.
  ///
  /// In en, this message translates to:
  /// **'Deleting deck…'**
  String get deletingDeck;

  /// No description provided for @deckDeletionResult.
  ///
  /// In en, this message translates to:
  /// **'Cards deleted from {deckName}: {cardsDeleted}'**
  String deckDeletionResult(int cardsDeleted, String deckName);

  /// No description provided for @deckDeletionSubdeckCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No subdecks} =1{Includes 1 subdeck} other{Includes {count} subdecks}}'**
  String deckDeletionSubdeckCount(int count);

  /// No description provided for @deckDeletionRegularWarning.
  ///
  /// In en, this message translates to:
  /// **'Cards in affected regular decks will also be deleted.'**
  String get deckDeletionRegularWarning;

  /// No description provided for @deckDeletionFilteredWarning.
  ///
  /// In en, this message translates to:
  /// **'Cards in this filtered deck will return to their original decks.'**
  String get deckDeletionFilteredWarning;

  /// No description provided for @deckDeletionUndone.
  ///
  /// In en, this message translates to:
  /// **'Deck deletion undone'**
  String get deckDeletionUndone;

  /// No description provided for @deckDeletionRedone.
  ///
  /// In en, this message translates to:
  /// **'Deck deletion redone'**
  String get deckDeletionRedone;

  /// No description provided for @deckDeletionFlushWarning.
  ///
  /// In en, this message translates to:
  /// **'Storage could not be synced.'**
  String get deckDeletionFlushWarning;

  /// No description provided for @undoDeckDeletion.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoDeckDeletion;

  /// No description provided for @redoDeckDeletion.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redoDeckDeletion;

  /// No description provided for @unburyingDeck.
  ///
  /// In en, this message translates to:
  /// **'Unburying cards…'**
  String get unburyingDeck;

  /// No description provided for @deckUnburiedResult.
  ///
  /// In en, this message translates to:
  /// **'Cards unburied from {deckName}: {cardsUnburied}'**
  String deckUnburiedResult(int cardsUnburied, String deckName);

  /// No description provided for @deckUnburyUndone.
  ///
  /// In en, this message translates to:
  /// **'Deck unbury undone'**
  String get deckUnburyUndone;

  /// No description provided for @deckUnburyRedone.
  ///
  /// In en, this message translates to:
  /// **'Deck unbury redone'**
  String get deckUnburyRedone;

  /// No description provided for @undoDeckUnbury.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoDeckUnbury;

  /// No description provided for @redoDeckUnbury.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redoDeckUnbury;

  /// No description provided for @customStudyCardStateOrTag.
  ///
  /// In en, this message translates to:
  /// **'Study by card state or tag'**
  String get customStudyCardStateOrTag;

  /// No description provided for @customStudyNewCardsOnly.
  ///
  /// In en, this message translates to:
  /// **'New cards only'**
  String get customStudyNewCardsOnly;

  /// No description provided for @customStudyDueCardsOnly.
  ///
  /// In en, this message translates to:
  /// **'Due cards only'**
  String get customStudyDueCardsOnly;

  /// No description provided for @customStudyReviewCardsRandom.
  ///
  /// In en, this message translates to:
  /// **'All review cards in random order'**
  String get customStudyReviewCardsRandom;

  /// No description provided for @customStudyAllCardsRandom.
  ///
  /// In en, this message translates to:
  /// **'All cards in random order'**
  String get customStudyAllCardsRandom;

  /// No description provided for @customStudyCardsToStudy.
  ///
  /// In en, this message translates to:
  /// **'Cards to study'**
  String get customStudyCardsToStudy;

  /// No description provided for @customStudyIncludeTag.
  ///
  /// In en, this message translates to:
  /// **'Include {tag}'**
  String customStudyIncludeTag(Object tag);

  /// No description provided for @customStudyExcludeTag.
  ///
  /// In en, this message translates to:
  /// **'Exclude {tag}'**
  String customStudyExcludeTag(Object tag);

  /// No description provided for @customStudyTooManyTags.
  ///
  /// In en, this message translates to:
  /// **'Select no more than 100 tags.'**
  String get customStudyTooManyTags;

  /// No description provided for @customStudyPositiveCount.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive card count.'**
  String get customStudyPositiveCount;

  /// No description provided for @customStudyInclude.
  ///
  /// In en, this message translates to:
  /// **'Include'**
  String get customStudyInclude;

  /// No description provided for @customStudyExclude.
  ///
  /// In en, this message translates to:
  /// **'Exclude'**
  String get customStudyExclude;

  /// No description provided for @reviewAhead.
  ///
  /// In en, this message translates to:
  /// **'Review ahead'**
  String get reviewAhead;

  /// No description provided for @reviewAheadDays.
  ///
  /// In en, this message translates to:
  /// **'Days to review ahead'**
  String get reviewAheadDays;

  /// No description provided for @reviewAheadMinimumDays.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 1 day.'**
  String get reviewAheadMinimumDays;

  /// No description provided for @forgottenCards.
  ///
  /// In en, this message translates to:
  /// **'Review forgotten cards'**
  String get forgottenCards;

  /// No description provided for @forgottenCardsDays.
  ///
  /// In en, this message translates to:
  /// **'Days to look back'**
  String get forgottenCardsDays;

  /// No description provided for @editCopy.
  ///
  /// In en, this message translates to:
  /// **'Duplicate as new note'**
  String get editCopy;

  /// No description provided for @editCase.
  ///
  /// In en, this message translates to:
  /// **'Change selected text'**
  String get editCase;

  /// No description provided for @editUpper.
  ///
  /// In en, this message translates to:
  /// **'Uppercase'**
  String get editUpper;

  /// No description provided for @editLower.
  ///
  /// In en, this message translates to:
  /// **'Lowercase'**
  String get editLower;

  /// No description provided for @editRevert.
  ///
  /// In en, this message translates to:
  /// **'Undo case change'**
  String get editRevert;

  /// No description provided for @editSelect.
  ///
  /// In en, this message translates to:
  /// **'Select plain text outside markup or media first.'**
  String get editSelect;

  /// No description provided for @batchMove.
  ///
  /// In en, this message translates to:
  /// **'Move to deck'**
  String get batchMove;

  /// No description provided for @batchReorder.
  ///
  /// In en, this message translates to:
  /// **'New card starting position'**
  String get batchReorder;

  /// No description provided for @batchRemoveTag.
  ///
  /// In en, this message translates to:
  /// **'Remove tag and child tags'**
  String get batchRemoveTag;

  /// No description provided for @batchResetWarning.
  ///
  /// In en, this message translates to:
  /// **'Reset counts and progress and log this change?'**
  String get batchResetWarning;

  /// No description provided for @batchExport.
  ///
  /// In en, this message translates to:
  /// **'Export selected notes (JSON, no media)'**
  String get batchExport;

  /// No description provided for @batchDue.
  ///
  /// In en, this message translates to:
  /// **'Set due date'**
  String get batchDue;

  /// No description provided for @batchGrade.
  ///
  /// In en, this message translates to:
  /// **'Grade now'**
  String get batchGrade;

  /// No description provided for @batchReplace.
  ///
  /// In en, this message translates to:
  /// **'Find and replace'**
  String get batchReplace;

  /// No description provided for @batchSearch.
  ///
  /// In en, this message translates to:
  /// **'Find literal text (case sensitive)'**
  String get batchSearch;

  /// No description provided for @batchTarget.
  ///
  /// In en, this message translates to:
  /// **'Replace with'**
  String get batchTarget;

  /// No description provided for @batchDays.
  ///
  /// In en, this message translates to:
  /// **'Days from today (0–36500)'**
  String get batchDays;

  /// No description provided for @batchScope.
  ///
  /// In en, this message translates to:
  /// **'Affected cards'**
  String get batchScope;

  /// No description provided for @batchNotes.
  ///
  /// In en, this message translates to:
  /// **'Matching notes'**
  String get batchNotes;

  /// No description provided for @batchReview.
  ///
  /// In en, this message translates to:
  /// **'Preview changes'**
  String get batchReview;

  /// No description provided for @batchCommit.
  ///
  /// In en, this message translates to:
  /// **'Apply changes'**
  String get batchCommit;

  /// No description provided for @batchCore.
  ///
  /// In en, this message translates to:
  /// **'Scheduling selected cards requires Anki Core. Open the collection on desktop or mobile.'**
  String get batchCore;

  /// No description provided for @batchHistory.
  ///
  /// In en, this message translates to:
  /// **'Grading writes review history and changes scheduling.'**
  String get batchHistory;

  /// No description provided for @batchLiteral.
  ///
  /// In en, this message translates to:
  /// **'All fields, including HTML and media references. Other cards of matching notes may change.'**
  String get batchLiteral;

  /// No description provided for @previewNewCards.
  ///
  /// In en, this message translates to:
  /// **'Preview new cards'**
  String get previewNewCards;

  /// No description provided for @previewNewCardsDays.
  ///
  /// In en, this message translates to:
  /// **'Days since added'**
  String get previewNewCardsDays;

  /// No description provided for @increaseTodaysNewLimit.
  ///
  /// In en, this message translates to:
  /// **'Increase today\'s new card limit'**
  String get increaseTodaysNewLimit;

  /// No description provided for @increaseTodaysReviewLimit.
  ///
  /// In en, this message translates to:
  /// **'Increase today\'s review card limit'**
  String get increaseTodaysReviewLimit;

  /// No description provided for @availableNewCards.
  ///
  /// In en, this message translates to:
  /// **'Available new cards: {countString}'**
  String availableNewCards(String countString);

  /// No description provided for @availableReviewCards.
  ///
  /// In en, this message translates to:
  /// **'Available review cards: {countString}'**
  String availableReviewCards(String countString);

  /// No description provided for @inSubdecks.
  ///
  /// In en, this message translates to:
  /// **'({count} in subdecks)'**
  String inSubdecks(int count);

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// AnkiDroid 2.25.3 resource dialog_ok from 03-dialogs.xml.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get deckPickerOk;

  /// No description provided for @customStudyNoCards.
  ///
  /// In en, this message translates to:
  /// **'No cards matched the criteria you provided.'**
  String get customStudyNoCards;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get day;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get days;

  /// No description provided for @fsrsSimulatorTitle.
  ///
  /// In en, this message translates to:
  /// **'FSRS simulator'**
  String get fsrsSimulatorTitle;

  /// No description provided for @fsrsSimulatorWorkloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare desired retention workload'**
  String get fsrsSimulatorWorkloadTitle;

  /// No description provided for @fsrsSimulatorOpen.
  ///
  /// In en, this message translates to:
  /// **'Simulate retention'**
  String get fsrsSimulatorOpen;

  /// No description provided for @fsrsSimulatorCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare workload'**
  String get fsrsSimulatorCompare;

  /// No description provided for @fsrsSimulatorSingleMode.
  ///
  /// In en, this message translates to:
  /// **'Single retention'**
  String get fsrsSimulatorSingleMode;

  /// No description provided for @fsrsSimulatorWorkloadMode.
  ///
  /// In en, this message translates to:
  /// **'Workload comparison'**
  String get fsrsSimulatorWorkloadMode;

  /// No description provided for @fsrsSimulatorDays.
  ///
  /// In en, this message translates to:
  /// **'Simulation days'**
  String get fsrsSimulatorDays;

  /// No description provided for @fsrsSimulatorExtraCards.
  ///
  /// In en, this message translates to:
  /// **'Additional new cards'**
  String get fsrsSimulatorExtraCards;

  /// No description provided for @fsrsSimulatorDesiredRetention.
  ///
  /// In en, this message translates to:
  /// **'Desired retention (%)'**
  String get fsrsSimulatorDesiredRetention;

  /// No description provided for @fsrsSimulatorAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings'**
  String get fsrsSimulatorAdvanced;

  /// No description provided for @fsrsSimulatorMaxInterval.
  ///
  /// In en, this message translates to:
  /// **'Maximum interval (days)'**
  String get fsrsSimulatorMaxInterval;

  /// No description provided for @fsrsSimulatorIgnoreReviewLimit.
  ///
  /// In en, this message translates to:
  /// **'New cards ignore review limit'**
  String get fsrsSimulatorIgnoreReviewLimit;

  /// No description provided for @fsrsSimulatorSuspendLeeches.
  ///
  /// In en, this message translates to:
  /// **'Suspend leeches'**
  String get fsrsSimulatorSuspendLeeches;

  /// No description provided for @fsrsSimulatorLeechThreshold.
  ///
  /// In en, this message translates to:
  /// **'Leech threshold'**
  String get fsrsSimulatorLeechThreshold;

  /// No description provided for @fsrsSimulatorSmooth.
  ///
  /// In en, this message translates to:
  /// **'Smooth graph'**
  String get fsrsSimulatorSmooth;

  /// No description provided for @fsrsSimulatorEasyDays.
  ///
  /// In en, this message translates to:
  /// **'Easy day percentages'**
  String get fsrsSimulatorEasyDays;

  /// No description provided for @fsrsSimulatorDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get fsrsSimulatorDay;

  /// No description provided for @fsrsSimulatorRun.
  ///
  /// In en, this message translates to:
  /// **'Simulate'**
  String get fsrsSimulatorRun;

  /// No description provided for @fsrsSimulatorClearLast.
  ///
  /// In en, this message translates to:
  /// **'Clear last run'**
  String get fsrsSimulatorClearLast;

  /// No description provided for @fsrsSimulatorRunning.
  ///
  /// In en, this message translates to:
  /// **'Simulation in progress…'**
  String get fsrsSimulatorRunning;

  /// No description provided for @fsrsSimulatorFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not run the FSRS simulation.'**
  String get fsrsSimulatorFailed;

  /// No description provided for @fsrsSimulatorRetentionError.
  ///
  /// In en, this message translates to:
  /// **'Enter a desired retention from 70% to 99%.'**
  String get fsrsSimulatorRetentionError;

  /// No description provided for @fsrsSimulatorReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews and new cards'**
  String get fsrsSimulatorReviews;

  /// No description provided for @fsrsSimulatorTime.
  ///
  /// In en, this message translates to:
  /// **'Time cost'**
  String get fsrsSimulatorTime;

  /// No description provided for @fsrsSimulatorMemorized.
  ///
  /// In en, this message translates to:
  /// **'Accumulated knowledge'**
  String get fsrsSimulatorMemorized;

  /// No description provided for @fsrsSimulatorEfficiency.
  ///
  /// In en, this message translates to:
  /// **'Efficiency'**
  String get fsrsSimulatorEfficiency;

  /// No description provided for @fsrsSimulatorChartDescription.
  ///
  /// In en, this message translates to:
  /// **'Simulation result graph. Values are also listed in the results table.'**
  String get fsrsSimulatorChartDescription;

  /// No description provided for @fsrsSimulatorResults.
  ///
  /// In en, this message translates to:
  /// **'Simulation results'**
  String get fsrsSimulatorResults;

  /// No description provided for @fsrsSimulatorRetentionAxis.
  ///
  /// In en, this message translates to:
  /// **'Retention'**
  String get fsrsSimulatorRetentionAxis;

  /// No description provided for @fsrsSimulatorBaseline.
  ///
  /// In en, this message translates to:
  /// **'Reviewless retention baseline'**
  String get fsrsSimulatorBaseline;

  /// No description provided for @fsrsSimulatorUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unsaved FSRS parameters'**
  String get fsrsSimulatorUnsavedTitle;

  /// No description provided for @fsrsSimulatorUnsavedMessage.
  ///
  /// In en, this message translates to:
  /// **'The simulator uses the saved preset parameters. Save or continue with the saved values.'**
  String get fsrsSimulatorUnsavedMessage;

  /// No description provided for @fsrsSimulatorContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue with saved values'**
  String get fsrsSimulatorContinue;

  /// No description provided for @fsrsSimulatorUseOptions.
  ///
  /// In en, this message translates to:
  /// **'Use these options in Deck Options'**
  String get fsrsSimulatorUseOptions;

  /// No description provided for @fsrsSimulatorWorkloadReviewLimitInfo.
  ///
  /// In en, this message translates to:
  /// **'Workload comparisons simulate with a high review limit.'**
  String get fsrsSimulatorWorkloadReviewLimitInfo;

  /// No description provided for @fsrsSimulatorReviewOrder.
  ///
  /// In en, this message translates to:
  /// **'Review order'**
  String get fsrsSimulatorReviewOrder;

  /// No description provided for @fsrsSimulatorOptimalRetention.
  ///
  /// In en, this message translates to:
  /// **'Compute optimal retention'**
  String get fsrsSimulatorOptimalRetention;

  /// No description provided for @fsrsSimulatorComputeOptimalRetention.
  ///
  /// In en, this message translates to:
  /// **'Compute recommendation'**
  String get fsrsSimulatorComputeOptimalRetention;

  /// No description provided for @fsrsSimulatorRetentionIterations.
  ///
  /// In en, this message translates to:
  /// **'Iterations: {count}'**
  String fsrsSimulatorRetentionIterations(int count);

  /// No description provided for @fsrsSimulatorRecommendedRetention.
  ///
  /// In en, this message translates to:
  /// **'Recommended desired retention: {retention}%'**
  String fsrsSimulatorRecommendedRetention(String retention);

  /// No description provided for @fsrsSimulatorCurrentRetention.
  ///
  /// In en, this message translates to:
  /// **'Current desired retention: {retention}%'**
  String fsrsSimulatorCurrentRetention(String retention);

  /// No description provided for @fsrsSimulatorRetentionBelowRecommendation.
  ///
  /// In en, this message translates to:
  /// **'The selected deck\'s current desired retention is below the recommendation.'**
  String get fsrsSimulatorRetentionBelowRecommendation;

  /// No description provided for @fsrsSimulatorRetentionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not compute optimal retention.'**
  String get fsrsSimulatorRetentionFailed;

  /// No description provided for @fsrsReviewOrderDay.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get fsrsReviewOrderDay;

  /// No description provided for @fsrsReviewOrderDayThenDeck.
  ///
  /// In en, this message translates to:
  /// **'Due date, then deck'**
  String get fsrsReviewOrderDayThenDeck;

  /// No description provided for @fsrsReviewOrderDeckThenDay.
  ///
  /// In en, this message translates to:
  /// **'Deck, then due date'**
  String get fsrsReviewOrderDeckThenDay;

  /// No description provided for @fsrsReviewOrderIntervalsAscending.
  ///
  /// In en, this message translates to:
  /// **'Interval, shortest first'**
  String get fsrsReviewOrderIntervalsAscending;

  /// No description provided for @fsrsReviewOrderIntervalsDescending.
  ///
  /// In en, this message translates to:
  /// **'Interval, longest first'**
  String get fsrsReviewOrderIntervalsDescending;

  /// No description provided for @fsrsReviewOrderEaseAscending.
  ///
  /// In en, this message translates to:
  /// **'Ease, lowest first'**
  String get fsrsReviewOrderEaseAscending;

  /// No description provided for @fsrsReviewOrderEaseDescending.
  ///
  /// In en, this message translates to:
  /// **'Ease, highest first'**
  String get fsrsReviewOrderEaseDescending;

  /// No description provided for @fsrsReviewOrderRetrievabilityAscending.
  ///
  /// In en, this message translates to:
  /// **'Retrievability, lowest first'**
  String get fsrsReviewOrderRetrievabilityAscending;

  /// No description provided for @fsrsReviewOrderRetrievabilityDescending.
  ///
  /// In en, this message translates to:
  /// **'Retrievability, highest first'**
  String get fsrsReviewOrderRetrievabilityDescending;

  /// No description provided for @fsrsReviewOrderRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get fsrsReviewOrderRandom;

  /// No description provided for @deckOptionsDisplayOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Display order'**
  String get deckOptionsDisplayOrderTitle;

  /// No description provided for @deckOptionsNewGatherPriority.
  ///
  /// In en, this message translates to:
  /// **'New card gather order'**
  String get deckOptionsNewGatherPriority;

  /// No description provided for @deckOptionsGatherDeck.
  ///
  /// In en, this message translates to:
  /// **'Deck'**
  String get deckOptionsGatherDeck;

  /// No description provided for @deckOptionsGatherDeckThenRandomNotes.
  ///
  /// In en, this message translates to:
  /// **'Deck, then random notes'**
  String get deckOptionsGatherDeckThenRandomNotes;

  /// No description provided for @deckOptionsGatherLowestPosition.
  ///
  /// In en, this message translates to:
  /// **'Ascending position'**
  String get deckOptionsGatherLowestPosition;

  /// No description provided for @deckOptionsGatherHighestPosition.
  ///
  /// In en, this message translates to:
  /// **'Descending position'**
  String get deckOptionsGatherHighestPosition;

  /// No description provided for @deckOptionsGatherRandomNotes.
  ///
  /// In en, this message translates to:
  /// **'Random notes'**
  String get deckOptionsGatherRandomNotes;

  /// No description provided for @deckOptionsGatherRandomCards.
  ///
  /// In en, this message translates to:
  /// **'Random cards'**
  String get deckOptionsGatherRandomCards;

  /// No description provided for @deckOptionsNewCardSortOrder.
  ///
  /// In en, this message translates to:
  /// **'New card sort order'**
  String get deckOptionsNewCardSortOrder;

  /// No description provided for @deckOptionsSortTemplateThenGather.
  ///
  /// In en, this message translates to:
  /// **'Card type, then order gathered'**
  String get deckOptionsSortTemplateThenGather;

  /// No description provided for @deckOptionsSortGather.
  ///
  /// In en, this message translates to:
  /// **'Order gathered'**
  String get deckOptionsSortGather;

  /// No description provided for @deckOptionsSortTemplateThenRandom.
  ///
  /// In en, this message translates to:
  /// **'Card type, then random'**
  String get deckOptionsSortTemplateThenRandom;

  /// No description provided for @deckOptionsSortRandomNoteThenTemplate.
  ///
  /// In en, this message translates to:
  /// **'Random note, then card type'**
  String get deckOptionsSortRandomNoteThenTemplate;

  /// No description provided for @deckOptionsSortRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get deckOptionsSortRandom;

  /// No description provided for @deckOptionsNewReviewMix.
  ///
  /// In en, this message translates to:
  /// **'New/review order'**
  String get deckOptionsNewReviewMix;

  /// No description provided for @deckOptionsInterdayLearningMix.
  ///
  /// In en, this message translates to:
  /// **'Interday learning/review order'**
  String get deckOptionsInterdayLearningMix;

  /// No description provided for @deckOptionsMixWithReviews.
  ///
  /// In en, this message translates to:
  /// **'Mix with reviews'**
  String get deckOptionsMixWithReviews;

  /// No description provided for @deckOptionsMixAfterReviews.
  ///
  /// In en, this message translates to:
  /// **'Show after reviews'**
  String get deckOptionsMixAfterReviews;

  /// No description provided for @deckOptionsMixBeforeReviews.
  ///
  /// In en, this message translates to:
  /// **'Show before reviews'**
  String get deckOptionsMixBeforeReviews;

  /// No description provided for @deckOptionsReviewOrder.
  ///
  /// In en, this message translates to:
  /// **'Review sort order'**
  String get deckOptionsReviewOrder;

  /// No description provided for @deckOptionsReviewDueDateThenRandom.
  ///
  /// In en, this message translates to:
  /// **'Due date, then random'**
  String get deckOptionsReviewDueDateThenRandom;

  /// No description provided for @deckOptionsReviewDueDateThenDeck.
  ///
  /// In en, this message translates to:
  /// **'Due date, then deck'**
  String get deckOptionsReviewDueDateThenDeck;

  /// No description provided for @deckOptionsReviewDeckThenDueDate.
  ///
  /// In en, this message translates to:
  /// **'Deck, then due date'**
  String get deckOptionsReviewDeckThenDueDate;

  /// No description provided for @deckOptionsReviewIntervalsAscending.
  ///
  /// In en, this message translates to:
  /// **'Ascending intervals'**
  String get deckOptionsReviewIntervalsAscending;

  /// No description provided for @deckOptionsReviewIntervalsDescending.
  ///
  /// In en, this message translates to:
  /// **'Descending intervals'**
  String get deckOptionsReviewIntervalsDescending;

  /// No description provided for @deckOptionsReviewEaseAscending.
  ///
  /// In en, this message translates to:
  /// **'Ascending ease'**
  String get deckOptionsReviewEaseAscending;

  /// No description provided for @deckOptionsReviewEaseDescending.
  ///
  /// In en, this message translates to:
  /// **'Descending ease'**
  String get deckOptionsReviewEaseDescending;

  /// No description provided for @deckOptionsReviewDifficultyEasyFirst.
  ///
  /// In en, this message translates to:
  /// **'Easy cards first'**
  String get deckOptionsReviewDifficultyEasyFirst;

  /// No description provided for @deckOptionsReviewDifficultyDifficultFirst.
  ///
  /// In en, this message translates to:
  /// **'Difficult cards first'**
  String get deckOptionsReviewDifficultyDifficultFirst;

  /// No description provided for @deckOptionsReviewRetrievabilityAscending.
  ///
  /// In en, this message translates to:
  /// **'Ascending retrievability'**
  String get deckOptionsReviewRetrievabilityAscending;

  /// No description provided for @deckOptionsReviewRetrievabilityDescending.
  ///
  /// In en, this message translates to:
  /// **'Descending retrievability'**
  String get deckOptionsReviewRetrievabilityDescending;

  /// No description provided for @deckOptionsReviewRelativeOverdueness.
  ///
  /// In en, this message translates to:
  /// **'Relative overdueness'**
  String get deckOptionsReviewRelativeOverdueness;

  /// No description provided for @deckOptionsReviewRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get deckOptionsReviewRandom;

  /// No description provided for @deckOptionsReviewAdded.
  ///
  /// In en, this message translates to:
  /// **'Order added'**
  String get deckOptionsReviewAdded;

  /// No description provided for @deckOptionsReviewReverseAdded.
  ///
  /// In en, this message translates to:
  /// **'Latest added first'**
  String get deckOptionsReviewReverseAdded;

  /// No description provided for @deckOptionsUnknownDisplayOrder.
  ///
  /// In en, this message translates to:
  /// **'Unknown value ({value})'**
  String deckOptionsUnknownDisplayOrder(int value);

  /// No description provided for @deckOptionsAdvancedTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get deckOptionsAdvancedTitle;

  /// No description provided for @deckOptionsAdvancedRevert.
  ///
  /// In en, this message translates to:
  /// **'Restore default advanced setting'**
  String get deckOptionsAdvancedRevert;

  /// No description provided for @deckOptionsCustomScheduling.
  ///
  /// In en, this message translates to:
  /// **'Custom scheduling'**
  String get deckOptionsCustomScheduling;

  /// No description provided for @deckOptionsCustomSchedulingTooltip.
  ///
  /// In en, this message translates to:
  /// **'Affects the entire collection. Use at your own risk!'**
  String get deckOptionsCustomSchedulingTooltip;

  /// No description provided for @deckOptionsMaximumInterval.
  ///
  /// In en, this message translates to:
  /// **'Maximum interval'**
  String get deckOptionsMaximumInterval;

  /// No description provided for @deckOptionsHistoricalRetention.
  ///
  /// In en, this message translates to:
  /// **'Historical retention'**
  String get deckOptionsHistoricalRetention;

  /// No description provided for @deckOptionsHistoricalRetentionDescription.
  ///
  /// In en, this message translates to:
  /// **'When some of your review history is missing, FSRS needs to fill in the gaps. By default, it will assume that when you did those old reviews, you remembered 90% of the material. If your old retention was appreciably higher or lower than 90%, adjusting this option will allow FSRS to better approximate the missing reviews.\n\nYour review history may be incomplete for two reasons:\n1. Because you\'re using the \'ignore cards reviewed before\' option.\n2. Because you previously deleted review logs to free up space, or imported material from a different SRS program.'**
  String get deckOptionsHistoricalRetentionDescription;

  /// No description provided for @deckOptionsHistoricalRetentionInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a historical retention between 50% and 100%.'**
  String get deckOptionsHistoricalRetentionInvalid;

  /// No description provided for @deckOptionsMaximumIntervalDescription.
  ///
  /// In en, this message translates to:
  /// **'The maximum number of days a review card will wait. When reviews have reached the limit, `Hard`, `Good` and `Easy` will all give the same delay. The shorter you set this, the greater your workload will be.'**
  String get deckOptionsMaximumIntervalDescription;

  /// No description provided for @deckOptionsMaximumIntervalTooShort.
  ///
  /// In en, this message translates to:
  /// **'A maximum interval less than 6 months is not recommended.'**
  String get deckOptionsMaximumIntervalTooShort;

  /// No description provided for @deckOptionsStartingEase.
  ///
  /// In en, this message translates to:
  /// **'Starting ease'**
  String get deckOptionsStartingEase;

  /// No description provided for @deckOptionsStartingEaseDescription.
  ///
  /// In en, this message translates to:
  /// **'The ease multiplier new cards start with. By default, the `Good` button on a newly-learned card will delay the next review by 2.5x the previous delay.'**
  String get deckOptionsStartingEaseDescription;

  /// No description provided for @deckOptionsEasyBonus.
  ///
  /// In en, this message translates to:
  /// **'Easy bonus'**
  String get deckOptionsEasyBonus;

  /// No description provided for @deckOptionsEasyBonusDescription.
  ///
  /// In en, this message translates to:
  /// **'An extra multiplier that is applied to a review card\'s interval when you rate it `Easy`.'**
  String get deckOptionsEasyBonusDescription;

  /// No description provided for @deckOptionsIntervalModifier.
  ///
  /// In en, this message translates to:
  /// **'Interval modifier'**
  String get deckOptionsIntervalModifier;

  /// No description provided for @deckOptionsIntervalModifierDescription.
  ///
  /// In en, this message translates to:
  /// **'This multiplier is applied to all reviews, and minor adjustments can be used to make Anki more conservative or aggressive in its scheduling. Please see the manual before changing this option.'**
  String get deckOptionsIntervalModifierDescription;

  /// No description provided for @deckOptionsHardInterval.
  ///
  /// In en, this message translates to:
  /// **'Hard interval'**
  String get deckOptionsHardInterval;

  /// No description provided for @deckOptionsHardIntervalDescription.
  ///
  /// In en, this message translates to:
  /// **'The multiplier applied to a review interval when answering `Hard`.'**
  String get deckOptionsHardIntervalDescription;

  /// No description provided for @deckOptionsNewInterval.
  ///
  /// In en, this message translates to:
  /// **'New interval'**
  String get deckOptionsNewInterval;

  /// No description provided for @deckOptionsNewIntervalDescription.
  ///
  /// In en, this message translates to:
  /// **'The multiplier applied to a review interval when answering `Again`.'**
  String get deckOptionsNewIntervalDescription;

  /// No description provided for @noteEditorSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get noteEditorSave;

  /// No description provided for @noteEditorCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get noteEditorCancel;

  /// No description provided for @noteEditorAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get noteEditorAdd;

  /// No description provided for @noteEditorDone.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get noteEditorDone;

  /// No description provided for @cardInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Card info'**
  String get cardInfoTitle;

  /// No description provided for @cardInfoLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load card information'**
  String get cardInfoLoadFailed;

  /// No description provided for @cardInfoNotFound.
  ///
  /// In en, this message translates to:
  /// **'Card not found'**
  String get cardInfoNotFound;

  /// No description provided for @cardInfoCardSection.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get cardInfoCardSection;

  /// No description provided for @cardInfoCardId.
  ///
  /// In en, this message translates to:
  /// **'Card ID'**
  String get cardInfoCardId;

  /// No description provided for @cardInfoNoteId.
  ///
  /// In en, this message translates to:
  /// **'Note ID'**
  String get cardInfoNoteId;

  /// No description provided for @cardInfoDeck.
  ///
  /// In en, this message translates to:
  /// **'Deck'**
  String get cardInfoDeck;

  /// No description provided for @cardInfoTemplate.
  ///
  /// In en, this message translates to:
  /// **'Template index'**
  String get cardInfoTemplate;

  /// No description provided for @cardInfoType.
  ///
  /// In en, this message translates to:
  /// **'Card type code'**
  String get cardInfoType;

  /// No description provided for @cardInfoQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue code'**
  String get cardInfoQueue;

  /// No description provided for @cardInfoDue.
  ///
  /// In en, this message translates to:
  /// **'Due value'**
  String get cardInfoDue;

  /// No description provided for @cardInfoInterval.
  ///
  /// In en, this message translates to:
  /// **'Interval value'**
  String get cardInfoInterval;

  /// No description provided for @cardInfoReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get cardInfoReviews;

  /// No description provided for @cardInfoLapses.
  ///
  /// In en, this message translates to:
  /// **'Lapses'**
  String get cardInfoLapses;

  /// No description provided for @cardInfoNoteSection.
  ///
  /// In en, this message translates to:
  /// **'Note fields'**
  String get cardInfoNoteSection;

  /// No description provided for @cardInfoField.
  ///
  /// In en, this message translates to:
  /// **'Field {number}'**
  String cardInfoField(int number);

  /// No description provided for @cardInfoTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get cardInfoTags;

  /// No description provided for @cardInfoReviewHistory.
  ///
  /// In en, this message translates to:
  /// **'Review history'**
  String get cardInfoReviewHistory;

  /// No description provided for @cardInfoStatsSection.
  ///
  /// In en, this message translates to:
  /// **'Core card statistics'**
  String get cardInfoStatsSection;

  /// No description provided for @cardInfoAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get cardInfoAdded;

  /// No description provided for @cardInfoFirstReview.
  ///
  /// In en, this message translates to:
  /// **'First review'**
  String get cardInfoFirstReview;

  /// No description provided for @cardInfoLatestReview.
  ///
  /// In en, this message translates to:
  /// **'Latest review'**
  String get cardInfoLatestReview;

  /// No description provided for @cardInfoDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get cardInfoDueDate;

  /// No description provided for @cardInfoStatsInterval.
  ///
  /// In en, this message translates to:
  /// **'Statistics interval'**
  String get cardInfoStatsInterval;

  /// No description provided for @cardInfoEase.
  ///
  /// In en, this message translates to:
  /// **'Ease'**
  String get cardInfoEase;

  /// No description provided for @cardInfoStatsReviews.
  ///
  /// In en, this message translates to:
  /// **'Statistics reviews'**
  String get cardInfoStatsReviews;

  /// No description provided for @cardInfoStatsLapses.
  ///
  /// In en, this message translates to:
  /// **'Statistics lapses'**
  String get cardInfoStatsLapses;

  /// No description provided for @cardInfoAverageTime.
  ///
  /// In en, this message translates to:
  /// **'Average answer time'**
  String get cardInfoAverageTime;

  /// No description provided for @cardInfoTotalTime.
  ///
  /// In en, this message translates to:
  /// **'Total answer time'**
  String get cardInfoTotalTime;

  /// No description provided for @cardInfoStatsType.
  ///
  /// In en, this message translates to:
  /// **'Card type'**
  String get cardInfoStatsType;

  /// No description provided for @cardInfoNotetype.
  ///
  /// In en, this message translates to:
  /// **'Note type'**
  String get cardInfoNotetype;

  /// No description provided for @cardInfoNoReviewHistory.
  ///
  /// In en, this message translates to:
  /// **'No review history'**
  String get cardInfoNoReviewHistory;

  /// No description provided for @cardInfoRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get cardInfoRating;

  /// No description provided for @reviewReminderIosUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Daily alerts for all decks can run in the background. Deck and review conditions are checked while the app is open.'**
  String get reviewReminderIosUnavailable;

  /// No description provided for @reminderRetryAfterTime.
  ///
  /// In en, this message translates to:
  /// **'A reminder already ran today. Retry after the new reminder time to start tomorrow.'**
  String get reminderRetryAfterTime;

  /// No description provided for @reviewReminderMacosUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Daily alerts for all decks can run in the background. Deck and review conditions are checked while the app is open.'**
  String get reviewReminderMacosUnavailable;

  /// No description provided for @statisticsReport.
  ///
  /// In en, this message translates to:
  /// **'Review report'**
  String get statisticsReport;

  /// No description provided for @statisticsAnswersToday.
  ///
  /// In en, this message translates to:
  /// **'Answers today'**
  String get statisticsAnswersToday;

  /// No description provided for @statisticsCorrectToday.
  ///
  /// In en, this message translates to:
  /// **'Correct today'**
  String get statisticsCorrectToday;

  /// No description provided for @statisticsNewCards.
  ///
  /// In en, this message translates to:
  /// **'New cards'**
  String get statisticsNewCards;

  /// No description provided for @statisticsLearningCards.
  ///
  /// In en, this message translates to:
  /// **'Learning cards'**
  String get statisticsLearningCards;

  /// No description provided for @statisticsYoungCards.
  ///
  /// In en, this message translates to:
  /// **'Young cards'**
  String get statisticsYoungCards;

  /// No description provided for @statisticsMatureCards.
  ///
  /// In en, this message translates to:
  /// **'Mature cards'**
  String get statisticsMatureCards;

  /// No description provided for @statisticsReportUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Detailed statistics reports are not available in this version. Use Anki on desktop or mobile to view them.'**
  String get statisticsReportUnavailable;

  /// No description provided for @statisticsReportFailed.
  ///
  /// In en, this message translates to:
  /// **'Statistics report could not be loaded.'**
  String get statisticsReportFailed;

  /// No description provided for @mediaCheck.
  ///
  /// In en, this message translates to:
  /// **'Media Check'**
  String get mediaCheck;

  /// No description provided for @mediaCheckLoading.
  ///
  /// In en, this message translates to:
  /// **'Checking media…'**
  String get mediaCheckLoading;

  /// No description provided for @mediaCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Media Check could not be loaded.'**
  String get mediaCheckFailed;

  /// No description provided for @mediaCheckUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Media checks are not available in this version. Use Anki on desktop or mobile to check for missing or unused files.'**
  String get mediaCheckUnavailable;

  /// No description provided for @mediaCheckDynamicReferences.
  ///
  /// In en, this message translates to:
  /// **'Unresolved media references'**
  String get mediaCheckDynamicReferences;

  /// No description provided for @mediaCheckNoDynamic.
  ///
  /// In en, this message translates to:
  /// **'No unresolved media references.'**
  String get mediaCheckNoDynamic;

  /// No description provided for @localNoCards.
  ///
  /// In en, this message translates to:
  /// **'No matching cards.'**
  String get localNoCards;

  /// No description provided for @localNoReviews.
  ///
  /// In en, this message translates to:
  /// **'No reviews in this period.'**
  String get localNoReviews;

  /// No description provided for @mediaRestoreConflicts.
  ///
  /// In en, this message translates to:
  /// **'Restore skips files with an existing or pending import of the same name. Those files stay in the trash.'**
  String get mediaRestoreConflicts;

  /// No description provided for @mediaTrashSelected.
  ///
  /// In en, this message translates to:
  /// **'Move the selected files to trash ({count})?'**
  String mediaTrashSelected(int count);

  /// No description provided for @mediaCheckLocalLimitations.
  ///
  /// In en, this message translates to:
  /// **'Check static note, template and CSS references. Select files to move to recoverable trash. Unresolved references disable moves. Restore keeps existing files and skips name conflicts.'**
  String get mediaCheckLocalLimitations;

  /// No description provided for @statisticsLocalLimitations.
  ///
  /// In en, this message translates to:
  /// **'Local card counts and review history use the selected deck and search. The date range applies to reviews.'**
  String get statisticsLocalLimitations;

  /// No description provided for @mediaCheckMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing files'**
  String get mediaCheckMissing;

  /// No description provided for @mediaCheckUnused.
  ///
  /// In en, this message translates to:
  /// **'Unused files'**
  String get mediaCheckUnused;

  /// No description provided for @mediaCheckNoMissing.
  ///
  /// In en, this message translates to:
  /// **'No missing media files.'**
  String get mediaCheckNoMissing;

  /// No description provided for @mediaCheckNoUnused.
  ///
  /// In en, this message translates to:
  /// **'No unused media files.'**
  String get mediaCheckNoUnused;

  /// No description provided for @mediaCheckDeleteUnused.
  ///
  /// In en, this message translates to:
  /// **'Move unused files to trash'**
  String get mediaCheckDeleteUnused;

  /// No description provided for @mediaCheckConfirmTrash.
  ///
  /// In en, this message translates to:
  /// **'Move all unused media files to trash?'**
  String get mediaCheckConfirmTrash;

  /// No description provided for @mediaCheckTrashAvailable.
  ///
  /// In en, this message translates to:
  /// **'Deleted media is in the trash.'**
  String get mediaCheckTrashAvailable;

  /// No description provided for @mediaCheckRestoreTrash.
  ///
  /// In en, this message translates to:
  /// **'Restore media trash'**
  String get mediaCheckRestoreTrash;

  /// No description provided for @mediaCheckEmptyTrash.
  ///
  /// In en, this message translates to:
  /// **'Empty media trash'**
  String get mediaCheckEmptyTrash;

  /// No description provided for @mediaCheckConfirmEmptyTrash.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete all files in media trash?'**
  String get mediaCheckConfirmEmptyTrash;

  /// No description provided for @mediaCheckActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Media action failed.'**
  String get mediaCheckActionFailed;

  /// No description provided for @mediaCheckTagMissing.
  ///
  /// In en, this message translates to:
  /// **'Tag notes with missing media'**
  String get mediaCheckTagMissing;

  /// No description provided for @mediaCheckMissingTag.
  ///
  /// In en, this message translates to:
  /// **'missing-media'**
  String get mediaCheckMissingTag;

  /// No description provided for @mediaCheckTagged.
  ///
  /// In en, this message translates to:
  /// **'Tagged {count} notes with the missing media tag.'**
  String mediaCheckTagged(int count);

  /// No description provided for @mediaCheckRetry.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get mediaCheckRetry;

  /// No description provided for @statisticsReviewHistory.
  ///
  /// In en, this message translates to:
  /// **'Review history'**
  String get statisticsReviewHistory;

  /// No description provided for @statisticsToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get statisticsToday;

  /// No description provided for @statisticsYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get statisticsYesterday;

  /// No description provided for @statisticsDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days} days ago'**
  String statisticsDaysAgo(int days);

  /// No description provided for @statisticsDaysAhead.
  ///
  /// In en, this message translates to:
  /// **'In {days} days'**
  String statisticsDaysAhead(int days);

  /// No description provided for @statisticsReviewCalendarGraph.
  ///
  /// In en, this message translates to:
  /// **'Reviews per day'**
  String get statisticsReviewCalendarGraph;

  /// No description provided for @statisticsAddedGraph.
  ///
  /// In en, this message translates to:
  /// **'Cards added'**
  String get statisticsAddedGraph;

  /// No description provided for @statisticsIntervalsGraph.
  ///
  /// In en, this message translates to:
  /// **'Intervals'**
  String get statisticsIntervalsGraph;

  /// No description provided for @statisticsEaseGraph.
  ///
  /// In en, this message translates to:
  /// **'Answer buttons'**
  String get statisticsEaseGraph;

  /// No description provided for @statisticsDifficultyGraph.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get statisticsDifficultyGraph;

  /// No description provided for @statisticsRetrievabilityGraph.
  ///
  /// In en, this message translates to:
  /// **'Retrievability'**
  String get statisticsRetrievabilityGraph;

  /// No description provided for @statisticsFutureDueGraph.
  ///
  /// In en, this message translates to:
  /// **'Future due'**
  String get statisticsFutureDueGraph;

  /// No description provided for @statisticsHoursGraph.
  ///
  /// In en, this message translates to:
  /// **'Answers by hour'**
  String get statisticsHoursGraph;

  /// No description provided for @statisticsReviewCountsGraph.
  ///
  /// In en, this message translates to:
  /// **'Reviews by day'**
  String get statisticsReviewCountsGraph;

  /// No description provided for @statisticsReviewTimeGraph.
  ///
  /// In en, this message translates to:
  /// **'Review time by day'**
  String get statisticsReviewTimeGraph;

  /// No description provided for @statisticsStabilityGraph.
  ///
  /// In en, this message translates to:
  /// **'Stability'**
  String get statisticsStabilityGraph;

  /// No description provided for @statisticsTrueRetentionGraph.
  ///
  /// In en, this message translates to:
  /// **'True retention'**
  String get statisticsTrueRetentionGraph;

  /// No description provided for @statisticsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Filter with an Anki search'**
  String get statisticsSearchHint;

  /// No description provided for @statisticsDeckFilter.
  ///
  /// In en, this message translates to:
  /// **'Deck'**
  String get statisticsDeckFilter;

  /// No description provided for @statisticsAllDecks.
  ///
  /// In en, this message translates to:
  /// **'All decks'**
  String get statisticsAllDecks;

  /// No description provided for @statisticsRangeFilter.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get statisticsRangeFilter;

  /// No description provided for @statisticsGraphBuried.
  ///
  /// In en, this message translates to:
  /// **'Buried cards'**
  String get statisticsGraphBuried;

  /// No description provided for @statisticsGraphSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended cards'**
  String get statisticsGraphSuspended;

  /// No description provided for @statisticsGraphDailyLoad.
  ///
  /// In en, this message translates to:
  /// **'Daily load'**
  String get statisticsGraphDailyLoad;

  /// No description provided for @statisticsGraphBacklog.
  ///
  /// In en, this message translates to:
  /// **'Backlog'**
  String get statisticsGraphBacklog;

  /// No description provided for @statisticsPeriodToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get statisticsPeriodToday;

  /// No description provided for @statisticsPeriodYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get statisticsPeriodYesterday;

  /// No description provided for @statisticsPeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get statisticsPeriodWeek;

  /// No description provided for @statisticsPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get statisticsPeriodMonth;

  /// No description provided for @statisticsPeriodThreeMonths.
  ///
  /// In en, this message translates to:
  /// **'3 months'**
  String get statisticsPeriodThreeMonths;

  /// No description provided for @statisticsPeriodYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get statisticsPeriodYear;

  /// No description provided for @statisticsPeriodAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get statisticsPeriodAllTime;

  /// No description provided for @statisticsTypeLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get statisticsTypeLearning;

  /// No description provided for @statisticsTypeRelearning.
  ///
  /// In en, this message translates to:
  /// **'Relearning'**
  String get statisticsTypeRelearning;

  /// No description provided for @statisticsTypeYoung.
  ///
  /// In en, this message translates to:
  /// **'Young'**
  String get statisticsTypeYoung;

  /// No description provided for @statisticsTypeMature.
  ///
  /// In en, this message translates to:
  /// **'Mature'**
  String get statisticsTypeMature;

  /// No description provided for @statisticsTypeFiltered.
  ///
  /// In en, this message translates to:
  /// **'Filtered'**
  String get statisticsTypeFiltered;

  /// No description provided for @statisticsHoursTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get statisticsHoursTotal;

  /// No description provided for @statisticsHoursCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get statisticsHoursCorrect;

  /// No description provided for @statisticsRetentionPassed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get statisticsRetentionPassed;

  /// No description provided for @statisticsRetentionFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statisticsRetentionFailed;

  /// No description provided for @statisticsReportDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String statisticsReportDaysLabel(int days);

  /// No description provided for @statisticsCalendarFirstDay.
  ///
  /// In en, this message translates to:
  /// **'Calendar week starts'**
  String get statisticsCalendarFirstDay;

  /// No description provided for @statisticsSeparateInactiveCards.
  ///
  /// In en, this message translates to:
  /// **'Separate inactive cards'**
  String get statisticsSeparateInactiveCards;

  /// No description provided for @statisticsShowFutureBacklog.
  ///
  /// In en, this message translates to:
  /// **'Show future review backlog'**
  String get statisticsShowFutureBacklog;

  /// No description provided for @statisticsSunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get statisticsSunday;

  /// No description provided for @statisticsMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get statisticsMonday;

  /// No description provided for @statisticsTuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get statisticsTuesday;

  /// No description provided for @statisticsWednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get statisticsWednesday;

  /// No description provided for @statisticsThursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get statisticsThursday;

  /// No description provided for @statisticsFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get statisticsFriday;

  /// No description provided for @statisticsSaturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get statisticsSaturday;

  /// No description provided for @statisticsPreferenceSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save graph preferences.'**
  String get statisticsPreferenceSaveFailed;

  /// No description provided for @statisticsSavePdf.
  ///
  /// In en, this message translates to:
  /// **'Print statistics as PDF'**
  String get statisticsSavePdf;

  /// No description provided for @statisticsPrintFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the Android print dialog.'**
  String get statisticsPrintFailed;

  /// No description provided for @statisticsExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export statistics PDF'**
  String get statisticsExportPdf;

  /// No description provided for @statisticsPdfExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the statistics PDF.'**
  String get statisticsPdfExportFailed;

  /// No description provided for @statisticsGraphCardCounts.
  ///
  /// In en, this message translates to:
  /// **'Card counts'**
  String get statisticsGraphCardCounts;

  /// No description provided for @statisticsPrintItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get statisticsPrintItem;

  /// No description provided for @statisticsPrintValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get statisticsPrintValue;

  /// No description provided for @statisticsPrintAnswers.
  ///
  /// In en, this message translates to:
  /// **'Answers'**
  String get statisticsPrintAnswers;

  /// No description provided for @statisticsPrintAnswerTime.
  ///
  /// In en, this message translates to:
  /// **'Answer time (ms)'**
  String get statisticsPrintAnswerTime;

  /// No description provided for @statisticsPrintMatureCorrect.
  ///
  /// In en, this message translates to:
  /// **'Mature correct'**
  String get statisticsPrintMatureCorrect;

  /// No description provided for @statisticsPrintMatureReviewed.
  ///
  /// In en, this message translates to:
  /// **'Mature reviewed'**
  String get statisticsPrintMatureReviewed;

  /// No description provided for @statisticsPrintEarlyReview.
  ///
  /// In en, this message translates to:
  /// **'Early review'**
  String get statisticsPrintEarlyReview;

  /// No description provided for @statisticsPrintSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get statisticsPrintSummary;

  /// No description provided for @statisticsPrintAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get statisticsPrintAverage;

  /// No description provided for @statisticsPrintSumByCard.
  ///
  /// In en, this message translates to:
  /// **'Sum by card'**
  String get statisticsPrintSumByCard;

  /// No description provided for @statisticsPrintSumByNote.
  ///
  /// In en, this message translates to:
  /// **'Sum by note'**
  String get statisticsPrintSumByNote;

  /// No description provided for @statisticsPrintGraphOptions.
  ///
  /// In en, this message translates to:
  /// **'Graph options'**
  String get statisticsPrintGraphOptions;

  /// No description provided for @statisticsPrintFsrs.
  ///
  /// In en, this message translates to:
  /// **'FSRS enabled'**
  String get statisticsPrintFsrs;

  /// No description provided for @statisticsPrintRolloverHour.
  ///
  /// In en, this message translates to:
  /// **'Rollover hour'**
  String get statisticsPrintRolloverHour;

  /// No description provided for @statisticsPrintHour.
  ///
  /// In en, this message translates to:
  /// **'Hour {hour}'**
  String statisticsPrintHour(int hour);

  /// No description provided for @statisticsPrintButton.
  ///
  /// In en, this message translates to:
  /// **'{period} {cardType} button {number}'**
  String statisticsPrintButton(Object period, Object cardType, int number);

  /// No description provided for @statisticsPrintRetention.
  ///
  /// In en, this message translates to:
  /// **'{period} {cardType} {result}'**
  String statisticsPrintRetention(
    Object period,
    Object cardType,
    Object result,
  );

  /// No description provided for @statisticsPrintYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get statisticsPrintYes;

  /// No description provided for @statisticsPrintNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get statisticsPrintNo;

  /// No description provided for @emptyCardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty cards'**
  String get emptyCardsTitle;

  /// No description provided for @emptyCardsFindingReport.
  ///
  /// In en, this message translates to:
  /// **'Looking for empty cards…'**
  String get emptyCardsFindingReport;

  /// No description provided for @emptyCardsNotFound.
  ///
  /// In en, this message translates to:
  /// **'No empty cards were found.'**
  String get emptyCardsNotFound;

  /// No description provided for @emptyCardsPreserveNotes.
  ///
  /// In en, this message translates to:
  /// **'Keep one card for notes with no valid cards'**
  String get emptyCardsPreserveNotes;

  /// No description provided for @emptyCardsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete empty cards'**
  String get emptyCardsDelete;

  /// No description provided for @emptyCardsDeleteConfirmation.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone. Notes with no valid cards may also be deleted unless you choose to keep one card.'**
  String get emptyCardsDeleteConfirmation;

  /// No description provided for @emptyCardsDeleting.
  ///
  /// In en, this message translates to:
  /// **'Deleting empty cards…'**
  String get emptyCardsDeleting;

  /// No description provided for @emptyCardsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load empty cards.'**
  String get emptyCardsLoadFailed;

  /// No description provided for @emptyCardsDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete empty cards.'**
  String get emptyCardsDeleteFailed;

  /// No description provided for @emptyCardsUndoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This deletion can no longer be undone.'**
  String get emptyCardsUndoUnavailable;

  /// No description provided for @emptyCardsUndoApplied.
  ///
  /// In en, this message translates to:
  /// **'The deleted cards were restored.'**
  String get emptyCardsUndoApplied;

  /// No description provided for @emptyCardsUndoPersistenceUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'The cards were restored, but saving the changes could not be confirmed. Do not repeat Undo.'**
  String get emptyCardsUndoPersistenceUnconfirmed;

  /// No description provided for @emptyCardsCollectionChanged.
  ///
  /// In en, this message translates to:
  /// **'The active collection changed.'**
  String get emptyCardsCollectionChanged;

  /// No description provided for @emptyCardsPersistenceUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'The cards were deleted, but saving the changes could not be confirmed. Do not repeat the deletion.'**
  String get emptyCardsPersistenceUnconfirmed;

  /// No description provided for @emptyCardsDeletedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} empty cards deleted.'**
  String emptyCardsDeletedCount(int count);

  /// No description provided for @emptyCardsNoteSummary.
  ///
  /// In en, this message translates to:
  /// **'Note {noteId}: {count} empty cards'**
  String emptyCardsNoteSummary(String noteId, int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'af',
    'am',
    'ar',
    'az',
    'be',
    'bg',
    'bn',
    'ca',
    'ckb',
    'cs',
    'da',
    'de',
    'el',
    'en',
    'eo',
    'es',
    'et',
    'eu',
    'fa',
    'fi',
    'fil',
    'fr',
    'fy',
    'ga',
    'gl',
    'got',
    'gu',
    'he',
    'hi',
    'hr',
    'hu',
    'hy',
    'id',
    'it',
    'ja',
    'ka',
    'kk',
    'km',
    'kn',
    'ko',
    'ku',
    'ky',
    'lt',
    'lv',
    'mk',
    'ml',
    'mn',
    'mr',
    'ms',
    'my',
    'nl',
    'nn',
    'no',
    'or',
    'pa',
    'pl',
    'pt',
    'ro',
    'ru',
    'sat',
    'sc',
    'sk',
    'sl',
    'sq',
    'sr',
    'sv',
    'ta',
    'te',
    'th',
    'ti',
    'tl',
    'tr',
    'tt',
    'ug',
    'uk',
    'ur',
    'uz',
    'vi',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'es':
      {
        switch (locale.countryCode) {
          case 'AR':
            return AppLocalizationsEsAr();
          case 'ES':
            return AppLocalizationsEsEs();
        }
        break;
      }
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
          case 'PT':
            return AppLocalizationsPtPt();
        }
        break;
      }
    case 'zh':
      {
        switch (locale.countryCode) {
          case 'CN':
            return AppLocalizationsZhCn();
          case 'TW':
            return AppLocalizationsZhTw();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'af':
      return AppLocalizationsAf();
    case 'am':
      return AppLocalizationsAm();
    case 'ar':
      return AppLocalizationsAr();
    case 'az':
      return AppLocalizationsAz();
    case 'be':
      return AppLocalizationsBe();
    case 'bg':
      return AppLocalizationsBg();
    case 'bn':
      return AppLocalizationsBn();
    case 'ca':
      return AppLocalizationsCa();
    case 'ckb':
      return AppLocalizationsCkb();
    case 'cs':
      return AppLocalizationsCs();
    case 'da':
      return AppLocalizationsDa();
    case 'de':
      return AppLocalizationsDe();
    case 'el':
      return AppLocalizationsEl();
    case 'en':
      return AppLocalizationsEn();
    case 'eo':
      return AppLocalizationsEo();
    case 'es':
      return AppLocalizationsEs();
    case 'et':
      return AppLocalizationsEt();
    case 'eu':
      return AppLocalizationsEu();
    case 'fa':
      return AppLocalizationsFa();
    case 'fi':
      return AppLocalizationsFi();
    case 'fil':
      return AppLocalizationsFil();
    case 'fr':
      return AppLocalizationsFr();
    case 'fy':
      return AppLocalizationsFy();
    case 'ga':
      return AppLocalizationsGa();
    case 'gl':
      return AppLocalizationsGl();
    case 'got':
      return AppLocalizationsGot();
    case 'gu':
      return AppLocalizationsGu();
    case 'he':
      return AppLocalizationsHe();
    case 'hi':
      return AppLocalizationsHi();
    case 'hr':
      return AppLocalizationsHr();
    case 'hu':
      return AppLocalizationsHu();
    case 'hy':
      return AppLocalizationsHy();
    case 'id':
      return AppLocalizationsId();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'ka':
      return AppLocalizationsKa();
    case 'kk':
      return AppLocalizationsKk();
    case 'km':
      return AppLocalizationsKm();
    case 'kn':
      return AppLocalizationsKn();
    case 'ko':
      return AppLocalizationsKo();
    case 'ku':
      return AppLocalizationsKu();
    case 'ky':
      return AppLocalizationsKy();
    case 'lt':
      return AppLocalizationsLt();
    case 'lv':
      return AppLocalizationsLv();
    case 'mk':
      return AppLocalizationsMk();
    case 'ml':
      return AppLocalizationsMl();
    case 'mn':
      return AppLocalizationsMn();
    case 'mr':
      return AppLocalizationsMr();
    case 'ms':
      return AppLocalizationsMs();
    case 'my':
      return AppLocalizationsMy();
    case 'nl':
      return AppLocalizationsNl();
    case 'nn':
      return AppLocalizationsNn();
    case 'no':
      return AppLocalizationsNo();
    case 'or':
      return AppLocalizationsOr();
    case 'pa':
      return AppLocalizationsPa();
    case 'pl':
      return AppLocalizationsPl();
    case 'pt':
      return AppLocalizationsPt();
    case 'ro':
      return AppLocalizationsRo();
    case 'ru':
      return AppLocalizationsRu();
    case 'sat':
      return AppLocalizationsSat();
    case 'sc':
      return AppLocalizationsSc();
    case 'sk':
      return AppLocalizationsSk();
    case 'sl':
      return AppLocalizationsSl();
    case 'sq':
      return AppLocalizationsSq();
    case 'sr':
      return AppLocalizationsSr();
    case 'sv':
      return AppLocalizationsSv();
    case 'ta':
      return AppLocalizationsTa();
    case 'te':
      return AppLocalizationsTe();
    case 'th':
      return AppLocalizationsTh();
    case 'ti':
      return AppLocalizationsTi();
    case 'tl':
      return AppLocalizationsTl();
    case 'tr':
      return AppLocalizationsTr();
    case 'tt':
      return AppLocalizationsTt();
    case 'ug':
      return AppLocalizationsUg();
    case 'uk':
      return AppLocalizationsUk();
    case 'ur':
      return AppLocalizationsUr();
    case 'uz':
      return AppLocalizationsUz();
    case 'vi':
      return AppLocalizationsVi();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
