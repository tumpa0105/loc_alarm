# Quick Start: Native Android Geofencing

This guide will get you up and running with native geofencing in 5 minutes.

## Step 1: Test the Example Screen

Add this import and route to your app:

```dart
import 'package:geo_alarm/screens/geofence_example_screen.dart';

// Navigate to example screen
Navigator.push(
  context,
  MaterialPageRoute(builder: (context) => const GeofenceExampleScreen()),
);
```

## Step 2: Request Permissions

1. Open the app
2. Tap "Request Permissions" button
3. Grant "Allow all the time" for location access
4. Grant notification permissions

## Step 3: Create Your First Geofence

Use the example form with these test values:

- **Alarm Name:** Home Alarm
- **Latitude:** (Your current latitude or 37.7749)
- **Longitude:** (Your current longitude or -122.4194)
- **Radius:** 100 (meters)

Tap "Start Geofence"

## Step 4: Test It

### Option A: Mock Location (Easy)

1. Enable Developer Options on Android
2. Install "Fake GPS Location" app
3. Set mock location to coordinates outside your geofence
4. Change mock location to inside your geofence
5. See notification!

### Option B: Real Movement (Requires walking)

1. Create geofence at a location 500m away
2. Close the app completely
3. Walk to that location
4. Notification will appear when you enter the zone

## Step 5: Verify Background Operation

1. Create a geofence
2. You'll see persistent notification: "🗺️ Geo Alarm Active - Monitoring 1 location"
3. Close the app (swipe from recent apps)
4. Notification remains - geofencing still active!
5. Enter the geofence area
6. Get alarm notification even though app was closed

## Using in Your Own Code

### Simple Example

```dart
import 'package:geo_alarm/services/native_geofence_service.dart';

// Initialize once at app start
await NativeGeofenceService.initialize();

// Request permissions
bool granted = await NativeGeofenceService.requestPermissions();

if (granted) {
  // Start monitoring a location
  await NativeGeofenceService.startGeofence(
    id: 'my_geofence',
    latitude: 37.7749,
    longitude: -122.4194,
    radius: 100.0,
    alarmName: 'My Location',
  );
  
  // Listen for events
  NativeGeofenceService.eventStream.listen((event) {
    print('Geofence triggered: ${event.alarmName}');
  });
}
```

### With AlarmManagerService

```dart
import 'package:geo_alarm/services/alarm_manager_service.dart';
import 'package:geo_alarm/models/geo_alarm.dart';

final alarmManager = AlarmManagerService();
await alarmManager.initialize();

// Request native geofencing permissions
await alarmManager.requestNativeGeofencingPermissions();

// Create alarm - automatically uses native geofencing
final alarm = GeoAlarm(
  id: DateTime.now().millisecondsSinceEpoch.toString(),
  name: 'Work',
  latitude: 37.7749,
  longitude: -122.4194,
  radius: 150.0,
  isActive: true,
);

await alarmManager.addAlarm(alarm);
```

## What You Should See

### 1. Persistent Service Notification
```
🗺️ Geo Alarm Active
Monitoring 1 location
```

### 2. When Entering Geofence
```
🚨 Geo Alarm Triggered!
You've entered the zone for: [Alarm Name]
```

### 3. In the App
- Green "Permissions Granted" card
- Active geofence count updates
- Recent events list shows entries/exits
- Snackbar notifications for events

## Troubleshooting

### "Permissions Required" won't go away

- Android 10+: Need to tap "Allow all the time"
- Check Settings → Apps → Geo Alarm → Permissions
- Background location must be "Allowed all the time"

### Geofence not triggering

- Radius too small: Use 100m minimum
- Not enough movement: Walk at least 200m
- Location accuracy: Make sure GPS is on (not just WiFi)
- Wait time: Can take 1-5 minutes to detect entry

### Service stops after closing app

- Check battery optimization settings
- Add app to "Don't optimize" list
- Some manufacturers (Xiaomi, Huawei) need special settings

## Complete Working Example

```dart
import 'package:flutter/material.dart';
import 'package:geo_alarm/services/native_geofence_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NativeGeofenceService.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: const GeofenceDemo(),
    );
  }
}

class GeofenceDemo extends StatefulWidget {
  const GeofenceDemo({Key? key}) : super(key: key);

  @override
  State<GeofenceDemo> createState() => _GeofenceDemoState();
}

class _GeofenceDemoState extends State<GeofenceDemo> {
  bool _isActive = false;

  @override
  void initState() {
    super.initState();
    
    // Listen for geofence events
    NativeGeofenceService.eventStream.listen((event) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Geofence ${event.isEntering ? "entered" : "exited"}!'),
        ),
      );
    });
  }

  Future<void> _startGeofence() async {
    // Request permissions
    final granted = await NativeGeofenceService.requestPermissions();
    if (!granted) return;

    // Start geofence at San Francisco
    final success = await NativeGeofenceService.startGeofence(
      id: 'demo_geofence',
      latitude: 37.7749,
      longitude: -122.4194,
      radius: 100.0,
      alarmName: 'San Francisco',
    );

    setState(() => _isActive = success);
  }

  Future<void> _stopGeofence() async {
    await NativeGeofenceService.stopGeofence('demo_geofence');
    setState(() => _isActive = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Geofence Demo')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _isActive ? 'Geofence Active ✅' : 'No Geofence ⭕',
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isActive ? _stopGeofence : _startGeofence,
              child: Text(_isActive ? 'Stop' : 'Start'),
            ),
          ],
        ),
      ),
    );
  }
}
```

## Key Points

✅ **Works when app closed** - Native implementation runs independently
✅ **Battery efficient** - Uses Google Play Services, not polling
✅ **Persistent** - Survives device restarts and app force-close
✅ **Reliable** - 100m+ radius, 1-5 minute detection time
✅ **Notifications** - Automatic alarm notifications on entry

## Next Steps

1. Read `NATIVE_GEOFENCING_GUIDE.md` for complete documentation
2. Customize notification appearance in `GeofenceBroadcastReceiver.kt`
3. Integrate with your existing alarm UI
4. Add geofence visualization on a map
5. Test on different Android versions and devices

Happy geofencing! 🗺️📍
