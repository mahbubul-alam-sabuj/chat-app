import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nes_ui/nes_ui.dart';

import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/home/presentation/pages/home_page.dart';

class MooTalkApp extends ConsumerWidget {
  const MooTalkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);

    final baseTheme = flutterNesTheme(
      brightness: Brightness.dark,
      primaryColor: const Color(0xFF8B5CF6),
      nesButtonTheme: const NesButtonTheme(
        normal: Color(0xFF151A2E),
        primary: Color(0xFF8B5CF6),
        success: Color(0xFF22D3EE),
        warning: Color(0xFFFF4D8D),
        error: Color(0xFFFF4D8D),
        lightLabelColor: Color(0xFFE6EAF2),
        darkLabelColor: Color(0xFF0B1020),
        lightIconTheme: NesIconTheme(
          primary: Color(0xFFE6EAF2),
          secondary: Color(0xFF0B1020),
          accent: Color(0xFF22D3EE),
          shadow: Color(0xFF151A2E),
        ),
        darkIconTheme: NesIconTheme(
          primary: Color(0xFF0B1020),
          secondary: Color(0xFFE6EAF2),
          accent: Color(0xFF22D3EE),
          shadow: Color(0xFF151A2E),
        ),
      ),
      nesInputDecorationTheme: const NesInputDecorationTheme(
        labelStyle: TextStyle(color: Color(0xFFE6EAF2)),
        borderColor: Color(0xFF8B5CF6),
        enabledBorderColor: Color(0xFF22D3EE),
        focusedBorderColor: Color(0xFF8B5CF6),
        errorBorderColor: Color(0xFFFF4D8D),
        focusedErrorBorderColor: Color(0xFFFF4D8D),
      ),
    );

    final theme = baseTheme.copyWith(
      colorScheme: baseTheme.colorScheme.copyWith(
        primary: const Color(0xFF8B5CF6),
        secondary: const Color(0xFF22D3EE),
        tertiary: const Color(0xFFFF4D8D),
        surface: const Color(0xFF151A2E),
        onSurface: const Color(0xFFE6EAF2),
        onPrimary: const Color(0xFFE6EAF2),
        onSecondary: const Color(0xFF0B1020),
      ),
      scaffoldBackgroundColor: const Color(0xFF0B1020),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF151A2E),
        foregroundColor: Color(0xFFE6EAF2),
      ),
      textTheme: baseTheme.textTheme.apply(
        bodyColor: const Color(0xFFE6EAF2),
        displayColor: const Color(0xFFE6EAF2),
      ),
    );

    return MaterialApp(
      title: 'Moo Talk',
      theme: theme,
      debugShowCheckedModeBanner: false,
      home: authState.when(
        data: (user) {
          if (user == null) {
            return const LoginPage();
          }
          return const HomePage();
        },
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (error, stack) =>
            Scaffold(body: Center(child: Text('Auth error: $error'))),
      ),
    );
  }
}
