import 'package:flutter/material.dart';
import '../services/alarm_manager_service.dart';
import '../services/location_service.dart';
import '../models/geo_alarm.dart';
import 'package:geolocator/geolocator.dart';

/// Debug screen to test alarm functionality
class DebugAlarmScreen extends StatefulWidget {
  const DebugAlarmScreen({Key? key}) : super(key: key);

  @override
  State<DebugAlarmScreen> createState() => _DebugAlarmScreenState();
}

class _DebugAlarmScreenState extends State<DebugAlarmScreen> {
  final AlarmManagerService _alarmManager = AlarmManagerService();
  final LocationService _locationService = LocationService();
  Position? _currentPosition;
  bool _isInitialized = false;
  List<String> _logs = [];
  
  @override
  void initState() {
    super.initState();
    _initialize();
  }
  
  Future<void> _initialize() async {
    _addLog('Initializing AlarmManagerService...');
    await _alarmManager.initialize();
    _addLog('AlarmManagerService initialized');
    _addLog('Using native geofencing: ${_alarmManager.isUsingNativeGeofencing}');
    
    _addLog('Getting current location...');
    _currentPosition = await _locationService.getCurrentLocation();
    if (_currentPosition != null) {
      _addLog('Current location: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}');
    } else {
      _addLog('Failed to get current location');
    }
    
    final alarms = await _alarmManager.getAllAlarms();
    _addLog('Found ${alarms.length} total alarms (${alarms.where((a) => a.isActive).length} active)');
    
    setState(() => _isInitialized = true);
  }
  
  void _addLog(String message) {
    setState(() {
      _logs.insert(0, '${DateTime.now().toString().substring(11, 19)} - $message');
      if (_logs.length > 20) _logs = _logs.sublist(0, 20);
    });
    print(message);
  }
  
  Future<void> _createTestAlarm() async {
    if (_currentPosition == null) {
      _addLog('❌ No current position available');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable location first')),
      );
      return;
    }
    
    // Create alarm 50 meters away from current location
    final alarm = GeoAlarm(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: 'Test Alarm (50m away)',
      latitude: _currentPosition!.latitude + 0.0005, // ~50m north
      longitude: _currentPosition!.longitude,
      radius: 100.0,
      isActive: true,
      createdAt: DateTime.now(),
    );
    
    _addLog('Creating test alarm: ${alarm.name}');
    await _alarmManager.addAlarm(alarm);
    _addLog('✅ Test alarm created with radius ${alarm.radius}m');
    
    final distance = _locationService.calculateDistance(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      alarm.latitude,
      alarm.longitude,
    );
    _addLog('Distance to alarm: ${distance.toStringAsFixed(0)}m');
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Test alarm created ${distance.toStringAsFixed(0)}m away')),
    );
  }
  
  Future<void> _createAlarmHere() async {
    if (_currentPosition == null) {
      _addLog('❌ No current position available');
      return;
    }
    
    // Create alarm at current location
    final alarm = GeoAlarm(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: 'Test Alarm HERE',
      latitude: _currentPosition!.latitude,
      longitude: _currentPosition!.longitude,
      radius: 100.0,
      isActive: true,
      createdAt: DateTime.now(),
    );
    
    _addLog('Creating test alarm at current location');
    await _alarmManager.addAlarm(alarm);
    _addLog('✅ Test alarm created - should trigger immediately!');
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Test alarm created HERE - should trigger now!'),
        backgroundColor: Colors.green,
      ),
    );
  }
  
  Future<void> _refreshLocation() async {
    _addLog('Refreshing location...');
    _currentPosition = await _locationService.getCurrentLocation();
    if (_currentPosition != null) {
      _addLog('Location updated: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}');
    } else {
      _addLog('Failed to get location');
    }
  }
  
  Future<void> _requestPermissions() async {
    _addLog('Requesting location permissions...');
    final granted = await _locationService.requestLocationPermission();
    _addLog(granted ? '✅ Permissions granted' : '❌ Permissions denied');
  }
  
  Future<void> _deleteAllAlarms() async {
    _addLog('Deleting all alarms...');
    final alarms = await _alarmManager.getAllAlarms();
    for (final alarm in alarms) {
      await _alarmManager.deleteAlarm(alarm.id);
    }
    _addLog('✅ Deleted ${alarms.length} alarms');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Alarm System'),
        backgroundColor: Colors.orange,
      ),
      body: _isInitialized
          ? Column(
              children: [
                // Status panel
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Colors.blue[50],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'System Status',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text('Native Geofencing: ${_alarmManager.isUsingNativeGeofencing ? "✅ ENABLED" : "❌ DISABLED"}'),
                      if (_currentPosition != null) ...[
                        Text('Location: ${_currentPosition!.latitude.toStringAsFixed(6)}, ${_currentPosition!.longitude.toStringAsFixed(6)}'),
                        Text('Accuracy: ±${_currentPosition!.accuracy.toStringAsFixed(0)}m'),
                      ] else
                        const Text('Location: Not available'),
                    ],
                  ),
                ),
                
                // Action buttons
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _refreshLocation,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Refresh Location'),
                      ),
                      ElevatedButton.icon(
                        onPressed: _requestPermissions,
                        icon: const Icon(Icons.lock_open),
                        label: const Text('Request Permissions'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                      ),
                      ElevatedButton.icon(
                        onPressed: _createAlarmHere,
                        icon: const Icon(Icons.add_location),
                        label: const Text('Create Alarm HERE'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      ),
                      ElevatedButton.icon(
                        onPressed: _createTestAlarm,
                        icon: const Icon(Icons.add_location_alt),
                        label: const Text('Create Alarm 50m Away'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                      ),
                      ElevatedButton.icon(
                        onPressed: _deleteAllAlarms,
                        icon: const Icon(Icons.delete_sweep),
                        label: const Text('Delete All Alarms'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      ),
                    ],
                  ),
                ),
                
                const Divider(),
                
                // Logs
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    'System Logs',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _logs.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          _logs[index].contains('❌') ? Icons.error :
                          _logs[index].contains('✅') ? Icons.check_circle :
                          _logs[index].contains('⚠️') ? Icons.warning :
                          Icons.info,
                          size: 16,
                          color: _logs[index].contains('❌') ? Colors.red :
                                 _logs[index].contains('✅') ? Colors.green :
                                 _logs[index].contains('⚠️') ? Colors.orange :
                                 Colors.blue,
                        ),
                        title: Text(
                          _logs[index],
                          style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
  
  @override
  void dispose() {
    _alarmManager.dispose();
    super.dispose();
  }
}
