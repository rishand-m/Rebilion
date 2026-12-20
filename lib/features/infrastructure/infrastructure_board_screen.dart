
import 'package:flutter/material.dart';

import '../../core/services/supabase_service.dart';
import '../../shared/complaint_attachments_gallery.dart';
import 'infrastructure_comments_screen.dart';

class InfrastructureBoardScreen extends StatefulWidget {
  const InfrastructureBoardScreen({super.key});

  @override
  State<InfrastructureBoardScreen> createState() =>
      _InfrastructureBoardScreenState();
}

class _InfrastructureBoardScreenState
    extends State<InfrastructureBoardScreen> {
  List<Map<String, dynamic>> _complaints = [];
  Set<String> _myVotes = {};
  bool _isLoading = true;
  String? _error;
  final Set<String> _processingVotes = {};

  @override
  void initState() {
    super.initState();
    _loadBoard();
  }

  Future<void> _loadBoard() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final client = SupabaseService.client;
      final user = client.auth.currentUser;

      if (user == null) {
        throw Exception('Please sign in to view the board.');
      }

      final results = await Future.wait([
        client
            .from('infrastructure_ranked')
            .select()
            .order('sort_key', ascending: true),
        client
            .from('votes')
            .select('complaint_id')
            .eq('user_id', user.id),
      ]);

      final complaints = (results[0] as List)
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      final votes = (results[1] as List)
          .map((item) => item['complaint_id'].toString())
          .toSet();

      if (!mounted) return;

      setState(() {
        _complaints = complaints;
        _myVotes = votes;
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

  Future<void> _toggleVote(String complaintId) async {
    final client = SupabaseService.client;
    final user = client.auth.currentUser;

    if (user == null || _processingVotes.contains(complaintId)) {
      return;
    }

    final alreadyVoted = _myVotes.contains(complaintId);

    setState(() {
      _processingVotes.add(complaintId);
    });

    try {
      if (alreadyVoted) {
        await client
            .from('votes')
            .delete()
            .eq('complaint_id', complaintId)
            .eq('user_id', user.id);
      } else {
        await client.from('votes').insert({
          'complaint_id': complaintId,
        });
      }

      await _loadBoard();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            alreadyVoted
                ? 'Your vote has been removed.'
                : 'Your vote has been added.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update vote: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingVotes.remove(complaintId);
        });
      }
    }
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Date unavailable';

    return '${date.day}/${date.month}/${date.year}';
  }

  Color _severityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Infrastructure Board'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadBoard,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 42),
                        const SizedBox(height: 12),
                        const Text(
                          'Could not load the infrastructure board.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _loadBoard,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadBoard,
                  child: _complaints.isEmpty
                      ? ListView(
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 140),
                            Icon(
                              Icons.apartment_outlined,
                              size: 54,
                            ),
                            SizedBox(height: 12),
                            Center(
                              child: Text(
                                'No infrastructure complaints yet.',
                              ),
                            ),
                          ],
                        )
                      : ListView(
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: [
                            Text(
                              'Campus Community',
                              style:
                                  theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Support infrastructure complaints by voting. '
                              'Higher-priority issues appear first.',
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 18),
                            ..._complaints.map(_buildComplaintCard),
                          ],
                        ),
                ),
    );
  }

  Widget _buildComplaintCard(Map<String, dynamic> complaint) {
    final theme = Theme.of(context);

    final id = complaint['id'].toString();
    final title =
        complaint['title']?.toString() ?? 'Untitled complaint';
    final description =
        complaint['description']?.toString() ?? '';
    final category = complaint['category']?.toString() ?? 'Other';
    final severity = complaint['severity']?.toString() ?? 'low';
    final status = complaint['status']?.toString() ?? 'submitted';
    final scope = complaint['scope']?.toString() ?? 'department';
    final voteCount = complaint['vote_count'] as int? ?? 0;
    final priority = complaint['priority_points'] as num? ?? 0;
    final isSafetyCritical =
        complaint['is_safety_critical'] == true;
    final alreadyVoted = _myVotes.contains(id);
    final isResolved = status.toLowerCase() == 'resolved';
    final isProcessing = _processingVotes.contains(id);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isSafetyCritical)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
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
                      size: 17,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'SAFETY CRITICAL',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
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

            // Infrastructure photos are shown to users
            // who can access this complaint.
            ComplaintAttachmentsGallery(
              complaintId: id,
            ),

            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _infoChip(category),
                _infoChip(
                  severity.toUpperCase(),
                  color: _severityColor(severity),
                ),
                _infoChip(
                  scope == 'college' ? 'College-wide' : 'Department',
                ),
                _infoChip(status.replaceAll('_', ' ').toUpperCase()),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Submitted: ${_formatDate(complaint['created_at'])}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Priority points: ${priority.toStringAsFixed(0)}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const Divider(height: 24),
            Row(
              children: [
                Icon(
                  Icons.thumb_up_alt_outlined,
                  size: 19,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  '$voteCount votes',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: isResolved || isProcessing
                      ? null
                      : () => _toggleVote(id),
                  icon: isProcessing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          alreadyVoted
                              ? Icons.thumb_up
                              : Icons.thumb_up_outlined,
                        ),
                  label: Text(
                    isResolved
                        ? 'Resolved'
                        : alreadyVoted
                            ? 'Remove vote'
                            : 'Vote',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InfrastructureCommentsScreen(
                        complaintId: id,
                        complaintTitle: title,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.forum_outlined),
                label: const Text('View Discussion'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(String label, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: (color ?? Colors.blueGrey).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
