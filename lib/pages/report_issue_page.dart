import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../app/app_version.dart';
import '../data/services/image_upload_service.dart';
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
  final _uploadService = ImageUploadService();
  final _descriptionController = TextEditingController();
  List<LocalImage> _selectedImages = const [];
  bool _isSaving = false;
  String? _message;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final images = await _uploadService.pickLocalImages();
      if (images.isNotEmpty) {
        setState(() => _selectedImages = [..._selectedImages, ...images]);
      }
    } catch (error) {
      setState(() => _message = '$error');
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages = [
        for (var i = 0; i < _selectedImages.length; i += 1)
          if (i != index) _selectedImages[i],
      ];
    });
  }

  Future<void> _submit() async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      final reportId = _service.newReportId();
      final attachments = <Map<String, dynamic>>[];
      for (var index = 0; index < _selectedImages.length; index += 1) {
        final image = _selectedImages[index];
        final uploaded = await _uploadService.uploadReportAttachment(
          image: image,
          reporterUserId: widget.userId,
          reportId: reportId,
        );
        attachments.add({
          'url': uploaded.url,
          'storage_path': uploaded.storagePath,
          'file_name': image.name,
          'sort_order': index,
        });
      }
      await _service.createReport(
        reportId: reportId,
        userId: widget.userId,
        pageName: widget.pageName,
        description: _descriptionController.text,
        attachments: attachments,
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
        middle: KithubNavTitle('Report Issues'),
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
                      const CupertinoListTile(
                        leading: Icon(CupertinoIcons.info_circle),
                        title: Text(AppVersion.label),
                        subtitle: Text('Web version'),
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
              CupertinoListSection.insetGrouped(
                margin: KithubUi.sectionMargin,
                backgroundColor: CupertinoColors.transparent,
                decoration: KithubUi.sectionDecoration(context),
                header: const Text('Photos'),
                children: [
                  CupertinoListTile(
                    leading: const Icon(CupertinoIcons.photo_on_rectangle),
                    title: const Text('Add Photos'),
                    subtitle: Text(
                      _selectedImages.isEmpty
                          ? 'Optional screenshots or photos'
                          : '${_selectedImages.length} photo(s) selected',
                    ),
                    trailing: const CupertinoListTileChevron(),
                    onTap: _isSaving ? null : _pickImages,
                  ),
                  for (
                    var index = 0;
                    index < _selectedImages.length;
                    index += 1
                  )
                    CupertinoListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          _selectedImages[index].previewUrl,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, __, ___) =>
                              const SizedBox(width: 44, height: 44),
                        ),
                      ),
                      title: Text(_selectedImages[index].name),
                      subtitle: const Text('Will be attached to this report'),
                      trailing: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: _isSaving ? null : () => _removeImage(index),
                        child: const Icon(
                          CupertinoIcons.trash,
                          color: CupertinoColors.systemRed,
                        ),
                      ),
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
