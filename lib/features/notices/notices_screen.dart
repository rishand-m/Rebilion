
import 'package:flutter/material.dart';

import '../../core/services/supabase_service.dart';

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  late Future<Map<String, dynamic>> _contextFuture;

  @override
  void initState() {
    super.initState();
    _contextFuture = _loadContext();
  }

  Future<Map<String, dynamic>> _loadContext() async {
    final client = SupabaseService.client;
    final user = client.auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in again.');
    }

    final profile = await client
        .from('profiles')
        .select('role, department_id')
        .eq('id', user.id)
        .single();

    final departments = await client
        .from('departments')
        .select('id, name')
        .order('name');

    return {
      'profile': profile,
      'departments': departments,
    };
  }

  String _formatDate(String? value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return '';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> _publishNotice({
    required String title,
    required String body,
    required String? departmentId,
  }) async {
    final client = SupabaseService.client;
    final user = client.auth.currentUser;

    if (user == null) {
      throw Exception('Your session has expired.');
    }

    await client.from('notices').insert({
      'author_id': user.id,
      'department_id': departmentId,
      'title': title.trim(),
      'body': body.trim(),
    });
  }

  Future<void> _openComposer(
    Map<String, dynamic> profile,
    List<Map<String, dynamic>> departments,
  ) async {
    final role = profile['role']?.toString() ?? '';
    final ownDepartmentId =
        profile['department_id']?.toString();

    if (!['mentor', 'hod', 'dean', 'principal'].contains(role)) {
      return;
    }

    if ((role == 'mentor' || role == 'hod') &&
        (ownDepartmentId == null || ownDepartmentId.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your department is not assigned to your profile.'),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _NoticeComposer(
        role: role,
        ownDepartmentId: ownDepartmentId,
        departments: departments,
        onPublish: _publishNotice,
      ),
    );
  }

  void _showNotice(
    BuildContext context,
    Map<String, dynamic> notice,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(notice['title']?.toString() ?? 'Notice'),
        content: SingleChildScrollView(
          child: Text(notice['body']?.toString() ?? ''),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FutureBuilder<Map<String, dynamic>>(
      future: _contextFuture,
      builder: (context, contextSnapshot) {
        if (contextSnapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (contextSnapshot.hasError ||
            !contextSnapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Notices')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 12),
                    const Text('Unable to load your profile.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          _contextFuture = _loadContext();
                        });
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final data = contextSnapshot.data!;
        final profile =
            data['profile'] as Map<String, dynamic>;
        final departments =
            (data['departments'] as List)
                .cast<Map<String, dynamic>>();

        final role = profile['role']?.toString() ?? '';

        final canPublish = [
          'mentor',
          'hod',
          'dean',
          'principal',
        ].contains(role);

        final noticeStream = SupabaseService.client
            .from('notices')
            .stream(primaryKey: ['id'])
            .order('created_at', ascending: false);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Notices'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: () {
                  setState(() {
                    _contextFuture = _loadContext();
                  });
                },
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          floatingActionButton: canPublish
              ? FloatingActionButton.extended(
                  onPressed: () =>
                      _openComposer(profile, departments),
                  icon: const Icon(Icons.add),
                  label: const Text('Publish Notice'),
                )
              : null,
          body: StreamBuilder<List<Map<String, dynamic>>>(
            stream: noticeStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Unable to load notices. Please try again.',
                      textAlign: TextAlign.center,
                    ),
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

              final notices = snapshot.data ?? [];

              if (notices.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_none_outlined,
                          size: 64,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No notices yet',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          canPublish
                              ? 'Publish your first official announcement.'
                              : 'College and department announcements '
                                  'will appear here.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  await SupabaseService.client
                      .from('notices')
                      .select('id')
                      .limit(1);
                },
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    16, 16, 16, 90,
                  ),
                  itemCount: notices.length,
                  itemBuilder: (context, index) {
                    final notice = notices[index];
                    final isCollegeWide =
                        notice['department_id'] == null;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor:
                              theme.colorScheme.primaryContainer,
                          child: Icon(
                            isCollegeWide
                                ? Icons.campaign_outlined
                                : Icons.apartment_outlined,
                            color:
                                theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        title: Text(
                          notice['title']?.toString() ?? 'Notice',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                isCollegeWide
                                    ? 'College-wide announcement'
                                    : 'Department announcement',
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _formatDate(
                                  notice['created_at']?.toString(),
                                ),
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        trailing:
                            const Icon(Icons.chevron_right),
                        onTap: () => _showNotice(context, notice),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _NoticeComposer extends StatefulWidget {
  const _NoticeComposer({
    required this.role,
    required this.ownDepartmentId,
    required this.departments,
    required this.onPublish,
  });

  final String role;
  final String? ownDepartmentId;
  final List<Map<String, dynamic>> departments;
  final Future<void> Function({
    required String title,
    required String body,
    required String? departmentId,
  }) onPublish;

  @override
  State<_NoticeComposer> createState() => _NoticeComposerState();
}

class _NoticeComposerState extends State<_NoticeComposer> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  static const _collegeWide = '__college_wide__';

  String? _selectedAudience;
  bool _publishing = false;
  String? _error;

  bool get _canChooseAudience =>
      widget.role == 'principal' || widget.role == 'dean';

  @override
  void initState() {
    super.initState();

    _selectedAudience = _canChooseAudience
        ? _collegeWide
        : widget.ownDepartmentId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _publishing = true;
      _error = null;
    });

    try {
      final departmentId =
          _selectedAudience == _collegeWide
              ? null
              : _selectedAudience;

      await widget.onPublish(
        title: _titleController.text,
        body: _bodyController.text,
        departmentId: departmentId,
      );

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notice published successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _publishing = false;
        _error = 'Could not publish notice: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final departmentOptions = widget.departments
        .map((department) {
          final id = department['id']?.toString();
          final name = department['name']?.toString();

          if (id == null || name == null) return null;

          return DropdownMenuItem<String>(
            value: id,
            child: Text(name),
          );
        })
        .whereType<DropdownMenuItem<String>>()
        .toList();

    if (!_canChooseAudience) {
      departmentOptions.removeWhere(
        (item) => item.value != widget.ownDepartmentId,
      );
    }

    return AlertDialog(
      title: const Text('Publish Notice'),
      content: SizedBox(
        width: 450,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create an official announcement for students.',
                ),
                const SizedBox(height: 20),

                TextFormField(
                  controller: _titleController,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Notice title',
                    hintText: 'Enter announcement title',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';

                    if (text.length < 3) {
                      return 'Enter at least 3 characters.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                TextFormField(
                  controller: _bodyController,
                  maxLength: 2000,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Announcement',
                    hintText: 'Write the full notice here...',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';

                    if (text.length < 3) {
                      return 'Enter at least 3 characters.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  value: _selectedAudience,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Publish audience',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    if (_canChooseAudience)
                      const DropdownMenuItem<String>(
                        value: _collegeWide,
                        child: Text('Entire College'),
                      ),
                    ...departmentOptions,
                  ],
                  onChanged: _publishing
                      ? null
                      : (value) {
                          setState(() {
                            _selectedAudience = value;
                          });
                        },
                  validator: (value) {
                    if (value == null) {
                      return 'Select an audience.';
                    }

                    return null;
                  },
                ),

                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _publishing
              ? null
              : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _publishing ? null : _submit,
          icon: _publishing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.send),
          label: Text(
            _publishing ? 'Publishing...' : 'Publish',
          ),
        ),
      ],
    );
  }
}
