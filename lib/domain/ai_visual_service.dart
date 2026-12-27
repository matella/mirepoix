import 'dart:convert';

import 'package:http/http.dart' as http;

/// Generates editorial cookbook food photography for dishes & individual
/// cooking steps.
///
/// - When the user configures a personal Google Gemini / Imagen API key in
///   Settings (stored locally on device only), calls Imagen 3 directly and
///   returns an offline `data:image/jpeg;base64,...` URI.
/// - With zero configuration, builds an editorial-styled AI photography URL
///   via Pollinations so users can generate visuals immediately.
class AiVisualService {
  AiVisualService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static String buildDishPrompt(String title, {List<String> keyIngredients = const <String>[]}) {
    final ingHint = keyIngredients.take(4).join(', ');
    final withIngs = ingHint.isEmpty ? title : '$title with $ingHint';
    return 'Editorial overhead food photography of $withIngs, plated on handmade matte ceramic stoneware on a warm natural alabaster linen tablecloth, soft diffused morning window light, Kinfolk cookbook aesthetic, sharp focus, zero text, zero watermark';
  }

  static String buildStepPrompt({
    required String recipeTitle,
    required String stepTitle,
    required String instruction,
  }) {
    final concise = instruction.length > 140
        ? instruction.substring(0, 140)
        : instruction;
    return 'Editorial close-up cooking process photograph for "$recipeTitle": $stepTitle — $concise. Natural warm kitchen lighting, tactile stainless steel or ceramic cookware, Kinfolk print cookbook photography, no text, no labels';
  }

  /// Generates a dish or step image URI (`data:image/jpeg;base64,...` when
  /// Gemini/Imagen key is configured, or a deterministic zero-key AI image URL).
  Future<String> generateImage({
    required String prompt,
    String geminiApiKey = '',
    int seed = 42,
    int width = 960,
    int height = 640,
  }) async {
    final key = geminiApiKey.trim();
    if (key.isNotEmpty) {
      final dataUri = await _generateWithImagen(prompt: prompt, apiKey: key);
      if (dataUri != null) return dataUri;
    }

    // Zero-key editorial AI image fallback (works immediately across mobile & web).
    final encoded = Uri.encodeComponent(prompt);
    return 'https://image.pollinations.ai/prompt/$encoded?width=$width&height=$height&seed=$seed&nologo=true';
  }

  Future<String?> _generateWithImagen({
    required String prompt,
    required String apiKey,
  }) async {
    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/imagen-3.0-generate-002:predict',
      <String, String>{'key': apiKey},
    );

    final res = await _client
        .post(
          uri,
          headers: const <String, String>{'Content-Type': 'application/json'},
          body: jsonEncode(<String, dynamic>{
            'instances': <Map<String, dynamic>>[
              <String, dynamic>{'prompt': prompt},
            ],
            'parameters': <String, dynamic>{
              'sampleCount': 1,
              'aspectRatio': '4:3',
              'outputMimeType': 'image/jpeg',
            },
          }),
        )
        .timeout(const Duration(seconds: 25));

    if (res.statusCode != 200) return null;

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final predictions = decoded['predictions'] as List<dynamic>?;
    if (predictions == null || predictions.isEmpty) return null;
    final first = predictions.first as Map<String, dynamic>;
    final b64 = first['bytesBase64Encoded'] as String?;
    if (b64 == null || b64.isEmpty) return null;
    return 'data:image/jpeg;base64,$b64';
  }
}
