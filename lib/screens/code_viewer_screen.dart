import 'package:flutter/material.dart';

import '../theme/devhub_theme.dart';
import '../services/github_service.dart';

class CodeViewerScreen extends StatefulWidget {
  final GithubService github;
  final String owner;
  final String repository;
  final String path;
  final String branch;

  const CodeViewerScreen({
    super.key,
    required this.github,
    required this.owner,
    required this.repository,
    required this.path,
    required this.branch,
  });

  @override
  State<CodeViewerScreen> createState() => _CodeViewerScreenState();
}

class _CodeViewerScreenState extends State<CodeViewerScreen> {
  late Future<String> _content;

  @override
  void initState() {
    super.initState();
    _content = _load();
  }

  Future<String> _load() {
    return widget.github.getFileContent(
      widget.owner,
      widget.repository,
      widget.path,
      widget.branch,
    );
  }

  @override
  Widget build(BuildContext context) {
    final fileName = widget.path.split('/').last;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          fileName,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 11,
            ),
            color: DevHubColors.panel,
            child: Text(
              '${widget.owner}/${widget.repository}/${widget.path}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: DevHubColors.blue,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<String>(
              future: _content,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 42,
                            color: DevHubColors.red,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () {
                              setState(() {
                                _content = _load();
                              });
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return SelectionArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(
                      snapshot.data ?? '',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        height: 1.55,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}