import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed_recipes.dart';
import '../domain/grocery_merger.dart';
import '../domain/pantry_matcher.dart';
import '../models/recipe.dart';

/// Offline-first local state store persisted in SharedPreferences.
class CookbookStore extends ChangeNotifier {
  CookbookStore([this._prefs]);

  static const String _storageKey = 'mirepoix_cookbook_state_v1';

  SharedPreferences? _prefs;
  bool _loaded = false;

  List<Recipe> _recipes = buildSeedRecipes();
  List<String> _pantryItems = List<String>.from(kDefaultPantryItems);
  List<GroceryItem> _groceries = <GroceryItem>[];
  Map<String, String> _mealPlan = <String, String>{
    'Mon': 'roasted-tomato-burrata-rigatoni',
    'Wed': 'brown-butter-sage-gnocchi',
    'Fri': 'cacio-e-pepe',
  };
  String _tonightRecipeId = 'roasted-tomato-burrata-rigatoni';
  ThemeMode _themeMode = ThemeMode.system;

  bool get loaded => _loaded;
  List<Recipe> get recipes => List<Recipe>.unmodifiable(_recipes);
  List<String> get pantryItems => List<String>.unmodifiable(_pantryItems);
  List<GroceryItem> get groceries => List<GroceryItem>.unmodifiable(_groceries);
  Map<String, String> get mealPlan => Map<String, String>.unmodifiable(_mealPlan);
  ThemeMode get themeMode => _themeMode;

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

  List<String> get categories {
    final set = <String>{'All', 'Saved'};
    for (final r in _recipes) {
      if (r.category.trim().isNotEmpty) set.add(r.category.trim());
    }
    return set.toList();
  }

  List<PantryMatchResult> get pantryMatches => PantryMatcher.matchRecipes(
        recipes: _recipes,
        pantryItems: _pantryItems,
      );

  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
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
        final rawPantry = json['pantryItems'] as List<dynamic>?;
        if (rawPantry != null) {
          _pantryItems = rawPantry.whereType<String>().toList();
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
      } catch (_) {
        // Keep seeded defaults if persisted blob is corrupted.
      }
    } else {
      // Seed an initial smart-merged grocery list from the starter plan.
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
      'pantryItems': _pantryItems,
      'groceries': _groceries.map((g) => g.toJson()).toList(),
      'mealPlan': _mealPlan,
      'tonightRecipeId': _tonightRecipeId,
      'themeMode': _themeMode.name,
    });
    await prefs.setString(_storageKey, payload);
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    _persist();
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

  void togglePantryItem(String item) {
    final key = normalizeIngredientKey(item);
    final idx = _pantryItems.indexWhere((p) => normalizeIngredientKey(p) == key);
    if (idx >= 0) {
      _pantryItems = List<String>.from(_pantryItems)..removeAt(idx);
    } else {
      _pantryItems = <String>[..._pantryItems, item.trim()];
    }
    notifyListeners();
    _persist();
  }

  void addPantryItem(String item) {
    final trimmed = item.trim();
    if (trimmed.isEmpty) return;
    final key = normalizeIngredientKey(trimmed);
    if (_pantryItems.any((p) => normalizeIngredientKey(p) == key)) return;
    _pantryItems = <String>[trimmed, ..._pantryItems];
    notifyListeners();
    _persist();
  }

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'app': 'Mirepoix',
      'exportedAt': DateTime.now().toIso8601String(),
      'recipes': _recipes.map((r) => r.toJson()).toList(),
      'pantryItems': _pantryItems,
    });
  }
}
