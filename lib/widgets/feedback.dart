/// The two ways the app talks back to the user: a short message at the bottom
/// of the screen, and a question before anything that can't be taken back.
///
/// Before Lab 4, four screens each had their own copy of both, with slightly
/// different colours and wording. One copy here keeps them consistent.
library;

import 'package:flutter/material.dart';

extension AppMessages on ScaffoldMessengerState {
  /// Replaces whatever message is showing with [message].
  ///
  /// An extension on ScaffoldMessengerState, not on BuildContext, because
  /// several callers grab the messenger BEFORE an `await` (their screen may
  /// be gone by the time the result arrives, but the app-wide messenger
  /// isn't).
  void showMessage(
    String message, {
    bool isError = false,
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 4),
  }) {
    final scheme = Theme.of(context).colorScheme;
    hideCurrentSnackBar();
    showSnackBar(
      SnackBar(
        // White-on-red needs the matching "on" colour to stay readable.
        content: Text(
          message,
          style: isError ? TextStyle(color: scheme.onError) : null,
        ),
        backgroundColor: isError ? scheme.error : null,
        action: action,
        duration: duration,
      ),
    );
  }
}

/// Asks before doing something that can't be taken back.
///
/// Returns true only if the user pressed [confirmLabel]. Cancel, Back, and
/// tapping outside the dialog all count as "no", so a mistaken tap can never
/// delete anything.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  IconData? icon,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: icon == null ? null : Icon(icon),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialogContext).colorScheme.error,
            foregroundColor: Theme.of(dialogContext).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed == true;
}
