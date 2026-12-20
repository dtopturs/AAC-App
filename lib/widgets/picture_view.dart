import 'package:flutter/material.dart';

import '../models/aac_models.dart';

/// Draws a button's picture, using only as much memory as its size needs.
class PictureView extends StatelessWidget {
  final PictureRef? picture;

  const PictureView(this.picture, {super.key});

  @override
  Widget build(BuildContext context) {
    return switch (picture) {
      PictureRef(source: PictureSource.asset, :final id) => _asset(id),
      PictureRef(source: PictureSource.arasaac, :final id) => _asset(
        'assets/symbols/$id.png',
      ),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _asset(String path) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final pixels =
            constraints.biggest.shortestSide *
            MediaQuery.devicePixelRatioOf(context);
        // Rounding up to a step lets similar sizes share one decoded picture.
        final decodeSize = ((pixels / 64).ceil() * 64).clamp(64, 512);
        return Image(
          image: ResizeImage(
            AssetImage(path),
            width: decodeSize,
            height: decodeSize,
            policy: ResizeImagePolicy.fit,
          ),
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) =>
              const Icon(Icons.image_not_supported, size: 22),
        );
      },
    );
  }
}
