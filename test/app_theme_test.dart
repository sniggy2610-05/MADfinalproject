import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flowstate/src/theme/app_theme.dart';

void main() {
  test('orange maps to orange seed, anything else to indigo', () {
    expect(AppTheme.seedFor('orange'), Colors.orange);
    expect(AppTheme.seedFor('indigo'), Colors.indigo);
    expect(AppTheme.seedFor('unknown'), Colors.indigo);
  });

  test('orange and indigo themes produce different primary colors', () {
    final a = AppTheme.fromName('orange').colorScheme.primary;
    final b = AppTheme.fromName('indigo').colorScheme.primary;
    expect(a, isNot(b));
  });

  test('dark variant is dark and uses Material 3', () {
    final t = AppTheme.fromName('indigo', brightness: Brightness.dark);
    expect(t.brightness, Brightness.dark);
    expect(t.useMaterial3, isTrue);
  });
}
