import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mirepoix/domain/online_recipe_service.dart';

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
  });
}
