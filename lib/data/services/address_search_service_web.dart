// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:convert';
import 'dart:html' as html;

class AddressSuggestion {
  const AddressSuggestion({
    required this.id,
    required this.name,
    required this.address,
    required this.place,
  });

  final String id;
  final String name;
  final String address;
  final String place;

  String get displayAddress => address.isNotEmpty ? address : place;
}

class AddressSearchResult {
  const AddressSearchResult({
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  final String address;
  final num? latitude;
  final num? longitude;
}

class AddressSearchService {
  AddressSearchService()
    : _sessionToken = DateTime.now().microsecondsSinceEpoch.toString();

  static const _accessToken = String.fromEnvironment('MAPBOX_ACCESS_TOKEN');
  final String _sessionToken;

  bool get isConfigured => _accessToken.trim().isNotEmpty;

  Future<List<AddressSuggestion>> suggest(String query) async {
    final trimmed = query.trim();
    if (!isConfigured || trimmed.length < 3) {
      return const [];
    }

    final uri = Uri.https('api.mapbox.com', '/search/searchbox/v1/suggest', {
      'q': trimmed,
      'limit': '6',
      'language': 'en',
      'country': 'US',
      'types': 'address,poi,street,place,locality,neighborhood',
      'session_token': _sessionToken,
      'access_token': _accessToken,
    });
    final json = await _getJson(uri);
    final rawSuggestions = json['suggestions'] as List<dynamic>? ?? const [];
    return rawSuggestions
        .whereType<Map<String, dynamic>>()
        .map((data) {
          return AddressSuggestion(
            id: data['mapbox_id'] as String? ?? '',
            name: data['name'] as String? ?? 'Address',
            address: data['full_address'] as String? ?? '',
            place: data['place_formatted'] as String? ?? '',
          );
        })
        .where((suggestion) => suggestion.id.isNotEmpty)
        .toList();
  }

  Future<AddressSearchResult?> retrieve(AddressSuggestion suggestion) async {
    if (!isConfigured || suggestion.id.isEmpty) {
      return null;
    }

    final uri = Uri.https(
      'api.mapbox.com',
      '/search/searchbox/v1/retrieve/${Uri.encodeComponent(suggestion.id)}',
      {
        'language': 'en',
        'session_token': _sessionToken,
        'access_token': _accessToken,
      },
    );
    final json = await _getJson(uri);
    final features = json['features'] as List<dynamic>? ?? const [];
    if (features.isEmpty || features.first is! Map<String, dynamic>) {
      return null;
    }

    final feature = features.first as Map<String, dynamic>;
    final geometry = feature['geometry'] as Map<String, dynamic>? ?? const {};
    final coordinates = geometry['coordinates'] as List<dynamic>? ?? const [];
    final properties =
        feature['properties'] as Map<String, dynamic>? ?? const {};
    final lng = coordinates.isNotEmpty ? coordinates[0] as num? : null;
    final lat = coordinates.length > 1 ? coordinates[1] as num? : null;
    final fullAddress =
        properties['full_address'] as String? ?? suggestion.displayAddress;

    return AddressSearchResult(
      address: fullAddress,
      latitude: lat,
      longitude: lng,
    );
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final response = await html.HttpRequest.request(
      uri.toString(),
      method: 'GET',
    );
    final status = response.status ?? 0;
    if (status < 200 || status >= 300) {
      throw StateError('Mapbox search failed with HTTP $status.');
    }
    return jsonDecode(response.responseText ?? '{}') as Map<String, dynamic>;
  }
}
