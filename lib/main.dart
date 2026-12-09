import 'package:flutter/material.dart';

import 'app.dart';
import 'data/prefs_storage.dart';
import 'data/settings.dart';
import 'data/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await PrefsStorage.open() ?? MemoryStorage();
  final settings = AppSettings(storage);
  await settings.load();
  runApp(App(settings: settings));
}
