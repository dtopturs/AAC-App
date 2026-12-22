# My AAC App

A picture-based communication app (AAC) for adults who don't speak, with a
built-in practice mode for learning where words are. Built with Flutter, for
Android tablets first. Everything works without internet, except downloading
extra pictures.

> Not yet tested by the people it is for, or by a speech therapist. Keep using
> your current AAC device for anything important.

## What it does

- **Talk:** 1,610 words in 39 folders, color-coded by kind of word, with core
  words that stay in place in every folder. Words can be spoken one by one or as
  a whole message.
- **Type:** a large keyboard with suggestions that learn from use.
- **Search:** finds a word and rings each button on the way to it.
- **Practice:** a friendly turtle, and rounds of three short steps with no
  timers, points or wrong answers: any word moves things along. Choose between
  two things, spend a day out, hunt for words or finish a sentence. "Help me"
  shows ideas, then the way, then says it together. Every round ends with a
  postcard of what was said, kept in an album. Helpers can add their own
  questions, and make it calmer.
- **Phrases and alert:** ready-made and saved messages, sorted into groups, and a
  loud chime to get attention.
- **Make it yours:** change, add, move or hide buttons and folders, with photos
  or recorded voices. Every change can be undone.
- **Backups:** one file with everything except the passcode, plus automatic
  earlier versions of boards and phrases.

Press and hold **Settings** to open it.

## Run it

```bash
flutter pub get
flutter run
```

Chrome works for a quick look, but photos, recordings and backups need a device.

**Emulator on an M4 or M5 Mac:** Google's speech engine crashes because the
emulator reports a processor feature (SME) that it can't run. Add this line to
the emulator's `config.ini`, then cold boot it:

```
kernel.parameters=arm64.nosme
```

## Check it

```bash
dart analyze && flutter test
```

## Change the starter words

| File | What it holds |
|---|---|
| `tool/starter_home.csv` | Core words on the home page, in order |
| `tool/starter_words.csv` | Words in every folder, in order |
| `tool/starter_pages.csv` | The folders |

The `korean` column is what a button shows in Korean, and `korean_say` is what it
says if that differs. Ready-made phrases are in `lib/models/korean_phrases.dart`.
The Korean is a draft: `docs/korean_review.xlsx` is the list for a Korean speaker
to correct.

Then rebuild the vocabulary. This downloads any new pictures and writes
`build/picture_review.html`, a page for checking them by eye:

```bash
dart run tool/fetch_symbols.dart
```

Boards that were already changed on a device keep their changes. To see the new
starter words there, use **Settings → Reset all boards**.

## How the code is organized

| Folder | What it holds |
|---|---|
| `lib/models` | Plain data, and changes to boards |
| `lib/services` | Storage, speech, search, prediction, media, backup |
| `lib/state` | What the screens listen to |
| `lib/practice` | The turtle, activities, scenes, postcards and progress |
| `lib/screens`, `lib/widgets` | Everything visible |

## Privacy

Boards, phrases, photos, recordings, learned words and practice progress stay on
the device. The internet is used to fetch a picture someone chooses. If a helper
picks a voice marked "online", everything it says is also sent to the company
that makes the voice, usually Google. The normal voices work on the device.

Backups hold personal information, so keep them somewhere private.

## Languages

Settings, under Language, switches the whole app between English and Korean.

| Text | Where it is |
|---|---|
| Menus, settings and messages | `lib/l10n/app_en.arb` and `app_ko.arb`, with the same names in both |
| Words on the boards | The `korean` columns in `tool/*.csv` |
| Ready-made phrases | `lib/models/korean_phrases.dart` |
| Practice | `lib/practice/korean_activities.dart`, and the titles in `activities.dart` |

After changing an `.arb` file, run `flutter gen-l10n`. In code, a text is
`context.l10n.name`.

In Korean, the keyboard has Korean letters (`lib/services/hangul.dart` joins
them into blocks), and a 한/영 key for English ones. Search also takes only the
first letters: ㅎㅈㅅ finds 화장실.

Practice recognizes answers by their button, so the ideas in an activity are
always the English names. "Make it" has its own Korean sentences, because the
verb comes last.

Each button keeps both words, and one without a Korean word stays in English.
Text with Korean letters is always said by a Korean voice. If the device has
none, the English word is said instead.

## Pictures

The pictographic symbols used are the property of the Government of Aragón and
have been created by Sergio Palao for ARASAAC (https://arasaac.org), that
distributes them under Creative Commons License BY-NC-SA. They may not be used
commercially.

The practice turtle is from [Noto Animated Emoji](https://googlefonts.github.io/noto-emoji-animation/)
by Google, under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The app
plays parts of the animation, and mirrors it.
