
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/ui/auth_gate.dart';

class RebilionApp extends StatelessWidget {
  const RebilionApp({
    super.key,
    required this.authRepository,
    required this.themeController,
  });

  final AuthRepository authRepository;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: themeController,
      builder: (context, child) {
        return MaterialApp(
          title: 'Rebilion',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeController.themeMode,
          home: AuthGate(
            authRepository: authRepository,
            themeController: themeController,
          ),
        );
      },
    );
  }
}
