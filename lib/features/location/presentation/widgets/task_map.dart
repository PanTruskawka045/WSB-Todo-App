import 'package:apple_maps_flutter/apple_maps_flutter.dart' as apple;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class TaskMap extends StatelessWidget {
  const TaskMap({
    super.key,
    required this.usesAppleMap,
    required this.picking,
    required this.location,
    required this.userPosition,
    required this.selectedPoint,
    required this.mapController,
    required this.tiles,
    required this.onAppleMapCreated,
    required this.onSelect,
  });

  static const pointZoom = 16.0;
  static const _fallbackCenter = LatLng(52.1, 19.4);
  static final _mapCopyright = Uri.https('www.openstreetmap.org', '/copyright');

  final bool usesAppleMap;
  final bool picking;
  final LatLng? location;
  final LatLng? userPosition;
  final LatLng? selectedPoint;
  final MapController mapController;
  final TileLayer tiles;
  final ValueChanged<apple.AppleMapController> onAppleMapCreated;
  final ValueChanged<LatLng> onSelect;

  apple.LatLng _appleCoordinate(LatLng point) =>
      apple.LatLng(point.latitude, point.longitude);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final center = userPosition ?? location;
    final initialCenter = center ?? _fallbackCenter;
    final zoom = center == null ? 6.0 : pointZoom;
    final selected = selectedPoint;

    if (usesAppleMap) {
      return apple.AppleMap(
        initialCameraPosition: apple.CameraPosition(
          target: _appleCoordinate(initialCenter),
          zoom: zoom,
        ),
        onMapCreated: onAppleMapCreated,
        myLocationEnabled: userPosition != null,
        onTap: picking
            ? (point) => onSelect(LatLng(point.latitude, point.longitude))
            : null,
        annotations: {
          if (selected != null)
            apple.Annotation(
              annotationId: apple.AnnotationId('task-location'),
              position: _appleCoordinate(selected),
            ),
        },
      );
    }

    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: initialCenter,
        initialZoom: zoom,
        minZoom: 2,
        maxZoom: 19,
        backgroundColor: colors.surfaceContainer,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: picking ? (_, point) => onSelect(point) : null,
      ),
      children: [
        tiles,
        MarkerLayer(
          markers: [
            if (userPosition case final position?)
              Marker(
                point: position,
                child: const Icon(
                  Icons.my_location,
                  color: Colors.blue,
                  semanticLabel: 'Twoja pozycja',
                ),
              ),
            if (selected != null)
              Marker(
                point: selected,
                width: 40,
                height: 40,
                alignment: Alignment.topCenter,
                child: Icon(
                  Icons.location_pin,
                  size: 40,
                  color: colors.primary,
                  semanticLabel: 'Lokalizacja zadania',
                ),
              ),
          ],
        ),
        SimpleAttributionWidget(
          source: const Text('OpenStreetMap contributors'),
          onTap: () => launchUrl(_mapCopyright),
        ),
      ],
    );
  }
}
