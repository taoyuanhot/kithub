// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;
import 'dart:math' as math;

class ShareImageService {
  Future<void> downloadProfileSharePng({
    required String displayName,
    required String link,
    required List<String> itemTitles,
  }) async {
    final canvas = html.CanvasElement(width: 1200, height: 1600);
    final ctx = canvas.context2D;
    final gradient = ctx.createLinearGradient(0, 0, 1200, 1600);
    gradient
      ..addColorStop(0, '#eaf4ff')
      ..addColorStop(0.48, '#ffffff')
      ..addColorStop(1, '#f4f1ff');
    ctx
      ..fillStyle = gradient
      ..fillRect(0, 0, 1200, 1600)
      ..fillStyle = 'rgba(255,255,255,0.78)'
      ..fillRect(60, 60, 1080, 1480)
      ..strokeStyle = 'rgba(28,80,160,0.16)'
      ..lineWidth = 3
      ..strokeRect(60, 60, 1080, 1480);

    final logo = await _loadImage(
      '/assets/assets/logo/web/kithub_ico_full.png',
    );
    if (logo != null) {
      ctx.drawImageScaled(logo, 80, 82, 230, 58);
    } else {
      ctx
        ..fillStyle = '#0a84ff'
        ..font = 'bold 42px sans-serif'
        ..fillText('Kithub', 80, 125);
    }

    ctx
      ..fillStyle = '#111111'
      ..font = 'bold 58px sans-serif'
      ..fillText(displayName, 80, 230)
      ..font = '30px sans-serif'
      ..fillStyle = '#444444'
      ..fillText('Borrowable gear from people you trust', 80, 280);

    var y = 380;
    for (final title in itemTitles.take(10)) {
      ctx
        ..fillStyle = 'rgba(255,255,255,0.92)'
        ..fillRect(90, y - 54, 760, 78)
        ..strokeStyle = 'rgba(10,132,255,0.16)'
        ..lineWidth = 2
        ..strokeRect(90, y - 54, 760, 78)
        ..fillStyle = '#111111'
        ..font = '29px sans-serif';
      _fillWrappedText(ctx, title, 125, y - 6, 675, 32, 2);
      y += 94;
    }

    final qrUrl =
        'https://quickchart.io/qr?size=340&margin=2&text=${Uri.encodeComponent(link)}';
    final qr = await _loadImage(qrUrl);
    ctx
      ..fillStyle = '#ffffff'
      ..fillRect(820, 1115, 300, 300);
    if (qr != null) {
      ctx.drawImageScaled(qr, 820, 1115, 300, 300);
    } else {
      _drawFallbackQr(ctx, link, 830, 1125, 280);
    }

    ctx
      ..fillStyle = '#111111'
      ..font = 'bold 28px sans-serif'
      ..fillText('Scan or share this link', 80, 1395)
      ..font = '25px sans-serif'
      ..fillStyle = '#333333'
      ..fillText(link, 80, 1440);

    final blob = await canvas.toBlob('image/png');
    final url = html.Url.createObjectUrl(blob);
    html.AnchorElement(href: url)
      ..download = 'kithub-share.png'
      ..click();
    html.Url.revokeObjectUrl(url);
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
    var hash = seed.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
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
