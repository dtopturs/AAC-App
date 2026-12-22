// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get cancel => '취소';

  @override
  String get save => '저장';

  @override
  String get delete => '삭제';

  @override
  String get done => '완료';

  @override
  String get close => '닫기';

  @override
  String get back => '뒤로';

  @override
  String get home => '홈';

  @override
  String get next => '다음';

  @override
  String get add => '추가';

  @override
  String get undo => '되돌리기';

  @override
  String get open => '열기';

  @override
  String get listen => '들어 보기';

  @override
  String get play => '재생';

  @override
  String get needed => '꼭 입력해 주세요';

  @override
  String get changeNotSaved => '변경한 내용을 이 기기에 저장하지 못했습니다.';

  @override
  String get keyboard => '키보드';

  @override
  String get search => '찾기';

  @override
  String get phrases => '문장';

  @override
  String get practice => '연습';

  @override
  String get alert => '호출';

  @override
  String get stop => '멈춤';

  @override
  String get settings => '설정';

  @override
  String get holdToOpen => '길게 누르면 열립니다';

  @override
  String get holdToOpenSettings => '설정을 열려면 길게 누르세요.';

  @override
  String get undoWord => '단어 지우기';

  @override
  String get clear => '모두 지우기';

  @override
  String get speak => '말하기';

  @override
  String get messageEmpty => '여기에 메시지가 표시됩니다';

  @override
  String get letters => '글자';

  @override
  String get numbers => '숫자';

  @override
  String get space => '띄어쓰기';

  @override
  String get deleteLetter => '한 글자 지우기';

  @override
  String get doubleLetters => '쌍자음';

  @override
  String get changeKeyboardLanguage => '한글과 영어 바꾸기';

  @override
  String get opensFolder => '폴더가 열립니다';

  @override
  String get pressNext => '다음에 누를 버튼';

  @override
  String get boardsDamaged =>
      '저장된 판 일부를 열 수 없어 원래 판을 대신 표시합니다. 손상된 판은 따로 보관했습니다.';

  @override
  String get noEnglishVoice =>
      '이 기기에 영어 음성이 없어 발음이 이상할 수 있습니다. 기기의 텍스트 음성 변환 설정에서 추가해 주세요.';

  @override
  String get noKoreanVoice =>
      '이 기기에 아직 한국어 음성이 없습니다. 추가하는 방법은 이 앱의 설정에 있는 “음성”에서 볼 수 있습니다.';

  @override
  String get speakFailed => '메시지를 말하지 못했습니다. 다시 시도하거나 화면을 보여 주세요.';

  @override
  String get alertFailed => '호출 소리를 내지 못했습니다.';

  @override
  String get practiceNoWords => '이 활동에 필요한 단어가 판에 없습니다.';

  @override
  String get practiceStopped => '연습을 멈췄습니다.';

  @override
  String finding(String word) {
    return '“$word” 찾기: 테두리가 있는 버튼을 누르세요';
  }

  @override
  String savedInGroup(String group) {
    return '“$group”에 저장했습니다.';
  }

  @override
  String get editingHelp =>
      '편집 중입니다. 버튼을 누르면 바꿀 수 있고, +를 누르면 추가할 수 있습니다.\n옮기려면 길게 누른 채 끌어 주세요.';

  @override
  String emptySlot(int row, int column) {
    return '빈칸, $row행 $column열';
  }

  @override
  String get changeThisButton => '이 버튼 바꾸기';

  @override
  String get onlyCoreWord => '하나뿐인 핵심 단어라서 그대로 두어야 합니다.';

  @override
  String coreWordsFull(int count) {
    return '핵심 단어는 $count개까지만 넣을 수 있습니다. 먼저 다른 단어를 빼 주세요.';
  }

  @override
  String get lastCoreWord =>
      '이렇게 하면 핵심 단어가 하나도 남지 않습니다. 먼저 다른 버튼을 핵심 단어로 정해 주세요.';

  @override
  String moveTo(String word) {
    return '“$word” 옮길 곳';
  }

  @override
  String folderFull(String name) {
    return '“$name”에 빈칸이 없습니다. 먼저 칸 수를 늘려 주세요.';
  }

  @override
  String movedTo(String name) {
    return '“$name”(으)로 옮겼습니다.';
  }

  @override
  String get gridSize => '칸 수';

  @override
  String gridSizeOf(String name) {
    return '“$name” 칸 수';
  }

  @override
  String buttonsHidden(int count) {
    return '버튼 $count개가 보이지 않게 됩니다. 칸 수를 늘리면 다시 나타납니다.';
  }

  @override
  String get allButtonsFit => '모든 버튼이 들어갑니다.';

  @override
  String get rows => '행';

  @override
  String get columns => '열';

  @override
  String get fewerRows => '행 줄이기';

  @override
  String get moreRows => '행 늘리기';

  @override
  String get fewerColumns => '열 줄이기';

  @override
  String get moreColumns => '열 늘리기';

  @override
  String get newButton => '새 버튼';

  @override
  String get changeButton => '버튼 바꾸기';

  @override
  String get typeNoun => '물건, 사람, 장소';

  @override
  String get typeVerb => '행동';

  @override
  String get typeAdjective => '상태나 모양을 나타내는 말';

  @override
  String get typePronoun => '저, 당신, 그 사람...';

  @override
  String get typeSocial => '인사나 대화 표현';

  @override
  String get typeQuestion => '질문하는 말';

  @override
  String get typePreposition => '위치 (안, 위, 여기)';

  @override
  String get typeAdverb => '언제, 어떻게 (지금, 아주)';

  @override
  String get typeOther => '이어 주는 말 (그리고, 하지만)';

  @override
  String get leaveTitle => '저장하지 않고 나갈까요?';

  @override
  String get leaveText => '이 버튼에서 바꾼 내용이 사라집니다.';

  @override
  String get leave => '나가기';

  @override
  String deleteWordTitle(String word) {
    return '“$word” 버튼을 삭제할까요?';
  }

  @override
  String get deleteFolderText => '폴더 안에 있는 것도 모두 삭제됩니다. 되돌리기로 취소할 수 있습니다.';

  @override
  String get deleteButtonText => '되돌리기로 취소할 수 있습니다. 자리만 비워 두려면 삭제하지 말고 숨기세요.';

  @override
  String get photoFailed => '사진을 추가하지 못했습니다.';

  @override
  String get folderName => '폴더 이름';

  @override
  String get wordOrPhrase => '단어나 문장';

  @override
  String get wordInEnglish => '영어로';

  @override
  String get wordInKorean => '한국어로';

  @override
  String get hideButton => '이 버튼 숨기기';

  @override
  String get hideButtonDetail => '자리를 비워 두어 다른 버튼이 움직이지 않습니다.';

  @override
  String get word => '단어';

  @override
  String get folder => '폴더';

  @override
  String get findPicture => '그림 찾기';

  @override
  String get takePhoto => '사진 찍기';

  @override
  String get choosePhoto => '사진 고르기';

  @override
  String get noPicture => '그림 없음';

  @override
  String get sayDifferent => '영어로 다르게 말하기 (선택)';

  @override
  String get sayDifferentHelp =>
      '예: \"Break\" 버튼이 \"I need a break, please.\"라고 말하게 할 수 있습니다.';

  @override
  String get kindOfWord => '단어 종류';

  @override
  String get showInEveryFolder => '모든 폴더에 표시';

  @override
  String get showInEveryFolderDetail => '폴더 맨 위의 핵심 단어 줄에 추가합니다.';

  @override
  String get color => '색';

  @override
  String get white => '흰색';

  @override
  String get colorByKind => '단어 종류에 따라';

  @override
  String get openFolderInside => '열어서 안쪽 편집하기';

  @override
  String get moveToFolder => '다른 폴더로 옮기기';

  @override
  String get pictureDownloadFailed =>
      '그림을 내려받지 못했습니다. 인터넷 연결을 확인하거나 구름 표시가 없는 그림을 골라 주세요.';

  @override
  String get pictureSearchHint => '영어나 한국어로 찾기';

  @override
  String get pictureListFailed => '그림 목록을 열지 못했습니다.';

  @override
  String get pictureTypeWord => '단어를 입력하면 그림이 나옵니다.';

  @override
  String get pictureNoneFound => '그림이 없습니다. 더 쉬운 말이나 비슷한 말로 찾아보세요.';

  @override
  String get pictureNeedsInternet => '처음 한 번 인터넷이 필요합니다';

  @override
  String get microphoneNeeded => '목소리를 녹음하려면 마이크 사용을 허용해 주세요.';

  @override
  String get recordingNotStarted => '녹음을 시작하지 못했습니다.';

  @override
  String get recordingNotSaved => '녹음을 저장하지 못했습니다.';

  @override
  String get recordingNotPlayed => '녹음을 재생하지 못했습니다.';

  @override
  String get stopRecording => '녹음 멈추기';

  @override
  String get recordAgain => '다시 녹음하기';

  @override
  String get recordVoice => '목소리 녹음하기';

  @override
  String get removeRecording => '녹음 지우기';

  @override
  String get newPhrase => '새 문장';

  @override
  String get changePhrase => '문장 바꾸기';

  @override
  String get saveThisMessage => '이 메시지 저장';

  @override
  String get editPhrases => '문장 편집';

  @override
  String get allPhrases => '전체';

  @override
  String get noPhrases => '아직 저장된 문장이 없습니다. 메시지를 만든 다음 “이 메시지 저장”을 누르세요.';

  @override
  String get moveEarlier => '앞으로 옮기기';

  @override
  String get moveLater => '뒤로 옮기기';

  @override
  String changeText(String text) {
    return '“$text” 바꾸기';
  }

  @override
  String get deletePhraseTitle => '이 문장을 삭제할까요?';

  @override
  String get whatItSays => '말할 내용';

  @override
  String get group => '그룹';

  @override
  String get groupHelp => '아래에서 고르거나 새 이름을 입력하세요.';

  @override
  String get groupMine => '내 문장';

  @override
  String get groupHelpPhrases => '도움';

  @override
  String get groupEveryDay => '일상';

  @override
  String get groupMeeting => '사람 만날 때';

  @override
  String get searchHint => '찾을 단어를 입력하세요';

  @override
  String get searchClear => '검색어 지우기';

  @override
  String get searchNone => '그 단어는 어느 판에도 없습니다.';

  @override
  String get languageHeading => '언어 / Language';

  @override
  String get languageTitle => '단어, 음성, 메뉴에 쓰는 언어';

  @override
  String get languageDetail =>
      '한국어 단어가 없는 버튼은 영어로 표시됩니다. 추가하려면 “의사소통판 편집”에서 버튼을 바꾸세요.';

  @override
  String get boards => '의사소통판';

  @override
  String get editBoards => '의사소통판 편집';

  @override
  String get editBoardsDetail => '버튼과 폴더를 바꾸고, 추가하고, 옮기고, 숨깁니다.';

  @override
  String get passcodeOn => '비밀번호 사용 중';

  @override
  String get passcodeAdd => '비밀번호 추가';

  @override
  String get passcodeDetail => '실수로 설정이 열리지 않게 합니다.';

  @override
  String get turnOff => '끄기';

  @override
  String get progressTitle => '연습 기록과 직접 만든 질문';

  @override
  String get progressDetail => '어떤 말을 했는지 보고, 실제 생활에 맞는 질문을 추가합니다.';

  @override
  String get showTurtle => '거북이 보이기';

  @override
  String get calmPractice => '차분한 연습';

  @override
  String get calmPracticeDetail => '움직임이 적고, 효과음이 없으며, 다음을 누를 때까지 기다립니다.';

  @override
  String get voice => '음성';

  @override
  String get usualVoice => '기본 음성';

  @override
  String get voiceOnlineNote =>
      '온라인 음성은 더 또렷하지만 시작하는 데 1~2초가 걸릴 수 있습니다. 말하는 내용은 모두 음성을 만든 회사로 전송됩니다. 인터넷이 없으면 기기에 있는 음성을 사용합니다.';

  @override
  String get voiceKoreanMissing =>
      '이 기기에 아직 한국어 음성이 저장되어 있지 않아 인터넷이 없으면 한국어로 말하지 못할 수 있습니다. 추가하려면 기기의 설정에서 “텍스트 음성 변환”을 찾아 음성 엔진 옆의 톱니바퀴를 누르고, “음성 데이터 설치”에서 한국어를 고르세요.';

  @override
  String get speed => '속도';

  @override
  String get pitch => '음높이';

  @override
  String sliderValue(String label, int percent) {
    return '$label: $percent%';
  }

  @override
  String get voicesNatural => '100%일 때 가장 자연스럽게 들립니다.';

  @override
  String get backTo100 => '100%로 되돌리기';

  @override
  String get tryVoice => '이 음성 들어 보기';

  @override
  String get voiceNotPlayed => '이 음성을 재생하지 못했습니다.';

  @override
  String get voiceKoreanNone => '이 기기에 아직 한국어 음성이 없습니다.';

  @override
  String get voiceAmerican => '미국';

  @override
  String get voiceBritish => '영국';

  @override
  String get voiceAustralian => '호주';

  @override
  String get voiceIndian => '인도';

  @override
  String get voiceNigerian => '나이지리아';

  @override
  String get voiceIrish => '아일랜드';

  @override
  String get voiceSouthAfrican => '남아프리카';

  @override
  String get voiceCanadian => '캐나다';

  @override
  String get voiceEnglish => '영어';

  @override
  String get voiceKorean => '한국어';

  @override
  String voiceNumber(String country, int number) {
    return '$country $number';
  }

  @override
  String voiceNumberOnline(String country, int number) {
    return '$country $number (온라인, 더 또렷함)';
  }

  @override
  String get talking => '말하기';

  @override
  String get sayEachWord => '단어를 고를 때마다 말하기';

  @override
  String get newAfterSpeaking => '말한 뒤에 새 메시지 시작하기';

  @override
  String get newAfterSpeakingDetail => '말한 메시지는 다음 단어를 고를 때까지 남아 있습니다.';

  @override
  String get learnWords => '자주 쓰는 말 기억하기';

  @override
  String get learnWordsDetail =>
      '키보드 위의 추천 단어가 더 잘 맞게 됩니다. 기억한 내용은 이 기기 밖으로 나가지 않습니다.';

  @override
  String get forgetWords => '기억한 말 지우기';

  @override
  String get forgotten => '지웠습니다.';

  @override
  String get notDeleted => '지우지 못했습니다.';

  @override
  String get screen => '화면';

  @override
  String get background => '배경';

  @override
  String get lookBrown => '갈색';

  @override
  String get lookLight => '밝은색';

  @override
  String get lookBlack => '검은색';

  @override
  String get biggerWords => '버튼 글자 크게';

  @override
  String get showCoreWords => '모든 폴더에 핵심 단어 표시';

  @override
  String get barOnRight => '옆 메뉴를 오른쪽에 두기';

  @override
  String get animateWords => '고른 단어에 움직임 효과 주기';

  @override
  String get more => '기타';

  @override
  String get resetBoards => '모든 의사소통판 초기화';

  @override
  String get resetBoardsDetail => '원래 판으로 되돌립니다.';

  @override
  String get resetTitle => '모든 의사소통판을 초기화할까요?';

  @override
  String get resetText => '모든 판이 원래 상태로 돌아갑니다. 지금 판은 “이전 버전”에 한동안 보관됩니다.';

  @override
  String get reset => '초기화';

  @override
  String get resetDone => '원래 판으로 되돌렸습니다.';

  @override
  String get resetFailed =>
      '지금 판을 보관하지 못해 아무것도 바꾸지 않았습니다. 기기에 저장 공간이 부족할 수 있습니다.';

  @override
  String get aboutApp => '앱 정보';

  @override
  String get aboutText =>
      '그림\n\n이 앱에 쓰인 그림 상징은 스페인 아라곤 주정부의 소유이며, Sergio Palao가 ARASAAC(https://arasaac.org)을 위해 만들었습니다. ARASAAC은 크리에이티브 커먼즈 BY-NC-SA 라이선스(https://creativecommons.org/licenses/by-nc-sa/4.0/)로 배포합니다.\n\n따라서 이 그림은 상업적으로 사용할 수 없습니다.\n\n거북이\n\n연습에 나오는 거북이는 Google의 Noto Animated Emoji(https://googlefonts.github.io/noto-emoji-animation/)이며, 크리에이티브 커먼즈 BY 라이선스(https://creativecommons.org/licenses/by/4.0/)를 따릅니다. 앱에서는 애니메이션의 일부를 재생하고 좌우를 뒤집어 사용합니다.';

  @override
  String get softwareLicenses => '소프트웨어 라이선스';

  @override
  String get passcodeEnter => '비밀번호를 입력하세요';

  @override
  String get passcodeWrong => '비밀번호가 맞지 않습니다';

  @override
  String get passcodeChoose => '비밀번호를 정하세요';

  @override
  String get passcodeForgot => '잊으셨나요?';

  @override
  String get passcodeForgotTitle => '비밀번호를 잊으셨나요?';

  @override
  String get passcodeUnlockWords => '설정 열기';

  @override
  String passcodeForgotText(String words) {
    return '비밀번호는 실수를 막기 위한 것입니다. 비밀번호 없이 들어가려면 “$words”라고 입력하세요. 그다음 새 비밀번호를 정할 수 있습니다.';
  }

  @override
  String passcodeType(String words) {
    return '이렇게 입력하세요: $words';
  }

  @override
  String passcodeEnterDigits(int count) {
    return '숫자 $count자리를 입력하세요';
  }

  @override
  String passcodeDigits(int count) {
    return '숫자 $count자리';
  }

  @override
  String get backup => '백업';

  @override
  String get backupSave => '백업 저장';

  @override
  String get backupSaveDetail =>
      '판, 문장, 사진, 녹음, 설정, 연습 기록을 파일 하나로 만듭니다. 안전하고 남이 볼 수 없는 곳에 보관하세요.';

  @override
  String get backupOpen => '백업 열기';

  @override
  String get backupEarlier => '이전 버전';

  @override
  String get backupEarlierDetail => '복사본이 이 기기에 자동으로 보관됩니다.';

  @override
  String get backupNotMade => '백업을 만들지 못했습니다.';

  @override
  String get backupNotOurs => '이 앱의 백업 파일이 아니거나 손상된 파일입니다.';

  @override
  String get backupFiles => '백업 파일';

  @override
  String get backupVersionFailed => '그 버전을 열지 못했습니다.';

  @override
  String get backupNoneEarlier => '아직 이전 버전이 없습니다.';

  @override
  String get backupGoBackTo => '되돌릴 버전';

  @override
  String get backupReplaceTitle => '모두 바꿀까요?';

  @override
  String backupReplaceText(int pages, int phrases) {
    return '이 기기의 판과 문장이 이 버전으로 바뀝니다. 단어 판 $pages개와 저장된 문장 $phrases개가 들어 있습니다. 지금 있는 판과 문장은 “이전 버전”에 보관됩니다.';
  }

  @override
  String get backupReplaceSettings => '설정과 연습 기록도 함께 바뀝니다.';

  @override
  String get replace => '바꾸기';

  @override
  String get backupReplaceFailed =>
      '저장하지 못해 아무것도 바꾸지 않았습니다. 기기에 저장 공간이 부족할 수 있습니다.';

  @override
  String get backupReplaced => '판과 문장을 바꿨습니다.';

  @override
  String get postcards => '엽서';

  @override
  String get postcardsEmpty => '받은 엽서가 여기에 모입니다.';

  @override
  String get practicePlay => '시작';

  @override
  String get practicePlayDetail => '여러 가지 골고루';

  @override
  String get practiceAgain => '한 번 더';

  @override
  String get practiceBack => '말하기로 돌아가기';

  @override
  String get practiceSaysAgain => '다시 말해 줍니다';

  @override
  String get practiceHelpMe => '도와주세요';

  @override
  String get practiceSkip => '건너뛰기';

  @override
  String practiceStep(int number, int count) {
    return '$count단계 중 $number단계';
  }

  @override
  String get practiceNeither => '둘 다 아니에요';

  @override
  String get practiceOtherWords => '다른 말';

  @override
  String get practiceMoreIdeas => '더 보여 주세요';

  @override
  String get questionAdd => '질문 추가';

  @override
  String get questionChange => '질문 바꾸기';

  @override
  String get questionsOwn => '직접 만든 질문';

  @override
  String get questionsOwnDetail =>
      '“토요일에 뭐 하고 싶어요?”처럼 실제 생활에 맞는 질문을 추가하세요. 다른 질문과 섞여서 나옵니다.';

  @override
  String get questionAnyAnswer => '어떤 대답이든 좋음';

  @override
  String get listOr => ' 또는 ';

  @override
  String get questionLabel => '질문이나 상황';

  @override
  String get questionIdeas => '보여 줄 답, 쉼표로 구분 (선택)';

  @override
  String get questionIdeasHelp => '다른 대답을 해도 괜찮습니다.';

  @override
  String get questionReply => '앱이 해 줄 대답 (선택)';

  @override
  String questionMissingWord(String word) {
    return '“$word”에는 판에 없는 단어가 들어 있습니다';
  }

  @override
  String get wordsChosenMost => '가장 많이 고른 단어';

  @override
  String get nothingYet => '아직 없습니다.';

  @override
  String wordCount(String word, int count) {
    return '$word ($count)';
  }

  @override
  String get recentPractice => '최근 연습';

  @override
  String onTheirOwn(int count) {
    return '스스로 $count번';
  }

  @override
  String withHelp(int count) {
    return '도움받아 $count번';
  }

  @override
  String skippedCount(int count) {
    return '건너뜀 $count번';
  }

  @override
  String get turtleHello => '안녕하세요! 우리 뭐 할까요?';

  @override
  String get turtleSomeIdeas => '이런 말은 어때요?';

  @override
  String get turtleMoreIdeas => '이런 것도 있어요.';

  @override
  String get turtleAnything => '하고 싶은 말을 해 보세요.';

  @override
  String get turtleLooksLike => '이렇게 생겼어요.';

  @override
  String get turtleFollowRing => '동그라미를 따라가 보세요.';

  @override
  String get turtleNowFollowRing => '이제 동그라미를 따라가 보세요.';

  @override
  String turtleHereIs(String word) {
    return '$word 여기 있어요.';
  }

  @override
  String get turtleThankYou => '말해 줘서 고마워요.';

  @override
  String get turtleThanksForComing => '같이 해 줘서 고마워요!';

  @override
  String get turtlePostcard => '여기요, 엽서가 왔어요!';

  @override
  String get postcardUntitled => '함께한 즐거운 시간';

  @override
  String get practiceMixed => '여러 가지';
}
