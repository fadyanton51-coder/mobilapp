
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/project_model.dart';
import '../services/profile_service.dart';
import '../services/project_service.dart';
import '../services/messenger_service.dart';
import '../theme/devhub_theme.dart';
import '../widgets/neon_card.dart';
import 'conversation_screen.dart';

class PublicDeveloperProfileScreen extends StatefulWidget {
  const PublicDeveloperProfileScreen({
    super.key,
    required this.uid,
  });

  final String uid;

  @override
  State<PublicDeveloperProfileScreen> createState() =>
      _PublicDeveloperProfileScreenState();
}

class _PublicDeveloperProfileScreenState
    extends State<PublicDeveloperProfileScreen> {
  final ProfileService profileService = ProfileService();
  final ProjectService projectService = ProjectService();
  final MessengerService messengerService = MessengerService();

  bool openingChat = false;

  String value(
    Map<String, dynamic> data,
    String key, [
    String fallback = '',
  ]) {
    return (data[key] ?? fallback).toString();
  }

  List<String> skills(Map<String, dynamic> data) {
    final raw = data['skills'];
    return raw is List
        ? raw.map((item) => item.toString()).toList()
        : [];
  }

  Map<String, String> links(Map<String, dynamic> data) {
    final raw = data['links'];
    if (raw is! Map) return {};

    return raw.map(
      (key, item) => MapEntry(key.toString(), item.toString()),
    );
  }

  Future<void> openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this link.'),
          ),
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

  Future<void> openPhone(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return;

    final uri = Uri(scheme: 'tel', path: digits);

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this app.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open contact action: $e')),
        );
      }
    }
  }

  Future<void> messageDeveloper(
    Map<String, dynamic> data,
  ) async {
    if (openingChat) return;

    setState(() => openingChat = true);

    try {
      final chatId = await messengerService.openPrivateChat({
        ...data,
        'uid': widget.uid,
      });

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ConversationScreen(
            chatId: chatId,
            title: value(data, 'displayName', 'Developer'),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open conversation: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => openingChat = false);
    }
  }

  Widget sectionTitle(String title, IconData icon) {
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

  Widget contactSection(
    String phone,
    Map<String, String> socialLinks,
  ) {
    final extra = socialLinks.entries
        .where((entry) => entry.value.trim().isNotEmpty)
        .toList();

    return NeonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle(
            'Contact information',
            Icons.contact_phone_outlined,
          ),
          if (phone.trim().isEmpty && extra.isEmpty)
            const Text(
              'No phone number or additional contact information provided.',
            ),
          if (phone.trim().isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.phone),
              title: Text(phone),
              subtitle: const Text('Phone number'),
              trailing: IconButton(
                tooltip: 'Call',
                onPressed: () => openPhone(phone),
                icon: const Icon(Icons.call),
              ),
            ),
          ...extra.map(
            (entry) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.link),
              title: Text(entry.key),
              subtitle: SelectableText(entry.value),
              onTap: () => openUrl(entry.value),
            ),
          ),
        ],
      ),
    );
  }

  Widget projectCard(ProjectModel project) {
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
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              project.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (project.description.isNotEmpty) ...[
              const SizedBox(height: 7),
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
                    onPressed: () => openUrl(project.githubUrl!),
                    icon: const Icon(Icons.code, size: 17),
                    label: const Text('GitHub'),
                  ),
                if (project.demoUrl?.isNotEmpty == true)
                  OutlinedButton.icon(
                    onPressed: () => openUrl(project.demoUrl!),
                    icon: const Icon(Icons.open_in_new, size: 17),
                    label: const Text('Live Demo'),
                  ),
                if (project.zipUrl?.isNotEmpty == true)
                  FilledButton.icon(
                    onPressed: () => openUrl(project.zipUrl!),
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

  Widget projectsSection() {
    return StreamBuilder<List<ProjectModel>>(
      stream: projectService.watchDeveloperProjects(widget.uid),
      builder: (context, snapshot) {
        return NeonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              sectionTitle(
                'Portfolio & Projects',
                Icons.folder_open_outlined,
              ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (snapshot.hasError)
                Text('Could not load projects: ${snapshot.error}')
              else if (snapshot.data == null ||
                  snapshot.data!.isEmpty)
                const Text(
                  'This developer has not published any projects yet.',
                )
              else
                ...snapshot.data!.map(projectCard),
            ],
          ),
        );
      },
    );
  }

  Widget buildProfile(Map<String, dynamic> data) {
    final name = value(data, 'displayName', 'Developer');
    final username = value(data, 'username');
    final photo = value(data, 'photoUrl');
    final bio = value(data, 'bio');
    final phone = value(data, 'phone');
    final skillList = skills(data);
    final socialLinks = links(data);
    final online = data['isOnline'] == true;

    final initial = name.trim().isEmpty
        ? 'D'
        : name.trim()[0].toUpperCase();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
      children: [
        NeonCard(
          child: Column(
            children: [
              CircleAvatar(
                radius: 58,
                backgroundColor: DevHubColors.panel,
                backgroundImage:
                    photo.isNotEmpty ? NetworkImage(photo) : null,
                child: photo.isEmpty
                    ? Text(
                        initial,
                        style: const TextStyle(fontSize: 38),
                      )
                    : null,
              ),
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
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.circle,
                    size: 9,
                    color: online ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 6),
                  Text(online ? 'Online' : 'Offline'),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      openingChat ? null : () => messageDeveloper(data),
                  icon: openingChat
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.chat_bubble_outline),
                  label: Text(
                    openingChat ? 'Opening...' : 'Message Developer',
                  ),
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
              sectionTitle('About Me', Icons.person_outline),
              Text(
                bio.isEmpty ? 'No introduction added yet.' : bio,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        NeonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              sectionTitle('Skills', Icons.code),
              if (skillList.isEmpty)
                const Text('No skills added yet.')
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: skillList
                      .map((skill) => Chip(label: Text(skill)))
                      .toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        contactSection(phone, socialLinks),
        const SizedBox(height: 16),
        projectsSection(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Developer Profile'),
      ),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: profileService.watchDeveloperProfile(widget.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Could not load profile: ${snapshot.error}',
              ),
            );
          }

          final data = snapshot.data;

          if (data == null) {
            return const Center(
              child: Text('Developer profile not found.'),
            );
          }

          return buildProfile(data);
        },
      ),
    );
  }
}
