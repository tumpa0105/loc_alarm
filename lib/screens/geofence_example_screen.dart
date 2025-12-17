import 'package:flutter/material.dart';
import '../services/native_geofence_service.dart';

/// Example screen demonstrating how to use native geofencing
class GeofenceExampleScreen extends StatefulWidget {
  const GeofenceExampleScreen({Key? key}) : super(key: key);

  @override
  State<GeofenceExampleScreen> createState() => _GeofenceExampleScreenState();
}

class _GeofenceExampleScreenState extends State<GeofenceExampleScreen> {
  final TextEditingController _latController = TextEditingController(text: '37.7749');
  final TextEditingController _lngController = TextEditingController(text: '-122.4194');
  final TextEditingController _radiusController = TextEditingController(text: '100');
  final TextEditingController _nameController = TextEditingController(text: 'San Francisco');
  
  int _activeGeofenceCount = 0;
  List<GeofenceEvent> _recentEvents = [];
  bool _hasPermissions = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    _loadGeofenceCount();
    
    // Listen to geofence events
    NativeGeofenceService.eventStream.listen((event) {
      setState(() {
        _recentEvents.insert(0, event);
        if (_recentEvents.length > 5) {
          _recentEvents = _recentEvents.sublist(0, 5);
        }
      });
      
      // Show snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              event.isEntering 
                ? '🎯 Entered: ${event.alarmName}'
                : '👋 Exited: ${event.alarmName}'
            ),
            backgroundColor: event.isEntering ? Colors.green : Colors.orange,
          ),
        );
      }
    });
  }

  Future<void> _checkPermissions() async {
    final hasPerms = await NativeGeofenceService.checkPermissions();
    setState(() {
      _hasPermissions = hasPerms;
    });
  }

  Future<void> _requestPermissions() async {
    final granted = await NativeGeofenceService.requestPermissions();
    setState(() {
      _hasPermissions = granted;
    });
    
    if (granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Permissions granted!'), backgroundColor: Colors.green),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Permissions denied'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _loadGeofenceCount() async {
    final count = await NativeGeofenceService.getActiveGeofenceCount();
    setState(() {
      _activeGeofenceCount = count;
    });
  }

  Future<void> _startGeofence() async {
    if (!_hasPermissions) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Please grant permissions first'), backgroundColor: Colors.orange),
      );
      return;
    }

    final lat = double.tryParse(_latController.text);
    final lng = double.tryParse(_lngController.text);
    final radius = double.tryParse(_radiusController.text);
    final name = _nameController.text;

    if (lat == null || lng == null || radius == null || name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Invalid input'), backgroundColor: Colors.red),
      );
      return;
    }

    final id = 'geofence_${DateTime.now().millisecondsSinceEpoch}';
    final success = await NativeGeofenceService.startGeofence(
      id: id,
      latitude: lat,
      longitude: lng,
      radius: radius,
      alarmId: id,
      alarmName: name,
    );

    if (success) {
      await _loadGeofenceCount();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ Geofence started: $name'), backgroundColor: Colors.green),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ Failed to start geofence'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _stopAllGeofences() async {
    final success = await NativeGeofenceService.stopAllGeofences();
    
    if (success) {
      await _loadGeofenceCount();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ All geofences stopped'), backgroundColor: Colors.green),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Native Geofencing Example'),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Permission Status
            Card(
              color: _hasPermissions ? Colors.green[50] : Colors.red[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(
                      _hasPermissions ? Icons.check_circle : Icons.error,
                      color: _hasPermissions ? Colors.green : Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _hasPermissions 
                        ? 'Permissions Granted'
                        : 'Permissions Required',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _hasPermissions ? Colors.green[900] : Colors.red[900],
                      ),
                    ),
                    if (!_hasPermissions) ...[
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _requestPermissions,
                        icon: const Icon(Icons.lock_open),
                        label: const Text('Request Permissions'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Active Geofence Count
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.my_location, size: 32, color: Colors.blue),
                    const SizedBox(width: 12),
                    Text(
                      'Active Geofences: $_activeGeofenceCount',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Input Form
            const Text('Create New Geofence', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Alarm Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.label),
              ),
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: _latController,
              decoration: const InputDecoration(
                labelText: 'Latitude',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.place),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: _lngController,
              decoration: const InputDecoration(
                labelText: 'Longitude',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.place),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: _radiusController,
              decoration: const InputDecoration(
                labelText: 'Radius (meters)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.radar),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            
            // Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _hasPermissions ? _startGeofence : null,
                    icon: const Icon(Icons.add_location),
                    label: const Text('Start Geofence'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _activeGeofenceCount > 0 ? _stopAllGeofences : null,
                    icon: const Icon(Icons.stop),
                    label: const Text('Stop All'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Recent Events
            const Text('Recent Events', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            
            if (_recentEvents.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text('No events yet', style: TextStyle(color: Colors.grey)),
                  ),
                ),
              )
            else
              ..._recentEvents.map((event) => Card(
                child: ListTile(
                  leading: Icon(
                    event.isEntering ? Icons.login : Icons.logout,
                    color: event.isEntering ? Colors.green : Colors.orange,
                  ),
                  title: Text(event.alarmName ?? 'Unknown'),
                  subtitle: Text(
                    '${event.isEntering ? "Entered" : "Exited"} at ${event.dateTime.toLocal().toString().substring(11, 19)}'
                  ),
                  trailing: Text(
                    event.dateTime.toLocal().toString().substring(0, 10),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              )).toList(),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    _radiusController.dispose();
    _nameController.dispose();
    super.dispose();
  }
}
