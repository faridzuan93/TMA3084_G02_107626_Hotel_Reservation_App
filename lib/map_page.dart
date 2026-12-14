import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();

  static const Color navy = Color(0xFF17263C);
  static const Color gold = Color(0xFFC9A96A);

  static const LatLng fcSitLocation = LatLng(1.468310, 110.428988);

  LatLng? _currentLocation;
  bool _isLocating = false;

  Future<void> _locateMe() async {
    setState(() => _isLocating = true);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _showMessage('Please enable your location service.');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        _showMessage('Location permission was denied.');
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        _showMessage(
          'Location permission permanently denied. '
          'Please enable it in app settings.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition();

      final location = LatLng(position.latitude, position.longitude);

      setState(() => _currentLocation = location);

      _mapController.move(location, 15);

      _showNearestHotel(location);
    } catch (e) {
      _showMessage('Unable to get your location: $e');
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  void _showNearestHotel(LatLng location) {
    FirebaseFirestore.instance
        .collection('hotels')
        .get()
        .then((snapshot) {
          if (snapshot.docs.isEmpty) return;

          final distance = const Distance();

          QueryDocumentSnapshot<Map<String, dynamic>>? nearest;
          double shortestDistance = double.infinity;

          for (final hotel in snapshot.docs) {
            final data = hotel.data();

            final lat = (data['latitude'] as num?)?.toDouble();
            final lng = (data['longitude'] as num?)?.toDouble();

            if (lat == null || lng == null) continue;

            final hotelLocation = LatLng(lat, lng);
            final metres = distance.as(
              LengthUnit.Meter,
              location,
              hotelLocation,
            );

            if (metres < shortestDistance) {
              shortestDistance = metres;
              nearest = hotel;
            }
          }

          if (!mounted) return;

          if (nearest != null) {
            _showMessage(
              'Nearest hotel: ${nearest.data()['name'] ?? nearest.data()['hotelName'] ?? nearest.id} '
              '(${(shortestDistance / 1000).toStringAsFixed(2)} km away)',
            );
          }
        })
        .catchError((error) {
          if (mounted) {
            _showMessage('Unable to find nearby hotels.');
          }
        });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hotel Locations'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('hotels').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load hotel locations.'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final hotels = snapshot.data?.docs ?? [];

          return FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: fcSitLocation,
              initialZoom: 15,
              minZoom: 5,
              maxZoom: 19,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.lesson_08_widgets',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: fcSitLocation,
                    width: 120,
                    height: 60,
                    child: const Column(
                      children: [
                        Icon(Icons.school, color: Colors.blue, size: 32),
                        Text(
                          'FCSIT UNIMAS',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...hotels.map((hotel) {
                    final data = hotel.data();

                    final lat = (data['latitude'] as num?)?.toDouble();
                    final lng = (data['longitude'] as num?)?.toDouble();

                    if (lat == null || lng == null) {
                      return null;
                    }

                    final name = data['name'] ?? data['hotelName'] ?? hotel.id;

                    return Marker(
                      point: LatLng(lat, lng),
                      width: 140,
                      height: 65,
                      child: GestureDetector(
                        onTap: () {
                          _showMessage(name.toString());
                        },
                        child: Column(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 35,
                            ),
                            Container(
                              padding: const EdgeInsets.all(3),
                              color: Colors.white,
                              child: Text(
                                name.toString(),
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).whereType<Marker>(),
                  if (_currentLocation != null)
                    Marker(
                      point: _currentLocation!,
                      width: 45,
                      height: 45,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 32,
                      ),
                    ),
                ],
              ),
              SimpleAttributionLayer(
                builder: (context) {
                  return Container(
                    padding: const EdgeInsets.all(4),
                    color: Colors.white.withValues(alpha: 0.8),
                    child: const Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 10),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'zoomIn',
            tooltip: 'Zoom in',
            backgroundColor: Colors.white,
            foregroundColor: navy,
            onPressed: () {
              _mapController.move(
                _mapController.camera.center,
                _mapController.camera.zoom + 1,
              );
            },
            child: const Icon(Icons.add),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.small(
            heroTag: 'zoomOut',
            tooltip: 'Zoom out',
            backgroundColor: Colors.white,
            foregroundColor: navy,
            onPressed: () {
              _mapController.move(
                _mapController.camera.center,
                _mapController.camera.zoom - 1,
              );
            },
            child: const Icon(Icons.remove),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'locateMe',
            tooltip: 'Locate Me',
            backgroundColor: gold,
            foregroundColor: navy,
            onPressed: _isLocating ? null : _locateMe,
            child: _isLocating
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
          ),
        ],
      ),
    );
  }
}
