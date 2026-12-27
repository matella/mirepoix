import 'dart:convert';

import '../models/recipe.dart';

/// Offline recipe importer supporting:
/// 1) Mealie JSON exports (recipeIngredient / recipeInstructions)
/// 2) Schema.org Recipe JSON-LD
/// 3) Plain pasted text (title + ingredients + steps)
class RecipeImporter {
  static Recipe parse(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Paste a recipe JSON or text to import.');
    }

    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      return _parseJson(trimmed);
    }
    return _parsePlainText(trimmed);
  }

  static Recipe _parseJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    Map<String, dynamic>? map;
    if (decoded is Map<String, dynamic>) {
      if (decoded['@graph'] is List) {
        for (final node in decoded['@graph'] as List<dynamic>) {
          if (node is Map<String, dynamic> &&
              '${node['@type']}'.toLowerCase().contains('recipe')) {
            map = node;
            break;
          }
        }
      }
      map ??= decoded;
    } else if (decoded is List && decoded.isNotEmpty && decoded.first is Map<String, dynamic>) {
      map = decoded.first as Map<String, dynamic>;
    }
    if (map == null) {
      throw const FormatException('Unsupported JSON structure.');
    }

    final title = (map['name'] ?? map['title'] ?? 'Imported Recipe').toString().trim();
    final extractedTags = _extractCategories(map);
    final category = extractedTags.isNotEmpty ? extractedTags.first : 'Weeknight';
    final prep = _parseMinutes(map['prepTime']) ?? 15;
    final cook = _parseMinutes(map['performTime'] ?? map['cookTime']) ?? 20;
    final servings = _parseServings(map['recipeYield'] ?? map['servings']) ?? 4;

    final rawIngs = (map['recipeIngredient'] ?? map['ingredients']) as List<dynamic>? ?? const <dynamic>[];
    final ingredients = rawIngs.map((entry) {
      if (entry is String) return parseIngredientLine(entry);
      if (entry is Map<String, dynamic>) {
        final display = (entry['display'] ?? entry['note'] ?? entry['title'] ?? '').toString();
        if (display.trim().isNotEmpty) return parseIngredientLine(display);
      }
      return parseIngredientLine(entry.toString());
    }).where((i) => i.name.isNotEmpty).toList();

    final rawSteps = (map['recipeInstructions'] ?? map['steps']) as List<dynamic>? ?? const <dynamic>[];
    final steps = <RecipeStep>[];
    for (var i = 0; i < rawSteps.length; i++) {
      final entry = rawSteps[i];
      String text = '';
      String stepTitle = 'Step ${i + 1}';
      String stepImage = '';
      if (entry is String) {
        text = entry.trim();
      } else if (entry is Map<String, dynamic>) {
        text = (entry['text'] ?? entry['instruction'] ?? '').toString().trim();
        final name = (entry['name'] ?? entry['title'] ?? '').toString().trim();
        if (name.isNotEmpty) stepTitle = name;
        stepImage = _extractImageUrl(entry['image']);
      }
      if (text.isNotEmpty) {
        steps.add(
          RecipeStep(
            title: stepTitle,
            instruction: text,
            durationSeconds: _detectDurationSeconds(text),
            imageUrl: stepImage,
            visualMotif: inferStepMotif('$stepTitle $text'),
          ),
        );
      }
    }

    return Recipe(
      id: 'imp_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      category: category,
      tags: extractedTags.isEmpty ? <String>[category] : extractedTags,
      prepMinutes: prep,
      cookMinutes: cook,
      baseServings: servings,
      ingredients: ingredients,
      steps: steps.isEmpty
          ? const <RecipeStep>[
              RecipeStep(title: 'Prepare', instruction: 'Follow recipe notes.'),
            ]
          : steps,
      notes: (map['description'] ?? '').toString().trim(),
      sourceUrl: (map['orgURL'] ?? map['url'] ?? '').toString().trim(),
    );
  }

  static Recipe _parsePlainText(String text) {
    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) {
      throw const FormatException('Recipe text is empty.');
    }

    final title = lines.first.replaceFirst(RegExp(r'^#+\s*'), '');
    final ingredients = <IngredientItem>[];
    final steps = <RecipeStep>[];
    var mode = 'auto';

    for (final line in lines.skip(1)) {
      final lower = line.toLowerCase();
      if (lower.startsWith('ingredient')) {
        mode = 'ingredients';
        continue;
      }
      if (lower.startsWith('method') ||
          lower.startsWith('step') ||
          lower.startsWith('instruction') ||
          lower.startsWith('direction')) {
        mode = 'steps';
        continue;
      }

      if (mode == 'steps' || RegExp(r'^\d+[\.\)]\s+').hasMatch(line)) {
        final cleaned = line.replaceFirst(RegExp(r'^\d+[\.\)]\s+'), '');
        steps.add(
          RecipeStep(
            title: 'Step ${steps.length + 1}',
            instruction: cleaned,
            durationSeconds: _detectDurationSeconds(cleaned),
            visualMotif: inferStepMotif(cleaned),
          ),
        );
      } else {
        final cleaned = line.replaceFirst(RegExp(r'^[-*•]\s*'), '');
        ingredients.add(parseIngredientLine(cleaned));
      }
    }

    return Recipe(
      id: 'txt_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      category: 'Weeknight',
      prepMinutes: 10,
      cookMinutes: 20,
      baseServings: 4,
      ingredients: ingredients,
      steps: steps.isEmpty
          ? const <RecipeStep>[
              RecipeStep(title: 'Cook', instruction: 'Combine ingredients and cook until done.'),
            ]
          : steps,
    );
  }

  static IngredientItem parseIngredientLine(String line) {
    final cleaned = line.trim();
    final match = RegExp(
      r'^(\d+(?:[\.,]\d+)?(?:\s*/\s*\d+)?)\s*(kg|g|mg|ml|cl|dl|l|tbsp|tsp|c\.\s*à\s*s\.|c\.\s*à\s*c\.|cup|cups|cloves?|leaves?|bunch|bunches|pcs|balls?|slices?|pinch|gousses?|feuilles?|tranches?)?\b\s*(.*)$',
      caseSensitive: false,
    ).firstMatch(cleaned);

    if (match != null && (match.group(3)?.trim().isNotEmpty ?? false)) {
      final qtyStr = match.group(1)!.replaceAll(',', '.');
      double? qty;
      if (qtyStr.contains('/')) {
        final parts = qtyStr.split('/');
        final a = double.tryParse(parts[0].trim());
        final b = double.tryParse(parts[1].trim());
        if (a != null && b != null && b != 0) qty = a / b;
      } else {
        qty = double.tryParse(qtyStr);
      }
      final unit = (match.group(2) ?? '').trim();
      final name = match
          .group(3)!
          .trim()
          .replaceFirst(RegExp(r"^(?:de\s+|du\s+|des\s+|d['’]\s*)", caseSensitive: false), '')
          .trim();
      return IngredientItem(
        name: _capitalize(name),
        canonicalKey: normalizeIngredientKey(name),
        quantity: qty,
        unit: unit,
        aisle: guessAisle(name),
      );
    }

    return IngredientItem(
      name: _capitalize(cleaned),
      canonicalKey: normalizeIngredientKey(cleaned),
      aisle: guessAisle(cleaned),
    );
  }

  static Aisle guessAisle(String name) {
    final lower = name.toLowerCase();
    if (RegExp(r'(tomato|tomate|sage|sauge|basil|basilic|garlic|ail|onion|oignon|lemon|citron|aubergine|eggplant|mushroom|champignon|herb|spinach|épinard|parsley|persil|shallot|échalote)').hasMatch(lower)) {
      return Aisle.produce;
    }
    if (RegExp(r'(butter|beurre|milk|lait|cream|crème|creme|cheese|fromage|parmigiano|parmesan|pecorino|ricotta|burrata|egg|œuf|oeuf|jaune|yogurt)').hasMatch(lower)) {
      return Aisle.dairy;
    }
    if (RegExp(r'(salmon|saumon|chicken|poulet|beef|boeuf|pork|porc|fish|poisson|shrimp|crevette|bacon|pancetta|guanciale|lardon)').hasMatch(lower)) {
      return Aisle.protein;
    }
    if (RegExp(r'(bread|pain|sourdough|levain|baguette|bun|brioche)').hasMatch(lower)) {
      return Aisle.bakery;
    }
    return Aisle.pantry;
  }

  static int? _detectDurationSeconds(String text) {
    final m = RegExp(r'(\d+)\s*(min|minute|minutes)\b', caseSensitive: false).firstMatch(text);
    if (m != null) {
      final mins = int.tryParse(m.group(1)!);
      if (mins != null && mins > 0) return mins * 60;
    }
    return null;
  }

  static List<String> _extractCategories(Map<String, dynamic> map) {
    final raw = map['recipeCategory'] ?? map['category'];
    final out = <String>[];
    if (raw is String && raw.trim().isNotEmpty) {
      out.addAll(raw.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty));
    } else if (raw is List) {
      for (final item in raw) {
        if (item is String && item.trim().isNotEmpty) {
          out.add(item.trim());
        } else if (item is Map && item['name'] != null) {
          final n = item['name'].toString().trim();
          if (n.isNotEmpty) out.add(n);
        }
      }
    }
    return out;
  }

  static int? _parseMinutes(dynamic raw) {
    if (raw is num) return raw.toInt();
    if (raw is String) {
      final iso = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?', caseSensitive: false).firstMatch(raw);
      if (iso != null) {
        final h = int.tryParse(iso.group(1) ?? '0') ?? 0;
        final m = int.tryParse(iso.group(2) ?? '0') ?? 0;
        if (h > 0 || m > 0) return h * 60 + m;
      }
      final digits = RegExp(r'\d+').firstMatch(raw);
      if (digits != null) return int.tryParse(digits.group(0)!);
    }
    return null;
  }

  static int? _parseServings(dynamic raw) {
    if (raw is num) return raw.toInt();
    if (raw is String) {
      final m = RegExp(r'\d+').firstMatch(raw);
      if (m != null) return int.tryParse(m.group(0)!);
    }
    return null;
  }

  static String _extractImageUrl(dynamic raw) {
    if (raw is String) return raw.trim();
    if (raw is List && raw.isNotEmpty) return _extractImageUrl(raw.first);
    if (raw is Map && raw['url'] is String) return (raw['url'] as String).trim();
    return '';
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
