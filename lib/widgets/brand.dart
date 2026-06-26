import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

class KithubLogo extends StatelessWidget {
  const KithubLogo({
    super.key,
    this.variant = KithubLogoVariant.full,
    this.height = 28,
  });

  final KithubLogoVariant variant;
  final double height;

  @override
  Widget build(BuildContext context) {
    final asset = switch (variant) {
      KithubLogoVariant.full => 'assets/logo/web/kithub_ico_full.png',
      KithubLogoVariant.word => 'assets/logo/web/kithub_cap.png',
      KithubLogoVariant.icon => 'assets/logo/web/kithub_ico.png',
    };
    if (kIsWeb) {
      return Image.network(
        '/assets/$asset',
        height: height,
        fit: BoxFit.contain,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        errorBuilder: (_, _, _) =>
            _LogoFallback(variant: variant, height: height),
      );
    }
    return Image.asset(asset, height: height, fit: BoxFit.contain);
  }
}

class _LogoFallback extends StatelessWidget {
  const _LogoFallback({required this.variant, required this.height});

  final KithubLogoVariant variant;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (variant == KithubLogoVariant.icon) {
      return Icon(CupertinoIcons.cube_box_fill, size: height);
    }
    return Text(
      'KitHub',
      style: TextStyle(
        inherit: false,
        fontSize: height,
        fontWeight: FontWeight.w800,
        letterSpacing: 0,
        color: CupertinoColors.label,
      ),
    );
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
          KithubLogo(variant: KithubLogoVariant.icon, height: 24),
          SizedBox(width: 20),
          KithubLogo(variant: KithubLogoVariant.word, height: 22),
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
        KithubLogo(variant: KithubLogoVariant.icon, height: 92),
        SizedBox(height: 18),
        KithubLogo(variant: KithubLogoVariant.word, height: 44),
      ],
    );
  }
}

enum KithubLogoVariant { full, word, icon }
