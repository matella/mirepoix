import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirepoix/domain/online_recipe_service.dart';
import 'package:mirepoix/ui/widgets/recipe_image_frame.dart';

void main() {
  group('OnlineRecipeService', () {
    test('searches TheMealDB and parses structured ingredients, steps & timers', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'www.themealdb.com');
        expect(request.url.queryParameters['s'], 'risotto');
        return http.Response(
          jsonEncode(<String, dynamic>{
            'meals': <Map<String, dynamic>>[
              <String, dynamic>{
                'idMeal': '52823',
                'strMeal': 'Mushroom Risotto',
                'strCategory': 'Vegetarian',
                'strArea': 'Italian',
                'strMealThumb': 'https://example.com/risotto.jpg',
                'strSource': 'https://example.com/risotto',
                'strIngredient1': 'Arborio Rice',
                'strMeasure1': '300 g',
                'strIngredient2': 'Unsalted Butter',
                'strMeasure2': '50 g',
                'strIngredient3': 'Mushrooms',
                'strMeasure3': '250 g',
                'strInstructions':
                    '1. Sauté mushrooms in butter for 6 minutes.\n2. Stir in arborio rice and simmer 18 minutes with stock.',
              },
            ],
          }),
          200,
        );
      });

      final service = OnlineRecipeService(client: client);
      final results = await service.searchOnline('risotto');

      expect(results.length, 1);
      final r = results.first;
      expect(r.title, 'Mushroom Risotto');
      expect(r.category, 'Vegetarian');
      expect(r.imageUrl, 'https://example.com/risotto.jpg');
      expect(r.ingredients.length, 3);
      expect(r.ingredients.first.quantity, 300);
      expect(r.steps.length, 2);
      expect(r.steps.first.durationSeconds, 360);
      expect(r.steps.last.durationSeconds, 1080);
    });

    test('imports Schema.org Recipe JSON-LD from any recipe HTML page', () async {
      const sampleHtml = '''
      <!doctype html>
      <html>
        <head>
          <script type="application/ld+json">
          {
            "@context": "https://schema.org",
            "@graph": [
              { "@type": "WebPage", "name": "Blog" },
              {
                "@type": "Recipe",
                "name": "Classic Carbonara",
                "recipeCategory": "Pasta",
                "prepTime": "PT10M",
                "cookTime": "PT15M",
                "recipeYield": "4",
                "image": ["https://example.com/carbonara.jpg"],
                "recipeIngredient": ["400 g spaghetti", "4 eggs", "100 g pecorino"],
                "recipeInstructions": [
                  {
                    "@type": "HowToStep",
                    "text": "Boil spaghetti for 9 minutes.",
                    "image": "https://example.com/step1.jpg"
                  },
                  { "@type": "HowToStep", "text": "Toss off heat with egg and cheese mixture." }
                ]
              }
            ]
          }
          </script>
        </head>
        <body></body>
      </html>
      ''';

      final client = MockClient((_) async => http.Response(sampleHtml, 200));
      final service = OnlineRecipeService(client: client);
      final recipe = await service.importFromUrl('https://example.com/carbonara');

      expect(recipe.title, 'Classic Carbonara');
      expect(recipe.imageUrl, 'https://example.com/carbonara.jpg');
      expect(recipe.sourceUrl, 'https://example.com/carbonara');
      expect(recipe.ingredients.length, 3);
      expect(recipe.steps.first.durationSeconds, 540);
      expect(recipe.steps.first.imageUrl, 'https://example.com/step1.jpg');
      expect(recipe.steps.first.visualMotif, 'boil');
    });

    test('imports real French recette-italienne.fr JSON-LD with clean French ingredients & motifs', () {
      const frenchHtml = '''
      <html><head><script type="application/ld+json">
      {
        "@context": "https://schema.org",
        "@type": "Recipe",
        "name": "Mezze maniche à la carbonara",
        "recipeYield": "4",
        "prepTime": "PT20M",
        "cookTime": "PT10M",
        "recipeCategory": ["Pâtes", "Primi piatti"],
        "image": ["https://recette-italienne.fr/wp-content/uploads/2025/04/image00003-scaled.jpeg"],
        "recipeIngredient": [
          "350 g de Mezze maniche ou autre format de pâtes courtes",
          "130 g de Guanciale",
          "60 g de Pecorino Romano D.O.P.",
          "4 Jaunes d'œufs",
          "Poivre noir"
        ],
        "recipeInstructions": [
          {"@type": "HowToStep", "name": "Faire toaster le poivre", "text": "Faire toaster les grains de poivre dans une petite poêle à sec."},
          {"@type": "HowToStep", "name": "Préparer la carbo-crème", "text": "Fouetter les jaunes d'œufs dans un bol avec le pecorino."},
          {"@type": "HowToStep", "name": "Cuisson des pâtes", "text": "Faire cuire les pâtes dans une grande casserole d'eau bouillante salée."}
        ]
      }
      </script></head></html>
      ''';

      final recipe = OnlineRecipeService.parseHtmlRecipe(
        frenchHtml,
        sourceUrl: 'https://recette-italienne.fr/recette/mezze-maniche-a-la-carbonara/',
      );

      expect(recipe.title, 'Mezze maniche à la carbonara');
      expect(recipe.prepMinutes, 20);
      expect(recipe.cookMinutes, 10);
      expect(recipe.tags, containsAll(<String>['Pâtes', 'Primi piatti']));
      expect(recipe.imageUrl, contains('image00003-scaled.jpeg'));
      expect(recipe.ingredients[0].quantity, 350);
      expect(recipe.ingredients[0].name, startsWith('Mezze maniche'));
      expect(recipe.ingredients[1].name, 'Guanciale');
      expect(recipe.ingredients[1].aisle.name, 'protein');
      expect(recipe.ingredients[2].aisle.name, 'dairy');
      expect(recipe.steps[0].visualMotif, 'skillet');
      expect(recipe.steps[1].visualMotif, 'mix');
      expect(recipe.steps[2].visualMotif, 'boil');

      // On Web, third-party blog image URLs route through CORS-safe wsrv.nl
      final webImg = RecipeImageFrame.resolveDisplayUrl(
        recipe.imageUrl,
        isWeb: true,
      );
      expect(webImg, startsWith('https://wsrv.nl/?url='));
      expect(
        RecipeImageFrame.resolveDisplayUrl(recipe.imageUrl, isWeb: false),
        recipe.imageUrl,
      );
    });
  });
}
