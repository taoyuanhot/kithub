class UploadedImage {
  const UploadedImage({required this.url, required this.storagePath});

  final String url;
  final String storagePath;
}

class LocalImage {
  const LocalImage({required this.name, required this.previewUrl});

  final String name;
  final String previewUrl;
}

class ImageUploadService {
  Future<LocalImage?> pickLocalImage() {
    throw UnsupportedError('Local image upload is only wired for Web.');
  }

  Future<List<LocalImage>> pickLocalImages() {
    throw UnsupportedError('Local image upload is only wired for Web.');
  }

  Future<UploadedImage> uploadItemImage({
    required LocalImage image,
    required String ownerUserId,
    required String itemId,
  }) {
    throw UnsupportedError('Local image upload is only wired for Web.');
  }

  Future<UploadedImage> uploadAvatarImage({
    required LocalImage image,
    required String userId,
  }) {
    throw UnsupportedError('Local image upload is only wired for Web.');
  }

  Future<UploadedImage> uploadReportAttachment({
    required LocalImage image,
    required String reporterUserId,
    required String reportId,
  }) {
    throw UnsupportedError('Local image upload is only wired for Web.');
  }

  Future<UploadedImage?> pickAndUploadItemImage({
    required String ownerUserId,
    required String itemId,
  }) {
    throw UnsupportedError('Local image upload is only wired for Web.');
  }

  Future<UploadedImage?> pickAndUploadAvatar({required String userId}) {
    throw UnsupportedError('Local image upload is only wired for Web.');
  }
}
