import 'dart:math' as math;

class StudyTask {
  const StudyTask({required this.id, required this.title, required this.dueAt, required this.estimatedMinutes, this.courseId = ''});
  final String id, title, courseId;
  final DateTime dueAt;
  final int estimatedMinutes;
}
class AvailabilityWindow {
  const AvailabilityWindow({required this.weekday, required this.startMinute, required this.endMinute});
  final int weekday, startMinute, endMinute;
  bool get isValid => weekday >= 1 && weekday <= 7 && startMinute >= 0 && endMinute <= 1440 && endMinute > startMinute;
}
class FixedStudyBlock {
  const FixedStudyBlock({required this.startAt, required this.endAt, this.label = 'Accepted group session'});
  final DateTime startAt, endAt;
  final String label;
}
class StudyBlock {
  const StudyBlock({required this.taskId, required this.title, required this.courseId, required this.startAt, required this.endAt});
  final String taskId, title, courseId;
  final DateTime startAt, endAt;
  int get minutes => endAt.difference(startAt).inMinutes;
}
class UnscheduledStudyTask {
  const UnscheduledStudyTask({required this.taskId, required this.reason});
  final String taskId, reason;
}
enum StudyPlanFeasibility { comfortable, tight, infeasible }
class StudyPlanResult {
  const StudyPlanResult({required this.blocks, required this.unscheduled, required this.conflictCount, required this.workloadBalanceMinutes, required this.onTimeCompletionRate, required this.feasibility, required this.availableMinutes, required this.scheduledMinutes, required this.inputMessage, required this.method});
  final List<StudyBlock> blocks;
  final List<UnscheduledStudyTask> unscheduled;
  final int conflictCount, availableMinutes, scheduledMinutes;
  final double workloadBalanceMinutes, onTimeCompletionRate;
  final StudyPlanFeasibility feasibility;
  final String? inputMessage;
  final String method;
  bool get hasCompleteInputs => inputMessage == null;
}

/// Deterministic seven-day planner. Times are interpreted in local time.
class StudyPlanner {
  const StudyPlanner();
  static const horizonDays = 7, maximumBlockMinutes = 90, slotStepMinutes = 15;

  StudyPlanResult generate({required List<StudyTask> tasks, required List<AvailabilityWindow> availability, required List<FixedStudyBlock> fixedBlocks, required DateTime horizonStart}) =>
      _build(tasks, availability, fixedBlocks, _dateOnly(horizonStart), optimized: true);

  /// Proposal baseline: deadline-first sorting, filling earliest free windows.
  StudyPlanResult generateDeadlineFirst({required List<StudyTask> tasks, required List<AvailabilityWindow> availability, required List<FixedStudyBlock> fixedBlocks, required DateTime horizonStart}) =>
      _build(tasks, availability, fixedBlocks, _dateOnly(horizonStart), optimized: false);

  StudyPlanResult _build(List<StudyTask> tasks, List<AvailabilityWindow> availability, List<FixedStudyBlock> fixedBlocks, DateTime start, {required bool optimized}) {
    final method = optimized ? 'Scored greedy + local search' : 'Deadline-first baseline';
    String? inputError;
    if (availability.isEmpty) inputError = 'Weekly availability is missing.';
    if (availability.any((w) => !w.isValid)) inputError = 'Availability contains an invalid time window.';
    if (tasks.any((t) => t.estimatedMinutes <= 0)) inputError = 'Task estimates must be greater than zero.';
    if (inputError != null) {
      return StudyPlanResult(blocks: const [], unscheduled: tasks.map((t) => UnscheduledStudyTask(taskId: t.id, reason: inputError!)).toList(), conflictCount: 0, workloadBalanceMinutes: 0, onTimeCompletionRate: tasks.isEmpty ? 1 : 0, feasibility: tasks.isEmpty ? StudyPlanFeasibility.comfortable : StudyPlanFeasibility.infeasible, availableMinutes: 0, scheduledMinutes: 0, inputMessage: inputError, method: method);
    }

    final end = start.add(const Duration(days: horizonDays));
    final windows = <_Window>[];
    for (var d = 0; d < horizonDays; d++) {
      final day = start.add(Duration(days: d));
      for (final w in availability.where((w) => w.weekday == day.weekday)) {
        windows.add(_Window(DateTime(day.year, day.month, day.day).add(Duration(minutes: w.startMinute)), DateTime(day.year, day.month, day.day).add(Duration(minutes: w.endMinute))));
      }
    }
    windows.sort((a,b) => a.start.compareTo(b.start));
    final fixed = fixedBlocks.where((b) => b.startAt.isBefore(end) && b.endAt.isAfter(start) && b.endAt.isAfter(b.startAt)).toList();
    final placed = <StudyBlock>[];
    final unscheduled = <UnscheduledStudyTask>[];
    final taskMap = {for (final t in tasks) t.id: t};
    final ordered = [...tasks]..sort((a,b) { final c=a.dueAt.compareTo(b.dueAt); return c == 0 ? a.id.compareTo(b.id) : c; });

    for (final task in ordered) {
      var remaining = task.estimatedMinutes;
      while (remaining > 0) {
        final length = math.min(maximumBlockMinutes, remaining);
        final options = <_Candidate>[];
        for (final w in windows) {
          var slot = w.start;
          while (!slot.add(Duration(minutes:length)).isAfter(w.end)) {
            final finish = slot.add(Duration(minutes:length));
            if (!slot.isBefore(start) && !finish.isAfter(end) && !_overlap(slot, finish, fixed, placed)) {
              final dayLoad = placed.where((b) => _sameDay(b.startAt, slot)).fold<int>(0,(s,b)=>s+b.minutes);
              final hoursToDue = task.dueAt.difference(finish).inMinutes / 60;
              final urgency = hoursToDue < 0 ? 100000 + hoursToDue.abs()*100 : hoursToDue;
              options.add(_Candidate(slot,finish,urgency*10 + dayLoad*1.8 + task.estimatedMinutes*0.08));
            }
            slot = slot.add(const Duration(minutes:slotStepMinutes));
          }
        }
        if (options.isEmpty) {
          unscheduled.add(UnscheduledStudyTask(taskId:task.id, reason: windows.isEmpty ? 'No availability in the next seven days.' : (task.dueAt.isBefore(end) ? 'Not enough available time before the deadline.' : 'No free availability remains within the seven-day horizon.')));
          break;
        }
        options.sort((a,b) => optimized ? a.score.compareTo(b.score) : a.start.compareTo(b.start));
        final chosen=options.first;
        placed.add(StudyBlock(taskId:task.id,title:task.title,courseId:task.courseId,startAt:chosen.start,endAt:chosen.end));
        remaining-=length;
      }
    }

    if (optimized) _rebalance(placed, taskMap, windows, fixed);
    placed.sort((a,b)=>a.startAt.compareTo(b.startAt));
    final conflicts=_conflicts(placed,fixed);
    final daily=List<int>.filled(horizonDays,0);
    var scheduled=0;
    for(final b in placed) { final index=b.startAt.difference(start).inDays; if(index>=0&&index<horizonDays) daily[index]+=b.minutes; scheduled+=b.minutes; }
    final mean=daily.reduce((a,b)=>a+b)/horizonDays;
    final variance=daily.map((v)=>math.pow(v-mean,2)).reduce((a,b)=>a+b)/horizonDays;
    var onTime=0;
    for(final t in tasks) {
      final tb=placed.where((b)=>b.taskId==t.id).toList();
      if(tb.fold<int>(0,(s,b)=>s+b.minutes)==t.estimatedMinutes && tb.isNotEmpty && tb.every((b)=>!b.endAt.isAfter(t.dueAt))) onTime++;
    }
    final total=tasks.fold<int>(0,(s,t)=>s+t.estimatedMinutes);
    final available=windows.fold<int>(0,(s,w)=>s+w.end.difference(w.start).inMinutes);
    final feasibility=unscheduled.isNotEmpty||conflicts>0 ? StudyPlanFeasibility.infeasible : (available>0 && total>=available*0.9 ? StudyPlanFeasibility.tight : StudyPlanFeasibility.comfortable);
    return StudyPlanResult(blocks:List.unmodifiable(placed),unscheduled:List.unmodifiable(unscheduled),conflictCount:conflicts,workloadBalanceMinutes:math.sqrt(variance),onTimeCompletionRate:tasks.isEmpty?1:onTime/tasks.length,feasibility:feasibility,availableMinutes:available,scheduledMinutes:scheduled,inputMessage:null,method:method);
  }

  void _rebalance(List<StudyBlock> blocks, Map<String,StudyTask> tasks, List<_Window> windows, List<FixedStudyBlock> fixed) {
    // Deterministic local search: relocate blocks to lower-load days only if the
    // deadline, availability and non-overlap constraints remain satisfied.
    for(var pass=0;pass<blocks.length;pass++) {
      final loads=List<int>.filled(7,0);
      for(final b in blocks) loads[b.startAt.weekday-1]+=b.minutes;
      final before=_spread(loads);
      var moved=false;
      for(var i=0;i<blocks.length&&!moved;i++) {
        final b=blocks[i], task=tasks[b.taskId]!;
        final source=b.startAt.weekday-1;
        final days=List<int>.generate(7,(i)=>i)..sort((a,c)=>loads[a].compareTo(loads[c]));
        for(final day in days) {
          if(day==source||loads[day]>=loads[source]) continue;
          for(final w in windows.where((w)=>w.start.weekday==day+1)) {
            var slot=w.start;
            while(!slot.add(Duration(minutes:b.minutes)).isAfter(w.end)) {
              final finish=slot.add(Duration(minutes:b.minutes));
              final others=[...blocks]..removeAt(i);
              final trial=[...loads]..[source]-=b.minutes..[day]+=b.minutes;
              if(!finish.isAfter(task.dueAt)&&!_overlap(slot,finish,fixed,others)&&_spread(trial)+0.01<before) {
                blocks[i]=StudyBlock(taskId:b.taskId,title:b.title,courseId:b.courseId,startAt:slot,endAt:finish); moved=true; break;
              }
              slot=slot.add(const Duration(minutes:slotStepMinutes));
            }
            if(moved) break;
          }
          if(moved) break;
        }
      }
      if(!moved) break;
    }
  }
  double _spread(List<int> values) { final m=values.reduce((a,b)=>a+b)/values.length; return math.sqrt(values.map((v)=>math.pow(v-m,2)).reduce((a,b)=>a+b)/values.length); }
  bool _sameDay(DateTime a,DateTime b)=>a.year==b.year&&a.month==b.month&&a.day==b.day;
  bool _overlap(DateTime s,DateTime e,List<FixedStudyBlock> fixed,List<StudyBlock> placed) {
    for(final b in fixed) if(s.isBefore(b.endAt)&&e.isAfter(b.startAt)) return true;
    for(final b in placed) if(s.isBefore(b.endAt)&&e.isAfter(b.startAt)) return true;
    return false;
  }
  int _conflicts(List<StudyBlock> blocks,List<FixedStudyBlock> fixed) {
    var n=0;
    for(var i=0;i<blocks.length;i++) {
      for(var j=i+1;j<blocks.length;j++) if(blocks[i].startAt.isBefore(blocks[j].endAt)&&blocks[i].endAt.isAfter(blocks[j].startAt)) n++;
      for(final f in fixed) if(blocks[i].startAt.isBefore(f.endAt)&&blocks[i].endAt.isAfter(f.startAt)) n++;
    }
    return n;
  }
  DateTime _dateOnly(DateTime d)=>DateTime(d.year,d.month,d.day);
}
class _Window { const _Window(this.start,this.end); final DateTime start,end; }
class _Candidate { const _Candidate(this.start,this.end,this.score); final DateTime start,end; final double score; }
