import 'package:cmsc128_lab1_crud_salomeo/logic/data_errors.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

FirebaseException _error(String code) =>
    FirebaseException(plugin: 'cloud_firestore', code: code);

void main() {
  test('a refusal from the security rules reads as lost access', () {
    expect(
      dataErrorMessage(_error('permission-denied')),
      "You don't have access to this anymore.",
    );
  });

  test('no connection says what to check', () {
    for (final code in ['unavailable', 'deadline-exceeded']) {
      expect(dataErrorMessage(_error(code)), contains('internet'), reason: code);
    }
  });

  test('never shows the raw Firebase text', () {
    final message = dataErrorMessage(
      FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Missing or insufficient permissions.',
      ),
    );
    expect(message, isNot(contains('insufficient')));
    expect(message, isNot(contains('cloud_firestore')));
  });

  test('unknown codes still get a sentence, with the code for bug reports', () {
    expect(dataErrorMessage(_error('aborted')), contains('(aborted)'));
  });

  test('errors that are not from Firebase get a generic sentence', () {
    expect(
      dataErrorMessage(Exception('boom')),
      'Something went wrong. Please try again.',
    );
  });
}
