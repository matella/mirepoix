import '../models/recipe.dart';

/// Smart merges ingredients into an existing grocery list, combining quantities
/// when canonical keys and compatible units match, and recording source recipes.
class GroceryMerger {
  static List<GroceryItem> mergeIngredients({
    required List<GroceryItem> existing,
    required List<IngredientItem> additions,
    required String sourceLabel,
    double scale = 1.0,
  }) {
    final result = List<GroceryItem>.from(existing);

    for (final ing in additions) {
      final key = ing.canonicalKey.isNotEmpty
          ? ing.canonicalKey
          : normalizeIngredientKey(ing.name);
      final unitNorm = ing.unit.trim().toLowerCase();
      final scaledQty = ing.quantity == null ? null : ing.quantity! * scale;

      final matchIdx = result.indexWhere(
        (item) =>
            !item.checked &&
            item.canonicalKey == key &&
            item.unit.trim().toLowerCase() == unitNorm,
      );

      if (matchIdx >= 0) {
        final current = result[matchIdx];
        final mergedQty = (current.quantity != null && scaledQty != null)
            ? current.quantity! + scaledQty
            : (current.quantity ?? scaledQty);
        final updatedSources = <String>{...current.sources, sourceLabel}.toList();
        result[matchIdx] = current.copyWith(
          quantity: mergedQty,
          sources: updatedSources,
        );
      } else {
        result.add(
          GroceryItem(
            id: '${key}_${unitNorm}_${result.length}_${DateTime.now().microsecondsSinceEpoch}',
            name: ing.name,
            canonicalKey: key,
            quantity: scaledQty,
            unit: ing.unit.trim(),
            aisle: ing.aisle,
            checked: false,
            sources: sourceLabel.isEmpty ? const <String>[] : <String>[sourceLabel],
          ),
        );
      }
    }

    return result;
  }

  /// Groups grocery items by supermarket aisle in display order.
  static Map<Aisle, List<GroceryItem>> groupByAisle(List<GroceryItem> items) {
    final map = <Aisle, List<GroceryItem>>{};
    for (final aisle in Aisle.values) {
      final group = items.where((i) => i.aisle == aisle).toList();
      if (group.isNotEmpty) {
        // Keep unchecked items above checked items inside each aisle.
        group.sort((a, b) {
          if (a.checked != b.checked) return a.checked ? 1 : -1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
        map[aisle] = group;
      }
    }
    return map;
  }
}
