import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nawati/core/local_db/objectbox_db.dart';
import 'package:nawati/core/navigation/router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ObjectboxDb db = await ObjectboxDb.create();
  runApp(
    ProviderScope(
      overrides: [objectboxDbProvider.overrideWithValue(db)],
      child: NawatiApp(),
    ),
  );
}

class NawatiApp extends ConsumerWidget {
  const NawatiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      routerConfig: router,
      title: 'Nawati',
      theme: ThemeData(primarySwatch: Colors.blue),
    );
  }
}
