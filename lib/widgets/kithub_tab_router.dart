import 'package:flutter/widgets.dart';

class KithubTabCommands {
  KithubTabCommands._();

  static void Function({required String mode})? _showBookings;

  static void bind({
    required void Function({required String mode}) showBookings,
  }) {
    _showBookings = showBookings;
  }

  static void unbind(void Function({required String mode}) showBookings) {
    if (_showBookings == showBookings) {
      _showBookings = null;
    }
  }

  static void showBookings({required String mode}) {
    _showBookings?.call(mode: mode);
  }
}

class KithubTabRouter extends InheritedWidget {
  const KithubTabRouter({
    super.key,
    required this.selectTab,
    required this.showBookings,
    required super.child,
  });

  final void Function(int index) selectTab;
  final void Function({required String mode}) showBookings;

  static KithubTabRouter? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<KithubTabRouter>();
  }

  @override
  bool updateShouldNotify(KithubTabRouter oldWidget) {
    return selectTab != oldWidget.selectTab ||
        showBookings != oldWidget.showBookings;
  }
}
