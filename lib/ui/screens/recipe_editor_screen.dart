import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/seed_recipes.dart';
import '../../domain/ai_visual_service.dart';
import '../../domain/recipe_importer.dart';
import '../../models/recipe.dart';
import '../../state/cookbook_store.dart';
import '../../theme/app_theme.dart';
import '../widgets/recipe_plate_art.dart';
import '../widgets/step_visual_art.dart';

/// Full manual Recipe Creator & Editor with multi-tag categorization,
/// custom photo URL, and one-tap AI Dish & Step Visual generation.
class RecipeEditorScreen extends StatefulWidget {
  const RecipeEditorScreen({
    super.key,
    required this.store,
    this.existing,
    this.aiService,
  });

  final CookbookStore store;
  final Recipe? existing;
  final AiVisualService? aiService;

  @override
  State<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _EditableStep {
  _EditableStep({
    required this.titleCtrl,
    required this.instructionCtrl,
    required this.minutesCtrl,
    this.imageUrl = '',
    this.visualMotif = 'plate',
  });

  final TextEditingController titleCtrl;
  final TextEditingController instructionCtrl;
  final TextEditingController minutesCtrl;
  String imageUrl;
  String visualMotif;

  void dispose() {
    titleCtrl.dispose();
    instructionCtrl.dispose();
    minutesCtrl.dispose();
  }
}

class _RecipeEditorScreenState extends State<RecipeEditorScreen> {
  late final AiVisualService _aiService;
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _prepCtrl;
  late final TextEditingController _cookCtrl;
  late final TextEditingController _servingsCtrl;
  late final TextEditingController _imageUrlCtrl;
  late final TextEditingController _ingredientsCtrl;
  late final TextEditingController _notesCtrl;
  final TextEditingController _customTagCtrl = TextEditingController();

  late Set<String> _selectedTags;
  late List<_EditableStep> _steps;
  bool _generatingCover = false;
  int? _generatingStepIndex;

  @override
  void initState() {
    super.initState();
    _aiService = widget.aiService ?? AiVisualService();
    final r = widget.existing;
    _titleCtrl = TextEditingController(text: r?.title ?? '');
    _prepCtrl = TextEditingController(text: '${r?.prepMinutes ?? 10}');
    _cookCtrl = TextEditingController(text: '${r?.cookMinutes ?? 20}');
    _servingsCtrl = TextEditingController(text: '${r?.baseServings ?? 4}');
    _imageUrlCtrl = TextEditingController(text: r?.imageUrl ?? '');
    _notesCtrl = TextEditingController(text: r?.notes ?? '');
    _ingredientsCtrl = TextEditingController(
      text: r == null
          ? ''
          : r.ingredients.map((i) {
              final q = i.formattedQuantity();
              return q.isEmpty ? i.name : '$q ${i.name}';
            }).join('\n'),
    );
    _selectedTags = <String>{
      if (r != null) ...r.tags,
      if (r != null && r.category.isNotEmpty) r.category,
      if (r == null) 'Weeknight',
    };

    if (r != null && r.steps.isNotEmpty) {
      _steps = r.steps
          .map(
            (s) => _EditableStep(
              titleCtrl: TextEditingController(text: s.title),
              instructionCtrl: TextEditingController(text: s.instruction),
              minutesCtrl: TextEditingController(
                text: s.durationSeconds != null
                    ? '${s.durationSeconds! ~/ 60}'
                    : '',
              ),
              imageUrl: s.imageUrl,
              visualMotif: s.visualMotif,
            ),
          )
          .toList();
    } else {
      _steps = <_EditableStep>[
        _EditableStep(
          titleCtrl: TextEditingController(text: 'Prepare ingredients'),
          instructionCtrl: TextEditingController(),
          minutesCtrl: TextEditingController(),
          visualMotif: 'prep',
        ),
        _EditableStep(
          titleCtrl: TextEditingController(text: 'Cook & serve'),
          instructionCtrl: TextEditingController(),
          minutesCtrl: TextEditingController(text: '15'),
          visualMotif: 'skillet',
        ),
      ];
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _prepCtrl.dispose();
    _cookCtrl.dispose();
    _servingsCtrl.dispose();
    _imageUrlCtrl.dispose();
    _ingredientsCtrl.dispose();
    _notesCtrl.dispose();
    _customTagCtrl.dispose();
    for (final s in _steps) {
      s.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDevicePhoto({int? stepIndex}) async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (!mounted) return;
      setState(() {
        if (stepIndex == null) {
          _imageUrlCtrl.text = dataUri;
        } else {
          _steps[stepIndex].imageUrl = dataUri;
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open photo picker on this device.')),
      );
    }
  }

  Future<void> _generateAiCover() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a recipe title first to generate a dish visual.')),
      );
      return;
    }
    setState(() => _generatingCover = true);
    try {
      final keyIngs = _ingredientsCtrl.text
          .split('\n')
          .map((l) => RecipeImporter.parseIngredientLine(l).name)
          .where((n) => n.isNotEmpty)
          .take(4)
          .toList();
      final prompt = AiVisualService.buildDishPrompt(title, keyIngredients: keyIngs);
      final url = await _aiService.generateImage(
        prompt: prompt,
        geminiApiKey: widget.store.geminiApiKey,
        seed: title.hashCode.abs() % 10000,
      );
      if (!mounted) return;
      setState(() {
        _imageUrlCtrl.text = url;
        _generatingCover = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _generatingCover = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not generate visual right now.')),
      );
    }
  }

  Future<void> _generateAiStepVisual(int index) async {
    final title = _titleCtrl.text.trim().isEmpty ? 'Home cooked dish' : _titleCtrl.text.trim();
    final step = _steps[index];
    final stepTitle = step.titleCtrl.text.trim().isEmpty
        ? 'Step ${index + 1}'
        : step.titleCtrl.text.trim();
    final instruction = step.instructionCtrl.text.trim().isEmpty
        ? stepTitle
        : step.instructionCtrl.text.trim();

    setState(() => _generatingStepIndex = index);
    try {
      final prompt = AiVisualService.buildStepPrompt(
        recipeTitle: title,
        stepTitle: stepTitle,
        instruction: instruction,
      );
      final url = await _aiService.generateImage(
        prompt: prompt,
        geminiApiKey: widget.store.geminiApiKey,
        seed: ('$title-$index-$stepTitle').hashCode.abs() % 10000,
      );
      if (!mounted) return;
      setState(() {
        _steps[index].imageUrl = url;
        _generatingStepIndex = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _generatingStepIndex = null);
    }
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a recipe title.')),
      );
      return;
    }

    final tags = _selectedTags.isEmpty ? <String>['Weeknight'] : _selectedTags.toList();
    final category = tags.first;
    final ingredients = _ingredientsCtrl.text
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .map(RecipeImporter.parseIngredientLine)
        .toList();

    final steps = <RecipeStep>[];
    for (var i = 0; i < _steps.length; i++) {
      final s = _steps[i];
      final instr = s.instructionCtrl.text.trim();
      final sTitle = s.titleCtrl.text.trim();
      if (instr.isEmpty && sTitle.isEmpty) continue;
      final mins = int.tryParse(s.minutesCtrl.text.trim());
      steps.add(
        RecipeStep(
          title: sTitle.isEmpty ? 'Step ${steps.length + 1}' : sTitle,
          instruction: instr.isEmpty ? sTitle : instr,
          durationSeconds: (mins != null && mins > 0) ? mins * 60 : null,
          timerLabel: (mins != null && mins > 0) ? (sTitle.isEmpty ? 'Step ${i + 1}' : sTitle) : null,
          imageUrl: s.imageUrl,
          visualMotif: inferStepMotif('$sTitle $instr'),
        ),
      );
    }

    final recipe = Recipe(
      id: widget.existing?.id ?? 'usr_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      category: category,
      tags: tags,
      prepMinutes: int.tryParse(_prepCtrl.text.trim()) ?? 10,
      cookMinutes: int.tryParse(_cookCtrl.text.trim()) ?? 20,
      baseServings: (int.tryParse(_servingsCtrl.text.trim()) ?? 4).clamp(1, 32),
      ingredients: ingredients,
      steps: steps.isEmpty
          ? const <RecipeStep>[
              RecipeStep(title: 'Cook', instruction: 'Prepare and serve.', visualMotif: 'plate'),
            ]
          : steps,
      notes: _notesCtrl.text.trim(),
      sourceUrl: widget.existing?.sourceUrl ?? '',
      imageUrl: _imageUrlCtrl.text.trim(),
      bookmarked: widget.existing?.bookmarked ?? false,
      accentHex: widget.existing?.accentHex ?? 0xFFD9C3A8,
      motif: widget.existing?.motif ?? 'plate',
    );

    widget.store.updateRecipe(recipe);
    Navigator.of(context).pop(recipe);
  }

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    final s = widget.store.strings;
    final allTags = <String>{...kPresetTags, ..._selectedTags}.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? s.newRecipe : s.editRecipe),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: Text(s.saveLabel),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: <Widget>[
          // Cover Visual + Device Photo Picker + AI Generator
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
                  accentHex: widget.existing?.accentHex ?? 0xFFD9C3A8,
                  motif: widget.existing?.motif ?? 'plate',
                  imageUrl: _imageUrlCtrl.text,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickDevicePhoto(),
                  icon: const Icon(Icons.photo_library_outlined, size: 17),
                  label: Text(s.pickPhoto),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _generatingCover ? null : _generateAiCover,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.terracotta,
                    side: BorderSide(color: c.terracotta),
                  ),
                  icon: _generatingCover
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome, size: 17),
                  label: Text(_generatingCover ? s.generating : s.aiDishVisual),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _imageUrlCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Cover Photo URL (optional)',
              hintText: 'https://... or tap Generate AI Dish Visual',
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Recipe Title',
              hintText: 'e.g. Creamy Wild Mushroom Risotto',
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _prepCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Prep (min)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _cookCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Cook (min)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _servingsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Serves'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'CATEGORIES & TAGS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: c.inkMuted,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allTags.map((tag) {
              final active = _selectedTags.contains(tag);
              return FilterChip(
                label: Text(tag),
                selected: active,
                onSelected: (sel) => setState(() {
                  if (sel) {
                    _selectedTags.add(tag);
                  } else if (_selectedTags.length > 1) {
                    _selectedTags.remove(tag);
                  }
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _customTagCtrl,
                  decoration: const InputDecoration(hintText: 'Add custom tag (e.g. Belgian, Brunch)...'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  final t = _customTagCtrl.text.trim();
                  if (t.isNotEmpty) {
                    setState(() {
                      _selectedTags.add(t);
                      _customTagCtrl.clear();
                    });
                  }
                },
                child: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            'INGREDIENTS (ONE PER LINE)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: c.inkMuted,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _ingredientsCtrl,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: '300 g arborio rice\n250 g mushrooms\n50 g unsalted butter',
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'COOKING STEPS & VISUALS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                  color: c.inkMuted,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _steps.add(
                      _EditableStep(
                        titleCtrl: TextEditingController(text: 'Step ${_steps.length + 1}'),
                        instructionCtrl: TextEditingController(),
                        minutesCtrl: TextEditingController(),
                      ),
                    );
                  });
                },
                style: TextButton.styleFrom(foregroundColor: c.terracotta),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Add Step'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...List<Widget>.generate(_steps.length, (i) {
            final step = _steps[i];
            final motif = inferStepMotif('${step.titleCtrl.text} ${step.instructionCtrl.text}');
            final isGen = _generatingStepIndex == i;
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          'STEP ${(i + 1).toString().padLeft(2, '0')}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: c.terracotta,
                          ),
                        ),
                        Row(
                          children: <Widget>[
                            IconButton(
                              tooltip: s.pickPhoto,
                              onPressed: () => _pickDevicePhoto(stepIndex: i),
                              icon: Icon(Icons.photo_library_outlined, size: 17, color: c.inkMuted),
                            ),
                            TextButton.icon(
                              onPressed: isGen ? null : () => _generateAiStepVisual(i),
                              style: TextButton.styleFrom(
                                foregroundColor: c.terracotta,
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                              ),
                              icon: const Icon(Icons.auto_awesome, size: 15),
                              label: Text(isGen ? '...' : 'AI'),
                            ),
                            if (_steps.length > 1)
                              IconButton(
                                tooltip: 'Remove step',
                                onPressed: () {
                                  setState(() {
                                    _steps[i].dispose();
                                    _steps.removeAt(i);
                                  });
                                },
                                icon: Icon(Icons.delete_outline, size: 18, color: c.inkMuted),
                              ),
                          ],
                        ),
                      ],
                    ),
                    StepVisualArt(
                      motif: motif,
                      stepNumber: i + 1,
                      imageUrl: step.imageUrl,
                      aspectRatio: 16 / 6,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: step.titleCtrl,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(labelText: 'Step heading'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 1,
                          child: TextField(
                            controller: step.minutesCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Min'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: step.instructionCtrl,
                      maxLines: 3,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Instruction',
                        hintText: 'Describe the step clearly...',
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          TextField(
            controller: _notesCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Cook\'s Notes (optional)',
              hintText: 'Tips, swaps, wine pairing...',
            ),
          ),
        ],
      ),
    );
  }
}
