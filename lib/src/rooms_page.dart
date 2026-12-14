import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'firebase_services.dart';
import 'room_status.dart';
import 'room_status_chip.dart';

/// A report older than this is shown as STALE.
const int kStaleMinutes = 30;

class Room {
  const Room({
    required this.id,
    required this.name,
    required this.building,
    required this.capacity,
    required this.open,
    this.occupancy,
    this.updatedAt,
    this.reason,
  });
  final String id, name, building;
  final int capacity;
  final bool open;
  final int? occupancy;
  final DateTime? updatedAt;
  final String? reason;

  factory Room.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final ts = d['updatedAt'];
    return Room(
      id: doc.id,
      name: d['name'] as String? ?? 'Unnamed room',
      building: d['building'] as String? ?? '',
      capacity: (d['capacity'] as num?)?.toInt() ?? 1,
      open: d['open'] as bool? ?? false,
      occupancy: (d['occupancy'] as num?)?.toInt(),
      updatedAt: ts is Timestamp ? ts.toDate() : null,
      reason: d['reason'] as String?,
    );
  }
}

class RoomsPage extends StatefulWidget {
  const RoomsPage({super.key});
  @override
  State<RoomsPage> createState() => _RoomsPageState();
}

class _RoomsPageState extends State<RoomsPage> {
  Timer? _tick;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      FirebaseFirestore.instance.collection('rooms');

  @override
  void initState() {
    super.initState();
    // Re-evaluate stale status every 30 seconds even if no new data arrives.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _seed() async {
    final now = DateTime.now();
    final batch = FirebaseFirestore.instance.batch();
    void add(String name, String building, int cap, bool open,
        {int? occ, int? ageMin, String? reason}) {
      batch.set(_rooms.doc(), {
        'name': name,
        'building': building,
        'capacity': cap,
        'open': open,
        if (occ != null) 'occupancy': occ,
        if (occ != null && ageMin != null)
          'updatedAt':
              Timestamp.fromDate(now.subtract(Duration(minutes: ageMin))),
        if (reason != null) 'reason': reason,
      });
    }

    add('Library Room 201', 'Library', 6, true, occ: 2, ageMin: 3);
    add('Library Room 305', 'Library', 8, true, occ: 5, ageMin: 50);
    add('Student Center Room B', 'Student Center', 10, true);
    add('Classroom South 120', 'Classroom South', 20, false,
        reason: 'Closed for maintenance');
    try {
      await batch.commit();
    } catch (e) {
      _snack('Could not add demo rooms: $e');
    }
  }

  Future<void> _report(Room room) async {
    var value = (room.occupancy ?? 0).clamp(0, room.capacity).toDouble();
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Report occupancy: ${room.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${value.round()} of ${room.capacity} seats taken'),
              Slider(
                value: value,
                min: 0,
                max: room.capacity.toDouble(),
                divisions: room.capacity,
                label: '${value.round()}',
                onChanged: (v) => setLocal(() => value = v),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, value.round()),
                child: const Text('Submit')),
          ],
        ),
      ),
    );
    if (picked == null) return;
    try {
      await _rooms.doc(room.id).update({
        'occupancy': picked,
        'updatedAt': Timestamp.now(),
      });
      await FlowFirebase.instance.analytics.logEvent(
          name: 'room_report_submitted', parameters: {'room_id': room.id});
      _snack('Occupancy reported');
    } catch (e) {
      _snack('Could not submit report: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _rooms.orderBy('name').snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
              child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not load rooms: ${snap.error}'),
          ));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rooms = snap.data!.docs.map(Room.fromDoc).toList();
        if (rooms.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('No rooms yet.'),
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: _seed, child: const Text('Add demo rooms')),
              ],
            ),
          );
        }
        final now = DateTime.now();
        return ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: rooms.map((r) {
            final status = classifyRoom(
              isOpen: r.open,
              occupancyCount: r.occupancy,
              updatedAt: r.updatedAt,
              now: now,
              staleMinutes: kStaleMinutes,
            );
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.name,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text('${r.building}, capacity ${r.capacity}'),
                    const SizedBox(height: 8),
                    RoomStatusChip(
                      status: status,
                      occupancy: r.occupancy,
                      capacity: r.capacity,
                      age: r.updatedAt == null
                          ? null
                          : now.difference(r.updatedAt!),
                      unavailableReason: r.reason,
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton(
                        onPressed: r.open ? () => _report(r) : null,
                        child: const Text('Report occupancy'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
