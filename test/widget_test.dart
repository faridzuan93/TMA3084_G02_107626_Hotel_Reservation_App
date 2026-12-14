import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';

import 'package:lesson_08_widgets/auth/login_page.dart';
import 'package:lesson_08_widgets/auth/register_page.dart';
import 'package:lesson_08_widgets/room_type.dart';
import 'package:lesson_08_widgets/validators.dart';
import 'package:lesson_08_widgets/room_list_page.dart';

Future<void> addTestHotels(FakeFirebaseFirestore firestore) async {
  await firestore.collection('hotels').add({
    'name': 'Riverside Majestic Hotel',
    'location': 'Kuching, Sarawak',
    'description': 'Comfortable city hotel',
    'pricePerNight': 250,
    'rating': 4.5,
    'imageUrl': '',
  });

  await firestore.collection('hotels').add({
    'name': 'Grand Margherita Hotel',
    'location': 'Kuching, Sarawak',
    'description': 'Waterfront hotel',
    'pricePerNight': 320,
    'rating': 4.4,
    'imageUrl': '',
  });

  await firestore.collection('hotels').add({
    'name': 'Imperial Hotel Kuching',
    'location': 'Kuching, Sarawak',
    'description': 'Modern city accommodation',
    'pricePerNight': 220,
    'rating': 4.2,
    'imageUrl': '',
  });
}

void main() {
  // LOGIN PAGE TEST

  testWidgets('Login page loads', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    expect(find.text('Hotel Reservation'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text("Don't have an account? Register"), findsOneWidget);
  });

  // ROOM TYPE TESTS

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

  // NAME VALIDATION TESTS

  test('Name validation rejects empty input', () {
    expect(validateName(''), 'Please enter your name');
  });

  test('Name validation rejects short names', () {
    expect(validateName('Ab'), 'Name must have at least 3 characters');
  });

  test('Name validation accepts valid names', () {
    expect(validateName('Arif'), null);
  });

  test('Name validation accepts names with surrounding spaces', () {
    expect(validateName('  Arif  '), null);
  });

  // PHONE VALIDATION TESTS

  test('Phone validation rejects empty input', () {
    expect(validatePhone(''), 'Please enter your phone number');
  });

  test('Phone validation rejects invalid phone numbers', () {
    expect(validatePhone('12345'), 'Use 10 or 11 digits, numbers only');
  });

  test('Phone validation accepts 10 digits', () {
    expect(validatePhone('0123456789'), null);
  });

  test('Phone validation accepts 11 digits', () {
    expect(validatePhone('01234567890'), null);
  });

  test('Phone validation rejects letters', () {
    expect(validatePhone('01234abcde'), 'Use 10 or 11 digits, numbers only');
  });

  // CHECK-IN VALIDATION TESTS

  test('Check-in validation rejects null date', () {
    expect(validateCheckIn(null), 'Choose a check-in date');
  });

  test('Check-in validation accepts a date', () {
    expect(validateCheckIn(DateTime(2026, 12, 1)), null);
  });

  // AGREEMENT VALIDATION TESTS

  test('Agreement validation rejects unchecked agreement', () {
    expect(validateAgreement(false), 'Please accept the hotel policy');
  });

  test('Agreement validation accepts checked agreement', () {
    expect(validateAgreement(true), null);
  });

  // FIRESTORE HOTEL LIST TESTS

  testWidgets('Hotel list displays booking summary and hotels', (
    WidgetTester tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    await addTestHotels(firestore);

    await tester.pumpWidget(
      MaterialApp(
        home: RoomListPage(
          preferred: RoomPreference.double,
          guests: 2,
          checkIn: '1 Dec 2026',
          firestore: firestore,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Choose Your Hotel'), findsOneWidget);
    expect(find.text('YOUR BOOKING'), findsOneWidget);
    expect(find.text('Check-in: 1 Dec 2026'), findsOneWidget);
    expect(find.text('2 guests'), findsOneWidget);
    expect(find.text('Available Hotels'), findsOneWidget);

    expect(find.text('Riverside Majestic Hotel'), findsOneWidget);
    expect(find.text('Grand Margherita Hotel'), findsOneWidget);
    expect(find.text('Imperial Hotel Kuching'), findsOneWidget);
  });

  testWidgets('User can expand a hotel to view its details', (
    WidgetTester tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    await addTestHotels(firestore);

    await tester.pumpWidget(
      MaterialApp(
        home: RoomListPage(
          preferred: RoomPreference.double,
          guests: 2,
          checkIn: '1 Dec 2026',
          firestore: firestore,
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Riverside Majestic Hotel'));
    await tester.pumpAndSettle();

    expect(find.text('Comfortable city hotel'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('RM 250 per night'), findsOneWidget);
  });

  testWidgets('Hotel list displays prices and locations', (
    WidgetTester tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    await addTestHotels(firestore);

    await tester.pumpWidget(
      MaterialApp(
        home: RoomListPage(
          preferred: RoomPreference.family,
          guests: 4,
          checkIn: '1 Dec 2026',
          firestore: firestore,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Riverside Majestic Hotel'), findsOneWidget);
    expect(find.text('Grand Margherita Hotel'), findsOneWidget);
    expect(find.text('Imperial Hotel Kuching'), findsOneWidget);

    expect(find.text('Kuching, Sarawak'), findsNWidgets(3));

    await tester.tap(find.text('Riverside Majestic Hotel'));
    await tester.pumpAndSettle();

    expect(find.text('Comfortable city hotel'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('RM 250 per night'), findsOneWidget);
    expect(find.text('Comfortable stay guaranteed'), findsOneWidget);
  });

  // REGISTER PAGE TESTS

  testWidgets('Register page displays all form fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

    expect(find.text('Create Account'), findsWidgets);
    expect(find.text('Join Us'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
  });

  testWidgets('Register page validates password mismatch', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

    await tester.enterText(find.byType(TextFormField).at(0), 'Test User');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'test@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.enterText(find.byType(TextFormField).at(3), 'different123');

    final submitButton = find.byType(FilledButton);
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match.'), findsOneWidget);
  });

  testWidgets('Register page validates invalid email', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

    await tester.enterText(find.byType(TextFormField).at(0), 'Test User');
    await tester.enterText(find.byType(TextFormField).at(1), 'invalid-email');

    final submitButton = find.byType(FilledButton);
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Please enter a valid email.'), findsOneWidget);
  });

  testWidgets('Register page validates short password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

    await tester.enterText(find.byType(TextFormField).at(0), 'Test User');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'test@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), '123');
    await tester.enterText(find.byType(TextFormField).at(3), '123');

    final submitButton = find.byType(FilledButton);
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Password must be at least 6 characters.'),
      findsOneWidget,
    );
  });

  testWidgets('Register page toggles password visibility', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

    final passwordField = find.byType(TextFormField).at(2);

    final editableText = find.descendant(
      of: passwordField,
      matching: find.byType(EditableText),
    );

    expect(tester.widget<EditableText>(editableText).obscureText, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pumpAndSettle();

    expect(tester.widget<EditableText>(editableText).obscureText, isFalse);

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
  });
}
