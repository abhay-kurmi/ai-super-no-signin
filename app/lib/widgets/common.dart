import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

class AiSuperLogo extends StatelessWidget {
  const AiSuperLogo({super.key, this.size = 40, this.borderRadius = 12});
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        'assets/branding/ai_super_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: AiSuperColors.brandGradient,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: Icon(Icons.auto_awesome, color: Colors.white, size: size * 0.55),
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ] else ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                gradient: AiSuperColors.brandGradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(subtitle, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Lightweight markdown-aware message viewer supporting headings, code blocks with copy,
/// bullet lists, quotes, and bold spans.
class RichMessageView extends StatelessWidget {
  const RichMessageView({super.key, required this.text, this.isUser = false});
  final String text;
  final bool isUser;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parts = text.split('```');
    final widgets = <Widget>[];

    for (var i = 0; i < parts.length; i++) {
      final segment = parts[i];
      if (i.isOdd) {
        final lines = segment.split('\n');
        final lang = lines.isNotEmpty && lines.first.trim().length <= 16 && !lines.first.contains(' ')
            ? lines.first.trim()
            : 'code';
        final code = (lang != 'code' && lines.length > 1)
            ? lines.sublist(1).join('\n').trimRight()
            : segment.trim();
        widgets.add(_CodeBlockCard(lang: lang, code: code));
      } else {
        for (final rawLine in segment.split('\n')) {
          final line = rawLine.trimRight();
          if (line.isEmpty) {
            widgets.add(const SizedBox(height: 6));
          } else if (line.startsWith('### ')) {
            widgets.add(Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 2),
              child: Text(line.substring(4), style: theme.textTheme.titleMedium),
            ));
          } else if (line.startsWith('## ')) {
            widgets.add(Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(line.substring(3), style: theme.textTheme.titleLarge),
            ));
          } else if (line.startsWith('# ')) {
            widgets.add(Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(line.substring(2), style: theme.textTheme.headlineMedium),
            ));
          } else if (line.startsWith('- ') || line.startsWith('* ')) {
            widgets.add(Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ',
                      style: TextStyle(
                        color: isUser ? Colors.white : theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      )),
                  Expanded(child: _FormattedText(line.substring(2), isUser: isUser)),
                ],
              ),
            ));
          } else {
            widgets.add(Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: _FormattedText(line, isUser: isUser),
            ));
          }
        }
      }
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: widgets);
  }
}

class _FormattedText extends StatelessWidget {
  const _FormattedText(this.line, {required this.isUser});
  final String line;
  final bool isUser;

  @override
  Widget build(BuildContext context) {
    final baseStyle = Theme.of(context).textTheme.bodyLarge!.copyWith(
          color: isUser ? Colors.white : Theme.of(context).colorScheme.onSurface,
        );
    final spans = <InlineSpan>[];
    final segments = line.split('**');
    for (var i = 0; i < segments.length; i++) {
      if (segments[i].isEmpty) continue;
      spans.add(TextSpan(
        text: segments[i],
        style: i.isOdd ? baseStyle.copyWith(fontWeight: FontWeight.w700) : baseStyle,
      ));
    }
    return SelectableText.rich(TextSpan(children: spans));
  }
}

class _CodeBlockCard extends StatelessWidget {
  const _CodeBlockCard({required this.lang, required this.code});
  final String lang;
  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F1D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AiSuperColors.darkBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const BoxDecoration(
              color: Color(0xFF121A2B),
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Text(lang,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'monospace',
                    )),
                const Spacer(),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Code copied to clipboard')),
                    );
                  },
                  child: const Row(
                    children: [
                      Icon(Icons.copy, size: 14, color: Color(0xFF94A3B8)),
                      SizedBox(width: 4),
                      Text('Copy', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: SelectableText(
              code,
              style: const TextStyle(
                color: Color(0xFFE2E8F0),
                fontFamily: 'monospace',
                fontSize: 12.8,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void showToast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
  );
}
