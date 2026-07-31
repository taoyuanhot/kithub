import 'package:flutter/cupertino.dart';

import 'logo_native_image_stub.dart'
    if (dart.library.js_interop) 'logo_native_image_web.dart';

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

  double get _width => _widthForVariant(variant, height);

  @override
  Widget build(BuildContext context) {
    return buildNativeLogoImage(
      assetKey: _assetKey,
      width: _width,
      height: height,
    );
  }

  double _widthForVariant(KithubLogoVariant variant, double height) {
    return switch (variant) {
      KithubLogoVariant.full => height,
      KithubLogoVariant.icon => height,
      KithubLogoVariant.word => height * 3.34,
    };
  }
}

class KithubNavTitle extends StatelessWidget {
  const KithubNavTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        inherit: false,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        color: CupertinoColors.label,
      ),
    );
  }
}

class KithubNavBrand extends StatelessWidget {
  const KithubNavBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 128,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          KithubLogoImage(variant: KithubLogoVariant.icon, height: 24),
          SizedBox(width: 20),
          KithubLogoImage(variant: KithubLogoVariant.word, height: 22),
        ],
      ),
    );
  }
}

class KithubVerticalBrand extends StatelessWidget {
  const KithubVerticalBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        KithubLogoImage(variant: KithubLogoVariant.icon, height: 92),
        SizedBox(height: 18),
        KithubLogoImage(variant: KithubLogoVariant.word, height: 44),
      ],
    );
  }
}

typedef KithubLogo = KithubLogoImage;

enum KithubLogoVariant { full, word, icon }
