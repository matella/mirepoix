import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../models/recipe.dart';
import 'recipe_importer.dart';

/// Online discovery & URL recipe scraper (zero API keys, saves 100% offline):
/// - Searches TheMealDB public API (CORS-safe on Android, iOS, and Web)
/// - Scrapes Schema.org Recipe JSON-LD from any recipe webpage URL
class OnlineRecipeService {
  OnlineRecipeService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<Recipe>> searchOnline(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const <Recipe>[];

    final uri = Uri.https(
      'www.themealdb.com',
      '/api/json/v1/1/search.php',
      <String, String>{'s': trimmed},
    );
    final res = await _client
        .get(uri, headers: const <String, String>{'Accept': 'application/json'})
        .timeout(const Duration(seconds: 12));

    if (res.statusCode != 200) {
      throw Exception('Search failed (HTTP ${res.statusCode}).');
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final meals = decoded['meals'] as List<dynamic>?;
    if (meals == null) return const <Recipe>[];

    return meals
        .whereType<Map<String, dynamic>>()
        .map(parseMealDbEntry)
        .toList();
  }

  /// Fetches a webpage URL and extracts its embedded Schema.org Recipe JSON-LD.
  Future<Recipe> importFromUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      throw const FormatException('Enter a valid http(s) recipe URL.');
    }

    http.Response? res;
    if (!kIsWeb) {
      // Native Android/iOS: fetch the recipe page directly first.
      try {
        final direct = await _client.get(
          uri,
          headers: const <String, String>{
            'Accept': 'text/html,application/xhtml+xml,application/json',
            'User-Agent': 'MirepoixCookbook/1.0',
          },
        ).timeout(const Duration(seconds: 15));
        if (direct.statusCode >= 200 && direct.statusCode < 300) {
          res = direct;
        }
      } catch (_) {
        // Fall through to CORS/reader relay below.
      }
    }

    if (res == null) {
      // Verified CORS-enabled HTML reader relay (works on Web & as fallback on mobile).
      try {
        final jinaUri = Uri.parse('https://r.jina.ai/${uri.toString()}');
        final jinaRes = await _client.get(
          jinaUri,
          headers: const <String, String>{'X-Return-Format': 'html'},
        ).timeout(const Duration(seconds: 18));
        if (jinaRes.statusCode >= 200 && jinaRes.statusCode < 300) {
          res = jinaRes;
        }
      } catch (_) {
        // Try secondary CORS relay below.
      }
    }

    if (res == null) {
      final proxyUri = Uri.https(
        'api.allorigins.win',
        '/raw',
        <String, String>{'url': uri.toString()},
      );
      res = await _client.get(proxyUri).timeout(const Duration(seconds: 15));
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Could not load recipe page (HTTP ${res.statusCode}).');
    }

    return parseHtmlRecipe(res.body, sourceUrl: uri.toString());
  }

  /// Extracts a Recipe from raw HTML containing `<script type="application/ld+json">`.
  static Recipe parseHtmlRecipe(String html, {String sourceUrl = ''}) {
    final matches = RegExp(
      r'''<script[^>]*type=["']application/ld\+json["'][^>]*>([\s\S]*?)</script>''',
      caseSensitive: false,
    ).allMatches(html);

    for (final m in matches) {
      final rawJson = m.group(1)?.trim();
      if (rawJson == null || rawJson.isEmpty) continue;
      final recipeNode = _findRecipeJsonNode(rawJson);
      if (recipeNode != null) {
        final parsed = RecipeImporter.parse(jsonEncode(recipeNode));
        final imageUrl = _extractImageUrl(recipeNode['image']);
        return parsed.copyWith(
          sourceUrl: parsed.sourceUrl.isNotEmpty ? parsed.sourceUrl : sourceUrl,
          imageUrl: imageUrl,
        );
      }
    }

    throw const FormatException(
      'No structured recipe data found on that page. Try pasting the recipe text directly.',
    );
  }

  static Map<String, dynamic>? _findRecipeJsonNode(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      return _walkForRecipe(decoded);
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic>? _walkForRecipe(dynamic node) {
    if (node is Map<String, dynamic>) {
      final type = node['@type'];
      final isRecipe = (type is String && type.toLowerCase() == 'recipe') ||
          (type is List && type.any((t) => '$t'.toLowerCase() == 'recipe'));
      if (isRecipe) return node;
      if (node['@graph'] is List) {
        final found = _walkForRecipe(node['@graph']);
        if (found != null) return found;
      }
    } else if (node is List) {
      for (final item in node) {
        final found = _walkForRecipe(item);
        if (found != null) return found;
      }
    }
    return null;
  }

  static String _extractImageUrl(dynamic raw) {
    if (raw is String) return raw.trim();
    if (raw is List && raw.isNotEmpty) return _extractImageUrl(raw.first);
    if (raw is Map && raw['url'] is String) return (raw['url'] as String).trim();
    return '';
  }

  static Recipe parseMealDbEntry(Map<String, dynamic> meal) {
    final id = 'mealdb_${meal['idMeal'] ?? DateTime.now().microsecondsSinceEpoch}';
    final title = (meal['strMeal'] ?? 'Online Recipe').toString().trim();
    final category = (meal['strCategory'] ?? 'Weeknight').toString().trim();
    final area = (meal['strArea'] ?? '').toString().trim();
    final thumb = (meal['strMealThumb'] ?? '').toString().trim();
    final source = (meal['strSource'] ?? '').toString().trim();

    final ingredients = <IngredientItem>[];
    for (var i = 1; i <= 20; i++) {
      final rawName = (meal['strIngredient$i'] ?? '').toString().trim();
      if (rawName.isEmpty) continue;
      final rawMeasure = (meal['strMeasure$i'] ?? '').toString().trim();
      final combined = rawMeasure.isEmpty ? rawName : '$rawMeasure $rawName';
      ingredients.add(RecipeImporter.parseIngredientLine(combined));
    }

    final rawInstructions = (meal['strInstructions'] ?? '').toString().trim();
    final paragraphs = rawInstructions
        .split(RegExp(r'\r?\n+'))
        .map((p) => p.replaceFirst(RegExp(r'^(?:STEP\s*)?\d+[\.\):]?\s*', caseSensitive: false), '').trim())
        .where((p) => p.length > 3)
        .toList();

    final steps = <RecipeStep>[];
    for (var i = 0; i < paragraphs.length; i++) {
      final text = paragraphs[i];
      final timerMatch = RegExp(r'(\d+)\s*(min|minute|minutes)\b', caseSensitive: false)
          .firstMatch(text);
      final mins = timerMatch != null ? int.tryParse(timerMatch.group(1)!) : null;
      steps.add(
        RecipeStep(
          title: 'Step ${i + 1}',
          instruction: text,
          durationSeconds: (mins != null && mins > 0) ? mins * 60 : null,
          timerLabel: (mins != null && mins > 0) ? 'Step ${i + 1}' : null,
          visualMotif: inferStepMotif(text),
        ),
      );
    }

    return Recipe(
      id: id,
      title: title,
      category: category.isEmpty ? 'Weeknight' : category,
      prepMinutes: 15,
      cookMinutes: 25,
      baseServings: 4,
      ingredients: ingredients,
      steps: steps.isEmpty
          ? const <RecipeStep>[
              RecipeStep(title: 'Prepare', instruction: 'Follow recipe steps.'),
            ]
          : steps,
      notes: area.isEmpty ? 'Imported from online search.' : '$area cuisine · Saved offline.',
      sourceUrl: source,
      imageUrl: thumb,
      accentHex: 0xFFD9C3A8,
      motif: 'plate',
    );
  }
}
