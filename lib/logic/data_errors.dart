import 'package:firebase_core/firebase_core.dart';

/// Turns a database failure into one sentence a user can act on.
///
/// Firestore reports failures as a [FirebaseException] whose `code` is a short
/// id such as 'permission-denied'. Before Lab 4 several screens showed that
/// raw text ("[cloud_firestore/permission-denied] Missing or insufficient
/// permissions."), which means nothing to a user. Every screen that talks to
/// Firestore now passes its errors through here, the same way auth_errors.dart
/// does for Firebase Authentication.
String dataErrorMessage(Object error) {
  if (error is! FirebaseException) {
    return 'Something went wrong. Please try again.';
  }

  return switch (error.code) {
    // The security rules refused the request: the item isn't yours, or the
    // owner of a shared list removed you from it.
    'permission-denied' => "You don't have access to this anymore.",
    'unauthenticated' => 'Your session has expired. Please sign in again.',
    'not-found' => 'That item no longer exists. It may have been deleted.',
    'unavailable' || 'deadline-exceeded' =>
      "Can't reach the server. Check your internet connection and try again.",
    'resource-exhausted' =>
      'Too many requests right now. Wait a moment, then try again.',
    _ => 'Something went wrong (${error.code}). Please try again.',
  };
}
