
import 'package:flutter/material.dart';

import '../../core/services/supabase_service.dart';

class InfrastructureCommentsScreen extends StatefulWidget {
  const InfrastructureCommentsScreen({
    super.key,
    required this.complaintId,
    required this.complaintTitle,
  });

  final String complaintId;
  final String complaintTitle;

  @override
  State<InfrastructureCommentsScreen> createState() =>
      _InfrastructureCommentsScreenState();
}

class _InfrastructureCommentsScreenState
    extends State<InfrastructureCommentsScreen> {
  final TextEditingController _commentController =
      TextEditingController();

  List<Map<String, dynamic>> _comments = [];

  bool _isLoading = true;
  bool _isSending = false;
  bool _isStaff = false;
  bool _officialMode = false;

  String? _error;

  static const Set<String> _staffRoles = {
    'mentor',
    'hod',
    'dean',
    'principal',
  };

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    await _loadProfile();
    if (!mounted) return;
    await _loadComments();
  }

  Future<void> _loadProfile() async {
    try {
      final user = SupabaseService.client.auth.currentUser;

      if (user == null) return;

      final profile = await SupabaseService.client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .single();

      if (!mounted) return;

      final role = profile['role']?.toString().toLowerCase() ?? '';

      setState(() {
        _isStaff = _staffRoles.contains(role);
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isStaff = false;
        _officialMode = false;
      });
    }
  }

  Future<void> _loadComments() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await SupabaseService.client
          .from('comments')
          .select()
          .eq('complaint_id', widget.complaintId)
          .order('created_at', ascending: true);

      if (!mounted) return;

      setState(() {
        _comments = result
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _sendComment() async {
    final body = _commentController.text.trim();

    if (body.isEmpty || _isSending) return;

    if (body.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comment cannot exceed 1000 characters.'),
        ),
      );
      return;
    }

    final user = SupabaseService.client.auth.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to comment.'),
        ),
      );
      return;
    }

    final postingOfficial = _officialMode;

    setState(() {
      _isSending = true;
    });

    try {
      await SupabaseService.client.from('comments').insert({
        'complaint_id': widget.complaintId,
        'body': body,
        'is_official': postingOfficial,
      });

      if (!mounted) return;

      _commentController.clear();

      await _loadComments();

      if (!mounted) return;

      setState(() {
        _officialMode = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            postingOfficial
                ? 'Official update published successfully.'
                : 'Comment posted successfully.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            postingOfficial
                ? 'Could not publish official update. Check your permissions: $error'
                : 'Could not post comment: $error',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  String _formatDate(dynamic value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return '';

    final localDate = date.toLocal();

    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final year = localDate.year.toString();

    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  $hour:$minute';
  }

  Widget _buildComment(Map<String, dynamic> comment) {
    final theme = Theme.of(context);

    final isOfficial = comment['is_official'] == true;
    final body = comment['body']?.toString() ?? '';
    final date = _formatDate(comment['created_at']);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isOfficial
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: isOfficial
                      ? Colors.blue.withValues(alpha: 0.12)
                      : theme.colorScheme.primaryContainer,
                  child: Icon(
                    isOfficial
                        ? Icons.verified_outlined
                        : Icons.person_outline,
                    size: 19,
                    color: isOfficial
                        ? Colors.blue
                        : theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isOfficial ? 'Official Staff Update' : 'Student Comment',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isOfficial)
                  const Icon(
                    Icons.verified,
                    color: Colors.blue,
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(body),
            if (date.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                date,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildComposer(ThemeData theme) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.dividerColor,
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isStaff)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Post as official update',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  _officialMode
                      ? 'This message will be marked as an official staff update.'
                      : 'Currently posting as a normal comment.',
                ),
                secondary: Icon(
                  _officialMode
                      ? Icons.verified
                      : Icons.comment_outlined,
                  color: _officialMode ? Colors.blue : null,
                ),
                value: _officialMode,
                onChanged: _isSending
                    ? null
                    : (value) {
                        setState(() {
                          _officialMode = value;
                        });
                      },
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 1000,
                    enabled: !_isSending,
                    decoration: InputDecoration(
                      hintText: _officialMode
                          ? 'Write an official update...'
                          : 'Write a comment...',
                      border: const OutlineInputBorder(),
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: _officialMode
                      ? 'Publish official update'
                      : 'Post comment',
                  onPressed: _isSending ? null : _sendComment,
                  icon: _isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discussion'),
        actions: [
          IconButton(
            tooltip: 'Refresh comments',
            onPressed: _isLoading ? null : _loadComments,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                size: 42,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Could not load comments.',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _loadComments,
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadComments,
                        child: ListView(
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: [
                            Text(
                              widget.complaintTitle,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${_comments.length} comments',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 18),
                            if (_comments.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: 50,
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.forum_outlined,
                                      size: 48,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'No comments yet. Start the discussion.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ..._comments.map(_buildComment),
                          ],
                        ),
                      ),
          ),
          _buildComposer(theme),
        ],
      ),
    );
  }
}
