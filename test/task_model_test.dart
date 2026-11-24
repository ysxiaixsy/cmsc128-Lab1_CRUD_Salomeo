import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cmsc128_lab1_crud_salomeo/models/task.dart';
import 'package:cmsc128_lab1_crud_salomeo/models/task_list.dart';
import 'package:flutter_test/flutter_test.dart';

// The owner field is what the security rules check, so it must survive every
// conversion and every edit unchanged.

Task _sample({DateTime? createdAt}) => Task(
      id: 'task123',
      title: 'Lab report',
      dueDate: DateTime(2026, 10, 30, 23, 59),
      priority: Priority.high,
      tag: TaskTag.school,
      isDone: false,
      ownerId: 'alice-uid',
      createdAt: createdAt,
    );

void main() {
  test('toMap writes the owner', () {
    expect(_sample().toMap()['ownerId'], 'alice-uid');
  });

  test('toMap never writes the document ID (it lives in the path)', () {
    expect(_sample().toMap().containsKey('id'), isFalse);
  });

  test('toMap writes createdAt only when it is known', () {
    expect(_sample().toMap().containsKey('createdAt'), isFalse);
    final restored = _sample(createdAt: DateTime(2026, 10, 1)).toMap();
    expect(restored['createdAt'], isA<Timestamp>());
  });

  test('copyWith keeps the owner, the ID and createdAt', () {
    final original = _sample(createdAt: DateTime(2026, 10, 1));
    final edited = original.copyWith(title: 'Final lab report', isDone: true);
    expect(edited.ownerId, 'alice-uid');
    expect(edited.id, 'task123');
    expect(edited.createdAt, original.createdAt);
    expect(edited.title, 'Final lab report');
    expect(edited.isDone, isTrue);
  });

  group('fromMap', () {
    test('reads a well-formed document, and toMap gives the same fields back', () {
      final original = _sample(createdAt: DateTime(2026, 10, 1));
      final read = Task.fromMap('task123', original.toMap());
      expect(read.title, original.title);
      expect(read.dueDate, original.dueDate);
      expect(read.priority, original.priority);
      expect(read.tag, original.tag);
      expect(read.isDone, original.isDone);
      expect(read.ownerId, original.ownerId);
      expect(read.createdAt, original.createdAt);
    });

    test('a WRONG-typed field gets a safe default instead of throwing', () {
      // In Lab 3 any one of these threw, and the throw blanked the whole list.
      final task = Task.fromMap('bad', {
        'title': 12345,
        'dueDate': 'tomorrow',
        'priority': true,
        'tag': ['school'],
        'isDone': 'yes',
        'ownerId': 42,
        'createdAt': 'last week',
      });
      expect(task.title, '(untitled)');
      expect(task.priority, Priority.med);
      expect(task.tag, TaskTag.others);
      expect(task.isDone, isFalse);
      expect(task.ownerId, '');
      expect(task.createdAt, isNull);
    });

    test('an empty document still produces a task', () {
      final task = Task.fromMap('empty', const {});
      expect(task.id, 'empty');
      expect(task.title, '(untitled)');
    });
  });

  group('TaskList.fromMap', () {
    test('keeps only the text entries of memberIds', () {
      final list = TaskList.fromMap('L1', {
        'name': 'Group',
        'ownerId': 'alice',
        'memberIds': ['alice', 7, null, 'bob'],
      });
      expect(list.memberIds, ['alice', 'bob']);
    });

    test('wrong-typed fields fall back instead of throwing', () {
      final list = TaskList.fromMap('L2', {'name': 5, 'memberIds': 'alice'});
      expect(list.name, '(untitled list)');
      expect(list.memberIds, isEmpty);
    });
  });
}
