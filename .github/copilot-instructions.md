# AI Agent Instructions for sleepy_pandas

## Project Overview
This is a Flutter mobile application project targeting multiple platforms (iOS, Android, web, desktop). The project is in its initial stages with a basic structure set up.

## Project Structure
- `/lib/` - Contains the Dart source code
  - `main.dart` - Application entry point and root widget
  - `splashscreen.dart` - Placeholder for splash screen implementation
- `/assets/` - Static assets directory for images and fonts
- Platform-specific directories: `/android/`, `/ios/`, `/web/`, `/linux/`, `/macos/`, `/windows/`

## Development Environment
- Flutter SDK version: ^3.9.2
- Uses Material Design: `uses-material-design: true` in `pubspec.yaml`
- Assets are configured to load from `/assets/` directory

## Project Patterns

### Widget Structure
- The app uses stateless widgets where possible for better performance
- Material Design widgets are the primary building blocks
- Example (from `main.dart`):
```dart
class MainApp extends StatelessWidget {
  const MainApp({super.key});  // Proper constructor pattern with key
  
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(...);
  }
}
```

### Asset Management
- All static assets should be placed in the `/assets/` directory
- Assets must be declared in `pubspec.yaml` under the `flutter:assets:` section
- Current configuration includes the entire assets directory: `- assets/`

## Critical Workflows

### Development
1. Ensure Flutter SDK ^3.9.2 is installed
2. Run `flutter pub get` to install dependencies
3. Use `flutter run` to launch the app on a connected device/emulator

### Building
- Android: `flutter build apk` or `flutter build appbundle`
- iOS: `flutter build ios` (requires macOS)
- Web: `flutter build web`
- Desktop: `flutter build <platform>` where platform is windows/linux/macos

### Testing
- Tests should be placed in the `/test/` directory
- Run tests with `flutter test`
- Widget tests should use the `flutter_test` package

## Project-Specific Notes
1. The app is currently in initial development with minimal implementation
2. A splash screen is planned (`splashscreen.dart`) but not yet implemented
3. Material Design is enabled and should be used consistently throughout the app

## Best Practices
1. Use `const` constructors for immutable widgets
2. Follow the standard Flutter file naming convention: lowercase with underscores
3. Keep the widget tree clean and avoid deeply nested structures
4. Maintain platform-specific code in respective platform directories

## Troubleshooting
- If the app fails to run, ensure Flutter SDK version matches (^3.9.2)
- Run `flutter doctor` to verify development environment setup
- Check `flutter pub outdated` for any outdated dependencies