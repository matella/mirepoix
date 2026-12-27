import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed_recipes.dart';
import '../domain/grocery_merger.dart';
import '../domain/pantry_matcher.dart';
import '../domain/recipe_importer.dart';
import '../l10n/mirepoix_strings.dart';
import '../models/recipe.dart';

/// Offline-first local state store persisted in SharedPreferences.
class CookbookStore extends ChangeNotifier {
  CookbookStore([this._prefs]);

  static const String _storageKey = 'mirepoix_cookbook_state_v1';
  static const String _apiKeyPref = 'mirepoix_gemini_api_key';

  SharedPreferences? _prefs;
  bool _loaded = false;

  List<Recipe> _recipes = buildSeedRecipes();
  List<PantryStockItem> _pantryStock = List<PantryStockItem>.from(kDefaultPantryStock);
  List<GroceryItem> _groceries = <GroceryItem>[];
  Map<String, String> _mealPlan = <String, String>{
    'Mon': 'roasted-tomato-burrata-rigatoni',
    'Wed': 'brown-butter-sage-gnocchi',
    'Fri': 'cacio-e-pepe',
  };
  String _tonightRecipeId = 'roasted-tomato-burrata-rigatoni';
  ThemeMode _themeMode = ThemeMode.system;
  AppLocale _locale = AppLocale.en;
  String _geminiApiKey = '';

  bool get loaded => _loaded;
  List<Recipe> get recipes => List<Recipe>.unmodifiable(_recipes);
  List<PantryStockItem> get pantryStock => List<PantryStockItem>.unmodifiable(_pantryStock);
  List<String> get pantryItems => _pantryStock.map((p) => p.name).toList();
  List<GroceryItem> get groceries => List<GroceryItem>.unmodifiable(_groceries);
  Map<String, String> get mealPlan => Map<String, String>.unmodifiable(_mealPlan);
  ThemeMode get themeMode => _themeMode;
  AppLocale get locale => _locale;
  MirepoixStrings get strings => MirepoixStrings(_locale);
  String get geminiApiKey => _geminiApiKey;

  int get uncheckedGroceryCount => _groceries.where((g) => !g.checked).length;

  Recipe? recipeById(String? id) {
    if (id == null) return null;
    for (final r in _recipes) {
      if (r.id == id) return r;
    }
    return null;
  }

  Recipe? get tonightRecipe =>
      recipeById(_tonightRecipeId) ?? (_recipes.isNotEmpty ? _recipes.first : null);

  /// Smart collections + user tags for easy one-tap library filtering.
  List<String> get categories {
    final set = <String>{'All', 'Ready Now', 'Quick ≤ 25m', 'Saved'};
    for (final r in _recipes) {
      for (final tag in r.effectiveTags) {
        set.add(tag);
      }
    }
    return set.toList();
  }

  List<PantryMatchResult> get pantryMatches => PantryMatcher.matchRecipes(
        recipes: _recipes,
        pantryItems: pantryItems,
      );

  Set<String> get readyRecipeIds => pantryMatches
      .where((m) => m.isReadyNow)
      .map((m) => m.recipe.id)
      .toSet();

  Map<Aisle, List<PantryStockItem>> get pantryGroupedByAisle {
    final map = <Aisle, List<PantryStockItem>>{};
    for (final aisle in Aisle.values) {
      final group = _pantryStock.where((i) => i.aisle == aisle).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (group.isNotEmpty) map[aisle] = group;
    }
    return map;
  }

  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    _geminiApiKey = _prefs!.getString(_apiKeyPref) ?? '';
    final raw = _prefs!.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final rawRecipes = json['recipes'] as List<dynamic>?;
        if (rawRecipes != null && rawRecipes.isNotEmpty) {
          _recipes = rawRecipes
              .whereType<Map<String, dynamic>>()
              .map(Recipe.fromJson)
              .toList();
        }
        final rawStock = json['pantryStock'] as List<dynamic>?;
        if (rawStock != null) {
          _pantryStock = rawStock
              .whereType<Map<String, dynamic>>()
              .map(PantryStockItem.fromJson)
              .toList();
        } else {
          final rawLegacyPantry = json['pantryItems'] as List<dynamic>?;
          if (rawLegacyPantry != null) {
            _pantryStock = rawLegacyPantry
                .whereType<String>()
                .map(
                  (name) => PantryStockItem(
                    name: name,
                    canonicalKey: normalizeIngredientKey(name),
                    aisle: RecipeImporter.guessAisle(name),
                  ),
                )
                .toList();
          }
        }
        final rawGroceries = json['groceries'] as List<dynamic>?;
        if (rawGroceries != null) {
          _groceries = rawGroceries
              .whereType<Map<String, dynamic>>()
              .map(GroceryItem.fromJson)
              .toList();
        }
        final rawPlan = json['mealPlan'] as Map<String, dynamic>?;
        if (rawPlan != null) {
          _mealPlan = rawPlan.map((k, v) => MapEntry(k, v.toString()));
        }
        final rawTonight = json['tonightRecipeId'] as String?;
        if (rawTonight != null && rawTonight.isNotEmpty) {
          _tonightRecipeId = rawTonight;
        }
        final rawTheme = json['themeMode'] as String?;
        _themeMode = switch (rawTheme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        _locale = AppLocale.fromCode(json['locale'] as String?);
      } catch (_) {
        // Keep seeded defaults if persisted blob is corrupted.
      }
    } else {
      _groceries = _buildGroceriesFromMealPlan();
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final payload = jsonEncode(<String, dynamic>{
      'recipes': _recipes.map((r) => r.toJson()).toList(),
      'pantryStock': _pantryStock.map((p) => p.toJson()).toList(),
      'groceries': _groceries.map((g) => g.toJson()).toList(),
      'mealPlan': _mealPlan,
      'tonightRecipeId': _tonightRecipeId,
      'themeMode': _themeMode.name,
      'locale': _locale.name,
    });
    await prefs.setString(_storageKey, payload);
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    _persist();
  }

  void setLocale(AppLocale locale) {
    if (_locale == locale) return;
    _locale = locale;
    notifyListeners();
    _persist();
  }

  Future<void> setGeminiApiKey(String apiKey) async {
    _geminiApiKey = apiKey.trim();
    notifyListeners();
    if (_prefs != null) {
      if (_geminiApiKey.isEmpty) {
        await _prefs!.remove(_apiKeyPref);
      } else {
        await _prefs!.setString(_apiKeyPref, _geminiApiKey);
      }
    }
  }

  void toggleBookmark(String recipeId) {
    _recipes = _recipes
        .map((r) => r.id == recipeId ? r.copyWith(bookmarked: !r.bookmarked) : r)
        .toList();
    notifyListeners();
    _persist();
  }

  void addRecipe(Recipe recipe) {
    _recipes = <Recipe>[recipe, ..._recipes];
    notifyListeners();
    _persist();
  }

  void updateRecipe(Recipe updated) {
    final exists = _recipes.any((r) => r.id == updated.id);
    if (exists) {
      _recipes = _recipes.map((r) => r.id == updated.id ? updated : r).toList();
    } else {
      _recipes = <Recipe>[updated, ..._recipes];
    }
    notifyListeners();
    _persist();
  }

  void deleteRecipe(String recipeId) {
    _recipes = _recipes.where((r) => r.id != recipeId).toList();
    _mealPlan.removeWhere((_, v) => v == recipeId);
    if (_tonightRecipeId == recipeId && _recipes.isNotEmpty) {
      _tonightRecipeId = _recipes.first.id;
    }
    notifyListeners();
    _persist();
  }

  void setTonightRecipe(String recipeId) {
    _tonightRecipeId = recipeId;
    notifyListeners();
    _persist();
  }

  void assignMealPlan(String day, String? recipeId) {
    if (recipeId == null) {
      _mealPlan.remove(day);
    } else {
      _mealPlan[day] = recipeId;
      _tonightRecipeId = recipeId;
    }
    notifyListeners();
    _persist();
  }

  List<GroceryItem> _buildGroceriesFromMealPlan() {
    var list = <GroceryItem>[];
    for (final recipeId in _mealPlan.values) {
      final recipe = recipeById(recipeId);
      if (recipe == null) continue;
      list = GroceryMerger.mergeIngredients(
        existing: list,
        additions: recipe.ingredients.where((i) => !i.isStaple).toList(),
        sourceLabel: recipe.title,
      );
    }
    return list;
  }

  int generateGroceriesFromMealPlan({bool replaceExisting = false}) {
    var base = replaceExisting ? <GroceryItem>[] : List<GroceryItem>.from(_groceries);
    var addedRecipes = 0;
    for (final recipeId in _mealPlan.values) {
      final recipe = recipeById(recipeId);
      if (recipe == null) continue;
      addedRecipes++;
      base = GroceryMerger.mergeIngredients(
        existing: base,
        additions: recipe.ingredients.where((i) => !i.isStaple).toList(),
        sourceLabel: recipe.title,
      );
    }
    _groceries = base;
    notifyListeners();
    _persist();
    return addedRecipes;
  }

  void addIngredientsToGroceries({
    required List<IngredientItem> ingredients,
    required String sourceLabel,
    double scale = 1.0,
  }) {
    _groceries = GroceryMerger.mergeIngredients(
      existing: _groceries,
      additions: ingredients,
      sourceLabel: sourceLabel,
      scale: scale,
    );
    notifyListeners();
    _persist();
  }

  void addCustomGroceryItem(String name, {Aisle aisle = Aisle.other}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    addIngredientsToGroceries(
      ingredients: <IngredientItem>[
        IngredientItem(
          name: trimmed,
          canonicalKey: normalizeIngredientKey(trimmed),
          aisle: aisle,
        ),
      ],
      sourceLabel: 'Quick add',
    );
  }

  void toggleGroceryChecked(String id) {
    _groceries = _groceries
        .map((g) => g.id == id ? g.copyWith(checked: !g.checked) : g)
        .toList();
    notifyListeners();
    _persist();
  }

  void clearCheckedGroceries() {
    _groceries = _groceries.where((g) => !g.checked).toList();
    notifyListeners();
    _persist();
  }

  /// Moves all checked (purchased) grocery items directly into Pantry stock
  /// and removes them from the shopping list — closing the Shop -> Cook loop.
  int moveCheckedGroceriesToPantry() {
    final bought = _groceries.where((g) => g.checked).toList();
    if (bought.isEmpty) return 0;

    final updatedStock = List<PantryStockItem>.from(_pantryStock);
    for (final item in bought) {
      final idx = updatedStock.indexWhere((p) => p.canonicalKey == item.canonicalKey);
      if (idx >= 0) {
        updatedStock[idx] = updatedStock[idx].copyWith(lowStock: false);
      } else {
        updatedStock.insert(
          0,
          PantryStockItem(
            name: item.name,
            canonicalKey: item.canonicalKey,
            aisle: item.aisle,
            lowStock: false,
          ),
        );
      }
    }

    _pantryStock = updatedStock;
    _groceries = _groceries.where((g) => !g.checked).toList();
    notifyListeners();
    _persist();
    return bought.length;
  }

  void togglePantryItem(String item, {Aisle? aisle}) {
    final key = normalizeIngredientKey(item);
    final idx = _pantryStock.indexWhere((p) => p.canonicalKey == key);
    if (idx >= 0) {
      _pantryStock = List<PantryStockItem>.from(_pantryStock)..removeAt(idx);
    } else {
      _pantryStock = <PantryStockItem>[
        PantryStockItem(
          name: item.trim(),
          canonicalKey: key,
          aisle: aisle ?? RecipeImporter.guessAisle(item),
        ),
        ..._pantryStock,
      ];
    }
    notifyListeners();
    _persist();
  }

  void addPantryItem(String item, {Aisle? aisle}) {
    final trimmed = item.trim();
    if (trimmed.isEmpty) return;
    final key = normalizeIngredientKey(trimmed);
    if (_pantryStock.any((p) => p.canonicalKey == key)) return;
    _pantryStock = <PantryStockItem>[
      PantryStockItem(
        name: trimmed,
        canonicalKey: key,
        aisle: aisle ?? RecipeImporter.guessAisle(trimmed),
      ),
      ..._pantryStock,
    ];
    notifyListeners();
    _persist();
  }

  void togglePantryLowStock(String canonicalKey) {
    final idx = _pantryStock.indexWhere((p) => p.canonicalKey == canonicalKey);
    if (idx < 0) return;
    final current = _pantryStock[idx];
    final nextLow = !current.lowStock;
    _pantryStock = List<PantryStockItem>.from(_pantryStock)
      ..[idx] = current.copyWith(lowStock: nextLow);

    if (nextLow) {
      // Automatically queue running-low item into Groceries!
      _groceries = GroceryMerger.mergeIngredients(
        existing: _groceries,
        additions: <IngredientItem>[
          IngredientItem(
            name: current.name,
            canonicalKey: current.canonicalKey,
            aisle: current.aisle,
          ),
        ],
        sourceLabel: 'Restock pantry',
      );
    }
    notifyListeners();
    _persist();
  }

  int restockBasicStaples() {
    var added = 0;
    final updated = List<PantryStockItem>.from(_pantryStock);
    for (final staple in kKitchenStaplesPack) {
      if (!updated.any((p) => p.canonicalKey == staple.canonicalKey)) {
        updated.add(staple);
        added++;
      }
    }
    if (added > 0) {
      _pantryStock = updated;
      notifyListeners();
      _persist();
    }
    return added;
  }

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'app': 'Mirepoix',
      'exportedAt': DateTime.now().toIso8601String(),
      'recipes': _recipes.map((r) => r.toJson()).toList(),
      'pantryStock': _pantryStock.map((p) => p.toJson()).toList(),
    });
  }
}
