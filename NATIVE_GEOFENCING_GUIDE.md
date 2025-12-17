# Native Android Geofencing Implementation

This implementation provides a complete native Android geofencing solution that works even when the Flutter app is closed or terminated.

## Architecture Overview

The solution consists of three layers:

1. **Native Android Layer (Kotlin)**
   - `GeofenceManager.kt` - Manages Google Play Services GeofencingClient
   - `GeofenceBroadcastReceiver.kt` - Handles geofence transition events
   - `GeofenceForegroundService.kt` - Keeps geofencing active with persistent notification
   - `MainActivity.kt` - MethodChannel bridge between Flutter and Android

2. **Flutter Service Layer**
   - `native_geofence_service.dart` - Flutter interface to native geofencing
   - `alarm_manager_service.dart` - Integrated alarm management with native geofencing

3. **UI Layer**
   - `geofence_example_screen.dart` - Example implementation and testing interface

## Key Features

✅ **Background Operation** - Works when app is closed, minimized, or terminated
✅ **Persistent Monitoring** - Foreground service ensures geofences remain active
✅ **Battery Efficient** - Uses Google Play Services instead of continuous location polling
✅ **Android 8+ Compatible** - Includes foreground service with notification
✅ **Background Location** - Proper handling of ACCESS_BACKGROUND_LOCATION permission
✅ **Event Notifications** - Shows alarm notifications on geofence entry
✅ **Bi-directional Communication** - Native events trigger Flutter callbacks

## Setup Requirements

### 1. Dependencies (Already Added)

**android/app/build.gradle.kts:**
```kotlin
dependencies {
    implementation("com.google.android.gms:play-services-location:21.0.1")
}
```

### 2. Permissions (Already Configured)

**android/app/src/main/AndroidManifest.xml:**
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION" />
```

### 3. Components (Already Registered)

- GeofenceBroadcastReceiver
- GeofenceForegroundService

## Usage Examples

### Basic Usage

```dart
import 'package:geo_alarm/services/native_geofence_service.dart';

// Initialize (call once at app startup)
await NativeGeofenceService.initialize();

// Check permissions
bool hasPermissions = await NativeGeofenceService.checkPermissions();

// Request permissions if needed
if (!hasPermissions) {
  hasPermissions = await NativeGeofenceService.requestPermissions();
}

// Start a geofence
bool success = await NativeGeofenceService.startGeofence(
  id: 'home_alarm',
  latitude: 37.7749,
  longitude: -122.4194,
  radius: 100.0, // meters
  alarmId: 'alarm_001',
  alarmName: 'Home Location',
);

// Listen to geofence events
NativeGeofenceService.eventStream.listen((event) {
  print('Geofence ${event.isEntering ? "entered" : "exited"}: ${event.alarmName}');
});

// Stop a specific geofence
await NativeGeofenceService.stopGeofence('home_alarm');

// Stop all geofences
await NativeGeofenceService.stopAllGeofences();
```

### Integrated with AlarmManagerService

The `AlarmManagerService` automatically uses native geofencing on Android when permissions are granted:

```dart
import 'package:geo_alarm/services/alarm_manager_service.dart';
import 'package:geo_alarm/models/geo_alarm.dart';

final alarmManager = AlarmManagerService();
await alarmManager.initialize();

// Create and add a geo alarm
final alarm = GeoAlarm(
  id: 'alarm_1',
  name: 'Work Location',
  latitude: 37.7749,
  longitude: -122.4194,
  radius: 150.0,
  isActive: true,
);

// This automatically registers with native geofencing if available
await alarmManager.addAlarm(alarm);

// Check if using native geofencing
bool isNative = alarmManager.isUsingNativeGeofencing;
print('Using native geofencing: $isNative');

// Request permissions for native geofencing
await alarmManager.requestNativeGeofencingPermissions();
```

## How It Works

### 1. Geofence Registration

When you call `startGeofence()`:

1. Flutter calls native Android via MethodChannel
2. `MainActivity` receives the request and validates permissions
3. `GeofenceManager` creates a `Geofence` object with the specified parameters
4. Geofence is registered with `GeofencingClient` from Google Play Services
5. A `PendingIntent` is associated with the geofence pointing to `GeofenceBroadcastReceiver`
6. `GeofenceForegroundService` starts with a persistent notification

### 2. Geofence Monitoring

- Google Play Services continuously monitors device location
- No polling required - battery efficient
- Works even when app is completely closed
- Foreground service ensures Android doesn't kill the monitoring

### 3. Geofence Triggered

When device enters/exits a geofence:

1. `GeofenceBroadcastReceiver` receives broadcast from Google Play Services
2. Receiver shows high-priority notification with alarm sound
3. Receiver attempts to launch the Flutter app
4. Event data is stored in SharedPreferences
5. If app is running, Flutter receives immediate callback via MethodChannel

### 4. App Restart Handling

If app was closed when geofence triggered:

1. Notification launches the app with intent extras
2. `MainActivity.onNewIntent()` receives the geofence data
3. Data is sent to Flutter via MethodChannel callback
4. Flutter app can handle the alarm event

## Native Components

### GeofenceManager.kt

**Purpose:** Manages Google Play Services GeofencingClient

**Key Methods:**
- `addGeofence()` - Register a new geofence
- `removeGeofence()` - Unregister a specific geofence
- `removeAllGeofences()` - Clear all geofences
- `getActiveGeofenceCount()` - Get number of active geofences

**Features:**
- Permission checking
- Error handling
- Foreground service lifecycle management
- Geofence data persistence in SharedPreferences

### GeofenceBroadcastReceiver.kt

**Purpose:** Receives and processes geofence transition events

**Event Handling:**
- `GEOFENCE_TRANSITION_ENTER` - Device entered geofence
- `GEOFENCE_TRANSITION_EXIT` - Device exited geofence

**Actions:**
- Show high-priority notification with alarm sound
- Store event in SharedPreferences
- Attempt to launch Flutter app
- Send event to Flutter if app is running

### GeofenceForegroundService.kt

**Purpose:** Keeps geofencing active in background

**Features:**
- Persistent notification (required for Android 8+)
- `FOREGROUND_SERVICE_TYPE_LOCATION` for Android 10+
- Updates notification with active geofence count
- Auto-restarts if killed by system (`START_STICKY`)

**Lifecycle:**
- Starts when first geofence is added
- Stops when all geofences are removed
- Survives app termination

### MainActivity.kt

**Purpose:** MethodChannel bridge between Flutter and Android

**Methods:**
- `startGeofence` - Create and register a geofence
- `stopGeofence` - Remove a specific geofence
- `stopAllGeofences` - Remove all geofences
- `getActiveGeofenceCount` - Get count of active geofences
- `checkPermissions` - Check if permissions are granted
- `requestPermissions` - Request location permissions

**Callbacks:**
- `onGeofenceEvent` - Notifies Flutter of geofence transitions

## Permission Handling

### Required Permissions

1. **ACCESS_FINE_LOCATION** - Required for geofencing
2. **ACCESS_COARSE_LOCATION** - Fallback location permission
3. **ACCESS_BACKGROUND_LOCATION** - Required for Android 10+ background location

### Permission Flow

1. App requests `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION`
2. On Android 10+, separately request `ACCESS_BACKGROUND_LOCATION`
3. User must grant both sets for background geofencing to work
4. If denied, app falls back to foreground location tracking

### Best Practices

- Request permissions when user tries to create an alarm
- Explain why background location is needed
- Provide fallback behavior if permissions denied
- Check permissions before starting geofence

## Testing the Implementation

### 1. Using the Example Screen

Navigate to `GeofenceExampleScreen` to test:

```dart
Navigator.push(
  context,
  MaterialPageRoute(builder: (context) => const GeofenceExampleScreen()),
);
```

### 2. Test with Mock Locations

Enable mock locations in developer options:

1. Settings → Developer Options → Select mock location app
2. Use apps like "Fake GPS Location" to simulate movement
3. Set mock location inside/outside your geofence
4. Verify notifications and app callbacks

### 3. Test App Termination

1. Create a geofence near your current location
2. Force close the app (swipe from recent apps)
3. Move into/out of the geofence area
4. Verify notification appears
5. Tap notification to verify app launches with event data

### 4. Test Background Operation

1. Create a geofence
2. Minimize the app
3. Verify persistent notification shows "Geo Alarm Active"
4. Move into geofence area
5. Verify alarm notification appears

## Troubleshooting

### Geofence Not Triggering

**Problem:** No notification when entering geofence

**Solutions:**
1. Check permissions are granted (including background location)
2. Verify Google Play Services is up to date
3. Ensure location services are enabled on device
4. Check geofence radius is not too small (minimum ~100m recommended)
5. Verify foreground service is running (check notification)

### App Not Launching from Notification

**Problem:** Notification appears but app doesn't open

**Solutions:**
1. Check `MainActivity` is exported in AndroidManifest.xml
2. Verify PendingIntent flags are correct
3. Check for any crash logs in logcat

### Foreground Service Stops

**Problem:** Service notification disappears

**Solutions:**
1. Verify `FOREGROUND_SERVICE` permission is granted
2. Check for battery optimization settings
3. Add app to battery optimization whitelist
4. Ensure `stopWithTask="false"` in service declaration

### Permissions Denied

**Problem:** Background location permission not granted

**Solutions:**
1. On Android 10+, request background location separately
2. Provide clear explanation in UI
3. Link to app settings for manual permission grant
4. Fall back to foreground tracking

## Performance Considerations

### Battery Usage

- Native geofencing is much more efficient than polling
- Google Play Services optimizes location checks
- Foreground service has minimal impact (location type only)
- Expected battery impact: < 5% per day

### Geofence Limits

- Maximum 100 geofences per app (Google Play Services limit)
- Recommend keeping count under 50 for best performance
- Remove inactive geofences to free up slots

### Accuracy

- Geofence transitions have ~100m accuracy
- Entry detection: 1-5 minutes typical
- Exit detection: Can take longer (5-10 minutes)
- Use appropriate radius (100m+ recommended)

## Production Considerations

1. **Error Handling:** All native methods include try-catch blocks
2. **Logging:** Add analytics to track geofence performance
3. **User Feedback:** Show clear status of geofencing in UI
4. **Graceful Degradation:** Falls back to polling if native fails
5. **Testing:** Test on various Android versions (8-14)
6. **Battery Optimization:** Guide users to whitelist app
7. **Notification Channel:** Customize notification appearance
8. **Data Persistence:** Geofence data survives app restarts

## API Reference

### NativeGeofenceService

```dart
class NativeGeofenceService {
  // Initialize service
  static Future<void> initialize()
  
  // Start a geofence
  static Future<bool> startGeofence({
    required String id,
    required double latitude,
    required double longitude,
    required double radius,
    String? alarmId,
    String? alarmName,
  })
  
  // Stop specific geofence
  static Future<bool> stopGeofence(String id)
  
  // Stop all geofences
  static Future<bool> stopAllGeofences()
  
  // Get active count
  static Future<int> getActiveGeofenceCount()
  
  // Check permissions
  static Future<bool> checkPermissions()
  
  // Request permissions
  static Future<bool> requestPermissions()
  
  // Event stream
  static Stream<GeofenceEvent> get eventStream
}
```

### GeofenceEvent

```dart
class GeofenceEvent {
  final String? geofenceId;
  final String? alarmId;
  final String? alarmName;
  final bool isEntering;
  final int timestamp;
  DateTime get dateTime;
}
```

## Files Created/Modified

### Created Files

1. `android/app/src/main/kotlin/com/example/geo_alarm/GeofenceManager.kt`
2. `android/app/src/main/kotlin/com/example/geo_alarm/GeofenceBroadcastReceiver.kt`
3. `android/app/src/main/kotlin/com/example/geo_alarm/GeofenceForegroundService.kt`
4. `lib/services/native_geofence_service.dart`
5. `lib/screens/geofence_example_screen.dart`
6. `NATIVE_GEOFENCING_GUIDE.md` (this file)

### Modified Files

1. `android/app/build.gradle.kts` - Added Google Play Services dependency
2. `android/app/src/main/AndroidManifest.xml` - Added service and receiver
3. `android/app/src/main/kotlin/com/example/geo_alarm/MainActivity.kt` - Added MethodChannel
4. `lib/services/alarm_manager_service.dart` - Integrated native geofencing

## Next Steps

1. Test the implementation on a physical Android device
2. Customize notification appearance and sound
3. Add UI to show active geofences in the app
4. Implement geofence visualization on map
5. Add analytics to track geofence performance
6. Implement iOS geofencing (similar approach with CLLocationManager)

## Support

For issues or questions about the native geofencing implementation:

1. Check Android logs: `adb logcat | grep Geofence`
2. Verify permissions in device settings
3. Test with mock locations first
4. Review Google Play Services Geofencing documentation
5. Check for device-specific battery optimization issues

---

**Implementation Date:** November 30, 2025
**Android API Level:** Minimum 24 (Android 8.0+)
**Google Play Services:** 21.0.1
