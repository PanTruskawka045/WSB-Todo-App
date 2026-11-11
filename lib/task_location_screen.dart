import 'dart:async';

import 'package:apple_maps_flutter/apple_maps_flutter.dart' as apple;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'task_address.dart';

typedef TaskLocationSelection = ({LatLng point, String? address});

class TaskLocationScreen extends StatefulWidget {
  const TaskLocationScreen.pick({
    super.key,
    this.location,
    this.address,
    this.tileProvider,
    this.lookupAddress = lookupTaskAddress,
  }) : picking = true;

  const TaskLocationScreen.preview({
    super.key,
    required LatLng this.location,
    this.address,
    this.tileProvider,
  }) : picking = false,
       lookupAddress = lookupTaskAddress;

  final LatLng? location;
  final String? address;
  final TileProvider? tileProvider;
  final Future<String?> Function(LatLng) lookupAddress;
  final bool picking;

  @override
  State<TaskLocationScreen> createState() => _TaskLocationScreenState();
}

class _TaskLocationScreenState extends State<TaskLocationScreen> {
  static const _fallbackCenter = LatLng(52.1, 19.4);
  static const _pointZoom = 16.0;
  static final _mapCopyright = Uri.https('www.openstreetmap.org', '/copyright');

  late final _map = MapController();
  apple.AppleMapController? _appleMap;
  late final _tiles = TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'pl.todoapp.wsb_todo_app',
    tileProvider: widget.tileProvider,
    panBuffer: 0,
  );
  late LatLng? _selected = widget.location;
  late String? _address = widget.address;
  Timer? _addressTimer;
  int _addressRequest = 0;
  bool _lookingUpAddress = false;
  LatLng? _userPosition;
  late bool _locating = widget.picking;
  bool _initialLocationResolved = false;
  bool _locationUnavailable = false;

  bool get _usesAppleMap =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    if (widget.picking) _locate(initial: true);
  }

  @override
  void dispose() {
    _addressTimer?.cancel();
    if (!_usesAppleMap) _map.dispose();
    super.dispose();
  }

  Future<LatLng?> _readDeviceLocation() async {
    if (!await Geolocator.isLocationServiceEnabled() || !mounted) return null;

    var permission = await Geolocator.checkPermission();
    if (!mounted) return null;
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (!mounted ||
        (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always)) {
      return null;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(timeLimit: Duration(seconds: 6)),
    );
    return LatLng(position.latitude, position.longitude);
  }

  Future<void> _locate({bool initial = false}) async {
    if (!initial) setState(() => _locating = true);

    LatLng? position;
    try {
      position = await _readDeviceLocation();
    } catch (_) {
      // A location service error or timeout still allows manual selection.
    }
    if (!mounted) return;

    setState(() {
      _initialLocationResolved = true;
      _locating = false;
      _locationUnavailable = position == null;
      if (position != null) _userPosition = position;
    });
    if (!initial && position != null) _moveTo(position);
  }

  void _selectLocation(LatLng point) {
    final request = ++_addressRequest;
    _addressTimer?.cancel();
    setState(() {
      _selected = point;
      _address = null;
      _lookingUpAddress = true;
    });
    _addressTimer = Timer(const Duration(milliseconds: 350), () async {
      String? address;
      try {
        address = await widget.lookupAddress(point);
      } catch (_) {
        // The point is still usable if the address service is unavailable.
      }
      if (!mounted || request != _addressRequest) return;
      setState(() {
        _address = address;
        _lookingUpAddress = false;
      });
    });
  }

  apple.LatLng _appleCoordinate(LatLng point) =>
      apple.LatLng(point.latitude, point.longitude);

  void _moveTo(LatLng point) {
    if (_usesAppleMap) {
      _appleMap?.moveCamera(
        apple.CameraUpdate.newLatLngZoom(_appleCoordinate(point), _pointZoom),
      );
    } else {
      _map.move(point, _pointZoom);
    }
  }

  Widget _buildMap(ColorScheme colors) {
    final center = _userPosition ?? widget.location;
    final initialCenter = center ?? _fallbackCenter;
    final zoom = center == null ? 6.0 : _pointZoom;
    final selected = _selected;

    if (_usesAppleMap) {
      return apple.AppleMap(
        initialCameraPosition: apple.CameraPosition(
          target: _appleCoordinate(initialCenter),
          zoom: zoom,
        ),
        onMapCreated: (controller) => _appleMap = controller,
        myLocationEnabled: _userPosition != null,
        onTap: widget.picking
            ? (point) =>
                  _selectLocation(LatLng(point.latitude, point.longitude))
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
      mapController: _map,
      options: MapOptions(
        initialCenter: initialCenter,
        initialZoom: zoom,
        minZoom: 2,
        maxZoom: 19,
        backgroundColor: colors.surfaceContainer,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: widget.picking ? (_, point) => _selectLocation(point) : null,
      ),
      children: [
        _tiles,
        MarkerLayer(
          markers: [
            if (_userPosition case final position?)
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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = _selected;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.picking ? 'Wybierz lokalizację' : 'Lokalizacja zadania',
        ),
      ),
      body: widget.picking && !_initialLocationResolved
          ? const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Ustalanie Twojej pozycji',
              ),
            )
          : Column(
              children: [
                if (widget.picking)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      _locationUnavailable
                          ? 'Nie udało się ustalić Twojej pozycji. Dotknij mapy, aby wskazać punkt.'
                          : 'Dotknij mapy, aby wskazać punkt.',
                    ),
                  ),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(child: _buildMap(colors)),
                      if (widget.picking)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Column(
                            children: [
                              IconButton.filledTonal(
                                tooltip: 'Moja lokalizacja',
                                onPressed: _locating ? null : _locate,
                                icon: _locating
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.my_location),
                              ),
                              if (selected != null)
                                IconButton.filledTonal(
                                  tooltip: 'Pokaż wybrany punkt',
                                  onPressed: () => _moveTo(selected),
                                  icon: const Icon(Icons.location_on_outlined),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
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
                  _lookingUpAddress
                      ? 'Ustalam adres…'
                      : _address ?? taskAddressUnavailable,
                  textAlign: TextAlign.center,
                ),
              ),
            if (_address != null)
              TextButton(
                onPressed: () => launchUrl(_mapCopyright),
                child: const Text('Dane adresowe © OpenStreetMap'),
              ),
            if (widget.picking)
              FilledButton(
                onPressed:
                    selected == null ||
                        !_initialLocationResolved ||
                        _lookingUpAddress
                    ? null
                    : () => Navigator.of(context).pop<TaskLocationSelection>((
                        point: selected,
                        address: _address,
                      )),
                child: const Text('Użyj tej lokalizacji'),
              ),
          ],
        ),
      ),
    );
  }
}
