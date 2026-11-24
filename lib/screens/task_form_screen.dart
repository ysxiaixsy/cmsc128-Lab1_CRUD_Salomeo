import 'dart:async';

import 'package:flutter/material.dart';

import '../logic/data_errors.dart';
import '../logic/formatters.dart';
import '../logic/validators.dart';
import '../models/task.dart';
import '../services/task_service.dart';
import '../theme.dart';
import '../widgets/discard_changes_guard.dart';
import '../widgets/feedback.dart';
import '../widgets/layout.dart';

/// ONE screen used for both CREATE and UPDATE.
///
/// If [existing] is null we are adding a new task; otherwise we are editing
/// that task. Sharing the screen means the validation rules and the field
/// layout can never drift apart between "add" and "edit".
///
/// [service] decides WHERE the task is saved: the user's Personal list or a
/// shared list. HomeScreen passes in the service for the list on screen.
class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, this.existing, required this.service});

  final Task? existing;
  final TaskService service;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  TaskService get _service => widget.service;

  late final TextEditingController _titleController =
      TextEditingController(text: widget.existing?.title ?? '');

  late DateTime? _dueDate = widget.existing?.dueDate;
  late Priority _priority = widget.existing?.priority ?? Priority.med;
  late TaskTag _tag = widget.existing?.tag ?? TaskTag.school;

  bool _dueDateTouched = false;

  bool get _isEditing => widget.existing != null;

  /// True once anything differs from what the form opened with. Drives the
  /// "Discard changes?" question, the same one the profile forms ask.
  bool get _hasUnsavedChanges {
    final original = widget.existing;
    return _titleController.text.trim() != (original?.title ?? '') ||
        _dueDate != original?.dueDate ||
        _priority != (original?.priority ?? Priority.med) ||
        _tag != (original?.tag ?? TaskTag.school);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  /// Date first, then time — combined into a single DateTime, because the
  /// data model stores due date and due time as one field.
  Future<void> _pickDueDate() async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate ?? now),
    );
    if (time == null || !mounted) return;

    setState(() {
      _dueDate =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _dueDateTouched = true;
    });
  }

  void _save() {
    setState(() => _dueDateTouched = true);

    // Both guards must pass: the text field validator AND the due date.
    final titleOk = _formKey.currentState?.validate() ?? false;
    if (!titleOk || _dueDate == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final title = _titleController.text.trim();

    // Firestore applies a write to the copy on this device at once, and the
    // task list redraws from that copy straight away. The Future it returns
    // only completes when the SERVER confirms: slow on a weak connection,
    // and never while offline. Lab 3 waited for it, so this form could sit
    // on "Saving..." indefinitely. Now the form closes immediately. If the
    // server refuses the write, Firestore undoes it on screen and the
    // message below says why.
    final Future<void> write = _isEditing
        // UPDATE — copyWith keeps the original id, owner, and createdAt.
        ? _service.updateTask(
            widget.existing!.copyWith(
              title: title,
              dueDate: _dueDate,
              priority: _priority,
              tag: _tag,
            ),
          )
        // CREATE
        : _service.addTask(
            title: title,
            dueDate: _dueDate!,
            priority: _priority,
            tag: _tag,
          );
    unawaited(write.catchError((Object error) {
      messenger.showMessage(
        'Could not save "$title". ${dataErrorMessage(error)}',
        isError: true,
      );
    }));

    // A plain pop, which DiscardChangesGuard lets through: nothing is lost.
    // The result string tells HomeScreen which message to show.
    Navigator.pop(context, _isEditing ? 'updated' : 'created');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dueMissing = _dueDateTouched && _dueDate == null;

    return DiscardChangesGuard(
      hasUnsavedChanges: _hasUnsavedChanges,
      child: Scaffold(
        appBar: AppBar(title: Text(_isEditing ? 'Edit Task' : 'Add Task')),
        body: Form(
          key: _formKey,
          // Rebuild on every keystroke so _hasUnsavedChanges stays current.
          onChanged: () => setState(() {}),
          child: ListView(
            padding: readablePadding(context),
            children: [
              TextFormField(
                controller: _titleController,
                autofocus: !_isEditing,
                textCapitalization: TextCapitalization.sentences,
                maxLength: kMaxTaskTitleLength,
                decoration: const InputDecoration(
                  labelText: 'Title *',
                  hintText: 'e.g. Finish CMSC 128 lab report',
                  prefixIcon: Icon(Icons.title),
                ),
                // Runs on every validate() call. Returning a string shows it
                // in red under the field and blocks the save.
                validator: validateTaskTitle,
              ),
              const SizedBox(height: 12),

              // Due date + time. Not a TextFormField, so it gets its own
              // manual error display below.
              InkWell(
                onTap: _pickDueDate,
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Due date and time *',
                    prefixIcon: const Icon(Icons.event),
                    errorText: dueMissing ? 'Due date is required' : null,
                  ),
                  child: Text(
                    _dueDate == null
                        ? 'Tap to choose'
                        : formatDueDate(_dueDate!),
                    style: _dueDate == null
                        ? TextStyle(color: theme.hintColor)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Text('Priority', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              // All three options visible at once — fewer taps than a
              // dropdown.
              SegmentedButton<Priority>(
                segments: [
                  for (final p in Priority.values)
                    ButtonSegment(
                      value: p,
                      label: Text(p.label),
                      icon: Icon(Icons.flag, color: priorityColor(p), size: 18),
                    ),
                ],
                selected: {_priority},
                onSelectionChanged: (s) => setState(() => _priority = s.first),
              ),
              const SizedBox(height: 24),

              DropdownButtonFormField<TaskTag>(
                initialValue: _tag,
                decoration: const InputDecoration(
                  labelText: 'Tag',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: [
                  for (final t in TaskTag.values)
                    DropdownMenuItem(
                      value: t,
                      child: Row(
                        children: [
                          Icon(tagIcon(t), size: 18),
                          const SizedBox(width: 8),
                          Text(t.label),
                        ],
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _tag = v ?? TaskTag.others),
              ),
              const SizedBox(height: 32),

              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: Text(_isEditing ? 'Save changes' : 'Add task'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                // maybePop, so DiscardChangesGuard can ask first.
                onPressed: () => Navigator.maybePop(context),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
