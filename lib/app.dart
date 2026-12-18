import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/sovereign_theme.dart';
import 'features/game/game_controller.dart';
import 'features/intro/cinematic_intro_screen.dart';

class SovereignApp extends ConsumerWidget {
  const SovereignApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(darkModeProvider);
    return MaterialApp(
      title: 'Sovereign: Ash & Crown',
      debugShowCheckedModeBanner: false,
      theme: SovereignTheme.light(),
      darkTheme: SovereignTheme.dark(),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const CinematicIntroScreen(),
    );
  }
}
