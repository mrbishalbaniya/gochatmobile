import 'package:flutter/material.dart';

import '../../../../theme/pulse_theme.dart';

class SettingsSectionHeader extends StatelessWidget {
  const SettingsSectionHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: PulseColors.onSurfaceVariant,
              letterSpacing: 0.3,
            ),
      ),
    );
  }
}

class SettingsGroupCard extends StatelessWidget {
  const SettingsGroupCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class SettingsNavTile extends StatelessWidget {
  const SettingsNavTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
    this.trailing,
    this.highlight,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final Widget? trailing;
  final String? highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: (iconColor ?? scheme.primary).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor ?? scheme.primary, size: 22),
      ),
      title: _HighlightText(
        title,
        highlight,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: _HighlightText(
        subtitle,
        highlight,
        maxLines: 1,
        style: TextStyle(color: scheme.onSurfaceVariant),
      ),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _HighlightText extends StatelessWidget {
  const _HighlightText(this.text, this.query, {this.style, this.maxLines});

  final String text;
  final String? query;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final q = query?.trim() ?? '';
    if (q.isEmpty) {
      return Text(text, style: style, maxLines: maxLines, overflow: TextOverflow.ellipsis);
    }
    final lower = text.toLowerCase();
    final qi = lower.indexOf(q.toLowerCase());
    if (qi < 0) {
      return Text(text, style: style, maxLines: maxLines, overflow: TextOverflow.ellipsis);
    }
    final primary = Theme.of(context).colorScheme.primary;
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, qi)),
          TextSpan(
            text: text.substring(qi, qi + q.length),
            style: TextStyle(
              backgroundColor: primary.withValues(alpha: 0.22),
              fontWeight: FontWeight.w800,
              color: primary,
            ),
          ),
          TextSpan(text: text.substring(qi + q.length)),
        ],
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
