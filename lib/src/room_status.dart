enum RoomStatus { live, stale, unknown, unavailable }

/// Every room shows exactly one status.
/// Stale means the last report is OLDER than the threshold
/// (exactly at the threshold is still live).
RoomStatus classifyRoom({
  required bool isOpen,
  required int? occupancyCount,
  required DateTime? updatedAt,
  required DateTime now,
  required int staleMinutes,
}) {
  if (!isOpen) return RoomStatus.unavailable;
  if (occupancyCount == null || updatedAt == null) return RoomStatus.unknown;
  final age = now.difference(updatedAt);
  return age > Duration(minutes: staleMinutes)
      ? RoomStatus.stale
      : RoomStatus.live;
}

String formatAge(Duration age) {
  if (age.inMinutes < 1) return 'just now';
  if (age.inMinutes < 60) return '${age.inMinutes} min ago';
  return '${age.inHours} hr ago';
}
