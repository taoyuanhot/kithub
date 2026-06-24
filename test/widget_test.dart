import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kithub/app/app.dart';
import 'package:kithub/data/services/booking_service.dart';

void main() {
  test('pending booking requests do not block new requests', () {
    expect(BookingService.blockingBookingStatuses, isNot(contains('pending')));
    expect(BookingService.blockingBookingStatuses, contains('approved'));
  });

  testWidgets('Kithub app renders the tab shell', (WidgetTester tester) async {
    await tester.pumpWidget(
      const KithubApp(home: KithubTabScaffold(useLiveData: false)),
    );

    expect(find.text('Kithub'), findsOneWidget);
    expect(find.byType(CupertinoTabScaffold), findsOneWidget);
    expect(find.text('Market'), findsWidgets);
    expect(find.text('Items'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
    expect(find.text('Bookings'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
