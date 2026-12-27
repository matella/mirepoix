import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/recipe.dart';
import '../../theme/app_theme.dart';
import '../widgets/step_visual_art.dart';

class CookModeScreen extends StatefulWidget {
  const CookModeScreen({
    super.key,
    required this.recipe,
    this.servings,
  });

  final Recipe recipe;
  final int? servings;

  @override
  State<CookModeScreen> createState() => _CookModeScreenState();
}

class _CookModeScreenState extends State<CookModeScreen> {
  int _stepIndex = 0;
  Timer? _ticker;
  int? _activeTimerSeconds;
  String _activeTimerLabel = '';
  bool _timerRunning = false;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startTimer(int seconds, String label) {
    _ticker?.cancel();
    setState(() {
      _activeTimerSeconds = seconds;
      _activeTimerLabel = label;
      _timerRunning = true;
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_timerRunning) return;
      setState(() {
        if ((_activeTimerSeconds ?? 0) > 0) {
          _activeTimerSeconds = _activeTimerSeconds! - 1;
        } else {
          _timerRunning = false;
          _ticker?.cancel();
        }
      });
    });
  }

  void _toggleTimer() {
    if (_activeTimerSeconds == null) return;
    setState(() => _timerRunning = !_timerRunning);
  }

  String _formatClock(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _showIngredientsSheet() {
    final scale = (widget.servings ?? widget.recipe.baseServings) /
        widget.recipe.baseServings;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: HeirloomColors.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final c = HeirloomColors.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('Recipe Ingredients', style: MirepoixTheme.display(ctx, size: 20)),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: Icon(Icons.close, color: c.inkMuted),
                  ),
                ],
              ),
              const Divider(),
              ...widget.recipe.ingredients.map(
                (ing) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        ing.formattedQuantity(scale),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          ing.name,
                          textAlign: TextAlign.end,
                          style: TextStyle(color: c.inkMuted),
                        ),
                      ),
                    ],
                  ),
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
    final steps = widget.recipe.steps;
    final step = steps[_stepIndex];
    final progress = (_stepIndex + 1) / steps.length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  IconButton(
                    tooltip: 'Exit Cook Mode',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: c.ink),
                  ),
                  Column(
                    children: <Widget>[
                      Text(
                        'STEP ${(_stepIndex + 1).toString().padLeft(2, '0')} OF ${steps.length.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: c.ink,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: c.sage,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Cook Focus',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: c.sage,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  OutlinedButton(
                    onPressed: _showIngredientsSheet,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text('Ingredients', style: TextStyle(fontSize: 12.5)),
                  ),
                ],
              ),
            ),
            // 3px Terracotta progress hairline
            LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              backgroundColor: c.border,
              valueColor: AlwaysStoppedAnimation<Color>(c.terracotta),
            ),
            // Main counter-readable step card
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        StepVisualArt(
                          motif: step.visualMotif,
                          stepNumber: _stepIndex + 1,
                          imageUrl: step.imageUrl,
                          accentHex: widget.recipe.accentHex,
                          aspectRatio: 16 / 8,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          step.title.isEmpty
                              ? 'Step ${_stepIndex + 1}'
                              : step.title,
                          style: MirepoixTheme.display(context, size: 25, height: 1.2),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          step.instruction,
                          style: TextStyle(
                            fontSize: 19,
                            height: 1.55,
                            color: c.ink,
                          ),
                        ),
                        if (step.ingredientsHint.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 18),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: c.canvas,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: c.border),
                            ),
                            child: Text(
                              step.ingredientsHint,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: c.inkMuted,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                        if (step.durationSeconds != null) ...<Widget>[
                          const SizedBox(height: 20),
                          OutlinedButton.icon(
                            onPressed: () => _startTimer(
                              step.durationSeconds!,
                              step.timerLabel ?? step.title,
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: c.terracotta,
                              side: BorderSide(color: c.terracotta),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            icon: const Icon(Icons.timer_outlined, size: 18),
                            label: Text(
                              'Start ${_formatClock(step.durationSeconds!)} Timer',
                              style: const TextStyle(
                                fontFeatures: <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Pinned Bottom Active Kitchen Timer + Step Navigation
            Container(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (_activeTimerSeconds != null) ...<Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: _timerRunning ? c.terracotta : c.inkMuted,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _activeTimerLabel,
                              style: TextStyle(fontSize: 13.5, color: c.inkMuted),
                            ),
                            Text(' · ', style: TextStyle(color: c.border)),
                            Text(
                              _formatClock(_activeTimerSeconds!),
                              style: MirepoixTheme.display(context, size: 20).copyWith(
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        FilledButton.icon(
                          onPressed: _toggleTimer,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          icon: Icon(
                            _timerRunning ? Icons.pause : Icons.play_arrow,
                            size: 16,
                          ),
                          label: Text(_timerRunning ? 'Pause' : 'Resume'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: c.border),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _stepIndex > 0
                              ? () => setState(() => _stepIndex--)
                              : null,
                          icon: const Icon(Icons.arrow_back, size: 18),
                          label: const Text('Prev'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _stepIndex < steps.length - 1
                              ? () => setState(() => _stepIndex++)
                              : () => Navigator.of(context).pop(),
                          icon: Icon(
                            _stepIndex < steps.length - 1
                                ? Icons.arrow_forward
                                : Icons.check,
                            size: 18,
                          ),
                          label: Text(
                            _stepIndex < steps.length - 1 ? 'Next Step' : 'Done',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
