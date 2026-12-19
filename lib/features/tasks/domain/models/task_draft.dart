import 'package:latlong2/latlong.dart';

class TaskDraft {
  const TaskDraft({
    required this.title,
    required this.description,
    required this.dueDate,
    this.location,
    this.locationAddress,
  });

  static const titleLimit = 120;
  static const descriptionLimit = 2000;

  final String title;
  final String description;
  final DateTime dueDate;
  final LatLng? location;
  final String? locationAddress;
}
