import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/mirepoix_strings.dart';
import '../../state/cookbook_store.dart';
import '../../theme/app_theme.dart';
import 'groceries_screen.dart';
import 'library_screen.dart';
import 'pantry_screen.dart';
import 'plan_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.store});

  final CookbookStore store;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tabIndex = 0;

  void _openSettingsSheet() {
    final c = HeirloomColors.of(context);
    final apiKeyCtrl = TextEditingController(text: widget.store.geminiApiKey);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return ListenableBuilder(
          listenable: widget.store,
          builder: (ctx, _) {
            final colors = HeirloomColors.of(ctx);
            final s = widget.store.strings;
            return SafeArea(
              child: Padding(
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(s.settingsTitle, style: MirepoixTheme.display(ctx, size: 21)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: colors.surfaceLow,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: colors.border),
                          ),
                          child: Text(
                            AppVersion.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.inkMuted,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.languageHeader,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: colors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<AppLocale>(
                      segments: const <ButtonSegment<AppLocale>>[
                        ButtonSegment<AppLocale>(value: AppLocale.en, label: Text('EN')),
                        ButtonSegment<AppLocale>(value: AppLocale.fr, label: Text('FR')),
                        ButtonSegment<AppLocale>(value: AppLocale.nl, label: Text('NL')),
                      ],
                      selected: <AppLocale>{widget.store.locale},
                      onSelectionChanged: (sel) => widget.store.setLocale(sel.first),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.appearanceHeader,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: colors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<ThemeMode>(
                      segments: const <ButtonSegment<ThemeMode>>[
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          label: Text('System'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          label: Text('Linen'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          label: Text('Cast Iron'),
                        ),
                      ],
                      selected: <ThemeMode>{widget.store.themeMode},
                      onSelectionChanged: (s) => widget.store.setThemeMode(s.first),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'AI VISUALS (OPTIONAL GEMINI / IMAGEN KEY)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: colors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: apiKeyCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              hintText: 'Leave blank for free zero-key mode',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await widget.store.setGeminiApiKey(apiKeyCtrl.text);
                            if (!mounted) return;
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  widget.store.geminiApiKey.isEmpty
                                      ? 'Switched to zero-key AI visuals'
                                      : 'Saved Gemini/Imagen key locally on device',
                                ),
                              ),
                            );
                          },
                          child: const Text('Save'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final nav = Navigator.of(ctx);
                        final json = widget.store.exportBackupJson();
                        await Clipboard.setData(ClipboardData(text: json));
                        if (!mounted) return;
                        nav.pop();
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Copied offline cookbook JSON backup to clipboard'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_all_outlined, size: 18),
                      label: const Text('Copy Cookbook JSON Backup'),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${s.offlineFooter} · ${AppVersion.label}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.inkMuted,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final screens = <Widget>[
          LibraryScreen(
            store: widget.store,
            onOpenSettings: _openSettingsSheet,
          ),
          PlanScreen(
            store: widget.store,
            onGoToGroceries: () => setState(() => _tabIndex = 2),
          ),
          GroceriesScreen(store: widget.store),
          PantryScreen(
            store: widget.store,
            onGoToGroceries: () => setState(() => _tabIndex = 2),
          ),
        ];

        final badge = widget.store.uncheckedGroceryCount;
        final s = widget.store.strings;

        return Scaffold(
          body: IndexedStack(index: _tabIndex, children: screens),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _NavItem(
                        icon: Icons.menu_book_outlined,
                        activeIcon: Icons.menu_book,
                        label: s.tabRecipes,
                        active: _tabIndex == 0,
                        onTap: () => setState(() => _tabIndex = 0),
                      ),
                    ),
                    Expanded(
                      child: _NavItem(
                        icon: Icons.calendar_today_outlined,
                        activeIcon: Icons.calendar_today,
                        label: s.tabPlan,
                        active: _tabIndex == 1,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                    ),
                    Expanded(
                      child: _NavItem(
                        icon: Icons.shopping_cart_outlined,
                        activeIcon: Icons.shopping_cart,
                        label: s.tabGroceries,
                        badgeCount: badge,
                        active: _tabIndex == 2,
                        onTap: () => setState(() => _tabIndex = 2),
                      ),
                    ),
                    Expanded(
                      child: _NavItem(
                        icon: Icons.kitchen_outlined,
                        activeIcon: Icons.kitchen,
                        label: s.tabPantry,
                        active: _tabIndex == 3,
                        onTap: () => setState(() => _tabIndex = 3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: active ? c.terracotta : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Icon(
                  active ? activeIcon : icon,
                  size: 20,
                  color: active ? c.onAccent : c.inkMuted,
                ),
                if (badgeCount > 0 && !active)
                  Positioned(
                    right: -10,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: c.terracotta,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: c.onAccent,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: active ? c.onAccent : c.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
