import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../screens/admin_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/history_search_screens.dart';
import '../screens/media_screens.dart';
import '../screens/models_screen.dart';
import '../screens/settings_screens.dart';
import '../screens/voice_screen.dart';
import '../screens/workspace_screens.dart';
import 'common.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.state});
  final AppState state;

  String _titleFor(AppRoute route) {
    switch (route) {
      case AppRoute.dashboard:
        return 'AI SUPER';
      case AppRoute.chat:
        return 'AI Chat';
      case AppRoute.models:
        return 'AI Models';
      case AppRoute.voice:
        return 'Live Voice';
      case AppRoute.images:
        return 'Image Studio';
      case AppRoute.video:
        return 'Video Workspace';
      case AppRoute.files:
        return 'File Analysis';
      case AppRoute.research:
        return 'Deep Research';
      case AppRoute.coding:
        return 'Coding Workspace';
      case AppRoute.agents:
        return 'AI Agents';
      case AppRoute.projects:
        return 'Projects';
      case AppRoute.history:
        return 'History';
      case AppRoute.search:
        return 'Search';
      case AppRoute.appearanceSettings:
        return 'Appearance';
      case AppRoute.aiSettings:
        return 'AI Settings';
      case AppRoute.privacySettings:
        return 'Privacy';
      case AppRoute.dataManagement:
        return 'Local Data';
      case AppRoute.help:
        return 'Help & Setup';
      case AppRoute.admin:
        return 'Admin Console';
    }
  }

  Widget _bodyFor(AppRoute route) {
    switch (route) {
      case AppRoute.dashboard:
        return DashboardScreen(state: state);
      case AppRoute.chat:
        return ChatScreen(state: state);
      case AppRoute.models:
        return ModelsScreen(state: state);
      case AppRoute.voice:
        return VoiceScreen(state: state);
      case AppRoute.images:
        return ImageStudioScreen(state: state);
      case AppRoute.video:
        return VideoWorkspaceScreen(state: state);
      case AppRoute.files:
        return FilesAnalysisScreen(state: state);
      case AppRoute.research:
        return ResearchScreen(state: state);
      case AppRoute.coding:
        return CodingWorkspaceScreen(state: state);
      case AppRoute.agents:
        return AgentsScreen(state: state);
      case AppRoute.projects:
        return ProjectsScreen(state: state);
      case AppRoute.history:
        return HistoryScreen(state: state);
      case AppRoute.search:
        return GlobalSearchScreen(state: state);
      case AppRoute.appearanceSettings:
        return AppearanceSettingsScreen(state: state);
      case AppRoute.aiSettings:
        return AiSettingsScreen(state: state);
      case AppRoute.privacySettings:
        return PrivacySettingsScreen(state: state);
      case AppRoute.dataManagement:
        return LocalDataScreen(state: state);
      case AppRoute.help:
        return HelpSupportScreen(state: state);
      case AppRoute.admin:
        return AdminDashboardScreen(state: state);
    }
  }

  int _bottomIndex(AppRoute r) {
    if (r == AppRoute.dashboard) return 0;
    if (r == AppRoute.chat) return 1;
    if (r == AppRoute.voice ||
        r == AppRoute.images ||
        r == AppRoute.video ||
        r == AppRoute.files ||
        r == AppRoute.research ||
        r == AppRoute.coding ||
        r == AppRoute.agents) {
      return 2;
    }
    if (r == AppRoute.projects) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 960;
    final theme = Theme.of(context);
    final sidebar = _NavigationSidebar(
      state: state,
      onSelected: (route) {
        state.navigate(route);
        if (!isWide) Navigator.maybePop(context);
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (!isWide) ...[
              const AiSuperLogo(size: 28, borderRadius: 8),
              const SizedBox(width: 10),
            ],
            Text(_titleFor(state.currentRoute)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => state.navigate(AppRoute.search),
          ),
          IconButton(
            tooltip: 'Toggle Dark/Light Theme',
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () => state.setThemeMode(
              theme.brightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
            ),
          ),
          IconButton(
            tooltip: 'AI Models',
            icon: const Icon(Icons.hub_outlined),
            onPressed: () => state.navigate(AppRoute.models),
          ),
        ],
      ),
      drawer: isWide ? null : Drawer(child: sidebar),
      body: Row(
        children: [
          if (isWide)
            Container(
              width: 264,
              decoration: BoxDecoration(
                border: Border(right: BorderSide(color: theme.dividerColor)),
              ),
              child: sidebar,
            ),
          Expanded(child: _bodyFor(state.currentRoute)),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _bottomIndex(state.currentRoute),
              onDestinationSelected: (idx) {
                switch (idx) {
                  case 0:
                    state.navigate(AppRoute.dashboard);
                  case 1:
                    state.navigate(AppRoute.chat);
                  case 2:
                    state.navigate(AppRoute.coding);
                  case 3:
                    state.navigate(AppRoute.projects);
                  case 4:
                    state.navigate(AppRoute.history);
                }
              },
              destinations: const [
                NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: 'Home'),
                NavigationDestination(icon: Icon(Icons.chat_bubble_rounded), label: 'Chat'),
                NavigationDestination(icon: Icon(Icons.code_rounded), label: 'IDE'),
                NavigationDestination(icon: Icon(Icons.folder_rounded), label: 'Projects'),
                NavigationDestination(icon: Icon(Icons.history_rounded), label: 'History'),
              ],
            ),
    );
  }
}

class _NavigationSidebar extends StatelessWidget {
  const _NavigationSidebar({required this.state, required this.onSelected});
  final AppState state;
  final void Function(AppRoute) onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                const AiSuperLogo(size: 36, borderRadius: 10),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('AI SUPER',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text('No Sign-In Edition',
                          style: theme.textTheme.labelSmall?.copyWith(color: AiSuperColors.success)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _item(context, AppRoute.dashboard, Icons.dashboard_outlined, 'Dashboard'),
          _item(context, AppRoute.chat, Icons.chat_bubble_outline_rounded, 'AI Chat'),
          _item(context, AppRoute.models, Icons.hub_outlined, 'Models & Providers'),
          _section(context, 'MULTIMODAL STUDIOS'),
          _item(context, AppRoute.voice, Icons.graphic_eq_rounded, 'Live Voice'),
          _item(context, AppRoute.images, Icons.auto_awesome_outlined, 'Image Studio'),
          _item(context, AppRoute.video, Icons.movie_creation_outlined, 'Video Workspace'),
          _item(context, AppRoute.files, Icons.description_outlined, 'File Analysis'),
          _item(context, AppRoute.research, Icons.travel_explore_rounded, 'Deep Research'),
          _section(context, 'BUILD & ORGANIZE'),
          _item(context, AppRoute.coding, Icons.code_rounded, 'Coding Workspace'),
          _item(context, AppRoute.agents, Icons.smart_toy_outlined, 'AI Agents'),
          _item(context, AppRoute.projects, Icons.folder_outlined, 'Projects'),
          _item(context, AppRoute.history, Icons.history_rounded, 'Conversation History'),
          _item(context, AppRoute.search, Icons.search_rounded, 'Global Search'),
          _section(context, 'SETTINGS & SYSTEM'),
          _item(context, AppRoute.appearanceSettings, Icons.palette_outlined, 'Appearance'),
          _item(context, AppRoute.aiSettings, Icons.tune_rounded, 'AI Settings'),
          _item(context, AppRoute.privacySettings, Icons.shield_outlined, 'Privacy'),
          _item(context, AppRoute.dataManagement, Icons.storage_rounded, 'Local Data'),
          _item(context, AppRoute.help, Icons.help_outline_rounded, 'Help & Backend Setup'),
          _item(context, AppRoute.admin, Icons.admin_panel_settings_outlined, 'Admin Console'),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
      child: Text(label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.0)),
    );
  }

  Widget _item(BuildContext context, AppRoute route, IconData icon, String label) {
    final selected = state.currentRoute == route;
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        selected: selected,
        selectedTileColor: primary.withValues(alpha: 0.14),
        leading: Icon(icon, size: 19, color: selected ? primary : null),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : null,
          ),
        ),
        onTap: () => onSelected(route),
      ),
    );
  }
}
