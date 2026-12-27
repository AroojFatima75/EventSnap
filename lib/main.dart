import 'package:flutter/material.dart';

import 'config.dart';
import 'data/demo_repo.dart';
import 'data/prefs_store.dart';
import 'data/repo.dart';
import 'data/supabase_repo.dart';
import 'screens/start.dart';
import 'theme.dart';
import 'widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final Repo repo = isDemo
      ? DemoRepo()
      : SupabaseRepo(url: supabaseUrl, anonKey: supabaseAnonKey, store: PrefsStore());
  runApp(EventSnapApp(repo: repo));
}

class EventSnapApp extends StatelessWidget {
  const EventSnapApp({super.key, required this.repo});
  final Repo repo;

  @override
  Widget build(BuildContext context) => AppScope(
        repo: repo,
        child: MaterialApp(
          title: 'EventSnap',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: const SplashScreen(),
        ),
      );
}
