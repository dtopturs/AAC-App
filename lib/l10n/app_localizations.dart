import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ko.dart';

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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('en'),
    Locale('ko'),
  ];

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @listen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listen;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @needed.
  ///
  /// In en, this message translates to:
  /// **'This is needed'**
  String get needed;

  /// No description provided for @changeNotSaved.
  ///
  /// In en, this message translates to:
  /// **'That change could not be saved on this device.'**
  String get changeNotSaved;

  /// No description provided for @keyboard.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get keyboard;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @phrases.
  ///
  /// In en, this message translates to:
  /// **'Phrases'**
  String get phrases;

  /// No description provided for @practice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practice;

  /// No description provided for @alert.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get alert;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @holdToOpen.
  ///
  /// In en, this message translates to:
  /// **'Press and hold to open'**
  String get holdToOpen;

  /// No description provided for @holdToOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Press and hold to open settings.'**
  String get holdToOpenSettings;

  /// No description provided for @undoWord.
  ///
  /// In en, this message translates to:
  /// **'Undo word'**
  String get undoWord;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @speak.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get speak;

  /// No description provided for @messageEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your message goes here'**
  String get messageEmpty;

  /// No description provided for @letters.
  ///
  /// In en, this message translates to:
  /// **'Letters'**
  String get letters;

  /// No description provided for @numbers.
  ///
  /// In en, this message translates to:
  /// **'Numbers'**
  String get numbers;

  /// No description provided for @space.
  ///
  /// In en, this message translates to:
  /// **'space'**
  String get space;

  /// No description provided for @deleteLetter.
  ///
  /// In en, this message translates to:
  /// **'Delete letter'**
  String get deleteLetter;

  /// No description provided for @doubleLetters.
  ///
  /// In en, this message translates to:
  /// **'Double letters'**
  String get doubleLetters;

  /// No description provided for @changeKeyboardLanguage.
  ///
  /// In en, this message translates to:
  /// **'Change between Korean and English letters'**
  String get changeKeyboardLanguage;

  /// No description provided for @opensFolder.
  ///
  /// In en, this message translates to:
  /// **'Opens a folder'**
  String get opensFolder;

  /// No description provided for @pressNext.
  ///
  /// In en, this message translates to:
  /// **'Press this next'**
  String get pressNext;

  /// No description provided for @boardsDamaged.
  ///
  /// In en, this message translates to:
  /// **'Some saved boards could not be opened, so original boards are showing in their place. The damaged ones were kept.'**
  String get boardsDamaged;

  /// No description provided for @noEnglishVoice.
  ///
  /// In en, this message translates to:
  /// **'This device has no English voice, so words may sound wrong. Add one in its text-to-speech settings.'**
  String get noEnglishVoice;

  /// No description provided for @noKoreanVoice.
  ///
  /// In en, this message translates to:
  /// **'This device has no Korean voice yet. Settings, under Voice, says how to add one.'**
  String get noKoreanVoice;

  /// No description provided for @speakFailed.
  ///
  /// In en, this message translates to:
  /// **'The message could not be spoken. Try again, or show the screen.'**
  String get speakFailed;

  /// No description provided for @alertFailed.
  ///
  /// In en, this message translates to:
  /// **'The alert sound could not be played.'**
  String get alertFailed;

  /// No description provided for @practiceNoWords.
  ///
  /// In en, this message translates to:
  /// **'The boards don\'t have the words for this one.'**
  String get practiceNoWords;

  /// No description provided for @practiceStopped.
  ///
  /// In en, this message translates to:
  /// **'Practice stopped.'**
  String get practiceStopped;

  /// No description provided for @finding.
  ///
  /// In en, this message translates to:
  /// **'Finding \"{word}\": press the button with the ring'**
  String finding(String word);

  /// No description provided for @savedInGroup.
  ///
  /// In en, this message translates to:
  /// **'Saved in \"{group}\".'**
  String savedInGroup(String group);

  /// No description provided for @editingHelp.
  ///
  /// In en, this message translates to:
  /// **'Editing. Tap a button to change it, or + to add one.\nPress, hold and drag to move it.'**
  String get editingHelp;

  /// No description provided for @emptySlot.
  ///
  /// In en, this message translates to:
  /// **'Empty, row {row}, column {column}'**
  String emptySlot(int row, int column);

  /// No description provided for @changeThisButton.
  ///
  /// In en, this message translates to:
  /// **'Change this button'**
  String get changeThisButton;

  /// No description provided for @onlyCoreWord.
  ///
  /// In en, this message translates to:
  /// **'This is the only core word, so it has to stay.'**
  String get onlyCoreWord;

  /// No description provided for @coreWordsFull.
  ///
  /// In en, this message translates to:
  /// **'There is only room for {count} core words. Remove another one first.'**
  String coreWordsFull(int count);

  /// No description provided for @lastCoreWord.
  ///
  /// In en, this message translates to:
  /// **'This would remove the last core word. Make another button a core word first.'**
  String get lastCoreWord;

  /// No description provided for @moveTo.
  ///
  /// In en, this message translates to:
  /// **'Move \"{word}\" to'**
  String moveTo(String word);

  /// No description provided for @folderFull.
  ///
  /// In en, this message translates to:
  /// **'{name} is full. Make its grid bigger first.'**
  String folderFull(String name);

  /// No description provided for @movedTo.
  ///
  /// In en, this message translates to:
  /// **'Moved to {name}.'**
  String movedTo(String name);

  /// No description provided for @gridSize.
  ///
  /// In en, this message translates to:
  /// **'Grid size'**
  String get gridSize;

  /// No description provided for @gridSizeOf.
  ///
  /// In en, this message translates to:
  /// **'{name} grid size'**
  String gridSizeOf(String name);

  /// No description provided for @buttonsHidden.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 button will be hidden.} other{{count} buttons will be hidden.}} Make the grid bigger to bring them back.'**
  String buttonsHidden(int count);

  /// No description provided for @allButtonsFit.
  ///
  /// In en, this message translates to:
  /// **'All buttons fit.'**
  String get allButtonsFit;

  /// No description provided for @rows.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get rows;

  /// No description provided for @columns.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get columns;

  /// No description provided for @fewerRows.
  ///
  /// In en, this message translates to:
  /// **'Fewer rows'**
  String get fewerRows;

  /// No description provided for @moreRows.
  ///
  /// In en, this message translates to:
  /// **'More rows'**
  String get moreRows;

  /// No description provided for @fewerColumns.
  ///
  /// In en, this message translates to:
  /// **'Fewer columns'**
  String get fewerColumns;

  /// No description provided for @moreColumns.
  ///
  /// In en, this message translates to:
  /// **'More columns'**
  String get moreColumns;

  /// No description provided for @newButton.
  ///
  /// In en, this message translates to:
  /// **'New button'**
  String get newButton;

  /// No description provided for @changeButton.
  ///
  /// In en, this message translates to:
  /// **'Change button'**
  String get changeButton;

  /// No description provided for @typeNoun.
  ///
  /// In en, this message translates to:
  /// **'Thing, person or place'**
  String get typeNoun;

  /// No description provided for @typeVerb.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get typeVerb;

  /// No description provided for @typeAdjective.
  ///
  /// In en, this message translates to:
  /// **'Describing word'**
  String get typeAdjective;

  /// No description provided for @typePronoun.
  ///
  /// In en, this message translates to:
  /// **'I, you, he, she...'**
  String get typePronoun;

  /// No description provided for @typeSocial.
  ///
  /// In en, this message translates to:
  /// **'Social word or phrase'**
  String get typeSocial;

  /// No description provided for @typeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question word'**
  String get typeQuestion;

  /// No description provided for @typePreposition.
  ///
  /// In en, this message translates to:
  /// **'Where (in, on, here)'**
  String get typePreposition;

  /// No description provided for @typeAdverb.
  ///
  /// In en, this message translates to:
  /// **'How or when (now, not)'**
  String get typeAdverb;

  /// No description provided for @typeOther.
  ///
  /// In en, this message translates to:
  /// **'Small word (a, the, and)'**
  String get typeOther;

  /// No description provided for @leaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get leaveTitle;

  /// No description provided for @leaveText.
  ///
  /// In en, this message translates to:
  /// **'Your changes to this button will be lost.'**
  String get leaveText;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @deleteWordTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{word}\"?'**
  String deleteWordTitle(String word);

  /// No description provided for @deleteFolderText.
  ///
  /// In en, this message translates to:
  /// **'Everything inside this folder is deleted too. You can take this back with Undo.'**
  String get deleteFolderText;

  /// No description provided for @deleteButtonText.
  ///
  /// In en, this message translates to:
  /// **'You can take this back with Undo. To keep its place empty for now, hide it instead.'**
  String get deleteButtonText;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'That photo could not be added.'**
  String get photoFailed;

  /// No description provided for @folderName.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderName;

  /// No description provided for @wordOrPhrase.
  ///
  /// In en, this message translates to:
  /// **'Word or phrase'**
  String get wordOrPhrase;

  /// No description provided for @wordInEnglish.
  ///
  /// In en, this message translates to:
  /// **'In English'**
  String get wordInEnglish;

  /// No description provided for @wordInKorean.
  ///
  /// In en, this message translates to:
  /// **'In Korean'**
  String get wordInKorean;

  /// No description provided for @hideButton.
  ///
  /// In en, this message translates to:
  /// **'Hide this button'**
  String get hideButton;

  /// No description provided for @hideButtonDetail.
  ///
  /// In en, this message translates to:
  /// **'Leaves an empty place, so other buttons do not move.'**
  String get hideButtonDetail;

  /// No description provided for @word.
  ///
  /// In en, this message translates to:
  /// **'Word'**
  String get word;

  /// No description provided for @folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// No description provided for @findPicture.
  ///
  /// In en, this message translates to:
  /// **'Find a picture'**
  String get findPicture;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @choosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get choosePhoto;

  /// No description provided for @noPicture.
  ///
  /// In en, this message translates to:
  /// **'No picture'**
  String get noPicture;

  /// No description provided for @sayDifferent.
  ///
  /// In en, this message translates to:
  /// **'Say something different in English (optional)'**
  String get sayDifferent;

  /// No description provided for @sayDifferentHelp.
  ///
  /// In en, this message translates to:
  /// **'For example, \"Break\" could say \"I need a break, please.\"'**
  String get sayDifferentHelp;

  /// No description provided for @kindOfWord.
  ///
  /// In en, this message translates to:
  /// **'Kind of word'**
  String get kindOfWord;

  /// No description provided for @showInEveryFolder.
  ///
  /// In en, this message translates to:
  /// **'Show in every folder'**
  String get showInEveryFolder;

  /// No description provided for @showInEveryFolderDetail.
  ///
  /// In en, this message translates to:
  /// **'Adds it to the row of core words at the top of folders.'**
  String get showInEveryFolderDetail;

  /// No description provided for @color.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @white.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get white;

  /// No description provided for @colorByKind.
  ///
  /// In en, this message translates to:
  /// **'By kind of word'**
  String get colorByKind;

  /// No description provided for @openFolderInside.
  ///
  /// In en, this message translates to:
  /// **'Open to edit inside'**
  String get openFolderInside;

  /// No description provided for @moveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to another folder'**
  String get moveToFolder;

  /// No description provided for @pictureDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'That picture could not be downloaded. Check the internet connection, or choose one without a cloud.'**
  String get pictureDownloadFailed;

  /// No description provided for @pictureSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search in English or Korean'**
  String get pictureSearchHint;

  /// No description provided for @pictureListFailed.
  ///
  /// In en, this message translates to:
  /// **'The picture list could not be opened.'**
  String get pictureListFailed;

  /// No description provided for @pictureTypeWord.
  ///
  /// In en, this message translates to:
  /// **'Type a word to see pictures.'**
  String get pictureTypeWord;

  /// No description provided for @pictureNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No pictures found. Try a simpler or similar word.'**
  String get pictureNoneFound;

  /// No description provided for @pictureNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Needs internet once'**
  String get pictureNeedsInternet;

  /// No description provided for @microphoneNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone to record a voice.'**
  String get microphoneNeeded;

  /// No description provided for @recordingNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Recording did not start.'**
  String get recordingNotStarted;

  /// No description provided for @recordingNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The recording could not be saved.'**
  String get recordingNotSaved;

  /// No description provided for @recordingNotPlayed.
  ///
  /// In en, this message translates to:
  /// **'The recording could not be played.'**
  String get recordingNotPlayed;

  /// No description provided for @stopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get stopRecording;

  /// No description provided for @recordAgain.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get recordAgain;

  /// No description provided for @recordVoice.
  ///
  /// In en, this message translates to:
  /// **'Record a voice'**
  String get recordVoice;

  /// No description provided for @removeRecording.
  ///
  /// In en, this message translates to:
  /// **'Remove recording'**
  String get removeRecording;

  /// No description provided for @newPhrase.
  ///
  /// In en, this message translates to:
  /// **'New phrase'**
  String get newPhrase;

  /// No description provided for @changePhrase.
  ///
  /// In en, this message translates to:
  /// **'Change phrase'**
  String get changePhrase;

  /// No description provided for @saveThisMessage.
  ///
  /// In en, this message translates to:
  /// **'Save this message'**
  String get saveThisMessage;

  /// No description provided for @editPhrases.
  ///
  /// In en, this message translates to:
  /// **'Edit phrases'**
  String get editPhrases;

  /// No description provided for @allPhrases.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allPhrases;

  /// No description provided for @noPhrases.
  ///
  /// In en, this message translates to:
  /// **'No saved phrases yet. Make a message, then choose \"Save this message\".'**
  String get noPhrases;

  /// No description provided for @moveEarlier.
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get moveEarlier;

  /// No description provided for @moveLater.
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get moveLater;

  /// No description provided for @changeText.
  ///
  /// In en, this message translates to:
  /// **'Change {text}'**
  String changeText(String text);

  /// No description provided for @deletePhraseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this phrase?'**
  String get deletePhraseTitle;

  /// No description provided for @whatItSays.
  ///
  /// In en, this message translates to:
  /// **'What it says'**
  String get whatItSays;

  /// No description provided for @group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get group;

  /// No description provided for @groupHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose one below, or type a new name.'**
  String get groupHelp;

  /// No description provided for @groupMine.
  ///
  /// In en, this message translates to:
  /// **'My phrases'**
  String get groupMine;

  /// No description provided for @groupHelpPhrases.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get groupHelpPhrases;

  /// No description provided for @groupEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get groupEveryDay;

  /// No description provided for @groupMeeting.
  ///
  /// In en, this message translates to:
  /// **'Meeting people'**
  String get groupMeeting;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Type a word to find where it is'**
  String get searchHint;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClear;

  /// No description provided for @searchNone.
  ///
  /// In en, this message translates to:
  /// **'That word is not on any board.'**
  String get searchNone;

  /// No description provided for @languageHeading.
  ///
  /// In en, this message translates to:
  /// **'Language / 언어'**
  String get languageHeading;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Words, voice and menus'**
  String get languageTitle;

  /// No description provided for @languageDetail.
  ///
  /// In en, this message translates to:
  /// **'Buttons without a Korean word stay in English. To add one, change the button under Edit boards.'**
  String get languageDetail;

  /// No description provided for @boards.
  ///
  /// In en, this message translates to:
  /// **'Boards'**
  String get boards;

  /// No description provided for @editBoards.
  ///
  /// In en, this message translates to:
  /// **'Edit boards'**
  String get editBoards;

  /// No description provided for @editBoardsDetail.
  ///
  /// In en, this message translates to:
  /// **'Change, add, move or hide buttons and folders.'**
  String get editBoardsDetail;

  /// No description provided for @passcodeOn.
  ///
  /// In en, this message translates to:
  /// **'Passcode is on'**
  String get passcodeOn;

  /// No description provided for @passcodeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a passcode'**
  String get passcodeAdd;

  /// No description provided for @passcodeDetail.
  ///
  /// In en, this message translates to:
  /// **'Keeps settings from being opened by accident.'**
  String get passcodeDetail;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress and your own questions'**
  String get progressTitle;

  /// No description provided for @progressDetail.
  ///
  /// In en, this message translates to:
  /// **'See what they said, and add questions from real life.'**
  String get progressDetail;

  /// No description provided for @showTurtle.
  ///
  /// In en, this message translates to:
  /// **'Show the turtle'**
  String get showTurtle;

  /// No description provided for @calmPractice.
  ///
  /// In en, this message translates to:
  /// **'Calm practice'**
  String get calmPractice;

  /// No description provided for @calmPracticeDetail.
  ///
  /// In en, this message translates to:
  /// **'Less movement, no extra sounds, and it waits for Next.'**
  String get calmPracticeDetail;

  /// No description provided for @voice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get voice;

  /// No description provided for @usualVoice.
  ///
  /// In en, this message translates to:
  /// **'Usual voice'**
  String get usualVoice;

  /// No description provided for @voiceOnlineNote.
  ///
  /// In en, this message translates to:
  /// **'Online voices sound clearer, but can take a second or two to start. Everything they say is sent to the company that makes the voice. Without internet, the device\'s own voice is used.'**
  String get voiceOnlineNote;

  /// No description provided for @voiceKoreanMissing.
  ///
  /// In en, this message translates to:
  /// **'No Korean voice is stored on this device yet, so Korean may not work without internet. To add one, open the device\'s own Settings, search for \"Text-to-speech\", press the gear next to the speech engine, then \"Install voice data\", and choose Korean.'**
  String get voiceKoreanMissing;

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @pitch.
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get pitch;

  /// No description provided for @sliderValue.
  ///
  /// In en, this message translates to:
  /// **'{label}: {percent}%'**
  String sliderValue(String label, int percent);

  /// No description provided for @voicesNatural.
  ///
  /// In en, this message translates to:
  /// **'Voices sound most natural at 100%.'**
  String get voicesNatural;

  /// No description provided for @backTo100.
  ///
  /// In en, this message translates to:
  /// **'Back to 100%'**
  String get backTo100;

  /// No description provided for @tryVoice.
  ///
  /// In en, this message translates to:
  /// **'Try this voice'**
  String get tryVoice;

  /// No description provided for @voiceNotPlayed.
  ///
  /// In en, this message translates to:
  /// **'This voice could not be played.'**
  String get voiceNotPlayed;

  /// No description provided for @voiceKoreanNone.
  ///
  /// In en, this message translates to:
  /// **'This device has no Korean voice yet.'**
  String get voiceKoreanNone;

  /// No description provided for @voiceAmerican.
  ///
  /// In en, this message translates to:
  /// **'American'**
  String get voiceAmerican;

  /// No description provided for @voiceBritish.
  ///
  /// In en, this message translates to:
  /// **'British'**
  String get voiceBritish;

  /// No description provided for @voiceAustralian.
  ///
  /// In en, this message translates to:
  /// **'Australian'**
  String get voiceAustralian;

  /// No description provided for @voiceIndian.
  ///
  /// In en, this message translates to:
  /// **'Indian'**
  String get voiceIndian;

  /// No description provided for @voiceNigerian.
  ///
  /// In en, this message translates to:
  /// **'Nigerian'**
  String get voiceNigerian;

  /// No description provided for @voiceIrish.
  ///
  /// In en, this message translates to:
  /// **'Irish'**
  String get voiceIrish;

  /// No description provided for @voiceSouthAfrican.
  ///
  /// In en, this message translates to:
  /// **'South African'**
  String get voiceSouthAfrican;

  /// No description provided for @voiceCanadian.
  ///
  /// In en, this message translates to:
  /// **'Canadian'**
  String get voiceCanadian;

  /// No description provided for @voiceEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get voiceEnglish;

  /// No description provided for @voiceKorean.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get voiceKorean;

  /// No description provided for @voiceNumber.
  ///
  /// In en, this message translates to:
  /// **'{country} {number}'**
  String voiceNumber(String country, int number);

  /// No description provided for @voiceNumberOnline.
  ///
  /// In en, this message translates to:
  /// **'{country} {number} (online, clearer)'**
  String voiceNumberOnline(String country, int number);

  /// No description provided for @talking.
  ///
  /// In en, this message translates to:
  /// **'Talking'**
  String get talking;

  /// No description provided for @sayEachWord.
  ///
  /// In en, this message translates to:
  /// **'Say each word when it is picked'**
  String get sayEachWord;

  /// No description provided for @newAfterSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Start a new message after speaking'**
  String get newAfterSpeaking;

  /// No description provided for @newAfterSpeakingDetail.
  ///
  /// In en, this message translates to:
  /// **'The spoken message stays until the next word is picked.'**
  String get newAfterSpeakingDetail;

  /// No description provided for @learnWords.
  ///
  /// In en, this message translates to:
  /// **'Learn my words'**
  String get learnWords;

  /// No description provided for @learnWordsDetail.
  ///
  /// In en, this message translates to:
  /// **'Improves the suggestions above the keyboard. What it learns never leaves this device.'**
  String get learnWordsDetail;

  /// No description provided for @forgetWords.
  ///
  /// In en, this message translates to:
  /// **'Forget what was learned'**
  String get forgetWords;

  /// No description provided for @forgotten.
  ///
  /// In en, this message translates to:
  /// **'Forgotten.'**
  String get forgotten;

  /// No description provided for @notDeleted.
  ///
  /// In en, this message translates to:
  /// **'That could not be deleted.'**
  String get notDeleted;

  /// No description provided for @screen.
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get screen;

  /// No description provided for @background.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get background;

  /// No description provided for @lookBrown.
  ///
  /// In en, this message translates to:
  /// **'Brown'**
  String get lookBrown;

  /// No description provided for @lookLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lookLight;

  /// No description provided for @lookBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get lookBlack;

  /// No description provided for @biggerWords.
  ///
  /// In en, this message translates to:
  /// **'Bigger words on buttons'**
  String get biggerWords;

  /// No description provided for @showCoreWords.
  ///
  /// In en, this message translates to:
  /// **'Show core words in every folder'**
  String get showCoreWords;

  /// No description provided for @barOnRight.
  ///
  /// In en, this message translates to:
  /// **'Put the side bar on the right'**
  String get barOnRight;

  /// No description provided for @animateWords.
  ///
  /// In en, this message translates to:
  /// **'Animate picked words'**
  String get animateWords;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @resetBoards.
  ///
  /// In en, this message translates to:
  /// **'Reset all boards'**
  String get resetBoards;

  /// No description provided for @resetBoardsDetail.
  ///
  /// In en, this message translates to:
  /// **'Puts back the original boards.'**
  String get resetBoardsDetail;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset all boards?'**
  String get resetTitle;

  /// No description provided for @resetText.
  ///
  /// In en, this message translates to:
  /// **'Every board goes back to the original version. A copy of your boards is kept under \"Earlier versions\" for a while.'**
  String get resetText;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'The original boards are back.'**
  String get resetDone;

  /// No description provided for @resetFailed.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed, because a copy of your boards could not be kept. The device may be full.'**
  String get resetFailed;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About this app'**
  String get aboutApp;

  /// No description provided for @aboutText.
  ///
  /// In en, this message translates to:
  /// **'Pictures\n\nThe pictographic symbols used are the property of the Government of Aragón and have been created by Sergio Palao for ARASAAC (https://arasaac.org), that distributes them under Creative Commons License BY-NC-SA (https://creativecommons.org/licenses/by-nc-sa/4.0/).\n\nThis means the pictures may not be used commercially.\n\nTurtle\n\nThe practice turtle is from Noto Animated Emoji by Google (https://googlefonts.github.io/noto-emoji-animation/), under Creative Commons License BY (https://creativecommons.org/licenses/by/4.0/). The app plays parts of the animation, and mirrors it.'**
  String get aboutText;

  /// No description provided for @softwareLicenses.
  ///
  /// In en, this message translates to:
  /// **'Software licenses'**
  String get softwareLicenses;

  /// No description provided for @passcodeEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter the passcode'**
  String get passcodeEnter;

  /// No description provided for @passcodeWrong.
  ///
  /// In en, this message translates to:
  /// **'Not right'**
  String get passcodeWrong;

  /// No description provided for @passcodeChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a passcode'**
  String get passcodeChoose;

  /// No description provided for @passcodeForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot it?'**
  String get passcodeForgot;

  /// No description provided for @passcodeForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot the passcode?'**
  String get passcodeForgotTitle;

  /// No description provided for @passcodeUnlockWords.
  ///
  /// In en, this message translates to:
  /// **'open settings'**
  String get passcodeUnlockWords;

  /// No description provided for @passcodeForgotText.
  ///
  /// In en, this message translates to:
  /// **'The passcode only prevents accidents. To get in without it, type \"{words}\". You can then choose a new one.'**
  String passcodeForgotText(String words);

  /// No description provided for @passcodeType.
  ///
  /// In en, this message translates to:
  /// **'Type: {words}'**
  String passcodeType(String words);

  /// No description provided for @passcodeEnterDigits.
  ///
  /// In en, this message translates to:
  /// **'Enter {count} digits'**
  String passcodeEnterDigits(int count);

  /// No description provided for @passcodeDigits.
  ///
  /// In en, this message translates to:
  /// **'{count} digits'**
  String passcodeDigits(int count);

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @backupSave.
  ///
  /// In en, this message translates to:
  /// **'Save a backup'**
  String get backupSave;

  /// No description provided for @backupSaveDetail.
  ///
  /// In en, this message translates to:
  /// **'Makes one file with your boards, phrases, photos, recordings, settings and practice. Keep it somewhere safe and private.'**
  String get backupSaveDetail;

  /// No description provided for @backupOpen.
  ///
  /// In en, this message translates to:
  /// **'Open a backup'**
  String get backupOpen;

  /// No description provided for @backupEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier versions'**
  String get backupEarlier;

  /// No description provided for @backupEarlierDetail.
  ///
  /// In en, this message translates to:
  /// **'Copies are kept automatically on this device.'**
  String get backupEarlierDetail;

  /// No description provided for @backupNotMade.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be made.'**
  String get backupNotMade;

  /// No description provided for @backupNotOurs.
  ///
  /// In en, this message translates to:
  /// **'That file is not a backup of this app, or is damaged.'**
  String get backupNotOurs;

  /// No description provided for @backupFiles.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get backupFiles;

  /// No description provided for @backupVersionFailed.
  ///
  /// In en, this message translates to:
  /// **'That version could not be opened.'**
  String get backupVersionFailed;

  /// No description provided for @backupNoneEarlier.
  ///
  /// In en, this message translates to:
  /// **'There are no earlier versions yet.'**
  String get backupNoneEarlier;

  /// No description provided for @backupGoBackTo.
  ///
  /// In en, this message translates to:
  /// **'Go back to'**
  String get backupGoBackTo;

  /// No description provided for @backupReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace everything?'**
  String get backupReplaceTitle;

  /// No description provided for @backupReplaceText.
  ///
  /// In en, this message translates to:
  /// **'The boards and phrases on this device are replaced by this version, with {pages} pages of words and {phrases, plural, =1{1 saved phrase} other{{phrases} saved phrases}}. The boards and phrases you have now are kept under \"Earlier versions\".'**
  String backupReplaceText(int pages, int phrases);

  /// No description provided for @backupReplaceSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings and practice are replaced too.'**
  String get backupReplaceSettings;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @backupReplaceFailed.
  ///
  /// In en, this message translates to:
  /// **'It could not be saved, so nothing was replaced. The device may be full.'**
  String get backupReplaceFailed;

  /// No description provided for @backupReplaced.
  ///
  /// In en, this message translates to:
  /// **'Done. The boards and phrases were replaced.'**
  String get backupReplaced;

  /// No description provided for @postcards.
  ///
  /// In en, this message translates to:
  /// **'Postcards'**
  String get postcards;

  /// No description provided for @postcardsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your postcards will be here.'**
  String get postcardsEmpty;

  /// No description provided for @practicePlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get practicePlay;

  /// No description provided for @practicePlayDetail.
  ///
  /// In en, this message translates to:
  /// **'A bit of everything'**
  String get practicePlayDetail;

  /// No description provided for @practiceAgain.
  ///
  /// In en, this message translates to:
  /// **'Again'**
  String get practiceAgain;

  /// No description provided for @practiceBack.
  ///
  /// In en, this message translates to:
  /// **'Back to talking'**
  String get practiceBack;

  /// No description provided for @practiceSaysAgain.
  ///
  /// In en, this message translates to:
  /// **'Says it again'**
  String get practiceSaysAgain;

  /// No description provided for @practiceHelpMe.
  ///
  /// In en, this message translates to:
  /// **'Help me'**
  String get practiceHelpMe;

  /// No description provided for @practiceSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get practiceSkip;

  /// No description provided for @practiceStep.
  ///
  /// In en, this message translates to:
  /// **'Step {number} of {count}'**
  String practiceStep(int number, int count);

  /// No description provided for @practiceNeither.
  ///
  /// In en, this message translates to:
  /// **'Neither'**
  String get practiceNeither;

  /// No description provided for @practiceOtherWords.
  ///
  /// In en, this message translates to:
  /// **'Other words'**
  String get practiceOtherWords;

  /// No description provided for @practiceMoreIdeas.
  ///
  /// In en, this message translates to:
  /// **'More ideas'**
  String get practiceMoreIdeas;

  /// No description provided for @questionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a question'**
  String get questionAdd;

  /// No description provided for @questionChange.
  ///
  /// In en, this message translates to:
  /// **'Change question'**
  String get questionChange;

  /// No description provided for @questionsOwn.
  ///
  /// In en, this message translates to:
  /// **'Your own questions'**
  String get questionsOwn;

  /// No description provided for @questionsOwnDetail.
  ///
  /// In en, this message translates to:
  /// **'Add questions about real life, such as \"What do you want to do on Saturday?\" They are mixed in with the others.'**
  String get questionsOwnDetail;

  /// No description provided for @questionAnyAnswer.
  ///
  /// In en, this message translates to:
  /// **'Any answer'**
  String get questionAnyAnswer;

  /// No description provided for @listOr.
  ///
  /// In en, this message translates to:
  /// **', or '**
  String get listOr;

  /// No description provided for @questionLabel.
  ///
  /// In en, this message translates to:
  /// **'Question or situation'**
  String get questionLabel;

  /// No description provided for @questionIdeas.
  ///
  /// In en, this message translates to:
  /// **'Ideas to show, separated by commas (optional)'**
  String get questionIdeas;

  /// No description provided for @questionIdeasHelp.
  ///
  /// In en, this message translates to:
  /// **'Any other answer is fine too.'**
  String get questionIdeasHelp;

  /// No description provided for @questionReply.
  ///
  /// In en, this message translates to:
  /// **'What the app says back (optional)'**
  String get questionReply;

  /// No description provided for @questionMissingWord.
  ///
  /// In en, this message translates to:
  /// **'\"{word}\" uses a word that is not on the boards'**
  String questionMissingWord(String word);

  /// No description provided for @wordsChosenMost.
  ///
  /// In en, this message translates to:
  /// **'Words they chose most'**
  String get wordsChosenMost;

  /// No description provided for @nothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet.'**
  String get nothingYet;

  /// No description provided for @wordCount.
  ///
  /// In en, this message translates to:
  /// **'{word} ({count})'**
  String wordCount(String word, int count);

  /// No description provided for @recentPractice.
  ///
  /// In en, this message translates to:
  /// **'Recent practice'**
  String get recentPractice;

  /// No description provided for @onTheirOwn.
  ///
  /// In en, this message translates to:
  /// **'{count} on their own'**
  String onTheirOwn(int count);

  /// No description provided for @withHelp.
  ///
  /// In en, this message translates to:
  /// **'{count} with help'**
  String withHelp(int count);

  /// No description provided for @skippedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} skipped'**
  String skippedCount(int count);

  /// No description provided for @turtleHello.
  ///
  /// In en, this message translates to:
  /// **'Hi! What should we do?'**
  String get turtleHello;

  /// No description provided for @turtleSomeIdeas.
  ///
  /// In en, this message translates to:
  /// **'Here are some ideas.'**
  String get turtleSomeIdeas;

  /// No description provided for @turtleMoreIdeas.
  ///
  /// In en, this message translates to:
  /// **'Here are some more ideas.'**
  String get turtleMoreIdeas;

  /// No description provided for @turtleAnything.
  ///
  /// In en, this message translates to:
  /// **'Say anything you like.'**
  String get turtleAnything;

  /// No description provided for @turtleLooksLike.
  ///
  /// In en, this message translates to:
  /// **'It looks like this.'**
  String get turtleLooksLike;

  /// No description provided for @turtleFollowRing.
  ///
  /// In en, this message translates to:
  /// **'Follow the ring.'**
  String get turtleFollowRing;

  /// No description provided for @turtleNowFollowRing.
  ///
  /// In en, this message translates to:
  /// **'Now follow the ring.'**
  String get turtleNowFollowRing;

  /// No description provided for @turtleHereIs.
  ///
  /// In en, this message translates to:
  /// **'And here is {word}.'**
  String turtleHereIs(String word);

  /// No description provided for @turtleThankYou.
  ///
  /// In en, this message translates to:
  /// **'Thank you for telling me.'**
  String get turtleThankYou;

  /// No description provided for @turtleThanksForComing.
  ///
  /// In en, this message translates to:
  /// **'Thanks for coming with me!'**
  String get turtleThanksForComing;

  /// No description provided for @turtlePostcard.
  ///
  /// In en, this message translates to:
  /// **'Look, a postcard for you!'**
  String get turtlePostcard;

  /// No description provided for @postcardUntitled.
  ///
  /// In en, this message translates to:
  /// **'A good time together'**
  String get postcardUntitled;

  /// No description provided for @practiceMixed.
  ///
  /// In en, this message translates to:
  /// **'A bit of everything'**
  String get practiceMixed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ko':
      return AppLocalizationsKo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
