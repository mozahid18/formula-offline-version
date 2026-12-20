import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'features/question_bank/database.dart';
import 'routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final prefs = await SharedPreferences.getInstance();
    introSeenCache = prefs.getBool('intro_seen') ?? false;
  } catch (_) {
    introSeenCache = false;
  }

  await QbSeeder.seedIfNeeded();

  runApp(const ProviderScope(child: MyApp()));
}