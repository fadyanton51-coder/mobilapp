
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'public_developer_profile_screen.dart';

import '../providers/app_provider.dart';
import '../services/messenger_service.dart';
import '../services/presence_service.dart';
import '../theme/devhub_theme.dart';
import '../widgets/chat_list_tile.dart';
import 'conversation_screen.dart';
import 'create_group_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with WidgetsBindingObserver {
  final service = MessengerService();
  final presence = PresenceService();
  final search = TextEditingController();

  int tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await service.publishProfile();
        await presence.updateStatus(true);
      } catch (_) {}
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    presence
        .updateStatus(state == AppLifecycleState.resumed)
        .catchError((_) {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final isArabic = app.languageCode == 'ar';

    if (app.firebase.currentUser == null) {
      return Center(
        child: Text(
          isArabic
              ? 'سجّل الدخول لاستخدام Messenger'
              : 'Sign in to use Messenger',
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DEVHUB / MESSENGER',
                      style: TextStyle(
                        color: DevHubColors.cyan,
                        letterSpacing: 1.5,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      isArabic ? 'محادثاتك' : 'Messenger',
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isArabic ? 'مجموعة جديدة' : 'New group',
                icon: const Icon(Icons.group_add),
                onPressed: () async {
                  final id = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CreateGroupScreen(),
                    ),
                  );

                  if (id != null && mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ConversationScreen(
                          chatId: id,
                          title: 'Group',
                          isGroup: true,
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SegmentedButton<int>(
            segments: [
              ButtonSegment(
                value: 0,
                label: Text(isArabic ? 'المحادثات' : 'Chats'),
                icon: const Icon(Icons.chat),
              ),
              ButtonSegment(
                value: 1,
                label: Text(isArabic ? 'العامة' : 'Public'),
                icon: const Icon(Icons.public),
              ),
              ButtonSegment(
                value: 2,
                label: Text(isArabic ? 'اكتشف' : 'Discover'),
                icon: const Icon(Icons.person_search),
              ),
            ],
            selected: {tab},
            onSelectionChanged: (value) {
              setState(() => tab = value.first);
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: IndexedStack(
            index: tab,
            children: [
              _chats(isArabic),
              _publicLobby(isArabic),
              _discover(isArabic),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chats(bool ar) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: service.watchChats(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final chats = snapshot.data!;

        if (chats.isEmpty) {
          return Center(
            child: Text(
              ar
                  ? 'لا توجد محادثات. اكتشف مطورين وابدأ محادثة.'
                  : 'No chats yet. Find developers to start.',
            ),
          );
        }

        return ListView.builder(
          itemCount: chats.length,
          itemBuilder: (context, index) {
            final chat = chats[index];
            final isGroup = chat['type'] == 'group';
            final title = isGroup
                ? '${chat['title'] ?? 'Group'}'
                : _privateTitle(chat);

            return ChatListTile(
              title: title,
              subtitle: '${chat['lastMessage'] ?? ''}',
              group: isGroup,
              photoUrl: isGroup ? '${chat['photoUrl'] ?? ''}' : _privatePhoto(chat),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ConversationScreen(
                      chatId: chat['id'],
                      title: title,
                      isGroup: isGroup,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  String _privatePhoto(Map<String, dynamic> chat) {
    final photos = Map<String, dynamic>.from(chat['memberPhotos'] ?? {});
    final members = List<String>.from(chat['memberIds'] ?? []);
    for (final id in members) {
      if (id != service.user.uid) return (photos[id] ?? '').toString();
    }
    return '';
  }

  String _privateTitle(Map<String, dynamic> chat) {
    final names =
        Map<String, dynamic>.from(chat['memberNames'] ?? {});
    final members = List<String>.from(chat['memberIds'] ?? []);

    for (final id in members) {
      if (id != service.user.uid) {
        return '${names[id] ?? 'Developer'}';
      }
    }

    return 'Private chat';
  }

  
Widget _discover(bool ar) {
  return Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(14),
        child: TextField(
          controller: search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: ar
                ? 'ابحث باسم المطور أو Username'
                : 'Search developer name or username',
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: service.searchUsers(search.text),
          builder: (context, snapshot) {
            if (search.text.trim().isEmpty) {
              return Center(
                child: Text(
                  ar
                      ? 'اكتب اسم المطور للبحث'
                      : 'Type a developer name to search',
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Text('Search failed: ${snapshot.error}'),
              );
            }

            final users = snapshot.data ?? [];

            if (users.isEmpty) {
              return Center(
                child: Text(
                  ar
                      ? 'لا توجد نتائج. يجب أن يفتح المستخدم Messenger مرة واحدة.'
                      : 'No results. The user must open Messenger once.',
                ),
              );
            }

            return ListView.builder(
              itemCount: users.length,
              itemBuilder: (context, index) {
                final person = users[index];
                final name =
                    '${person['displayName'] ?? 'Developer'}';
                final username =
                    '${person['username'] ?? ''}';
                final photoUrl =
                    '${person['photoUrl'] ?? ''}';

                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: photoUrl.isNotEmpty
                        ? NetworkImage(photoUrl)
                        : null,
                    child: photoUrl.isEmpty
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  title: Text(name),
                  subtitle: Text(
                    username.isNotEmpty
                        ? '@$username'
                        : (ar ? 'مطور DevHub' : 'DevHub Developer'),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PublicDeveloperProfileScreen(
                          uid: '${person['uid']}',
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    ],
  );
}

  Widget _publicLobby(bool ar) {
    final firebase = context.read<AppProvider>().firebase;
    final user = firebase.currentUser;

    if (user == null) {
      return const Center(child: Text('Sign in first.'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: firebase.messages('public-lobby'),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final docs = snapshot.data!.docs;

        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[docs.length - 1 - index].data();
            final mine = data['senderId'] == user.uid;

            return Align(
              alignment: mine
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                constraints: const BoxConstraints(maxWidth: 300),
                decoration: BoxDecoration(
                  color: mine
                      ? DevHubColors.burgundy.withValues(alpha: .3)
                      : DevHubColors.panel,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mine
                          ? (ar ? 'أنت' : 'You')
                          : '${data['senderEmail'] ?? 'Developer'}',
                      style: const TextStyle(
                        color: DevHubColors.cyan,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${data['text'] ?? ''}'),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
