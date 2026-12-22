import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Screen #15: Appearance Settings.
class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accents = ['#3B82F6', '#7C3AED', '#06B6D4', '#10B981', '#EC4899'];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Theme Mode', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode)),
                    ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto)),
                  ],
                  selected: {state.themeMode},
                  onSelectionChanged: (set) => state.setThemeMode(set.first),
                ),
                const SizedBox(height: 20),
                Text('Accent Color', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  children: accents.map((hex) {
                    final color = AiSuperColors.accentFromHex(hex);
                    final active = state.accentHex == hex;
                    return InkWell(
                      onTap: () => state.setAccentHex(hex),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: active ? theme.colorScheme.onSurface : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: active ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Compact Mode'),
                  subtitle: const Text('Tighter spacing for high-density workflows'),
                  value: state.compactMode,
                  onChanged: (v) => state.updateAiPrefs(compact: v),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Screen #16: AI Settings.
class AiSettingsScreen extends StatefulWidget {
  const AiSettingsScreen({super.key, required this.state});
  final AppState state;

  @override
  State<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends State<AiSettingsScreen> {
  late TextEditingController _instr;

  @override
  void initState() {
    super.initState();
    _instr = TextEditingController(text: widget.state.customInstructions);
  }

  @override
  void dispose() {
    _instr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Custom Instructions', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _instr,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'How should AI SUPER respond across chats?',
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () {
                    s.updateAiPrefs(instructions: _instr.text);
                    showToast(context, 'Custom instructions saved locally');
                  },
                  child: const Text('Save Instructions'),
                ),
                const Divider(height: 28),
                Text('Temperature: ${s.temperature.toStringAsFixed(2)}'),
                Slider(
                  min: 0.0,
                  max: 1.5,
                  divisions: 15,
                  value: s.temperature.clamp(0.0, 1.5),
                  onChanged: (v) => s.updateAiPrefs(temp: v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Streaming Responses (SSE)'),
                  value: s.streamEnabled,
                  onChanged: (v) => s.updateAiPrefs(stream: v),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Language'),
                  trailing: DropdownButton<String>(
                    value: s.language,
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'hi', child: Text('Hindi')),
                      DropdownMenuItem(value: 'es', child: Text('Spanish')),
                      DropdownMenuItem(value: 'fr', child: Text('French')),
                    ],
                    onChanged: (v) => s.updateAiPrefs(lang: v),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Screen #17: Privacy Settings (anonymous installation profile).
class PrivacySettingsScreen extends StatelessWidget {
  const PrivacySettingsScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusPill(
                  label: 'No Account · Zero PII Required',
                  color: AiSuperColors.success,
                  icon: Icons.shield_outlined,
                ),
                const SizedBox(height: 14),
                Text('Anonymous Installation ID', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                SelectableText(
                  state.installationId,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: state.installationId));
                        showToast(context, 'Installation ID copied');
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy ID'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await state.rotateAnonymousId();
                        if (context.mounted) showToast(context, 'Generated fresh anonymous ID');
                      },
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Rotate ID'),
                    ),
                  ],
                ),
                const Divider(height: 28),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Local Conversation Memory'),
                  subtitle: const Text('Keep context saved inside this device only'),
                  value: state.memoryEnabled,
                  onChanged: (v) => state.updateAiPrefs(memory: v),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Screen #18: Local Data Management.
class LocalDataScreen extends StatelessWidget {
  const LocalDataScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final kb = (state.localStorageBytes / 1024).toStringAsFixed(1);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Local Storage Summary', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                Text('Estimated JSON store size: $kb KB'),
                Text('Conversations: ${state.chats.length}'),
                Text('Projects: ${state.projects.length}'),
                Text('Files / Videos queued: ${state.files.length}'),
                Text('Research briefs: ${state.researchHistory.length}'),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: state.exportBackupJson()));
                        showToast(context, 'Full backup JSON copied to clipboard');
                      },
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Export Backup JSON'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: AiSuperColors.error),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Clear All Local Data?'),
                            content: const Text(
                              'This removes all local conversations, projects, files, and history on this device.',
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: AiSuperColors.error),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Erase Everything'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await state.clearAllLocalData();
                          if (context.mounted) showToast(context, 'All local data erased');
                        }
                      },
                      icon: const Icon(Icons.delete_forever_rounded),
                      label: const Text('Erase All Data'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Screen #19: Help, Backend Setup & Support.
class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key, required this.state});
  final AppState state;

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  late TextEditingController _urlCtrl;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.state.backendUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Backend Gateway Connection', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(s.backendStatusText, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 12),
                TextField(
                  controller: _urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'FastAPI Backend URL',
                    hintText: 'https://your-server.com or http://10.0.2.2:8000',
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () async {
                    await s.setBackendUrl(_urlCtrl.text);
                    if (context.mounted) showToast(context, s.backendStatusText);
                  },
                  icon: const Icon(Icons.sync_rounded),
                  label: const Text('Save & Test Connection'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Card(
          child: ExpansionTile(
            title: Text('Why is there no Sign-In screen?'),
            childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'AI SUPER is built as a No-Sign-In Edition. It opens straight to the dashboard and '
                'uses a locally generated anonymous installation UUID instead of accounts or passwords.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Card(
          child: ExpansionTile(
            title: Text('How do I enable live OpenAI / Gemini / Claude responses?'),
            childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'Start the included FastAPI backend (docker compose up) and set GEMINI_API_KEY, '
                'OPENAI_API_KEY, ANTHROPIC_API_KEY, or OLLAMA_BASE_URL in the backend .env file. '
                'API keys never ship inside the APK.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
