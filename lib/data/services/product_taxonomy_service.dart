import 'package:flutter/services.dart';

class ProductTaxonomyCategory {
  const ProductTaxonomyCategory({required this.id, required this.path});

  final int id;
  final String path;

  String get label {
    final parts = path.split(' > ');
    return parts.isEmpty ? path : parts.last;
  }
}

class ProductTaxonomyService {
  ProductTaxonomyService({AssetBundle? bundle}) : _bundle = bundle;

  final AssetBundle? _bundle;
  List<ProductTaxonomyCategory>? _cache;

  Future<List<ProductTaxonomyCategory>> load() async {
    final cached = _cache;
    if (cached != null) {
      return cached;
    }

    final text = await (_bundle ?? rootBundle).loadString(
      'assets/taxonomy/google_product_taxonomy.en-US.txt',
    );
    final categories = <ProductTaxonomyCategory>[];
    for (final rawLine in text.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) {
        continue;
      }
      final separator = line.indexOf(' - ');
      if (separator <= 0) {
        continue;
      }
      final id = int.tryParse(line.substring(0, separator));
      if (id == null) {
        continue;
      }
      categories.add(
        ProductTaxonomyCategory(
          id: id,
          path: line.substring(separator + 3).trim(),
        ),
      );
    }
    _cache = categories;
    return categories;
  }

  Future<List<ProductTaxonomyCategory>> search(String query) async {
    final normalized = query.trim().toLowerCase();
    final categories = await load();
    if (normalized.isEmpty) {
      return categories.take(25).toList();
    }
    return categories
        .where((category) => category.path.toLowerCase().contains(normalized))
        .take(50)
        .toList();
  }
}
