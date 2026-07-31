import 'package:flutter/cupertino.dart';

import 'kithub_ui.dart';

class ItemThumbnail extends StatelessWidget {
  const ItemThumbnail({super.key, required this.imageUrl, this.size = 48});

  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(KithubUi.radius),
      child: Container(
        width: size,
        height: size,
        color: CupertinoColors.systemGrey5.resolveFrom(context),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _ItemPlaceholder(size: size),
            if (url != null && url.isNotEmpty)
              Image.network(
                url,
                fit: BoxFit.cover,
                webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                errorBuilder: (_, _, _) => _ItemPlaceholder(size: size),
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemPlaceholder extends StatelessWidget {
  const _ItemPlaceholder({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        CupertinoIcons.cube_box,
        size: size * 0.34,
        color: CupertinoColors.activeBlue.resolveFrom(context),
      ),
    );
  }
}
