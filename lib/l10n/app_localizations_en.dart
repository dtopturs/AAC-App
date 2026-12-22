// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get done => 'Done';

  @override
  String get close => 'Close';

  @override
  String get back => 'Back';

  @override
  String get home => 'Home';

  @override
  String get next => 'Next';

  @override
  String get add => 'Add';

  @override
  String get undo => 'Undo';

  @override
  String get open => 'Open';

  @override
  String get listen => 'Listen';

  @override
  String get play => 'Play';

  @override
  String get needed => 'This is needed';

  @override
  String get changeNotSaved => 'That change could not be saved on this device.';

  @override
  String get keyboard => 'Keyboard';

  @override
  String get search => 'Search';

  @override
  String get phrases => 'Phrases';

  @override
  String get practice => 'Practice';

  @override
  String get alert => 'Alert';

  @override
  String get stop => 'Stop';

  @override
  String get settings => 'Settings';

  @override
  String get holdToOpen => 'Press and hold to open';

  @override
  String get holdToOpenSettings => 'Press and hold to open settings.';

  @override
  String get undoWord => 'Undo word';

  @override
  String get clear => 'Clear';

  @override
  String get speak => 'Speak';

  @override
  String get messageEmpty => 'Your message goes here';

  @override
  String get letters => 'Letters';

  @override
  String get numbers => 'Numbers';

  @override
  String get space => 'space';

  @override
  String get deleteLetter => 'Delete letter';

  @override
  String get doubleLetters => 'Double letters';

  @override
  String get changeKeyboardLanguage =>
      'Change between Korean and English letters';

  @override
  String get opensFolder => 'Opens a folder';

  @override
  String get pressNext => 'Press this next';

  @override
  String get boardsDamaged =>
      'Some saved boards could not be opened, so original boards are showing in their place. The damaged ones were kept.';

  @override
  String get noEnglishVoice =>
      'This device has no English voice, so words may sound wrong. Add one in its text-to-speech settings.';

  @override
  String get noKoreanVoice =>
      'This device has no Korean voice yet. Settings, under Voice, says how to add one.';

  @override
  String get speakFailed =>
      'The message could not be spoken. Try again, or show the screen.';

  @override
  String get alertFailed => 'The alert sound could not be played.';

  @override
  String get practiceNoWords =>
      'The boards don\'t have the words for this one.';

  @override
  String get practiceStopped => 'Practice stopped.';

  @override
  String finding(String word) {
    return 'Finding \"$word\": press the button with the ring';
  }

  @override
  String savedInGroup(String group) {
    return 'Saved in \"$group\".';
  }

  @override
  String get editingHelp =>
      'Editing. Tap a button to change it, or + to add one.\nPress, hold and drag to move it.';

  @override
  String emptySlot(int row, int column) {
    return 'Empty, row $row, column $column';
  }

  @override
  String get changeThisButton => 'Change this button';

  @override
  String get onlyCoreWord => 'This is the only core word, so it has to stay.';

  @override
  String coreWordsFull(int count) {
    return 'There is only room for $count core words. Remove another one first.';
  }

  @override
  String get lastCoreWord =>
      'This would remove the last core word. Make another button a core word first.';

  @override
  String moveTo(String word) {
    return 'Move \"$word\" to';
  }

  @override
  String folderFull(String name) {
    return '$name is full. Make its grid bigger first.';
  }

  @override
  String movedTo(String name) {
    return 'Moved to $name.';
  }

  @override
  String get gridSize => 'Grid size';

  @override
  String gridSizeOf(String name) {
    return '$name grid size';
  }

  @override
  String buttonsHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count buttons will be hidden.',
      one: '1 button will be hidden.',
    );
    return '$_temp0 Make the grid bigger to bring them back.';
  }

  @override
  String get allButtonsFit => 'All buttons fit.';

  @override
  String get rows => 'Rows';

  @override
  String get columns => 'Columns';

  @override
  String get fewerRows => 'Fewer rows';

  @override
  String get moreRows => 'More rows';

  @override
  String get fewerColumns => 'Fewer columns';

  @override
  String get moreColumns => 'More columns';

  @override
  String get newButton => 'New button';

  @override
  String get changeButton => 'Change button';

  @override
  String get typeNoun => 'Thing, person or place';

  @override
  String get typeVerb => 'Action';

  @override
  String get typeAdjective => 'Describing word';

  @override
  String get typePronoun => 'I, you, he, she...';

  @override
  String get typeSocial => 'Social word or phrase';

  @override
  String get typeQuestion => 'Question word';

  @override
  String get typePreposition => 'Where (in, on, here)';

  @override
  String get typeAdverb => 'How or when (now, not)';

  @override
  String get typeOther => 'Small word (a, the, and)';

  @override
  String get leaveTitle => 'Leave without saving?';

  @override
  String get leaveText => 'Your changes to this button will be lost.';

  @override
  String get leave => 'Leave';

  @override
  String deleteWordTitle(String word) {
    return 'Delete \"$word\"?';
  }

  @override
  String get deleteFolderText =>
      'Everything inside this folder is deleted too. You can take this back with Undo.';

  @override
  String get deleteButtonText =>
      'You can take this back with Undo. To keep its place empty for now, hide it instead.';

  @override
  String get photoFailed => 'That photo could not be added.';

  @override
  String get folderName => 'Folder name';

  @override
  String get wordOrPhrase => 'Word or phrase';

  @override
  String get wordInEnglish => 'In English';

  @override
  String get wordInKorean => 'In Korean';

  @override
  String get hideButton => 'Hide this button';

  @override
  String get hideButtonDetail =>
      'Leaves an empty place, so other buttons do not move.';

  @override
  String get word => 'Word';

  @override
  String get folder => 'Folder';

  @override
  String get findPicture => 'Find a picture';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get choosePhoto => 'Choose a photo';

  @override
  String get noPicture => 'No picture';

  @override
  String get sayDifferent => 'Say something different in English (optional)';

  @override
  String get sayDifferentHelp =>
      'For example, \"Break\" could say \"I need a break, please.\"';

  @override
  String get kindOfWord => 'Kind of word';

  @override
  String get showInEveryFolder => 'Show in every folder';

  @override
  String get showInEveryFolderDetail =>
      'Adds it to the row of core words at the top of folders.';

  @override
  String get color => 'Color';

  @override
  String get white => 'White';

  @override
  String get colorByKind => 'By kind of word';

  @override
  String get openFolderInside => 'Open to edit inside';

  @override
  String get moveToFolder => 'Move to another folder';

  @override
  String get pictureDownloadFailed =>
      'That picture could not be downloaded. Check the internet connection, or choose one without a cloud.';

  @override
  String get pictureSearchHint => 'Search in English or Korean';

  @override
  String get pictureListFailed => 'The picture list could not be opened.';

  @override
  String get pictureTypeWord => 'Type a word to see pictures.';

  @override
  String get pictureNoneFound =>
      'No pictures found. Try a simpler or similar word.';

  @override
  String get pictureNeedsInternet => 'Needs internet once';

  @override
  String get microphoneNeeded => 'Allow the microphone to record a voice.';

  @override
  String get recordingNotStarted => 'Recording did not start.';

  @override
  String get recordingNotSaved => 'The recording could not be saved.';

  @override
  String get recordingNotPlayed => 'The recording could not be played.';

  @override
  String get stopRecording => 'Stop recording';

  @override
  String get recordAgain => 'Record again';

  @override
  String get recordVoice => 'Record a voice';

  @override
  String get removeRecording => 'Remove recording';

  @override
  String get newPhrase => 'New phrase';

  @override
  String get changePhrase => 'Change phrase';

  @override
  String get saveThisMessage => 'Save this message';

  @override
  String get editPhrases => 'Edit phrases';

  @override
  String get allPhrases => 'All';

  @override
  String get noPhrases =>
      'No saved phrases yet. Make a message, then choose \"Save this message\".';

  @override
  String get moveEarlier => 'Move earlier';

  @override
  String get moveLater => 'Move later';

  @override
  String changeText(String text) {
    return 'Change $text';
  }

  @override
  String get deletePhraseTitle => 'Delete this phrase?';

  @override
  String get whatItSays => 'What it says';

  @override
  String get group => 'Group';

  @override
  String get groupHelp => 'Choose one below, or type a new name.';

  @override
  String get groupMine => 'My phrases';

  @override
  String get groupHelpPhrases => 'Help';

  @override
  String get groupEveryDay => 'Every day';

  @override
  String get groupMeeting => 'Meeting people';

  @override
  String get searchHint => 'Type a word to find where it is';

  @override
  String get searchClear => 'Clear search';

  @override
  String get searchNone => 'That word is not on any board.';

  @override
  String get languageHeading => 'Language / 언어';

  @override
  String get languageTitle => 'Words, voice and menus';

  @override
  String get languageDetail =>
      'Buttons without a Korean word stay in English. To add one, change the button under Edit boards.';

  @override
  String get boards => 'Boards';

  @override
  String get editBoards => 'Edit boards';

  @override
  String get editBoardsDetail =>
      'Change, add, move or hide buttons and folders.';

  @override
  String get passcodeOn => 'Passcode is on';

  @override
  String get passcodeAdd => 'Add a passcode';

  @override
  String get passcodeDetail => 'Keeps settings from being opened by accident.';

  @override
  String get turnOff => 'Turn off';

  @override
  String get progressTitle => 'Progress and your own questions';

  @override
  String get progressDetail =>
      'See what they said, and add questions from real life.';

  @override
  String get showTurtle => 'Show the turtle';

  @override
  String get calmPractice => 'Calm practice';

  @override
  String get calmPracticeDetail =>
      'Less movement, no extra sounds, and it waits for Next.';

  @override
  String get voice => 'Voice';

  @override
  String get usualVoice => 'Usual voice';

  @override
  String get voiceOnlineNote =>
      'Online voices sound clearer, but can take a second or two to start. Everything they say is sent to the company that makes the voice. Without internet, the device\'s own voice is used.';

  @override
  String get voiceKoreanMissing =>
      'No Korean voice is stored on this device yet, so Korean may not work without internet. To add one, open the device\'s own Settings, search for \"Text-to-speech\", press the gear next to the speech engine, then \"Install voice data\", and choose Korean.';

  @override
  String get speed => 'Speed';

  @override
  String get pitch => 'Pitch';

  @override
  String sliderValue(String label, int percent) {
    return '$label: $percent%';
  }

  @override
  String get voicesNatural => 'Voices sound most natural at 100%.';

  @override
  String get backTo100 => 'Back to 100%';

  @override
  String get tryVoice => 'Try this voice';

  @override
  String get voiceNotPlayed => 'This voice could not be played.';

  @override
  String get voiceKoreanNone => 'This device has no Korean voice yet.';

  @override
  String get voiceAmerican => 'American';

  @override
  String get voiceBritish => 'British';

  @override
  String get voiceAustralian => 'Australian';

  @override
  String get voiceIndian => 'Indian';

  @override
  String get voiceNigerian => 'Nigerian';

  @override
  String get voiceIrish => 'Irish';

  @override
  String get voiceSouthAfrican => 'South African';

  @override
  String get voiceCanadian => 'Canadian';

  @override
  String get voiceEnglish => 'English';

  @override
  String get voiceKorean => 'Korean';

  @override
  String voiceNumber(String country, int number) {
    return '$country $number';
  }

  @override
  String voiceNumberOnline(String country, int number) {
    return '$country $number (online, clearer)';
  }

  @override
  String get talking => 'Talking';

  @override
  String get sayEachWord => 'Say each word when it is picked';

  @override
  String get newAfterSpeaking => 'Start a new message after speaking';

  @override
  String get newAfterSpeakingDetail =>
      'The spoken message stays until the next word is picked.';

  @override
  String get learnWords => 'Learn my words';

  @override
  String get learnWordsDetail =>
      'Improves the suggestions above the keyboard. What it learns never leaves this device.';

  @override
  String get forgetWords => 'Forget what was learned';

  @override
  String get forgotten => 'Forgotten.';

  @override
  String get notDeleted => 'That could not be deleted.';

  @override
  String get screen => 'Screen';

  @override
  String get background => 'Background';

  @override
  String get lookBrown => 'Brown';

  @override
  String get lookLight => 'Light';

  @override
  String get lookBlack => 'Black';

  @override
  String get biggerWords => 'Bigger words on buttons';

  @override
  String get showCoreWords => 'Show core words in every folder';

  @override
  String get barOnRight => 'Put the side bar on the right';

  @override
  String get animateWords => 'Animate picked words';

  @override
  String get more => 'More';

  @override
  String get resetBoards => 'Reset all boards';

  @override
  String get resetBoardsDetail => 'Puts back the original boards.';

  @override
  String get resetTitle => 'Reset all boards?';

  @override
  String get resetText =>
      'Every board goes back to the original version. A copy of your boards is kept under \"Earlier versions\" for a while.';

  @override
  String get reset => 'Reset';

  @override
  String get resetDone => 'The original boards are back.';

  @override
  String get resetFailed =>
      'Nothing was changed, because a copy of your boards could not be kept. The device may be full.';

  @override
  String get aboutApp => 'About this app';

  @override
  String get aboutText =>
      'Pictures\n\nThe pictographic symbols used are the property of the Government of Aragón and have been created by Sergio Palao for ARASAAC (https://arasaac.org), that distributes them under Creative Commons License BY-NC-SA (https://creativecommons.org/licenses/by-nc-sa/4.0/).\n\nThis means the pictures may not be used commercially.\n\nTurtle\n\nThe practice turtle is from Noto Animated Emoji by Google (https://googlefonts.github.io/noto-emoji-animation/), under Creative Commons License BY (https://creativecommons.org/licenses/by/4.0/). The app plays parts of the animation, and mirrors it.';

  @override
  String get softwareLicenses => 'Software licenses';

  @override
  String get passcodeEnter => 'Enter the passcode';

  @override
  String get passcodeWrong => 'Not right';

  @override
  String get passcodeChoose => 'Choose a passcode';

  @override
  String get passcodeForgot => 'Forgot it?';

  @override
  String get passcodeForgotTitle => 'Forgot the passcode?';

  @override
  String get passcodeUnlockWords => 'open settings';

  @override
  String passcodeForgotText(String words) {
    return 'The passcode only prevents accidents. To get in without it, type \"$words\". You can then choose a new one.';
  }

  @override
  String passcodeType(String words) {
    return 'Type: $words';
  }

  @override
  String passcodeEnterDigits(int count) {
    return 'Enter $count digits';
  }

  @override
  String passcodeDigits(int count) {
    return '$count digits';
  }

  @override
  String get backup => 'Backup';

  @override
  String get backupSave => 'Save a backup';

  @override
  String get backupSaveDetail =>
      'Makes one file with your boards, phrases, photos, recordings, settings and practice. Keep it somewhere safe and private.';

  @override
  String get backupOpen => 'Open a backup';

  @override
  String get backupEarlier => 'Earlier versions';

  @override
  String get backupEarlierDetail =>
      'Copies are kept automatically on this device.';

  @override
  String get backupNotMade => 'The backup could not be made.';

  @override
  String get backupNotOurs =>
      'That file is not a backup of this app, or is damaged.';

  @override
  String get backupFiles => 'Backups';

  @override
  String get backupVersionFailed => 'That version could not be opened.';

  @override
  String get backupNoneEarlier => 'There are no earlier versions yet.';

  @override
  String get backupGoBackTo => 'Go back to';

  @override
  String get backupReplaceTitle => 'Replace everything?';

  @override
  String backupReplaceText(int pages, int phrases) {
    String _temp0 = intl.Intl.pluralLogic(
      phrases,
      locale: localeName,
      other: '$phrases saved phrases',
      one: '1 saved phrase',
    );
    return 'The boards and phrases on this device are replaced by this version, with $pages pages of words and $_temp0. The boards and phrases you have now are kept under \"Earlier versions\".';
  }

  @override
  String get backupReplaceSettings => 'Settings and practice are replaced too.';

  @override
  String get replace => 'Replace';

  @override
  String get backupReplaceFailed =>
      'It could not be saved, so nothing was replaced. The device may be full.';

  @override
  String get backupReplaced => 'Done. The boards and phrases were replaced.';

  @override
  String get postcards => 'Postcards';

  @override
  String get postcardsEmpty => 'Your postcards will be here.';

  @override
  String get practicePlay => 'Play';

  @override
  String get practicePlayDetail => 'A bit of everything';

  @override
  String get practiceAgain => 'Again';

  @override
  String get practiceBack => 'Back to talking';

  @override
  String get practiceSaysAgain => 'Says it again';

  @override
  String get practiceHelpMe => 'Help me';

  @override
  String get practiceSkip => 'Skip';

  @override
  String practiceStep(int number, int count) {
    return 'Step $number of $count';
  }

  @override
  String get practiceNeither => 'Neither';

  @override
  String get practiceOtherWords => 'Other words';

  @override
  String get practiceMoreIdeas => 'More ideas';

  @override
  String get questionAdd => 'Add a question';

  @override
  String get questionChange => 'Change question';

  @override
  String get questionsOwn => 'Your own questions';

  @override
  String get questionsOwnDetail =>
      'Add questions about real life, such as \"What do you want to do on Saturday?\" They are mixed in with the others.';

  @override
  String get questionAnyAnswer => 'Any answer';

  @override
  String get listOr => ', or ';

  @override
  String get questionLabel => 'Question or situation';

  @override
  String get questionIdeas => 'Ideas to show, separated by commas (optional)';

  @override
  String get questionIdeasHelp => 'Any other answer is fine too.';

  @override
  String get questionReply => 'What the app says back (optional)';

  @override
  String questionMissingWord(String word) {
    return '\"$word\" uses a word that is not on the boards';
  }

  @override
  String get wordsChosenMost => 'Words they chose most';

  @override
  String get nothingYet => 'Nothing yet.';

  @override
  String wordCount(String word, int count) {
    return '$word ($count)';
  }

  @override
  String get recentPractice => 'Recent practice';

  @override
  String onTheirOwn(int count) {
    return '$count on their own';
  }

  @override
  String withHelp(int count) {
    return '$count with help';
  }

  @override
  String skippedCount(int count) {
    return '$count skipped';
  }

  @override
  String get turtleHello => 'Hi! What should we do?';

  @override
  String get turtleSomeIdeas => 'Here are some ideas.';

  @override
  String get turtleMoreIdeas => 'Here are some more ideas.';

  @override
  String get turtleAnything => 'Say anything you like.';

  @override
  String get turtleLooksLike => 'It looks like this.';

  @override
  String get turtleFollowRing => 'Follow the ring.';

  @override
  String get turtleNowFollowRing => 'Now follow the ring.';

  @override
  String turtleHereIs(String word) {
    return 'And here is $word.';
  }

  @override
  String get turtleThankYou => 'Thank you for telling me.';

  @override
  String get turtleThanksForComing => 'Thanks for coming with me!';

  @override
  String get turtlePostcard => 'Look, a postcard for you!';

  @override
  String get postcardUntitled => 'A good time together';

  @override
  String get practiceMixed => 'A bit of everything';
}
