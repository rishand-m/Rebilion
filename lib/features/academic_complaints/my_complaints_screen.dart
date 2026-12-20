
import 'package:flutter/material.dart';

import '../../../core/services/supabase_service.dart';
import '../complaints/complaint_status_timeline_screen.dart';

class MyComplaintsScreen extends StatelessWidget {
  const MyComplaintsScreen({super.key});

  Color _statusColor(BuildContext context, String status) {
    switch (status) {
      case 'resolved':
        return Colors.green;
      case 'in_progress':
        return Colors.blue;
      case 'acknowledged':
      case 'assigned':
        return Colors.orange;
      default:
        return Theme.of(context).colorScheme.outline;
    }
  }

  String _statusLabel(String status) {
    return status
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word.isEmpty
            ? word
            : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final userId = SupabaseService.client.auth.currentUser?.id;

    if (userId == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in again.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Complaints'),
      ),
      body: StreamBuilder(
        stream: SupabaseService.client
            .from('complaints')
            .stream(primaryKey: ['id'])
            .eq('created_by', userId)
            .order('created_at', ascending: false),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load complaints.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final complaints = snapshot.data ?? [];

          if (complaints.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'You have not submitted any complaints yet.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: complaints.length,
            itemBuilder: (context, index) {
              final complaint = complaints[index];
              final status = complaint['status'] as String;
              final type = complaint['type'] as String;
              final title = complaint['title'] as String;
              final complaintId = complaint['id'].toString();

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${type.toUpperCase()} • ${complaint['category']}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _statusLabel(status),
                                style: TextStyle(
                                  color: _statusColor(context, status),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (complaint['held_for_independent_review'] ==
                                  true) ...[
                                const SizedBox(height: 6),
                                const Text(
                                  'Flagged for independent review. '
                                  'Not yet delivered to an authority.',
                                ),
                              ],
                            ],
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(title),
                              content: SingleChildScrollView(
                                child: Text(
                                  complaint['description'] as String,
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context),
                                  child: const Text('Close'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ComplaintStatusTimelineScreen(
                                  complaintId: complaintId,
                                  complaintTitle: title,
                                  currentStatus: status,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.timeline),
                          label: const Text('Track Progress'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
