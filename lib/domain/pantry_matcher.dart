import '../models/recipe.dart';

class PantryMatchResult {
  const PantryMatchResult({
    required this.recipe,
    required this.matchedCount,
    required this.totalCount,
    required this.missingIngredients,
  });

  final Recipe recipe;
  final int matchedCount;
  final int totalCount;
  final List<IngredientItem> missingIngredients;

  bool get isReadyNow => missingIngredients.isEmpty && totalCount > 0;
  int get missingCount => missingIngredients.length;
  double get coverage => totalCount == 0 ? 0 : matchedCount / totalCount;
}

/// Evaluates every recipe against the user's current pantry stock and splits
/// results into Ready-to-Cook-Now (100% match) and Almost-There completions.
class PantryMatcher {
  static List<PantryMatchResult> matchRecipes({
    required List<Recipe> recipes,
    required Iterable<String> pantryItems,
    bool assumeBasicStaples = true,
  }) {
    final normalizedPantry = pantryItems
        .map(normalizeIngredientKey)
        .where((k) => k.isNotEmpty)
        .toSet();

    final results = <PantryMatchResult>[];
    for (final recipe in recipes) {
      final missing = <IngredientItem>[];
      var matched = 0;

      for (final ing in recipe.ingredients) {
        final key = ing.canonicalKey.isNotEmpty
            ? ing.canonicalKey
            : normalizeIngredientKey(ing.name);
        final hasIt = (assumeBasicStaples && ing.isStaple) ||
            _hasIngredient(key, normalizedPantry);
        if (hasIt) {
          matched++;
        } else {
          missing.add(ing);
        }
      }

      results.add(
        PantryMatchResult(
          recipe: recipe,
          matchedCount: matched,
          totalCount: recipe.ingredients.length,
          missingIngredients: missing,
        ),
      );
    }

    results.sort((a, b) {
      // Ready-to-cook first, then fewest missing items, then highest coverage.
      if (a.isReadyNow != b.isReadyNow) {
        return a.isReadyNow ? -1 : 1;
      }
      final byMissing = a.missingCount.compareTo(b.missingCount);
      if (byMissing != 0) return byMissing;
      final byCoverage = b.coverage.compareTo(a.coverage);
      if (byCoverage != 0) return byCoverage;
      return a.recipe.totalMinutes.compareTo(b.recipe.totalMinutes);
    });

    return results;
  }

  static bool _hasIngredient(String recipeKey, Set<String> pantryKeys) {
    if (pantryKeys.contains(recipeKey)) return true;
    for (final owned in pantryKeys) {
      if (owned.length >= 4 &&
          (recipeKey.contains(owned) || owned.contains(recipeKey))) {
        return true;
      }
    }
    return false;
  }
}
