// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;
import 'dart:math' as math;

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
  }) async {
    final canvas = html.CanvasElement(width: 1200, height: 1600);
    final ctx = canvas.context2D;
    final itemImages = <String, html.ImageElement?>{};
    for (final item in items.take(8)) {
      final url = item.imageUrl?.trim();
      if (url != null && url.isNotEmpty) {
        itemImages[item.title] = await _loadImage(url);
      }
    }

    if (items.length == 1) {
      await _drawSingleItemCatalog(
        ctx: ctx,
        displayName: displayName,
        link: link,
        item: items.first,
        image: itemImages[items.first.title],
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
    try {
      blob = await canvas.toBlob('image/png');
    } catch (error) {
      throw StateError(
        'Browser blocked PNG export after drawing item photos. '
        'Firebase Storage CORS may need to allow this web domain. $error',
      );
    }
    final url = html.Url.createObjectUrl(blob);
    html.AnchorElement(href: url)
      ..download = 'kithub-catalog.png'
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  Future<void> _drawMultiItemCatalog({
    required html.CanvasRenderingContext2D ctx,
    required String displayName,
    required String link,
    required List<ShareCatalogItem> items,
    required Map<String, html.ImageElement?> itemImages,
  }) async {
    _paintBackground(ctx);
    _roundedRect(ctx, 72, 72, 1056, 1456, 34);
    ctx
      ..fillStyle = '#ffffff'
      ..fill()
      ..strokeStyle = '#d7e9ff'
      ..lineWidth = 3
      ..stroke();

    await _drawBrand(ctx, 108, 112, 54);
    ctx
      ..fillStyle = '#111111'
      ..font = 'bold 42px sans-serif'
      ..fillText('GEAR CATALOG', 108, 245)
      ..font = '28px sans-serif'
      ..fillStyle = '#3d3d3d'
      ..fillText('Curated from $displayName', 108, 288);

    final heroItems = items.take(3).toList();
    if (heroItems.isNotEmpty) {
      _drawPhotoTile(ctx, 108, 342, 520, 360, heroItems.first, itemImages);
    }
    if (heroItems.length > 1) {
      _drawPhotoTile(ctx, 650, 342, 370, 168, heroItems[1], itemImages);
    }
    if (heroItems.length > 2) {
      _drawPhotoTile(ctx, 650, 534, 370, 168, heroItems[2], itemImages);
    }

    _roundedRect(ctx, 108, 746, 1012, 520, 28);
    ctx
      ..fillStyle = '#f5f7fb'
      ..fill()
      ..strokeStyle = '#e0ebf7'
      ..lineWidth = 2
      ..stroke();
    ctx
      ..fillStyle = '#111111'
      ..font = 'bold 34px sans-serif'
      ..fillText('${items.length} borrowable item(s)', 148, 808);

    final catalogItems = items.take(6).toList();
    for (var i = 0; i < catalogItems.length; i++) {
      final col = i % 2;
      final row = i ~/ 2;
      final x = 148 + col * 486;
      final y = 852 + row * 122;
      _drawCatalogRow(ctx, x, y, 430, 92, catalogItems[i], itemImages);
    }
    if (items.length > 6) {
      ctx
        ..fillStyle = '#0a84ff'
        ..font = 'bold 26px sans-serif'
        ..fillText('+ ${items.length - 6} more items', 148, 1238);
    }

    await _drawQrFooter(ctx, link, y: 1320);
  }

  Future<void> _drawSingleItemCatalog({
    required html.CanvasRenderingContext2D ctx,
    required String displayName,
    required String link,
    required ShareCatalogItem item,
    required html.ImageElement? image,
  }) async {
    _paintBackground(ctx);
    _roundedRect(ctx, 72, 72, 1056, 1456, 34);
    ctx
      ..fillStyle = '#ffffff'
      ..fill()
      ..strokeStyle = '#d7e9ff'
      ..lineWidth = 3
      ..stroke();

    await _drawBrand(ctx, 108, 112, 54);

    _roundedRect(ctx, 108, 214, 984, 780, 34);
    ctx
      ..fillStyle = '#eff6ff'
      ..fill();
    if (image != null) {
      _clipRounded(ctx, 108, 214, 984, 780, 34, () {
        _drawImageCover(ctx, image, 108, 214, 984, 780);
      });
    } else {
      _drawProductPlaceholder(ctx, 108, 214, 984, 780);
    }

    _roundedRect(ctx, 134, 780, 932, 180, 28);
    ctx
      ..fillStyle = 'rgba(0,0,0,0.74)'
      ..fill()
      ..fillStyle = '#ffffff'
      ..font = 'bold 56px sans-serif';
    _fillWrappedText(ctx, item.title, 170, 850, 850, 62, 2);
    ctx
      ..font = '28px sans-serif'
      ..fillStyle = 'rgba(255,255,255,0.84)'
      ..fillText('Shared by $displayName', 170, 930);

    ctx
      ..fillStyle = '#111111'
      ..font = 'bold 42px sans-serif'
      ..fillText('Borrow this gear', 108, 1084)
      ..font = '28px sans-serif'
      ..fillStyle = '#3d3d3d'
      ..fillText('Scan the code to open this KitHub list.', 108, 1128);

    await _drawQrFooter(ctx, link, y: 1194);
  }

  void _paintBackground(html.CanvasRenderingContext2D ctx) {
    final gradient = ctx.createLinearGradient(0, 0, 1200, 1600);
    gradient
      ..addColorStop(0, '#f4fbff')
      ..addColorStop(0.5, '#ffffff')
      ..addColorStop(1, '#edf5ff');
    ctx
      ..fillStyle = gradient
      ..fillRect(0, 0, 1200, 1600)
      ..fillStyle = '#0a84ff'
      ..fillRect(0, 0, 1200, 18)
      ..fillStyle = '#111111'
      ..fillRect(0, 18, 1200, 6);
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
    } else {
      ctx
        ..fillStyle = '#111111'
        ..font = 'bold 42px sans-serif'
        ..fillText('KitHub', x + iconSize + 18, y + 44);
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
      ..font = 'bold 32px sans-serif'
      ..fillText('Scan to borrow on KitHub', 148, y + 60)
      ..font = '23px sans-serif'
      ..fillStyle = 'rgba(255,255,255,0.78)';
    _fillWrappedText(ctx, link, 148, y + 104, 700, 28, 1);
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
    _roundedRect(ctx, x, y, width, height, 26);
    ctx
      ..fillStyle = '#eaf3ff'
      ..fill();
    final image = itemImages[item.title];
    if (image != null) {
      _clipRounded(ctx, x, y, width, height, 26, () {
        _drawImageCover(ctx, image, x, y, width, height);
      });
    } else {
      _drawProductPlaceholder(ctx, x, y, width, height);
    }

    _roundedRect(ctx, x + 18, y + height - 86, width - 36, 58, 16);
    ctx
      ..fillStyle = 'rgba(0,0,0,0.68)'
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
    _roundedRect(ctx, x, y, width, height, 18);
    ctx
      ..fillStyle = '#ffffff'
      ..fill()
      ..strokeStyle = '#e2edf9'
      ..lineWidth = 2
      ..stroke();
    final image = itemImages[item.title];
    _roundedRect(ctx, x + 14, y + 14, 64, 64, 14);
    ctx
      ..fillStyle = '#eaf3ff'
      ..fill();
    if (image != null) {
      _clipRounded(ctx, x + 14, y + 14, 64, 64, 14, () {
        _drawImageCover(ctx, image, x + 14, y + 14, 64, 64);
      });
    } else {
      _drawProductPlaceholder(ctx, x + 14, y + 14, 64, 64);
    }
    ctx
      ..fillStyle = '#111111'
      ..font = 'bold 23px sans-serif';
    _fillWrappedText(ctx, item.title, x + 96, y + 42, width - 120, 27, 2);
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
    ctx
      ..fillStyle = '#eaf3ff'
      ..fillRect(x, y, width, height)
      ..strokeStyle = 'rgba(10,132,255,0.18)'
      ..lineWidth = 5
      ..strokeRect(x + 18, y + 18, width - 36, height - 36)
      ..fillStyle = '#0a84ff'
      ..font = 'bold ${math.min(width, height) * 0.18}px sans-serif'
      ..fillText('KitHub', x + width * 0.18, y + height * 0.54);
  }

  Future<html.ImageElement?> _loadImage(String src) async {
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
