import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'screens/shell.dart';
import 'services/licence.dart';
import 'store.dart';
import 'ui/theme/lb_theme.dart';

const appVersion = '1.3.1';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = ShipStore();
  await migrateOldData();
  await store.load();
  if (!kIsWeb) await licence.load();
  licence.addListener(syncWindowTitle);
  syncWindowTitle();
  runApp(LoadbookApp(store: store));
}

class LoadbookApp extends StatelessWidget {
  final ShipStore store;
  const LoadbookApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, licence]),
    builder: (context, _) => MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      // System: Day for a light device, Dusk for a dark one.
      theme: buildLbTheme(store.paletteFor(Brightness.light, lbDefaultPalette)),
      darkTheme: buildLbTheme(
        store.paletteFor(Brightness.dark, lbDefaultPalette),
      ),
      themeMode: store.themeChoice == ThemeChoice.system
          ? ThemeMode.system
          : ThemeMode.light,
      home: AppShell(store: store),
    ),
  );
}
