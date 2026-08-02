import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/auth_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _authService = AuthService();
  final _userService = UserService();
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _signInWithGoogle() {
    return _signIn(
      signIn: _authService.signInWithGoogle,
      fallbackDisplayName: 'Kithub User',
      authProvider: 'google',
      providerHelp:
          'Check Firebase Console > Authentication > Sign-in method > Google.',
    );
  }

  Future<void> _signIn({
    required Future<UserCredential> Function() signIn,
    required String fallbackDisplayName,
    required String authProvider,
    required String providerHelp,
  }) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final credential = await signIn();
      final user = credential.user;
      if (user == null) {
        throw StateError('Firebase did not return a user.');
      }

      await _userService.ensureUserBootstrap(
        userId: user.uid,
        displayName: user.displayName ?? fallbackDisplayName,
        email: user.email,
        phone: user.phoneNumber,
        authProvider: authProvider,
      );
    } on FirebaseAuthException catch (error) {
      setState(() {
        _errorMessage = _authFailureMessage(error, providerHelp);
      });
    } catch (error) {
      setState(() {
        _errorMessage = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _authFailureMessage(FirebaseAuthException error, String providerHelp) {
    final message = error.message ?? '';
    final lowerMessage = message.toLowerCase();
    if (lowerMessage.contains('missing initial state') ||
        lowerMessage.contains('sessionstorage') ||
        lowerMessage.contains('storage-partitioned')) {
      return [
        'Mobile browser sign-in state was blocked.',
        'Reload this page and sign in again. If it still fails, open Kithub directly in Safari or Chrome instead of an in-app browser.',
      ].join('\n');
    }

    return [
      'Firebase Auth failed: ${error.code}',
      if (message.isNotEmpty) message,
      providerHelp,
    ].join('\n');
  }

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
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const KithubVerticalBrand(),
                  const SizedBox(height: 28),
                  Text(
                    'Borrow and lend everyday gear with your circle.',
                    textAlign: TextAlign.center,
                    style: CupertinoTheme.of(
                      context,
                    ).textTheme.navLargeTitleTextStyle,
                  ),
                  const SizedBox(height: 28),
                  CupertinoButton.filled(
                    onPressed: _isLoading ? null : _signInWithGoogle,
                    child: _isLoading
                        ? const CupertinoActivityIndicator(
                            color: CupertinoColors.white,
                          )
                        : const Text('Continue with Google'),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: CupertinoTheme.of(context).textTheme.textStyle
                          .copyWith(color: CupertinoColors.systemRed),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
