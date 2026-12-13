import 'dart:async';
import 'package:flutter/material.dart';
import 'firebase_services.dart';
import 'models.dart';

/// Personal focus countdown. The start timestamp and remaining duration are
/// persisted so the countdown can be reconstructed after navigating away
/// from the page or reopening the app.
class FocusTimerPage extends StatefulWidget {
  const FocusTimerPage({super.key, required this.session});
  final FocusSession session;

  @override
  State<FocusTimerPage> createState() => _FocusTimerPageState();
}

class _FocusTimerPageState extends State<FocusTimerPage> {
  Timer? ticker;
  late int remainingSeconds;
  late bool isRunning;
  DateTime? startedAt;
  bool busy = false;
  bool completed = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    remainingSeconds = session.remainingSeconds ?? session.minutes * 60;
    isRunning = session.isRunning && session.startedAt != null && !session.completed;
    startedAt = session.startedAt;
    completed = session.completed;
    if (isRunning) {
      _recalculate();
      _startTicker();
    }
  }

  int get displayedSeconds {
    if (!isRunning || startedAt == null) return remainingSeconds;
    final elapsed = DateTime.now().difference(startedAt!).inSeconds;
    return (remainingSeconds - elapsed).clamp(0, widget.session.minutes * 60);
  }

  void _recalculate() {
    if (isRunning && startedAt != null) {
      final elapsed = DateTime.now().difference(startedAt!).inSeconds;
      remainingSeconds = (remainingSeconds - elapsed).clamp(0, widget.session.minutes * 60);
      // Rebase the local countdown so elapsed time is not subtracted twice.
      startedAt = DateTime.now();
    }
    if (remainingSeconds == 0 && isRunning) _completeAutomatically();
  }

  void _startTicker() {
    ticker?.cancel();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final value = displayedSeconds;
      setState(() {});
      if (value <= 0) _completeAutomatically();
    });
  }

  Future<void> _start() async {
    if (busy || completed || remainingSeconds <= 0) return;
    setState(() { busy = true; error = null; });
    try {
      await FlowFirebase.instance.startFocusSession(widget.session.id, remainingSeconds);
      if (!mounted) return;
      setState(() { startedAt = DateTime.now(); isRunning = true; });
      _startTicker();
    } catch (e) {
      if (mounted) setState(() => error = 'Could not start timer: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _pause() async {
    if (busy || !isRunning) return;
    final value = displayedSeconds;
    ticker?.cancel();
    setState(() { busy = true; remainingSeconds = value; isRunning = false; });
    try {
      await FlowFirebase.instance.pauseFocusSession(widget.session.id, value);
      if (mounted) startedAt = null;
    } catch (e) {
      if (mounted) setState(() => error = 'Could not pause timer: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _completeAutomatically() async {
    if (completed || busy) return;
    ticker?.cancel();
    setState(() { busy = true; remainingSeconds = 0; isRunning = false; });
    try {
      await FlowFirebase.instance.finishSession(widget.session.id);
      if (mounted) setState(() { completed = true; startedAt = null; });
    } catch (e) {
      if (mounted) setState(() => error = 'Timer finished, but saving completion failed: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _completeEarly() async {
    if (completed || busy) return;
    ticker?.cancel();
    setState(() => busy = true);
    try {
      await FlowFirebase.instance.finishSession(widget.session.id);
      if (mounted) setState(() { completed = true; isRunning = false; remainingSeconds = 0; startedAt = null; });
    } catch (e) {
      if (mounted) setState(() => error = 'Could not save completion: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _format(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final seconds = displayedSeconds;
    final progress = widget.session.minutes <= 0 ? 0.0 :
      (1 - seconds / (widget.session.minutes * 60)).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(title: const Text('Focus timer')),
      body: Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.self_improvement, size: 48),
          const SizedBox(height: 16),
          Text(completed ? 'Session complete' : isRunning ? 'Stay focused' : 'Ready when you are',
            style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 24),
          SizedBox(width: 240, height: 240, child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(value: progress, strokeWidth: 12),
            Center(child: Text(_format(seconds),
              style: Theme.of(context).textTheme.displayMedium?.copyWith(fontFeatures: const []))),
          ])),
          const SizedBox(height: 16),
          Text('${widget.session.minutes} minute focus session'),
          const SizedBox(height: 28),
          if (completed)
            const Chip(avatar: Icon(Icons.check_circle), label: Text('Completed'))
          else
            Wrap(spacing: 12, alignment: WrapAlignment.center, children: [
              if (!isRunning)
                FilledButton.icon(onPressed: busy ? null : _start,
                  icon: const Icon(Icons.play_arrow), label: Text(remainingSeconds == widget.session.minutes * 60 ? 'Start' : 'Resume'))
              else
                FilledButton.icon(onPressed: busy ? null : _pause,
                  icon: const Icon(Icons.pause), label: const Text('Pause')),
              OutlinedButton.icon(onPressed: busy ? null : _completeEarly,
                icon: const Icon(Icons.check), label: const Text('Complete')),
            ]),
          if (busy) const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 16),
            child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ]),
      )),
    );
  }

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }
}
