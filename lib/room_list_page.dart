
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'room_type.dart';

class RoomListPage extends StatefulWidget {
  const RoomListPage({
    super.key,
    required this.preferred,
    required this.guests,
    required this.checkIn,
    this.reservationId,
    this.firestore,
  });

  final RoomPreference preferred;
  final int guests;
  final String checkIn;
  final String? reservationId;
  final FirebaseFirestore? firestore;

  @override
  State<RoomListPage> createState() => _RoomListPageState();
}

class _RoomListPageState extends State<RoomListPage> {
  static const Color navy = Color(0xFF17263C);
  static const Color gold = Color(0xFFC9A96A);
  static const Color cream = Color(0xFFF8F5EF);

  final Set<String> _expandedHotelIds = {};

  bool _isSelectingHotel = false;

  Future<void> _selectHotel(
    String hotelId,
    Map<String, dynamic> hotel,
  ) async {
    if (_isSelectingHotel) return;

    if (widget.reservationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reservation ID is missing. Please try again.'),
        ),
      );
      return;
    }

    setState(() {
      _isSelectingHotel = true;
    });

    try {
      final firestore =
          widget.firestore ?? FirebaseFirestore.instance;

      await firestore
          .collection('reservations')
          .doc(widget.reservationId)
          .update({
        'hotelId': hotelId,
        'hotelName': hotel['name']?.toString() ?? 'Unnamed Hotel',
        'hotelLocation':
            hotel['location']?.toString() ?? 'Location unavailable',
        'pricePerNight':
            (hotel['pricePerNight'] as num?)?.toDouble() ?? 0,
        'hotelSelectedAt': FieldValue.serverTimestamp(),
        'status': 'Hotel Selected',
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${hotel['name'] ?? 'Hotel'} selected successfully!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to select hotel: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSelectingHotel = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Your Hotel'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Booking summary
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: navy,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YOUR BOOKING',
                    style: TextStyle(
                      color: gold,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        color: gold,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Check-in: ${widget.checkIn}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.people_outline,
                        color: gold,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${widget.guests} guests',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            const Text(
              'Available Hotels',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Explore our hotels and find the perfect stay.',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 20),

            // Load hotels from Cloud Firestore
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: (widget.firestore ?? FirebaseFirestore.instance)
                  .collection('hotels')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Unable to load hotels. Please try again.',
                      style: TextStyle(color: Colors.red),
                    ),
                  );
                }

                final hotels = snapshot.data?.docs ?? [];

                if (hotels.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No hotels are currently available.',
                      ),
                    ),
                  );
                }

                return ExpansionPanelList(
                  elevation: 0,
                  expandedHeaderPadding:
                      const EdgeInsets.symmetric(vertical: 4),
                  expansionCallback: (index, isExpanded) {
                    final hotelId = hotels[index].id;

                    setState(() {
                      if (isExpanded) {
                        _expandedHotelIds.remove(hotelId);
                      } else {
                        _expandedHotelIds.add(hotelId);
                      }
                    });
                  },
                  children: hotels.map((hotelDocument) {
                    final hotel = hotelDocument.data();
                    final hotelId = hotelDocument.id;

                    final name =
                        hotel['name']?.toString() ?? 'Unnamed Hotel';

                    final location =
                        hotel['location']?.toString() ??
                            'Location unavailable';

                    final description =
                        hotel['description']?.toString() ??
                            'No description available.';

                    final price =
                        (hotel['pricePerNight'] as num?)
                                ?.toDouble() ??
                            0;

                    final rating =
                        (hotel['rating'] as num?)?.toDouble() ?? 0;

                    return ExpansionPanel(
                      isExpanded:
                          _expandedHotelIds.contains(hotelId),
                      canTapOnHeader: true,
                      backgroundColor: Colors.white,
                      headerBuilder: (context, isExpanded) {
                        return ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: cream,
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.hotel_outlined,
                              color: navy,
                            ),
                          ),
                          title: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          subtitle: Text(location),
                          trailing: Text(
                            'RM ${price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: navy,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                      body: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          8,
                          20,
                          20,
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Divider(),
                            const SizedBox(height: 8),

                            Text(
                              description,
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                height: 1.5,
                              ),
                            ),

                            const SizedBox(height: 16),

                            Row(
                              children: [
                                const Icon(
                                  Icons.star,
                                  color: gold,
                                  size: 20,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    color: navy,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Spacer(),
                                const Text(
                                  'Per night',
                                  style: TextStyle(
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: cream,
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    color: navy,
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Comfortable stay guaranteed',
                                    style: TextStyle(
                                      color: navy,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Select hotel button
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _isSelectingHotel
                                    ? null
                                    : () => _selectHotel(
                                          hotelId,
                                          hotel,
                                        ),
                                icon: _isSelectingHotel
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child:
                                            CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.check_circle_outline,
                                      ),
                                label: Text(
                                  _isSelectingHotel
                                      ? 'Selecting Hotel...'
                                      : 'Select This Hotel',
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: navy,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 20),

            Center(
              child: Text(
                'Thank you for choosing us',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
