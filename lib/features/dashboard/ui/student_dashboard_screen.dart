
import 'package:flutter/material.dart';

import '../../academic_complaints/academic_complaint_screen.dart';
import '../../academic_complaints/my_complaints_screen.dart';
import '../../infrastructure/infrastructure_complaint_screen.dart';
import '../../infrastructure/infrastructure_board_screen.dart';
import '../../notices/notices_screen.dart';
import '../../../core/theme/theme_controller.dart';
import '../../auth/data/auth_repository.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({
    super.key,
    required this.authRepository,
    required this.themeController,
  });

  final AuthRepository authRepository;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    final email = authRepository.currentUser?.email ?? 'Student';
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'REBILION',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          PopupMenuButton<ThemeMode>(
            icon: const Icon(Icons.palette_outlined),
            onSelected: themeController.setMode,
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: ThemeMode.system,
                child: Text('System theme'),
              ),
              PopupMenuItem(
                value: ThemeMode.light,
                child: Text('Light theme'),
              ),
              PopupMenuItem(
                value: ThemeMode.dark,
                child: Text('Dark theme'),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: authRepository.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Hello, Student 👋',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              email,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF243B6B),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.campaign_outlined,
                    color: Colors.white,
                    size: 30,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Your campus. Your voice.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Raise concerns, share feedback and stay informed.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),
            Text(
              'Services',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),

            _DashboardTile(
              icon: Icons.school_outlined,
              title: 'Academic Complaints',
              subtitle: 'Report academic-related concerns confidentially.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AcademicComplaintScreen(
                      authRepository: authRepository,
                    ),
                  ),
                );
              },
            ),

            _DashboardTile(
              icon: Icons.apartment_outlined,
              title: 'Infrastructure Complaints',
              subtitle: 'Report campus facilities and infrastructure issues.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => InfrastructureComplaintScreen(
                      authRepository: authRepository,
                    ),
                  ),
                );
              },
            ),

            _DashboardTile(
              icon: Icons.how_to_vote_outlined,
              title: 'Infrastructure Community Board',
              subtitle:
                  'View campus issues, vote and support important complaints.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const InfrastructureBoardScreen(),
                  ),
                );
              },
            ),

            _DashboardTile(
              icon: Icons.notifications_active_outlined,
              title: 'Notices',
              subtitle: 'View college-wide and department announcements.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NoticesScreen(),
                  ),
                );
              },
            ),

            _DashboardTile(
              icon: Icons.track_changes_outlined,
              title: 'My Complaints',
              subtitle: 'Follow the progress of your submitted complaints.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyComplaintsScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            icon,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(subtitle),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
