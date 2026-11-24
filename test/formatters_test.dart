import 'package:cmsc128_lab1_crud_salomeo/logic/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('due dates read as month, day, year, then 12-hour time', () {
    expect(formatDueDate(DateTime(2026, 11, 24, 17, 30)), 'Nov 24, 2026  5:30 PM');
  });

  test('morning times and single-digit days', () {
    expect(formatDueDate(DateTime(2026, 1, 5, 9, 5)), 'Jan 5, 2026  9:05 AM');
  });
}
