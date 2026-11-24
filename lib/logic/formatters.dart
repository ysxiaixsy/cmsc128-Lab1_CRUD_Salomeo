import 'package:intl/intl.dart';

/// How a due date is written everywhere in the app, e.g.
/// "Nov 24, 2026  5:30 PM".
///
/// The task list and the task form used to each build their own DateFormat
/// with the same pattern. One function means they can never drift apart.
String formatDueDate(DateTime dueDate) =>
    DateFormat('MMM d, y  h:mm a').format(dueDate);
