import 'package:flutter/material.dart';

import '../models/aac_models.dart';
import '../services/media_library.dart';

/// Draws a button's picture, using only as much memory as its size needs.
class PictureView extends StatelessWidget {
  final PictureRef? picture;

  const PictureView(this.picture, {super.key});

  @override
  Widget build(BuildContext context) {
    final picture = this.picture;
    if (picture == null) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final pixels =
            constraints.biggest.shortestSide *
            MediaQuery.devicePixelRatioOf(context);
        // Rounding up to a step lets similar sizes share one decoded picture.
        final decodeSize = ((pixels / 64).ceil() * 64).clamp(64, 512);
        return Image(
          image: ResizeImage(
            MediaLibrary.instance.imageFor(picture),
            width: decodeSize,
            height: decodeSize,
            policy: ResizeImagePolicy.fit,
          ),
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const Icon(
            Icons.image_not_supported_outlined,
            size: 22,
            color: Colors.black38,
          ),
        );
      },
    );
  }
}
