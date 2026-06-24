import 'package:flutter/cupertino.dart';

import '../data/services/report_issue_service.dart';
import '../widgets/brand.dart';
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
                header: Text(widget.pageName),
                children: [
                  CupertinoTextFormFieldRow(
                    controller: _descriptionController,
                    prefix: const Text('Issue'),
                    placeholder: 'What went wrong?',
                    maxLines: 6,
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
