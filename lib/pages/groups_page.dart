import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/friend_service.dart';
import '../data/services/group_service.dart';
import '../data/services/item_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/kithub_text_area.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';

class GroupsPage extends StatefulWidget {
  const GroupsPage({super.key, required this.userId});

  final String userId;

  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> {
  final _groupService = GroupService();
  final _friendService = FriendService();
  final _userService = UserService();
  final _nameController = TextEditingController();
  final _searchController = TextEditingController();

  String? _selectedGroupId;
  bool _isSaving = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    ItemService().refreshVisibilityForOwner(widget.userId);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createGroup() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() {
        _message = 'Group name is required.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _message = null;
    });

    try {
      final groupId = await _groupService.createGroup(
        ownerUserId: widget.userId,
        name: _nameController.text,
      );
      _nameController.clear();
      setState(() {
        _selectedGroupId = groupId;
        _message = 'Group created.';
      });
    } catch (error) {
      setState(() {
        _message = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _showRenameDialog({
    required String groupId,
    required String currentName,
  }) async {
    final controller = TextEditingController(text: currentName);

    await showCupertinoDialog<void>(
      context: context,
      builder: (context) {
        var isSaving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return CupertinoAlertDialog(
              title: const Text('Rename Group'),
              content: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: CupertinoTextField(
                  controller: controller,
                  autofocus: true,
                  placeholder: 'Group name',
                ),
              ),
              actions: [
                CupertinoDialogAction(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                CupertinoDialogAction(
                  onPressed: isSaving
                      ? null
                      : () async {
                          setDialogState(() {
                            isSaving = true;
                          });
                          try {
                            await _groupService.renameGroup(
                              groupId: groupId,
                              name: controller.text,
                            );
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          } catch (error) {
                            setState(() {
                              _message = error.toString();
                            });
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          }
                        },
                  isDefaultAction: true,
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
  }

  Future<void> _confirmDeleteGroup({
    required String groupId,
    required String name,
  }) async {
    await showCupertinoDialog<void>(
      context: context,
      builder: (context) {
        var isDeleting = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return CupertinoAlertDialog(
              title: const Text('Delete Group'),
              content: Text(
                'Delete "$name"? Items already created will stay listed, but this group will be removed from future visibility selection.',
              ),
              actions: [
                CupertinoDialogAction(
                  onPressed: isDeleting
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                CupertinoDialogAction(
                  isDestructiveAction: true,
                  onPressed: isDeleting
                      ? null
                      : () async {
                          setDialogState(() {
                            isDeleting = true;
                          });
                          try {
                            await _groupService.deleteGroup(
                              ownerUserId: widget.userId,
                              groupId: groupId,
                            );
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                            setState(() {
                              if (_selectedGroupId == groupId) {
                                _selectedGroupId = null;
                              }
                              _message = 'Group deleted.';
                            });
                          } catch (error) {
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                            setState(() {
                              _message = error.toString();
                            });
                          }
                        },
                  child: const Text('Delete'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _addMember(String memberUserId) async {
    final groupId = _selectedGroupId;
    if (groupId == null) {
      return;
    }

    try {
      final isFriend = await _friendService.hasActiveFriendship(
        currentUserId: widget.userId,
        friendUserId: memberUserId,
      );
      if (!isFriend) {
        throw StateError('Only accepted friends can be added to a group.');
      }
      await _groupService.addMemberToGroup(
        ownerUserId: widget.userId,
        groupId: groupId,
        memberUserId: memberUserId,
      );
      setState(() {
        _message = 'Member added.';
      });
    } catch (error) {
      setState(() {
        _message = error.toString();
      });
    }
  }

  Future<void> _removeMember(String memberUserId) async {
    final groupId = _selectedGroupId;
    if (groupId == null || memberUserId == widget.userId) {
      return;
    }

    try {
      await _groupService.removeMemberFromGroup(
        groupId: groupId,
        memberUserId: memberUserId,
      );
      setState(() {
        _message = 'Member removed.';
      });
    } catch (error) {
      setState(() {
        _message = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        middle: const KithubNavTitle('Groups'),
        trailing: ReportIssueButton(userId: widget.userId, pageName: 'Groups'),
      ),
      child: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _groupService.watchOwnedGroups(widget.userId),
          builder: (context, snapshot) {
            final groups = snapshot.data?.docs ?? [];
            groups.sort((a, b) {
              final aPublic = a.data()['group_type'] == 'public';
              final bPublic = b.data()['group_type'] == 'public';
              if (aPublic != bPublic) {
                return aPublic ? -1 : 1;
              }
              final aDefault = a.data()['is_default'] == true;
              final bDefault = b.data()['is_default'] == true;
              if (aDefault != bDefault) {
                return aDefault ? -1 : 1;
              }
              final aName = a.data()['name'] as String? ?? '';
              final bName = b.data()['name'] as String? ?? '';
              return aName.compareTo(bName);
            });

            final selectedGroup = groups
                .where((group) => group.id == _selectedGroupId)
                .firstOrNull;

            return WebPageContainer(
              maxWidth: 1180,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final useColumns = constraints.maxWidth >= 900;
                  final groupList = _GroupsColumn(
                    groups: groups,
                    selectedGroupId: _selectedGroupId,
                    isLoading:
                        snapshot.connectionState == ConnectionState.waiting,
                    error: snapshot.error,
                    onSelect: (groupId) {
                      setState(() {
                        _selectedGroupId = groupId;
                        _searchController.clear();
                      });
                    },
                    onRename: _showRenameDialog,
                    onDelete: _confirmDeleteGroup,
                    createGroupForm: _CreateGroupForm(
                      controller: _nameController,
                      isSaving: _isSaving,
                      message: _message,
                      onCreate: _createGroup,
                    ),
                  );

                  final detail = _GroupDetailColumn(
                    userId: widget.userId,
                    selectedGroup: selectedGroup,
                    searchController: _searchController,
                    userService: _userService,
                    groupService: _groupService,
                    friendService: _friendService,
                    onAddMember: _addMember,
                    onRemoveMember: _removeMember,
                  );

                  if (!useColumns) {
                    return ListView(
                      children: [groupList, const SizedBox(height: 16), detail],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: groupList),
                      const SizedBox(width: 18),
                      Expanded(child: detail),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CreateGroupForm extends StatelessWidget {
  const _CreateGroupForm({
    required this.controller,
    required this.isSaving,
    required this.message,
    required this.onCreate,
  });

  final TextEditingController controller;
  final bool isSaving;
  final String? message;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CupertinoFormSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.transparent,
          decoration: KithubUi.sectionDecoration(context),
          header: const Text('Create Group'),
          children: [
            KithubTextFieldRow(
              controller: controller,
              placeholder: 'Neighbors, ski crew, studio...',
              label: 'Name',
              onFieldSubmitted: (_) => isSaving ? null : onCreate(),
            ),
          ],
        ),
        if (message != null) ...[
          const SizedBox(height: 12),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
              color:
                  message!.contains('created') ||
                      message!.contains('added') ||
                      message!.contains('removed') ||
                      message!.contains('deleted')
                  ? CupertinoColors.activeGreen
                  : CupertinoColors.systemRed,
            ),
          ),
        ],
        CupertinoButton.filled(
          onPressed: isSaving ? null : onCreate,
          child: isSaving
              ? const CupertinoActivityIndicator(color: CupertinoColors.white)
              : const Text('Create Group'),
        ),
      ],
    );
  }
}

class _GroupsColumn extends StatelessWidget {
  const _GroupsColumn({
    required this.groups,
    required this.selectedGroupId,
    required this.isLoading,
    required this.error,
    required this.onSelect,
    required this.onRename,
    required this.onDelete,
    required this.createGroupForm,
  });

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> groups;
  final String? selectedGroupId;
  final bool isLoading;
  final Object? error;
  final ValueChanged<String> onSelect;
  final Future<void> Function({
    required String groupId,
    required String currentName,
  })
  onRename;
  final Future<void> Function({required String groupId, required String name})
  onDelete;
  final Widget createGroupForm;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        createGroupForm,
        const SizedBox(height: 16),
        CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.transparent,
          decoration: KithubUi.sectionDecoration(context),
          header: const Text('Owned Groups'),
          children: [
            if (error != null)
              CupertinoListTile(
                leading: const Icon(
                  CupertinoIcons.exclamationmark_triangle,
                  color: CupertinoColors.systemRed,
                ),
                title: const Text('Could not load groups'),
                subtitle: Text(error.toString()),
              ),
            if (isLoading)
              const CupertinoListTile(title: Text('Loading groups...')),
            if (error == null && !isLoading && groups.isEmpty)
              const CupertinoListTile(
                leading: Icon(CupertinoIcons.person_2),
                title: Text('No groups yet'),
                subtitle: Text(
                  'Create a group to share gear with trusted people.',
                ),
              ),
            for (final group in groups)
              _GroupRow(
                group: group,
                isSelected: group.id == selectedGroupId,
                onSelect: onSelect,
                onRename: onRename,
                onDelete: onDelete,
              ),
          ],
        ),
      ],
    );
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.group,
    required this.isSelected,
    required this.onSelect,
    required this.onRename,
    required this.onDelete,
  });

  final QueryDocumentSnapshot<Map<String, dynamic>> group;
  final bool isSelected;
  final ValueChanged<String> onSelect;
  final Future<void> Function({
    required String groupId,
    required String currentName,
  })
  onRename;
  final Future<void> Function({required String groupId, required String name})
  onDelete;

  @override
  Widget build(BuildContext context) {
    final data = group.data();
    final name = data['name'] as String? ?? 'Group';
    final type = data['group_type'] as String? ?? 'custom';
    final isDefault = data['is_default'] == true;
    final isPublic = type == 'public';

    return CupertinoListTile(
      backgroundColor: isSelected
          ? CupertinoColors.systemBlue.withValues(alpha: 0.10)
          : null,
      leading: Icon(
        isDefault ? CupertinoIcons.star_fill : CupertinoIcons.person_2,
        color: isSelected ? CupertinoColors.activeBlue : null,
      ),
      title: Text(name),
      subtitle: Text(type),
      onTap: () => onSelect(group.id),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isPublic) ...[
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => onRename(groupId: group.id, currentName: name),
              child: const Icon(CupertinoIcons.pencil),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => onDelete(groupId: group.id, name: name),
              child: const Icon(
                CupertinoIcons.delete,
                color: CupertinoColors.systemRed,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GroupDetailColumn extends StatefulWidget {
  const _GroupDetailColumn({
    required this.userId,
    required this.selectedGroup,
    required this.searchController,
    required this.userService,
    required this.groupService,
    required this.friendService,
    required this.onAddMember,
    required this.onRemoveMember,
  });

  final String userId;
  final QueryDocumentSnapshot<Map<String, dynamic>>? selectedGroup;
  final TextEditingController searchController;
  final UserService userService;
  final GroupService groupService;
  final FriendService friendService;
  final ValueChanged<String> onAddMember;
  final ValueChanged<String> onRemoveMember;

  @override
  State<_GroupDetailColumn> createState() => _GroupDetailColumnState();
}

class _GroupDetailColumnState extends State<_GroupDetailColumn> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final group = widget.selectedGroup;
    if (group == null) {
      return CupertinoListSection.insetGrouped(
        margin: KithubUi.sectionMargin,
        backgroundColor: CupertinoColors.transparent,
        decoration: KithubUi.sectionDecoration(context),
        header: const Text('Members'),
        children: const [
          CupertinoListTile(
            leading: Icon(CupertinoIcons.person_2),
            title: Text('Select a group'),
            subtitle: Text(
              'Choose a group to search friends and manage members.',
            ),
          ),
        ],
      );
    }

    final groupName = group.data()['name'] as String? ?? 'Group';
    final groupType = group.data()['group_type'] as String? ?? 'custom';

    if (groupType == 'public') {
      return CupertinoListSection.insetGrouped(
        margin: KithubUi.sectionMargin,
        backgroundColor: CupertinoColors.transparent,
        decoration: KithubUi.sectionDecoration(context),
        header: const Text('Public Visibility'),
        children: const [
          CupertinoListTile(
            leading: Icon(CupertinoIcons.globe),
            title: Text('Public items can be discovered by everyone.'),
            subtitle: Text(
              'This group is managed automatically and does not have a member list.',
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: widget.groupService.watchGroupMembers(
            groupId: group.id,
            ownerUserId: widget.userId,
          ),
          builder: (context, snapshot) {
            final members = snapshot.data?.docs ?? [];
            final memberIds = members
                .map((doc) => doc.data()['member_user_id'] as String?)
                .whereType<String>()
                .toSet();

            return Column(
              children: [
                CupertinoListSection.insetGrouped(
                  margin: KithubUi.sectionMargin,
                  backgroundColor: CupertinoColors.transparent,
                  decoration: KithubUi.sectionDecoration(context),
                  header: Text('$groupName Members'),
                  children: [
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const CupertinoListTile(
                        title: Text('Loading members...'),
                      ),
                    if (snapshot.hasError)
                      CupertinoListTile(
                        title: const Text('Could not load members'),
                        subtitle: Text('${snapshot.error}'),
                      ),
                    if (!snapshot.hasError &&
                        snapshot.connectionState != ConnectionState.waiting &&
                        members.isEmpty)
                      const CupertinoListTile(title: Text('No members yet')),
                    for (final member in members)
                      _MemberRow(
                        memberUserId: member.data()['member_user_id'] as String,
                        currentUserId: widget.userId,
                        userService: widget.userService,
                        onRemove: widget.onRemoveMember,
                      ),
                  ],
                ),
                _AvailableFriendsSection(
                  userId: widget.userId,
                  memberIds: memberIds,
                  friendService: widget.friendService,
                  userService: widget.userService,
                  onAdd: widget.onAddMember,
                ),
              ],
            );
          },
        ),
        CupertinoFormSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.transparent,
          decoration: KithubUi.sectionDecoration(context),
          header: const Text('Search Friends'),
          footer: const Text('Only accepted friends can be added to groups.'),
          children: [
            KithubTextFieldRow(
              controller: widget.searchController,
              placeholder: 'Search by name or email',
              label: 'Find',
              onChanged: (value) {
                setState(() {
                  _query = value.trim().toLowerCase();
                });
              },
            ),
          ],
        ),
        if (_query.isNotEmpty)
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: widget.friendService.watchFriendships(widget.userId),
            builder: (context, friendshipSnapshot) {
              final friendIds =
                  friendshipSnapshot.data?.docs
                      .where((doc) => doc.data()['status'] == 'active')
                      .map((doc) {
                        final ids =
                            (doc.data()['user_ids'] as List<dynamic>? ?? [])
                                .whereType<String>()
                                .toList();
                        return ids.firstWhere(
                          (id) => id != widget.userId,
                          orElse: () => '',
                        );
                      })
                      .where((id) => id.isNotEmpty)
                      .toSet() ??
                  <String>{};

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: widget.userService.searchUserProfiles(_query),
                builder: (context, snapshot) {
                  final results =
                      snapshot.data?.docs
                          .where((doc) => friendIds.contains(doc.id))
                          .toList() ??
                      [];
                  final isLoading =
                      friendshipSnapshot.connectionState ==
                          ConnectionState.waiting ||
                      snapshot.connectionState == ConnectionState.waiting;
                  final error = friendshipSnapshot.error ?? snapshot.error;

                  return CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor: CupertinoColors.transparent,
                    decoration: KithubUi.sectionDecoration(context),
                    header: const Text('Results'),
                    children: [
                      if (isLoading)
                        const CupertinoListTile(title: Text('Searching...')),
                      if (error != null)
                        CupertinoListTile(
                          title: const Text('Search failed'),
                          subtitle: Text(error.toString()),
                        ),
                      if (error == null && !isLoading && results.isEmpty)
                        const CupertinoListTile(
                          title: Text('No friends found'),
                          subtitle: Text(
                            'Only accepted friends can be added to groups.',
                          ),
                        ),
                      for (final profile in results)
                        _SearchResultRow(
                          profile: profile,
                          onAdd: widget.onAddMember,
                        ),
                    ],
                  );
                },
              );
            },
          ),
      ],
    );
  }
}

class _AvailableFriendsSection extends StatelessWidget {
  const _AvailableFriendsSection({
    required this.userId,
    required this.memberIds,
    required this.friendService,
    required this.userService,
    required this.onAdd,
  });

  final String userId;
  final Set<String> memberIds;
  final FriendService friendService;
  final UserService userService;
  final ValueChanged<String> onAdd;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: friendService.watchFriendships(userId),
      builder: (context, snapshot) {
        final friendIds =
            snapshot.data?.docs
                .where((doc) => doc.data()['status'] == 'active')
                .map((doc) {
                  final ids = (doc.data()['user_ids'] as List<dynamic>? ?? [])
                      .whereType<String>()
                      .toList();
                  return ids.firstWhere((id) => id != userId, orElse: () => '');
                })
                .where((id) => id.isNotEmpty && !memberIds.contains(id))
                .toList() ??
            [];

        return CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.transparent,
          decoration: KithubUi.sectionDecoration(context),
          header: const Text('Friends Not In This Group'),
          children: [
            if (snapshot.connectionState == ConnectionState.waiting)
              const CupertinoListTile(title: Text('Loading friends...')),
            if (snapshot.hasError)
              CupertinoListTile(
                title: const Text('Could not load friends'),
                subtitle: Text('${snapshot.error}'),
              ),
            if (!snapshot.hasError &&
                snapshot.connectionState != ConnectionState.waiting &&
                friendIds.isEmpty)
              const CupertinoListTile(
                title: Text('No friends to add'),
                subtitle: Text('Add friends first or use search below.'),
              ),
            for (final friendId in friendIds)
              _FriendCandidateRow(
                friendUserId: friendId,
                userService: userService,
                onAdd: onAdd,
              ),
          ],
        );
      },
    );
  }
}

class _FriendCandidateRow extends StatelessWidget {
  const _FriendCandidateRow({
    required this.friendUserId,
    required this.userService,
    required this.onAdd,
  });

  final String friendUserId;
  final UserService userService;
  final ValueChanged<String> onAdd;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: userService.watchUserProfile(friendUserId),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        return CupertinoListTile(
          leading: ProfileAvatar(
            imageUrl: data?['avatar_url'] as String?,
            fallbackIcon: CupertinoIcons.person_add,
          ),
          title: Text(data?['display_name'] as String? ?? friendUserId),
          subtitle: Text(data?['email'] as String? ?? friendUserId),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => onAdd(friendUserId),
            child: const Text('Add'),
          ),
        );
      },
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.memberUserId,
    required this.currentUserId,
    required this.userService,
    required this.onRemove,
  });

  final String memberUserId;
  final String currentUserId;
  final UserService userService;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: userService.watchUserProfile(memberUserId),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final name = data?['display_name'] as String? ?? memberUserId;
        final email = data?['email'] as String?;
        final isOwner = memberUserId == currentUserId;

        return CupertinoListTile(
          leading: ProfileAvatar(
            imageUrl: data?['avatar_url'] as String?,
            fallbackIcon: isOwner
                ? CupertinoIcons.person_crop_circle_fill
                : CupertinoIcons.person,
          ),
          title: Text(name),
          subtitle: Text(email ?? memberUserId),
          trailing: isOwner
              ? const Text('Owner')
              : CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => onRemove(memberUserId),
                  child: const Text('Remove'),
                ),
        );
      },
    );
  }
}

class _SearchResultRow extends StatelessWidget {
  const _SearchResultRow({required this.profile, required this.onAdd});

  final QueryDocumentSnapshot<Map<String, dynamic>> profile;
  final ValueChanged<String> onAdd;

  @override
  Widget build(BuildContext context) {
    final data = profile.data();
    final name = data['display_name'] as String? ?? 'User';
    final email = data['email'] as String? ?? profile.id;

    return CupertinoListTile(
      leading: const Icon(CupertinoIcons.person_add),
      title: Text(name),
      subtitle: Text(email),
      trailing: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => onAdd(profile.id),
        child: const Text('Add'),
      ),
    );
  }
}
