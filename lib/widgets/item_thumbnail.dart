import 'package:flutter/cupertino.dart';

class ItemThumbnail extends StatelessWidget {
  const ItemThumbnail({super.key, required this.imageUrl, this.size = 48});

  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: size,
        height: size,
        color: CupertinoColors.systemGrey5.resolveFrom(context),
        child: url == null || url.isEmpty
            ? const Icon(CupertinoIcons.cube_box)
            : Image.network(
                url,
                fit: BoxFit.cover,
                webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                errorBuilder: (_, _, _) => const Icon(CupertinoIcons.cube_box),
              ),
      ),
    );
  }
}
