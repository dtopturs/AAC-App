import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import '../models/settings.dart';
import '../services/speech_service.dart';
import '../services/word_predictor.dart';
import '../state/settings_controller.dart';
import '../widgets/about_dialog.dart';
import '../widgets/app_colors.dart';
import '../widgets/backup_section.dart';
import '../widgets/passcode_dialog.dart';

/// Where a helper changes how the app talks and looks.
class SettingsScreen extends StatefulWidget {
  final SettingsController settings;
  final SpeechService speech;

  final WordPredictor predictor;

  /// Null if backups aren't possible here.
  final BackupSource? backup;
  final VoidCallback onEditBoards;

  /// Opens practice progress and prompts.
  final VoidCallback onPractice;

  /// Puts back the original boards. Returns whether that worked.
  final Future<bool> Function() onReset;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.speech,
    required this.predictor,
    required this.backup,
    required this.onEditBoards,
    required this.onPractice,
    required this.onReset,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Map<AppLanguage, Future<List<VoiceChoice>>> _voices = _findVoices();

  /// A voice may have been added in the device's settings in the meantime.
  late final _onReturn = AppLifecycleListener(
    onResume: () => setState(() => _voices = _findVoices()),
  );

  Map<AppLanguage, Future<List<VoiceChoice>>> _findVoices() => {
    for (final language in AppLanguage.values)
      language: widget.speech.voicesFor(language),
  };

  @override
  void initState() {
    super.initState();
    _onReturn;
  }

  @override
  void dispose() {
    _onReturn.dispose();
    super.dispose();
  }

  AppLanguage get _language => _settings.language;

  Settings get _settings => widget.settings.value;

  Future<void> _update(Settings settings) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.settings.update(settings);
    } catch (e) {
      debugPrint('Saving settings failed: $e');
      messenger.showSnackBar(
        const SnackBar(
          content: Text('That change could not be saved on this device.'),
        ),
      );
    }
  }

  Future<void> _test() async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await widget.speech.speak(
      _language == AppLanguage.korean
          ? '안녕하세요. 제 목소리예요. 같이 이야기할까요?'
          : 'Hello, this is my voice. Would you like to talk?',
    );
    final problem = switch (result) {
      SpeechResult.failed => 'This voice could not be played.',
      SpeechResult.noKoreanVoice => 'This device has no Korean voice yet.',
      _ => null,
    };
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListenableBuilder(
              listenable: widget.settings,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const _Heading('Language'),
                  _Section([_languagePicker()]),
                  const _Heading('Boards'),
                  _Section([
                    ListTile(
                      title: const Text('Edit boards'),
                      subtitle: const Text(
                        'Change, add, move or hide buttons and folders.',
                      ),
                      trailing: const Icon(Icons.edit_rounded),
                      onTap: widget.onEditBoards,
                    ),
                    _passcodeTile(),
                  ]),
                  const _Heading('Practice'),
                  _Section([
                    ListTile(
                      title: const Text('Progress and your own questions'),
                      subtitle: const Text(
                        'See what they said, and add questions from real life.',
                      ),
                      trailing: const Icon(Icons.school_rounded),
                      onTap: widget.onPractice,
                    ),
                    _switch(
                      'Show the turtle',
                      _settings.showTurtle,
                      (on) => _settings.copyWith(showTurtle: on),
                    ),
                    _switch(
                      'Calm practice',
                      _settings.calmPractice,
                      (on) => _settings.copyWith(calmPractice: on),
                      detail:
                          'Less movement, no extra sounds, and it waits for '
                          'Next.',
                    ),
                  ]),
                  const _Heading('Voice'),
                  _Section([
                    _voicePicker(),
                    _slider(
                      'Speed',
                      _settings.speed,
                      Settings.minSpeed,
                      Settings.maxSpeed,
                      (value) => _settings.copyWith(speed: value),
                    ),
                    _slider(
                      'Pitch',
                      _settings.pitch,
                      Settings.minPitch,
                      Settings.maxPitch,
                      (value) => _settings.copyWith(pitch: value),
                    ),
                    if (_settings.speed != 1 || _settings.pitch != 1)
                      ListTile(
                        subtitle: const Text(
                          'Voices sound most natural at 100%.',
                        ),
                        trailing: TextButton(
                          onPressed: () =>
                              _update(_settings.copyWith(speed: 1, pitch: 1)),
                          child: const Text('Back to 100%'),
                        ),
                      ),
                    ListTile(
                      title: FilledButton.icon(
                        onPressed: _test,
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('Try this voice'),
                      ),
                    ),
                  ]),
                  const _Heading('Talking'),
                  _Section([
                    _switch(
                      'Say each word when it is picked',
                      _settings.speakEachWord,
                      (on) => _settings.copyWith(speakEachWord: on),
                    ),
                    _switch(
                      'Start a new message after speaking',
                      _settings.newMessageAfterSpeaking,
                      (on) => _settings.copyWith(newMessageAfterSpeaking: on),
                      detail:
                          'The spoken message stays until the next word is '
                          'picked.',
                    ),
                    _switch(
                      'Learn my words',
                      _settings.learnWords,
                      (on) => _settings.copyWith(learnWords: on),
                      detail:
                          'Improves the suggestions above the keyboard. What '
                          'it learns never leaves this device.',
                    ),
                    if (widget.predictor.hasLearned)
                      ListTile(
                        title: const Text('Forget what was learned'),
                        onTap: _forgetWords,
                      ),
                  ]),
                  const _Heading('Screen'),
                  _Section([
                    _lookPicker(),
                    _switch(
                      'Bigger words on buttons',
                      _settings.bigWords,
                      (on) => _settings.copyWith(bigWords: on),
                    ),
                    _switch(
                      'Show core words in every folder',
                      _settings.showCoreWords,
                      (on) => _settings.copyWith(showCoreWords: on),
                    ),
                    _switch(
                      'Put the side bar on the right',
                      _settings.barOnRight,
                      (on) => _settings.copyWith(barOnRight: on),
                    ),
                    _switch(
                      'Animate picked words',
                      _settings.animateWords,
                      (on) => _settings.copyWith(animateWords: on),
                    ),
                  ]),
                  if (widget.backup case final backup?) ...[
                    const _Heading('Backup'),
                    _Section([BackupSection(source: backup)]),
                  ],
                  const _Heading('More'),
                  _Section([
                    ListTile(
                      title: const Text('Reset all boards'),
                      subtitle: const Text('Puts back the original boards.'),
                      trailing: const Icon(Icons.restart_alt_rounded),
                      onTap: _confirmReset,
                    ),
                    ListTile(
                      title: const Text('About this app'),
                      trailing: const Icon(Icons.info_outline_rounded),
                      onTap: () => showAboutApp(context),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _passcodeTile() {
    final isSet = _settings.passcode != null;
    return ListTile(
      title: Text(isSet ? 'Passcode is on' : 'Add a passcode'),
      subtitle: const Text('Keeps settings from being opened by accident.'),
      trailing: isSet
          ? TextButton(
              onPressed: () =>
                  _update(_settings.copyWith(passcode: () => null)),
              child: const Text('Turn off'),
            )
          : const Icon(Icons.lock_outline_rounded),
      onTap: () async {
        final passcode = await choosePasscode(context);
        if (passcode != null) {
          await _update(_settings.copyWith(passcode: () => passcode));
        }
      },
    );
  }

  Future<void> _forgetWords() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.predictor.forget();
      messenger.showSnackBar(const SnackBar(content: Text('Forgotten.')));
    } catch (e) {
      debugPrint('Forgetting words failed: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('That could not be deleted.')),
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _confirmReset() async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Reset all boards?'),
        content: const Text(
          'Every board goes back to the original version. A copy of your boards '
          'is kept under "Earlier versions" for a while.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final worked = await widget.onReset();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          worked
              ? 'The original boards are back.'
              : 'Nothing was changed, because a copy of your boards could not '
                    'be kept. The device may be full.',
        ),
      ),
    );
  }

  Widget _lookPicker() {
    const names = {
      AppLook.classic: 'Brown',
      AppLook.light: 'Light',
      AppLook.black: 'Black',
    };
    return ListTile(
      title: const Text('Background'),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: SegmentedButton<AppLook>(
          segments: [
            for (final MapEntry(key: look, value: name) in names.entries)
              ButtonSegment(value: look, label: Text(name)),
          ],
          selected: {_settings.look},
          onSelectionChanged: (look) =>
              _update(_settings.copyWith(look: look.single)),
        ),
      ),
    );
  }

  Widget _languagePicker() {
    return ListTile(
      title: const Text('Words on the buttons'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SegmentedButton<AppLanguage>(
              segments: [
                for (final language in AppLanguage.values)
                  ButtonSegment(value: language, label: Text(language.title)),
              ],
              selected: {_language},
              onSelectionChanged: (language) =>
                  _update(_settings.copyWith(language: language.single)),
            ),
          ),
          if (_language == AppLanguage.korean)
            const Text(
              'Buttons without a Korean word stay in English. To add one, '
              'change the button under Edit boards.',
            ),
        ],
      ),
    );
  }

  Widget _voicePicker() {
    return FutureBuilder(
      future: _voices[_language],
      builder: (context, snapshot) {
        final isReady = snapshot.connectionState == ConnectionState.done;
        final voices = isReady ? snapshot.data! : const <VoiceChoice>[];
        final names = voiceNames(voices);
        final chosen = _settings.voiceFor(_language);
        return ListTile(
          title: const Text('Voice'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              DropdownButton<VoiceChoice?>(
                isExpanded: true,
                value: voices.contains(chosen) ? chosen : null,
                items: [
                  const DropdownMenuItem(child: Text('Usual voice')),
                  for (final voice in voices)
                    DropdownMenuItem(value: voice, child: Text(names[voice]!)),
                ],
                onChanged: (voice) async {
                  await _update(_settings.withVoice(_language, voice));
                  await _test();
                },
              ),
              if (chosen?.isOnline ?? voices.any((voice) => voice.isOnline))
                const Text(
                  'Online voices sound clearer, but can take a second or two '
                  'to start. Everything they say is sent to the company that '
                  "makes the voice. Without internet, the device's own voice "
                  'is used.',
                ),
              if (_language == AppLanguage.korean &&
                  isReady &&
                  voices.every((voice) => voice.isOnline))
                const Text(
                  'No Korean voice is stored on this device yet, so Korean may '
                  "not work without internet. To add one, open the device's own "
                  'Settings, search for "Text-to-speech", press the gear next '
                  'to the speech engine, then "Install voice data", and choose '
                  'Korean.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    Settings Function(double value) change,
  ) {
    final percent = '${(value * 100).round()}%';
    return ListTile(
      title: Text('$label: $percent'),
      subtitle: Slider(
        value: value,
        min: min,
        max: max,
        divisions: ((max - min) * 10).round(),
        label: percent,
        semanticFormatterCallback: (value) =>
            '$label ${(value * 100).round()} percent',
        onChanged: (value) => _update(change(value)),
      ),
    );
  }

  Widget _switch(
    String label,
    bool value,
    Settings Function(bool on) change, {
    String? detail,
  }) {
    return SwitchListTile(
      title: Text(label),
      subtitle: detail == null ? null : Text(detail),
      value: value,
      onChanged: (on) => _update(change(on)),
    );
  }
}

/// Names people can tell apart. Android's own look like "en-us-x-iog-local",
/// so those are numbered within their country instead.
Map<VoiceChoice, String> voiceNames(List<VoiceChoice> voices) {
  const countries = {
    'US': 'American',
    'GB': 'British',
    'AU': 'Australian',
    'IN': 'Indian',
    'NG': 'Nigerian',
    'IE': 'Irish',
    'ZA': 'South African',
    'CA': 'Canadian',
    'KR': 'Korean',
  };
  // The online and offline versions of a voice get the same number.
  final speakers = <String, List<String>>{};
  return {
    for (final voice in voices)
      voice: () {
        final parts = voice.locale.split(RegExp('[-_]'));
        final code = parts.length > 1 ? parts[1].toUpperCase() : '';
        final country = countries[code] ?? (code.isEmpty ? 'English' : code);
        if (!RegExp('^(en|ko)-|language').hasMatch(voice.name.toLowerCase())) {
          return '${voice.name} ($country)';
        }
        final known = speakers.putIfAbsent(country, () => []);
        final speaker = voice.name.replaceAll(RegExp(r'-(local|network)$'), '');
        if (!known.contains(speaker)) known.add(speaker);
        final number = known.indexOf(speaker) + 1;
        return '$country $number${voice.isOnline ? ' (online, clearer)' : ''}';
      }(),
  };
}

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.control,
          ),
        ),
      ),
    );
  }
}

/// A white card around settings that belong together.
class _Section extends StatelessWidget {
  final List<Widget> children;

  const _Section(this.children);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: children),
      ),
    );
  }
}
