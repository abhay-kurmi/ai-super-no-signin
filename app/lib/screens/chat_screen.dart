import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Screen #3: Full AI Chat Assistant — streaming SSE, edit, regenerate, stop, copy, pin, share, feedback.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.state});
  final AppState state;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<String> _pendingAttachments = [];

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty || widget.state.isGenerating) return;
    _input.clear();
    final atts = List<String>.from(_pendingAttachments);
    _pendingAttachments.clear();
    widget.state.sendMessage(text, attachments: atts);
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _editDialog(ChatMessage msg) async {
    final ctrl = TextEditingController(text: msg.content);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Message'),
        content: TextField(controller: ctrl, maxLines: 5, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Resend')),
        ],
      ),
    );
    if (updated != null && updated.trim().isNotEmpty) {
      await widget.state.editAndResend(msg.id, updated);
    }
  }

  void _shareChat(ChatThread chat) {
    final buf = StringBuffer('# ${chat.title}\n\n');
    for (final m in chat.messages) {
      buf.writeln('**${m.role.toUpperCase()}**: ${m.content}\n');
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    showToast(context, 'Conversation exported as Markdown to clipboard');
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final theme = Theme.of(context);
    final chat = s.activeChat;

    return Column(
      children: [
        // Top contextual toolbar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(bottom: BorderSide(color: theme.dividerColor)),
          ),
          child: Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => s.navigate(AppRoute.models),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.auto_awesome, size: 14, color: AiSuperColors.cyanAccent),
                      const SizedBox(width: 6),
                      Text(
                        s.selectedModel.displayName,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.expand_more, size: 16),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              if (chat != null) ...[
                IconButton(
                  tooltip: chat.isPinned ? 'Unpin' : 'Pin chat',
                  icon: Icon(
                    chat.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                    size: 19,
                  ),
                  onPressed: () => s.togglePinChat(chat.id),
                ),
                IconButton(
                  tooltip: 'Share as Markdown',
                  icon: const Icon(Icons.share_outlined, size: 19),
                  onPressed: () => _shareChat(chat),
                ),
              ],
              IconButton(
                tooltip: 'New Chat',
                icon: const Icon(Icons.add_comment_outlined, size: 20),
                onPressed: () => s.startNewChat(),
              ),
            ],
          ),
        ),
        if (!s.selectedModel.available)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: AiSuperColors.warning.withValues(alpha: 0.14),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: AiSuperColors.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.backendOnline
                        ? '${s.selectedModel.providerName} API key not configured on server. Add it in backend .env for live AI.'
                        : 'Local-First Mode: connect the AI SUPER backend in Help & Setup for live streaming.',
                    style: const TextStyle(fontSize: 12, color: AiSuperColors.warning),
                  ),
                ),
                TextButton(
                  onPressed: () => s.navigate(AppRoute.help),
                  child: const Text('Setup'),
                ),
              ],
            ),
          ),
        // Messages
        Expanded(
          child: (chat == null || chat.messages.isEmpty)
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Column(
                        children: [
                          const AiSuperLogo(size: 64, borderRadius: 18),
                          const SizedBox(height: 18),
                          Text('AI SUPER Chat', style: theme.textTheme.headlineMedium),
                          const SizedBox(height: 6),
                          Text(
                            'Ask anything without signing in. Supports markdown, code blocks, edits, regenerate, and multi-model routing.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              'Design a scalable FastAPI architecture',
                              'Write a Flutter streaming chat widget',
                              'Compare Gemini, GPT-4o, and Claude',
                              'Summarize a quarterly PDF report',
                            ]
                                .map((p) => ActionChip(
                                      label: Text(p),
                                      onPressed: () {
                                        _input.text = p;
                                        _send();
                                      },
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  itemCount: chat.messages.length,
                  itemBuilder: (context, index) {
                    final msg = chat.messages[index];
                    final isUser = msg.role == 'user';
                    return Align(
                      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 740),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isUser
                                ? theme.colorScheme.primary
                                : (msg.isError
                                    ? AiSuperColors.error.withValues(alpha: 0.12)
                                    : theme.colorScheme.surface),
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(18),
                              topRight: const Radius.circular(18),
                              bottomLeft: Radius.circular(isUser ? 18 : 4),
                              bottomRight: Radius.circular(isUser ? 4 : 18),
                            ),
                            border: isUser
                                ? null
                                : Border.all(
                                    color: msg.isError
                                        ? AiSuperColors.error.withValues(alpha: 0.5)
                                        : theme.dividerColor,
                                  ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isUser) ...[
                                Row(
                                  children: [
                                    Text(
                                      msg.isError ? 'Provider Status' : (msg.modelId.isEmpty ? 'AI SUPER' : msg.modelId),
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: msg.isError
                                            ? AiSuperColors.error
                                            : theme.colorScheme.primary,
                                      ),
                                    ),
                                    if (msg.tokensOut > 0) ...[
                                      const SizedBox(width: 8),
                                      Text('${msg.tokensIn + msg.tokensOut} tok',
                                          style: theme.textTheme.labelSmall),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                              ],
                              if (msg.attachments.isNotEmpty) ...[
                                Wrap(
                                  spacing: 6,
                                  children: msg.attachments
                                      .map((a) => Chip(
                                            label: Text(a, style: const TextStyle(fontSize: 11)),
                                            avatar: const Icon(Icons.attach_file, size: 13),
                                          ))
                                      .toList(),
                                ),
                                const SizedBox(height: 6),
                              ],
                              if (msg.content.isEmpty && s.isGenerating)
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                    SizedBox(width: 8),
                                    Text('Generating...'),
                                  ],
                                )
                              else
                                RichMessageView(text: msg.content, isUser: isUser),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _MiniIconBtn(
                                    icon: Icons.copy_rounded,
                                    tooltip: 'Copy',
                                    color: isUser ? Colors.white70 : null,
                                    onTap: () {
                                      Clipboard.setData(ClipboardData(text: msg.content));
                                      showToast(context, 'Copied message');
                                    },
                                  ),
                                  if (isUser)
                                    _MiniIconBtn(
                                      icon: Icons.edit_outlined,
                                      tooltip: 'Edit & resend',
                                      color: Colors.white70,
                                      onTap: () => _editDialog(msg),
                                    )
                                  else ...[
                                    _MiniIconBtn(
                                      icon: msg.feedback == 'up'
                                          ? Icons.thumb_up_rounded
                                          : Icons.thumb_up_outlined,
                                      tooltip: 'Helpful',
                                      color: msg.feedback == 'up' ? AiSuperColors.success : null,
                                      onTap: () => s.setMessageFeedback(chat.id, msg.id, 'up'),
                                    ),
                                    _MiniIconBtn(
                                      icon: msg.feedback == 'down'
                                          ? Icons.thumb_down_rounded
                                          : Icons.thumb_down_outlined,
                                      tooltip: 'Needs improvement',
                                      color: msg.feedback == 'down' ? AiSuperColors.error : null,
                                      onTap: () => s.setMessageFeedback(chat.id, msg.id, 'down'),
                                    ),
                                    if (index == chat.messages.length - 1 && !s.isGenerating)
                                      _MiniIconBtn(
                                        icon: Icons.refresh_rounded,
                                        tooltip: 'Regenerate',
                                        onTap: s.regenerateLastResponse,
                                      ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        // Composer
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(top: BorderSide(color: theme.dividerColor)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_pendingAttachments.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: _pendingAttachments
                            .map((a) => Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Chip(
                                    label: Text(a, style: const TextStyle(fontSize: 11.5)),
                                    onDeleted: () => setState(() => _pendingAttachments.remove(a)),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'Attach file reference',
                      icon: const Icon(Icons.attach_file_rounded),
                      onPressed: () {
                        setState(() {
                          _pendingAttachments.add('document_${_pendingAttachments.length + 1}.pdf');
                        });
                      },
                    ),
                    Expanded(
                      child: TextField(
                        controller: _input,
                        minLines: 1,
                        maxLines: 5,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'Message AI SUPER...',
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (s.isGenerating)
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: AiSuperColors.error),
                        tooltip: 'Stop generating',
                        icon: const Icon(Icons.stop_rounded, color: Colors.white),
                        onPressed: s.stopGeneration,
                      )
                    else
                      IconButton.filled(
                        tooltip: 'Send',
                        icon: const Icon(Icons.arrow_upward_rounded, color: Colors.white),
                        onPressed: _send,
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

class _MiniIconBtn extends StatelessWidget {
  const _MiniIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: 15, color: color ?? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65)),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      onPressed: onTap,
    );
  }
}
