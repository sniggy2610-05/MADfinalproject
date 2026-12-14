import 'package:flutter/material.dart';
import 'room_status.dart';

/// Status is shown with an icon AND text, never color alone.
class RoomStatusChip extends StatelessWidget {
  const RoomStatusChip({
    super.key,
    required this.status,
    this.occupancy,
    this.capacity,
    this.age,
    this.unavailableReason,
  });

  final RoomStatus status;
  final int? occupancy;
  final int? capacity;
  final Duration? age;
  final String? unavailableReason;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    late final IconData icon;
    late final String label;
    late final Color color;

    switch (status) {
      case RoomStatus.live:
        icon = Icons.check_circle;
        color = Colors.green.shade700;
        label =
            'LIVE  $occupancy/$capacity seats, ${formatAge(age ?? Duration.zero)}';
        break;
      case RoomStatus.stale:
        icon = Icons.warning_amber_rounded;
        color = Colors.orange.shade800;
        label = 'STALE  ${formatAge(age ?? Duration.zero)}, may be wrong';
        break;
      case RoomStatus.unknown:
        icon = Icons.help_outline;
        color = scheme.outline;
        label = 'UNKNOWN  no reports yet';
        break;
      case RoomStatus.unavailable:
        icon = Icons.block;
        color = scheme.error;
        label = 'UNAVAILABLE  ${unavailableReason ?? 'closed'}';
        break;
    }

    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label, style: TextStyle(color: color), softWrap: true),
            ),
          ],
        ),
      ),
    );
  }
}
