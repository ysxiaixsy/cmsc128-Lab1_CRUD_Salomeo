import 'package:cloud_firestore/cloud_firestore.dart';

/// Priority levels. Stored in Firestore as the short string in [value].
///
/// [sortRank] exists because Firestore stores priority as text, and sorting
/// text would give us "high, low, med" alphabetically — which is meaningless.
/// The rank gives a real ordering that the sort logic uses.
enum Priority {
  low('low', 'Low', 0),
  med('med', 'Med', 1),
  high('high', 'High', 2);

  const Priority(this.value, this.label, this.sortRank);

  final String value;
  final String label;
  final int sortRank;

  /// Converts the raw Firestore string back into an enum.
  /// Falls back to [Priority.med] so a malformed document can never crash
  /// the list — remember Firestore enforces no schema of its own.
  static Priority fromValue(String? raw) => Priority.values.firstWhere(
        (p) => p.value == raw,
        orElse: () => Priority.med,
      );
}

/// Category tags, stored in Firestore as the short string in [value].
enum TaskTag {
  school('school', 'School'),
  personal('personal', 'Personal'),
  others('others', 'Others');

  const TaskTag(this.value, this.label);

  final String value;
  final String label;

  static TaskTag fromValue(String? raw) => TaskTag.values.firstWhere(
        (t) => t.value == raw,
        orElse: () => TaskTag.others,
      );
}

/// A single to-do item.
///
/// Every task belongs to exactly one account: [ownerId] holds that account's
/// UID, like a foreign key pointing at the user. The security rules compare it
/// with the signed-in user on every request (see firestore.rules).
///
/// THIS CLASS IS THE ONLY SCHEMA THIS APP HAS.
/// Firestore is schemaless — it will happily store a document with a misspelled
/// field or a missing due date. The guarantee that every task has the same
/// shape comes from [fromDoc] and [toMap] below, not from the database.
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.dueDate,
    required this.priority,
    required this.tag,
    required this.isDone,
    required this.ownerId,
    this.createdAt,
  });

  /// The Firestore document ID. Auto-generated and globally unique, which is
  /// how two tasks with identical titles stay distinct. It lives in the
  /// document's *path*, not inside the document body — which is why [toMap]
  /// deliberately does not write it.
  final String id;

  final String title;
  final DateTime dueDate;
  final Priority priority;
  final TaskTag tag;
  final bool isDone;

  /// The UID of the account that owns this task. In a shared list, it's the
  /// member who created it. Never changes after the task is created.
  final String ownerId;

  /// Nullable on purpose. It is written with `FieldValue.serverTimestamp()`,
  /// which the *server* fills in. For a few milliseconds after a write the
  /// local copy still has null here, so every consumer must tolerate it.
  final DateTime? createdAt;

  bool get isOverdue => !isDone && dueDate.isBefore(DateTime.now());

  /// READ: Firestore document -> Dart object.
  factory Task.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Task.fromMap(doc.id, doc.data() ?? const {});

  /// Builds a task from a document's fields, checking each one's TYPE first.
  ///
  /// Until Lab 4 this used casts like `data['title'] as String?`. A cast
  /// copes with a MISSING field but throws on a WRONG-typed one (a number
  /// where text belongs), and one throw here failed the whole stream, so a
  /// single bad document blanked the entire list for everyone who could see
  /// it. Now a wrong-typed field gets the same safe default as a missing one.
  /// firestore.rules also refuses such documents, so this is a second line of
  /// defence for data written before the rules checked types.
  factory Task.fromMap(String id, Map<String, dynamic> data) {
    return Task(
      id: id,
      title: _as<String>(data['title']) ?? '(untitled)',
      dueDate: _as<Timestamp>(data['dueDate'])?.toDate() ?? DateTime.now(),
      priority: Priority.fromValue(_as<String>(data['priority'])),
      tag: TaskTag.fromValue(_as<String>(data['tag'])),
      isDone: _as<bool>(data['isDone']) ?? false,
      ownerId: _as<String>(data['ownerId']) ?? '',
      createdAt: _as<Timestamp>(data['createdAt'])?.toDate(),
    );
  }

  /// WRITE: Dart object -> Firestore document body.
  ///
  /// `Timestamp` is Firestore's own date type; `DateTime` is Dart's. Converting
  /// here means the rest of the app only ever deals in `DateTime`.
  Map<String, dynamic> toMap() => {
        'title': title,
        'dueDate': Timestamp.fromDate(dueDate),
        'priority': priority.value,
        'tag': tag.value,
        'isDone': isDone,
        'ownerId': ownerId,
        // Only included when we already know it (i.e. restoring a deleted
        // task). A brand-new task gets a server timestamp instead.
        if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
      };

  Task copyWith({
    String? title,
    DateTime? dueDate,
    Priority? priority,
    TaskTag? tag,
    bool? isDone,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      tag: tag ?? this.tag,
      isDone: isDone ?? this.isDone,
      ownerId: ownerId,
      createdAt: createdAt,
    );
  }
}

/// [value] if it has type [T], otherwise null. Lets fromMap treat a
/// wrong-typed field exactly like a missing one.
T? _as<T>(Object? value) => value is T ? value : null;
