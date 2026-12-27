import 'package:flutter/material.dart';

import '../../domain/online_recipe_service.dart';
import '../../domain/pantry_matcher.dart';
import '../../models/recipe.dart';
import '../../state/cookbook_store.dart';
import '../../theme/app_theme.dart';
import '../widgets/recipe_plate_art.dart';

class DiscoverOnlineScreen extends StatefulWidget {
  const DiscoverOnlineScreen({
    super.key,
    required this.store,
    this.service,
  });

  final CookbookStore store;
  final OnlineRecipeService? service;

  @override
  State<DiscoverOnlineScreen> createState() => _DiscoverOnlineScreenState();
}

class _DiscoverOnlineScreenState extends State<DiscoverOnlineScreen> {
  late final OnlineRecipeService _service;
  final TextEditingController _queryCtrl = TextEditingController();
  final TextEditingController _urlCtrl = TextEditingController();

  int _mode = 0; // 0 = Search Online, 1 = From URL
  bool _loading = false;
  String? _error;
  List<Recipe> _results = const <Recipe>[];
  final Set<String> _savedIds = <String>{};

  static const List<String> _quickQueries = <String>[
    'Risotto',
    'Carbonara',
    'Curry',
    'Ramen',
    'Tiramisu',
    'Salmon',
  ];

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? OnlineRecipeService();
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch([String? preset]) async {
    final q = (preset ?? _queryCtrl.text).trim();
    if (q.isEmpty) return;
    if (preset != null) _queryCtrl.text = preset;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final found = await _service.searchOnline(q);
      if (!mounted) return;
      setState(() {
        _results = found;
        _loading = false;
        if (found.isEmpty) {
          _error = 'No online recipes found for "$q". Try a shorter dish name.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not search online right now. Check connection and retry.';
      });
    }
  }

  Future<void> _importUrl() async {
    final raw = _urlCtrl.text.trim();
    if (raw.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final recipe = await _service.importFromUrl(raw);
      if (!mounted) return;
      widget.store.addRecipe(recipe);
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved "${recipe.title}" offline')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('FormatException: ', '').replaceFirst('Exception: ', '');
      });
    }
  }

  void _saveOffline(Recipe recipe) {
    final alreadyExists = widget.store.recipeById(recipe.id) != null;
    if (!alreadyExists) {
      widget.store.addRecipe(recipe);
    }
    setState(() => _savedIds.add(recipe.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved "${recipe.title}" to offline cookbook')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Online'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: <Widget>[
          SegmentedButton<int>(
            segments: const <ButtonSegment<int>>[
              ButtonSegment<int>(
                value: 0,
                icon: Icon(Icons.public, size: 16),
                label: Text('Search Recipes'),
              ),
              ButtonSegment<int>(
                value: 1,
                icon: Icon(Icons.link, size: 16),
                label: Text('From URL'),
              ),
            ],
            selected: <int>{_mode},
            onSelectionChanged: (s) => setState(() {
              _mode = s.first;
              _error = null;
            }),
          ),
          const SizedBox(height: 16),
          if (_mode == 0) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _queryCtrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _runSearch(),
                    decoration: const InputDecoration(
                      hintText: 'Search dish (e.g. risotto, curry, pasta)...',
                      prefixIcon: Icon(Icons.search, size: 20),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _loading ? null : () => _runSearch(),
                  child: const Text('Search'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickQueries
                  .map(
                    (term) => InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: _loading ? null : () => _runSearch(term),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: c.border),
                        ),
                        child: Text(
                          term,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.inkMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 18),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.border),
                ),
                child: Text(_error!, style: TextStyle(color: c.inkMuted)),
              )
            else if (_results.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: c.surfaceLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.border),
                ),
                child: Text(
                  'Search thousands of recipes online and save favorites straight to your offline Mirepoix cookbook — with instant Pantry matching.',
                  style: TextStyle(fontSize: 13.5, height: 1.45, color: c.inkMuted),
                ),
              )
            else
              ..._results.map((recipe) {
                final match = PantryMatcher.matchRecipes(
                  recipes: <Recipe>[recipe],
                  pantryItems: widget.store.pantryItems,
                ).first;
                final isSaved = _savedIds.contains(recipe.id) ||
                    widget.store.recipeById(recipe.id) != null;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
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
                                width: 64,
                                height: 64,
                                child: RecipePlateArt(
                                  accentHex: recipe.accentHex,
                                  motif: recipe.motif,
                                  imageUrl: recipe.imageUrl,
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
                                    recipe.title,
                                    style: MirepoixTheme.display(context, size: 17),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${recipe.category} · ${recipe.ingredients.length} ingredients',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: c.inkMuted,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: match.isReadyNow
                                          ? c.sageSoft
                                          : c.surfaceLow,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      match.isReadyNow
                                          ? 'All ${match.totalCount} ingredients in Pantry'
                                          : '${match.matchedCount} of ${match.totalCount} in Pantry',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: match.isReadyNow
                                            ? c.sage
                                            : c.inkMuted,
                                        fontFeatures: const <FontFeature>[
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        isSaved
                            ? OutlinedButton.icon(
                                onPressed: null,
                                icon: Icon(Icons.check, size: 17, color: c.sage),
                                label: Text(
                                  'Saved Offline',
                                  style: TextStyle(color: c.sage),
                                ),
                              )
                            : FilledButton.icon(
                                onPressed: () => _saveOffline(recipe),
                                icon: const Icon(Icons.download_outlined, size: 18),
                                label: const Text('Save Offline'),
                              ),
                      ],
                    ),
                  ),
                );
              }),
          ] else ...<Widget>[
            Text(
              'Paste any recipe page link (Marmiton, BBC Good Food, Serious Eats, NYT, etc.). Mirepoix reads its Schema.org recipe data directly and saves it offline.',
              style: TextStyle(fontSize: 13.5, height: 1.45, color: c.inkMuted),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _urlCtrl,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                hintText: 'https://example.com/recipes/carbonara',
                prefixIcon: const Icon(Icons.link, size: 20),
                errorText: _error,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _loading ? null : _importUrl,
              icon: _loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_outlined, size: 18),
              label: Text(_loading ? 'Fetching Recipe...' : 'Fetch & Save Offline'),
            ),
          ],
        ],
      ),
    );
  }
}
