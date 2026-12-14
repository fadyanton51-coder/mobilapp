
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/app_provider.dart';
import '../theme/devhub_theme.dart';
import '../widgets/neon_card.dart';
import 'profile_screen.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  final Set<String> _openingItems = {};

  Future<void> _openItem(
    BuildContext context,
    AppProvider app,
    Map<String, dynamic> item,
  ) async {
    final isRepository = item['type'] == 'repository';
    final id = '${item['id'] ?? item['login'] ?? ''}';
    final login = '${item['login'] ?? id}';

    if (id.isEmpty) return;

    if (isRepository) {
      final url = '${item['html_url'] ?? ''}';
      final uri = Uri.tryParse(url);

      if (uri == null ||
          (uri.scheme != 'https' && uri.scheme != 'http')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Repository link is unavailable.')),
        );
        return;
      }

      try {
        final opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );

        if (!opened && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open GitHub repository.')),
          );
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open GitHub repository.')),
          );
        }
      }
      return;
    }

    if (_openingItems.contains(id)) return;

    setState(() => _openingItems.add(id));

    try {
      final user = await app.github.getUser(login);
      final repos = await app.github.getRepos(login);

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProfileScreen(
            user: user,
            repos: repos,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load developer: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _openingItems.remove(id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final isArabic = app.languageCode == 'ar';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          isArabic ? 'مجموعتك' : 'YOUR COLLECTION',
          style: const TextStyle(
            color: DevHubColors.royalBlue,
            letterSpacing: 2,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isArabic ? 'العناصر المحفوظة' : 'Saved items',
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 18),

        if (app.saved.isEmpty)
          NeonCard(
            glow: DevHubColors.burgundy,
            child: Column(
              children: [
                const Icon(
                  Icons.bookmark_add_outlined,
                  size: 46,
                  color: DevHubColors.red,
                ),
                const SizedBox(height: 12),
                Text(
                  isArabic
                      ? 'مجموعتك لسه فاضية'
                      : 'Your collection is waiting',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isArabic
                      ? 'احفظ المطورين أو المستودعات المميزة وهتلاقيها هنا.'
                      : 'Save developers or repositories and find them here.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: DevHubColors.muted),
                ),
              ],
            ),
          )
        else
          ...app.saved.map((item) {
            final isRepository = item['type'] == 'repository';
            final id = '${item['id'] ?? item['login'] ?? ''}';
            final login = '${item['login'] ?? id}';
            final title = isRepository
                ? '${item['name'] ?? 'Repository'}'
                : '@$login';

            final subtitle = isRepository
                ? 'Repository • ★ ${item['stars'] ?? 0}'
                : 'GitHub developer';

            final isOpening = _openingItems.contains(id);

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _openItem(context, app, item),
                child: NeonCard(
                  child: Row(
                    children: [
                      if (!isRepository &&
                          (item['avatar_url']?.toString().isNotEmpty ?? false))
                        CircleAvatar(
                          radius: 21,
                          backgroundImage: CachedNetworkImageProvider(
                            '${item['avatar_url']}',
                          ),
                        )
                      else
                        Icon(
                          isRepository
                              ? Icons.code
                              : Icons.person_outline,
                          color: DevHubColors.royalBlue,
                          size: 28,
                        ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                color: DevHubColors.muted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isArabic
                                  ? 'اضغط للفتح'
                                  : 'Tap to open',
                              style: const TextStyle(
                                color: DevHubColors.royalBlue,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (isOpening)
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      else
                        IconButton(
                          tooltip: isArabic
                              ? 'إزالة من المحفوظات'
                              : 'Remove saved item',
                          onPressed: () => app.removeSavedItem(
                            id,
                            isRepository ? 'repository' : 'developer',
                          ),
                          icon: const Icon(
                            Icons.bookmark_remove_outlined,
                            color: DevHubColors.red,
                          ),
                        ),

                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: DevHubColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
