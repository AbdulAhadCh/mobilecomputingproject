import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final Set<Marker> _markers = {};
  bool _isLoading = true;
  GoogleMapController? _mapController;

  static const _initialCameraPosition = CameraPosition(
    target: LatLng(9.0820, 8.6753), // Centered on Nigeria
    zoom: 6,
  );

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  void _fetchRequests() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('requests')
          .where('status', isEqualTo: 'Pending')
          .get();

      final newMarkers = snapshot.docs
          .map((doc) {
            final data = doc.data();

            // Check for latitude and longitude fields
            if (!data.containsKey('latitude') ||
                !data.containsKey('longitude')) {
              return null; // Skip this request if location is missing
            }

            final latitude = data['latitude'];
            final longitude = data['longitude'];

            // Ensure coordinates are valid numbers
            if (latitude is! num || longitude is! num) {
              return null; // Skip if coordinates are not numbers
            }

            final String bloodGroup = data['bloodGroup'] ?? 'N/A';
            final String hospital = data['hospital'] ?? 'N/A';

            return Marker(
              markerId: MarkerId(doc.id),
              position: LatLng(latitude.toDouble(), longitude.toDouble()),
              infoWindow: InfoWindow(
                title: 'Blood Group: $bloodGroup',
                snippet: 'Location: $hospital',
              ),
            );
          })
          .whereType<Marker>()
          .toSet(); // Filter out any null markers

      // Move camera to the first marker if available
      if (newMarkers.isNotEmpty) {
        final firstMarkerPosition = newMarkers.first.position;
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(firstMarkerPosition, 14),
        );
      }

      if (mounted) {
        setState(() {
          _markers.addAll(newMarkers);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error fetching requests: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Blood Requests Map')),
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: (controller) => _mapController = controller,
            initialCameraPosition: _initialCameraPosition,
            markers: _markers,
          ),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
