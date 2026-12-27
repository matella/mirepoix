import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Renders either an offline `data:image/...;base64,...` URI or a remote
/// `https://...` photograph, gracefully falling back to [fallback] offline.
class RecipeImageFrame extends StatelessWidget {
  const RecipeImageFrame({
    super.key,
    required this.imageUrl,
    required this.fallback,
  });

  final String imageUrl;
  final Widget fallback;

  static Uint8List? decodeDataUri(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('data:image/')) return null;
    final comma = trimmed.indexOf(',');
    if (comma < 0) return null;
    try {
      return base64Decode(trimmed.substring(comma + 1));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) return fallback;

    final bytes = decodeDataUri(trimmed);
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return Image.network(
      trimmed,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : fallback,
    );
  }
}
