import 'package:flutter_test/flutter_test.dart';
import 'package:flowstate/src/ai_helper.dart';

FocusAdvice advise({int task = 60, int done = 0, int energy = 3}) =>
    recommendFocusMinutes(
        taskMinutes: task, completedToday: done, energyLevel: energy);

void main() {
  group('energy levels', () {
    test('low energy (1 and 2) suggests 15', () {
      expect(advise(energy: 1).minutes, 15);
      expect(advise(energy: 2).minutes, 15);
    });
    test('medium energy (3) suggests 25', () {
      expect(advise(energy: 3).minutes, 25);
    });
    test('high energy (4 and 5) suggests 40', () {
      expect(advise(energy: 4).minutes, 40);
      expect(advise(energy: 5).minutes, 40);
    });
  });

  group('fatigue adjustment boundary', () {
    test('3 tasks done is not reduced', () {
      expect(advise(energy: 5, done: 3).minutes, 40);
    });
    test('4 tasks done reduces by 5', () {
      expect(advise(energy: 5, done: 4).minutes, 35);
    });
  });

  group('task length cap', () {
    test('short task caps the block', () {
      expect(advise(task: 10, energy: 5).minutes, 10);
    });
    test('1 and 480 minute tasks are valid', () {
      expect(advise(task: 1).minutes, 1);
      expect(advise(task: 480).minutes, 25);
    });
  });

  group('invalid input', () {
    test('task minutes outside 1..480 throws', () {
      expect(() => advise(task: 0), throwsArgumentError);
      expect(() => advise(task: 481), throwsArgumentError);
    });
    test('energy outside 1..5 throws', () {
      expect(() => advise(energy: 0), throwsArgumentError);
      expect(() => advise(energy: 6), throwsArgumentError);
    });
    test('negative completed count throws', () {
      expect(() => advise(done: -1), throwsArgumentError);
    });
  });

  test('explanation and method are filled in', () {
    final a = advise(energy: 3, done: 2);
    expect(a.explanation, contains('energy is 3/5'));
    expect(a.explanation, contains('2 task(s)'));
    expect(a.method, 'Local rules v1');
  });
}
