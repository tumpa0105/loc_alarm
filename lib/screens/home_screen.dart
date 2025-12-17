import 'package:flutter/material.dart';
import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../models/geo_alarm.dart';
import '../services/alarm_manager_service.dart';
import 'add_edit_alarm_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AlarmManagerService _alarmManager = AlarmManagerService();
  List<GeoAlarm> _alarms = [];
  bool _isLoading = true;
  Position? _currentPosition;
  Set<String> _ringingAlarms = {};
  StreamSubscription<Set<String>>? _ringingSub;

  @override
  void initState() {
    super.initState();
    _initializeApp();
    // Listen for ringing alarms to update UI
    _ringingSub = _alarmManager.ringingAlarms.listen((ids) {
      setState(() => _ringingAlarms = ids);
    });
  }

  Future<void> _initializeApp() async {
    await _alarmManager.initialize();
    await _loadAlarms();
    await _loadCurrentLocation();
  }

  Future<void> _loadAlarms() async {
    final alarms = await _alarmManager.getAllAlarms();
    setState(() {
      _alarms = alarms;
      _isLoading = false;
    });
  }

  Future<void> _loadCurrentLocation() async {
    final position = await _alarmManager.getCurrentLocation();
    setState(() {
      _currentPosition = position;
    });
  }

  Future<void> _navigateToAddEditAlarm({GeoAlarm? alarm}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditAlarmScreen(
          alarm: alarm,
          currentPosition: _currentPosition,
        ),
      ),
    );

    if (result == true) {
      await _loadAlarms();
    }
  }

  Future<void> _deleteAlarm(String alarmId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Alarm'),
        content: const Text('Are you sure you want to delete this alarm?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _alarmManager.deleteAlarm(alarmId);
      await _loadAlarms();
    }
  }

  Future<void> _toggleAlarm(GeoAlarm alarm) async {
    await _alarmManager.toggleAlarm(alarm.id, !alarm.isActive);
    await _loadAlarms();
  }

  Future<void> _stopAlarmSound() async {
    await _alarmManager.stopAlarmSound();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alarm sound stopped')),
    );
  }

  Future<void> _stopAlarmFor(GeoAlarm alarm) async {
    await _alarmManager.stopAlarmFor(alarm.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Stopped "${alarm.name}"')),
    );
    await _loadAlarms();
  }

  Future<void> _snoozeAlarmFor(GeoAlarm alarm) async {
    await _alarmManager.snoozeAlarm(alarm.id, const Duration(minutes: 1));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Snoozed "${alarm.name}" for 1 minute')),
    );
    await _loadAlarms();
  }

  String _formatDistance(GeoAlarm alarm) {
    if (_currentPosition == null) {
      return 'Location unavailable';
    }

    final distance = Geolocator.distanceBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      alarm.latitude,
      alarm.longitude,
    );

    if (distance < 1000) {
      return '${distance.toStringAsFixed(0)} m away';
    } else {
      return '${(distance / 1000).toStringAsFixed(1)} km away';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Geo Alarm'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          // Debug button
          IconButton(
            icon: const Icon(Icons.bug_report),
            onPressed: () {
              Navigator.pushNamed(context, '/debug');
            },
            tooltip: 'Debug',
          ),
          IconButton(
            icon: const Icon(Icons.stop_circle),
            onPressed: _stopAlarmSound,
            tooltip: 'Stop Alarm Sound',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              setState(() => _isLoading = true);
              await _loadAlarms();
              await _loadCurrentLocation();
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Debug status banner
                if (_ringingAlarms.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    color: Colors.red[600],
                    child: Row(
                      children: [
                        const Icon(Icons.alarm, color: Colors.white),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '🚨 ALARM RINGING (${_ringingAlarms.length})',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _stopAlarmSound,
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.white),
                          child: const Text('STOP'),
                        ),
                      ],
                    ),
                  ),
                
                // Status info
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  color: Colors.blue[50],
                  child: Row(
                    children: [
                      Icon(
                        _alarmManager.isUsingNativeGeofencing 
                          ? Icons.radar 
                          : Icons.gps_fixed,
                        size: 16,
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _alarmManager.isUsingNativeGeofencing
                          ? 'Native Geofencing'
                          : 'Location Tracking (Polling)',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const Spacer(),
                      if (_currentPosition != null)
                        Text(
                          'Lat: ${_currentPosition!.latitude.toStringAsFixed(4)}',
                          style: const TextStyle(fontSize: 10, fontFamily: 'monospace'),
                        ),
                    ],
                  ),
                ),
                
                // Alarms list
                Expanded(
                  child: _alarms.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No alarms yet',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap + to create your first location alarm',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                )
                : ListView.builder(
                  itemCount: _alarms.length,
                  padding: const EdgeInsets.all(8),
                  itemBuilder: (context, index) {
                    final alarm = _alarms[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: alarm.isActive
                              ? Colors.green
                              : Colors.grey,
                          child: Icon(
                            alarm.isActive
                                ? Icons.alarm_on
                                : Icons.alarm_off,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(
                          alarm.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text('Radius: ${alarm.radius.toStringAsFixed(0)} m'),
                            Text(_formatDistance(alarm)),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: _ringingAlarms.contains(alarm.id)
                              ? [
                                  TextButton.icon(
                                    onPressed: () => _stopAlarmFor(alarm),
                                    icon: const Icon(Icons.stop),
                                    label: const Text('Stop'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _snoozeAlarmFor(alarm),
                                    icon: const Icon(Icons.snooze),
                                    label: const Text('Snooze 1m'),
                                  ),
                                ]
                              : [
                                  Switch(
                                    value: alarm.isActive,
                                    onChanged: (value) => _toggleAlarm(alarm),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _navigateToAddEditAlarm(alarm: alarm);
                                      } else if (value == 'delete') {
                                        _deleteAlarm(alarm.id);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Row(
                                          children: [
                                            Icon(Icons.edit, size: 20),
                                            SizedBox(width: 8),
                                            Text('Edit'),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(Icons.delete,
                                                size: 20, color: Colors.red),
                                            SizedBox(width: 8),
                                            Text('Delete',
                                                style: TextStyle(color: Colors.red)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddEditAlarm(),
        tooltip: 'Add Alarm',
        child: const Icon(Icons.add),
      ),
    );
  }

  @override
  void dispose() {
    _ringingSub?.cancel();
    _alarmManager.dispose();
    super.dispose();
  }
}
