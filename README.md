# Geo Alarm - Location-Based Alarm App

A Flutter Android application that triggers alarms when you reach a specific location. Set a destination, define a radius, and get notified when you're nearby - even works offline!

## Features

✅ **Location-Based Alarms** - Set alarms based on geographical coordinates
✅ **Customizable Radius** - Define how close you need to be (in meters) to trigger the alarm
✅ **Interactive Map** - Select locations easily using OpenStreetMap (free, no API key needed)
✅ **Offline Support** - Works without internet once location is set (uses GPS)
✅ **Background Tracking** - Monitors your location even when the app is minimized
✅ **Multiple Alarms** - Create and manage multiple location-based alarms
✅ **Persistent Storage** - Alarms are saved locally using SharedPreferences
✅ **Visual Feedback** - See your current distance from alarm locations
✅ **Sound Notifications** - Alarm sound plays when you reach your destination
✅ **Push Notifications** - Get notified even when app is in background

## Screenshots

(Add screenshots here after running the app)

## Technology Stack

- **Flutter** - Cross-platform mobile development framework
- **OpenStreetMap** - Free map tiles (via flutter_map)
- **Geolocator** - GPS location tracking
- **SharedPreferences** - Local data persistence
- **AudioPlayers** - Alarm sound playback
- **Flutter Local Notifications** - Push notifications

## Installation

### Prerequisites

- Flutter SDK (3.8.1 or higher)
- Android Studio or VS Code
- Android device or emulator
- Git

### Steps

1. Clone the repository:
```bash
git clone <your-repo-url>
cd geo_alarm
```

2. Install dependencies:
```bash
flutter pub get
```

3. Add an alarm sound:
   - Download a free MP3 alarm sound
   - Place it in `assets/alarm_sound.mp3`
   - See `assets/README.md` for suggested sources

4. Run the app:
```bash
flutter run
```

## Permissions

The app requires the following Android permissions:

- **ACCESS_FINE_LOCATION** - For precise GPS location
- **ACCESS_COARSE_LOCATION** - For approximate location
- **ACCESS_BACKGROUND_LOCATION** - For tracking while app is in background
- **INTERNET** - For downloading map tiles (when online)
- **POST_NOTIFICATIONS** - For showing alarm notifications
- **VIBRATE** - For vibration feedback
- **WAKE_LOCK** - To keep tracking active
- **FOREGROUND_SERVICE** - For background location tracking

All permissions are requested at runtime when needed.

## Usage

### Creating an Alarm

1. Tap the **+** button on the home screen
2. Tap on the map to select a location (or use current location button)
3. Enter an alarm name (e.g., "Home", "Office", "Airport")
4. Set the radius in meters (e.g., 100 for 100 meters)
5. Tap **Save Alarm**

### Managing Alarms

- **Toggle Switch** - Enable/disable an alarm
- **Edit** - Modify alarm name, location, or radius
- **Delete** - Remove an alarm permanently
- **Stop Sound** - Tap the stop button in app bar to silence alarm

### How It Works

1. The app continuously monitors your GPS location
2. When you're within the specified radius of an alarm location, it triggers
3. An alarm sound plays and a notification appears
4. The alarm resets when you move out of the radius

## Offline Functionality

- Map tiles are cached automatically when viewed online
- GPS works without internet connection
- Alarms trigger based on GPS coordinates, no internet needed
- Only initial map loading requires internet

## Project Structure

```
lib/
├── main.dart                          # App entry point
├── models/
│   └── geo_alarm.dart                 # Alarm data model
├── screens/
│   ├── home_screen.dart               # Main alarm list screen
│   └── add_edit_alarm_screen.dart     # Create/edit alarm with map
└── services/
    ├── alarm_manager_service.dart     # Alarm logic and notifications
    ├── location_service.dart          # GPS tracking and distance calculation
    └── storage_service.dart           # Local data persistence
```

## Key Components

### LocationService
- Manages GPS location tracking
- Calculates distance between two coordinates
- Handles location permissions

### AlarmManagerService
- Monitors active alarms
- Triggers notifications when in range
- Plays alarm sound
- Manages alarm lifecycle

### StorageService
- Saves alarms to local storage
- Loads alarms on app start
- Updates and deletes alarms

## Troubleshooting

### Location not working
- Ensure location services are enabled on your device
- Grant location permissions when prompted
- For background tracking, ensure "Allow all the time" permission is granted

### Map tiles not loading
- Check internet connection (first time only)
- Map tiles are cached after first load
- If using emulator, ensure it has internet access

### Alarm sound not playing
- Make sure `alarm_sound.mp3` exists in `assets/` folder
- Check device volume is not muted
- Grant notification permissions

### App stops tracking in background
- Disable battery optimization for the app in Android settings
- Grant background location permission ("Allow all the time")

## Limitations

- Currently Android only (iOS support can be added)
- Requires manual alarm sound file (not included in repository)
- Accuracy depends on GPS signal strength
- Battery usage increases with continuous tracking

## Future Enhancements

- [ ] Multiple alarm sounds to choose from
- [ ] Recurring alarms (daily, weekly, etc.)
- [ ] Alarm history and statistics
- [ ] Import/export alarm locations
- [ ] Custom map markers and colors
- [ ] Geofencing using Android native APIs
- [ ] iOS support
- [ ] Widget support
- [ ] Dark mode
- [ ] More notification customization

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is open source and available under the MIT License.

## Acknowledgments

- OpenStreetMap contributors for free map data
- Flutter team for the amazing framework
- All package maintainers used in this project

## Support

For issues, questions, or suggestions, please open an issue on GitHub.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
