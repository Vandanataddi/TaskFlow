import 'package:flutter/material.dart';

import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/task_filter.dart';

Future<TaskFilter?> showTaskFilterSheet(BuildContext context, TaskFilter current) {
  return showModalBottomSheet<TaskFilter>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _TaskFilterSheet(initial: current),
  );
}

class _TaskFilterSheet extends StatefulWidget {
  const _TaskFilterSheet({required this.initial});

  final TaskFilter initial;

  @override
  State<_TaskFilterSheet> createState() => _TaskFilterSheetState();
}

class _TaskFilterSheetState extends State<_TaskFilterSheet> {
  late TaskStatus? _status = widget.initial.status;
  late TaskPriority? _priority = widget.initial.priority;
  late DateTime? _dueAfter = widget.initial.dueAfter;
  late DateTime? _dueBefore = widget.initial.dueBefore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Filter tasks', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          DropdownButtonFormField<TaskStatus?>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Status'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Any status')),
              ...TaskStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(s.name))),
            ],
            onChanged: (v) => setState(() => _status = v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<TaskPriority?>(
            initialValue: _priority,
            decoration: const InputDecoration(labelText: 'Priority'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Any priority')),
              ...TaskPriority.values.map((p) => DropdownMenuItem(value: p, child: Text(p.name))),
            ],
            onChanged: (v) => setState(() => _priority = v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _dueAfter ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => _dueAfter = picked);
                  },
                  child: Text(_dueAfter == null ? 'Due after' : _dueAfter!.toIso8601String().split('T').first),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _dueBefore ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => _dueBefore = picked);
                  },
                  child: Text(_dueBefore == null ? 'Due before' : _dueBefore!.toIso8601String().split('T').first),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(const TaskFilter()),
                  child: const Text('Clear all'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(TaskFilter(
                    status: _status,
                    priority: _priority,
                    dueAfter: _dueAfter,
                    dueBefore: _dueBefore,
                  )),
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
