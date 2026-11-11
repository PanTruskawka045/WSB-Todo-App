import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'task_address.dart';
import 'task_location_screen.dart';
import 'todo_tasks.dart';

class TaskFormSheet extends StatefulWidget {
  const TaskFormSheet({super.key, required this.onSave, this.initialTask});

  final Future<void> Function(TaskDraft) onSave;
  final TaskDraft? initialTask;

  @override
  State<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends State<TaskFormSheet> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initialTask?.title);
  late final _description = TextEditingController(
    text: widget.initialTask?.description,
  );
  DateTime? _dueDate;
  late LatLng? _location = widget.initialTask?.location;
  late String? _locationAddress = widget.initialTask?.locationAddress;
  bool _saving = false;
  bool _saveFailed = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate(FormFieldState<DateTime> field) async {
    FocusScope.of(context).unfocus();
    final today = DateUtils.dateOnly(DateTime.now());
    final initialDate = field.value ?? today;
    final firstDate = DateTime(today.year - 100);
    final lastDate = DateTime(today.year + 100, 12, 31);
    final date = await showDatePicker(
      context: context,
      locale: const Locale('pl'),
      initialDate: initialDate,
      firstDate: initialDate.isBefore(firstDate) ? initialDate : firstDate,
      lastDate: initialDate.isAfter(lastDate) ? initialDate : lastDate,
    );
    if (date != null && field.mounted) field.didChange(date);
  }

  Future<void> _pickLocation() async {
    FocusScope.of(context).unfocus();
    final selection = await Navigator.of(context).push<TaskLocationSelection>(
      MaterialPageRoute(
        builder: (context) => TaskLocationScreen.pick(
          location: _location,
          address: _locationAddress,
        ),
      ),
    );
    if (!mounted || selection == null) return;
    setState(() {
      _location = selection.point;
      _locationAddress = selection.address;
    });
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _saveFailed = false;
    });

    try {
      await widget.onSave(
        TaskDraft(
          title: _title.text.trim(),
          description: _description.text.trim(),
          dueDate: _dueDate!,
          location: _location,
          locationAddress: _locationAddress,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveFailed = true;
        });
      }
      return;
    }

    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.initialTask == null
                          ? 'Nowe zadanie'
                          : 'Edytuj zadanie',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Zamknij',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                enabled: !_saving,
                textInputAction: TextInputAction.next,
                maxLength: TaskDraft.titleLimit,
                decoration: const InputDecoration(
                  labelText: 'Tytuł',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Wpisz tytuł zadania.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                enabled: !_saving,
                minLines: 2,
                maxLines: 4,
                maxLength: TaskDraft.descriptionLimit,
                decoration: const InputDecoration(
                  labelText: 'Opis (opcjonalnie)',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FormField<DateTime>(
                initialValue: widget.initialTask?.dueDate,
                validator: (value) => value == null ? 'Wybierz termin.' : null,
                onSaved: (value) => _dueDate = value,
                builder: (field) {
                  final date = field.value;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _saving ? null : () => _pickDate(field),
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          date == null
                              ? 'Wybierz termin'
                              : MaterialLocalizations.of(context)
                                    .formatCompactDate(date),
                        ),
                      ),
                      if (field.errorText case final error?)
                        Text(
                          error,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _pickLocation,
                    icon: const Icon(Icons.place_outlined),
                    label: Text(
                      _location == null
                          ? 'Dodaj lokalizację'
                          : 'Zmień lokalizację',
                    ),
                  ),
                  if (_location != null)
                    TextButton.icon(
                      onPressed: _saving
                          ? null
                          : () => setState(() {
                              _location = null;
                              _locationAddress = null;
                            }),
                      icon: const Icon(Icons.location_off_outlined),
                      label: const Text('Usuń lokalizację'),
                    ),
                ],
              ),
              if (_location != null)
                Text(_locationAddress ?? taskAddressUnavailable),
              if (_saveFailed)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Nie udało się zapisać zadania. Spróbuj ponownie.',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Zapisywanie…' : 'Zapisz zadanie'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
