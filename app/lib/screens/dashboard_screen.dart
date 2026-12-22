import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Screen #2: Main Dashboard — immediate access to every AI SUPER studio.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.state});
  final AppState state;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _quickPrompt = TextEditingController();

  @override
  void dispose() {
    _quickPrompt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final theme = Theme.of(context);
    final isWide = MediaQuery.of(context).size.width >= 900;

    final studios = <_StudioTileData>[
      _StudioTileData('AI Chat', 'Streaming multi-model chat', Icons.chat_bubble_rounded,
          AiSuperColors.electricBlue, AppRoute.chat),
      _StudioTileData('Voice Live', 'Real-time spoken dialogue', Icons.graphic_eq_rounded,
          AiSuperColors.cyanAccent, AppRoute.voice),
      _StudioTileData('Image Studio', 'Text-to-image & variations', Icons.auto_awesome_rounded,
          AiSuperColors.royalPurple, AppRoute.images),
      _StudioTileData('Video Lab', 'Up to 2 GB chunked uploads', Icons.movie_creation_rounded,
          const Color(0xFFEC4899), AppRoute.video),
      _StudioTileData('Files & Docs', 'PDF, DOCX, CSV, XLSX Q&A', Icons.description_rounded,
          const Color(0xFFF59E0B), AppRoute.files),
      _StudioTileData('Deep Research', 'Cited multi-step synthesis', Icons.travel_explore_rounded,
          const Color(0xFF10B981), AppRoute.research),
      _StudioTileData('Coding IDE', 'Editor, terminal & review', Icons.code_rounded,
          const Color(0xFF6366F1), AppRoute.coding),
      _StudioTileData('AI Agents', '8 permission-gated agents', Icons.smart_toy_rounded,
          const Color(0xFF0EA5E9), AppRoute.agents),
    ];

    return ListView(
      padding: EdgeInsets.all(isWide ? 28 : 16),
      children: [
        // Hero Banner
        Container(
          padding: EdgeInsets.all(isWide ? 28 : 20),
          decoration: BoxDecoration(
            gradient: Theme.of(context).brightness == Brightness.dark
                ? AiSuperColors.subtleHeroGradient
                : const LinearGradient(
                    colors: [Color(0xFFE0ECFF), Color(0xFFEDE9FE), Color(0xFFCFFAFE)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.28),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  const StatusPill(
                    label: 'No Sign-In Edition',
                    color: AiSuperColors.success,
                    icon: Icons.verified_user_outlined,
                  ),
                  StatusPill(
                    label: s.backendOnline ? 'API Connected' : 'Local-First Ready',
                    color: s.backendOnline ? AiSuperColors.cyanAccent : AiSuperColors.warning,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'What would you like to build or discover?',
                style: theme.textTheme.headlineMedium?.copyWith(fontSize: isWide ? 28 : 22),
              ),
              const SizedBox(height: 6),
              Text(
                'ONE APP. EVERY AI. UNLIMITED POSSIBILITIES.',
                style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.2),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _quickPrompt,
                      onSubmitted: (v) {
                        if (v.trim().isEmpty) return;
                        final text = v.trim();
                        _quickPrompt.clear();
                        s.startNewChat(initialPrompt: text);
                      },
                      decoration: InputDecoration(
                        hintText: 'Ask anything, draft code, summarize a doc...',
                        prefixIcon: const Icon(Icons.auto_awesome),
                        fillColor: theme.colorScheme.surface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: () {
                      final text = _quickPrompt.text.trim();
                      _quickPrompt.clear();
                      s.startNewChat(initialPrompt: text.isEmpty ? null : text);
                    },
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: Text(isWide ? 'Start Chat' : 'Go'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.hub_outlined, size: 15),
                    label: Text('Model: ${s.selectedModel.displayName}'),
                    onPressed: () => s.navigate(AppRoute.models),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.folder_outlined, size: 15),
                    label: Text('${s.projects.length} Project(s)'),
                    onPressed: () => s.navigate(AppRoute.projects),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.settings_outlined, size: 15),
                    label: const Text('Backend Setup'),
                    onPressed: () => s.navigate(AppRoute.help),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Text('AI Workspaces & Studios', style: theme.textTheme.titleLarge),
            const Spacer(),
            TextButton(
              onPressed: () => s.navigate(AppRoute.search),
              child: const Text('Search All'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: studios.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isWide ? 4 : 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: isWide ? 1.55 : 1.28,
          ),
          itemBuilder: (context, index) {
            final item = studios[index];
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => s.navigate(item.route),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: item.color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(item.icon, color: item.color, size: 22),
                      ),
                      const Spacer(),
                      Text(item.title,
                          style: theme.textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(item.subtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Text('Recent Conversations', style: theme.textTheme.titleLarge),
            const Spacer(),
            TextButton(
              onPressed: () => s.navigate(AppRoute.history),
              child: const Text('View History'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (s.sortedChats.isEmpty)
          EmptyStateCard(
            icon: Icons.chat_outlined,
            title: 'Your workspace is ready',
            subtitle:
                'No account needed. Start a conversation, organize a project, or explore any studio above.',
            actionLabel: 'Start First Chat',
            onAction: () => s.startNewChat(),
          )
        else
          ...s.sortedChats.take(4).map(
                (chat) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      onTap: () => s.openChat(chat.id),
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.14),
                        child: Icon(
                          chat.isPinned ? Icons.push_pin_rounded : Icons.chat_bubble_outline,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      title: Text(chat.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${chat.modelId} · ${chat.messages.length} msg(s)'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  ),
                ),
              ),
      ],
    );
  }
}

class _StudioTileData {
  const _StudioTileData(this.title, this.subtitle, this.icon, this.color, this.route);
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final AppRoute route;
}
