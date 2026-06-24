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
  bool get isConfigured => false;

  Future<List<AddressSuggestion>> suggest(String query) async {
    return const [];
  }

  Future<AddressSearchResult?> retrieve(AddressSuggestion suggestion) async {
    return null;
  }
}
