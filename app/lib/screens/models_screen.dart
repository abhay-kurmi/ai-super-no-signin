import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Screen #4: Unified AI Model & Provider Selection Router.
class ModelsScreen extends StatefulWidget {
  const ModelsScreen({super.key, required this.state});
  final AppState state;

  @override
  State<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends State<ModelsScreen> {
  String _filterProvider = 'all';

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final theme = Theme.of(context);
    final providers = ['all', 'gemini', 'openai', 'anthropic', 'ollama'];
    final list = _filterProvider == 'all'
        ? s.models
        : s.models.where((m) => m.providerId == _filterProvider).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.hub_rounded, color: AiSuperColors.electricBlue, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Centralized AI Model Router', style: theme.textTheme.titleMedium),
                      Text(
                        '${s.backendStatusText} · Active: ${s.selectedModel.displayName}',
                        style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: s.refreshBackendStatus,
                  icon: const Icon(Icons.sync_rounded, size: 16),
                  label: const Text('Sync'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: providers
                .map((p) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(p == 'all' ? 'All Providers' : p.toUpperCase()),
                        selected: _filterProvider == p,
                        onSelected: (_) => setState(() => _filterProvider = p),
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 14),
        ...list.map((m) {
          final isSelected = m.id == s.selectedModelId;
          final isFallback = m.id == s.fallbackModelId;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: isSelected ? theme.colorScheme.primary : theme.dividerColor,
                  width: isSelected ? 1.8 : 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.displayName, style: theme.textTheme.titleMedium),
                              Text('${m.providerName} · ${(m.contextWindow / 1000).round()}K ctx',
                                  style: theme.textTheme.labelSmall),
                            ],
                          ),
                        ),
                        StatusPill(
                          label: m.available ? 'Ready' : m.statusLabel,
                          color: m.available ? AiSuperColors.success : AiSuperColors.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(m.description, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (m.supportsVision) const Chip(label: Text('Vision')),
                        if (m.supportsAudio) const Chip(label: Text('Audio')),
                        if (m.supportsVideo) const Chip(label: Text('Video')),
                        if (m.supportsStreaming) const Chip(label: Text('Streaming')),
                        if (m.supportsTools) const Chip(label: Text('Tools')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        ElevatedButton(
                          onPressed: isSelected
                              ? null
                              : () {
                                  s.setSelectedModel(m.id);
                                  showToast(context, 'Selected ${m.displayName}');
                                },
                          child: Text(isSelected ? 'Active Model' : 'Use Model'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: isFallback
                              ? null
                              : () {
                                  s.setFallbackModel(m.id);
                                  showToast(context, 'Set fallback to ${m.displayName}');
                                },
                          child: Text(isFallback ? 'Fallback Set' : 'Set Fallback'),
                        ),
                      ],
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
