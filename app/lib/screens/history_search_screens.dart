import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../widgets/common.dart';

/// Screen #13: Conversation History.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.state});
  final AppState state;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final items = s.sortedChats
        .where((c) => c.title.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: 'Filter conversation history...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          EmptyStateCard(
            icon: Icons.history_rounded,
            title: 'No matching conversations',
            subtitle: 'Start a new conversation anytime — all history persists locally without sign-in.',
            actionLabel: 'Start Chat',
            onAction: () => s.startNewChat(),
          )
        else
          ...items.map((chat) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => s.openChat(chat.id),
                  leading: Icon(chat.isPinned ? Icons.push_pin_rounded : Icons.chat_bubble_outline),
                  title: Text(chat.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${chat.modelId} · ${chat.messages.length} msg(s)'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (act) async {
                      if (act == 'pin') {
                        await s.togglePinChat(chat.id);
                      } else if (act == 'delete') {
                        await s.deleteChat(chat.id);
                      } else if (act == 'rename') {
                        final ctrl = TextEditingController(text: chat.title);
                        final next = await showDialog<String>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Rename Chat'),
                            content: TextField(controller: ctrl, autofocus: true),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx, ctrl.text),
                                child: const Text('Save'),
                              ),
                            ],
                          ),
                        );
                        if (next != null) await s.renameChat(chat.id, next);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'pin', child: Text(chat.isPinned ? 'Unpin' : 'Pin')),
                      const PopupMenuItem(value: 'rename', child: Text('Rename')),
                      const PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              )),
      ],
    );
  }
}

/// Screen #14: Global Search across chats, projects, files, and research reports.
class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key, required this.state});
  final AppState state;

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final q = _q.trim().toLowerCase();
    final chats = q.isEmpty
        ? s.chats
        : s.chats.where((c) => c.title.toLowerCase().contains(q) || c.messages.any((m) => m.content.toLowerCase().contains(q))).toList();
    final projects = q.isEmpty
        ? s.projects
        : s.projects.where((p) => p.name.toLowerCase().contains(q) || p.description.toLowerCase().contains(q)).toList();
    final files = q.isEmpty
        ? s.files
        : s.files.where((f) => f.name.toLowerCase().contains(q)).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          autofocus: false,
          onChanged: (v) => setState(() => _q = v),
          decoration: const InputDecoration(
            hintText: 'Search chats, projects, files, and research...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 16),
        Text('Conversations (${chats.length})', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        ...chats.map((c) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.chat_outlined),
                title: Text(c.title),
                onTap: () => s.openChat(c.id),
              ),
            )),
        const SizedBox(height: 12),
        Text('Projects (${projects.length})', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        ...projects.map((p) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.folder_outlined),
                title: Text(p.name),
                onTap: () => s.navigate(AppRoute.projects),
              ),
            )),
        const SizedBox(height: 12),
        Text('Files (${files.length})', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        ...files.map((f) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(f.name),
                subtitle: Text(f.category),
                onTap: () => s.navigate(f.category == 'video' ? AppRoute.video : AppRoute.files),
              ),
            )),
      ],
    );
  }
}
