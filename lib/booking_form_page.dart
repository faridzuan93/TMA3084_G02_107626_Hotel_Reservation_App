import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'ai_assistant_page.dart';
import 'map_page.dart';

import 'room_list_page.dart';
import 'room_type.dart';
import 'validators.dart';

class BookingFormPage extends StatefulWidget {
  const BookingFormPage({super.key});

  @override
  State<BookingFormPage> createState() => _BookingFormPageState();
}

class _BookingFormPageState extends State<BookingFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  DateTime? _checkIn;
  double _guests = 2;
  RoomPreference _room = RoomPreference.double;
  bool _breakfast = false;
  bool _accepted = false;
  bool _isSaving = false;

  String? _dateError;
  String? _policyError;

  static const Color navy = Color(0xFF17263C);
  static const Color gold = Color(0xFFC9A96A);
  static const Color cream = Color(0xFFF8F5EF);

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _checkIn ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (!mounted || picked == null) return;

    setState(() {
      _checkIn = picked;
      _dateError = null;
    });
  }

  Future<void> _submit() async {
    if (_isSaving) return;

    final formIsValid = _formKey.currentState!.validate();

    final dateError = validateCheckIn(_checkIn);
    final policyError = validateAgreement(_accepted);

    setState(() {
      _dateError = dateError;
      _policyError = policyError;
    });

    if (!formIsValid || dateError != null || policyError != null) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in before making a reservation.'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final guest = _nameController.text.trim();

      final checkInText = MaterialLocalizations.of(
        context,
      ).formatShortDate(_checkIn!);

      final reservationRef = await FirebaseFirestore.instance
          .collection('reservations')
          .add({
            'userId': user.uid,
            'guestName': guest,
            'phoneNumber': _phoneController.text.trim(),
            'checkIn': Timestamp.fromDate(_checkIn!),
            'checkInDisplay': checkInText,
            'guests': _guests.round(),
            'roomPreference': _room.name,
            'breakfast': _breakfast,
            'status': 'Pending',
            'createdAt': FieldValue.serverTimestamp(),
          });

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Reservation saved for $guest')));

      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => RoomListPage(
            preferred: _room,
            guests: _guests.round(),
            checkIn: checkInText,
            reservationId: reservationRef.id,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to save reservation: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Logout failed: $e')));
    }
  }

  Widget _sectionTitle(String title, String subtitle, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: gold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: navy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8E2D8)),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final errorStyle = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hotel Reservation'),

        actions: [
          IconButton(
            tooltip: 'AI Assistant',
            icon: const Icon(Icons.auto_awesome),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AiAssistantPage()),
              );
            },
          ),
          IconButton(
            tooltip: 'Hotel Map',
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MapPage()),
              );
            },
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.hotel_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, animation, child) {
            return Opacity(
              opacity: animation,
              child: Transform.translate(
                offset: Offset(0, 25 * (1 - animation)),
                child: child,
              ),
            );
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Welcome header
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: navy,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'WELCOME TO',
                          style: TextStyle(
                            color: gold,
                            letterSpacing: 2,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Your next getaway',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Complete your details and enjoy a comfortable stay.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Icon(Icons.star, color: gold, size: 18),
                            const SizedBox(width: 6),
                            const Text(
                              'Premium comfort awaits',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Guest information
                  _sectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(
                          'Guest Information',
                          'Tell us who is staying',
                          Icons.person_outline,
                        ),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: validateName,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone number',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: validatePhone,
                        ),
                      ],
                    ),
                  ),

                  // Stay details
                  _sectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(
                          'Stay Details',
                          'Choose your arrival date and guests',
                          Icons.calendar_month_outlined,
                        ),
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_month),
                          label: Text(
                            _checkIn == null
                                ? 'Select check-in date'
                                : MaterialLocalizations.of(
                                    context,
                                  ).formatShortDate(_checkIn!),
                          ),
                        ),
                        if (_dateError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8, left: 12),
                            child: Text(_dateError!, style: errorStyle),
                          ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            const Icon(Icons.people_outline, color: navy),
                            const SizedBox(width: 8),
                            const Text(
                              'Number of guests',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: cream,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${_guests.round()} guests',
                                style: const TextStyle(
                                  color: navy,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _guests,
                          min: 1,
                          max: 6,
                          divisions: 5,
                          label: _guests.round().toString(),
                          onChanged: (value) {
                            setState(() {
                              _guests = value;
                            });
                          },
                        ),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [Text('1 guest'), Text('6 guests')],
                        ),
                      ],
                    ),
                  ),

                  // Room preference
                  _sectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(
                          'Room Preference',
                          'Select the room that suits you',
                          Icons.bed_outlined,
                        ),
                        SegmentedButton<RoomPreference>(
                          segments: const [
                            ButtonSegment(
                              value: RoomPreference.single,
                              label: Text('Single'),
                              icon: Icon(Icons.single_bed),
                            ),
                            ButtonSegment(
                              value: RoomPreference.double,
                              label: Text('Double'),
                              icon: Icon(Icons.bed),
                            ),
                            ButtonSegment(
                              value: RoomPreference.family,
                              label: Text('Family'),
                              icon: Icon(Icons.family_restroom),
                            ),
                          ],
                          selected: {_room},
                          onSelectionChanged: (selection) {
                            setState(() {
                              _room = selection.first;
                            });
                          },
                        ),
                      ],
                    ),
                  ),

                  // Extras
                  _sectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(
                          'Additional Options',
                          'Customise your stay',
                          Icons.room_service_outlined,
                        ),
                        Material(
                          color: Colors.transparent,
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Breakfast included'),
                            subtitle: const Text(
                              'Start your morning with breakfast',
                            ),
                            secondary: const Icon(
                              Icons.restaurant_outlined,
                              color: navy,
                            ),
                            value: _breakfast,
                            onChanged: (value) {
                              setState(() {
                                _breakfast = value;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Policy
                  _sectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(
                          'Hotel Policy',
                          'Please confirm before reserving',
                          Icons.verified_user_outlined,
                        ),
                        Material(
                          color: Colors.transparent,
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('I accept the hotel policy'),
                            value: _accepted,
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (value) {
                              setState(() {
                                _accepted = value ?? false;
                                _policyError = null;
                              });
                            },
                          ),
                        ),
                        if (_policyError != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Text(_policyError!, style: errorStyle),
                          ),
                      ],
                    ),
                  ),

                  // Reserve button
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _submit,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.arrow_forward),
                    label: Text(
                      _isSaving ? 'Saving Reservation...' : 'Reserve Your Stay',
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Center(
                    child: Text(
                      'Your comfort is our priority',
                      style: TextStyle(
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
