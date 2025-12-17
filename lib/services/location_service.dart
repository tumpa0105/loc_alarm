import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';

class LocationService {
  StreamSubscription<Position>? _positionStreamSubscription;
  Timer? _pollingTimer;
  Position? _currentPosition;
  Function(Position)? _onLocationUpdate;
  
  // Get current position
  Position? get currentPosition => _currentPosition;
  
  // Request location permissions
  Future<bool> requestLocationPermission() async {
    // Check if location services are enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }
    
    // Request permission
    var status = await Permission.location.request();
    
    if (status.isGranted) {
      // Request background location permission for Android 10+
      var backgroundStatus = await Permission.locationAlways.request();
      return backgroundStatus.isGranted || status.isGranted;
    }
    
    return false;
  }
  
  // Check if we have location permission
  Future<bool> hasLocationPermission() async {
    var status = await Permission.location.status;
    return status.isGranted;
  }
  
  // Get current location once
  Future<Position?> getCurrentLocation() async {
    try {
      bool hasPermission = await hasLocationPermission();
      
      if (!hasPermission) {
        hasPermission = await requestLocationPermission();
      }
      
      if (!hasPermission) {
        return null;
      }
      
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      
      _currentPosition = position;
      return position;
    } catch (e) {
      print('Error getting location: $e');
      return null;
    }
  }
  
  // Start listening to location changes
  Future<void> startLocationTracking(Function(Position) onLocationUpdate) async {
    print('🔧 Starting location tracking...');
    
    _onLocationUpdate = onLocationUpdate;
    
    bool hasPermission = await hasLocationPermission();
    
    if (!hasPermission) {
      print('⚠️  No location permission, requesting...');
      hasPermission = await requestLocationPermission();
    }
    
    if (!hasPermission) {
      print('❌ Location permission denied, cannot track location');
      return;
    }
    
    print('✅ Location permission granted, starting GPS stream');
    
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 0, // Update on any movement (more aggressive)
    );
    
    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        _currentPosition = position;
        print('📍 LocationService: Stream update: ${position.latitude}, ${position.longitude}');
        onLocationUpdate(position);
      },
      onError: (error) {
        print('❌ Location stream error: $error');
      },
    );
    
    // Get initial position immediately
    try {
      final initialPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      _currentPosition = initialPosition;
      print('📍 Initial position: ${initialPosition.latitude}, ${initialPosition.longitude}');
      onLocationUpdate(initialPosition);
    } catch (e) {
      print('⚠️  Could not get initial position: $e');
    }
    
    // Start aggressive polling as fallback (every 3 seconds)
    // This helps with Fake GPS apps where Google throttles the stream
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      try {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );
        
        // Only update if position changed
        if (_currentPosition == null ||
            position.latitude != _currentPosition!.latitude ||
            position.longitude != _currentPosition!.longitude) {
          _currentPosition = position;
          print('📍 LocationService: Polling update: ${position.latitude}, ${position.longitude}');
          onLocationUpdate(position);
        }
      } catch (e) {
        print('⚠️  Polling error: $e');
      }
    });
    
    print('✅ Location tracking started (stream + 3s polling)');
  }
  
  // Stop location tracking
  void stopLocationTracking() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _onLocationUpdate = null;
    print('🛑 Location tracking stopped');
  }
  
  // Calculate distance between two points in meters
  double calculateDistance(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }
  
  // Check if current position is within the alarm radius
  bool isWithinRadius(
    double targetLatitude,
    double targetLongitude,
    double radius,
  ) {
    if (_currentPosition == null) {
      return false;
    }
    
    double distance = calculateDistance(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      targetLatitude,
      targetLongitude,
    );
    
    return distance <= radius;
  }
  
  // Dispose resources
  void dispose() {
    stopLocationTracking();
    _pollingTimer?.cancel();
  }
}
