
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/theme_controller.dart';
import '../../dashboard/ui/student_dashboard_screen.dart';
import '../../staff/staff_dashboard_screen.dart';
import '../data/auth_repository.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.authRepository,
    required this.themeController,
  });

  final AuthRepository authRepository;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: authRepository.authChanges,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Authentication error. Please restart the app.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final session = snapshot.data?.session ??
            SupabaseService.client.auth.currentSession;

        if (session == null) {
          return LoginScreen(
            authRepository: authRepository,
          );
        }

        return _RoleGate(
          key: ValueKey(session.user.id),
          authRepository: authRepository,
          themeController: themeController,
        );
      },
    );
  }
}

class _RoleGate extends StatefulWidget {
  const _RoleGate({
    super.key,
    required this.authRepository,
    required this.themeController,
  });

  final AuthRepository authRepository;
  final ThemeController themeController;

  @override
  State<_RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<_RoleGate> {
  late Future<String> _roleFuture;

  @override
  void initState() {
    super.initState();
    _roleFuture = _loadRole();
  }

  Future<String> _loadRole() async {
    final user = SupabaseService.client.auth.currentUser;

    if (user == null) {
      throw Exception(
        'Your session has expired. Please sign in again.',
      );
    }

    final profile = await SupabaseService.client
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .single();

    return profile['role']?.toString().toLowerCase().trim() ?? '';
  }

  void _retryLoadingRole() {
    setState(() {
      _roleFuture = _loadRole();
    });
  }

  Future<void> _signOut() async {
    try {
      await widget.authRepository.signOut();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign out failed: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _roleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Unable to load your account profile.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _retryLoadingRole,
                      child: const Text('Retry'),
                    ),
                    TextButton(
                      onPressed: _signOut,
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final role = snapshot.data ?? '';

        if (role == 'student') {
          return StudentDashboardScreen(
            authRepository: widget.authRepository,
            themeController: widget.themeController,
          );
        }

        const staffRoles = {
          'mentor',
          'hod',
          'dean',
          'principal',
        };

        if (staffRoles.contains(role)) {
          return StaffDashboardScreen(
            authRepository: widget.authRepository,
          );
        }

        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_off_outlined,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Your account has an unrecognized role.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Role: ${role.isEmpty ? "Not assigned" : role}',
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: _signOut,
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
