# LexiStep

LexiStep is an offline English vocabulary app for Turkish speakers. It includes 322 curated entries with English example sentences across general, academic, and technical English. Keep a personal vocabulary library, practice with spaced-repetition flashcards and quizzes, and follow your progress from local records.

## Install and run

1. Install Flutter with Dart 3.13.5 or newer. This project was checked with Flutter 3.47.7 and Dart 3.13.5.
2. Install a full JDK 17, the Android SDK, command-line tools, Android API 36 and Build Tools 36.0.0. Flutter's Android configuration uses NDK 28.2.13676358. Use Android Studio's SDK Manager or the Android command-line tools. Enable USB debugging on a phone or start an Android emulator. [Android SDK Manager docs](https://developer.android.com/tools/sdkmanager)
3. From the project directory, run the following.

```sh
flutter doctor -v
flutter doctor --android-licenses
flutter pub get
flutter devices
flutter run -d <android-device-id>
```

If Flutter selects a Java runtime without `javac`, point it at the JDK with `flutter config --jdk-dir=<jdk-path>`. If using a custom Android SDK directory, set `ANDROID_HOME` to that path.

### Pronunciation

Install an offline English voice in the device's text-to-speech settings. LexiStep selects an on-device English voice and prefers US English when available. You can confirm offline operation with airplane mode enabled after installing the voice. [flutter_tts platform documentation](https://pub.dev/packages/flutter_tts)

## Study and track progress

- **Today** shows the daily flashcard goal, due words and study actions. Review sessions contain up to 10 cards. Again schedules the word in 10 minutes, Hard increases its interval gradually, and Easy increases it faster.
- **Library** searches English and Turkish, filters by category or level, and shows favorites. Add, edit and delete words from this tab.
- **Quiz** asks up to 10 English-to-Turkish questions and shows per-question feedback and the overall score.
- **Stats** reads saved reviews and completed quiz totals. **Settings** saves the display name, review goal and appearance on the device.

## Test and build

```sh
flutter analyze
flutter test
flutter build apk
```

Host-side tests exercise the scheduling and quiz algorithms, actual SQLite through FFI, and Flutter screens. Linux tests need the system SQLite library (`libsqlite3-0` on Ubuntu). The APK is written to `build/app/outputs/flutter-apk/app-release.apk` when the build succeeds. The scaffold uses debug signing for local demonstrations. Configure a release key for distribution.

## Project documentation

- [Architecture and data flow](docs/ARCHITECTURE.md)
- [SQLite schema, SQL, and ER diagram](docs/DATABASE.md)
- [Flutter widget guide](docs/WIDGET_GUIDE.md)
- [Türkçe öğrenme rehberi](docs/LEARNING_GUIDE_TR.md)
- [Sözlü sınav soruları](docs/ORAL_EXAM_TR.md)
- [Demo akışı](docs/DEMO_SCRIPT_TR.md)
- [Üniversite final raporu taslağı](docs/REPORT_OUTLINE_TR.md)
