import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/project_model.dart';
import '../services/project_service.dart';
import '../theme/devhub_theme.dart';
import '../widgets/neon_card.dart';
import 'create_project_screen.dart';

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this link.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this link.')),
        );
      }
    }
  }

  Future<void> _addProject(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const CreateProjectScreen(),
      ),
    );
  }

  Widget _projectCard(BuildContext context, ProjectModel project) {
    final textColor = Theme.of(context).colorScheme.onSurface;

    return NeonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (project.coverUrl != null && project.coverUrl!.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                project.coverUrl!,
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 120,
                  color: DevHubColors.blue.withValues(alpha: 0.08),
                  child: const Icon(
                    Icons.code,
                    size: 42,
                    color: DevHubColors.blue,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Text(
            project.title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          if (project.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              project.description,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor.withValues(alpha: 0.75),
                height: 1.5,
              ),
            ),
          ],
          if (project.technologies.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: project.technologies.map((technology) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: DevHubColors.blue.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: DevHubColors.blue.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    technology,
                    style: const TextStyle(
                      color: DevHubColors.blue,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (project.zipUrl != null && project.zipUrl!.isNotEmpty)
                FilledButton.icon(
                  onPressed: () => _openUrl(context, project.zipUrl!),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Download ZIP'),
                ),
              if (project.githubUrl != null &&
                  project.githubUrl!.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => _openUrl(context, project.githubUrl!),
                  icon: const Icon(Icons.code, size: 18),
                  label: const Text('GitHub'),
                ),
              if (project.demoUrl != null && project.demoUrl!.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => _openUrl(context, project.demoUrl!),
                  icon: const Icon(Icons.open_in_new, size: 17),
                  label: const Text('Live Demo'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Community Projects',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _addProject(context),
                  icon: const Icon(Icons.add, size: 19),
                  label: const Text('Add Project'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Explore projects shared by developers.',
              style: TextStyle(
                color: textColor.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: StreamBuilder<List<ProjectModel>>(
                stream: ProjectService().watchPublicProjects(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Could not load projects.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: textColor.withValues(alpha: 0.7),
                        ),
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final projects = snapshot.data ?? [];

                  if (projects.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.folder_open_outlined,
                            size: 58,
                            color: DevHubColors.muted,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No public projects yet',
                            style: TextStyle(
                              color: DevHubColors.muted,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Be the first to publish a project.',
                            style: TextStyle(
                              color: DevHubColors.muted,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: projects.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      return _projectCard(context, projects[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
