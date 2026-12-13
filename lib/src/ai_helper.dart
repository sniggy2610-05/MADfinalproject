/// Explainable local, rule-based smart helper. No personal data sent to an AI API.
/// Baseline: always suggest 25 minutes; override supported by editable UI slider.
class FocusAdvice {
  const FocusAdvice(this.minutes, this.explanation, this.method);
  final int minutes;
  final String explanation, method;
}

FocusAdvice recommendFocusMinutes({required int taskMinutes,
  required int completedToday, required int energyLevel}) {
  if (taskMinutes < 1 || taskMinutes > 480) {
    throw ArgumentError.value(taskMinutes, 'taskMinutes', 'Must be 1..480');
  }
  if (energyLevel < 1 || energyLevel > 5) {
    throw ArgumentError.value(energyLevel, 'energyLevel', 'Must be 1..5');
  }
  if (completedToday < 0) {
    throw ArgumentError.value(completedToday, 'completedToday', 'Must be nonnegative');
  }
  final base = energyLevel <= 2 ? 15 : energyLevel == 3 ? 25 : 40;
  final breakAdjusted = completedToday >= 4 ? (base - 5) : base;
  final minutes = taskMinutes < breakAdjusted ? taskMinutes : breakAdjusted;
  return FocusAdvice(minutes,
    'Your energy is $energyLevel/5 and you have finished $completedToday task(s) today. '
    'A $minutes-minute focus block fits the estimated $taskMinutes-minute task. '
    'You can override this suggestion before starting.', 'Local rules v1');
}
