import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../providers/app_provider.dart';
import '../widgets/neon_card.dart';
import '../theme/devhub_theme.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void searchUser(AppProvider app, String username) {
    final query = username.trim();
    if (query.isEmpty) return;
    controller.text = query;
    app.search(query);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final ar = app.languageCode == 'ar';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'GITHUB DEVHUB',
                    style: TextStyle(
                      color: DevHubColors.blue,
                      letterSpacing: 2,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ar ? 'اكتشف المواهب.' : 'Discover talent.',
                    style: const TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    ar
                        ? 'حلّل المطور وراء الكود.'
                        : 'Decode the developer behind the code.',
                    style: const TextStyle(color: DevHubColors.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: app.toggleTheme,
              icon: const Icon(Icons.brightness_6_outlined),
            ),
            IconButton(
              onPressed: app.toggleLanguage,
              icon: const Icon(Icons.language),
            ),
            IconButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SettingsScreen(),
                ),
              ),
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        const SizedBox(height: 24),
        NeonCard(
          glow: DevHubColors.royalBlue,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ar ? 'ابحث عن مطور' : 'Find a developer',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) => searchUser(app, value),
                decoration: InputDecoration(
                  hintText: ar ? 'مثال: torvalds' : 'e.g. torvalds',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    onPressed: () => searchUser(app, controller.text),
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      color: DevHubColors.blue,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: ['torvalds', 'octocat', 'gaearon']
                    .map(
                      (username) => ActionChip(
                        label: Text(username),
                        onPressed: () => searchUser(app, username),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (app.isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: CircularProgressIndicator(),
            ),
          ),
        if (app.error != null)
          NeonCard(
            glow: DevHubColors.red,
            child: Column(
              children: [
                const Icon(
                  Icons.wifi_off,
                  color: DevHubColors.pink,
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(app.error!, textAlign: TextAlign.center),
                TextButton.icon(
                  onPressed: () => app.search(controller.text),
                  icon: const Icon(Icons.refresh),
                  label: Text(ar ? 'إعادة المحاولة' : 'Retry'),
                ),
              ],
            ),
          ),
        if (app.selectedUser != null && !app.isLoading)
          InkWell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProfileScreen(
                  user: app.selectedUser!,
                  repos: app.repos,
                ),
              ),
            ),
            child: NeonCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundImage: CachedNetworkImageProvider(
                      app.selectedUser!.avatarUrl,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.selectedUser!.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '@${app.selectedUser!.login}',
                          style: const TextStyle(
                            color: DevHubColors.blue,
                          ),
                        ),
                        Text(
                          '${app.selectedUser!.followers} followers · '
                          '${app.selectedUser!.publicRepos} repos',
                          style: const TextStyle(
                            color: DevHubColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 16),
                ],
              ),
            ),
          ),
        if (app.recentSearches.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            ar ? 'عمليات البحث الأخيرة' : 'RECENT SEARCHES',
            style: const TextStyle(
              color: DevHubColors.muted,
              letterSpacing: 1.4,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: app.recentSearches
                .map(
                  (username) => ActionChip(
                    label: Text(username),
                    onPressed: () => searchUser(app, username),
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: 24),
        Text(
          ar ? 'اكتشاف سريع' : 'QUICK DISCOVERY',
          style: const TextStyle(
            color: DevHubColors.muted,
            letterSpacing: 1.5,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 10),
        NeonCard(
          child: Row(
            children: [
              const Icon(Icons.bolt, color: DevHubColors.pink),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ar
                      ? 'ابحث عن حسابات GitHub العامة واستكشف المستودعات واللغات والإحصائيات.'
                      : 'Search public GitHub profiles and explore repositories, languages and community stats.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
