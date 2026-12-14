import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flowstate/src/room_status.dart';
import 'package:flowstate/src/room_status_chip.dart';

void main() {
  final now = DateTime(2026, 12, 13, 20, 0);

  group('classifyRoom', () {
    RoomStatus run(
            {bool open = true, int? count = 3, DateTime? at, int stale = 30}) =>
        classifyRoom(
            isOpen: open,
            occupancyCount: count,
            updatedAt: at,
            now: now,
            staleMinutes: stale);

    test('closed room is unavailable even with fresh data', () {
      expect(run(open: false, at: now), RoomStatus.unavailable);
    });
    test('no report is unknown', () {
      expect(run(count: null, at: null), RoomStatus.unknown);
    });
    test('fresh report is live', () {
      expect(run(at: now.subtract(const Duration(minutes: 2))), RoomStatus.live);
    });
    test('exactly at threshold is still live', () {
      expect(run(at: now.subtract(const Duration(minutes: 30))), RoomStatus.live);
    });
    test('one second past threshold is stale', () {
      expect(run(at: now.subtract(const Duration(minutes: 30, seconds: 1))),
          RoomStatus.stale);
    });
  });

  group('RoomStatusChip', () {
    Future<void> pump(WidgetTester t, Widget w) =>
        t.pumpWidget(MaterialApp(home: Scaffold(body: w)));

    testWidgets('stale room shows its age and may be wrong', (t) async {
      await pump(t,
          const RoomStatusChip(status: RoomStatus.stale, age: Duration(minutes: 47)));
      expect(find.textContaining('STALE'), findsOneWidget);
      expect(find.textContaining('47 min ago'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });
    testWidgets('live room shows seats', (t) async {
      await pump(
          t,
          const RoomStatusChip(
              status: RoomStatus.live,
              occupancy: 3,
              capacity: 6,
              age: Duration(minutes: 2)));
      expect(find.textContaining('3/6'), findsOneWidget);
    });
    testWidgets('unknown and unavailable have distinct labels', (t) async {
      await pump(t, const RoomStatusChip(status: RoomStatus.unknown));
      expect(find.textContaining('UNKNOWN'), findsOneWidget);
      await pump(
          t,
          const RoomStatusChip(
              status: RoomStatus.unavailable, unavailableReason: 'closed today'));
      expect(find.textContaining('UNAVAILABLE'), findsOneWidget);
    });
  });
}
