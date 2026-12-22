import 'dart:async';
import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Screen #5: Live Voice Conversation with animated orb, VAD, mute, interrupt, voice picker, and transcript.
class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key, required this.state});
  final AppState state;

  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  bool _connected = false;
  bool _muted = false;
  bool _vadEnabled = true;
  String _status = 'Ready to connect';
  String _sessionId = '';
  final List<String> _transcript = [];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _toggleCall() async {
    if (_connected) {
      setState(() {
        _connected = false;
        _status = 'Session ended';
        _transcript.add('[System] Disconnected voice session.');
      });
      return;
    }
    setState(() => _status = 'Creating voice session...');
    try {
      final resp = await widget.state.api.createVoiceSession(
        voiceName: widget.state.voiceName,
        modelId: widget.state.selectedModelId,
        vadEnabled: _vadEnabled,
      );
      setState(() {
        _connected = true;
        _sessionId = resp['session_id'] as String? ?? '';
        final st = resp['status'] as String? ?? 'ready';
        _status = st == 'ready'
            ? 'Live session ready (${widget.state.voiceName})'
            : 'Session created — server voice API key required for audio stream';
        _transcript.add('[System] Session $_sessionId · Voice: ${widget.state.voiceName}');
      });
    } catch (e) {
      setState(() {
        _connected = true;
        _status = 'Local voice preview (Connect backend for live STT/TTS)';
        _transcript.add('[System] Backend unreachable — running local mic UI state.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final theme = Theme.of(context);
    final voices = ['Nova', 'Orion', 'Lyra', 'Atlas', 'Echo'];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: StatusPill(
            label: _status,
            color: _connected ? AiSuperColors.cyanAccent : theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 36),
        Center(
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) {
              final scale = _connected && !_muted ? 1.0 + (_pulse.value * 0.14) : 1.0;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 176,
                  height: 176,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _connected
                        ? AiSuperColors.brandGradient
                        : LinearGradient(
                            colors: [
                              theme.colorScheme.surfaceContainerHighest,
                              theme.colorScheme.surface,
                            ],
                          ),
                    boxShadow: _connected
                        ? [
                            BoxShadow(
                              color: AiSuperColors.cyanAccent.withValues(alpha: 0.42),
                              blurRadius: 42,
                              spreadRadius: 6,
                            ),
                          ]
                        : null,
                    border: Border.all(
                      color: _connected ? Colors.white24 : theme.dividerColor,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    _muted ? Icons.mic_off_rounded : Icons.graphic_eq_rounded,
                    size: 68,
                    color: _connected ? Colors.white : theme.colorScheme.primary,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              iconSize: 26,
              padding: const EdgeInsets.all(14),
              tooltip: _muted ? 'Unmute' : 'Mute',
              onPressed: () => setState(() => _muted = !_muted),
              icon: Icon(_muted ? Icons.mic_off_rounded : Icons.mic_rounded),
            ),
            const SizedBox(width: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _connected ? AiSuperColors.error : AiSuperColors.electricBlue,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                shape: const StadiumBorder(),
              ),
              onPressed: _toggleCall,
              icon: Icon(_connected ? Icons.call_end_rounded : Icons.record_voice_over_rounded),
              label: Text(_connected ? 'End Session' : 'Start Live Voice'),
            ),
            const SizedBox(width: 20),
            IconButton.filledTonal(
              iconSize: 26,
              padding: const EdgeInsets.all(14),
              tooltip: 'Interrupt response',
              onPressed: _connected
                  ? () {
                      setState(() => _transcript.add('[User] Interrupted assistant response.'));
                      showToast(context, 'Response interrupted');
                    }
                  : null,
              icon: const Icon(Icons.pan_tool_rounded),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Voice Preferences', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: voices
                      .map((v) => ChoiceChip(
                            label: Text(v),
                            selected: s.voiceName == v,
                            onSelected: (_) => s.updateAiPrefs(voice: v),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Voice Activity Detection (VAD)'),
                  subtitle: const Text('Auto-detect speech start/stop & allow barge-in'),
                  value: _vadEnabled,
                  onChanged: (v) => setState(() => _vadEnabled = v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Live Transcript', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (_transcript.isEmpty)
                  Text('Session events and live speech transcript appear here.',
                      style: theme.textTheme.bodyMedium)
                else
                  ..._transcript.map((line) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(line, style: theme.textTheme.bodyMedium),
                      )),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
