
import 'dart:async';

import 'package:flutter/material.dart';

import '../services/messenger_service.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() =>
      _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final MessengerService service = MessengerService();
  final TextEditingController name = TextEditingController();
  final TextEditingController search = TextEditingController();

  final List<Map<String, dynamic>> results = [];
  final List<Map<String, dynamic>> selected = [];

  Timer? searchDebounce;
  int searchRequestId = 0;

  bool loading = false;
  bool creating = false;

  void findUsers(String value) {
    searchDebounce?.cancel();

    final query = value.trim();
    final requestId = ++searchRequestId;

    if (query.length < 2) {
      setState(() {
        results.clear();
        loading = false;
      });
      return;
    }

    setState(() => loading = true);

    searchDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _loadUsers(query, requestId),
    );
  }

  Future<void> _loadUsers(
    String query,
    int requestId,
  ) async {
    try {
      final data = await service.searchUsers(query);

      if (!mounted || requestId != searchRequestId) return;

      final filtered = data.where((person) {
        final uid = person['uid']?.toString();

        return uid != null &&
            uid.isNotEmpty &&
            !selected.any((item) => item['uid'] == uid);
      }).toList();

      setState(() {
        results
          ..clear()
          ..addAll(filtered);
        loading = false;
      });
    } catch (e) {
      if (!mounted || requestId != searchRequestId) return;

      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Search failed: $e')),
      );
    }
  }

  void _selectUser(Map<String, dynamic> person) {
    final uid = person['uid']?.toString();

    if (uid == null || uid.isEmpty) return;

    final exists = selected.any(
      (item) => item['uid'] == uid,
    );

    setState(() {
      if (exists) {
        selected.removeWhere(
          (item) => item['uid'] == uid,
        );
      } else {
        selected.add(Map<String, dynamic>.from(person));
      }
    });

    findUsers(search.text);
  }

  void _removeUser(Map<String, dynamic> person) {
    final uid = person['uid']?.toString();

    setState(() {
      selected.removeWhere(
        (item) => item['uid'] == uid,
      );
    });

    findUsers(search.text);
  }

  Future<void> create() async {
    final groupName = name.text.trim();

    if (groupName.isEmpty) {
      _showMessage('Please enter a group name.');
      return;
    }

    if (selected.isEmpty) {
      _showMessage('Select at least one member.');
      return;
    }

    if (creating) return;

    setState(() => creating = true);

    try {
      final id = await service.createGroup(
        name: groupName,
        members: List<Map<String, dynamic>>.from(selected),
      );

      if (!mounted) return;

      Navigator.of(context).pop(id);
    } catch (e) {
      if (!mounted) return;

      setState(() => creating = false);
      _showMessage('Could not create group: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    searchDebounce?.cancel();
    name.dispose();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create group'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: name,
              enabled: !creating,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Group name',
                prefixIcon: Icon(Icons.groups_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: search,
              enabled: !creating,
              decoration: const InputDecoration(
                labelText: 'Find developers',
                hintText: 'Enter at least 2 characters',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: findUsers,
            ),
            if (selected.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Selected members (${selected.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: selected.map((person) {
                    final displayName =
                        (person['displayName'] ?? 'Developer')
                            .toString();

                    return Chip(
                      label: Text(displayName),
                      onDeleted: creating
                          ? null
                          : () => _removeUser(person),
                    );
                  }).toList(),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Expanded(
              child: loading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : results.isEmpty
                      ? Center(
                          child: Text(
                            search.text.trim().length < 2
                                ? 'Search for developers to add.'
                                : 'No developers found.',
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.builder(
                          itemCount: results.length,
                          itemBuilder: (context, index) {
                            final person = results[index];

                            final displayName =
                                (person['displayName'] ??
                                        'Developer')
                                    .toString();

                            final email =
                                (person['email'] ?? '').toString();

                            return ListTile(
                              leading: CircleAvatar(
                                child: Text(
                                  displayName.isNotEmpty
                                      ? displayName[0].toUpperCase()
                                      : '?',
                                ),
                              ),
                              title: Text(displayName),
                              subtitle: Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const Icon(
                                Icons.add_circle_outline,
                              ),
                              onTap: creating
                                  ? null
                                  : () => _selectUser(person),
                            );
                          },
                        ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: creating ? null : create,
                icon: creating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.group_add),
                label: Text(
                  creating ? 'Creating...' : 'Create group',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
