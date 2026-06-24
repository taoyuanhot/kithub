class ShareImageService {
  Future<void> downloadProfileSharePng({
    required String displayName,
    required String link,
    required List<String> itemTitles,
  }) {
    throw UnsupportedError('Share PNG export is only wired for Web.');
  }
}
