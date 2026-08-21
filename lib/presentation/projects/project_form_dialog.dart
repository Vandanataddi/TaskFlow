import 'package:flutter/material.dart';

import 'package:flutter_application/core/utils/validators.dart';
import 'package:flutter_application/domain/entities/project.dart';

class ProjectFormResult {
  final String name;
  final String description;
  const ProjectFormResult({required this.name, required this.description});
}

Future<ProjectFormResult?> showProjectFormDialog(BuildContext context, {Project? existing}) {
  return showDialog<ProjectFormResult>(
    context: context,
    builder: (context) => _ProjectFormDialog(existing: existing),
  );
}

class _ProjectFormDialog extends StatefulWidget {
  const _ProjectFormDialog({this.existing});

  final Project? existing;

  @override
  State<_ProjectFormDialog> createState() => _ProjectFormDialogState();
}

class _ProjectFormDialogState extends State<_ProjectFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.existing?.name ?? '');
  late final _descriptionController = TextEditingController(text: widget.existing?.description ?? '');

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return AlertDialog(
      title: Text(isEditing ? 'Edit project' : 'New project'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('project_name_field'),
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => Validators.requiredField(v, fieldName: 'Project name'),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          key: const Key('project_form_save_button'),
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(ProjectFormResult(
              name: _nameController.text.trim(),
              description: _descriptionController.text.trim(),
            ));
          },
          child: Text(isEditing ? 'Save' : 'Create'),
        ),
      ],
    );
  }
}
