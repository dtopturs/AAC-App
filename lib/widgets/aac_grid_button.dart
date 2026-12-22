import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import 'app_colors.dart';
import 'frame_look.dart';
import 'localized.dart';
import 'picture_view.dart';

/// How a button looks: its picture above its word, or just its word.
class AACTile extends StatelessWidget {
  final AACButton button;
  final double fontSize;

  /// Without a background, for words already in the message.
  final bool plain;

  const AACTile(
    this.button, {
    super.key,
    this.fontSize = 14,
    this.plain = false,
  });

  bool get _isFolder => button.action == ButtonAction.openFolder;

  @override
  Widget build(BuildContext context) {
    final color = button.color;
    final fontSize = this.fontSize * FrameLook.of(context).wordScale;
    final content = Padding(
      padding: EdgeInsets.fromLTRB(3, _isFolder ? 7 : 4, 3, 2),
      child: button.picture == null
          ? Center(child: _label(context, fontSize * 1.6))
          : LayoutBuilder(
              builder: (context, constraints) {
                // Large text settings grow the word, but always leave most of
                // the tile to the picture.
                final wanted =
                    MediaQuery.textScalerOf(context).scale(fontSize) * 1.4;
                final most = constraints.maxHeight * 0.4;
                return Column(
                  children: [
                    Expanded(child: PictureView(button.picture)),
                    SizedBox(
                      height: wanted < most ? wanted : most,
                      child: _label(context, fontSize),
                    ),
                  ],
                );
              },
            ),
    );
    if (plain) return content;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: color != null
            ? Color(color)
            : _isFolder
            ? AppColors.paper
            : AppColors.forWordType(button.wordType),
        shape: _isFolder
            ? const _FolderShape()
            : RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      child: content,
    );
  }

  /// Long labels shrink to fit rather than being cut off.
  Widget _label(BuildContext context, double size) {
    final word = button.label.on(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        _isFolder ? word.toUpperCase() : word,
        semanticsLabel: word,
        maxLines: 1,
        style: TextStyle(
          fontSize: _isFolder ? size * 0.88 : size,
          fontWeight: _isFolder ? FontWeight.w600 : FontWeight.w500,
          color: AppColors.text,
        ),
      ),
    );
  }
}

/// A paper folder: a rectangle with a tab on its top left.
class _FolderShape extends ShapeBorder {
  static const _tabHeight = 5.0;
  static const _radius = Radius.circular(5);

  const _FolderShape();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final tabEnd = rect.left + rect.width * 0.42;
    final body = RRect.fromRectAndCorners(
      Rect.fromLTRB(rect.left, rect.top + _tabHeight, rect.right, rect.bottom),
      topRight: _radius,
      bottomLeft: _radius,
      bottomRight: _radius,
    );
    final tab = Path()
      ..moveTo(rect.left, rect.top + _tabHeight + 1)
      ..lineTo(rect.left, rect.top + _radius.y)
      ..arcToPoint(Offset(rect.left + _radius.x, rect.top), radius: _radius)
      ..lineTo(tabEnd, rect.top)
      ..lineTo(tabEnd + _tabHeight, rect.top + _tabHeight + 1)
      ..close();
    return Path.combine(PathOperation.union, Path()..addRRect(body), tab);
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// A button on the board.
class AACGridButton extends StatefulWidget {
  final AACButton button;

  /// Called with where this button is on the screen.
  final ValueChanged<Rect> onTap;

  const AACGridButton({super.key, required this.button, required this.onTap});

  @override
  State<AACGridButton> createState() => _AACGridButtonState();
}

class _AACGridButtonState extends State<AACGridButton> {
  bool _pressed = false;

  void _setPressed(bool pressed) => setState(() => _pressed = pressed);

  void _handleTap() {
    final box = context.findRenderObject() as RenderBox;
    widget.onTap(box.localToGlobal(Offset.zero) & box.size);
  }

  @override
  Widget build(BuildContext context) {
    final isFolder = widget.button.action == ButtonAction.openFolder;
    return Semantics(
      button: true,
      hint: isFolder ? context.l10n.opensFolder : null,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: _handleTap,
        child: AnimatedScale(
          scale: _pressed ? 0.93 : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AACTile(widget.button),
        ),
      ),
    );
  }
}
