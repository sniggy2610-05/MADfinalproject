import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flowstate/src/study_planner.dart';

void main() {
  const planner=StudyPlanner();
  test('30 reproducible synthetic planner scenarios are stored', () {
    final data=jsonDecode(File('test/data/study_planner_cases.json').readAsStringSync()) as Map<String,dynamic>;
    expect(data['source'],'simulated');
    expect((data['cases'] as List).length,30);
  });
  test('blocks are <=90 minutes and stay inside weekly availability', () {
    final start=DateTime(2026,12,14);
    final result=planner.generate(tasks:[
      StudyTask(id:'a',title:'Exam review',dueAt:DateTime(2026,12,18,23,59),estimatedMinutes:180),
    ],availability:const[
      AvailabilityWindow(weekday:1,startMinute:540,endMinute:720),
      AvailabilityWindow(weekday:2,startMinute:540,endMinute:720),
      AvailabilityWindow(weekday:3,startMinute:540,endMinute:720),
    ],fixedBlocks:const[],horizonStart:start);
    expect(result.blocks,isNotEmpty);
    for(final b in result.blocks) {
      expect(b.minutes,lessThanOrEqualTo(90));
      expect([1,2,3],contains(b.startAt.weekday));
      expect(b.startAt.hour*60+b.startAt.minute,greaterThanOrEqualTo(540));
      expect(b.endAt.hour*60+b.endAt.minute,lessThanOrEqualTo(720));
    }
  });
  test('accepted sessions are fixed and never overlapped', () {
    final fixed=FixedStudyBlock(startAt:DateTime(2026,12,14,10),endAt:DateTime(2026,12,14,11,30));
    final result=planner.generate(tasks:[
      StudyTask(id:'a',title:'Calculus',dueAt:DateTime(2026,12,18,23,59),estimatedMinutes:120),
    ],availability:const[
      AvailabilityWindow(weekday:1,startMinute:540,endMinute:720),
      AvailabilityWindow(weekday:2,startMinute:540,endMinute:720),
    ],fixedBlocks:[fixed],horizonStart:DateTime(2026,12,14));
    expect(result.conflictCount,0);
    for(final b in result.blocks) expect(b.startAt.isBefore(fixed.endAt)&&b.endAt.isAfter(fixed.startAt),isFalse);
  });
  test('missing availability returns a message and no invented plan', () {
    final result=planner.generate(tasks:[
      StudyTask(id:'a',title:'Essay',dueAt:DateTime(2026,12,20),estimatedMinutes:60),
    ],availability:const[],fixedBlocks:const[],horizonStart:DateTime(2026,12,14));
    expect(result.hasCompleteInputs,isFalse);
    expect(result.blocks,isEmpty);
    expect(result.inputMessage,isNotNull);
    expect(result.unscheduled,hasLength(1));
  });
  test('deadline-first baseline and planner both report required metrics', () {
    final tasks=[
      StudyTask(id:'a',title:'Exam review',dueAt:DateTime(2026,12,16,23,59),estimatedMinutes:120),
      StudyTask(id:'b',title:'Lab report',dueAt:DateTime(2026,12,19,23,59),estimatedMinutes:60),
    ];
    const availability=[
      AvailabilityWindow(weekday:1,startMinute:540,endMinute:720),
      AvailabilityWindow(weekday:2,startMinute:540,endMinute:720),
      AvailabilityWindow(weekday:3,startMinute:540,endMinute:720),
    ];
    final ai=planner.generate(tasks:tasks,availability:availability,fixedBlocks:const[],horizonStart:DateTime(2026,12,14));
    final baseline=planner.generateDeadlineFirst(tasks:tasks,availability:availability,fixedBlocks:const[],horizonStart:DateTime(2026,12,14));
    expect(ai.conflictCount,0); expect(baseline.conflictCount,0);
    expect(ai.workloadBalanceMinutes,greaterThanOrEqualTo(0));
    expect(baseline.workloadBalanceMinutes,greaterThanOrEqualTo(0));
    expect(ai.onTimeCompletionRate,inInclusiveRange(0,1));
    expect(baseline.onTimeCompletionRate,inInclusiveRange(0,1));
  });
}
