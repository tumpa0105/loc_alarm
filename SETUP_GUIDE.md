# Geo Alarm - Quick Setup Guide

## ⚠️ IMPORTANT - Alarm Sound Required

The placeholder `alarm_sound.mp3` file is not a real audio file. You MUST replace it with an actual MP3 file before the app will work properly.

### How to Add an Alarm Sound:

1. **Download a free alarm sound:**
   - Visit https://freesound.org/ and search for "alarm"
   - Or use https://mixkit.co/free-sound-effects/alarm/
   - Or use any MP3 file you have

2. **Replace the file:**
   - Delete the existing `assets/alarm_sound.mp3` placeholder
   - Copy your downloaded MP3 file to `assets/`
   - Rename it to `alarm_sound.mp3`

3. **Rebuild the app:**
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```

## Quick Start

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Check Your Flutter Setup
```bash
flutter doctor
```

### 3. Connect Android Device or Start Emulator
- Enable Developer Options and USB Debugging on your Android device
- OR start an Android emulator

### 4. Run the App
```bash
flutter run
```

### 5. Grant Permissions
When the app starts, grant the following permissions:
- ✅ Location (Allow all the time) - Required for background tracking
- ✅ Notifications - Required for alarm alerts

## Testing the App

### Test Scenario 1: Create Your First Alarm

1. Tap the **+** button
2. Tap the "Current Location" button (GPS icon)
3. Enter alarm name: "Test Alarm"
4. Set radius: 50 meters
5. Tap "Save Alarm"

### Test Scenario 2: Simulate Movement (Emulator)

In Android Studio Emulator:
1. Click the **...** (Extended Controls)
2. Go to **Location** tab
3. Enter a latitude/longitude near your alarm
4. Click **Send**
5. The alarm should trigger!

### Test Scenario 3: Real World Test

1. Create an alarm at your current location with 100m radius
2. Walk away from the location
3. Walk back within 100m
4. Alarm should trigger!

## Common Issues & Solutions

### ❌ "Location permission denied"
**Solution:** Go to Android Settings > Apps > Geo Alarm > Permissions > Location > Allow all the time

### ❌ "Unable to play alarm sound"
**Solution:** Make sure you added a real MP3 file (see IMPORTANT section above)

### ❌ "Map tiles not loading"
**Solution:** 
- Check internet connection
- Wait a few seconds for tiles to download
- Tiles will be cached for offline use after first load

### ❌ "App stops tracking in background"
**Solution:**
- Grant "Allow all the time" location permission
- Disable battery optimization: Settings > Apps > Geo Alarm > Battery > Unrestricted

### ❌ "Build failed"
**Solution:**
```bash
flutter clean
flutter pub get
flutter run
```

## Project Structure Quick Reference

```
lib/
├── main.dart                          # Entry point
├── models/
│   └── geo_alarm.dart                 # Alarm data structure
├── screens/
│   ├── home_screen.dart               # Main screen with alarm list
│   └── add_edit_alarm_screen.dart     # Map & alarm form
└── services/
    ├── alarm_manager_service.dart     # Core alarm logic
    ├── location_service.dart          # GPS & distance tracking
    └── storage_service.dart           # Save/load alarms
```

## Key Features to Try

✅ **Create Multiple Alarms** - Set alarms for home, work, gym, etc.
✅ **Toggle On/Off** - Use the switch to enable/disable alarms
✅ **Edit Anytime** - Tap menu (⋮) > Edit to modify location or radius
✅ **Distance Display** - See how far you are from each alarm
✅ **Stop Sound** - Tap the stop button in app bar to silence alarm

## Building APK for Release

```bash
flutter build apk --release
```

APK will be in: `build/app/outputs/flutter-apk/app-release.apk`

## Next Steps

1. ✅ Add a real alarm sound file
2. ✅ Grant all required permissions
3. ✅ Create your first alarm
4. ✅ Test by moving around
5. 🎉 Enjoy your location-based alarms!

## Need Help?

Check the main `README.md` for detailed documentation, or open an issue on GitHub.

---

**Pro Tip:** Set the radius larger (200-500m) for better reliability, especially in urban areas with tall buildings that can affect GPS accuracy.
