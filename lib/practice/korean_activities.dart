import '../models/aac_models.dart';
import '../services/word_index.dart';
import 'activities.dart';

/// What the turtle says in Korean at one step. {} is replaced by the word that
/// was said, and {이라고} by the word with that ending (물이라고, 차라고).
class _Korean {
  final String say;
  final String fits;
  final String? related;
  final String other;
  final String no;

  /// Only if the English ones don't work in Korean.
  final List<String>? ideas;

  const _Korean(
    this.say, {
    required this.fits,
    this.related,
    required this.other,
    required this.no,
    this.ideas,
  });
}

const _thanks = '{}! 말해 줘서 고마워요.';
const _saidThanks = '{이라고} 했네요! 말해 줘서 고마워요.';

/// By [PracticeStep.id].
const _trips = {
  'cafe/1': _Korean(
    '카페에 왔어요! 뭐 마실까요?',
    fits: '{}! 곧 나와요.',
    related: '{}! 좋은 생각이에요.',
    other: '{이라고} 했네요! 차를 가져올게요.',
    no: '네. 지금은 안 마셔도 돼요.',
  ),
  'cafe/2': _Korean(
    '뭐 좀 먹을까요?',
    fits: '{}! 맛있겠어요.',
    other: '{이라고} 했네요! 케이크를 나눠 먹어요.',
    no: '네. 오늘은 안 먹을게요.',
  ),
  'cafe/3': _Korean(
    '이제 갈 시간이에요. 뭐라고 인사할까요?',
    fits: '{}! 친절한 인사예요.',
    other: '{이라고} 했네요! 저는 감사하다고 할게요.',
    no: '네. 이제 가요.',
  ),
  'movie/1': _Korean(
    '영화 볼 시간이에요! 뭐 볼까요?',
    fits: '{}! 그걸로 봐요.',
    other: '{이라고} 했네요! 만화를 봐요.',
    no: '네. 그냥 앉아 있어요.',
  ),
  'movie/2': _Korean(
    '간식 먹을까요?',
    fits: '{}! 여기 있어요.',
    other: '{이라고} 했네요! 팝콘을 사 왔어요.',
    no: '네. 간식은 안 먹을게요.',
  ),
  'movie/3': _Korean(
    '영화 어땠어요?',
    fits: _thanks,
    other: _saidThanks,
    no: '별로였어요? 괜찮아요.',
  ),
  'shop/1': _Korean(
    '쇼핑하러 가요! 뭐가 필요해요?',
    fits: '{}! 바구니에 담았어요.',
    other: '{이라고} 했네요! 신발을 보러 가요.',
    no: '네. 그냥 구경만 해요.',
  ),
  'shop/2': _Korean(
    '무슨 색이 좋아요?',
    fits: '{}! 멋져요.',
    other: '{이라고} 했네요! 저는 파란색으로 할게요.',
    no: '네. 아무 색이나 괜찮아요.',
  ),
  'shop/3': _Korean(
    '이제 계산해요! 뭘로 낼까요?',
    fits: '{}! 계산했어요.',
    other: '{이라고} 했네요! 저한테 현금이 있어요.',
    no: '네. 안 살게요.',
  ),
  'bus/1': _Korean(
    '버스가 왔어요! 어디로 갈까요?',
    fits: '{}! 출발해요.',
    other: '{이라고} 했네요! 공원에 가 봐요.',
    no: '네. 그냥 타고 있어요.',
  ),
  'bus/2': _Korean(
    '창밖을 봐요! 뭐가 보일까요?',
    fits: '{}! 잘 찾았어요.',
    other: '{이라고} 했네요! 저는 나무가 보여요.',
    no: '네. 편하게 쉬어요.',
  ),
  'bus/3': _Korean(
    '다 왔어요! 지금 기분이 어때요?',
    fits: _thanks,
    other: _saidThanks,
    no: '네. 말해 줘서 고마워요.',
  ),
  'doctor/1': _Korean(
    '병원에 왔어요. 몸이 어때요?',
    fits: '{}. 말해 줘서 고마워요.',
    other: '{이라고} 했네요. 말해 줘서 고마워요.',
    no: '네. 말해 줘서 고마워요.',
    // The board's word for "hurt" is about feelings: 상처받았어요.
    ideas: ['okay', 'sick', 'nervous', 'tired', 'dizzy', 'worried'],
  ),
  'doctor/2': _Korean(
    '의사 선생님이 어디를 볼까요?',
    fits: '{}. 의사 선생님이 살펴봐요.',
    other: '{이라고} 했네요. 저는 귀를 보여 줄게요.',
    no: '네. 오늘은 안 할게요.',
  ),
  'doctor/3': _Korean(
    '뭐가 있으면 기분이 나아져요?',
    fits: '{}! 기억할게요.',
    other: '{이라고} 했네요! 저는 음악이 도움이 돼요.',
    no: '네. 그럼 조용히 쉬어요.',
  ),
  'party/1': _Korean(
    '생일 파티예요! 뭐 가져갈까요?',
    fits: '{}! 딱 좋아요.',
    other: '{이라고} 했네요! 선물을 가져가요.',
    no: '네. 그냥 가도 돼요.',
  ),
  'party/2': _Korean(
    '친구가 왔어요! 뭐라고 할까요?',
    fits: '{}! 반가운 인사네요.',
    other: '{이라고} 했네요! 저는 생일 축하한다고 할게요.',
    no: '네. 손만 흔들어도 돼요.',
  ),
  'party/3': _Korean(
    '이제 뭐 할까요?',
    fits: '{}! 같이 해요.',
    other: '{이라고} 했네요! 같이 춤춰요.',
    no: '네. 잠깐 앉아 있어요.',
  ),
};

/// Hunts for any word of a kind. The others are for one word.
const _hunts = {
  'hunt/water': '마실 것을 찾아 봐요.',
  'hunt/pizza': '먹을 것을 찾아 봐요.',
  'hunt/dog': '동물을 찾아 봐요.',
  'hunt/blue': '색깔을 찾아 봐요.',
  'hunt/hat': '입거나 쓰는 것을 찾아 봐요.',
  'hunt/park': '갈 수 있는 곳을 찾아 봐요.',
  'hunt/soccer': '운동을 찾아 봐요.',
  'hunt/happy': '기분을 나타내는 말을 찾아 봐요.',
  'hunt/game': '재미있는 것을 찾아 봐요.',
  'hunt/tree': '자연에 있는 것을 찾아 봐요.',
  'hunt/sun': '하늘에 있는 것을 찾아 봐요.',
  'hunt/bus': '바퀴가 있는 것을 찾아 봐요.',
  'hunt/cookie': '달콤한 것을 찾아 봐요.',
  'hunt/music': '음악과 관련된 것을 찾아 봐요.',
};

/// A Korean sentence ends with the verb, so that is the part to finish.
PracticeStep _sentence(String start, String say, List<String> ideas) =>
    PracticeStep(
      id: 'make/ko/$start',
      kind: ActivityKind.makeIt,
      start: start,
      say: say,
      ideas: ideas,
      fits: '{}! 멋진 문장이에요.',
      other: '{}! 그렇게 말하니 좋네요.',
      no: '네. 이건 넘어가요.',
    );

final List<PracticeStep> koreanMakeItSteps = [
  _sentence('I', '지금 기분이 어때요?', ['happy', 'tired', 'hungry']),
  _sentence('today', '오늘 어때요?', ['happy', 'tired', 'bored']),
  _sentence('water', '물이 있어요. 뭐라고 말할까요?', ['want', 'drink', 'like']),
  _sentence('pizza', '피자가 나왔어요! 뭐라고 말할까요?', ['want', 'eat', 'like']),
  _sentence('music', '음악이 나와요. 뭐라고 말할까요?', ['listen', 'like', 'love']),
  _sentence('home', '집에 대해 말해 봐요.', ['go', 'like', 'love']),
  _sentence('friend', '친구에 대해 말해 봐요.', ['meet', 'like', 'love']),
  _sentence('movie', '영화에 대해 말해 봐요.', ['watch', 'like', 'love']),
  _sentence('dog', '개에 대해 말해 봐요.', ['like', 'love', 'see']),
  _sentence('book', '책에 대해 말해 봐요.', ['read', 'like', 'want']),
  _sentence('more', '더 하고 싶은 게 있어요?', ['want', 'eat', 'play']),
  _sentence('with', '우리 같이 뭐 할까요?', ['go', 'eat', 'dance']),
  _sentence('restroom', '화장실에 가고 싶을 때 뭐라고 말할까요?', ['go', 'need']),
];

/// Left out in Korean: the board's word for "cold" is the illness.
const _withoutKorean = {'pair/hot'};

/// [step] with the turtle speaking Korean, or null if it only works in English.
/// The ideas stay the English names of the buttons, which show their Korean.
PracticeStep? inKorean(PracticeStep step, WordIndex index) {
  if (_withoutKorean.contains(step.id)) return null;
  String label(String word) => index.textOf(word, AppLanguage.korean.code);
  final korean = switch (step.kind) {
    ActivityKind.thisOrThat => _Korean(
      '${label(step.ideas.first)} 아니면 ${label(step.ideas.last)}?',
      fits: step.fits.contains('Me too') ? '{}! 저도요!' : '{}! 잘 골랐어요!',
      other: '{}! 그게 더 좋군요.',
      no: '둘 다 아니군요! 괜찮아요.',
    ),
    ActivityKind.dayOut => _trips[step.id],
    ActivityKind.wordHunt => _Korean(
      _hunts[step.id] ?? '"${label(step.usual)}" 버튼을 찾아 봐요.',
      fits: '{}! 찾았네요!',
      other: '{}! 그것도 좋아요.',
      no: '네. 다음에 해요.',
    ),
    ActivityKind.makeIt || ActivityKind.question => null,
  };
  return korean == null
      ? null
      : PracticeStep(
          id: step.id,
          kind: step.kind,
          say: korean.say,
          ideas: korean.ideas ?? step.ideas,
          words: step.words,
          folders: step.folders,
          place: step.place,
          fits: korean.fits,
          related: korean.related,
          other: korean.other,
          no: korean.no,
        );
}
