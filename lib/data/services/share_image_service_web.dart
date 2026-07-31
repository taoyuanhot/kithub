// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;
import 'dart:math' as math;

import 'package:firebase_storage/firebase_storage.dart';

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
  }) async {
    final objectUrls = <String>[];
    final canvas = html.CanvasElement(width: 1200, height: 1600);
    final ctx = canvas.context2D;
    final itemImages = <String, html.ImageElement?>{};
    try {
      final drawableItems = items.take(8).toList();
      final requestedImageCount = drawableItems
          .where((item) => item.imageUrl?.trim().isNotEmpty ?? false)
          .length;
      var loadedImageCount = 0;
      for (var index = 0; index < drawableItems.length; index++) {
        final item = drawableItems[index];
        final url = item.imageUrl?.trim();
        if (url != null && url.isNotEmpty) {
          onProgress?.call(
            'Loading item photos ${index + 1}/${drawableItems.length}...',
          );
          final image = await _loadImage(url, objectUrls);
          if (image != null) {
            loadedImageCount++;
          }
          itemImages[_imageKey(item)] = image;
        }
      }

      if (requestedImageCount > 0 && loadedImageCount == 0) {
        throw StateError(
          'No item photos could be loaded into the PNG. '
          'The app can display the photos, but the browser blocked using them '
          'for canvas export. Check Firebase Storage CORS for this domain.',
        );
      }

      onProgress?.call('Composing catalog PNG...');
      if (items.length == 1) {
        await _drawSingleItemCatalog(
          ctx: ctx,
          displayName: displayName,
          link: link,
          item: items.first,
          image: itemImages[_imageKey(items.first)],
        );
      } else {
        await _drawMultiItemCatalog(
          ctx: ctx,
          displayName: displayName,
          link: link,
          items: items,
          itemImages: itemImages,
        );
      }

      late final html.Blob blob;
      blob = await canvas.toBlob('image/png');
      onProgress?.call('Starting download...');
      final url = html.Url.createObjectUrl(blob);
      html.AnchorElement(href: url)
        ..download = 'kithub-catalog.png'
        ..click();
      html.Url.revokeObjectUrl(url);
    } catch (error) {
      if (error is StateError) {
        rethrow;
      }
      throw StateError('PNG export failed: $error');
    } finally {
      for (final objectUrl in objectUrls) {
        html.Url.revokeObjectUrl(objectUrl);
      }
    }
  }

  Future<void> _drawMultiItemCatalog({
    required html.CanvasRenderingContext2D ctx,
    required String displayName,
    required String link,
    required List<ShareCatalogItem> items,
    required Map<String, html.ImageElement?> itemImages,
  }) async {
    _paintBackground(ctx);
    _drawShadow(ctx, blur: 32, offsetY: 14, color: 'rgba(0,0,0,0.08)');
    _roundedRect(ctx, 70, 64, 1060, 1472, 34);
    ctx
      ..fillStyle = '#ffffff'
      ..fill()
      ..strokeStyle = '#d6d6d2'
      ..lineWidth = 2
      ..stroke();
    _clearShadow(ctx);

    await _drawBrand(ctx, 108, 108, 52);
    ctx
      ..fillStyle = '#8c8c88'
      ..font = '18px sans-serif'
      ..fillText('CURATED LENDING CATALOG', 108, 222)
      ..fillStyle = '#111111'
      ..font = 'bold 62px sans-serif';
    _fillWrappedText(ctx, displayName, 108, 296, 650, 64, 1);
    ctx
      ..fillStyle = '#4e4e4a'
      ..font = '26px sans-serif'
      ..fillText('Borrowable gear from people you trust.', 108, 350);

    _roundedRect(ctx, 800, 142, 256, 92, 24);
    ctx
      ..fillStyle = '#111111'
      ..fill()
      ..fillStyle = '#ffffff'
      ..font = 'bold 40px sans-serif'
      ..fillText('${items.length}', 834, 196)
      ..font = '18px sans-serif'
      ..fillStyle = 'rgba(255,255,255,0.74)'
      ..fillText('active items', 920, 194);

    final heroItems = items.take(3).toList();
    if (heroItems.isNotEmpty) {
      _drawPhotoTile(ctx, 108, 418, 584, 398, heroItems.first, itemImages);
    }
    if (heroItems.length > 1) {
      _drawPhotoTile(ctx, 720, 418, 372, 185, heroItems[1], itemImages);
    }
    if (heroItems.length > 2) {
      _drawPhotoTile(ctx, 720, 631, 372, 185, heroItems[2], itemImages);
    }

    _roundedRect(ctx, 108, 878, 984, 374, 28);
    ctx
      ..fillStyle = '#f3f3f1'
      ..fill()
      ..strokeStyle = '#dededb'
      ..lineWidth = 1.5
      ..stroke();
    ctx
      ..fillStyle = '#111111'
      ..font = 'bold 30px sans-serif'
      ..fillText('Selected gear', 148, 940);

    final catalogItems = items.take(6).toList();
    for (var i = 0; i < catalogItems.length; i++) {
      final col = i % 2;
      final row = i ~/ 2;
      final x = 148 + col * 470;
      final y = 976 + row * 82;
      _drawCatalogRow(ctx, x, y, 422, 62, catalogItems[i], itemImages);
    }
    if (items.length > 6) {
      ctx
        ..fillStyle = '#111111'
        ..font = 'bold 24px sans-serif'
        ..fillText('+ ${items.length - 6} more items available', 148, 1218);
    }

    await _drawQrFooter(ctx, link, y: 1312);
  }

  Future<void> _drawSingleItemCatalog({
    required html.CanvasRenderingContext2D ctx,
    required String displayName,
    required String link,
    required ShareCatalogItem item,
    required html.ImageElement? image,
  }) async {
    _paintBackground(ctx);
    _drawShadow(ctx, blur: 32, offsetY: 14, color: 'rgba(0,0,0,0.08)');
    _roundedRect(ctx, 70, 64, 1060, 1472, 34);
    ctx
      ..fillStyle = '#ffffff'
      ..fill()
      ..strokeStyle = '#d6d6d2'
      ..lineWidth = 2
      ..stroke();
    _clearShadow(ctx);

    await _drawBrand(ctx, 108, 108, 52);

    ctx
      ..fillStyle = '#8c8c88'
      ..font = '18px sans-serif'
      ..fillText('FEATURED BORROWABLE GEAR', 108, 222)
      ..fillStyle = '#111111'
      ..font = 'bold 54px sans-serif';
    _fillWrappedText(ctx, item.title, 108, 292, 790, 60, 2);

    _drawShadow(ctx, blur: 24, offsetY: 10, color: 'rgba(0,0,0,0.12)');
    _roundedRect(ctx, 108, 386, 984, 650, 30);
    ctx
      ..fillStyle = '#f0f0ee'
      ..fill();
    _clearShadow(ctx);
    if (image != null) {
      _clipRounded(ctx, 108, 386, 984, 650, 30, () {
        _drawImageCover(ctx, image, 108, 386, 984, 650);
      });
    } else {
      _drawProductPlaceholder(ctx, 108, 386, 984, 650);
    }

    _roundedRect(ctx, 134, 850, 932, 150, 26);
    ctx
      ..fillStyle = 'rgba(17,17,17,0.84)'
      ..fill()
      ..fillStyle = '#ffffff'
      ..font = 'bold 38px sans-serif';
    _fillWrappedText(ctx, item.title, 170, 918, 820, 42, 1);
    ctx
      ..font = '24px sans-serif'
      ..fillStyle = 'rgba(255,255,255,0.84)'
      ..fillText('Shared by $displayName', 170, 964);

    ctx
      ..fillStyle = '#111111'
      ..font = 'bold 34px sans-serif'
      ..fillText('Open this KitHub listing', 108, 1132)
      ..font = '24px sans-serif'
      ..fillStyle = '#555552'
      ..fillText(
        'Scan the code to request it from someone you trust.',
        108,
        1172,
      );

    await _drawQrFooter(ctx, link, y: 1274);
  }

  void _paintBackground(html.CanvasRenderingContext2D ctx) {
    final gradient = ctx.createLinearGradient(0, 0, 1200, 1600);
    gradient
      ..addColorStop(0, '#fbfbfa')
      ..addColorStop(0.52, '#f6f6f3')
      ..addColorStop(1, '#ffffff');
    ctx
      ..fillStyle = gradient
      ..fillRect(0, 0, 1200, 1600)
      ..fillStyle = '#111111'
      ..fillRect(0, 0, 1200, 14);

    ctx
      ..fillStyle = 'rgba(17,17,17,0.035)'
      ..beginPath()
      ..moveTo(970, 0)
      ..lineTo(1200, 0)
      ..lineTo(1200, 350)
      ..closePath()
      ..fill();
  }

  Future<void> _drawBrand(
    html.CanvasRenderingContext2D ctx,
    num x,
    num y,
    num iconSize,
  ) async {
    final icon = await _loadImage('/assets/assets/logo/web/kithub_ico.png');
    final word = await _loadImage('/assets/assets/logo/web/kithub_cap.png');
    if (icon != null) {
      ctx.drawImageScaled(icon, x, y, iconSize, iconSize);
    }
    if (word != null) {
      ctx.drawImageScaled(word, x + iconSize + 18, y + 9, 166, 40);
    }
  }

  Future<void> _drawQrFooter(
    html.CanvasRenderingContext2D ctx,
    String link, {
    required num y,
  }) async {
    final qrUrl =
        'https://quickchart.io/qr?size=420&margin=2&text=${Uri.encodeComponent(link)}';
    final qr = await _loadImage(qrUrl);

    _roundedRect(ctx, 108, y, 984, 154, 28);
    ctx
      ..fillStyle = '#111111'
      ..fill();
    _roundedRect(ctx, 914, y + 18, 118, 118, 18);
    ctx
      ..fillStyle = '#ffffff'
      ..fill();
    if (qr != null) {
      ctx.drawImageScaled(qr, 922, y + 26, 102, 102);
    } else {
      _drawFallbackQr(ctx, link, 922, y + 26, 102);
    }

    ctx
      ..fillStyle = '#ffffff'
      ..font = 'bold 30px sans-serif'
      ..fillText('Scan to borrow on KitHub', 148, y + 58)
      ..font = '22px sans-serif'
      ..fillStyle = 'rgba(255,255,255,0.78)';
    _fillWrappedText(ctx, link, 148, y + 104, 700, 26, 1);
  }

  void _drawPhotoTile(
    html.CanvasRenderingContext2D ctx,
    num x,
    num y,
    num width,
    num height,
    ShareCatalogItem item,
    Map<String, html.ImageElement?> itemImages,
  ) {
    _drawShadow(ctx, blur: 18, offsetY: 8, color: 'rgba(0,0,0,0.08)');
    _roundedRect(ctx, x, y, width, height, 24);
    ctx
      ..fillStyle = '#eeeeec'
      ..fill()
      ..strokeStyle = '#dededb'
      ..lineWidth = 1.5
      ..stroke();
    _clearShadow(ctx);
    final image = itemImages[_imageKey(item)];
    if (image != null) {
      _clipRounded(ctx, x, y, width, height, 24, () {
        _drawImageCover(ctx, image, x, y, width, height);
      });
    } else {
      _drawProductPlaceholder(ctx, x, y, width, height);
    }

    _roundedRect(ctx, x + 18, y + height - 84, width - 36, 58, 15);
    ctx
      ..fillStyle = 'rgba(17,17,17,0.82)'
      ..fill()
      ..fillStyle = '#ffffff'
      ..font = 'bold 24px sans-serif';
    _fillWrappedText(
      ctx,
      item.title,
      x + 40,
      y + height - 50,
      width - 80,
      26,
      1,
    );
  }

  void _drawCatalogRow(
    html.CanvasRenderingContext2D ctx,
    num x,
    num y,
    num width,
    num height,
    ShareCatalogItem item,
    Map<String, html.ImageElement?> itemImages,
  ) {
    _roundedRect(ctx, x, y, width, height, 16);
    ctx
      ..fillStyle = '#ffffff'
      ..fill()
      ..strokeStyle = '#dededb'
      ..lineWidth = 1.5
      ..stroke();
    final image = itemImages[_imageKey(item)];
    _roundedRect(ctx, x + 10, y + 10, 36, 36, 9);
    ctx
      ..fillStyle = '#eeeeec'
      ..fill();
    if (image != null) {
      _clipRounded(ctx, x + 10, y + 10, 36, 36, 9, () {
        _drawImageCover(ctx, image, x + 10, y + 10, 36, 36);
      });
    } else {
      _drawProductPlaceholder(ctx, x + 10, y + 10, 36, 36);
    }
    ctx
      ..fillStyle = '#111111'
      ..font = 'bold 20px sans-serif';
    _fillWrappedText(ctx, item.title, x + 62, y + 36, width - 82, 23, 1);
  }

  void _drawShadow(
    html.CanvasRenderingContext2D ctx, {
    required num blur,
    required num offsetY,
    required String color,
  }) {
    ctx
      ..shadowColor = color
      ..shadowBlur = blur
      ..shadowOffsetX = 0
      ..shadowOffsetY = offsetY;
  }

  void _clearShadow(html.CanvasRenderingContext2D ctx) {
    ctx
      ..shadowColor = 'rgba(0,0,0,0)'
      ..shadowBlur = 0
      ..shadowOffsetX = 0
      ..shadowOffsetY = 0;
  }

  void _roundedRect(
    html.CanvasRenderingContext2D ctx,
    num x,
    num y,
    num width,
    num height,
    num radius,
  ) {
    ctx
      ..beginPath()
      ..moveTo(x + radius, y)
      ..lineTo(x + width - radius, y)
      ..quadraticCurveTo(x + width, y, x + width, y + radius)
      ..lineTo(x + width, y + height - radius)
      ..quadraticCurveTo(x + width, y + height, x + width - radius, y + height)
      ..lineTo(x + radius, y + height)
      ..quadraticCurveTo(x, y + height, x, y + height - radius)
      ..lineTo(x, y + radius)
      ..quadraticCurveTo(x, y, x + radius, y)
      ..closePath();
  }

  void _clipRounded(
    html.CanvasRenderingContext2D ctx,
    num x,
    num y,
    num width,
    num height,
    num radius,
    void Function() draw,
  ) {
    ctx.save();
    _roundedRect(ctx, x, y, width, height, radius);
    ctx.clip();
    draw();
    ctx.restore();
  }

  void _drawImageCover(
    html.CanvasRenderingContext2D ctx,
    html.ImageElement image,
    num x,
    num y,
    num width,
    num height,
  ) {
    final imageWidth = image.naturalWidth;
    final imageHeight = image.naturalHeight;
    if (imageWidth <= 0 || imageHeight <= 0) {
      return;
    }
    final scale = math.max(width / imageWidth, height / imageHeight);
    final drawWidth = imageWidth * scale;
    final drawHeight = imageHeight * scale;
    final drawX = x + (width - drawWidth) / 2;
    final drawY = y + (height - drawHeight) / 2;
    ctx.drawImageScaled(image, drawX, drawY, drawWidth, drawHeight);
  }

  void _drawProductPlaceholder(
    html.CanvasRenderingContext2D ctx,
    num x,
    num y,
    num width,
    num height,
  ) {
    final fontSize = math.min(width, height) * 0.12;
    ctx
      ..fillStyle = '#ededeb'
      ..fillRect(x, y, width, height)
      ..fillStyle = '#d9d9d5'
      ..beginPath()
      ..arc(x + width * 0.5, y + height * 0.42, fontSize, 0, math.pi * 2)
      ..fill()
      ..fillStyle = '#6f6f6b'
      ..font = 'bold ${fontSize * 0.58}px sans-serif'
      ..textAlign = 'center'
      ..fillText('NO PHOTO', x + width * 0.5, y + height * 0.64)
      ..textAlign = 'start';
  }

  Future<html.ImageElement?> _loadImage(
    String src, [
    List<String>? objectUrls,
  ]) async {
    if (src.contains('firebasestorage.googleapis.com') ||
        src.startsWith('gs://')) {
      final storageImage = await _loadFirebaseStorageImage(src, objectUrls);
      if (storageImage != null) {
        return storageImage;
      }
      final blobImage = await _loadHttpBlobImage(src, objectUrls);
      if (blobImage != null) {
        return blobImage;
      }
    }

    final image = html.ImageElement()
      ..crossOrigin = 'anonymous'
      ..src = src;
    try {
      await image.onLoad.first.timeout(const Duration(seconds: 6));
      return image;
    } catch (_) {
      return null;
    }
  }

  Future<html.ImageElement?> _loadHttpBlobImage(
    String src,
    List<String>? objectUrls,
  ) async {
    try {
      final request = await html.HttpRequest.request(
        src,
        responseType: 'blob',
      ).timeout(const Duration(seconds: 8));
      final response = request.response;
      if (response is! html.Blob) {
        return null;
      }
      final objectUrl = html.Url.createObjectUrl(response);
      objectUrls?.add(objectUrl);
      final image = html.ImageElement()..src = objectUrl;
      await image.onLoad.first.timeout(const Duration(seconds: 6));
      return image;
    } catch (_) {
      return null;
    }
  }

  Future<html.ImageElement?> _loadFirebaseStorageImage(
    String src,
    List<String>? objectUrls,
  ) async {
    try {
      final data = await FirebaseStorage.instance
          .refFromURL(src)
          .getData(8 * 1024 * 1024);
      if (data == null || data.isEmpty) {
        return null;
      }
      final blob = html.Blob([data], 'image/jpeg');
      final objectUrl = html.Url.createObjectUrl(blob);
      objectUrls?.add(objectUrl);
      final image = html.ImageElement()..src = objectUrl;
      await image.onLoad.first.timeout(const Duration(seconds: 6));
      return image;
    } catch (_) {
      return null;
    }
  }

  String _imageKey(ShareCatalogItem item) {
    return '${item.title}\n${item.imageUrl ?? ''}';
  }

  void _fillWrappedText(
    html.CanvasRenderingContext2D ctx,
    String text,
    num x,
    num y,
    num maxWidth,
    num lineHeight,
    int maxLines,
  ) {
    final words = text.split(RegExp(r'\s+'));
    var line = '';
    var lines = 0;
    for (final word in words) {
      final test = line.isEmpty ? word : '$line $word';
      if (ctx.measureText(test).width! > maxWidth && line.isNotEmpty) {
        ctx.fillText(line, x, y + lines * lineHeight);
        lines++;
        line = word;
        if (lines >= maxLines) {
          return;
        }
      } else {
        line = test;
      }
    }
    if (line.isNotEmpty && lines < maxLines) {
      ctx.fillText(line, x, y + lines * lineHeight);
    }
  }

  void _drawFallbackQr(
    html.CanvasRenderingContext2D ctx,
    String seed,
    num x,
    num y,
    num size,
  ) {
    const cells = 29;
    final cell = size / cells;
    ctx
      ..fillStyle = '#ffffff'
      ..fillRect(x, y, size, size)
      ..fillStyle = '#111111';
    void finder(int cx, int cy) {
      ctx
        ..fillRect(x + cx * cell, y + cy * cell, cell * 7, cell * 7)
        ..fillStyle = '#ffffff'
        ..fillRect(x + (cx + 1) * cell, y + (cy + 1) * cell, cell * 5, cell * 5)
        ..fillStyle = '#111111'
        ..fillRect(
          x + (cx + 2) * cell,
          y + (cy + 2) * cell,
          cell * 3,
          cell * 3,
        );
    }

    finder(0, 0);
    finder(22, 0);
    finder(0, 22);
    final hash = seed.codeUnits.fold<int>(
      0,
      (a, b) => (a * 31 + b) & 0x7fffffff,
    );
    final random = math.Random(hash);
    for (var row = 0; row < cells; row++) {
      for (var col = 0; col < cells; col++) {
        final inFinder =
            (col < 8 && row < 8) ||
            (col > 20 && row < 8) ||
            (col < 8 && row > 20);
        if (!inFinder && random.nextBool()) {
          ctx.fillRect(
            x + col * cell,
            y + row * cell,
            cell * 0.88,
            cell * 0.88,
          );
        }
      }
    }
  }
}
