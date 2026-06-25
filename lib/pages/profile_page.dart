import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';
import 'address_book_page.dart';
import 'edit_profile_page.dart';
import 'share_profile_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.userId});

  final String userId;

  Future<void> _signOut() {
    return FirebaseAuth.instance.signOut();
  }

  void _openEditProfile(BuildContext context) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(builder: (_) => EditProfilePage(userId: userId)),
    );
  }

  void _openAddresses(BuildContext context) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(builder: (_) => AddressBookPage(userId: userId)),
    );
  }

  void _openShare(BuildContext context) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => ShareProfilePage(userId: userId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: const KithubNavBrand(),
        middle: const KithubNavTitle('Profile'),
        trailing: ReportIssueButton(userId: userId, pageName: 'Profile'),
      ),
      child: SafeArea(
        child: WebPageContainer(
          child: ListView(
            children: [
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: UserService().watchUserProfile(userId),
                builder: (context, snapshot) {
                  final profile = snapshot.data?.data();
                  return CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor:
                        CupertinoColors.secondarySystemGroupedBackground,
                    decoration: KithubUi.sectionDecoration(context),
                    header: Text(
                      'Account',
                      style: KithubUi.titleStyle(context),
                    ),
                    children: [
                      CupertinoListTile(
                        leading: _ProfileAvatar(
                          url: profile?['avatar_url'] as String?,
                        ),
                        title: Text(
                          profile?['display_name'] as String? ??
                              'Signed in user',
                        ),
                        subtitle: Text(profile?['email'] as String? ?? userId),
                        trailing: const Icon(CupertinoIcons.chevron_forward),
                        onTap: () => _openEditProfile(context),
                      ),
                      if ((profile?['bio'] as String?)?.isNotEmpty == true)
                        CupertinoListTile(
                          title: const Text('Bio'),
                          subtitle: Text(profile!['bio'] as String),
                        ),
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.pencil),
                        title: const Text('Edit Profile'),
                        trailing: const Icon(CupertinoIcons.chevron_forward),
                        onTap: () => _openEditProfile(context),
                      ),
                    ],
                  );
                },
              ),
              CupertinoListSection.insetGrouped(
                margin: KithubUi.sectionMargin,
                backgroundColor:
                    CupertinoColors.secondarySystemGroupedBackground,
                decoration: KithubUi.sectionDecoration(context),
                header: Text('Settings', style: KithubUi.titleStyle(context)),
                children: [
                  CupertinoListTile(
                    leading: const Icon(CupertinoIcons.location),
                    title: const Text('Manage Addresses'),
                    subtitle: const Text('Saved pickup locations for items'),
                    trailing: const Icon(CupertinoIcons.chevron_forward),
                    onTap: () => _openAddresses(context),
                  ),
                  CupertinoListTile(
                    leading: const Icon(CupertinoIcons.share),
                    title: const Text('Share Profile'),
                    subtitle: const Text('Download a PNG with your gear list'),
                    trailing: const Icon(CupertinoIcons.chevron_forward),
                    onTap: () => _openShare(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              CupertinoButton(
                onPressed: _signOut,
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    if (url != null && url!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          url!,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
          errorBuilder: (_, _, _) =>
              const Icon(CupertinoIcons.person_crop_circle),
        ),
      );
    }
    return const Icon(CupertinoIcons.person_crop_circle);
  }
}
