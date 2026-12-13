import 'package:flutter_test/flutter_test.dart';
import 'package:flowstate/src/ai_helper.dart';

void main() {
  test('five representative cases and an edge case', () {
    expect(recommendFocusMinutes(taskMinutes: 60, completedToday: 0, energyLevel: 1).minutes, 15);
    expect(recommendFocusMinutes(taskMinutes: 60, completedToday: 0, energyLevel: 3).minutes, 25);
    expect(recommendFocusMinutes(taskMinutes: 60, completedToday: 0, energyLevel: 5).minutes, 40);
    expect(recommendFocusMinutes(taskMinutes: 10, completedToday: 0, energyLevel: 5).minutes, 10);
    expect(recommendFocusMinutes(taskMinutes: 60, completedToday: 5, energyLevel: 5).minutes, 35);
    expect(() => recommendFocusMinutes(taskMinutes: 0, completedToday: 0, energyLevel: 3), throwsArgumentError);
  });
}
