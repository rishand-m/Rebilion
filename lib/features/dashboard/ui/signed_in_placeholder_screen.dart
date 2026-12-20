
import 'package:flutter/material.dart';


import '../../../core/theme/theme_controller.dart';
import '../../auth/data/auth_repository.dart';

class SignedInPlaceholderScreen extends StatelessWidget {
  const SignedInPlaceholderScreen({
    super.key,
    required this.authRepository,
    required this.themeController,
  });

  final AuthRepository authRepository;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    final email = authRepository.currentUser?.email ?? 'Unknown user';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rebilion'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: authRepository.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle_outline,
                size: 64,
                color: Colors.green,
              ),
              const SizedBox(height: 16),
              Text(
                'Foundation ready',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'You are signed in to Rebilion.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                email,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              const Text('Theme preference'),
              const SizedBox(height: 12),
              DropdownButton<ThemeMode>(
                value: themeController.themeMode,
                items: const [
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text('System'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text('Light'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Text('Dark'),
                  ),
                ],
                onChanged: (mode) {
                  if (mode != null) {
                    themeController.setMode(mode);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

