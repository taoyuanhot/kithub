import 'package:flutter/cupertino.dart';

import '../app/app_version.dart';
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
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.exclamationmark_bubble),
          SizedBox(width: 4),
          Text(
            AppVersion.label,
            style: TextStyle(
              inherit: false,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
              color: CupertinoColors.activeBlue,
            ),
          ),
        ],
      ),
    );
  }
}
