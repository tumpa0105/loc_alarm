import 'package:flutter/services.dart';
import 'dart:async';

/// Service for managing native Android geofencing
class NativeGeofenceService {
  static const MethodChannel _channel = MethodChannel('com.example.geo_alarm/geofence');
  
  // Stream controller for geofence events
  static final StreamController<GeofenceEvent> _eventController = 
      StreamController<GeofenceEvent>.broadcast();
  
  // Stream of geofence events
  static Stream<GeofenceEvent> get eventStream => _eventController.stream;
  
  /// Initialize the service and set up event handlers
  static Future<void> initialize() async {
    _channel.setMethodCallHandler(_handleMethodCall);
  }
  
  /// Handle method calls from native Android
  static Future<void> _handleMethodCall(MethodCall call) async {
    if (call.method == 'onGeofenceEvent') {
      final args = call.arguments as Map;
      final event = GeofenceEvent(
        geofenceId: args['geofenceId'] as String?,
        alarmId: args['alarmId'] as String?,
        alarmName: args['alarmName'] as String?,
        isEntering: args['isEntering'] as bool? ?? true,
        timestamp: args['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch,
      );
      _eventController.add(event);
    }
  }
  
  /// Start a geofence with the specified parameters
  /// 
  /// [id] - Unique identifier for the geofence
  /// [latitude] - Latitude of the geofence center
  /// [longitude] - Longitude of the geofence center
  /// [radius] - Radius of the geofence in meters
  /// [alarmId] - Associated alarm ID (optional, defaults to geofence id)
  /// [alarmName] - Name of the alarm for notifications
  static Future<bool> startGeofence({
    required String id,
    required double latitude,
    required double longitude,
    required double radius,
    String? alarmId,
    String? alarmName,
  }) async {
    try {
      final result = await _channel.invokeMethod('startGeofence', {
        'id': id,
        'latitude': latitude,
        'longitude': longitude,
        'radius': radius,
        'alarmId': alarmId ?? id,
        'alarmName': alarmName ?? 'Geo Alarm',
      });
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Error starting geofence: ${e.message}');
      return false;
    }
  }
  
  /// Stop a specific geofence
  /// 
  /// [id] - The ID of the geofence to stop
  static Future<bool> stopGeofence(String id) async {
    try {
      final result = await _channel.invokeMethod('stopGeofence', {
        'id': id,
      });
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Error stopping geofence: ${e.message}');
      return false;
    }
  }
  
  /// Stop all active geofences
  static Future<bool> stopAllGeofences() async {
    try {
      final result = await _channel.invokeMethod('stopAllGeofences');
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Error stopping all geofences: ${e.message}');
      return false;
    }
  }
  
  /// Get the count of active geofences
  static Future<int> getActiveGeofenceCount() async {
    try {
      final result = await _channel.invokeMethod('getActiveGeofenceCount');
      return result as int? ?? 0;
    } on PlatformException catch (e) {
      print('Error getting geofence count: ${e.message}');
      return 0;
    }
  }
  
  /// Check if location permissions are granted
  static Future<bool> checkPermissions() async {
    try {
      final result = await _channel.invokeMethod('checkPermissions');
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Error checking permissions: ${e.message}');
      return false;
    }
  }
  
  /// Request location permissions (including background location)
  static Future<bool> requestPermissions() async {
    try {
      final result = await _channel.invokeMethod('requestPermissions');
      return result as bool? ?? false;
    } on PlatformException catch (e) {
      print('Error requesting permissions: ${e.message}');
      return false;
    }
  }
  
  /// Stop background alarm sound (when alarm is triggered while app is closed)
  static Future<void> stopBackgroundAlarm() async {
    try {
      await _channel.invokeMethod('stopBackgroundAlarm');
      print('Background alarm stopped');
    } on PlatformException catch (e) {
      print('Error stopping background alarm: ${e.message}');
    }
  }
  
  /// Dispose of resources
  static void dispose() {
    _eventController.close();
  }
}

/// Represents a geofence event (enter or exit)
class GeofenceEvent {
  final String? geofenceId;
  final String? alarmId;
  final String? alarmName;
  final bool isEntering;
  final int timestamp;
  
  GeofenceEvent({
    this.geofenceId,
    this.alarmId,
    this.alarmName,
    required this.isEntering,
    required this.timestamp,
  });
  
  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(timestamp);
  
  @override
  String toString() {
    return 'GeofenceEvent(id: $geofenceId, alarm: $alarmName, entering: $isEntering, time: $dateTime)';
  }
}
