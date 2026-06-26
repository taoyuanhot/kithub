import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/report_issue_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/kithub_text_area.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/web_page_container.dart';

class ReportIssuePage extends StatefulWidget {
  const ReportIssuePage({
    super.key,
    required this.userId,
    required this.pageName,
    this.contextData,
  });

  final String userId;
  final String pageName;
  final Map<String, dynamic>? contextData;

  @override
  State<ReportIssuePage> createState() => _ReportIssuePageState();
}

class _ReportIssuePageState extends State<ReportIssuePage> {
  final _service = ReportIssueService();
  final _descriptionController = TextEditingController();
  bool _isSaving = false;
  String? _message;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      await _service.createReport(
        userId: widget.userId,
        pageName: widget.pageName,
        description: _descriptionController.text,
        contextData: widget.contextData,
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      setState(() => _message = '$error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        middle: KithubNavTitle('Report Issue'),
      ),
      child: SafeArea(
        child: WebPageContainer(
          child: ListView(
            children: [
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: UserService().watchUserProfile(widget.userId),
                builder: (context, snapshot) {
                  final profile = snapshot.data?.data();
                  final displayName =
                      profile?['display_name'] as String? ?? 'Unknown user';
                  final email = profile?['email'] as String? ?? 'No email';
                  return CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor: CupertinoColors.transparent,
                    decoration: KithubUi.sectionDecoration(context),
                    header: const Text('Reporter'),
                    children: [
                      CupertinoListTile(
                        leading: ProfileAvatar(
                          imageUrl: profile?['avatar_url'] as String?,
                        ),
                        title: Text(displayName),
                        subtitle: Text('$email · ${widget.userId}'),
                      ),
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.doc_text),
                        title: Text(widget.pageName),
                        subtitle: const Text('Current page'),
                      ),
                    ],
                  );
                },
              ),
              CupertinoFormSection.insetGrouped(
                margin: KithubUi.sectionMargin,
                backgroundColor: CupertinoColors.transparent,
                decoration: KithubUi.sectionDecoration(context),
                header: Text(
                  widget.pageName,
                  style: KithubUi.titleStyle(context),
                ),
                children: [
                  KithubTextAreaRow(
                    controller: _descriptionController,
                    label: 'Issue',
                    placeholder: 'What went wrong?',
                    maxLines: 6,
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
              CupertinoButton.filled(
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const CupertinoActivityIndicator(
                        color: CupertinoColors.white,
                      )
                    : const Text('Submit Report'),
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(_message!, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
