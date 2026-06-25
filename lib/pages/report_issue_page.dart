import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../app/app_version.dart';
import '../data/firestore_collections.dart';
import '../data/services/report_issue_service.dart';
import '../widgets/brand.dart';
import '../widgets/kithub_ui.dart';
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
        middle: KithubNavTitle('Report Issue'),
      ),
      child: SafeArea(
        child: WebPageContainer(
          child: ListView(
            children: [
              CupertinoFormSection.insetGrouped(
                margin: KithubUi.sectionMargin,
                backgroundColor:
                    CupertinoColors.secondarySystemGroupedBackground,
                decoration: KithubUi.sectionDecoration(context),
                header: Text(
                  widget.pageName,
                  style: KithubUi.titleStyle(context),
                ),
                children: [
                  CupertinoTextFormFieldRow(
                    controller: _descriptionController,
                    prefix: const Text('Issue'),
                    placeholder: 'What went wrong?',
                    maxLines: 6,
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
              _ReportPayloadPreview(
                userId: widget.userId,
                pageName: widget.pageName,
                description: _descriptionController.text,
                contextData: widget.contextData,
              ),
              const SizedBox(height: KithubUi.sectionGap),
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

class _ReportPayloadPreview extends StatelessWidget {
  const _ReportPayloadPreview({
    required this.userId,
    required this.pageName,
    required this.description,
    required this.contextData,
  });

  final String userId;
  final String pageName;
  final String description;
  final Map<String, dynamic>? contextData;

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;
    return FutureBuilder<List<DocumentSnapshot<Map<String, dynamic>>>>(
      future: Future.wait([
        firestore.collection(FirestoreCollections.users).doc(userId).get(),
        firestore
            .collection(FirestoreCollections.userProfiles)
            .doc(userId)
            .get(),
      ]),
      builder: (context, snapshot) {
        final userData = snapshot.data?.first.data() ?? const {};
        final profileData = snapshot.data?.last.data() ?? const {};
        final payload = {
          'reporter_user_id': userId,
          'page_name': pageName,
          'app_version': AppVersion.toMap(),
          'description': description.trim(),
          'context_data': contextData ?? const {},
          'user_data': userData,
          'user_profile_data': profileData,
          'status': 'open',
        };

        return CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
          decoration: KithubUi.sectionDecoration(context),
          header: Text('Upload Preview', style: KithubUi.titleStyle(context)),
          children: [
            CupertinoListTile(
              title: const Text('Reporter'),
              subtitle: Text(userId),
            ),
            CupertinoListTile(
              title: const Text('Page'),
              subtitle: Text(pageName),
            ),
            const CupertinoListTile(
              title: Text('App Version'),
              subtitle: Text(AppVersion.label),
            ),
            CupertinoListTile(
              title: const Text('Context'),
              subtitle: Text(_prettyJson(contextData ?? const {})),
            ),
            CupertinoListTile(
              title: const Text('Full payload'),
              subtitle: Text(_prettyJson(payload)),
            ),
          ],
        );
      },
    );
  }

  String _prettyJson(Object value) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(value);
  }
}
