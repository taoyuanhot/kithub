import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/image_upload_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.userId});

  final String userId;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _userService = UserService();
  final _uploadService = ImageUploadService();
  final _displayNameController = TextEditingController();
  final _avatarUrlController = TextEditingController();
  final _bioController = TextEditingController();

  bool _didLoad = false;
  bool _isSaving = false;
  bool _isUploadingAvatar = false;
  String? _message;

  @override
  void dispose() {
    _displayNameController.dispose();
    _avatarUrlController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      await _userService.updateUserProfile(
        userId: widget.userId,
        displayName: _displayNameController.text,
        avatarUrl: _avatarUrlController.text,
        bio: _bioController.text,
      );
      setState(() => _message = 'Profile saved.');
    } catch (error) {
      setState(() => _message = '$error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _uploadAvatar() async {
    setState(() {
      _isUploadingAvatar = true;
      _message = 'Choose a profile photo...';
    });
    try {
      final image = await _uploadService.pickLocalImage();
      if (image == null) {
        setState(() => _message = 'No photo selected.');
        return;
      }
      setState(() => _message = 'Compressing and uploading photo...');
      final uploaded = await _uploadService.uploadAvatarImage(
        image: image,
        userId: widget.userId,
      );
      _avatarUrlController.text = uploaded.url;
      setState(() => _message = 'Saving profile photo...');
      await _userService.updateUserProfile(
        userId: widget.userId,
        displayName: _displayNameController.text,
        avatarUrl: _avatarUrlController.text,
        bio: _bioController.text,
      );
      setState(() => _message = 'Profile photo updated.');
    } catch (error) {
      setState(() => _message = '$error');
    } finally {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const KithubNavTitle('Edit Profile'),
        trailing: ReportIssueButton(
          userId: widget.userId,
          pageName: 'Edit Profile',
        ),
      ),
      child: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _userService.watchUserProfile(widget.userId),
          builder: (context, snapshot) {
            final profile = snapshot.data?.data();
            if (snapshot.hasError) {
              return Center(child: Text('${snapshot.error}'));
            }
            if (!snapshot.hasData || profile == null) {
              return const Center(child: CupertinoActivityIndicator());
            }
            if (!_didLoad) {
              _displayNameController.text =
                  profile['display_name'] as String? ?? '';
              _avatarUrlController.text =
                  profile['avatar_url'] as String? ?? '';
              _bioController.text = profile['bio'] as String? ?? '';
              _didLoad = true;
            }

            return WebPageContainer(
              child: ListView(
                children: [
                  CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor:
                        CupertinoColors.secondarySystemGroupedBackground,
                    decoration: KithubUi.sectionDecoration(context),
                    header: Text(
                      'Current Account',
                      style: KithubUi.titleStyle(context),
                    ),
                    children: [
                      CupertinoListTile(
                        leading: _Avatar(
                          url: _avatarUrlController.text.trim().isNotEmpty
                              ? _avatarUrlController.text
                              : profile['avatar_url'] as String?,
                        ),
                        title: Text(profile['display_name'] as String? ?? ''),
                        subtitle: Text(
                          profile['email'] as String? ?? widget.userId,
                        ),
                      ),
                      CupertinoListTile(
                        leading: _isUploadingAvatar
                            ? const CupertinoActivityIndicator()
                            : const Icon(CupertinoIcons.cloud_upload),
                        title: const Text('Upload Profile Photo'),
                        subtitle: Text(
                          _isUploadingAvatar
                              ? 'Please wait while the image uploads.'
                              : 'Stores a compressed avatar',
                        ),
                        onTap: _isSaving || _isUploadingAvatar
                            ? null
                            : _uploadAvatar,
                      ),
                    ],
                  ),
                  CupertinoFormSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor:
                        CupertinoColors.secondarySystemGroupedBackground,
                    decoration: KithubUi.sectionDecoration(context),
                    header: Text(
                      'Profile',
                      style: KithubUi.titleStyle(context),
                    ),
                    children: [
                      CupertinoTextFormFieldRow(
                        controller: _displayNameController,
                        prefix: const Text('Name'),
                        placeholder: 'Display name',
                      ),
                      CupertinoTextFormFieldRow(
                        controller: _bioController,
                        prefix: const Text('Bio'),
                        placeholder: 'Introduce yourself',
                        maxLines: 4,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  CupertinoButton.filled(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const CupertinoActivityIndicator(
                            color: CupertinoColors.white,
                          )
                        : const Text('Save Profile'),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(_message!, textAlign: TextAlign.center),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.url});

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
