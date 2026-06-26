import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/item_service.dart';
import '../data/services/share_image_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/item_thumbnail.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';

class ShareProfilePage extends StatefulWidget {
  const ShareProfilePage({super.key, required this.userId});

  final String userId;

  @override
  State<ShareProfilePage> createState() => _ShareProfilePageState();
}

class _ShareProfilePageState extends State<ShareProfilePage> {
  bool _isDownloading = false;
  String? _downloadMessage;

  Future<void> _download({
    required String displayName,
    required String link,
    required List<ShareCatalogItem> items,
  }) async {
    setState(() {
      _isDownloading = true;
      _downloadMessage = null;
    });
    try {
      await ShareImageService().downloadProfileSharePng(
        displayName: displayName,
        link: link,
        items: items,
      );
      if (mounted) {
        setState(() => _downloadMessage = 'PNG download started.');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _downloadMessage = 'Download failed: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final link = 'https://kithub.app/u/${widget.userId}';
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        middle: const KithubNavTitle('Share'),
        trailing: ReportIssueButton(
          userId: widget.userId,
          pageName: 'Share Profile',
        ),
      ),
      child: SafeArea(
        child: WebPageContainer(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: UserService().watchUserProfile(widget.userId),
            builder: (context, profileSnapshot) {
              final profile = profileSnapshot.data?.data();
              final displayName =
                  profile?['display_name'] as String? ?? 'Kithub user';
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: ItemService().watchMyItems(widget.userId),
                builder: (context, itemSnapshot) {
                  final items = (itemSnapshot.data?.docs ?? const [])
                      .where((doc) => doc.data()['status'] == 'active')
                      .map((doc) {
                        final data = doc.data();
                        return ShareCatalogItem(
                          title: data['title'] as String? ?? 'Untitled item',
                          imageUrl: data['cover_image_url'] as String?,
                        );
                      })
                      .toList();
                  return ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      _SharePreviewCard(
                        displayName: displayName,
                        email: profile?['email'] as String?,
                        avatarUrl: profile?['avatar_url'] as String?,
                        link: link,
                        items: items,
                      ),
                      const SizedBox(height: 16),
                      CupertinoButton.filled(
                        onPressed: _isDownloading
                            ? null
                            : () => _download(
                                displayName: displayName,
                                link: link,
                                items: items,
                              ),
                        child: _isDownloading
                            ? const CupertinoActivityIndicator(
                                color: CupertinoColors.white,
                              )
                            : const Text('Download PNG'),
                      ),
                      if (_downloadMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _downloadMessage!,
                          textAlign: TextAlign.center,
                          style: KithubUi.detailStyle(context),
                        ),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SharePreviewCard extends StatelessWidget {
  const _SharePreviewCard({
    required this.displayName,
    required this.email,
    required this.avatarUrl,
    required this.link,
    required this.items,
  });

  final String displayName;
  final String? email;
  final String? avatarUrl;
  final String link;
  final List<ShareCatalogItem> items;

  @override
  Widget build(BuildContext context) {
    final previewItems = items.take(6).toList();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: KithubUi.sectionDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const KithubLogo(height: 30),
          const SizedBox(height: 24),
          Row(
            children: [
              ProfileAvatar(imageUrl: avatarUrl, size: 54),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayName, style: KithubUi.titleStyle(context)),
                    if (email != null)
                      Text(email!, style: KithubUi.detailStyle(context)),
                  ],
                ),
              ),
              const Icon(CupertinoIcons.qrcode, size: 30),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            '${items.length} active item(s)',
            style: KithubUi.bodyStyle(
              context,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          if (previewItems.isEmpty)
            Text('No active items yet', style: KithubUi.detailStyle(context))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final title in previewItems)
                  Container(
                    width: 150,
                    padding: const EdgeInsets.all(8),
                    decoration: KithubUi.softPanelDecoration(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ItemThumbnail(imageUrl: title.imageUrl, size: 64),
                        const SizedBox(height: 8),
                        Text(
                          title.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: KithubUi.detailStyle(context),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 18),
          Text(link, style: KithubUi.detailStyle(context)),
        ],
      ),
    );
  }
}
