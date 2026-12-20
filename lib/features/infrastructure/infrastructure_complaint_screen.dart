
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/data/auth_repository.dart';
import '../../core/services/supabase_service.dart';

class InfrastructureComplaintScreen extends StatefulWidget {
  const InfrastructureComplaintScreen({
    super.key,
    required this.authRepository,
  });

  final AuthRepository authRepository;

  @override
  State<InfrastructureComplaintScreen> createState() =>
      _InfrastructureComplaintScreenState();
}

class _InfrastructureComplaintScreenState
    extends State<InfrastructureComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  final List<XFile> _images = [];

  String _category = 'classroom';
  String _scope = 'department';
  String _severity = 'medium';

  bool _isSafetyCritical = false;
  bool _isPicking = false;
  bool _isSubmitting = false;

  static const int _maxImages = 3;
  static const int _maxFileSize = 5 * 1024 * 1024;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _pickImages(ImageSource source) async {
    if (_isPicking || _isSubmitting) return;

    if (_images.length >= _maxImages) {
      _showMessage('You can attach a maximum of 3 photos.');
      return;
    }

    setState(() => _isPicking = true);

    try {
      if (source == ImageSource.gallery) {
        final selected = await _picker.pickMultiImage(
          imageQuality: 80,
        );

        if (!mounted) return;

        final remaining = _maxImages - _images.length;
        final available = selected.take(remaining).toList();

        setState(() => _images.addAll(available));

        if (selected.length > remaining) {
          _showMessage('Only 3 photos can be attached.');
        }
      } else {
        final selected = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        );

        if (!mounted) return;

        if (selected != null) {
          setState(() => _images.add(selected));
        }
      }
    } catch (error) {
      _showMessage('Image selection failed: $error');
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  void _removeImage(int index) {
    setState(() => _images.removeAt(index));
  }

  String? _getMimeType(String path) {
    final extension = path.split('.').last.toLowerCase();

    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return null;
    }
  }

  Future<bool> _validateImages() async {
    for (final image in _images) {
      final mimeType = _getMimeType(image.path);

      if (mimeType == null) {
        _showMessage(
          'Unsupported image format. Use JPG, PNG or WebP.',
        );
        return false;
      }

      final size = await File(image.path).length();

      if (size > _maxFileSize) {
        _showMessage(
          'Each photo must be smaller than 5 MB.',
        );
        return false;
      }
    }

    return true;
  }

  Future<void> _submitComplaint() async {
    if (_isSubmitting || _isPicking) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final client = SupabaseService.client;
      final user = client.auth.currentUser;

      if (user == null) {
        throw Exception('Please sign in again.');
      }

      final imagesValid = await _validateImages();

      if (!imagesValid) return;

      // Create the complaint first.
      final complaint = await client
          .from('complaints')
          .insert({
            'type': 'infrastructure',
            'title': _titleController.text.trim(),
            'description': _descriptionController.text.trim(),
            'category': _category,
            'scope': _scope,
            'severity': _severity,
            'is_safety_critical': _isSafetyCritical,
          })
          .select('id')
          .single();

      final complaintId = complaint['id'] as String;

      // Upload photos and save their metadata.
      for (int i = 0; i < _images.length; i++) {
        final image = _images[i];
        final file = File(image.path);
        final mimeType = _getMimeType(image.path)!;
        final size = await file.length();

        final extension = image.path.split('.').last.toLowerCase();
        final fileName =
            '${DateTime.now().microsecondsSinceEpoch}_$i.$extension';

        final storagePath = '$complaintId/$fileName';

        await client.storage
            .from('complaint-photos')
            .upload(
              storagePath,
              file,
              fileOptions: FileOptions(
                contentType: mimeType,
                upsert: false,
              ),
            );

        await client.from('complaint_attachments').insert({
          'complaint_id': complaintId,
          'storage_path': storagePath,
          'mime_type': mimeType,
          'size_bytes': size,
          'uploaded_by': user.id,
        });
      }

      if (!mounted) return;

      _titleController.clear();
      _descriptionController.clear();

      setState(() {
        _images.clear();
        _category = 'classroom';
        _scope = 'department';
        _severity = 'medium';
        _isSafetyCritical = false;
      });

      _showMessage('Complaint submitted successfully.');

      Navigator.pop(context);
    } catch (error) {
      _showMessage(
        'Submission failed: $error',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Infrastructure Complaint'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Report a Campus Issue',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Help improve your campus by reporting infrastructure problems.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),

              TextFormField(
                controller: _titleController,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Issue title',
                  hintText: 'Example: Broken classroom fan',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter an issue title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              TextFormField(
                controller: _descriptionController,
                maxLines: 5,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Describe the issue',
                  hintText: 'Explain the problem and its location...',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.description_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 20) {
                    return 'Enter at least 20 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(
                  labelText: 'Issue category',
                  prefixIcon: Icon(Icons.category_outlined),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'classroom', child: Text('Classroom')),
                  DropdownMenuItem(value: 'laboratory', child: Text('Laboratory')),
                  DropdownMenuItem(value: 'washroom', child: Text('Washroom')),
                  DropdownMenuItem(value: 'electrical', child: Text('Electrical')),
                  DropdownMenuItem(value: 'water', child: Text('Water')),
                  DropdownMenuItem(value: 'internet', child: Text('Internet')),
                  DropdownMenuItem(value: 'furniture', child: Text('Furniture')),
                  DropdownMenuItem(value: 'safety', child: Text('Safety')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _category = value);
                        }
                      },
              ),
              const SizedBox(height: 18),

              DropdownButtonFormField<String>(
                value: _scope,
                decoration: const InputDecoration(
                  labelText: 'Complaint scope',
                  prefixIcon: Icon(Icons.apartment_outlined),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'department',
                    child: Text('My department'),
                  ),
                  DropdownMenuItem(
                    value: 'college',
                    child: Text('Entire college'),
                  ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _scope = value);
                        }
                      },
              ),
              const SizedBox(height: 18),

              DropdownButtonFormField<String>(
                value: _severity,
                decoration: const InputDecoration(
                  labelText: 'Issue severity',
                  prefixIcon: Icon(Icons.priority_high),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'low', child: Text('Low')),
                  DropdownMenuItem(value: 'medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'high', child: Text('High')),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _severity = value);
                        }
                      },
              ),
              const SizedBox(height: 18),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Safety-critical issue'),
                subtitle: const Text(
                  'Enable this for an issue that may pose an immediate safety risk.',
                ),
                value: _isSafetyCritical,
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        setState(() => _isSafetyCritical = value);
                      },
              ),
              const SizedBox(height: 24),

              Text(
                'Attach Photos (Maximum 3)',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'JPG, PNG or WebP. Maximum 5 MB per photo.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _images.length >= 3 ||
                              _isPicking ||
                              _isSubmitting
                          ? null
                          : () => _pickImages(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Gallery'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _images.length >= 3 ||
                              _isPicking ||
                              _isSubmitting
                          ? null
                          : () => _pickImages(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Camera'),
                    ),
                  ),
                ],
              ),

              if (_isPicking || _isSubmitting)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                ),

              if (_images.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: List.generate(_images.length, (index) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_images[index].path),
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          right: 4,
                          top: 4,
                          child: IconButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => _removeImage(index),
                            icon: const Icon(Icons.close),
                            color: Colors.white,
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black54,
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],

              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your complaint and its attachments will be stored in the college complaint system.',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting || _isPicking
                      ? null
                      : _submitComplaint,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(
                    _isSubmitting ? 'Submitting...' : 'Submit Complaint',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
