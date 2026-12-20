import 'package:flutter/material.dart';

import '../models/settings.dart';

/// The colors around the tiles, and the size of the words on them.
class FrameLook extends ThemeExtension<FrameLook> {
  final Color frame;
  final Color control;

  /// Text written straight on the frame.
  final Color onFrame;
  final double wordScale;

  const FrameLook({
    required this.frame,
    required this.control,
    required this.onFrame,
    this.wordScale = 1,
  });

  factory FrameLook.from(Settings settings) {
    final scale = settings.bigWords ? 1.35 : 1.0;
    return switch (settings.look) {
      AppLook.classic => FrameLook(
        frame: const Color(0xFF33241B),
        control: const Color(0xFF6E4C33),
        onFrame: Colors.white,
        wordScale: scale,
      ),
      AppLook.light => FrameLook(
        frame: const Color(0xFFEDE6DD),
        control: const Color(0xFF6E4C33),
        onFrame: const Color(0xFF33241B),
        wordScale: scale,
      ),
      AppLook.black => FrameLook(
        frame: Colors.black,
        control: const Color(0xFF3A3A3A),
        onFrame: Colors.white,
        wordScale: scale,
      ),
    };
  }

  static FrameLook of(BuildContext context) =>
      Theme.of(context).extension<FrameLook>() ??
      FrameLook.from(const Settings());

  bool get isLight => frame.computeLuminance() > 0.5;

  @override
  FrameLook copyWith() => this;

  @override
  FrameLook lerp(FrameLook? other, double t) => t < 0.5 ? this : other ?? this;
}
