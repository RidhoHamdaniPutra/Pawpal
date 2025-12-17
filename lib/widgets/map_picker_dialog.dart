import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:pawpal/services/location_service.dart';
import 'package:pawpal/theme/theme.dart';

class MapPickerDialog extends StatefulWidget {
  final Function(LatLng latLng, String cityName) onLocationSelected;
  final LatLng? initialLocation;

  const MapPickerDialog({
    super.key,
    required this.onLocationSelected,
    this.initialLocation,
  });

  @override
  State<MapPickerDialog> createState() => _MapPickerDialogState();
}

class _MapPickerDialogState extends State<MapPickerDialog> {
  late MapController mapController;
  late LatLng selectedLocation;
  String? selectedCityName;
  bool _isLoading = false;

  String _normalizeCityName(String name) {
    var n = name.trim();
    // Remove common Indonesian prefixes
    for (final prefix in const [
      'Kota ',
      'Kota.',
      'Kabupaten ',
      'Kab. ',
      'Kab ',
      'Kab.',
    ]) {
      if (n.toLowerCase().startsWith(prefix.toLowerCase())) {
        n = n.substring(prefix.length).trim();
        break;
      }
    }
    // Also remove duplicated wording like 'Kota Padang' -> 'Padang'
    if (n.toLowerCase().startsWith('kota ')) {
      n = n.substring(5).trim();
    }
    return n;
  }

  @override
  void initState() {
    super.initState();
    mapController = MapController();
    // Default to Indonesia center or provided initial location
    selectedLocation =
        widget.initialLocation ?? const LatLng(-6.2088, 106.8456); // Jakarta
    _getCityName();
  }

  Future<void> _getCityName() async {
    setState(() => _isLoading = true);
    final cityName = await LocationService.getCityNameFromCoordinates(
      selectedLocation.latitude,
      selectedLocation.longitude,
    );
    setState(() {
      selectedCityName = cityName == null ? null : _normalizeCityName(cityName);
      _isLoading = false;
    });
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isLoading = true);
    try {
      final position = await LocationService.getCurrentLocation();
      if (position != null) {
        setState(() {
          selectedLocation = LatLng(position.latitude, position.longitude);
        });
        mapController.move(selectedLocation, 15);
        await _getCityName();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tidak bisa mendapatkan lokasi saat ini'),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error using current location: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Dialog pemilih lokasi (OpenStreetMap)
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Peta interaktif
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: mapController,
                  options: MapOptions(
                    initialCenter: selectedLocation,
                    initialZoom: 13,
                    onTap: (tapPosition, point) {
                      setState(() {
                        selectedLocation = point;
                      });
                      _getCityName();
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.pawpal',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: selectedLocation,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Tombol lokasi saya
                Positioned(
                  top: 12,
                  right: 12,
                  child: FloatingActionButton.small(
                    backgroundColor: Colors.white,
                    onPressed: _useCurrentLocation,
                    child: const Icon(Icons.my_location, color: Colors.black),
                  ),
                ),
                // Badge koordinat
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      'Lat: ${selectedLocation.latitude.toStringAsFixed(4)}, Lng: ${selectedLocation.longitude.toStringAsFixed(4)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Informasi lokasi + aksi
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (selectedCityName != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F3EF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Text(
                      selectedCityName ?? 'Memuat...',
                      style: bodyText.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF263230),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey.shade300,
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Batal',
                          style: bodyText.copyWith(color: Colors.black87),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2B8F7A),
                        ),
                        onPressed: selectedCityName != null
                            ? () {
                                Navigator.pop(context);
                                widget.onLocationSelected(
                                  selectedLocation,
                                  selectedCityName!,
                                );
                              }
                            : null,
                        child: Text(
                          'Pilih Lokasi',
                          style: bodyText.copyWith(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
