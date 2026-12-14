import 'package:cloud_firestore/cloud_firestore.dart';

class FlowTask {
  const FlowTask({required this.id, required this.title, required this.notes,
    required this.minutes, required this.completed, this.photoPath});
  final String id, title, notes;
  final int minutes;
  final bool completed;
  final String? photoPath;
  factory FlowTask.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return FlowTask(id: doc.id, title: data['title'] as String? ?? '',
      notes: data['notes'] as String? ?? '', minutes: data['minutes'] as int? ?? 25,
      completed: data['completed'] as bool? ?? false,
      photoPath: data['photoPath'] as String?);
  }
}

class FocusSession {
  const FocusSession({required this.id, required this.taskId, required this.minutes,
    required this.completed, this.remainingSeconds, this.isRunning = false, this.startedAt});
  final String id, taskId;
  final int minutes;
  final bool completed;
  final int? remainingSeconds;
  final bool isRunning;
  final DateTime? startedAt;

  factory FocusSession.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawStartedAt = data['startedAt'];
    return FocusSession(
      id: doc.id,
      taskId: data['taskId'] as String? ?? '',
      minutes: data['minutes'] as int? ?? 25,
      completed: data['completed'] as bool? ?? false,
      remainingSeconds: data['remainingSeconds'] as int?,
      isRunning: data['isRunning'] as bool? ?? false,
      startedAt: rawStartedAt is Timestamp ? rawStartedAt.toDate() : null,
    );
  }
}
