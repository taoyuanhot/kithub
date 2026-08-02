// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;

import 'package:firebase_storage/firebase_storage.dart';

class UploadedImage {
  const UploadedImage({required this.url, required this.storagePath});

  final String url;
  final String storagePath;
}

class LocalImage {
  const LocalImage({
    required this.name,
    required this.previewUrl,
    required this.file,
  });

  final String name;
  final String previewUrl;
  final html.File file;
}

class ImageUploadService {
  ImageUploadService({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  Future<LocalImage?> pickLocalImage() async {
    final file = await _pickImage();
    if (file == null) {
      return null;
    }
    return LocalImage(
      name: file.name,
      previewUrl: html.Url.createObjectUrl(file),
      file: file,
    );
  }

  Future<List<LocalImage>> pickLocalImages() async {
    final files = await _pickImages(multiple: true);
    return [
      for (final file in files)
        LocalImage(
          name: file.name,
          previewUrl: html.Url.createObjectUrl(file),
          file: file,
        ),
    ];
  }

  Future<UploadedImage> uploadItemImage({
    required LocalImage image,
    required String ownerUserId,
    required String itemId,
  }) {
    final imageId = DateTime.now().microsecondsSinceEpoch.toString();
    final storagePath = 'item_images/$ownerUserId/$itemId/$imageId.jpg';
    return _uploadCompressed(file: image.file, storagePath: storagePath);
  }

  Future<UploadedImage> uploadAvatarImage({
    required LocalImage image,
    required String userId,
  }) {
    final imageId = DateTime.now().microsecondsSinceEpoch.toString();
    final storagePath = 'avatars/$userId/$imageId.jpg';
    return _uploadCompressed(file: image.file, storagePath: storagePath);
  }

  Future<UploadedImage> uploadReportAttachment({
    required LocalImage image,
    required String reporterUserId,
    required String reportId,
  }) {
    final imageId = DateTime.now().microsecondsSinceEpoch.toString();
    final storagePath =
        'report_attachments/$reporterUserId/$reportId/$imageId.jpg';
    return _uploadCompressed(file: image.file, storagePath: storagePath);
  }

  Future<UploadedImage?> pickAndUploadItemImage({
    required String ownerUserId,
    required String itemId,
  }) async {
    final file = await _pickImage();
    if (file == null) {
      return null;
    }

    return uploadItemImage(
      image: LocalImage(
        name: file.name,
        previewUrl: html.Url.createObjectUrl(file),
        file: file,
      ),
      ownerUserId: ownerUserId,
      itemId: itemId,
    );
  }

  Future<UploadedImage?> pickAndUploadAvatar({required String userId}) async {
    final file = await _pickImage();
    if (file == null) {
      return null;
    }

    return uploadAvatarImage(
      image: LocalImage(
        name: file.name,
        previewUrl: html.Url.createObjectUrl(file),
        file: file,
      ),
      userId: userId,
    );
  }

  Future<html.File?> _pickImage() async {
    final files = await _pickImages();
    return files.isEmpty ? null : files.first;
  }

  Future<List<html.File>> _pickImages({bool multiple = false}) async {
    final input = html.FileUploadInputElement()
      ..accept = 'image/*'
      ..multiple = multiple;
    input.click();

    await input.onChange.first;
    return input.files?.toList() ?? const [];
  }

  Future<UploadedImage> _uploadCompressed({
    required html.File file,
    required String storagePath,
  }) async {
    final blob = await _compressImage(file);
    final ref = _storage.ref(storagePath);
    final metadata = SettableMetadata(contentType: 'image/jpeg');

    await ref.putBlob(blob, metadata);
    final url = await ref.getDownloadURL();
    return UploadedImage(url: url, storagePath: storagePath);
  }

  Future<html.Blob> _compressImage(html.File file) async {
    final objectUrl = html.Url.createObjectUrl(file);
    try {
      final image = html.ImageElement(src: objectUrl);
      await image.onLoad.first;

      final sourceWidth = image.naturalWidth;
      final sourceHeight = image.naturalHeight;
      final scale = sourceWidth > sourceHeight
          ? 1200 / sourceWidth
          : 1200 / sourceHeight;
      final targetWidth = scale < 1
          ? (sourceWidth * scale).round()
          : sourceWidth;
      final targetHeight = scale < 1
          ? (sourceHeight * scale).round()
          : sourceHeight;

      final canvas = html.CanvasElement(
        width: targetWidth,
        height: targetHeight,
      );
      canvas.context2D.drawImageScaled(image, 0, 0, targetWidth, targetHeight);

      return canvas.toBlob('image/jpeg', 0.82);
    } finally {
      html.Url.revokeObjectUrl(objectUrl);
    }
  }
}
