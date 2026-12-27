import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirepoix/data/seed_recipes.dart';
import 'package:mirepoix/domain/ai_visual_service.dart';
import 'package:mirepoix/domain/grocery_merger.dart';
import 'package:mirepoix/domain/pantry_matcher.dart';
import 'package:mirepoix/domain/recipe_importer.dart';
import 'package:mirepoix/l10n/mirepoix_strings.dart';
import 'package:mirepoix/models/recipe.dart';
import 'package:mirepoix/state/cookbook_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('PantryMatcher', () {
    test('separates 100% ready recipes from almost-there missing-ingredient completions', () {
      final recipes = buildSeedRecipes();
      final matches = PantryMatcher.matchRecipes(
        recipes: recipes,
        pantryItems: kDefaultPantryItems,
      );

      final readyIds = matches.where((m) => m.isReadyNow).map((m) => m.recipe.id).toSet();
      expect(readyIds, contains('cacio-e-pepe'));
      expect(readyIds, contains('garlic-butter-scrambled-eggs'));

      final gnocchi = matches.firstWhere((m) => m.recipe.id == 'brown-butter-sage-gnocchi');
      expect(gnocchi.isReadyNow, isFalse);
      expect(gnocchi.missingCount, 1);
      expect(gnocchi.missingIngredients.first.name, 'Fresh sage');

      final rigatoni = matches.firstWhere((m) => m.recipe.id == 'roasted-tomato-burrata-rigatoni');
      expect(rigatoni.missingCount, 2);
      expect(
        rigatoni.missingIngredients.map((i) => i.name).toSet(),
        equals(<String>{'Rigatoni', 'Burrata'}),
      );
    });

    test('adding missing sage promotes Brown Butter Sage Gnocchi to Ready Now', () {
      final recipes = buildSeedRecipes();
      final matches = PantryMatcher.matchRecipes(
        recipes: recipes,
        pantryItems: <String>[...kDefaultPantryItems, 'Fresh sage'],
      );
      final gnocchi = matches.firstWhere((m) => m.recipe.id == 'brown-butter-sage-gnocchi');
      expect(gnocchi.isReadyNow, isTrue);
      expect(gnocchi.missingCount, 0);
    });
  });

  group('GroceryMerger', () {
    test('merges matching ingredients and sums quantities across recipes', () {
      final merged = GroceryMerger.mergeIngredients(
        existing: GroceryMerger.mergeIngredients(
          existing: const <GroceryItem>[],
          additions: const <IngredientItem>[
            IngredientItem(
              name: 'Unsalted butter',
              canonicalKey: 'butter',
              quantity: 60,
              unit: 'g',
              aisle: Aisle.dairy,
            ),
          ],
          sourceLabel: 'Brown Butter Sage Gnocchi',
        ),
        additions: const <IngredientItem>[
          IngredientItem(
            name: 'Unsalted butter',
            canonicalKey: 'butter',
            quantity: 120,
            unit: 'g',
            aisle: Aisle.dairy,
          ),
        ],
        sourceLabel: 'Lemon Ricotta Tart',
      );

      expect(merged.length, 1);
      expect(merged.first.quantity, 180);
      expect(merged.first.quantityLabel, '180 g');
      expect(merged.first.sources.length, 2);
    });
  });

  group('RecipeImporter', () {
    test('parses Mealie / Schema.org JSON export offline', () {
      const mealieJson = '''
      {
        "name": "Pesto Trofie",
        "recipeCategory": "Pasta",
        "prepTime": "PT10M",
        "cookTime": "PT12M",
        "recipeYield": "4 servings",
        "recipeIngredient": ["400 g trofie pasta", "60 g fresh basil", "50 g parmigiano"],
        "recipeInstructions": [
          {"text": "Boil salted water and cook pasta for 10 minutes."},
          {"text": "Toss pasta with basil pesto and cheese."}
        ]
      }
      ''';

      final recipe = RecipeImporter.parse(mealieJson);
      expect(recipe.title, 'Pesto Trofie');
      expect(recipe.prepMinutes, 10);
      expect(recipe.cookMinutes, 12);
      expect(recipe.baseServings, 4);
      expect(recipe.ingredients.length, 3);
      expect(recipe.ingredients.first.quantity, 400);
      expect(recipe.steps.first.durationSeconds, 600);
    });

    test('parses plain text recipe with automatic timer detection', () {
      const text = '''
      Garlic Herb Focaccia
      Ingredients:
      - 500 g bread flour
      - 3 tbsp olive oil
      Steps:
      1. Mix dough and rest for 45 minutes.
      2. Bake at 220C for 22 min until golden.
      ''';

      final recipe = RecipeImporter.parse(text);
      expect(recipe.title, 'Garlic Herb Focaccia');
      expect(recipe.ingredients.length, 2);
      expect(recipe.steps.length, 2);
      expect(recipe.steps.first.durationSeconds, 2700);
      expect(recipe.steps.last.durationSeconds, 1320);
    });
  });

  group('AiVisualService & Kitchen Pantry Loop', () {
    test('returns offline base64 data URI when Gemini/Imagen API key is configured', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'generativelanguage.googleapis.com');
        return http.Response(
          jsonEncode(<String, dynamic>{
            'predictions': <Map<String, dynamic>>[
              <String, dynamic>{'bytesBase64Encoded': 'AQIDBA=='},
            ],
          }),
          200,
        );
      });

      final service = AiVisualService(client: client);
      final uri = await service.generateImage(
        prompt: AiVisualService.buildDishPrompt('Carbonara'),
        geminiApiKey: 'test-key',
      );
      expect(uri, 'data:image/jpeg;base64,AQIDBA==');
    });

    test('falls back to zero-key editorial AI image URL without API key', () async {
      final service = AiVisualService();
      final uri = await service.generateImage(
        prompt: AiVisualService.buildDishPrompt('Lemon Tart'),
      );
      expect(uri, startsWith('https://image.pollinations.ai/prompt/'));
    });

    test('checked grocery items move into Pantry and unlock Ready-to-Cook recipes', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final store = CookbookStore();
      await store.load();

      // Add Fresh sage to Groceries, check it off at the store, then move to Pantry
      store.addCustomGroceryItem('Fresh sage', aisle: Aisle.produce);
      final sageItem = store.groceries.firstWhere((g) => g.canonicalKey == 'fresh sage');
      store.toggleGroceryChecked(sageItem.id);
      final moved = store.moveCheckedGroceriesToPantry();

      expect(moved, 1);
      expect(store.readyRecipeIds, contains('brown-butter-sage-gnocchi'));

      // Flagging a pantry item low auto-queues it into Groceries
      store.togglePantryLowStock('butter');
      expect(
        store.groceries.any((g) => g.canonicalKey == 'butter' && !g.checked),
        isTrue,
      );

      // Trilingual EN / FR / NL localization
      expect(store.strings.tabPantry, 'Pantry');
      store.setLocale(AppLocale.fr);
      expect(store.strings.tabPantry, 'Garde-manger');
      store.setLocale(AppLocale.nl);
      expect(store.strings.tabPantry, 'Voorraad');
    });
  });
}
