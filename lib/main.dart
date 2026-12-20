
import 'package:flutter/material.dart';

import 'app/rebilion_app.dart';
import 'app/startup_error_screen.dart';
import 'core/constants/app_config.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/theme_controller.dart';
import 'features/auth/data/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final themeController = ThemeController();
  await themeController.load();

  if (!AppConfig.isConfigured) {
    runApp(
      const StartupErrorScreen(
        message:
            'Supabase configuration is missing. Check config/dev.json '
            'and launch with --dart-define-from-file=config/dev.json.',
      ),
    );
    return;
  }

  try {
    await SupabaseService.initialize();

    final authRepository = AuthRepository();

    runApp(
      RebilionApp(
        authRepository: authRepository,
        themeController: themeController,
      ),
    );
  } catch (error) {
    runApp(
      StartupErrorScreen(
        message: 'Unable to initialize Supabase: $error',
      ),
    );
  }
}
