# Debugging a Flutter Web Logo That Disappeared on Firebase Hosting

I ran into a surprisingly slippery Flutter Web issue while building Kithub: the logo worked locally, deployed successfully to Firebase Hosting, the asset file existed online, but the logo itself did not render in the app.

This is the kind of bug that looks like a cache issue for far too long.

<!-- screenshot: local version showing logo correctly -->

<!-- screenshot: Firebase Hosting version missing the logo -->

## The Setup

Kithub is a Flutter Web app deployed to Firebase Hosting. The logo assets live inside the Flutter asset bundle:

```yaml
flutter:
  assets:
    - assets/logo/
    - assets/logo/web/
```

The files I wanted to render were:

```text
assets/logo/web/kithub_ico.png
assets/logo/web/kithub_cap.png
```

The app originally used Flutter image widgets to render them. Locally, everything looked correct:

```sh
flutter run -d chrome --dart-define=MAPBOX_ACCESS_TOKEN=...
```

But after deployment:

```sh
flutter build web --pwa-strategy=none --dart-define=MAPBOX_ACCESS_TOKEN=...
firebase deploy --only hosting
```

the same logo disappeared on:

```text
https://kithub-69439.web.app
```

## Step 1: Prove It Was Not a Missing File

The first instinct was to suspect Firebase Hosting or asset paths.

Flutter Web serves bundled assets with an extra `/assets/` prefix. So this source file:

```text
assets/logo/web/kithub_ico.png
```

is served on Firebase Hosting as:

```text
/assets/assets/logo/web/kithub_ico.png
```

I checked the deployed file directly:

```sh
curl -I https://kithub-69439.web.app/assets/assets/logo/web/kithub_ico.png
```

The response was `200 OK`, with the correct content length and `image/png` content type.

That told me something important:

The file was deployed. The URL was correct. Firebase was not the root problem.

<!-- screenshot: curl or browser direct asset URL -->

## Step 2: Prove the Flutter Bundle Could Read It

Next, I needed to know whether Flutter itself could load the asset from its bundle.

I temporarily changed the logo widget to load bytes with `rootBundle.load()` and show different visual states:

- Yellow: still loading
- Red: asset load failed
- Green: asset bytes loaded successfully

The diagnostic code looked like this conceptually:

```dart
Future<Uint8List> loadLogo(String assetKey) async {
  final data = await rootBundle.load(assetKey);
  return data.buffer.asUint8List(
    data.offsetInBytes,
    data.lengthInBytes,
  );
}
```

Then I rendered a diagnostic badge:

```dart
if (snapshot.connectionState != ConnectionState.done) {
  return DiagnosticBadge(color: CupertinoColors.systemYellow);
}

if (snapshot.hasError || snapshot.data == null) {
  return DiagnosticBadge(color: CupertinoColors.systemRed);
}

return DiagnosticBadge(
  color: CupertinoColors.systemGreen,
  text: 'loaded ${snapshot.data!.length} bytes',
);
```

On Firebase Hosting, I saw yellow for a moment and then green.

That was the turning point.

Flutter could read the asset bytes from the deployed bundle. The asset was not missing. The loading layer was not failing. The problem was specifically in how the image was being painted.

<!-- screenshot: yellow/green diagnostic state -->

## Step 3: Avoid Fallbacks That Hide the Real Problem

One mistake I made earlier was using fallbacks: a cube icon, a text logo, or a placeholder.

Fallbacks are useful for production polish, but bad for debugging. They make the UI look less broken while hiding the exact failure.

For this issue, I removed visual fallbacks and made failures explicit:

```dart
errorBuilder: (_, error, _) {
  return SizedBox(width: width, height: height);
}
```

In the final production version, failed logos return an empty same-size box. During debugging, they showed colored states.

That kept the layout stable without showing the wrong brand.

## Step 4: Use a Web-Native Image Renderer for the Logo

Since Flutter could load the bytes but the PNG still did not paint reliably on Firebase Hosting, I moved only the logo rendering path to a browser-native `<img>`.

The important part is that I did not change Firebase, Firestore, Auth, Hosting config, or the favicon. I only changed app-internal logo rendering.

I created a small platform-specific renderer.

For non-web platforms:

```dart
// lib/widgets/logo_native_image_stub.dart
import 'package:flutter/widgets.dart';

Widget buildNativeLogoImage({
  required String assetKey,
  required double width,
  required double height,
}) {
  return SizedBox(width: width, height: height);
}
```

For Flutter Web:

```dart
// lib/widgets/logo_native_image_web.dart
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
```

Then the shared logo widget uses conditional imports:

```dart
import 'logo_native_image_stub.dart'
    if (dart.library.js_interop) 'logo_native_image_web.dart';
```

And renders the fixed assets:

```dart
class KithubLogoImage extends StatelessWidget {
  const KithubLogoImage({
    super.key,
    this.variant = KithubLogoVariant.icon,
    this.height = 28,
  });

  final KithubLogoVariant variant;
  final double height;

  String get _assetKey {
    return switch (variant) {
      KithubLogoVariant.full => 'assets/logo/web/kithub_ico.png',
      KithubLogoVariant.word => 'assets/logo/web/kithub_cap.png',
      KithubLogoVariant.icon => 'assets/logo/web/kithub_ico.png',
    };
  }

  double get _width => switch (variant) {
        KithubLogoVariant.full => height,
        KithubLogoVariant.icon => height,
        KithubLogoVariant.word => height * 3.34,
      };

  @override
  Widget build(BuildContext context) {
    return buildNativeLogoImage(
      assetKey: _assetKey,
      width: _width,
      height: height,
    );
  }
}
```

Because this uses `package:web`, I also added it as a direct dependency:

```yaml
dependencies:
  web: ^1.1.1
```

## Step 5: Verify the Deployment

After the fix:

```sh
dart format lib/widgets/brand.dart lib/widgets/logo_native_image_stub.dart lib/widgets/logo_native_image_web.dart
flutter analyze
flutter build web --pwa-strategy=none --dart-define=MAPBOX_ACCESS_TOKEN=...
firebase deploy --only hosting
```

I checked the deployed bundle:

```sh
curl -I https://kithub-69439.web.app/main.dart.js
```

And checked that the logo asset still existed:

```sh
curl -I https://kithub-69439.web.app/assets/assets/logo/web/kithub_ico.png
curl -I https://kithub-69439.web.app/assets/assets/logo/web/kithub_cap.png
```

The logo finally rendered correctly on Firebase Hosting.

<!-- screenshot: final deployed app with correct logo -->

## Logo Export Rules

The final lesson was not only about code. Asset format matters too.

The logo files that worked consistently were:

```text
assets/logo/web/kithub_ico.png
assets/logo/web/kithub_cap.png
```

Recommended PNG properties:

- Transparent PNG
- RGBA
- Non-interlaced
- Avoid indexed color
- Avoid CMYK export
- Avoid heavy embedded color profiles
- Keep filenames and paths exactly the same

The current app expects:

```text
assets/logo/web/kithub_ico.png      256 x 256
assets/logo/web/kithub_cap.png      600 x 180
```

## What I Would Do Earlier Next Time

If I hit this again, I would debug in this order:

1. Open the deployed asset URL directly.
2. Check `AssetManifest.json`.
3. Use `rootBundle.load()` to prove Flutter can read the bytes.
4. Remove all visual fallbacks during debugging.
5. Test browser-native `<img>` rendering.
6. Only then touch deployment or cache settings.

This order avoids chasing ghosts in Firebase Hosting when the actual problem is lower down in the rendering path.

## Takeaway

The bug looked like a deployment issue because it only appeared after deploying to Firebase Hosting.

But the real answer was more specific:

The PNG was deployed. Flutter could load it. The URL was valid. The failure was in image rendering, so the clean fix was to render this small set of logo assets through a web-native image element.

Not every Flutter Web image needs this treatment. But for brand-critical assets like logos, a tiny platform-specific renderer can be worth it.
