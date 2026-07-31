import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final Set<String> _registeredLogoViewTypes = <String>{};

Widget buildNativeLogoImage({
  required String assetKey,
  required double width,
  required double height,
}) {
  final assetUrl = '/assets/$assetKey';
  final viewType = 'kithub-logo-$assetKey-$width-$height';
  if (_registeredLogoViewTypes.add(viewType)) {
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      return web.HTMLImageElement()
        ..src = assetUrl
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'contain'
        ..style.display = 'block';
    });
  }

  return SizedBox(
    width: width,
    height: height,
    child: HtmlElementView(viewType: viewType),
  );
}
