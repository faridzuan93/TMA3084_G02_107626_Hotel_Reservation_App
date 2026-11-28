import 'package:flutter_test/flutter_test.dart';
import '../lib/main.dart';

void main() {
  testWidgets('Hotel reservation app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const HotelReservationApp());

    expect(find.text('Book a Room'), findsOneWidget);
    expect(find.text('Guest name'), findsOneWidget);
    expect(find.text('Phone number'), findsOneWidget);
    expect(find.text('Reserve'), findsOneWidget);
  });
}