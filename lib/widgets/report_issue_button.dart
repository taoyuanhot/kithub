import 'package:flutter/cupertino.dart';

import '../pages/report_issue_page.dart';

class ReportIssueButton extends StatelessWidget {
  const ReportIssueButton({
    super.key,
    required this.userId,
    required this.pageName,
    this.contextData,
  });

  final String userId;
  final String pageName;
  final Map<String, dynamic>? contextData;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: () {
        Navigator.of(context).push(
          CupertinoPageRoute<void>(
            builder: (_) => ReportIssuePage(
              userId: userId,
              pageName: pageName,
              contextData: contextData,
            ),
          ),
        );
      },
      child: const Icon(CupertinoIcons.exclamationmark_bubble),
    );
  }
}
