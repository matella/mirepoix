import 'package:flutter/material.dart';

import 'state/cookbook_store.dart';
import 'theme/app_theme.dart';
import 'ui/screens/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = CookbookStore();
  await store.load();
  runApp(MirepoixApp(store: store));
}

class MirepoixApp extends StatelessWidget {
  const MirepoixApp({super.key, required this.store});

  final CookbookStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'Mirepoix',
          debugShowCheckedModeBanner: false,
          theme: MirepoixTheme.build(Brightness.light),
          darkTheme: MirepoixTheme.build(Brightness.dark),
          themeMode: store.themeMode,
          home: AppShell(store: store),
        );
      },
    );
  }
}
