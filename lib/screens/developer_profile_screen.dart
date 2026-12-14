
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/project_model.dart';
import '../services/media_service.dart';
import '../services/profile_service.dart';
import '../services/project_service.dart';
import '../theme/devhub_theme.dart';
import '../widgets/neon_card.dart';
import 'create_project_screen.dart';

class DeveloperProfileScreen extends StatefulWidget {
  const DeveloperProfileScreen({super.key});

  @override
  State<DeveloperProfileScreen> createState() =>
      _DeveloperProfileScreenState();
}

class _DeveloperProfileScreenState
    extends State<DeveloperProfileScreen> {
  final ProfileService _profileService = ProfileService();
  final ProjectService _projectService = ProjectService();

  bool _uploadingPhoto = false;
  bool _saving = false;

  String _value(
    Map<String, dynamic> data,
    String key, [
    String fallback = '',
  ]) {
    return (data[key] ?? fallback).toString();
  }

  List<String> _skills(Map<String, dynamic> data) {
    final raw = data['skills'];
    return raw is List
        ? raw.map((item) => item.toString()).toList()
        : [];
  }

  Map<String, String> _links(Map<String, dynamic> data) {
    final raw = data['links'];
    if (raw is! Map) return {};

    return raw.map(
      (key, value) => MapEntry(key.toString(), value.toString()),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this link.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link: $e')),
        );
      }
    }
  }

  Future<void> _uploadPhoto() async {
    if (_uploadingPhoto) return;

    setState(() => _uploadingPhoto = true);

    try {
      final photoUrl =
          await MediaService().pickAndUploadProfileImage();

      if (photoUrl != null && photoUrl.trim().isNotEmpty) {
        await _profileService.updatePhoto(photoUrl);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile photo updated successfully.'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update photo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _editProfile(Map<String, dynamic> data) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _EditProfileDialog(data: data),
    );

    if (result == null) return;

    setState(() => _saving = true);

    try {
      await _profileService.updateProfile(
        displayName: result['displayName'] as String,
        username: result['username'] as String,
        bio: result['bio'] as String,
        skills: result['skills'] as List<String>,
        phone: result['phone'] as String,
        links: result['links'] as Map<String, String>,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addProject() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateProjectScreen(),
      ),
    );
  }

  Future<void> _editProject(ProjectModel project) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _EditProjectDialog(project: project),
    );

    if (result == null) return;

    try {
      await _projectService.updateProject(
        projectId: project.id,
        title: result['title'] as String,
        description: result['description'] as String,
        technologies: result['technologies'] as List<String>,
        githubUrl: result['githubUrl'] as String,
        demoUrl: result['demoUrl'] as String,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Project updated successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update project: $e')),
        );
      }
    }
  }

  Future<void> _deleteProject(ProjectModel project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text(
          'Are you sure you want to delete "${project.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _projectService.deleteProject(project.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Project deleted.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete project: $e')),
        );
      }
    }
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            icon,
            color: Theme.of(context).colorScheme.primary,
            size: 20,
          ),
          const SizedBox(width: 9),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileImage(String photoUrl, String initial) {
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        CircleAvatar(
          radius: 55,
          backgroundColor: DevHubColors.panel,
          backgroundImage:
              photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
          child: photoUrl.isEmpty
              ? Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                  ),
                )
              : null,
        ),
        Material(
          color: DevHubColors.blue,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _uploadingPhoto ? null : _uploadPhoto,
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: _uploadingPhoto
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt,
                      size: 17,
                      color: Colors.white,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoRow(IconData icon, String title, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: DevHubColors.blue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: DevHubColors.muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 3),
                SelectableText(value),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _skillChips(List<String> skills) {
    if (skills.isEmpty) {
      return const Text('No skills added yet.');
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: skills
          .map(
            (skill) => Chip(
              label: Text(skill),
              backgroundColor: DevHubColors.panel,
              side: BorderSide(
                color: DevHubColors.blue.withValues(alpha: 0.35),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _linkTile(String title, String url) {
    if (url.trim().isEmpty) return const SizedBox.shrink();

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.link, color: DevHubColors.blue),
      title: Text(title),
      subtitle: Text(
        url,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.open_in_new, size: 18),
      onTap: () => _openUrl(url),
    );
  }

  Widget _projectCard(ProjectModel project) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeonCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (project.coverUrl != null &&
                project.coverUrl!.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  project.coverUrl!,
                  height: 155,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    project.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _editProject(project);
                    } else if (value == 'delete') {
                      _deleteProject(project);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (project.description.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(project.description),
            ],
            if (project.technologies.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: project.technologies
                    .map(
                      (tech) => Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(tech),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (project.githubUrl?.isNotEmpty == true)
                  OutlinedButton.icon(
                    onPressed: () => _openUrl(project.githubUrl!),
                    icon: const Icon(Icons.code, size: 17),
                    label: const Text('GitHub'),
                  ),
                if (project.demoUrl?.isNotEmpty == true)
                  OutlinedButton.icon(
                    onPressed: () => _openUrl(project.demoUrl!),
                    icon: const Icon(Icons.open_in_new, size: 17),
                    label: const Text('Live Demo'),
                  ),
                if (project.zipUrl?.isNotEmpty == true)
                  FilledButton.icon(
                    onPressed: () => _openUrl(project.zipUrl!),
                    icon: const Icon(Icons.download, size: 17),
                    label: const Text('Download ZIP'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _projectsSection() {
    return StreamBuilder<List<ProjectModel>>(
      stream: _projectService.watchMyProjects(),
      builder: (context, snapshot) {
        return NeonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _sectionTitle(
                      'My Projects',
                      Icons.folder_open_outlined,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _addProject,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add'),
                  ),
                ],
              ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snapshot.hasError)
                Text('Could not load projects: ${snapshot.error}')
              else if (snapshot.data == null ||
                  snapshot.data!.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'You have not published any projects yet. '
                    'Add your first project to showcase your work.',
                  ),
                )
              else
                ...snapshot.data!.map(_projectCard),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfile(Map<String, dynamic> data) {
    final name = _value(data, 'displayName', 'Developer');
    final username = _value(data, 'username');
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    final photo = _value(data, 'photoUrl');
    final bio = _value(data, 'bio');
    final phone = _value(data, 'phone');
    final skills = _skills(data);
    final links = _links(data);

    final initial = name.trim().isEmpty
        ? 'D'
        : name.trim()[0].toUpperCase();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
      children: [
        NeonCard(
          child: Column(
            children: [
              _profileImage(photo, initial),
              const SizedBox(height: 14),
              Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (username.isNotEmpty)
                Text(
                  '@$username',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              if (email.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  email,
                  style: const TextStyle(
                    color: DevHubColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : () => _editProfile(data),
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.edit_outlined),
                  label: Text(_saving ? 'Saving...' : 'Edit Profile'),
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
              _sectionTitle('About Me', Icons.person_outline),
              Text(
                bio.isEmpty ? 'No introduction added yet.' : bio,
              ),
              const SizedBox(height: 15),
              _infoRow(Icons.phone_outlined, 'Phone', phone),
            ],
          ),
        ),
        const SizedBox(height: 16),
        NeonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Skills', Icons.code),
              _skillChips(skills),
            ],
          ),
        ),
        const SizedBox(height: 16),
        NeonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Social Links', Icons.link),
              if (links.isEmpty)
                const Text('No social links added yet.')
              else
                ...links.entries.map(
                  (entry) => _linkTile(entry.key, entry.value),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _projectsSection(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Developer Profile')),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: _profileService.watchMyProfile(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load profile: ${snapshot.error}'),
            );
          }

          final data = snapshot.data;

          if (data == null) {
            return const Center(
              child: Text('Developer profile not found.'),
            );
          }

          return _buildProfile(data);
        },
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.data});

  final Map<String, dynamic> data;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _bio;
  late final TextEditingController _skills;
  late final TextEditingController _phone;
  late final TextEditingController _github;
  late final TextEditingController _linkedin;
  late final TextEditingController _website;

  @override
  void initState() {
    super.initState();

    final data = widget.data;
    final links = data['links'] is Map
        ? Map<String, dynamic>.from(data['links'] as Map)
        : <String, dynamic>{};

    _name = TextEditingController(
      text: (data['displayName'] ?? '').toString(),
    );
    _username = TextEditingController(
      text: (data['username'] ?? '').toString(),
    );
    _bio = TextEditingController(
      text: (data['bio'] ?? '').toString(),
    );
    _skills = TextEditingController(
      text: (data['skills'] is List
          ? (data['skills'] as List).join(', ')
          : ''),
    );
    _phone = TextEditingController(
      text: (data['phone'] ?? '').toString(),
    );
    _github = TextEditingController(
      text: (links['GitHub'] ?? links['github'] ?? '').toString(),
    );
    _linkedin = TextEditingController(
      text: (links['LinkedIn'] ?? links['linkedin'] ?? '').toString(),
    );
    _website = TextEditingController(
      text: (links['Website'] ?? links['website'] ?? '').toString(),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    _skills.dispose();
    _phone.dispose();
    _github.dispose();
    _linkedin.dispose();
    _website.dispose();
    super.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  void _save() {
    final links = <String, String>{
      'GitHub': _github.text.trim(),
      'LinkedIn': _linkedin.text.trim(),
      'Website': _website.text.trim(),
    }..removeWhere((key, value) => value.isEmpty);

    Navigator.pop(context, {
      'displayName': _name.text,
      'username': _username.text,
      'bio': _bio.text,
      'skills': _skills.text
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(),
      'phone': _phone.text,
      'links': links,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Profile'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field(_name, 'Display name'),
              _field(_username, 'Username'),
              _field(_bio, 'About me', maxLines: 3),
              _field(_skills, 'Skills (separate with commas)'),
              _field(_phone, 'Phone', keyboardType: TextInputType.phone),
              _field(_github, 'GitHub URL'),
              _field(_linkedin, 'LinkedIn URL'),
              _field(_website, 'Website URL'),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _EditProjectDialog extends StatefulWidget {
  const _EditProjectDialog({required this.project});

  final ProjectModel project;

  @override
  State<_EditProjectDialog> createState() => _EditProjectDialogState();
}

class _EditProjectDialogState extends State<_EditProjectDialog> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _technologies;
  late final TextEditingController _github;
  late final TextEditingController _demo;

  @override
  void initState() {
    super.initState();

    final project = widget.project;
    _title = TextEditingController(text: project.title);
    _description = TextEditingController(text: project.description);
    _technologies = TextEditingController(
      text: project.technologies.join(', '),
    );
    _github = TextEditingController(text: project.githubUrl ?? '');
    _demo = TextEditingController(text: project.demoUrl ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _technologies.dispose();
    _github.dispose();
    _demo.dispose();
    super.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Project'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field(_title, 'Project title'),
              _field(_description, 'Description', maxLines: 4),
              _field(_technologies, 'Technologies (comma separated)'),
              _field(_github, 'GitHub URL'),
              _field(_demo, 'Demo URL'),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context, {
              'title': _title.text,
              'description': _description.text,
              'technologies': _technologies.text
                  .split(',')
                  .map((item) => item.trim())
                  .where((item) => item.isNotEmpty)
                  .toList(),
              'githubUrl': _github.text,
              'demoUrl': _demo.text,
            });
          },
          child: const Text('Save changes'),
        ),
      ],
    );
  }
}
