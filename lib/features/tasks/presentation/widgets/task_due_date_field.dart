import 'package:flutter/material.dart';

class TaskDueDateField extends FormField<DateTime> {
  TaskDueDateField({
    super.key,
    super.initialValue,
    super.onSaved,
    super.enabled,
  }) : super(
         validator: (value) => value == null ? 'Wybierz termin.' : null,
         builder: (field) {
           final context = field.context;
           final date = field.value;
           return Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               OutlinedButton.icon(
                 onPressed: field.widget.enabled
                     ? () => _pickDate(field)
                     : null,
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
                   style: TextStyle(color: Theme.of(context).colorScheme.error),
                 ),
             ],
           );
         },
       );

  static Future<void> _pickDate(FormFieldState<DateTime> field) async {
    final context = field.context;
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
}
