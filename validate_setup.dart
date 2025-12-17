import 'dart:io';

void main() {
  print('🔍 Geo Alarm - Setup Validator\n');
  
  bool allChecksPass = true;
  
  // Check 1: Alarm sound file
  print('📱 Checking alarm sound file...');
  final soundFile = File('assets/alarm_sound.mp3');
  if (!soundFile.existsSync()) {
    print('   ❌ alarm_sound.mp3 NOT FOUND in assets/');
    print('   → Please add a real MP3 alarm sound file');
    allChecksPass = false;
  } else {
    final fileSize = soundFile.lengthSync();
    if (fileSize < 1000) {
      print('   ⚠️  alarm_sound.mp3 is too small (${fileSize} bytes)');
      print('   → This appears to be the placeholder. Replace with real MP3');
      allChecksPass = false;
    } else {
      print('   ✅ alarm_sound.mp3 found (${(fileSize / 1024).toStringAsFixed(1)} KB)');
    }
  }
  
  // Check 2: pubspec.yaml dependencies
  print('\n📦 Checking pubspec.yaml...');
  final pubspecFile = File('pubspec.yaml');
  if (pubspecFile.existsSync()) {
    final content = pubspecFile.readAsStringSync();
    final requiredPackages = [
      'geolocator',
      'flutter_map',
      'latlong2',
      'shared_preferences',
      'audioplayers',
      'permission_handler',
    ];
    
    bool allDepsFound = true;
    for (final package in requiredPackages) {
      if (!content.contains(package)) {
        print('   ❌ Missing dependency: $package');
        allDepsFound = false;
      }
    }
    
    if (allDepsFound) {
      print('   ✅ All required dependencies present');
    } else {
      allChecksPass = false;
    }
  }
  
  // Check 3: Android manifest permissions
  print('\n🔐 Checking Android permissions...');
  final manifestFile = File('android/app/src/main/AndroidManifest.xml');
  if (manifestFile.existsSync()) {
    final content = manifestFile.readAsStringSync();
    final requiredPermissions = [
      'ACCESS_FINE_LOCATION',
      'ACCESS_COARSE_LOCATION',
      'ACCESS_BACKGROUND_LOCATION',
      'POST_NOTIFICATIONS',
    ];
    
    bool allPermsFound = true;
    for (final permission in requiredPermissions) {
      if (!content.contains(permission)) {
        print('   ❌ Missing permission: $permission');
        allPermsFound = false;
      }
    }
    
    if (allPermsFound) {
      print('   ✅ All required permissions configured');
    } else {
      allChecksPass = false;
    }
  }
  
  // Check 4: Source files
  print('\n📂 Checking source files...');
  final requiredFiles = [
    'lib/main.dart',
    'lib/models/geo_alarm.dart',
    'lib/services/location_service.dart',
    'lib/services/alarm_manager_service.dart',
    'lib/services/storage_service.dart',
    'lib/screens/home_screen.dart',
    'lib/screens/add_edit_alarm_screen.dart',
  ];
  
  bool allFilesFound = true;
  for (final filePath in requiredFiles) {
    if (!File(filePath).existsSync()) {
      print('   ❌ Missing: $filePath');
      allFilesFound = false;
    }
  }
  
  if (allFilesFound) {
    print('   ✅ All source files present');
  } else {
    allChecksPass = false;
  }
  
  // Final result
  print('\n' + '=' * 50);
  if (allChecksPass) {
    print('🎉 SUCCESS! Your setup is complete!');
    print('\nNext steps:');
    print('1. Make sure you added a real MP3 alarm sound');
    print('2. Run: flutter run');
    print('3. Grant location permissions when prompted');
    print('4. Create your first geo-alarm!');
  } else {
    print('⚠️  SETUP INCOMPLETE - Please fix the issues above');
    print('\nSee SETUP_GUIDE.md for detailed instructions');
  }
  print('=' * 50);
}
