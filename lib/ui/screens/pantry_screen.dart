import 'package:flutter/material.dart';

import '../../domain/pantry_matcher.dart';
import '../../models/recipe.dart';
import '../../state/cookbook_store.dart';
import '../../theme/app_theme.dart';
import '../widgets/recipe_plate_art.dart';
import 'cook_mode_screen.dart';
import 'recipe_detail_screen.dart';

/// Pantry & "What Can I Cook?" screen:
/// - Toggle ingredients currently on hand
/// - See 100% matched recipes ready to cook now
/// - See "Almost There" recipes missing 1-3 ingredients with 1-tap
///   "+ Add missing to Groceries" list completion
class PantryScreen extends StatelessWidget {
  const PantryScreen({
    super.key,
    required this.store,
    required this.onGoToGroceries,
  });

  final CookbookStore store;
  final VoidCallback onGoToGroceries;

  static const List<String> _quickSuggestions = <String>[
    'Fresh sage',
    'Burrata',
    'Rigatoni',
    'Ricotta',
    'Aubergine',
    'Miso',
    'Bread flour',
    'Sugar',
  ];

  Future<void> _showAddStockSheet(BuildContext context) async {
    final ctrl = TextEditingController();
    final c = HeirloomColors.of(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text('Add Pantry Stock', style: MirepoixTheme.display(ctx, size: 21)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'e.g. Fresh sage, burrata, spinach...',
                ),
                onSubmitted: (val) {
                  if (val.trim().isNotEmpty) {
                    store.addPantryItem(val);
                    Navigator.of(ctx).pop();
                  }
                },
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () {
                  if (ctrl.text.trim().isNotEmpty) {
                    store.addPantryItem(ctrl.text);
                    Navigator.of(ctx).pop();
                  }
                },
                child: const Text('Add to Pantry'),
              ),
            ],
          ),
        );
      },
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    final matches = store.pantryMatches;
    final readyNow = matches.where((m) => m.isReadyNow).toList();
    final almostThere = matches
        .where((m) => !m.isReadyNow && m.missingCount <= 3)
        .toList();

    final ownedKeys =
        store.pantryItems.map(normalizeIngredientKey).toSet();
    final unselectedSuggestions = _quickSuggestions
        .where((s) => !ownedKeys.contains(normalizeIngredientKey(s)))
        .take(5)
        .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Pantry', style: MirepoixTheme.display(context, size: 28)),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _showAddStockSheet(context),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add stock'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'ON HAND TODAY',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: c.inkMuted,
                ),
              ),
              Text(
                '${store.pantryItems.length} items',
                style: TextStyle(
                  fontSize: 12.5,
                  color: c.inkMuted,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              ...store.pantryItems.map(
                (item) => InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => store.togglePantryItem(item),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: c.ink,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: c.ink),
                    ),
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: c.canvas,
                      ),
                    ),
                  ),
                ),
              ),
              ...unselectedSuggestions.map(
                (item) => InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => store.togglePantryItem(item),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: c.border),
                    ),
                    child: Text(
                      '+ $item',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: c.inkMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Section 1: Ready to Cook Now
          Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: c.sage, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                'READY TO COOK NOW (${readyNow.length})',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: c.inkMuted,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (readyNow.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.border),
              ),
              child: Text(
                'Tap ingredients you have above to unlock instant recipes.',
                style: TextStyle(fontSize: 13.5, color: c.inkMuted),
              ),
            )
          else
            ...readyNow.map(
              (match) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ReadyMatchCard(
                  match: match,
                  onOpen: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RecipeDetailScreen(
                        store: store,
                        recipeId: match.recipe.id,
                      ),
                    ),
                  ),
                  onCook: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CookModeScreen(recipe: match.recipe),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
          // Section 2: Almost There — Complete the List
          Text(
            'ALMOST THERE · COMPLETE THE LIST',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: c.inkMuted,
            ),
          ),
          const SizedBox(height: 10),
          if (almostThere.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.border),
              ),
              child: Text(
                'No near-matches right now — add more pantry stock or recipes.',
                style: TextStyle(fontSize: 13.5, color: c.inkMuted),
              ),
            )
          else
            ...almostThere.map(
              (match) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AlmostMatchCard(
                  match: match,
                  onOpen: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RecipeDetailScreen(
                        store: store,
                        recipeId: match.recipe.id,
                      ),
                    ),
                  ),
                  onAddMissing: () {
                    store.addIngredientsToGroceries(
                      ingredients: match.missingIngredients,
                      sourceLabel: match.recipe.title,
                    );
                    final count = match.missingCount;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Added $count missing ${count == 1 ? 'item' : 'items'} for "${match.recipe.title}"',
                        ),
                        action: SnackBarAction(
                          label: 'Groceries',
                          onPressed: onGoToGroceries,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReadyMatchCard extends StatelessWidget {
  const _ReadyMatchCard({
    required this.match,
    required this.onOpen,
    required this.onCook,
  });

  final PantryMatchResult match;
  final VoidCallback onOpen;
  final VoidCallback onCook;

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onOpen,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.border),
        ),
        child: IntrinsicHeight(
          child: Row(
            children: <Widget>[
              Container(width: 4, color: c.sage),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 54,
                          height: 54,
                          child: RecipePlateArt(
                            accentHex: match.recipe.accentHex,
                            motif: match.recipe.motif,
                            compact: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              match.recipe.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MirepoixTheme.display(context, size: 17),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${match.recipe.formattedDuration} · All ${match.totalCount} ingredients on hand',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: c.sage,
                                fontWeight: FontWeight.w500,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: onCook,
                        style: TextButton.styleFrom(foregroundColor: c.terracotta),
                        child: const Text(
                          'Cook',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlmostMatchCard extends StatelessWidget {
  const _AlmostMatchCard({
    required this.match,
    required this.onOpen,
    required this.onAddMissing,
  });

  final PantryMatchResult match;
  final VoidCallback onOpen;
  final VoidCallback onAddMissing;

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    final missingNames = match.missingIngredients.map((i) => i.name).join(' · ');
    final ctaLabel = match.missingCount == 1
        ? '+ Add ${match.missingIngredients.first.name.toLowerCase()} to Groceries'
        : '+ Add ${match.missingCount} missing to Groceries';

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 54,
                    height: 54,
                    child: RecipePlateArt(
                      accentHex: match.recipe.accentHex,
                      motif: match.recipe.motif,
                      compact: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        match.recipe.title,
                        style: MirepoixTheme.display(context, size: 17),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${match.matchedCount} of ${match.totalCount} on hand',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: c.inkMuted,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.terracottaSoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Missing: $missingNames',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: c.terracottaDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onAddMissing,
              style: OutlinedButton.styleFrom(
                foregroundColor: c.terracotta,
                side: BorderSide(color: c.border),
              ),
              child: Text(ctaLabel),
            ),
          ],
        ),
      ),
    );
  }
}
