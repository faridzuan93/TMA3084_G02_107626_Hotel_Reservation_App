import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:lesson_08_widgets/main.dart';
import 'package:lesson_08_widgets/room_type.dart';
import 'package:lesson_08_widgets/validators.dart';
import 'package:lesson_08_widgets/room_list_page.dart';

void main() {
  // App test
  testWidgets('Hotel reservation app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const HotelReservationApp());
    await tester.pumpAndSettle();

    expect(find.text('Reserve Your Stay'), findsOneWidget);
  });

  // Room type tests
  test('buildRooms returns all three room types', () {
    final rooms = buildRooms(RoomPreference.single);

    expect(rooms.length, 3);
    expect(rooms[0].name, 'Single Room');
    expect(rooms[1].name, 'Double Room');
    expect(rooms[2].name, 'Family Room');
  });

  test('Single room is expanded when selected', () {
    final rooms = buildRooms(RoomPreference.single);

    expect(rooms[0].isExpanded, true);
    expect(rooms[1].isExpanded, false);
    expect(rooms[2].isExpanded, false);
  });

  test('Double room is expanded when selected', () {
    final rooms = buildRooms(RoomPreference.double);

    expect(rooms[0].isExpanded, false);
    expect(rooms[1].isExpanded, true);
    expect(rooms[2].isExpanded, false);
  });

  test('Family room is expanded when selected', () {
    final rooms = buildRooms(RoomPreference.family);

    expect(rooms[0].isExpanded, false);
    expect(rooms[1].isExpanded, false);
    expect(rooms[2].isExpanded, true);
  });

  // Name validation tests
  test('Name validation rejects empty input', () {
    expect(validateName(''), 'Please enter your name');
  });

  test('Name validation rejects short names', () {
    expect(
      validateName('Ab'),
      'Name must have at least 3 characters',
    );
  });

  test('Name validation accepts valid names', () {
    expect(validateName('Arif'), null);
  });

  test('Name validation accepts names with surrounding spaces', () {
    expect(validateName('  Arif  '), null);
  });

  // Phone validation tests
  test('Phone validation rejects empty input', () {
    expect(validatePhone(''), 'Please enter your phone number');
  });

  test('Phone validation rejects invalid phone numbers', () {
    expect(
      validatePhone('12345'),
      'Use 10 or 11 digits, numbers only',
    );
  });

  test('Phone validation accepts 10 digits', () {
    expect(validatePhone('0123456789'), null);
  });

  test('Phone validation accepts 11 digits', () {
    expect(validatePhone('01234567890'), null);
  });

  test('Phone validation rejects letters', () {
    expect(
      validatePhone('01234abcde'),
      'Use 10 or 11 digits, numbers only',
    );
  });

  // Check-in validation tests
  test('Check-in validation rejects null date', () {
    expect(validateCheckIn(null), 'Choose a check-in date');
  });

  test('Check-in validation accepts a date', () {
    expect(validateCheckIn(DateTime(2026, 12, 1)), null);
  });

  // Agreement validation tests
  test('Agreement validation rejects unchecked agreement', () {
    expect(validateAgreement(false), 'Please accept the hotel policy');
  });

  test('Agreement validation accepts checked agreement', () {
    expect(validateAgreement(true), null);
  });

  // Room list widget tests
  testWidgets('Room list displays booking summary and available rooms',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RoomListPage(
          preferred: RoomPreference.double,
          guests: 2,
          checkIn: '1 Dec 2026',
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Choose Your Room'), findsOneWidget);
    expect(find.text('YOUR BOOKING'), findsOneWidget);
    expect(find.text('Check-in: 1 Dec 2026'), findsOneWidget);
    expect(find.text('2 guests'), findsOneWidget);
    expect(find.text('Available Rooms'), findsOneWidget);

    expect(find.text('Single Room'), findsOneWidget);
    expect(find.text('Double Room'), findsOneWidget);
    expect(find.text('Family Room'), findsOneWidget);

    expect(
      find.text('Two guests, one double bed. RM 180 per night.'),
      findsOneWidget,
    );
  });

  testWidgets('User can expand a room to view its details',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RoomListPage(
          preferred: RoomPreference.double,
          guests: 2,
          checkIn: '1 Dec 2026',
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Single Room'));
    await tester.pumpAndSettle();

    expect(
      find.text('One guest, one single bed. RM 120 per night.'),
      findsOneWidget,
    );
  });

  testWidgets('Room list displays the recommended room',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RoomListPage(
          preferred: RoomPreference.family,
          guests: 4,
          checkIn: '1 Dec 2026',
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Recommended for you'), findsOneWidget);
    expect(
      find.text('Four guests, two beds, living area. RM 260 per night.'),
      findsOneWidget,
    );
  });
}