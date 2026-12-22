import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/aac_models.dart';
import '../models/settings.dart';
import '../services/speech_service.dart';
import '../services/word_predictor.dart';
import '../state/settings_controller.dart';
import '../widgets/about_dialog.dart';
import '../widgets/app_colors.dart';
import '../widgets/backup_section.dart';
import '../widgets/localized.dart';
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
    final l10n = context.l10n;
    try {
      await widget.settings.update(settings);
    } catch (e) {
      debugPrint('Saving settings failed: $e');
      messenger.showSnackBar(SnackBar(content: Text(l10n.changeNotSaved)));
    }
  }

  Future<void> _test() async {
    if (!mounted) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final result = await widget.speech.speak(
      _language == AppLanguage.korean
          ? '안녕하세요. 제 목소리예요. 같이 이야기할까요?'
          : 'Hello, this is my voice. Would you like to talk?',
    );
    final problem = switch (result) {
      SpeechResult.failed => l10n.voiceNotPlayed,
      SpeechResult.noKoreanVoice => l10n.voiceKoreanNone,
      _ => null,
    };
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settings)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListenableBuilder(
              listenable: widget.settings,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _Heading(context.l10n.languageHeading),
                  _Section([_languagePicker()]),
                  _Heading(context.l10n.boards),
                  _Section([
                    ListTile(
                      title: Text(context.l10n.editBoards),
                      subtitle: Text(context.l10n.editBoardsDetail),
                      trailing: const Icon(Icons.edit_rounded),
                      onTap: widget.onEditBoards,
                    ),
                    _passcodeTile(),
                  ]),
                  _Heading(context.l10n.practice),
                  _Section([
                    ListTile(
                      title: Text(context.l10n.progressTitle),
                      subtitle: Text(context.l10n.progressDetail),
                      trailing: const Icon(Icons.school_rounded),
                      onTap: widget.onPractice,
                    ),
                    _switch(
                      context.l10n.showTurtle,
                      _settings.showTurtle,
                      (on) => _settings.copyWith(showTurtle: on),
                    ),
                    _switch(
                      context.l10n.calmPractice,
                      _settings.calmPractice,
                      (on) => _settings.copyWith(calmPractice: on),
                      detail: context.l10n.calmPracticeDetail,
                    ),
                  ]),
                  _Heading(context.l10n.voice),
                  _Section([
                    _voicePicker(),
                    _slider(
                      context.l10n.speed,
                      _settings.speed,
                      Settings.minSpeed,
                      Settings.maxSpeed,
                      (value) => _settings.copyWith(speed: value),
                    ),
                    _slider(
                      context.l10n.pitch,
                      _settings.pitch,
                      Settings.minPitch,
                      Settings.maxPitch,
                      (value) => _settings.copyWith(pitch: value),
                    ),
                    if (_settings.speed != 1 || _settings.pitch != 1)
                      ListTile(
                        subtitle: Text(context.l10n.voicesNatural),
                        trailing: TextButton(
                          onPressed: () =>
                              _update(_settings.copyWith(speed: 1, pitch: 1)),
                          child: Text(context.l10n.backTo100),
                        ),
                      ),
                    ListTile(
                      title: FilledButton.icon(
                        onPressed: _test,
                        icon: const Icon(Icons.volume_up_rounded),
                        label: Text(context.l10n.tryVoice),
                      ),
                    ),
                  ]),
                  _Heading(context.l10n.talking),
                  _Section([
                    _switch(
                      context.l10n.sayEachWord,
                      _settings.speakEachWord,
                      (on) => _settings.copyWith(speakEachWord: on),
                    ),
                    _switch(
                      context.l10n.newAfterSpeaking,
                      _settings.newMessageAfterSpeaking,
                      (on) => _settings.copyWith(newMessageAfterSpeaking: on),
                      detail: context.l10n.newAfterSpeakingDetail,
                    ),
                    _switch(
                      context.l10n.learnWords,
                      _settings.learnWords,
                      (on) => _settings.copyWith(learnWords: on),
                      detail: context.l10n.learnWordsDetail,
                    ),
                    if (widget.predictor.hasLearned)
                      ListTile(
                        title: Text(context.l10n.forgetWords),
                        onTap: _forgetWords,
                      ),
                  ]),
                  _Heading(context.l10n.screen),
                  _Section([
                    _lookPicker(),
                    _switch(
                      context.l10n.biggerWords,
                      _settings.bigWords,
                      (on) => _settings.copyWith(bigWords: on),
                    ),
                    _switch(
                      context.l10n.showCoreWords,
                      _settings.showCoreWords,
                      (on) => _settings.copyWith(showCoreWords: on),
                    ),
                    _switch(
                      context.l10n.barOnRight,
                      _settings.barOnRight,
                      (on) => _settings.copyWith(barOnRight: on),
                    ),
                    _switch(
                      context.l10n.animateWords,
                      _settings.animateWords,
                      (on) => _settings.copyWith(animateWords: on),
                    ),
                  ]),
                  if (widget.backup case final backup?) ...[
                    _Heading(context.l10n.backup),
                    _Section([BackupSection(source: backup)]),
                  ],
                  _Heading(context.l10n.more),
                  _Section([
                    ListTile(
                      title: Text(context.l10n.resetBoards),
                      subtitle: Text(context.l10n.resetBoardsDetail),
                      trailing: const Icon(Icons.restart_alt_rounded),
                      onTap: _confirmReset,
                    ),
                    ListTile(
                      title: Text(context.l10n.aboutApp),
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
      title: Text(isSet ? context.l10n.passcodeOn : context.l10n.passcodeAdd),
      subtitle: Text(context.l10n.passcodeDetail),
      trailing: isSet
          ? TextButton(
              onPressed: () =>
                  _update(_settings.copyWith(passcode: () => null)),
              child: Text(context.l10n.turnOff),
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
    final l10n = context.l10n;
    try {
      await widget.predictor.forget();
      messenger.showSnackBar(SnackBar(content: Text(l10n.forgotten)));
    } catch (e) {
      debugPrint('Forgetting words failed: $e');
      messenger.showSnackBar(SnackBar(content: Text(l10n.notDeleted)));
    }
    if (mounted) setState(() {});
  }

  Future<void> _confirmReset() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.resetTitle),
        content: Text(l10n.resetText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.reset),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final worked = await widget.onReset();
    messenger.showSnackBar(
      SnackBar(content: Text(worked ? l10n.resetDone : l10n.resetFailed)),
    );
  }

  Widget _lookPicker() {
    final names = {
      AppLook.classic: context.l10n.lookBrown,
      AppLook.light: context.l10n.lookLight,
      AppLook.black: context.l10n.lookBlack,
    };
    return ListTile(
      title: Text(context.l10n.background),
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
      title: Text(context.l10n.languageTitle),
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
            Text(context.l10n.languageDetail),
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
        final names = voiceNames(voices, context.l10n);
        final chosen = _settings.voiceFor(_language);
        return ListTile(
          title: Text(context.l10n.voice),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              DropdownButton<VoiceChoice?>(
                isExpanded: true,
                value: voices.contains(chosen) ? chosen : null,
                items: [
                  DropdownMenuItem(child: Text(context.l10n.usualVoice)),
                  for (final voice in voices)
                    DropdownMenuItem(value: voice, child: Text(names[voice]!)),
                ],
                onChanged: (voice) async {
                  await _update(_settings.withVoice(_language, voice));
                  await _test();
                },
              ),
              if (chosen?.isOnline ?? voices.any((voice) => voice.isOnline))
                Text(context.l10n.voiceOnlineNote),
              if (_language == AppLanguage.korean &&
                  isReady &&
                  voices.every((voice) => voice.isOnline))
                Text(
                  context.l10n.voiceKoreanMissing,
                  style: const TextStyle(fontWeight: FontWeight.w600),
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
    final l10n = context.l10n;
    final percent = (value * 100).round();
    return ListTile(
      title: Text(l10n.sliderValue(label, percent)),
      subtitle: Slider(
        value: value,
        min: min,
        max: max,
        divisions: ((max - min) * 10).round(),
        label: '$percent%',
        semanticFormatterCallback: (value) =>
            l10n.sliderValue(label, (value * 100).round()),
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
Map<VoiceChoice, String> voiceNames(
  List<VoiceChoice> voices,
  AppLocalizations l10n,
) {
  final countries = {
    'US': l10n.voiceAmerican,
    'GB': l10n.voiceBritish,
    'AU': l10n.voiceAustralian,
    'IN': l10n.voiceIndian,
    'NG': l10n.voiceNigerian,
    'IE': l10n.voiceIrish,
    'ZA': l10n.voiceSouthAfrican,
    'CA': l10n.voiceCanadian,
    'KR': l10n.voiceKorean,
  };
  // The online and offline versions of a voice get the same number.
  final speakers = <String, List<String>>{};
  return {
    for (final voice in voices)
      voice: () {
        final parts = voice.locale.split(RegExp('[-_]'));
        final code = parts.length > 1 ? parts[1].toUpperCase() : '';
        final country =
            countries[code] ?? (code.isEmpty ? l10n.voiceEnglish : code);
        if (!RegExp('^(en|ko)-|language').hasMatch(voice.name.toLowerCase())) {
          return '${voice.name} ($country)';
        }
        final known = speakers.putIfAbsent(country, () => []);
        final speaker = voice.name.replaceAll(RegExp(r'-(local|network)$'), '');
        if (!known.contains(speaker)) known.add(speaker);
        final number = known.indexOf(speaker) + 1;
        return voice.isOnline
            ? l10n.voiceNumberOnline(country, number)
            : l10n.voiceNumber(country, number);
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
