import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:wsb_todo_app/features/location/domain/task_address.dart';
import 'package:wsb_todo_app/features/location/domain/task_location_selection.dart';

class TaskLocationFooter extends StatelessWidget {
  const TaskLocationFooter({
    super.key,
    required this.selected,
    required this.address,
    required this.lookingUpAddress,
    required this.picking,
    required this.initialLocationResolved,
  });

  static final _mapCopyright = Uri.https('www.openstreetmap.org', '/copyright');

  final LatLng? selected;
  final String? address;
  final bool lookingUpAddress;
  final bool picking;
  final bool initialLocationResolved;

  @override
  Widget build(BuildContext context) {
    final selected = this.selected;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (selected != null)
            Semantics(
              liveRegion: true,
              child: Text(
                lookingUpAddress
                    ? 'Ustalam adres…'
                    : address ?? taskAddressUnavailable,
                textAlign: TextAlign.center,
              ),
            ),
          if (address != null)
            TextButton(
              onPressed: () => launchUrl(_mapCopyright),
              child: const Text('Dane adresowe © OpenStreetMap'),
            ),
          if (picking)
            FilledButton(
              onPressed:
                  selected == null ||
                      !initialLocationResolved ||
                      lookingUpAddress
                  ? null
                  : () => Navigator.of(context).pop<TaskLocationSelection>((
                      point: selected,
                      address: address,
                    )),
              child: const Text('Użyj tej lokalizacji'),
            ),
        ],
      ),
    );
  }
}
