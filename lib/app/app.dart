import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/item_service.dart';
import '../data/services/notice_service.dart';
import '../data/services/user_service.dart';
import '../pages/home_feed_page.dart';
import '../pages/items_page.dart';
import '../pages/login_page.dart';
import '../pages/my_bookings_page.dart';
import '../pages/notices_page.dart';
import '../pages/people_page.dart';
import '../pages/profile_page.dart';
import '../widgets/brand.dart';
import '../widgets/kithub_tab_router.dart';

class KithubApp extends StatefulWidget {
  const KithubApp({super.key, this.home});

  final Widget? home;

  @override
  State<KithubApp> createState() => _KithubAppState();
}

class _KithubAppState extends State<KithubApp> {
  bool _didPrecacheUiImages = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didPrecacheUiImages) {
      return;
    }
    _didPrecacheUiImages = true;
    for (final path in const [
      'assets/logo/web/kithub_ico.png',
      'assets/logo/web/kithub_cap.png',
      'assets/logo/web/kithub_ico_full.png',
      'assets/logo/web/kithub_vertical.png',
    ]) {
      unawaited(precacheImage(AssetImage(path), context));
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      title: 'Kithub',
      scrollBehavior: const KithubScrollBehavior(),
      theme: const CupertinoThemeData(
        brightness: Brightness.light,
        primaryColor: CupertinoColors.activeBlue,
        textTheme: CupertinoTextThemeData(
          textStyle: TextStyle(
            fontSize: 16,
            color: CupertinoColors.label,
            letterSpacing: 0,
          ),
          navTitleTextStyle: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: CupertinoColors.label,
            letterSpacing: 0,
          ),
          navLargeTitleTextStyle: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: CupertinoColors.label,
            letterSpacing: 0,
          ),
          tabLabelTextStyle: TextStyle(fontSize: 12, letterSpacing: 0),
        ),
      ),
      home: widget.home ?? const AuthGate(),
    );
  }
}

class KithubScrollBehavior extends CupertinoScrollBehavior {
  const KithubScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = MediaQuery.sizeOf(context).width;
        final gap = ((viewportWidth - constraints.maxWidth) / 2).clamp(
          0.0,
          double.infinity,
        );
        return RawScrollbar(
          controller: details.controller,
          thumbVisibility: details.controller != null,
          thickness: 8,
          radius: const Radius.circular(10),
          padding: EdgeInsets.only(right: -gap),
          thumbColor: CupertinoColors.activeBlue.withValues(alpha: 0.85),
          child: child,
        );
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const CupertinoPageScaffold(
            child: Center(child: CupertinoActivityIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginPage();
        }

        return _BootstrapGate(user: user);
      },
    );
  }
}

class _BootstrapGate extends StatefulWidget {
  const _BootstrapGate({required this.user});

  final User user;

  @override
  State<_BootstrapGate> createState() => _BootstrapGateState();
}

class _BootstrapGateState extends State<_BootstrapGate> {
  late Future<void> _bootstrapFuture;

  @override
  void initState() {
    super.initState();
    _bootstrapFuture = _bootstrap();
  }

  Future<void> _bootstrap() async {
    await UserService().ensureUserBootstrap(
      userId: widget.user.uid,
      displayName: widget.user.displayName ?? 'Kithub Guest',
      email: widget.user.email,
      phone: widget.user.phoneNumber,
      photoUrl: widget.user.photoURL,
      authProvider: widget.user.isAnonymous ? 'anonymous' : 'firebase',
    );
    unawaited(ItemService().refreshVisibilityForOwner(widget.user.uid));
  }

  void _retry() {
    setState(() {
      _bootstrapFuture = _bootstrap();
    });
  }

  Future<void> _signOut() {
    return FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _bootstrapFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const CupertinoPageScaffold(
            navigationBar: CupertinoNavigationBar(
              transitionBetweenRoutes: false,
              leading: KithubNavBrand(),
              middle: SizedBox.shrink(),
            ),
            child: Center(child: CupertinoActivityIndicator()),
          );
        }

        if (snapshot.hasError) {
          return _BootstrapErrorPage(
            error: snapshot.error!,
            onRetry: _retry,
            onSignOut: _signOut,
          );
        }

        return KithubTabScaffold(userId: widget.user.uid);
      },
    );
  }
}

class _BootstrapErrorPage extends StatelessWidget {
  const _BootstrapErrorPage({
    required this.error,
    required this.onRetry,
    required this.onSignOut,
  });

  final Object error;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        leading: KithubNavBrand(),
        middle: SizedBox.shrink(),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    CupertinoIcons.exclamationmark_triangle,
                    size: 44,
                    color: CupertinoColors.systemRed,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Firestore is not reachable',
                    textAlign: TextAlign.center,
                    style: CupertinoTheme.of(
                      context,
                    ).textTheme.navLargeTitleTextStyle,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: CupertinoTheme.of(context).textTheme.textStyle
                        .copyWith(color: CupertinoColors.systemRed),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Check Firebase Console: Firestore Database is created, Anonymous Auth is enabled, and rules/indexes are deployed. Then retry.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  CupertinoButton.filled(
                    onPressed: onRetry,
                    child: const Text('Retry'),
                  ),
                  CupertinoButton(
                    onPressed: onSignOut,
                    child: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class KithubTabScaffold extends StatefulWidget {
  const KithubTabScaffold({
    super.key,
    this.userId = 'test-user',
    this.useLiveData = true,
  });

  final String userId;
  final bool useLiveData;

  @override
  State<KithubTabScaffold> createState() => _KithubTabScaffoldState();
}

class _KithubTabScaffoldState extends State<KithubTabScaffold> {
  late final CupertinoTabController _tabController;
  late final NoticeService? _noticeService;
  String _bookingsMode = 'borrowing';

  @override
  void initState() {
    super.initState();
    _tabController = CupertinoTabController();
    _noticeService = widget.useLiveData ? NoticeService() : null;
    KithubTabCommands.bind(showBookings: _showBookings);
  }

  @override
  void dispose() {
    KithubTabCommands.unbind(_showBookings);
    _tabController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (!mounted) {
      return;
    }
    setState(() {
      _tabController.index = index;
    });
  }

  void _showBookings({required String mode}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _bookingsMode = mode;
      _tabController.index = 4;
    });
  }

  @override
  Widget build(BuildContext context) {
    return KithubTabRouter(
      selectTab: _selectTab,
      showBookings: _showBookings,
      child: CupertinoTabScaffold(
        controller: _tabController,
        tabBar: CupertinoTabBar(
          items: [
            const BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.cart),
              label: 'Market',
            ),
            const BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.cube_box),
              label: 'Items',
            ),
            const BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.person_2),
              label: 'People',
            ),
            BottomNavigationBarItem(
              icon: _NoticeTabIcon(
                userId: widget.userId,
                enabled: widget.useLiveData,
                noticeService: _noticeService,
              ),
              label: 'Notices',
            ),
            const BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.calendar),
              label: 'Bookings',
            ),
            const BottomNavigationBarItem(
              icon: Icon(CupertinoIcons.person),
              label: 'Profile',
            ),
          ],
        ),
        tabBuilder: (context, index) {
          if (!widget.useLiveData) {
            return switch (index) {
              0 => const _PlaceholderTab(title: 'Market'),
              1 => const _PlaceholderTab(title: 'Items'),
              2 => const _PlaceholderTab(title: 'People'),
              3 => const _PlaceholderTab(title: 'Notices'),
              4 => const _PlaceholderTab(title: 'Bookings'),
              _ => const _PlaceholderTab(title: 'Profile'),
            };
          }

          return switch (index) {
            0 => HomeFeedPage(userId: widget.userId),
            1 => ItemsPage(userId: widget.userId),
            2 => PeoplePage(userId: widget.userId),
            3 => NoticesPage(userId: widget.userId),
            4 => MyBookingsPage(
              userId: widget.userId,
              initialMode: _bookingsMode,
            ),
            _ => ProfilePage(userId: widget.userId),
          };
        },
      ),
    );
  }
}

class _NoticeTabIcon extends StatelessWidget {
  const _NoticeTabIcon({
    required this.userId,
    required this.enabled,
    required this.noticeService,
  });

  final String userId;
  final bool enabled;
  final NoticeService? noticeService;

  @override
  Widget build(BuildContext context) {
    final service = noticeService;
    if (!enabled || service == null) {
      return const Icon(CupertinoIcons.chat_bubble_2);
    }
    return StreamBuilder<int>(
      stream: service.watchUnreadNoticeCount(userId),
      builder: (context, snapshot) {
        return _NoticeIcon(hasUnread: (snapshot.data ?? 0) > 0);
      },
    );
  }
}

class _NoticeIcon extends StatelessWidget {
  const _NoticeIcon({required this.hasUnread});

  final bool hasUnread;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Icon(CupertinoIcons.chat_bubble_2),
        if (hasUnread)
          Positioned(
            top: -3,
            right: -5,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: CupertinoColors.systemRed.resolveFrom(context),
                shape: BoxShape.circle,
                border: Border.all(
                  color: CupertinoColors.systemBackground.resolveFrom(context),
                  width: 1.5,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  const _PlaceholderTab({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        middle: KithubNavTitle(title),
      ),
      child: const SafeArea(child: Center(child: Text('Kithub'))),
    );
  }
}
