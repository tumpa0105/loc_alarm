import 'dart:async';
import 'dart:io' show Platform;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import '../models/geo_alarm.dart';
import 'location_service.dart';
import 'storage_service.dart';
import 'native_geofence_service.dart';

class AlarmManagerService {
  final LocationService _locationService = LocationService();
  final StorageService _storageService = StorageService();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  
  List<GeoAlarm> _activeAlarms = [];
  final Map<String, bool> _triggeredAlarms = {};
  final Map<String, DateTime> _snoozedUntil = {};
  final StreamController<Set<String>> _ringingController =
      StreamController<Set<String>>.broadcast();
  bool _isPlaying = false;
  bool _isInitialized = false;
  bool _useNativeGeofencing = false;
  StreamSubscription<GeofenceEvent>? _geofenceSubscription;
  
  // Initialize the alarm manager
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    // Initialize notifications
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    
    await _notificationsPlugin.initialize(initializationSettings);
    
    // Initialize native geofencing if on Android
    if (Platform.isAndroid) {
      await NativeGeofenceService.initialize();
      _useNativeGeofencing = await NativeGeofenceService.checkPermissions();
      
      // Listen to geofence events
      _geofenceSubscription = NativeGeofenceService.eventStream.listen(_onGeofenceEvent);
      
      print('🔧 Native geofencing: ${_useNativeGeofencing ? "ENABLED" : "DISABLED (will use location tracking)"}');
    }
    
    // Load saved alarms
    await loadAlarms();
    
    // Register existing alarms with native geofencing if available
    if (_useNativeGeofencing && _activeAlarms.isNotEmpty) {
      for (final alarm in _activeAlarms) {
        await _registerNativeGeofence(alarm);
      }
    }
    
    // ALWAYS start location tracking for foreground monitoring
    // Native geofencing handles background, but we want immediate response in foreground
    if (_activeAlarms.isNotEmpty) {
      print('🔧 Starting location tracking for ${_activeAlarms.length} active alarms');
      await _locationService.startLocationTracking(_onLocationUpdate);
    } else {
      print('⚠️  No active alarms, location tracking not started');
    }
    
    _isInitialized = true;
  }
  
  // Load alarms from storage
  Future<void> loadAlarms() async {
    final allAlarms = await _storageService.loadAlarms();
    _activeAlarms = allAlarms.where((alarm) => alarm.isActive).toList();
    print('✅ Loaded ${_activeAlarms.length} active alarms:');
    for (final alarm in _activeAlarms) {
      print('   - ${alarm.name}: (${alarm.latitude}, ${alarm.longitude}) radius: ${alarm.radius}m');
    }
    if (_activeAlarms.isEmpty) {
      print('⚠️  WARNING: No active alarms! Create an alarm to test.');
    }
  }
  
  // Handle geofence events from native Android
  void _onGeofenceEvent(GeofenceEvent event) {
    print('Geofence event received: $event');
    
    if (event.isEntering && event.alarmId != null) {
      final alarm = _activeAlarms.firstWhere(
        (a) => a.id == event.alarmId,
        orElse: () => _activeAlarms.first, // Fallback
      );
      
      final now = DateTime.now();
      final snoozedUntil = _snoozedUntil[alarm.id];
      
      // Check if not snoozed
      if (_triggeredAlarms[alarm.id] != true &&
          (snoozedUntil == null || now.isAfter(snoozedUntil))) {
        _triggeredAlarms[alarm.id] = true;
        _emitRinging();
        _triggerAlarm(alarm, 0); // Native geofence already determined we're in range
      }
    }
  }
  
  // Add a new alarm
  Future<void> addAlarm(GeoAlarm alarm) async {
    await _storageService.addAlarm(alarm);
    if (alarm.isActive) {
      _activeAlarms.add(alarm);
      
      // Register with native geofencing if available
      if (_useNativeGeofencing) {
        await _registerNativeGeofence(alarm);
      }
    }
  }
  
  // Register an alarm with native geofencing
  Future<void> _registerNativeGeofence(GeoAlarm alarm) async {
    final success = await NativeGeofenceService.startGeofence(
      id: 'geofence_${alarm.id}',
      latitude: alarm.latitude,
      longitude: alarm.longitude,
      radius: alarm.radius,
      alarmId: alarm.id,
      alarmName: alarm.name,
    );
    
    if (success) {
      print('Native geofence registered for alarm: ${alarm.name}');
    } else {
      print('Failed to register native geofence for alarm: ${alarm.name}');
    }
  }
  
  // Unregister an alarm from native geofencing
  Future<void> _unregisterNativeGeofence(String alarmId) async {
    final success = await NativeGeofenceService.stopGeofence('geofence_$alarmId');
    
    if (success) {
      print('Native geofence unregistered for alarm: $alarmId');
    } else {
      print('Failed to unregister native geofence for alarm: $alarmId');
    }
  }
  
  // Update an alarm
  Future<void> updateAlarm(GeoAlarm alarm) async {
    // Unregister old geofence first
    if (_useNativeGeofencing) {
      await _unregisterNativeGeofence(alarm.id);
    }
    
    await _storageService.updateAlarm(alarm);
    await loadAlarms();
    
    // Re-register with native geofencing if active
    if (_useNativeGeofencing && alarm.isActive) {
      await _registerNativeGeofence(alarm);
    }
  }
  
  // Delete an alarm
  Future<void> deleteAlarm(String alarmId) async {
    // Unregister from native geofencing first
    if (_useNativeGeofencing) {
      await _unregisterNativeGeofence(alarmId);
    }
    
    await _storageService.deleteAlarm(alarmId);
    _activeAlarms.removeWhere((alarm) => alarm.id == alarmId);
    _triggeredAlarms.remove(alarmId);
  }
  
  // Toggle alarm active state
  Future<void> toggleAlarm(String alarmId, bool isActive) async {
    final alarm = await _storageService.getAlarm(alarmId);
    if (alarm != null) {
      final updatedAlarm = alarm.copyWith(isActive: isActive);
      await updateAlarm(updatedAlarm);
      
      if (!isActive) {
        // When an alarm is turned off while ringing, stop only that alarm
        await stopAlarmFor(alarmId);
        _activeAlarms.removeWhere((a) => a.id == alarmId);
        
        // Unregister from native geofencing
        if (_useNativeGeofencing) {
          await _unregisterNativeGeofence(alarmId);
        }
      } else {
        // Ensure active list is refreshed
        await loadAlarms();
        
        // Register with native geofencing
        if (_useNativeGeofencing) {
          await _registerNativeGeofence(updatedAlarm);
        }
      }
    }
  }
  
  // Get all alarms
  Future<List<GeoAlarm>> getAllAlarms() async {
    return await _storageService.loadAlarms();
  }
  
  // Location update callback
  void _onLocationUpdate(Position position) {
    print('📍 Location update: ${position.latitude}, ${position.longitude}');
    for (final alarm in _activeAlarms) {
      final distance = _locationService.calculateDistance(
        position.latitude,
        position.longitude,
        alarm.latitude,
        alarm.longitude,
      );
      print('   Alarm "${alarm.name}": ${distance.toStringAsFixed(0)}m away (radius: ${alarm.radius}m)');
      
      final now = DateTime.now();
      final snoozedUntil = _snoozedUntil[alarm.id];

      // Check if within radius and not snoozed
      if (distance <= alarm.radius) {
        if (_triggeredAlarms[alarm.id] != true &&
            (snoozedUntil == null || now.isAfter(snoozedUntil))) {
          print('🚨 TRIGGERING ALARM: ${alarm.name}');
          _triggeredAlarms[alarm.id] = true;
          _emitRinging();
          _triggerAlarm(alarm, distance);
        }
      } else {
        // Reset trigger if moved out of radius
        if (_triggeredAlarms[alarm.id] == true) {
          print('✅ Alarm reset: ${alarm.name} (moved out of radius)');
        }
        _triggeredAlarms[alarm.id] = false;
        _emitRinging();
      }
    }
  }
  
  // Trigger the alarm
  Future<void> _triggerAlarm(GeoAlarm alarm, double distance) async {
    // Update audio state (play if any alarms are triggered)
    await _updateAudioState();

    // Show notification for this alarm
    await _showNotification(alarm, distance);
  }
  
  // Play alarm sound
  Future<void> _playAlarmSound() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(AssetSource('alarm_sound.mp3'));
      _isPlaying = true;
    } catch (e) {
      print('Error playing alarm sound: $e');
    }
  }
  
  // Stop alarm sound
  Future<void> stopAlarmSound() async {
    await _audioPlayer.stop();
    _isPlaying = false;
    // Also stop any background alarm sound from native receiver
    if (_useNativeGeofencing) {
      await NativeGeofenceService.stopBackgroundAlarm();
    }
  }

  // Stop alarm for a specific alarm id. If other alarms remain triggered,
  // keep the sound playing.
  Future<void> stopAlarmFor(String alarmId) async {
    _triggeredAlarms[alarmId] = false;
    _snoozedUntil.remove(alarmId);
    _emitRinging();
    await _updateAudioState();
  }

  // Snooze an alarm for a duration (e.g., 1 minute)
  Future<void> snoozeAlarm(String alarmId, Duration duration) async {
    _triggeredAlarms[alarmId] = false;
    _snoozedUntil[alarmId] = DateTime.now().add(duration);
    _emitRinging();
    await _updateAudioState();
  }

  // Ensure audio is playing iff there is at least one triggered alarm
  Future<void> _updateAudioState() async {
    final anyTriggered = _triggeredAlarms.values.any((v) => v == true);
    if (anyTriggered) {
      if (!_isPlaying) await _playAlarmSound();
    } else {
      if (_isPlaying) await stopAlarmSound();
    }
  }

  // Stream of currently ringing alarm ids
  Stream<Set<String>> get ringingAlarms => _ringingController.stream;

  void _emitRinging() {
    final ringing = _triggeredAlarms.entries
        .where((e) => e.value == true)
        .map((e) => e.key)
        .toSet();
    if (!_ringingController.isClosed) _ringingController.add(ringing);
  }
  
  // Show notification
  Future<void> _showNotification(GeoAlarm alarm, double distance) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'geo_alarm_channel',
      'Geo Alarm',
      channelDescription: 'Location-based alarm notifications',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
      playSound: true,
    );
    
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);
    
    await _notificationsPlugin.show(
      alarm.id.hashCode,
      'Geo Alarm: ${alarm.name}',
      'You are within ${distance.toStringAsFixed(0)}m of your destination!',
      platformChannelSpecifics,
    );
  }
  
  // Get current location
  Future<Position?> getCurrentLocation() async {
    return await _locationService.getCurrentLocation();
  }
  
  // Request native geofencing permissions (Android only)
  Future<bool> requestNativeGeofencingPermissions() async {
    if (Platform.isAndroid) {
      final granted = await NativeGeofenceService.requestPermissions();
      if (granted) {
        _useNativeGeofencing = true;
        
        // Re-register all active alarms with native geofencing
        for (final alarm in _activeAlarms) {
          await _registerNativeGeofence(alarm);
        }
        
        // Can stop location tracking since native geofencing will handle it
        _locationService.dispose();
      } else {
        // If permissions denied, ensure location tracking is running
        _useNativeGeofencing = false;
        if (_activeAlarms.isNotEmpty) {
          await _locationService.startLocationTracking(_onLocationUpdate);
        }
      }
      return granted;
    }
    return false;
  }
  
  // Check if native geofencing is enabled
  bool get isUsingNativeGeofencing => _useNativeGeofencing;
  
  // Dispose resources
  void dispose() {
    _geofenceSubscription?.cancel();
    _locationService.dispose();
    _audioPlayer.dispose();
    _ringingController.close();
  }
}
