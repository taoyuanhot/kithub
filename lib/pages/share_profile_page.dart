import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/item_service.dart';
import '../data/services/share_image_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';

class ShareProfilePage extends StatelessWidget {
  const ShareProfilePage({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final link = 'https://kithub.app/u/$userId';
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const KithubNavTitle('Share'),
        trailing: ReportIssueButton(userId: userId, pageName: 'Share Profile'),
      ),
      child: SafeArea(
        child: WebPageContainer(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: UserService().watchUserProfile(userId),
            builder: (context, profileSnapshot) {
              final profile = profileSnapshot.data?.data();
              final displayName =
                  profile?['display_name'] as String? ?? 'Kithub user';
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: ItemService().watchMyItems(userId),
                builder: (context, itemSnapshot) {
                  final titles = (itemSnapshot.data?.docs ?? const [])
                      .where((doc) => doc.data()['status'] == 'active')
                      .map(
                        (doc) =>
                            doc.data()['title'] as String? ?? 'Untitled item',
                      )
                      .toList();
                  return ListView(
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: KithubLogo(height: 34),
                        ),
                      ),
                      CupertinoListSection.insetGrouped(
                        header: const Text('Preview'),
                        children: [
                          CupertinoListTile(
                            leading: const Icon(CupertinoIcons.link),
                            title: Text(displayName),
                            subtitle: Text(link),
                          ),
                          CupertinoListTile(
                            leading: const Icon(CupertinoIcons.cube_box),
                            title: Text('${titles.length} active item(s)'),
                            subtitle: Text(titles.take(5).join(', ')),
                          ),
                          CupertinoListTile(
                            leading: const Icon(CupertinoIcons.qrcode),
                            title: const Text('QR and link included'),
                            subtitle: const Text(
                              'PNG export includes the current share link.',
                            ),
                          ),
                        ],
                      ),
                      CupertinoButton.filled(
                        onPressed: () =>
                            ShareImageService().downloadProfileSharePng(
                              displayName: displayName,
                              link: link,
                              itemTitles: titles,
                            ),
                        child: const Text('Download PNG'),
                      ),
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
