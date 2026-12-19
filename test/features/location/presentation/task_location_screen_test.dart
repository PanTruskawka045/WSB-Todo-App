import 'dart:async';

import 'package:apple_maps_flutter/apple_maps_flutter.dart' as apple;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'package:wsb_todo_app/features/location/domain/task_location_selection.dart';
import 'package:wsb_todo_app/features/location/presentation/screens/task_location_screen.dart';

void main() {
  const deviceLocation = LatLng(50.29, 18.67);
  const address = 'Plac Defilad 1, 00-110 Warszawa, Polska';

  for (final permissionGranted in [true, false]) {
    testWidgets(
      permissionGranted
          ? 'The picker starts at the device location and returns the tapped point'
          : 'The picker still lets the user select a point when permission is denied',
      (tester) async {
        final original = GeolocatorPlatform.instance;
        final geolocator = _FakeGeolocator(permissionGranted, deviceLocation);
        GeolocatorPlatform.instance = geolocator;
        addTearDown(() => GeolocatorPlatform.instance = original);

        TaskLocationSelection? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await Navigator.of(context)
                      .push<TaskLocationSelection>(
                        MaterialPageRoute(
                          builder: (context) => TaskLocationScreen.pick(
                            tileProvider: _BlankTiles(),
                            lookupAddress: (_) async =>
                                permissionGranted ? address : null,
                          ),
                        ),
                      );
                },
                child: const Text('Otwórz mapę'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Otwórz mapę'));
        await tester.pumpAndSettle();

        final map = find.byType(FlutterMap);
        final camera = tester.widget<FlutterMap>(map).mapController!.camera;
        if (permissionGranted) {
          expect(camera.center, deviceLocation);
        } else {
          expect(find.textContaining('Nie udało się ustalić'), findsOneWidget);
          expect(geolocator.positionReads, 0);
        }
        final confirm = find.widgetWithText(
          FilledButton,
          'Użyj tej lokalizacji',
        );
        expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

        final offset = const Offset(-75, -40);
        final expected = camera.screenOffsetToLatLng(
          tester.getSize(map).center(Offset.zero) + offset,
        );
        await tester.tapAt(tester.getCenter(map) + offset);
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.location_pin), findsOneWidget);
        expect(find.text('Ustalam adres…'), findsOneWidget);
        expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(
          find.text(permissionGranted ? address : 'Adres niedostępny'),
          findsOneWidget,
        );
        await tester.tap(confirm);
        await tester.pumpAndSettle();

        expect(result?.point.latitude, closeTo(expected.latitude, 0.000001));
        expect(result?.point.longitude, closeTo(expected.longitude, 0.000001));
        expect(result?.address, permissionGranted ? address : null);
      },
    );
  }

  testWidgets('Apple Maps keeps the address of the most recent pin', (
    tester,
  ) async {
    final original = GeolocatorPlatform.instance;
    GeolocatorPlatform.instance = _FakeGeolocator(true, deviceLocation);
    final messenger = tester.binding.defaultBinaryMessenger;
    MethodChannel? mapChannel;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        final id = (call.arguments as Map)['id'];
        mapChannel = MethodChannel(
          'apple_maps_plugin.luisthein.de/apple_maps_$id',
        );
        messenger.setMockMethodCallHandler(mapChannel!, (_) async => null);
      }
      return null;
    });
    addTearDown(() {
      GeolocatorPlatform.instance = original;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      if (mapChannel != null) {
        messenger.setMockMethodCallHandler(mapChannel!, null);
      }
    });

    final firstAddress = Completer<String?>();
    final secondAddress = Completer<String?>();
    const first = apple.LatLng(52.23, 21.01);
    const second = apple.LatLng(52.24, 21.02);
    await tester.pumpWidget(
      MaterialApp(
        home: TaskLocationScreen.pick(
          lookupAddress: (point) => point.latitude == first.latitude
              ? firstAddress.future
              : secondAddress.future,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final map = find.byType(apple.AppleMap);
    expect(
      tester.widget<apple.AppleMap>(map).initialCameraPosition.target.latitude,
      deviceLocation.latitude,
    );
    expect(find.byType(FlutterMap), findsNothing);

    tester.widget<apple.AppleMap>(map).onTap!(first);
    await tester.pump(const Duration(milliseconds: 350));
    tester.widget<apple.AppleMap>(map).onTap!(second);
    await tester.pump(const Duration(milliseconds: 350));
    secondAddress.complete(address);
    await tester.pumpAndSettle();
    firstAddress.complete('Poprzedni adres');
    await tester.pumpAndSettle();

    expect(
      tester.widget<apple.AppleMap>(map).annotations!.single.position,
      second,
    );
    expect(find.text(address), findsOneWidget);
    expect(find.text('Poprzedni adres'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}

class _BlankTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(TileProvider.transparentImage);
}

class _FakeGeolocator extends GeolocatorPlatform {
  _FakeGeolocator(this.permissionGranted, this.location);

  final bool permissionGranted;
  final LatLng location;
  int positionReads = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.denied;

  @override
  Future<LocationPermission> requestPermission() async => permissionGranted
      ? LocationPermission.whileInUse
      : LocationPermission.denied;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positionReads++;
    return Position(
      longitude: location.longitude,
      latitude: location.latitude,
      timestamp: DateTime(2026),
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}
