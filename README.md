# LexiStep

LexiStep is an English vocabulary learning app for Turkish speakers. The Phase 1 scaffold opens a welcome screen with light and dark Material 3 themes that follow the device setting.

## Run on Android

1. Install Flutter and add its `bin` directory to your PATH. This scaffold was verified with Flutter 3.47.7 and Dart 3.13.5.
2. Install Android Studio and the Android SDK. Run `flutter doctor -v` and follow the Android toolchain instructions. Accept Android SDK licenses with `flutter doctor --android-licenses`.
3. Start an Android emulator or connect a phone with USB debugging enabled.

```sh
flutter pub get
flutter devices
flutter run -d <android-device-id>
```

## Check the project

```sh
flutter analyze
flutter test
flutter build apk
```

The APK build requires a working Android toolchain. The default release output is `build/app/outputs/flutter-apk/app-release.apk`.

See [Architecture](docs/ARCHITECTURE.md) for the planned layers, their responsibilities and an example of how a flashcard rating will flow through them.
