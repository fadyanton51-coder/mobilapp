import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/project_service.dart';
import '../theme/devhub_theme.dart';
import '../widgets/neon_card.dart';

class CreateProjectScreen extends StatefulWidget {
  const CreateProjectScreen({super.key});

  @override
  State<CreateProjectScreen> createState() => _CreateProjectScreenState();
}

class _CreateProjectScreenState extends State<CreateProjectScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _technologiesController = TextEditingController();
  final _githubController = TextEditingController();
  final _demoController = TextEditingController();

  final _projectService = ProjectService();
  final _imagePicker = ImagePicker();

  PlatformFile? _zipFile;
  XFile? _coverImage;
  bool _isUploading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _technologiesController.dispose();
    _githubController.dispose();
    _demoController.dispose();
    super.dispose();
  }

  Future<void> _pickZip() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip'],
        withData: true,
      );

      if (!mounted || result == null || result.files.isEmpty) return;

      final file = result.files.single;

      if (file.size > 20 * 1024 * 1024) {
        _showMessage('ZIP file must not exceed 20 MB.');
        return;
      }

      if (file.bytes == null || file.bytes!.isEmpty) {
        _showMessage('Could not read this ZIP file.');
        return;
      }

      setState(() => _zipFile = file);
    } catch (e) {
      if (mounted) _showMessage('Could not select ZIP: $e');
    }
  }

  Future<void> _pickCover() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (!mounted || image == null) return;

      setState(() => _coverImage = image);
    } catch (e) {
      if (mounted) _showMessage('Could not select image: $e');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_zipFile == null && _githubController.text.trim().isEmpty) {
      _showMessage('Choose a ZIP file or enter a GitHub URL.');
      return;
    }

    setState(() => _isUploading = true);

    try {
      final technologies = _technologiesController.text
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();

      await _projectService.createProject(
        title: _titleController.text,
        description: _descriptionController.text,
        technologies: technologies,
        zipFile: _zipFile,
        coverImage: _coverImage,
        githubUrl: _githubController.text,
        demoUrl: _demoController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Project published successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Could not publish project: $e');
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  InputDecoration _decoration(String label, IconData icon,
      {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: DevHubColors.blue),
        const SizedBox(width: 9),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Project'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              NeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Project Information', Icons.info_outline),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _titleController,
                      maxLength: 80,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: _decoration(
                        'Project name',
                        Icons.drive_file_rename_outline,
                        hint: 'Example: Smart Habit Tracker',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Project name is required.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descriptionController,
                      maxLength: 2000,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: _decoration(
                        'Description',
                        Icons.description_outlined,
                        hint: 'Describe what your project does...',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _technologiesController,
                      maxLength: 500,
                      decoration: _decoration(
                        'Technologies',
                        Icons.code,
                        hint: 'Flutter, Firebase, Dart',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Separate technologies with commas.',
                      style: TextStyle(
                        color: textColor.withValues(alpha: 0.65),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              NeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Project Files', Icons.folder_outlined),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _isUploading ? null : _pickZip,
                      icon: const Icon(Icons.upload_file),
                      label: Text(
                        _zipFile == null
                            ? 'Choose project ZIP'
                            : 'Change ZIP file',
                      ),
                    ),
                    if (_zipFile != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.archive_outlined,
                            color: DevHubColors.blue,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _zipFile!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            onPressed: _isUploading
                                ? null
                                : () => setState(() => _zipFile = null),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      Text(
                        '${(_zipFile!.size / (1024 * 1024)).toStringAsFixed(2)} MB',
                        style: const TextStyle(
                          color: DevHubColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      'Maximum ZIP size: 20 MB. You can publish using GitHub without uploading a ZIP.',
                      style: TextStyle(
                        color: textColor.withValues(alpha: 0.65),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _sectionTitle('Cover Image', Icons.image_outlined),
                    const SizedBox(height: 12),
                    if (_coverImage != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          _coverImage!.path,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 100,
                            alignment: Alignment.center,
                            color: DevHubColors.blue.withValues(alpha: 0.1),
                            child: const Icon(Icons.image, size: 36),
                          ),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _isUploading ? null : _pickCover,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(
                        _coverImage == null
                            ? 'Choose cover image (optional)'
                            : 'Change cover image',
                      ),
                    ),
                    if (_coverImage != null)
                      TextButton.icon(
                        onPressed: _isUploading
                            ? null
                            : () => setState(() => _coverImage = null),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Remove cover'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              NeonCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Project Links', Icons.link),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _githubController,
                      keyboardType: TextInputType.url,
                      decoration: _decoration(
                        'GitHub repository URL',
                        Icons.code,
                        hint: 'https://github.com/username/repository',
                      ),
                      validator: (value) {
                        final clean = value?.trim() ?? '';
                        if (clean.isEmpty) return null;

                        final uri = Uri.tryParse(clean);
                        if (uri == null ||
                            uri.scheme != 'https' ||
                            uri.host.isEmpty) {
                          return 'Enter a valid HTTPS URL.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _demoController,
                      keyboardType: TextInputType.url,
                      decoration: _decoration(
                        'Live Demo URL',
                        Icons.open_in_new,
                        hint: 'https://your-project.com',
                      ),
                      validator: (value) {
                        final clean = value?.trim() ?? '';
                        if (clean.isEmpty) return null;

                        final uri = Uri.tryParse(clean);
                        if (uri == null ||
                            uri.scheme != 'https' ||
                            uri.host.isEmpty) {
                          return 'Enter a valid HTTPS URL.';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _isUploading ? null : _submit,
                  icon: _isUploading
                      ? const SizedBox(
                          width: 19,
                          height: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_outlined),
                  label: Text(
                    _isUploading ? 'Publishing project...' : 'Publish Project',
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
