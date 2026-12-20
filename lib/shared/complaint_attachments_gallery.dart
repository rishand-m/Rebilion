
import 'package:flutter/material.dart';
import '../../core/services/supabase_service.dart';

class ComplaintAttachmentsGallery extends StatefulWidget {
  const ComplaintAttachmentsGallery({
    super.key,
    required this.complaintId,
  });

  final String complaintId;

  @override
  State<ComplaintAttachmentsGallery> createState() =>
      _ComplaintAttachmentsGalleryState();
}

class _ComplaintAttachmentsGalleryState
    extends State<ComplaintAttachmentsGallery> {
  late Future<List<Map<String, dynamic>>> _attachmentsFuture;

  @override
  void initState() {
    super.initState();
    _attachmentsFuture = _loadAttachments();
  }

  Future<List<Map<String, dynamic>>> _loadAttachments() async {
    final client = SupabaseService.client;

    final rows = await client
        .from('complaint_attachments')
        .select('id, storage_path, mime_type')
        .eq('complaint_id', widget.complaintId)
        .order('created_at');

    final attachments = <Map<String, dynamic>>[];

    for (final row in rows) {
      final attachment = Map<String, dynamic>.from(row);

      try {
        final signedUrl = await client.storage
            .from('complaint-photos')
            .createSignedUrl(
              attachment['storage_path'].toString(),
              600,
            );

        attachment['signed_url'] = signedUrl;
      } catch (error) {
        attachment['image_error'] = error.toString();
      }

      attachments.add(attachment);
    }

    return attachments;
  }

  void _openImage(String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4,
              child: Center(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Unable to display this photo.',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.pop(dialogContext),
                icon: const Icon(
                  Icons.close,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _attachmentsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Could not load complaint photos: ${snapshot.error}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          );
        }

        final attachments = snapshot.data ?? [];

        if (attachments.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 14),
            Text(
              'Attached Photos (${attachments.length})',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: attachments.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.25,
              ),
              itemBuilder: (context, index) {
                final attachment = attachments[index];
                final imageUrl =
                    attachment['signed_url']?.toString();

                if (imageUrl == null || imageUrl.isEmpty) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image_outlined),
                          SizedBox(height: 6),
                          Text(
                            'Photo unavailable',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Material(
                    color: Colors.black12,
                    child: InkWell(
                      onTap: () => _openImage(imageUrl),
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
