import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';
import '../theme/pulse_theme.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.view,
    required this.mine,
    this.grouped = false,
  });

  final MessageView view;
  final bool mine;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final msg = view.message;
    final time = _formatTime(msg.createdAt);
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(20),
      topRight: const Radius.circular(20),
      bottomLeft: Radius.circular(mine ? 20 : 4),
      bottomRight: Radius.circular(mine ? 4 : 20),
    );

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(top: grouped ? 2 : 8, left: mine ? 48 : 0, right: mine ? 0 : 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        decoration: BoxDecoration(
          gradient: mine ? PulseTheme.brandGradient : null,
          color: mine ? null : PulseColors.secondary,
          borderRadius: radius,
          border: mine ? null : Border.all(color: PulseColors.border.withValues(alpha: 0.5)),
          boxShadow: mine
              ? [
                  BoxShadow(
                    color: PulseColors.primary.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              msg.body,
              style: TextStyle(
                color: mine ? Colors.white : PulseColors.onSurface,
                fontSize: 15,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 10,
                    color: mine ? Colors.white70 : PulseColors.onSurfaceVariant,
                  ),
                ),
                if (msg.isEdited) ...[
                  const SizedBox(width: 4),
                  Text(
                    'edited',
                    style: TextStyle(
                      fontSize: 10,
                      color: mine ? Colors.white70 : PulseColors.onSurfaceVariant,
                    ),
                  ),
                ],
                if (mine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    _statusIcon(msg.status),
                    size: 14,
                    color: msg.status == 'read' || msg.status == 'seen'
                        ? PulseColors.readBlue
                        : Colors.white70,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'sending':
      case 'pending':
        return Icons.schedule;
      case 'failed':
        return Icons.error_outline;
      case 'read':
      case 'seen':
      case 'delivered':
        return Icons.done_all;
      default:
        return Icons.done;
    }
  }

  String _formatTime(String iso) {
    try {
      return DateFormat.jm().format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return '';
    }
  }
}

class DateChip extends StatelessWidget {
  const DateChip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: PulseColors.surfaceHigh,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: PulseColors.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}
