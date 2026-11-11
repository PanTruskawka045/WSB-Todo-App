import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

const taskAddressLimit = 400;
const taskAddressUnavailable = 'Adres niedostępny';

Future<String?> lookupTaskAddress(LatLng point) async {
  const endpoint = String.fromEnvironment(
    'TASK_ADDRESS_ENDPOINT',
    defaultValue: 'https://photon.komoot.io/reverse',
  );
  final uri = Uri.parse(endpoint).replace(
    queryParameters: {
      'lat': point.latitude.toString(),
      'lon': point.longitude.toString(),
      'radius': '0.2',
      'limit': '1',
      'layer': ['house', 'street'],
    },
  );
  final response = await http
      .get(uri, headers: {'User-Agent': 'pl.todoapp.wsb_todo_app'})
      .timeout(const Duration(seconds: 5));
  if (response.statusCode != 200) return null;

  final data = jsonDecode(utf8.decode(response.bodyBytes));
  if (data case {'features': [{'properties': final Map properties}, ...]}) {
    String field(String key) => (properties[key] as String?)?.trim() ?? '';
    final street = field('street');
    final streetName = street.isEmpty && field('type') == 'street'
        ? field('name')
        : street;
    if (streetName.isEmpty) return null;

    final city = field('city');
    final address = [
      [
        streetName,
        field('housenumber'),
      ].where((part) => part.isNotEmpty).join(' '),
      [
        field('postcode'),
        city.isEmpty ? field('locality') : city,
      ].where((part) => part.isNotEmpty).join(' '),
      field('country'),
    ].where((part) => part.isNotEmpty).join(', ');
    return address.length <= taskAddressLimit ? address : null;
  }
  return null;
}
