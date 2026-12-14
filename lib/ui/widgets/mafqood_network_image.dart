import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';

/// Renders either an HTTP(S) network image or a `data:image/...;base64,...` URI,
/// with optional privacy blur (e.g. for found-item photos).
class MafqoodNetworkImage extends StatelessWidget {
  const MafqoodNetworkImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    required this.fallback,
    this.blurred = false,
    this.blurSigma = 12.0,
  });

  final String? source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget fallback;
  final bool blurred;
  final double blurSigma;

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

  Widget _applyBlurIfNeeded(Widget child) {
    if (!blurred) return child;
    return ClipRect(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(
          sigmaX: blurSigma,
          sigmaY: blurSigma,
          tileMode: TileMode.clamp,
        ),
        child: child,
      ),
    );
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
          return _applyBlurIfNeeded(
            Image.memory(
              bytes,
              width: width,
              height: height,
              fit: fit,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => fallback,
            ),
          );
        } catch (_) {
          return fallback;
        }
      }
    }

    return _applyBlurIfNeeded(
      Image.network(
        src,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
