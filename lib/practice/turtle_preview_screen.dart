import 'package:flutter/material.dart';

import '../models/settings.dart';
import '../services/speech_service.dart';
import '../state/settings_controller.dart';
import 'speech_bubble.dart';
import 'turtle_view.dart';
import 'turtle_voice.dart';

/// Shows every mood of the turtle, to decide whether it is the right one.
class TurtlePreviewScreen extends StatefulWidget {
  final SpeechService speech;
  final SettingsController settings;

  const TurtlePreviewScreen({
    super.key,
    required this.speech,
    required this.settings,
  });

  @override
  State<TurtlePreviewScreen> createState() => _TurtlePreviewScreenState();
}

class _TurtlePreviewScreenState extends State<TurtlePreviewScreen> {
  static const _moods = [
    (TurtleMood.waving, 'Hello', 'Hi! Ready for a day out?'),
    (TurtleMood.resting, 'Waiting', 'Take your time.'),
    (TurtleMood.pointing, 'Pointing', 'Look over here!'),
    (TurtleMood.thinking, 'Thinking', 'Hmm. Coffee or tea?'),
    (TurtleMood.happy, 'Happy', 'Tea! Good choice!'),
    (TurtleMood.asleep, 'Resting', 'See you next time.'),
  ];

  var _chosen = 0;
  late final Future<List<VoiceChoice>> _voices = widget.speech.englishVoices();

  @override
  void initState() {
    super.initState();
    _say(0);
  }

  @override
  void dispose() {
    widget.speech.stop();
    super.dispose();
  }

  Future<void> _say(int index) async {
    setState(() => _chosen = index);
    final text = _moods[index].$3;
    final voice = turtleVoice(await _voices, widget.settings.value.voice);
    if (!mounted || _chosen != index) return;
    await widget.speech.speak(text, as: voice);
  }

  @override
  Widget build(BuildContext context) {
    final (mood, _, text) = _moods[_chosen];
    return Scaffold(
      appBar: AppBar(title: const Text('Meet the turtle')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final size = (box.biggest.shortestSide * 0.5).clamp(120.0, 340.0);
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  spacing: 28,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        TurtleView(mood: mood, size: size),
                        Flexible(child: SpeechBubble(text, fontSize: 28)),
                      ],
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final (index, (_, name, _)) in _moods.indexed)
                          ChoiceChip(
                            label: Text(name),
                            selected: index == _chosen,
                            onSelected: (_) => _say(index),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
