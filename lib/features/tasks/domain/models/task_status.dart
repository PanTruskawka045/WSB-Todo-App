enum TaskStatus {
  notStarted('Nierozpoczęte'),
  inProgress('W trakcie'),
  done('Gotowe');

  const TaskStatus(this.label);

  final String label;

  static TaskStatus fromStorage(Object? value) => values.firstWhere(
    (status) => status.name == value,
    orElse: () => notStarted,
  );
}
