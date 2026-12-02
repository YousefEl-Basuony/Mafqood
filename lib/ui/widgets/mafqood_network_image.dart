import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Renders either an HTTP(S) network image or a `data:image/...;base64,...` URI.
class MafqoodNetworkImage extends StatelessWidget {
  const MafqoodNetworkImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    required this.fallback,
  });

  final String? source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final src = source?.trim() ?? '';
    if (src.isEmpty) return fallback;

    if (src.startsWith('data:image')) {
      final commaIdx = src.indexOf(',');
      if (commaIdx > 0) {
        try {
          final Uint8List bytes = base64Decode(src.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, _, _) => fallback,
          );
        } catch (_) {
          return fallback;
        }
      }
    }

    return Image.network(
      src,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
