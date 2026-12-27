enum Aisle {
  produce('Produce'),
  dairy('Dairy & Cheese'),
  pantry('Pantry & Dry'),
  protein('Meat & Fish'),
  bakery('Bakery'),
  other('Other');

  const Aisle(this.label);
  final String label;

  static Aisle fromString(String? value) {
    if (value == null) return Aisle.other;
    for (final a in Aisle.values) {
      if (a.name == value || a.label.toLowerCase() == value.toLowerCase()) {
        return a;
      }
    }
    return Aisle.other;
  }
}

class IngredientItem {
  const IngredientItem({
    required this.name,
    required this.canonicalKey,
    this.quantity,
    this.unit = '',
    this.aisle = Aisle.pantry,
    this.isStaple = false,
  });

  final String name;
  final String canonicalKey;
  final double? quantity;
  final String unit;
  final Aisle aisle;
  final bool isStaple;

  String formattedQuantity([double scale = 1.0]) {
    if (quantity == null) return unit.trim();
    final scaled = quantity! * scale;
    final numStr = _formatNumber(scaled);
    return unit.trim().isEmpty ? numStr : '$numStr ${unit.trim()}';
  }

  static String _formatNumber(double value) {
    final rounded = (value * 10).round() / 10;
    if ((rounded - rounded.roundToDouble()).abs() < 0.001) {
      return rounded.round().toString();
    }
    return rounded.toStringAsFixed(1);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'canonicalKey': canonicalKey,
        'quantity': quantity,
        'unit': unit,
        'aisle': aisle.name,
        'isStaple': isStaple,
      };

  factory IngredientItem.fromJson(Map<String, dynamic> json) {
    final rawQty = json['quantity'];
    return IngredientItem(
      name: (json['name'] as String? ?? '').trim(),
      canonicalKey: (json['canonicalKey'] as String? ??
              normalizeIngredientKey(json['name'] as String? ?? ''))
          .trim(),
      quantity: rawQty is num ? rawQty.toDouble() : null,
      unit: (json['unit'] as String? ?? '').trim(),
      aisle: Aisle.fromString(json['aisle'] as String?),
      isStaple: json['isStaple'] == true,
    );
  }
}

class RecipeStep {
  const RecipeStep({
    required this.title,
    required this.instruction,
    this.durationSeconds,
    this.timerLabel,
    this.ingredientsHint = '',
    this.imageUrl = '',
    this.visualMotif = 'plate',
  });

  final String title;
  final String instruction;
  final int? durationSeconds;
  final String? timerLabel;
  final String ingredientsHint;
  final String imageUrl;
  final String visualMotif;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'title': title,
        'instruction': instruction,
        'durationSeconds': durationSeconds,
        'timerLabel': timerLabel,
        'ingredientsHint': ingredientsHint,
        'imageUrl': imageUrl,
        'visualMotif': visualMotif,
      };

  factory RecipeStep.fromJson(Map<String, dynamic> json) {
    final instruction = (json['instruction'] as String? ?? '').trim();
    return RecipeStep(
      title: (json['title'] as String? ?? '').trim(),
      instruction: instruction,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
      timerLabel: json['timerLabel'] as String?,
      ingredientsHint: (json['ingredientsHint'] as String? ?? '').trim(),
      imageUrl: (json['imageUrl'] as String? ?? '').trim(),
      visualMotif: (json['visualMotif'] as String? ?? '').trim().isNotEmpty
          ? (json['visualMotif'] as String).trim()
          : inferStepMotif(instruction),
    );
  }
}

  /// Infers a clean culinary technique illustration motif from EN/FR/NL step text.
String inferStepMotif(String text) {
  final lower = text.toLowerCase();
  if (RegExp(r'(boil|simmer|water|pot|blanch|poach|bouillant|casserole|eau|koken)').hasMatch(lower)) {
    return 'boil';
  }
  if (RegExp(r'(skillet|pan|fry|saut|melt|brown|toast|sear|crisp|poêle|poele|revenir|dorer|fondre|bakken)').hasMatch(lower)) {
    return 'skillet';
  }
  if (RegExp(r'(roast|broil|blister|char|sheet|rôtir|rotir|griller|roosteren)').hasMatch(lower)) {
    return 'roast';
  }
  if (RegExp(r'(bake|oven|dutch oven|tart|tin|loaf|four|enfourner)').hasMatch(lower)) {
    return 'bake';
  }
  if (RegExp(r'(whisk|mix|fold|knead|autolyse|dough|beat|stir|batter|fouetter|mélanger|melanger|pétrir|battre|mengen|kloppen)').hasMatch(lower)) {
    return 'mix';
  }
  if (RegExp(r'(chop|slice|dice|score|halve|peel|mince|grate|couper|hacher|trancher|émincer|râper|snijden)').hasMatch(lower)) {
    return 'prep';
  }
  return 'plate';
}

class PantryStockItem {
  const PantryStockItem({
    required this.name,
    required this.canonicalKey,
    this.aisle = Aisle.pantry,
    this.lowStock = false,
  });

  final String name;
  final String canonicalKey;
  final Aisle aisle;
  final bool lowStock;

  PantryStockItem copyWith({
    String? name,
    Aisle? aisle,
    bool? lowStock,
  }) {
    return PantryStockItem(
      name: name ?? this.name,
      canonicalKey: canonicalKey,
      aisle: aisle ?? this.aisle,
      lowStock: lowStock ?? this.lowStock,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'canonicalKey': canonicalKey,
        'aisle': aisle.name,
        'lowStock': lowStock,
      };

  factory PantryStockItem.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] as String? ?? '').trim();
    return PantryStockItem(
      name: name,
      canonicalKey: (json['canonicalKey'] as String? ??
              normalizeIngredientKey(name))
          .trim(),
      aisle: Aisle.fromString(json['aisle'] as String?),
      lowStock: json['lowStock'] == true,
    );
  }
}

class Recipe {
  const Recipe({
    required this.id,
    required this.title,
    required this.category,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.baseServings,
    required this.ingredients,
    required this.steps,
    this.tags = const <String>[],
    this.notes = '',
    this.sourceUrl = '',
    this.imageUrl = '',
    this.bookmarked = false,
    this.accentHex = 0xFFD8B89C,
    this.motif = 'plate',
  });

  final String id;
  final String title;
  final String category;
  final int prepMinutes;
  final int cookMinutes;
  final int baseServings;
  final List<IngredientItem> ingredients;
  final List<RecipeStep> steps;
  final List<String> tags;
  final String notes;
  final String sourceUrl;
  final String imageUrl;
  final bool bookmarked;
  final int accentHex;
  final String motif;

  int get totalMinutes => prepMinutes + cookMinutes;

  /// All effective tags including category and automatic smart badges.
  Set<String> get effectiveTags {
    final set = <String>{
      if (category.trim().isNotEmpty) category.trim(),
      ...tags.map((t) => t.trim()).where((t) => t.isNotEmpty),
    };
    if (totalMinutes <= 25) set.add('Quick ≤ 25m');
    if (ingredients.where((i) => !i.isStaple).length <= 4) {
      set.add('Minimal');
    }
    return set;
  }

  String get formattedDuration {
    final total = totalMinutes;
    if (total < 60) return '$total min';
    final hours = total ~/ 60;
    final mins = total % 60;
    return mins == 0 ? '$hours hr' : '${hours}h ${mins}m';
  }

  Recipe copyWith({
    String? title,
    String? category,
    int? prepMinutes,
    int? cookMinutes,
    int? baseServings,
    List<IngredientItem>? ingredients,
    List<RecipeStep>? steps,
    List<String>? tags,
    String? notes,
    String? sourceUrl,
    String? imageUrl,
    bool? bookmarked,
    int? accentHex,
    String? motif,
  }) {
    return Recipe(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      cookMinutes: cookMinutes ?? this.cookMinutes,
      baseServings: baseServings ?? this.baseServings,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      tags: tags ?? this.tags,
      notes: notes ?? this.notes,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      bookmarked: bookmarked ?? this.bookmarked,
      accentHex: accentHex ?? this.accentHex,
      motif: motif ?? this.motif,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'category': category,
        'prepMinutes': prepMinutes,
        'cookMinutes': cookMinutes,
        'baseServings': baseServings,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
        'steps': steps.map((e) => e.toJson()).toList(),
        'tags': tags,
        'notes': notes,
        'sourceUrl': sourceUrl,
        'imageUrl': imageUrl,
        'bookmarked': bookmarked,
        'accentHex': accentHex,
        'motif': motif,
      };

  factory Recipe.fromJson(Map<String, dynamic> json) {
    final cat = (json['category'] as String? ?? 'Weeknight').trim();
    final rawTags = (json['tags'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<String>()
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    return Recipe(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: (json['title'] as String? ?? 'Untitled Recipe').trim(),
      category: cat,
      prepMinutes: (json['prepMinutes'] as num?)?.toInt() ?? 10,
      cookMinutes: (json['cookMinutes'] as num?)?.toInt() ?? 20,
      baseServings: ((json['baseServings'] as num?)?.toInt() ?? 4).clamp(1, 32),
      ingredients: (json['ingredients'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(IngredientItem.fromJson)
          .toList(),
      steps: (json['steps'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(RecipeStep.fromJson)
          .toList(),
      tags: rawTags.isEmpty ? <String>[cat] : rawTags,
      notes: (json['notes'] as String? ?? '').trim(),
      sourceUrl: (json['sourceUrl'] as String? ?? '').trim(),
      imageUrl: (json['imageUrl'] as String? ?? '').trim(),
      bookmarked: json['bookmarked'] == true,
      accentHex: (json['accentHex'] as num?)?.toInt() ?? 0xFFD8B89C,
      motif: json['motif'] as String? ?? 'plate',
    );
  }
}

class GroceryItem {
  const GroceryItem({
    required this.id,
    required this.name,
    required this.canonicalKey,
    this.quantity,
    this.unit = '',
    this.aisle = Aisle.other,
    this.checked = false,
    this.sources = const <String>[],
  });

  final String id;
  final String name;
  final String canonicalKey;
  final double? quantity;
  final String unit;
  final Aisle aisle;
  final bool checked;
  final List<String> sources;

  String get quantityLabel {
    if (quantity == null) return unit.trim();
    final numStr = IngredientItem._formatNumber(quantity!);
    return unit.trim().isEmpty ? numStr : '$numStr ${unit.trim()}';
  }

  GroceryItem copyWith({
    String? name,
    double? quantity,
    String? unit,
    Aisle? aisle,
    bool? checked,
    List<String>? sources,
  }) {
    return GroceryItem(
      id: id,
      name: name ?? this.name,
      canonicalKey: canonicalKey,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      aisle: aisle ?? this.aisle,
      checked: checked ?? this.checked,
      sources: sources ?? this.sources,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'canonicalKey': canonicalKey,
        'quantity': quantity,
        'unit': unit,
        'aisle': aisle.name,
        'checked': checked,
        'sources': sources,
      };

  factory GroceryItem.fromJson(Map<String, dynamic> json) {
    final rawQty = json['quantity'];
    return GroceryItem(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: (json['name'] as String? ?? '').trim(),
      canonicalKey: (json['canonicalKey'] as String? ??
              normalizeIngredientKey(json['name'] as String? ?? ''))
          .trim(),
      quantity: rawQty is num ? rawQty.toDouble() : null,
      unit: (json['unit'] as String? ?? '').trim(),
      aisle: Aisle.fromString(json['aisle'] as String?),
      checked: json['checked'] == true,
      sources: (json['sources'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<String>()
          .toList(),
    );
  }
}

/// Normalizes ingredient text to a canonical matching key so "Unsalted butter"
/// matches "butter", "Fresh sage leaves" matches "fresh sage", etc.
String normalizeIngredientKey(String raw) {
  var s = raw.toLowerCase().trim();
  // Strip prep notes after commas or parentheses.
  s = s.split(',').first.replaceAll(RegExp(r'\([^)]*\)'), '').trim();
  // Remove common kitchen qualifiers that should not block pantry matches.
  const qualifiers = <String>[
    'unsalted ',
    'salted ',
    'extra-virgin ',
    'extra virgin ',
    'finely grated ',
    'freshly grated ',
    'freshly cracked ',
    'grated ',
    'chopped ',
    'diced ',
    'minced ',
    'sliced ',
    'whole ',
    'large ',
    'medium ',
    'small ',
    'ripe ',
    'organic ',
  ];
  for (final q in qualifiers) {
    if (s.startsWith(q)) {
      s = s.substring(q.length).trim();
    }
  }
  s = s.replaceAll(RegExp(r'[^a-z0-9\s-]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  // Basic plural normalization.
  if (s.endsWith('ies') && s.length > 4) {
    s = '${s.substring(0, s.length - 3)}y';
  } else if (s.endsWith('es') &&
      (s.endsWith('tomatoes') || s.endsWith('potatoes') || s.endsWith('leaves'))) {
    if (s.endsWith('leaves')) {
      s = s.substring(0, s.length - 6).trim();
    } else {
      s = s.substring(0, s.length - 2);
    }
  } else if (s.endsWith('s') && !s.endsWith('ss') && s.length > 3) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}
