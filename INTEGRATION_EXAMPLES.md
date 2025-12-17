// EXAMPLE: How to integrate native geofencing into your existing home screen

// Add this import
import 'package:geo_alarm/screens/geofence_example_screen.dart';
import 'package:geo_alarm/services/native_geofence_service.dart';

// Add this to your initState in home_screen.dart
@override
void initState() {
  super.initState();
  
  // Initialize native geofencing
  NativeGeofenceService.initialize();
  
  // Listen for geofence events
  NativeGeofenceService.eventStream.listen((event) {
    // Handle geofence events in your UI
    if (event.isEntering) {
      // Show alarm UI or trigger alarm sound
      print('Alarm triggered: ${event.alarmName}');
    }
  });
}

// Add this button to navigate to the example screen
FloatingActionButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const GeofenceExampleScreen(),
      ),
    );
  },
  child: const Icon(Icons.location_on),
  tooltip: 'Test Geofencing',
)

// OR add this to your drawer/menu
ListTile(
  leading: const Icon(Icons.location_on),
  title: const Text('Test Native Geofencing'),
  onTap: () {
    Navigator.pop(context); // Close drawer
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const GeofenceExampleScreen(),
      ),
    );
  },
)

// ============================================================
// OPTION 1: Quick Test Function
// ============================================================
// Add this function to quickly test geofencing

Future<void> testQuickGeofence() async {
  // Check permissions
  bool hasPerms = await NativeGeofenceService.checkPermissions();
  
  if (!hasPerms) {
    hasPerms = await NativeGeofenceService.requestPermissions();
    if (!hasPerms) {
      print('Permissions denied');
      return;
    }
  }
  
  // Start a test geofence at San Francisco
  bool success = await NativeGeofenceService.startGeofence(
    id: 'quick_test',
    latitude: 37.7749,
    longitude: -122.4194,
    radius: 100.0,
    alarmName: 'Quick Test',
  );
  
  if (success) {
    print('Test geofence started! Close the app and use mock location.');
  }
}

// ============================================================
// OPTION 2: Integrate with Existing AlarmManagerService
// ============================================================
// Your existing alarm code automatically uses native geofencing!
// Just make sure to request permissions first:

Future<void> setupAlarmWithNativeGeofencing() async {
  final alarmManager = AlarmManagerService();
  await alarmManager.initialize();
  
  // Request native geofencing permissions
  bool granted = await alarmManager.requestNativeGeofencingPermissions();
  
  if (granted) {
    print('Native geofencing enabled!');
    print('Using native: ${alarmManager.isUsingNativeGeofencing}');
  }
  
  // Now when you add alarms, they automatically use native geofencing
  final alarm = GeoAlarm(
    id: DateTime.now().millisecondsSinceEpoch.toString(),
    name: 'My Alarm',
    latitude: 37.7749,
    longitude: -122.4194,
    radius: 150.0,
    isActive: true,
  );
  
  await alarmManager.addAlarm(alarm);
  // This alarm now uses native geofencing automatically!
}

// ============================================================
// OPTION 3: Add Permission Request to Onboarding
// ============================================================
// Add this to your app's first-run or settings screen

Future<void> requestAllPermissions(BuildContext context) async {
  // Request permissions
  final granted = await NativeGeofenceService.requestPermissions();
  
  if (granted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Background location enabled! Alarms will work even when app is closed.'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 5),
      ),
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('⚠️ Background location denied. Alarms only work when app is open.'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 5),
      ),
    );
  }
}

// Add a settings tile
ListTile(
  leading: const Icon(Icons.settings),
  title: const Text('Enable Background Location'),
  subtitle: const Text('Required for alarms when app is closed'),
  trailing: FutureBuilder<bool>(
    future: NativeGeofenceService.checkPermissions(),
    builder: (context, snapshot) {
      if (snapshot.data == true) {
        return const Icon(Icons.check_circle, color: Colors.green);
      }
      return const Icon(Icons.error, color: Colors.orange);
    },
  ),
  onTap: () => requestAllPermissions(context),
)

// ============================================================
// OPTION 4: Show Native Geofencing Status
// ============================================================
// Add this widget to show if native geofencing is active

class GeofencingStatusWidget extends StatelessWidget {
  const GeofencingStatusWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: NativeGeofenceService.getActiveGeofenceCount(),
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        
        if (count == 0) return const SizedBox.shrink();
        
        return Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.green[100],
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.green),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.my_location, color: Colors.green, size: 16),
              const SizedBox(width: 6),
              Text(
                'Monitoring $count location${count > 1 ? "s" : ""}',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// COMPLETE EXAMPLE: Updated Home Screen with Geofencing
// ============================================================

import 'package:flutter/material.dart';
import 'package:geo_alarm/services/alarm_manager_service.dart';
import 'package:geo_alarm/services/native_geofence_service.dart';
import 'package:geo_alarm/screens/geofence_example_screen.dart';

class HomeScreenWithGeofencing extends StatefulWidget {
  const HomeScreenWithGeofencing({Key? key}) : super(key: key);

  @override
  State<HomeScreenWithGeofencing> createState() => _HomeScreenWithGeofencingState();
}

class _HomeScreenWithGeofencingState extends State<HomeScreenWithGeofencing> {
  final AlarmManagerService _alarmManager = AlarmManagerService();
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    // Initialize alarm manager
    await _alarmManager.initialize();
    
    // Initialize native geofencing
    await NativeGeofenceService.initialize();
    
    // Listen for geofence events
    NativeGeofenceService.eventStream.listen((event) {
      if (mounted && event.isEntering) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🚨 Alarm: ${event.alarmName}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    });
    
    setState(() => _isInitialized = true);
  }

  Future<void> _enableNativeGeofencing() async {
    final granted = await _alarmManager.requestNativeGeofencingPermissions();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(granted 
            ? '✅ Native geofencing enabled!'
            : '❌ Permissions denied'),
          backgroundColor: granted ? Colors.green : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Geo Alarm'),
        actions: [
          // Status indicator
          FutureBuilder<int>(
            future: NativeGeofenceService.getActiveGeofenceCount(),
            builder: (context, snapshot) {
              final count = snapshot.data ?? 0;
              if (count == 0) return const SizedBox.shrink();
              
              return Center(
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Chip(
                    avatar: const Icon(Icons.my_location, size: 16),
                    label: Text('$count'),
                    backgroundColor: Colors.green[100],
                  ),
                ),
              );
            },
          ),
          
          // Test button
          IconButton(
            icon: const Icon(Icons.science),
            tooltip: 'Test Geofencing',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const GeofenceExampleScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Permission banner
          FutureBuilder<bool>(
            future: NativeGeofenceService.checkPermissions(),
            builder: (context, snapshot) {
              if (snapshot.data == true) return const SizedBox.shrink();
              
              return MaterialBanner(
                content: const Text(
                  'Enable background location for alarms to work when app is closed',
                ),
                leading: const Icon(Icons.location_off),
                actions: [
                  TextButton(
                    onPressed: _enableNativeGeofencing,
                    child: const Text('Enable'),
                  ),
                ],
                backgroundColor: Colors.orange[100],
              );
            },
          ),
          
          // Your existing content
          Expanded(
            child: Center(
              child: Text('Your existing home screen content here'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _alarmManager.dispose();
    super.dispose();
  }
}

// ============================================================
// That's it! Your app now has native geofencing! 🎉
// ============================================================
