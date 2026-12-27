import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirepoix/main.dart';
import 'package:mirepoix/state/cookbook_store.dart';
import 'package:mirepoix/ui/screens/pantry_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('Full offline cookbook flow: Library -> Detail Scaler -> Pantry Complete List -> Groceries', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = CookbookStore();
    await store.load();

    await tester.pumpWidget(MirepoixApp(store: store));
    await tester.pumpAndSettle();

    // 1. Recipe Library renders with Tonight's Plan & seeded recipes
    expect(find.text('Mirepoix'), findsOneWidget);
    expect(find.text('Brown Butter Sage Gnocchi'), findsOneWidget);

    // 2. Open Recipe Detail & test live serving scaler (4 -> 5 rescales 500 g -> 625 g)
    await tester.tap(find.text('Brown Butter Sage Gnocchi'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('servings_count')), findsOneWidget);
    await tester.tap(find.byKey(const Key('servings_inc')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('625 g'), 180);
    expect(find.text('625 g'), findsOneWidget);

    // 3. Enter Hands-Free Cook Mode (verifies per-step visual image renders too)
    await tester.tap(find.text('Start Cook Mode'));
    await tester.pumpAndSettle();
    expect(find.text('STEP 01 OF 03'), findsOneWidget);
    expect(find.text('STEP 01 · SIMMER & BOIL'), findsOneWidget);

    // Exit Cook Mode and Detail back to Shell
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 4. Switch to Pantry & "What Can I Cook?"
    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();

    expect(find.textContaining('READY TO COOK NOW'), findsOneWidget);
    expect(find.text('Cacio e Pepe'), findsOneWidget);
    expect(find.text('ALMOST THERE · COMPLETE THE LIST'), findsOneWidget);

    // 5. Tap "+ Add fresh sage to Groceries" to complete missing ingredient
    final pantryList = find.descendant(
      of: find.byType(PantryScreen),
      matching: find.byType(Scrollable),
    ).first;
    await tester.scrollUntilVisible(
      find.text('+ Add fresh sage to Groceries'),
      200,
      scrollable: pantryList,
    );
    await tester.ensureVisible(find.text('+ Add fresh sage to Groceries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Add fresh sage to Groceries'));
    await tester.pumpAndSettle();

    // 6. Verify Groceries tab shows Fresh sage
    await tester.tap(find.text('Groceries').last);
    await tester.pumpAndSettle();
    expect(find.text('Fresh sage'), findsWidgets);
  });
}
