import 'package:flutter/cupertino.dart';

import '../widgets/brand.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';
import 'friends_page.dart';
import 'groups_page.dart';

class PeoplePage extends StatelessWidget {
  const PeoplePage({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        leading: const KithubNavBrand(),
        middle: const KithubNavTitle('People'),
        trailing: ReportIssueButton(userId: userId, pageName: 'People'),
      ),
      child: SafeArea(
        child: WebPageContainer(
          child: ListView(
            children: [
              CupertinoListSection.insetGrouped(
                margin: KithubUi.sectionMargin,
                backgroundColor:
                    CupertinoColors.secondarySystemGroupedBackground,
                decoration: KithubUi.sectionDecoration(context),
                header: Text(
                  'Authorization',
                  style: KithubUi.titleStyle(context),
                ),
                children: [
                  CupertinoListTile(
                    leading: const Icon(CupertinoIcons.person_2_square_stack),
                    title: const Text('Friends'),
                    subtitle: const Text(
                      'People you trust and can authorize into groups',
                    ),
                    trailing: const Icon(CupertinoIcons.chevron_forward),
                    onTap: () {
                      Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => FriendsPage(userId: userId),
                        ),
                      );
                    },
                  ),
                  CupertinoListTile(
                    leading: const Icon(CupertinoIcons.person_3),
                    title: const Text('Groups'),
                    subtitle: const Text(
                      'Visibility lists that control who can see gear',
                    ),
                    trailing: const Icon(CupertinoIcons.chevron_forward),
                    onTap: () {
                      Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => GroupsPage(userId: userId),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
