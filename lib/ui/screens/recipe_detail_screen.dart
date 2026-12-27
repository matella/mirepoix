import 'package:flutter/material.dart';

import '../../state/cookbook_store.dart';
import '../../theme/app_theme.dart';
import '../widgets/recipe_plate_art.dart';
import '../widgets/step_visual_art.dart';
import 'cook_mode_screen.dart';
import 'recipe_editor_screen.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({
    super.key,
    required this.store,
    required this.recipeId,
  });

  final CookbookStore store;
  final String recipeId;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late int _servings;
  final Set<int> _checkedIndices = <int>{};

  @override
  void initState() {
    super.initState();
    final recipe = widget.store.recipeById(widget.recipeId);
    _servings = recipe?.baseServings ?? 4;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final recipe = widget.store.recipeById(widget.recipeId);
        if (recipe == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Recipe not found.')),
          );
        }

        final c = HeirloomColors.of(context);
        final s = widget.store.strings;
        final scale = _servings / recipe.baseServings;

        return Scaffold(
          appBar: AppBar(
            actions: <Widget>[
              IconButton(
                tooltip: 'Edit recipe, tags & AI visuals',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RecipeEditorScreen(
                        store: widget.store,
                        existing: recipe,
                      ),
                    ),
                  );
                },
                icon: Icon(Icons.edit_outlined, size: 20, color: c.inkMuted),
              ),
              IconButton(
                tooltip: 'Set as Tonight\'s Plan',
                onPressed: () {
                  widget.store.setTonightRecipe(recipe.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Set "${recipe.title}" for tonight')),
                  );
                },
                icon: Icon(Icons.calendar_today_outlined, size: 20, color: c.inkMuted),
              ),
              IconButton(
                tooltip: recipe.bookmarked ? 'Remove bookmark' : 'Bookmark',
                onPressed: () => widget.store.toggleBookmark(recipe.id),
                icon: Icon(
                  recipe.bookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: recipe.bookmarked ? c.terracotta : c.inkMuted,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 108),
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: c.border),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: RecipePlateArt(
                      accentHex: recipe.accentHex,
                      motif: recipe.motif,
                      imageUrl: recipe.imageUrl,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: recipe.effectiveTags.map((tag) {
                  final isSmart = tag == 'Quick ≤ 25m' || tag == 'Minimal';
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isSmart ? c.surfaceLow : c.sageSoft,
                      borderRadius: BorderRadius.circular(6),
                      border: isSmart ? Border.all(color: c.border) : null,
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isSmart ? c.inkMuted : c.sage,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Text(
                recipe.title,
                style: MirepoixTheme.display(context, size: 28, height: 1.18),
              ),
              const SizedBox(height: 16),
              // 3-column hairline metadata strip with live serving scaler
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border.symmetric(
                    horizontal: BorderSide(color: c.border),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _MetaCell(
                        label: 'PREP',
                        value: '${recipe.prepMinutes}m',
                      ),
                    ),
                    Container(width: 1, height: 32, color: c.border),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: _MetaCell(
                          label: 'COOK',
                          value: '${recipe.cookMinutes}m',
                        ),
                      ),
                    ),
                    Container(width: 1, height: 32, color: c.border),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'SERVES',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.7,
                                color: c.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                _ScaleButton(
                                  key: const Key('servings_dec'),
                                  icon: Icons.remove,
                                  onTap: _servings > 1
                                      ? () => setState(() => _servings--)
                                      : null,
                                ),
                                Text(
                                  '$_servings',
                                  key: const Key('servings_count'),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: c.ink,
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                _ScaleButton(
                                  key: const Key('servings_inc'),
                                  icon: Icons.add,
                                  onTap: _servings < 16
                                      ? () => setState(() => _servings++)
                                      : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.ingredientsTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MirepoixTheme.display(context, size: 19),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      widget.store.addIngredientsToGroceries(
                        ingredients: recipe.ingredients.where((i) => !i.isStaple).toList(),
                        sourceLabel: recipe.title,
                        scale: scale,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Added "${recipe.title}" ingredients to Groceries'),
                        ),
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: c.terracotta,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('+ Groceries'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  children: List<Widget>.generate(recipe.ingredients.length, (i) {
                    final ing = recipe.ingredients[i];
                    final checked = _checkedIndices.contains(i);
                    return Container(
                      decoration: BoxDecoration(
                        border: i == 0
                            ? null
                            : Border(top: BorderSide(color: c.border)),
                      ),
                      child: InkWell(
                        onTap: () => setState(() {
                          if (checked) {
                            _checkedIndices.remove(i);
                          } else {
                            _checkedIndices.add(i);
                          }
                        }),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: checked ? c.terracotta : c.surface,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: checked ? c.terracotta : c.inkMuted,
                                  ),
                                ),
                                child: checked
                                    ? Icon(Icons.check, size: 14, color: c.onAccent)
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              SizedBox(
                                width: 76,
                                child: Text(
                                  ing.formattedQuantity(scale),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: checked ? c.inkMuted : c.ink,
                                    decoration: checked
                                        ? TextDecoration.lineThrough
                                        : null,
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  ing.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: checked ? c.inkMuted : c.ink,
                                    decoration: checked
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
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
              const SizedBox(height: 24),
              Text(s.methodTitle, style: MirepoixTheme.display(context, size: 19)),
              const SizedBox(height: 8),
              ...List<Widget>.generate(recipe.steps.length, (i) {
                final step = recipe.steps[i];
                final numStr = (i + 1).toString().padLeft(2, '0');
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: c.border),
                      bottom: i == recipe.steps.length - 1
                          ? BorderSide(color: c.border)
                          : BorderSide.none,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SizedBox(
                        width: 32,
                        child: Text(
                          numStr,
                          style: MirepoixTheme.display(
                            context,
                            size: 19,
                            color: c.terracotta,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (step.title.isNotEmpty) ...<Widget>[
                              Text(
                                step.title,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: c.ink,
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            StepVisualArt(
                              motif: step.visualMotif,
                              stepNumber: i + 1,
                              imageUrl: step.imageUrl,
                              accentHex: recipe.accentHex,
                              aspectRatio: 16 / 7,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              step.instruction,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.55,
                                color: c.ink,
                              ),
                            ),
                            if (step.durationSeconds != null) ...<Widget>[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(color: c.terracotta),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(Icons.timer_outlined, size: 14, color: c.terracotta),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${step.durationSeconds! ~/ 60} min',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: c.terracotta,
                                        fontFeatures: const <FontFeature>[
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (recipe.notes.isNotEmpty) ...<Widget>[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.surfaceLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: c.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'COOK\'S NOTE',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                          color: c.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        recipe.notes,
                        style: TextStyle(fontSize: 13.5, height: 1.5, color: c.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: SafeArea(
              top: false,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CookModeScreen(
                        recipe: recipe,
                        servings: _servings,
                      ),
                    ),
                  );
                },
                child: Text(s.startCookMode),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MetaCell extends StatelessWidget {
  const _MetaCell({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.7,
            color: c.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: c.ink,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ScaleButton extends StatelessWidget {
  const _ScaleButton({super.key, required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(5),
      onTap: onTap,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Icon(
          icon,
          size: 14,
          color: onTap == null ? c.border : c.ink,
        ),
      ),
    );
  }
}
