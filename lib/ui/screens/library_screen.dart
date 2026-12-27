import 'package:flutter/material.dart';

import '../../domain/recipe_importer.dart';
import '../../models/recipe.dart';
import '../../state/cookbook_store.dart';
import '../../theme/app_theme.dart';
import '../widgets/recipe_plate_art.dart';
import 'cook_mode_screen.dart';
import 'discover_online_screen.dart';
import 'recipe_detail_screen.dart';
import 'recipe_editor_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.store,
    required this.onOpenSettings,
  });

  final CookbookStore store;
  final VoidCallback onOpenSettings;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategory = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Recipe> _filteredRecipes() {
    final query = _searchCtrl.text.trim().toLowerCase();
    final readyIds = widget.store.readyRecipeIds;
    return widget.store.recipes.where((r) {
      if (_selectedCategory == 'Saved' && !r.bookmarked) return false;
      if (_selectedCategory == 'Ready Now' && !readyIds.contains(r.id)) {
        return false;
      }
      if (_selectedCategory != 'All' &&
          _selectedCategory != 'Saved' &&
          _selectedCategory != 'Ready Now' &&
          !r.effectiveTags.contains(_selectedCategory)) {
        return false;
      }
      if (query.isEmpty) return true;
      if (r.title.toLowerCase().contains(query)) return true;
      if (r.effectiveTags.any((t) => t.toLowerCase().contains(query))) {
        return true;
      }
      return r.ingredients.any((i) => i.name.toLowerCase().contains(query));
    }).toList();
  }

  void _openDetail(Recipe recipe) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecipeDetailScreen(
          store: widget.store,
          recipeId: recipe.id,
        ),
      ),
    );
  }

  void _openCookMode(Recipe recipe) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CookModeScreen(recipe: recipe),
      ),
    );
  }

  Future<void> _showAddMenu() async {
    final c = HeirloomColors.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(widget.store.strings.addRecipeTitle, style: MirepoixTheme.display(ctx, size: 21)),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.edit_note_rounded, color: c.terracotta),
                  title: Text(widget.store.strings.writeManually),
                  subtitle: Text(widget.store.strings.writeManuallySub),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RecipeEditorScreen(store: widget.store),
                      ),
                    );
                  },
                ),
                Divider(height: 1, color: c.border),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.public, color: c.terracotta),
                  title: Text(widget.store.strings.searchOnlineOption),
                  subtitle: Text(widget.store.strings.searchOnlineSub),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => DiscoverOnlineScreen(store: widget.store),
                      ),
                    );
                  },
                ),
                Divider(height: 1, color: c.border),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.code_rounded, color: c.inkMuted),
                  title: Text(widget.store.strings.pasteJsonOption),
                  subtitle: Text(widget.store.strings.pasteJsonSub),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _showImportSheet();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showImportSheet() async {
    final textCtrl = TextEditingController();
    String? errorText;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HeirloomColors.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final c = HeirloomColors.of(ctx);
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
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Import or Write Recipe',
                          style: MirepoixTheme.display(ctx, size: 22),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: Icon(Icons.close, color: c.inkMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Paste a Mealie JSON export, Schema.org recipe JSON, or plain text (title, ingredients, numbered steps).',
                    style: TextStyle(fontSize: 13, color: c.inkMuted, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: textCtrl,
                    maxLines: 8,
                    decoration: InputDecoration(
                      hintText:
                          'Garlic Herb Focaccia\nIngredients:\n- 500 g bread flour\n- 3 tbsp olive oil\nSteps:\n1. Mix dough and rest 45 min.',
                      errorText: errorText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () {
                      try {
                        final imported = RecipeImporter.parse(textCtrl.text);
                        widget.store.addRecipe(imported);
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Added "${imported.title}"')),
                        );
                      } catch (e) {
                        setSheetState(() {
                          errorText = e.toString().replaceFirst('FormatException: ', '');
                        });
                      }
                    },
                    child: const Text('Save to Cookbook'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    textCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    final categories = widget.store.categories;
    final filtered = _filteredRecipes();
    final tonight = widget.store.tonightRecipe;

    return SafeArea(
      child: CustomScrollView(
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: <Widget>[
                  Icon(Icons.menu_book_outlined, color: c.ink, size: 22),
                  const SizedBox(width: 8),
                  Text('Mirepoix', style: MirepoixTheme.display(context, size: 24)),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Search Online & Import URL',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DiscoverOnlineScreen(store: widget.store),
                        ),
                      );
                    },
                    icon: Icon(Icons.public, color: c.terracotta, size: 21),
                  ),
                  IconButton(
                    tooltip: 'Settings & Version',
                    onPressed: widget.onOpenSettings,
                    icon: Icon(Icons.tune_rounded, color: c.inkMuted, size: 20),
                  ),
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 38,
                    height: 38,
                    child: FilledButton(
                      onPressed: _showAddMenu,
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(38, 38),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Icon(Icons.add, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Search Bar
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            sliver: SliverToBoxAdapter(
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: widget.store.strings.searchHint,
                  prefixIcon: Icon(Icons.search, color: c.inkMuted, size: 20),
                  suffixIcon: _searchCtrl.text.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(Icons.close, size: 18, color: c.inkMuted),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                        ),
                ),
              ),
            ),
          ),
          // Editorial category tabs
          SliverToBoxAdapter(
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 20),
                itemBuilder: (context, idx) {
                  final cat = categories[idx];
                  final active = cat == _selectedCategory;
                  final label = cat == 'All'
                      ? 'All (${widget.store.recipes.length})'
                      : cat;
                  return InkWell(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: active ? c.terracotta : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                          color: active ? c.ink : c.inkMuted,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          // Tonight's Plan banner (signature Stitch left terracotta hairline rule)
          if (tonight != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              sliver: SliverToBoxAdapter(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _openDetail(tonight),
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
                          Container(width: 3.5, color: c.terracotta),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '${widget.store.strings.tonightLabel} · ${tonight.formattedDuration.toUpperCase()}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.8,
                                            color: c.inkMuted,
                                            fontFeatures: const <FontFeature>[
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          tonight.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: MirepoixTheme.display(context, size: 17),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  TextButton(
                                    onPressed: () => _openCookMode(tonight),
                                    style: TextButton.styleFrom(
                                      foregroundColor: c.terracotta,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                    ),
                                    child: Text(
                                      widget.store.strings.cookAction,
                                      style: const TextStyle(fontWeight: FontWeight.w600),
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
                ),
              ),
            ),
          // 2-Column Editorial Cookbook Grid
          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'No recipes match your search.',
                    style: TextStyle(color: c.inkMuted, fontSize: 14),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 230,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.78,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final recipe = filtered[index];
                    return _RecipeGridCard(
                      recipe: recipe,
                      onTap: () => _openDetail(recipe),
                    );
                  },
                  childCount: filtered.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecipeGridCard extends StatelessWidget {
  const _RecipeGridCard({required this.recipe, required this.onTap});

  final Recipe recipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AspectRatio(
              aspectRatio: 4 / 3,
              child: RecipePlateArt(
                accentHex: recipe.accentHex,
                motif: recipe.motif,
                imageUrl: recipe.imageUrl,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: MirepoixTheme.display(context, size: 15.5, height: 1.25),
                    ),
                    Text(
                      '${recipe.formattedDuration} · ${recipe.baseServings} serv.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: c.inkMuted,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
