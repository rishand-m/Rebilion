import 'package:flutter/material.dart';

import '../../core/services/supabase_service.dart';
import '../auth/data/auth_repository.dart';
import '../../shared/complaint_attachments_gallery.dart';

class StaffComplaintsScreen extends StatefulWidget {
  const StaffComplaintsScreen({
    super.key,
    required this.authRepository,
  });

  final AuthRepository authRepository;

  @override
  State<StaffComplaintsScreen> createState() =>
      _StaffComplaintsScreenState();
}

class _StaffComplaintsScreenState
    extends State<StaffComplaintsScreen> {
  late Future<Map<String, dynamic>> _profileFuture;
  late Stream<List<Map<String, dynamic>>> _complaintsStream;

  final TextEditingController _searchController =
      TextEditingController();

  final Set<String> _updating = {};
  final Map<String, Future<List<Map<String, dynamic>>>>
      _historyFutures = {};

  bool _signingOut = false;

  String _typeFilter = 'all';
  String _statusFilter = 'all';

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
    _complaintsStream = _createComplaintsStream();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Stream<List<Map<String, dynamic>>> _createComplaintsStream() {
    return SupabaseService.client
        .from('complaints')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map(
          (rows) => rows
              .map(
                (row) => Map<String, dynamic>.from(row),
              )
              .toList(),
        );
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

  Future<void> _refreshInbox() async {
    final profileFuture = _loadProfile();

    setState(() {
      _profileFuture = profileFuture;
      _complaintsStream = _createComplaintsStream();
      _historyFutures.clear();
    });

    try {
      await profileFuture;
    } catch (_) {
      // The profile error is displayed by the FutureBuilder.
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Are you sure you want to sign out of Rebilion?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _signingOut = true;
    });

    try {
      await widget.authRepository.signOut();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign out failed: $error'),
        ),
      );

      setState(() {
        _signingOut = false;
      });
    }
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
    final departmentId =
        profile['department_id']?.toString();

    final type = complaint['type']?.toString();
    final assigneeId =
        complaint['assignee_id']?.toString();
    final accusedId =
        complaint['accused_id']?.toString();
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
              onPressed: () =>
                  Navigator.pop(dialogContext),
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

      _historyFutures.remove(id);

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

  Future<List<Map<String, dynamic>>> _loadHistory(
    String complaintId,
  ) async {
    final rows = await SupabaseService.client
        .from('complaint_status_history')
        .select('status, note, created_at')
        .eq('complaint_id', complaintId)
        .order('created_at', ascending: false);

    return rows
        .map(
          (row) => Map<String, dynamic>.from(row),
        )
        .toList();
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());
    if (date == null) return 'Date unavailable';

    final local = date.toLocal();

    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();

    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';

    return '$day/$month/$year at $hour:$minute $period';
  }

  Widget _buildHistory(String complaintId) {
    final historyFuture = _historyFutures[complaintId];

    if (historyFuture == null) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Text('Loading history...'),
      );
    }

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: historyFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Unable to load status history: ${snapshot.error}',
            ),
          );
        }

        final history = snapshot.data ?? [];

        if (history.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Text('No status history available.'),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: history.map((entry) {
            final status =
                entry['status']?.toString() ?? 'unknown';
            final note = entry['note']?.toString() ?? '';

            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.history,
                color: _statusColor(status),
              ),
              title: Text(
                _formatLabel(status),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_formatDate(entry['created_at'])),
                  if (note.trim().isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text('Note: $note'),
                  ],
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  List<Map<String, dynamic>> _filterComplaints(
    List<Map<String, dynamic>> complaints,
  ) {
    final query = _searchController.text.trim().toLowerCase();

    return complaints.where((complaint) {
      final type =
          complaint['type']?.toString().toLowerCase() ?? '';
      final status =
          complaint['status']?.toString().toLowerCase() ?? '';

      final title =
          complaint['title']?.toString().toLowerCase() ?? '';
      final description =
          complaint['description']?.toString().toLowerCase() ?? '';

      final matchesType =
          _typeFilter == 'all' || type == _typeFilter;

      final matchesStatus =
          _statusFilter == 'all' || status == _statusFilter;

      final matchesSearch = query.isEmpty ||
          title.contains(query) ||
          description.contains(query);

      return matchesType && matchesStatus && matchesSearch;
    }).toList();
  }

  Widget _buildFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search title or description',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.clear),
                  ),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _typeFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Complaint type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text('All types'),
                  ),
                  DropdownMenuItem(
                    value: 'academic',
                    child: Text('Academic'),
                  ),
                  DropdownMenuItem(
                    value: 'infrastructure',
                    child: Text('Infrastructure'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _typeFilter = value;
                  });
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _statusFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(
                    value: 'all',
                    child: Text('All statuses'),
                  ),
                  ..._statuses.map(
                    (status) => DropdownMenuItem(
                      value: status,
                      child: Text(_formatLabel(status)),
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _statusFilter = value;
                  });
                },
              ),
            ),
          ],
        ),
      ],
    );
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

            ComplaintAttachmentsGallery(
              complaintId: id,
            ),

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
            const SizedBox(height: 8),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: const Text(
                'Status history',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              leading: const Icon(Icons.history),
              onExpansionChanged: (expanded) {
                if (expanded &&
                    !_historyFutures.containsKey(id)) {
                  setState(() {
                    _historyFutures[id] = _loadHistory(id);
                  });
                }
              },
              children: [
                _buildHistory(id),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 100),
        const Icon(
          Icons.inbox_outlined,
          size: 54,
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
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
            onPressed: _refreshInbox,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signingOut ? null : _signOut,
            icon: _signingOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.logout),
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
                    onPressed: _refreshInbox,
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
            stream: _complaintsStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return RefreshIndicator(
                  onRefresh: _refreshInbox,
                  child: _buildEmptyState(
                    'Unable to load authorised complaints. Pull down to retry.',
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

              final allComplaints = snapshot.data ?? [];
              final complaints =
                  _filterComplaints(allComplaints);

              return RefreshIndicator(
                onRefresh: _refreshInbox,
                child: ListView(
                  physics:
                      const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      '${_formatLabel(role)} Dashboard',
                      style:
                          theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Complaints available under your permissions.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    _buildFilters(),
                    const SizedBox(height: 16),
                    Text(
                      '${complaints.length} complaint(s)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (complaints.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.search_off,
                              size: 48,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              allComplaints.isEmpty
                                  ? 'No complaints are currently available to you.'
                                  : 'No complaints match your search or filters.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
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