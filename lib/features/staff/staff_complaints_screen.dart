
import 'package:flutter/material.dart';

import '../../core/services/supabase_service.dart';

class StaffComplaintsScreen extends StatefulWidget {
  const StaffComplaintsScreen({super.key});

  @override
  State<StaffComplaintsScreen> createState() =>
      _StaffComplaintsScreenState();
}

class _StaffComplaintsScreenState
    extends State<StaffComplaintsScreen> {
  late Future<Map<String, dynamic>> _profileFuture;

  final Set<String> _updating = {};

  static const List<String> _statuses = [
    'submitted',
    'acknowledged',
    'assigned',
    'in_progress',
    'resolved',
  ];

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<Map<String, dynamic>> _loadProfile() async {
    final client = SupabaseService.client;
    final user = client.auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in again.');
    }

    final result = await client
        .from('profiles')
        .select('role, department_id')
        .eq('id', user.id)
        .single();

    return {
      'id': user.id,
      'role': result['role']?.toString() ?? '',
      'department_id': result['department_id']?.toString(),
    };
  }

  String _formatLabel(String value) {
    return value
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'resolved':
        return Colors.green;
      case 'in_progress':
        return Colors.blue;
      case 'assigned':
        return Colors.deepPurple;
      case 'acknowledged':
        return Colors.orange;
      default:
        return Colors.blueGrey;
    }
  }

  String? _nextStatus(String currentStatus) {
    final index = _statuses.indexOf(currentStatus);

    if (index < 0 || index >= _statuses.length - 1) {
      return null;
    }

    return _statuses[index + 1];
  }

  bool _canManage(
    Map<String, dynamic> complaint,
    Map<String, dynamic> profile,
  ) {
    final role = profile['role']?.toString();
    final userId = profile['id']?.toString();
    final departmentId = profile['department_id']?.toString();

    final type = complaint['type']?.toString();
    final assigneeId = complaint['assignee_id']?.toString();
    final accusedId = complaint['accused_id']?.toString();
    final complaintDepartment =
        complaint['department_id']?.toString();

    final held =
        complaint['held_for_independent_review'] == true;

    if (held || accusedId == userId) {
      return false;
    }

    if (type == 'academic') {
      return assigneeId == userId ||
          (accusedId == null &&
              role == 'hod' &&
              complaintDepartment == departmentId);
    }

    if (type == 'infrastructure') {
      return (role == 'hod' &&
              complaintDepartment == departmentId) ||
          role == 'dean' ||
          role == 'principal';
    }

    return false;
  }

  Future<void> _advanceStatus(
    Map<String, dynamic> complaint,
    String nextStatus,
  ) async {
    final id = complaint['id'].toString();

    String note = '';

    final messenger = ScaffoldMessenger.of(context);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            'Update to ${_formatLabel(nextStatus)}',
          ),
          content: TextField(
            maxLength: 500,
            maxLines: 3,
            onChanged: (value) {
              note = value;
            },
            decoration: const InputDecoration(
              labelText: 'Staff update note (optional)',
              hintText: 'Describe the progress, if needed',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  note.trim(),
                );
              },
              child: const Text('Confirm Update'),
            ),
          ],
        );
      },
    );

    if (!mounted || result == null) return;

    setState(() {
      _updating.add(id);
    });

    try {
      await SupabaseService.client.rpc(
        'advance_complaint_status',
        params: {
          'p_complaint_id': id,
          'p_new_status': nextStatus,
          'p_note': result.isEmpty ? null : result,
        },
      );

      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Complaint updated to ${_formatLabel(nextStatus)}.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text('Status update failed: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _updating.remove(id);
        });
      }
    }
  }

  Widget _buildComplaintCard(
    Map<String, dynamic> complaint,
    Map<String, dynamic> profile,
  ) {
    final theme = Theme.of(context);

    final id = complaint['id'].toString();

    final title =
        complaint['title']?.toString() ?? 'Untitled complaint';

    final description =
        complaint['description']?.toString() ?? '';

    final type = complaint['type']?.toString() ?? '';

    final category =
        complaint['category']?.toString() ?? 'Other';

    final status =
        complaint['status']?.toString() ?? 'submitted';

    final nextStatus = _nextStatus(status);

    final canManage = _canManage(complaint, profile);

    final isUpdating = _updating.contains(id);

    final isSafetyCritical =
        complaint['is_safety_critical'] == true;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSafetyCritical)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.red,
                      size: 18,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'SAFETY CRITICAL',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(description),

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  label: Text(type.toUpperCase()),
                ),
                Chip(
                  label: Text(category),
                ),
                Chip(
                  label: Text(_formatLabel(status)),
                  backgroundColor:
                      _statusColor(status).withValues(alpha: 0.12),
                  labelStyle: TextStyle(
                    color: _statusColor(status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const Divider(height: 24),

            if (canManage && nextStatus != null)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isUpdating
                      ? null
                      : () => _advanceStatus(
                            complaint,
                            nextStatus,
                          ),
                  icon: isUpdating
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.arrow_forward),
                  label: Text(
                    isUpdating
                        ? 'Updating...'
                        : 'Move to ${_formatLabel(nextStatus)}',
                  ),
                ),
              )
            else if (canManage && nextStatus == null)
              const Text(
                'Complaint resolved.',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              )
            else
              Text(
                'View only. You cannot update this complaint.',
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _refreshProfile() async {
    setState(() {
      _profileFuture = _loadProfile();
    });

    await _profileFuture;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Complaint Inbox'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refreshProfile,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profileFuture,
        builder: (context, profileSnapshot) {
          if (profileSnapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (profileSnapshot.hasError ||
              !profileSnapshot.hasData) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Unable to load your staff profile.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _refreshProfile,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final profile = profileSnapshot.data!;

          final role = profile['role'].toString();

          if (![
            'mentor',
            'hod',
            'dean',
            'principal',
          ].contains(role)) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Access denied. This screen is for authorised staff.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return StreamBuilder<List<Map<String, dynamic>>>(
            stream: SupabaseService.client
                .from('complaints')
                .stream(primaryKey: ['id'])
                .order('created_at', ascending: false)
                .map(
                  (rows) => rows
                      .map(
                        (row) => Map<String, dynamic>.from(row),
                      )
                      .toList(),
                ),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text(
                    'Unable to load authorised complaints.',
                  ),
                );
              }

              if (snapshot.connectionState ==
                      ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final complaints = snapshot.data ?? [];

              if (complaints.isEmpty) {
                return RefreshIndicator(
                  onRefresh: () async {},
                  child: ListView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 150),
                      Icon(
                        Icons.inbox_outlined,
                        size: 54,
                      ),
                      SizedBox(height: 12),
                      Center(
                        child: Text(
                          'No complaints are currently available to you.',
                        ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async {},
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      '${_formatLabel(role)} Dashboard',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Complaints available under your permissions.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    ...complaints.map(
                      (complaint) => _buildComplaintCard(
                        complaint,
                        profile,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
