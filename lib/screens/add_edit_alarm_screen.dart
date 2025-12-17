import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../models/geo_alarm.dart';
import '../services/alarm_manager_service.dart';

class AddEditAlarmScreen extends StatefulWidget {
  final GeoAlarm? alarm;
  final Position? currentPosition;

  const AddEditAlarmScreen({
    super.key,
    this.alarm,
    this.currentPosition,
  });

  @override
  State<AddEditAlarmScreen> createState() => _AddEditAlarmScreenState();
}

class _AddEditAlarmScreenState extends State<AddEditAlarmScreen> {
  final AlarmManagerService _alarmManager = AlarmManagerService();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _radiusController = TextEditingController();
  final MapController _mapController = MapController();

  late LatLng _selectedLocation;
  double _radius = 100; // Default radius in meters
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeScreen();
  }

  void _initializeScreen() {
    if (widget.alarm != null) {
      // Editing existing alarm
      _nameController.text = widget.alarm!.name;
      _radiusController.text = widget.alarm!.radius.toStringAsFixed(0);
      _selectedLocation = LatLng(widget.alarm!.latitude, widget.alarm!.longitude);
      _radius = widget.alarm!.radius;
    } else {
      // Creating new alarm - use current location or default
      if (widget.currentPosition != null) {
        _selectedLocation = LatLng(
          widget.currentPosition!.latitude,
          widget.currentPosition!.longitude,
        );
      } else {
        // Default to a location (you can change this)
        _selectedLocation = LatLng(0, 0);
      }
      _radiusController.text = '100';
    }
  }

  Future<void> _saveAlarm() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an alarm name')),
      );
      return;
    }

    final radius = double.tryParse(_radiusController.text);
    if (radius == null || radius <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid radius')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (widget.alarm != null) {
        // Update existing alarm
        final updatedAlarm = widget.alarm!.copyWith(
          name: _nameController.text,
          latitude: _selectedLocation.latitude,
          longitude: _selectedLocation.longitude,
          radius: radius,
        );
        await _alarmManager.updateAlarm(updatedAlarm);
      } else {
        // Create new alarm
        final newAlarm = GeoAlarm(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: _nameController.text,
          latitude: _selectedLocation.latitude,
          longitude: _selectedLocation.longitude,
          radius: radius,
          isActive: true,
          createdAt: DateTime.now(),
        );
        await _alarmManager.addAlarm(newAlarm);
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving alarm: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isLoading = true);

    final position = await _alarmManager.getCurrentLocation();

    if (position != null) {
      setState(() {
        _selectedLocation = LatLng(position.latitude, position.longitude);
        _mapController.move(_selectedLocation, 15);
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to get current location. Check permissions.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.alarm != null ? 'Edit Alarm' : 'Add Alarm'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Map
          Expanded(
            flex: 2,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _selectedLocation,
                    initialZoom: 15,
                    onTap: (tapPosition, point) {
                      setState(() {
                        _selectedLocation = point;
                      });
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.geo_alarm',
                    ),
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: _selectedLocation,
                          radius: _radius,
                          useRadiusInMeter: true,
                          color: Colors.blue.withOpacity(0.3),
                          borderColor: Colors.blue,
                          borderStrokeWidth: 2,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _selectedLocation,
                          width: 40,
                          height: 40,
                          child: const Icon(
                            Icons.location_pin,
                            color: Colors.red,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 16,
                  right: 16,
                  child: FloatingActionButton.small(
                    heroTag: 'current_location',
                    onPressed: _useCurrentLocation,
                    child: const Icon(Icons.my_location),
                  ),
                ),
              ],
            ),
          ),
          // Form
          Expanded(
            flex: 1,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Alarm Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.label),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _radiusController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Radius (meters)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.radio_button_unchecked),
                      helperText: 'Distance from location to trigger alarm',
                    ),
                    onChanged: (value) {
                      final newRadius = double.tryParse(value);
                      if (newRadius != null && newRadius > 0) {
                        setState(() {
                          _radius = newRadius;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveAlarm,
                    icon: const Icon(Icons.save),
                    label: Text(widget.alarm != null ? 'Update Alarm' : 'Save Alarm'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap on the map to select alarm location',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _radiusController.dispose();
    super.dispose();
  }
}
