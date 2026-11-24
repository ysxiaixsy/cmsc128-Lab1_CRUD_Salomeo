import 'package:cloud_firestore/cloud_firestore.dart';

/// A shared ("collaborative") to-do list.
///
/// Stored in the `lists` collection. Its tasks live in a subcollection,
/// `lists/{id}/tasks`, so the security rules can check membership against
/// this one document.
class TaskList {
  const TaskList({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    this.createdAt,
  });

  final String id;
  final String name;

  /// The UID of the account that created the list. Only the owner can add or
  /// remove members, rename it, or delete it.
  final String ownerId;

  /// The UID of every member, the owner included. This is the "membership
  /// table": the rules let you see the list only if your UID is in here.
  final List<String> memberIds;

  /// The most members a list may have. firestore.rules enforces the same
  /// limit, so one list can't grow without bound.
  static const int maxMembers = 50;

  final DateTime? createdAt;

  bool isOwnedBy(String uid) => ownerId == uid;

  /// "Just you" or "3 members". The menu and the title bar both show it, and
  /// the title bar used to say "1 members".
  String get membersLabel =>
      memberIds.length == 1 ? 'Just you' : '${memberIds.length} members';

  factory TaskList.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      TaskList.fromMap(doc.id, doc.data() ?? const {});

  /// Type-checks each field instead of casting, like Task.fromMap, so one
  /// malformed list can't break everyone's menu.
  factory TaskList.fromMap(String id, Map<String, dynamic> data) {
    final name = data['name'];
    final ownerId = data['ownerId'];
    final memberIds = data['memberIds'];
    final createdAt = data['createdAt'];
    return TaskList(
      id: id,
      name: name is String ? name : '(untitled list)',
      ownerId: ownerId is String ? ownerId : '',
      memberIds: memberIds is List ? memberIds.whereType<String>().toList() : [],
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }
}
