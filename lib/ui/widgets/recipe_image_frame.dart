import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Renders either an offline `data:image/...;base64,...` URI or a remote
/// `https://...` photograph, gracefully falling back to [fallback] offline.
///
/// On Flutter Web (CanvasKit), third-party recipe blogs rarely send CORS
/// headers on their image files, so remote URLs are routed through the
/// CORS-enabled `wsrv.nl` image CDN (resized to crisp WebP).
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

  /// Resolves an image URL for display, adding CORS-safe WebP proxy on Web
  /// for third-party hosts that omit `Access-Control-Allow-Origin`.
  static String resolveDisplayUrl(String rawUrl, {bool isWeb = kIsWeb}) {
    final trimmed = rawUrl.trim();
    if (!isWeb || trimmed.isEmpty || trimmed.startsWith('data:')) {
      return trimmed;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      return trimmed;
    }
    // Skip hosts that already serve CORS headers reliably.
    const corsSafeHosts = <String>{
      'wsrv.nl',
      'images.unsplash.com',
      'www.themealdb.com',
      'image.pollinations.ai',
    };
    if (corsSafeHosts.contains(uri.host.toLowerCase())) {
      return trimmed;
    }
    return Uri.https('wsrv.nl', '/', <String, String>{
      'url': trimmed,
      'w': '900',
      'output': 'webp',
    }).toString();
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

    final displayUrl = resolveDisplayUrl(trimmed);
    return Image.network(
      displayUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : fallback,
    );
  }
}
