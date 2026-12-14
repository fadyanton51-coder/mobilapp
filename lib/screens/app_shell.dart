
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/push_service.dart';
import '../services/presence_service.dart';
import '../services/profile_service.dart';
import '../services/zego_call_service.dart';
import '../theme/devhub_theme.dart';
import '../widgets/ambient_background.dart';

import 'search_screen.dart';
import 'bookmarks_screen.dart';
import 'compare_screen.dart';
import 'chat_screen.dart';
import 'repository_explorer_screen.dart';
import 'developer_profile_screen.dart';
import 'projects_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with WidgetsBindingObserver {
  int index = 0;

  bool _servicesInitialized = false;

  final List<Widget> pages = const [
    SearchScreen(),
    BookmarksScreen(),
    CompareScreen(),
    RepositoryExplorerScreen(),
    ProjectsScreen(),
    ChatScreen(),
    DeveloperProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _servicesInitialized) return;
      _initializeServices();
    });
  }

  Future<void> _initializeServices() async {
    if (_servicesInitialized) return;
    _servicesInitialized = true;

    final firebase = context.read<AppProvider>().firebase;
    final user = FirebaseAuth.instance.currentUser;

    try {
      await PushService.initializeForCurrentUser();
    } catch (e) {
      debugPrint('Push initialization failed: $e');
    }

    if (user != null) {
      try {
        String userName = user.displayName?.trim() ?? '';

        try {
          final profile = await ProfileService().getMyProfile();

          final profileName =
              profile?['displayName']?.toString().trim() ?? '';

          final username =
              profile?['username']?.toString().trim() ?? '';

          if (profileName.isNotEmpty) {
            userName = profileName;
          } else if (username.isNotEmpty) {
            userName = username;
          }
        } catch (e) {
          debugPrint('Could not load Zego user profile: $e');
        }

        if (userName.isEmpty) {
          userName = user.email?.split('@').first ?? '';
        }

        if (userName.isEmpty) {
          userName = 'Developer';
        }

        await ZegoCallService.instance.initialize(
          userId: user.uid,
          userName: userName,
        );
      } catch (e) {
        debugPrint('Zego initialization failed: $e');
      }
    }

    if (!mounted) return;

    try {
      await PresenceService().updateStatus(true);
    } catch (e) {
      debugPrint('Presence initialization failed: $e');
    }

    if (!mounted) return;

    try {
      await firebase.joinPublicLobby();
    } catch (e) {
      debugPrint('Public lobby initialization failed: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (FirebaseAuth.instance.currentUser == null) return;

    final isForeground = state == AppLifecycleState.resumed;

    PresenceService().updateStatus(isForeground).catchError((e) {
      debugPrint('Presence update failed: $e');
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    if (FirebaseAuth.instance.currentUser != null) {
      PresenceService().updateStatus(false).catchError((e) {
        debugPrint('Presence offline update failed: $e');
      });
    }

    // Zego is an app-level service.
    // Do not uninitialize it when AppShell is disposed,
    // because an active call may still be running.

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final isArabic = app.languageCode == 'ar';

    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.explore_outlined),
        selectedIcon: const Icon(Icons.explore),
        label: isArabic ? 'اكتشف' : 'Discover',
      ),
      NavigationDestination(
        icon: const Icon(Icons.bookmark_border),
        selectedIcon: const Icon(Icons.bookmark),
        label: isArabic ? 'المحفوظات' : 'Saved',
      ),
      NavigationDestination(
        icon: const Icon(Icons.compare_arrows),
        selectedIcon: const Icon(Icons.compare),
        label: isArabic ? 'مقارنة' : 'Compare',
      ),
      NavigationDestination(
        icon: const Icon(Icons.account_tree_outlined),
        selectedIcon: const Icon(Icons.account_tree),
        label: isArabic ? 'المستودعات' : 'Explore',
      ),
      NavigationDestination(
        icon: const Icon(Icons.folder_open_outlined),
        selectedIcon: const Icon(Icons.folder),
        label: isArabic ? 'المشاريع' : 'Projects',
      ),
      NavigationDestination(
        icon: const Icon(Icons.forum_outlined),
        selectedIcon: const Icon(Icons.forum),
        label: isArabic ? 'المحادثات' : 'Chat',
      ),
      NavigationDestination(
        icon: const Icon(Icons.person_outline),
        selectedIcon: const Icon(Icons.person),
        label: isArabic ? 'ملفي' : 'Profile',
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: AmbientBackground(
        child: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.025, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey(index),
              child: pages[index],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) {
          setState(() => index = value);
        },
        destinations: destinations,
        backgroundColor: app.isDark
            ? const Color(0xF20B1633)
            : const Color(0xF2FFFFFF),
        indicatorColor:
            DevHubColors.blue.withValues(alpha: 0.18),
        labelBehavior:
            NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
