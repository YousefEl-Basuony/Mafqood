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

  static final Map<String, Uint8List> _decodedCache = <String, Uint8List>{};

  static Uint8List _decodeCached(String src, int commaIdx) {
    final hit = _decodedCache[src];
    if (hit != null) return hit;
    final bytes = base64Decode(src.substring(commaIdx + 1));
    if (_decodedCache.length >= 40) {
      _decodedCache.remove(_decodedCache.keys.first);
    }
    _decodedCache[src] = bytes;
    return bytes;
  }

  @override
  Widget build(BuildContext context) {
    final src = source?.trim() ?? '';
    if (src.isEmpty) return fallback;

    if (src.startsWith('data:image')) {
      final commaIdx = src.indexOf(',');
      if (commaIdx > 0) {
        try {
          final bytes = _decodeCached(src, commaIdx);
          return Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            gaplessPlayback: true,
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
