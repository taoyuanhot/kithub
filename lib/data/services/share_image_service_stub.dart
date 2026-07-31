class ShareCatalogItem {
  const ShareCatalogItem({required this.title, this.imageUrl});

  final String title;
  final String? imageUrl;
}

class ShareImageService {
  Future<void> downloadProfileSharePng({
    required String displayName,
    required String link,
    required List<ShareCatalogItem> items,
    void Function(String message)? onProgress,
  }) {
    throw UnsupportedError('Share PNG export is only wired for Web.');
  }
}
