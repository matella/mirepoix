import 'package:flutter/material.dart';

import '../../domain/grocery_merger.dart';
import '../../models/recipe.dart';
import '../../state/cookbook_store.dart';
import '../../theme/app_theme.dart';

class GroceriesScreen extends StatelessWidget {
  const GroceriesScreen({super.key, required this.store});

  final CookbookStore store;

  Future<void> _showQuickAdd(BuildContext context) async {
    final ctrl = TextEditingController();
    var selectedAisle = Aisle.produce;
    final c = HeirloomColors.of(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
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
                  Text('Add Grocery Item', style: MirepoixTheme.display(ctx, size: 21)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    decoration: const InputDecoration(hintText: 'e.g. Fresh basil, olive oil'),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: Aisle.values.map((aisle) {
                      final active = aisle == selectedAisle;
                      return ChoiceChip(
                        label: Text(aisle.label),
                        selected: active,
                        onSelected: (_) => setSheetState(() => selectedAisle = aisle),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      if (ctrl.text.trim().isNotEmpty) {
                        store.addCustomGroceryItem(ctrl.text, aisle: selectedAisle);
                        Navigator.of(ctx).pop();
                      }
                    },
                    child: const Text('Add to List'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    final s = store.strings;
    final grouped = GroceryMerger.groupByAisle(store.groceries);
    final remaining = store.uncheckedGroceryCount;
    final hasChecked = store.groceries.any((g) => g.checked);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(s.groceriesTitle, style: MirepoixTheme.display(context, size: 28)),
              const Spacer(),
              if (hasChecked)
                TextButton(
                  onPressed: () {
                    final moved = store.moveCheckedGroceriesToPantry();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Moved $moved bought ${moved == 1 ? 'item' : 'items'} into Pantry',
                        ),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(foregroundColor: c.sage),
                  child: Text(s.moveToPantry),
                ),
              if (hasChecked)
                TextButton(
                  onPressed: store.clearCheckedGroceries,
                  style: TextButton.styleFrom(foregroundColor: c.terracotta),
                  child: Text(s.clearLabel),
                ),
              const SizedBox(width: 4),
              SizedBox(
                width: 38,
                height: 38,
                child: FilledButton(
                  onPressed: () => _showQuickAdd(context),
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(38, 38),
                  ),
                  child: const Icon(Icons.add, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Summary strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: c.surfaceLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: c.sage, shape: BoxShape.circle),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Merged from ${store.mealPlan.length} planned meals · $remaining items left',
                    style: TextStyle(
                      fontSize: 13,
                      color: c.inkMuted,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (grouped.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.border),
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    'Your grocery list is clear.',
                    style: MirepoixTheme.display(context, size: 18),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Add missing ingredients from Pantry or sync your Weekly Plan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: c.inkMuted),
                  ),
                ],
              ),
            )
          else
            ...grouped.entries.map((entry) {
              final aisle = entry.key;
              final items = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(left: 2, bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            aisle.label.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: c.inkMuted,
                            ),
                          ),
                          Text(
                            '${items.length} items',
                            style: TextStyle(
                              fontSize: 11,
                              color: c.inkMuted,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: c.border),
                      ),
                      child: Column(
                        children: List<Widget>.generate(items.length, (i) {
                          final item = items[i];
                          final merged = item.sources.length > 1;
                          return Container(
                            decoration: BoxDecoration(
                              border: i == 0
                                  ? null
                                  : Border(top: BorderSide(color: c.border)),
                            ),
                            child: InkWell(
                              onTap: () => store.toggleGroceryChecked(item.id),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          color: item.checked ? c.terracotta : c.surface,
                                          borderRadius: BorderRadius.circular(5),
                                          border: Border.all(
                                            color: item.checked
                                                ? c.terracotta
                                                : c.inkMuted,
                                          ),
                                        ),
                                        child: item.checked
                                            ? Icon(
                                                Icons.check,
                                                size: 14,
                                                color: c.onAccent,
                                              )
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: <Widget>[
                                              Expanded(
                                                child: Text(
                                                  item.name,
                                                  style: TextStyle(
                                                    fontSize: 15,
                                                    color: item.checked
                                                        ? c.inkMuted
                                                        : c.ink,
                                                    decoration: item.checked
                                                        ? TextDecoration.lineThrough
                                                        : null,
                                                  ),
                                                ),
                                              ),
                                              if (item.quantityLabel.isNotEmpty)
                                                Text(
                                                  item.quantityLabel,
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    color: c.inkMuted,
                                                    decoration: item.checked
                                                        ? TextDecoration.lineThrough
                                                        : null,
                                                    fontFeatures: const <FontFeature>[
                                                      FontFeature.tabularFigures(),
                                                    ],
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (item.sources.isNotEmpty && !item.checked) ...<Widget>[
                                            const SizedBox(height: 2),
                                            Text(
                                              merged
                                                  ? 'Merged · ${item.sources.length} recipes'
                                                  : item.sources.first,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: merged ? c.sage : c.inkMuted,
                                                fontWeight: merged
                                                    ? FontWeight.w500
                                                    : FontWeight.w400,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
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
            }),
        ],
      ),
    );
  }
}
