import 'package:flutter/material.dart';

import '../../domain/pantry_matcher.dart';
import '../../models/recipe.dart';
import '../../state/cookbook_store.dart';
import '../../theme/app_theme.dart';
import '../widgets/recipe_plate_art.dart';
import 'cook_mode_screen.dart';
import 'recipe_detail_screen.dart';

/// Real Kitchen Pantry & "What Can I Cook?" hub:
/// - Inline quick-add bar (auto-assigns aisle) + 1-tap "Stock Basic Staples"
/// - Aisle-grouped kitchen inventory (Fridge & Dairy, Produce, Pantry, Meat & Fish)
/// - Tap "Low" to queue running-low staples straight into Groceries
/// - Live "Ready to Cook Now" (100% match) & "Almost There · Complete the List"
class PantryScreen extends StatefulWidget {
  const PantryScreen({
    super.key,
    required this.store,
    required this.onGoToGroceries,
  });

  final CookbookStore store;
  final VoidCallback onGoToGroceries;

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  final TextEditingController _quickAddCtrl = TextEditingController();
  bool _showInventory = false;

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

  @override
  void dispose() {
    _quickAddCtrl.dispose();
    super.dispose();
  }

  void _addFromBar() {
    final text = _quickAddCtrl.text.trim();
    if (text.isEmpty) return;
    widget.store.addPantryItem(text);
    _quickAddCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    final store = widget.store;
    final matches = store.pantryMatches;
    final readyNow = matches.where((m) => m.isReadyNow).toList();
    final almostThere = matches
        .where((m) => !m.isReadyNow && m.missingCount <= 3)
        .toList();
    final groupedStock = store.pantryGroupedByAisle;

    final ownedKeys =
        store.pantryStock.map((p) => p.canonicalKey).toSet();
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
              OutlinedButton.icon(
                onPressed: () {
                  final added = store.restockBasicStaples();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        added == 0
                            ? 'Basic kitchen staples are already stocked.'
                            : 'Added $added kitchen staples to your Pantry.',
                      ),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.inventory_2_outlined, size: 16),
                label: const Text('Staples', style: TextStyle(fontSize: 12.5)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Inline Quick-Add Kitchen Stock Bar
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _quickAddCtrl,
                  onSubmitted: (_) => _addFromBar(),
                  decoration: const InputDecoration(
                    hintText: 'Add ingredient on hand (e.g. chicken, sage)...',
                    prefixIcon: Icon(Icons.add_circle_outline, size: 20),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _addFromBar,
                style: FilledButton.styleFrom(minimumSize: const Size(52, 46)),
                child: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Toggle between "What Can I Cook?" and "Aisle Inventory"
          SegmentedButton<bool>(
            segments: <ButtonSegment<bool>>[
              ButtonSegment<bool>(
                value: false,
                icon: const Icon(Icons.restaurant_menu, size: 16),
                label: Text('Can Cook (${readyNow.length})'),
              ),
              ButtonSegment<bool>(
                value: true,
                icon: const Icon(Icons.kitchen_outlined, size: 16),
                label: Text('My Stock (${store.pantryStock.length})'),
              ),
            ],
            selected: <bool>{_showInventory},
            onSelectionChanged: (s) => setState(() => _showInventory = s.first),
          ),
          const SizedBox(height: 16),
          if (_showInventory) ...<Widget>[
            Text(
              'TAP "LOW" TO AUTO-ADD TO GROCERIES · TAP X TO REMOVE',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: c.inkMuted,
              ),
            ),
            const SizedBox(height: 12),
            ...groupedStock.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      entry.key.label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: c.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: c.border),
                      ),
                      child: Column(
                        children: List<Widget>.generate(entry.value.length, (i) {
                          final item = entry.value[i];
                          return Container(
                            decoration: BoxDecoration(
                              border: i == 0
                                  ? null
                                  : Border(top: BorderSide(color: c.border)),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    item.name,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () {
                                    store.togglePantryLowStock(item.canonicalKey);
                                    if (!item.lowStock) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Flagged "${item.name}" low & added to Groceries',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.lowStock
                                          ? c.terracottaSoft
                                          : c.surfaceLow,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: item.lowStock
                                            ? c.terracotta
                                            : c.border,
                                      ),
                                    ),
                                    child: Text(
                                      item.lowStock ? 'Low · Queued' : 'Mark Low',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: item.lowStock
                                            ? c.terracottaDeep
                                            : c.inkMuted,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  tooltip: 'Remove from pantry',
                                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  padding: EdgeInsets.zero,
                                  onPressed: () => store.togglePantryItem(item.name),
                                  icon: Icon(Icons.close, size: 17, color: c.inkMuted),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ] else ...<Widget>[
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
                  '${store.pantryStock.length} items',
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
                ...store.pantryStock.map(
                  (item) => InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => store.togglePantryItem(item.name),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: c.ink,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: c.ink),
                      ),
                      child: Text(
                        item.name,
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
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
            const SizedBox(height: 22),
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
                  'Add ingredients you have above to unlock instant recipes.',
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
            const SizedBox(height: 18),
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
                            onPressed: widget.onGoToGroceries,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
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
                            imageUrl: match.recipe.imageUrl,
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
                      imageUrl: match.recipe.imageUrl,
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
