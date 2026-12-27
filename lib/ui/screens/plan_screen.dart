import 'package:flutter/material.dart';

import '../../data/seed_recipes.dart';
import '../../models/recipe.dart';
import '../../state/cookbook_store.dart';
import '../../theme/app_theme.dart';
import '../widgets/recipe_plate_art.dart';
import 'recipe_detail_screen.dart';

class PlanScreen extends StatelessWidget {
  const PlanScreen({
    super.key,
    required this.store,
    required this.onGoToGroceries,
  });

  final CookbookStore store;
  final VoidCallback onGoToGroceries;

  Future<void> _pickRecipeForDay(BuildContext context, String day) async {
    final c = HeirloomColors.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text('Plan for $day', style: MirepoixTheme.display(ctx, size: 20)),
                    if (store.mealPlan.containsKey(day))
                      TextButton(
                        onPressed: () {
                          store.assignMealPlan(day, null);
                          Navigator.of(ctx).pop();
                        },
                        style: TextButton.styleFrom(foregroundColor: c.terracotta),
                        child: const Text('Clear'),
                      ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.border),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: store.recipes.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: c.border),
                  itemBuilder: (_, idx) {
                    final r = store.recipes[idx];
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 42,
                          height: 42,
                          child: RecipePlateArt(
                            accentHex: r.accentHex,
                            motif: r.motif,
                            compact: true,
                          ),
                        ),
                      ),
                      title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: Text('${r.formattedDuration} · ${r.category}'),
                      onTap: () {
                        store.assignMealPlan(day, r.id);
                        Navigator.of(ctx).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    final s = store.strings;
    final plannedCount = store.mealPlan.length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(s.mealPlanTitle, style: MirepoixTheme.display(context, size: 28)),
              Text(
                '$plannedCount planned',
                style: TextStyle(
                  fontSize: 13,
                  color: c.inkMuted,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surfaceLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Merge week into Groceries',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Combines duplicate quantities automatically.',
                        style: TextStyle(fontSize: 12.5, color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: plannedCount == 0
                      ? null
                      : () {
                          final count = store.generateGroceriesFromMealPlan();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Merged $count planned meals into Groceries'),
                              action: SnackBarAction(
                                label: 'View',
                                onPressed: onGoToGroceries,
                              ),
                            ),
                          );
                        },
                  child: Text(s.syncList),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.border),
            ),
            child: Column(
              children: List<Widget>.generate(kWeekDays.length, (i) {
                final day = kWeekDays[i];
                final recipeId = store.mealPlan[day];
                final Recipe? recipe = store.recipeById(recipeId);
                return Container(
                  decoration: BoxDecoration(
                    border: i == 0 ? null : Border(top: BorderSide(color: c.border)),
                  ),
                  child: InkWell(
                    onTap: () => _pickRecipeForDay(context, day),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      child: Row(
                        children: <Widget>[
                          SizedBox(
                            width: 44,
                            child: Text(
                              day.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: recipe != null ? c.terracotta : c.inkMuted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: recipe != null
                                ? Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        recipe.title,
                                        style: MirepoixTheme.display(context, size: 16),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${recipe.formattedDuration} · ${recipe.baseServings} serv.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: c.inkMuted,
                                          fontFeatures: const <FontFeature>[
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    'Assign dinner...',
                                    style: TextStyle(fontSize: 14, color: c.inkMuted),
                                  ),
                          ),
                          if (recipe != null)
                            IconButton(
                              tooltip: 'Open recipe',
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => RecipeDetailScreen(
                                      store: store,
                                      recipeId: recipe.id,
                                    ),
                                  ),
                                );
                              },
                              icon: Icon(Icons.chevron_right, color: c.inkMuted),
                            )
                          else
                            Icon(Icons.add, size: 18, color: c.inkMuted),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
