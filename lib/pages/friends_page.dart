import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/friend_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/kithub_text_area.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key, required this.userId});

  final String userId;

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  final _friendService = FriendService();
  final _userService = UserService();
  final _searchController = TextEditingController();
  String _query = '';
  String? _message;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addFriend(String friendUserId) async {
    try {
      await _friendService.requestFriend(
        currentUserId: widget.userId,
        friendUserId: friendUserId,
      );
      setState(() {
        _message = 'Friend request sent.';
      });
    } catch (error) {
      setState(() {
        _message = error.toString();
      });
    }
  }

  Future<void> _acceptFriend(String requesterUserId) async {
    try {
      await _friendService.acceptFriendRequest(
        currentUserId: widget.userId,
        requesterUserId: requesterUserId,
      );
      setState(() => _message = 'Friend request accepted.');
    } catch (error) {
      setState(() => _message = error.toString());
    }
  }

  Future<void> _rejectFriend(String requesterUserId) async {
    try {
      await _friendService.rejectFriendRequest(
        currentUserId: widget.userId,
        requesterUserId: requesterUserId,
      );
      setState(() => _message = 'Friend request rejected.');
    } catch (error) {
      setState(() => _message = error.toString());
    }
  }

  Future<void> _confirmRemoveFriend(
    String friendUserId,
    String friendName,
  ) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Remove friend?'),
        content: Text(
          'Remove $friendName from your friends and all groups you own?',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _removeFriend(friendUserId);
    }
  }

  Future<void> _removeFriend(String friendUserId) async {
    try {
      await _friendService.removeFriend(
        currentUserId: widget.userId,
        friendUserId: friendUserId,
      );
      setState(() {
        _message = 'Friend removed.';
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
        middle: const KithubNavTitle('Friends'),
        trailing: ReportIssueButton(userId: widget.userId, pageName: 'Friends'),
      ),
      child: SafeArea(
        child: WebPageContainer(
          maxWidth: 1180,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final useColumns = constraints.maxWidth >= 900;
              final friends = _FriendsList(
                userId: widget.userId,
                friendService: _friendService,
                userService: _userService,
                onRemove: _confirmRemoveFriend,
                onAccept: _acceptFriend,
                onReject: _rejectFriend,
              );
              final search = _FriendSearch(
                userId: widget.userId,
                query: _query,
                controller: _searchController,
                userService: _userService,
                message: _message,
                onQueryChanged: (value) {
                  setState(() {
                    _query = value.trim().toLowerCase();
                  });
                },
                onAdd: _addFriend,
              );

              if (!useColumns) {
                return ListView(
                  children: [search, const SizedBox(height: 16), friends],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: friends,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Align(alignment: Alignment.topCenter, child: search),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FriendsList extends StatelessWidget {
  const _FriendsList({
    required this.userId,
    required this.friendService,
    required this.userService,
    required this.onRemove,
    required this.onAccept,
    required this.onReject,
  });

  final String userId;
  final FriendService friendService;
  final UserService userService;
  final void Function(String friendUserId, String friendName) onRemove;
  final ValueChanged<String> onAccept;
  final ValueChanged<String> onReject;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: friendService.watchFriendships(userId),
      builder: (context, snapshot) {
        final friendships =
            snapshot.data?.docs
                .where((doc) => doc.data()['status'] == 'active')
                .where((doc) {
                  final userIds =
                      (doc.data()['user_ids'] as List<dynamic>? ?? const [])
                          .whereType<String>()
                          .toSet();
                  return userIds.length > 1 && userIds.contains(userId);
                })
                .toList() ??
            [];
        final incoming =
            snapshot.data?.docs
                .where(
                  (doc) =>
                      doc.data()['status'] == 'pending' &&
                      doc.data()['addressee_user_id'] == userId,
                )
                .where((doc) => doc.data()['requester_user_id'] != userId)
                .toList() ??
            [];

        return CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.transparent,
          decoration: KithubUi.sectionDecoration(context),
          header: const Text('Friend List'),
          children: [
            if (snapshot.connectionState == ConnectionState.waiting)
              const CupertinoListTile(title: Text('Loading friends...')),
            if (snapshot.hasError)
              CupertinoListTile(
                title: const Text('Could not load friends'),
                subtitle: Text(snapshot.error.toString()),
              ),
            if (!snapshot.hasError &&
                snapshot.connectionState != ConnectionState.waiting &&
                friendships.isEmpty)
              const CupertinoListTile(
                leading: Icon(CupertinoIcons.person_2),
                title: Text('No friends yet'),
                subtitle: Text(
                  'Search for people who have signed in with Google.',
                ),
              ),
            for (final friendship in friendships)
              _FriendRow(
                userId: userId,
                friendship: friendship,
                userService: userService,
                onRemove: onRemove,
              ),
            if (incoming.isNotEmpty)
              const CupertinoListTile(title: Text('Pending requests')),
            for (final friendship in incoming)
              _IncomingFriendRequestRow(
                userId: userId,
                friendship: friendship,
                userService: userService,
                onAccept: onAccept,
                onReject: onReject,
              ),
          ],
        );
      },
    );
  }
}

class _IncomingFriendRequestRow extends StatelessWidget {
  const _IncomingFriendRequestRow({
    required this.userId,
    required this.friendship,
    required this.userService,
    required this.onAccept,
    required this.onReject,
  });

  final String userId;
  final QueryDocumentSnapshot<Map<String, dynamic>> friendship;
  final UserService userService;
  final ValueChanged<String> onAccept;
  final ValueChanged<String> onReject;

  @override
  Widget build(BuildContext context) {
    final requesterId = friendship.data()['requester_user_id'] as String? ?? '';
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: userService.watchUserProfile(requesterId),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        return CupertinoListTile(
          leading: ProfileAvatar(
            imageUrl: data?['avatar_url'] as String?,
            fallbackIcon: CupertinoIcons.person_badge_plus,
          ),
          title: Text(data?['display_name'] as String? ?? requesterId),
          subtitle: Text(data?['email'] as String? ?? requesterId),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: requesterId.isEmpty
                    ? null
                    : () => onAccept(requesterId),
                child: const Text('Accept'),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: requesterId.isEmpty
                    ? null
                    : () => onReject(requesterId),
                child: const Text('Reject'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow({
    required this.userId,
    required this.friendship,
    required this.userService,
    required this.onRemove,
  });

  final String userId;
  final QueryDocumentSnapshot<Map<String, dynamic>> friendship;
  final UserService userService;
  final void Function(String friendUserId, String friendName) onRemove;

  @override
  Widget build(BuildContext context) {
    final userIds = (friendship.data()['user_ids'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList();
    final friendUserId = userIds.firstWhere(
      (id) => id != userId,
      orElse: () => '',
    );

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: userService.watchUserProfile(friendUserId),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final name = data?['display_name'] as String? ?? friendUserId;
        final email = data?['email'] as String? ?? friendUserId;

        return CupertinoListTile(
          leading: ProfileAvatar(imageUrl: data?['avatar_url'] as String?),
          title: Text(name),
          subtitle: Text(email),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: friendUserId.isEmpty
                ? null
                : () => onRemove(friendUserId, name),
            child: const Text('Remove'),
          ),
        );
      },
    );
  }
}

class _FriendSearch extends StatelessWidget {
  const _FriendSearch({
    required this.userId,
    required this.query,
    required this.controller,
    required this.userService,
    required this.message,
    required this.onQueryChanged,
    required this.onAdd,
  });

  final String userId;
  final String query;
  final TextEditingController controller;
  final UserService userService;
  final String? message;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CupertinoFormSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.transparent,
          decoration: KithubUi.sectionDecoration(context),
          header: const Text('Search People'),
          footer: const Text(
            'Users appear here after they sign in once with Google.',
          ),
          children: [
            KithubTextFieldRow(
              controller: controller,
              placeholder: 'Name or email',
              label: 'Find',
              onChanged: onQueryChanged,
            ),
          ],
        ),
        if (message != null) ...[
          const SizedBox(height: 8),
          Text(message!, textAlign: TextAlign.center),
        ],
        if (query.isNotEmpty)
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: userService.searchUserProfiles(query),
            builder: (context, snapshot) {
              final results =
                  snapshot.data?.docs
                      .where((doc) => doc.id != userId)
                      .toList() ??
                  [];

              return CupertinoListSection.insetGrouped(
                margin: KithubUi.sectionMargin,
                backgroundColor: CupertinoColors.transparent,
                decoration: KithubUi.sectionDecoration(context),
                header: const Text('Results'),
                children: [
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const CupertinoListTile(title: Text('Searching...')),
                  if (snapshot.hasError)
                    CupertinoListTile(
                      title: const Text('Search failed'),
                      subtitle: Text(snapshot.error.toString()),
                    ),
                  if (!snapshot.hasError &&
                      snapshot.connectionState != ConnectionState.waiting &&
                      results.isEmpty)
                    const CupertinoListTile(title: Text('No users found')),
                  for (final profile in results)
                    CupertinoListTile(
                      leading: ProfileAvatar(
                        imageUrl: profile.data()['avatar_url'] as String?,
                        fallbackIcon: CupertinoIcons.person_add,
                      ),
                      title: Text(
                        profile.data()['display_name'] as String? ?? 'User',
                      ),
                      subtitle: Text(
                        profile.data()['email'] as String? ?? profile.id,
                      ),
                      trailing: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => onAdd(profile.id),
                        child: const Text('Request'),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}
