
import 'package:flutter/material.dart';

import '../../../core/services/supabase_service.dart';
import '../auth/data/auth_repository.dart';

class AcademicComplaintScreen extends StatefulWidget {
  const AcademicComplaintScreen({
    super.key,
    required this.authRepository,
  });

  final AuthRepository authRepository;

  @override
  State<AcademicComplaintScreen> createState() =>
      _AcademicComplaintScreenState();
}

class _AcademicComplaintScreenState
    extends State<AcademicComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  final List<String> _categories = [
    'teaching',
    'assessment',
    'attendance',
    'conduct',
    'other',
  ];

  String _category = 'teaching';
  String? _accusedId;

  List<Map<String, dynamic>> _staff = [];
  bool _loadingStaff = true;
  bool _submitting = false;
  String? _staffError;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadStaff() async {
    try {
      final response = await SupabaseService.client
          .from('profiles')
          .select('id, full_name, role')
          .inFilter('role', ['mentor', 'hod', 'dean', 'principal'])
          .order('full_name');

      if (!mounted) return;

      setState(() {
        _staff = List<Map<String, dynamic>>.from(response);
        _loadingStaff = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadingStaff = false;
        _staffError = error.toString();
      });
    }
  }

  Future<void> _submitComplaint() async {
    if (!_formKey.currentState!.validate()) return;

    if (widget.authRepository.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in again.')),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      await SupabaseService.client.from('complaints').insert({
        'type': 'academic',
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'category': _category,
        'accused_id': _accusedId,
      });

      if (!mounted) return;

      _titleController.clear();
      _descriptionController.clear();

      setState(() {
        _category = 'teaching';
        _accusedId = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Academic complaint submitted successfully.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submission failed: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String _roleName(String role) {
    return role[0].toUpperCase() + role.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Academic Complaint'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Raise an Academic Concern',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Report academic-related concerns confidentially.',
              ),
              const SizedBox(height: 24),

              TextFormField(
                controller: _titleController,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Complaint title',
                  hintText: 'Enter a short title',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.subject),
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 3) {
                    return 'Enter at least 3 characters';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(
                  labelText: 'Complaint category',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: _categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(
                      category[0].toUpperCase() +
                          category.substring(1),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _category = value);
                  }
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionController,
                maxLines: 5,
                maxLength: 3000,
                decoration: const InputDecoration(
                  labelText: 'Describe your complaint',
                  hintText: 'Explain the issue clearly...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 10) {
                    return 'Enter at least 10 characters';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              if (_loadingStaff)
                const Center(child: CircularProgressIndicator())
              else
                DropdownButtonFormField<String>(
                  value: _accusedId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Person involved (optional)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  hint: const Text('Select faculty or administrator'),
                  items: _staff.map((person) {
                    return DropdownMenuItem<String>(
                      value: person['id'] as String,
                      child: Text(
                        '${person['full_name']} (${_roleName(person['role'] as String)})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => _accusedId = value);
                  },
                ),

              if (_staffError != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Could not load staff directory. You can still submit without selecting a person.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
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
                    Icon(Icons.lock_outline),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Complaint routing and access restrictions '
                        'are enforced by the database.',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed:
                      _submitting ? null : _submitComplaint,
                  icon: _submitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send_outlined),
                  label: Text(
                    _submitting
                        ? 'Submitting...'
                        : 'Submit Complaint',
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
