# WordLab 4.0.0

WordLab is an offline Android app for Turkish speakers learning English. It combines a personal vocabulary notebook with six CEFR vocabulary sets.

**Project authors:** Enes Satıcı and Mertcan Gündoğan.

## Features

- Search, add and edit personal words. Assign a word to multiple collections while keeping one review history.
- Browse A1–C2 vocabulary, exclude words from study, mark words as learned and restore them later.
- Study with flashcards, writing practice or multiple-choice questions in either language direction. Sessions can introduce 10, 20 or 50 new words.
- Review forgotten words at the end of the session. The other three review ratings schedule a word after 7, 3 or 1 day.
- Track progress and daily activity. Use a Turkish Material 3 interface with light and dark themes. Pronunciation uses an installed offline English voice.

## Architecture

WordLab uses Flutter and Dart, with MVVM, Provider and ChangeNotifier for application state. The repository layer reads and writes SQLite through sqflite. Built-in vocabulary is bundled with the app and initialized locally.

```mermaid
flowchart LR
    UI["Flutter screens"] --> VM["View models · Provider"]
    VM --> Repository["Learning repository"]
    Repository --> DB[("SQLite · sqflite")]
    Data["Bundled vocabulary"] --> DB
    UI --> Speech["Offline device TTS"]
```

```mermaid
erDiagram
    WORDS ||--o{ WORD_COLLECTIONS : has
    COLLECTIONS ||--o{ WORD_COLLECTIONS : contains
    WORDS ||--o| WORD_PROGRESS : schedules
    WORDS o|--o{ REVIEW_HISTORY : records
    WORDS o|--o{ ACTIVITY : "legacy activity"
```

The Turkish engineering guides explain the full [architecture](docs/ARCHITECTURE.md), [widget tree](docs/WIDGET_GUIDE.md), [database schema and migration](docs/DATABASE.md), and [review algorithm](docs/LEARNING_GUIDE_TR.md).

## Vocabulary data

| Level | Dataset | Unique records | Turkish study entries | Coverage |
| --- | --- | ---: | ---: | ---: |
| A1 | CEFR-J 1.5 | 1,164 | 1,148 | 98.63% |
| A2 | CEFR-J 1.5 | 1,411 | 1,234 | 87.46% |
| B1 | CEFR-J 1.5 | 2,446 | 2,025 | 82.79% |
| B2 | CEFR-J 1.5 | 2,778 | 2,040 | 73.43% |
| C1 | Octanove 1.0 | 1,093 | 648 | 59.29% |
| C2 | Octanove 1.0 | 1,015 | 627 | 61.77% |
| **Total** | | **9,907** | **7,722** | **77.94%** |

CEFR-J 1.5 is credited to Yukio Tono and the Tono Laboratory at Tokyo University of Foreign Studies under the dataset's attribution terms. The Octanove Labs adaptation and translated material derived from English Wiktionary and KeNet are distributed under CC BY-SA 4.0. Princeton WordNet was used for alignment and its notice is included. [Upstream vocabulary terms](https://github.com/openlanguageprofiles/olp-en-cefrj#terms-of-use) · [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) · [Dataset notices](assets/vocabulary/NOTICE.txt) · [Method and detailed attribution](docs/VOCABULARY.md)

Coverage measures the availability of a Turkish equivalent. Automated mappings have received structural checks and selective review. The remaining 2,185 records are included in the source assets and omitted from study sessions.

## Install, build and test

The Android APK is intended for fresh installations on Android 7.0 or later. See [GitHub Releases](https://github.com/Enes004/wordlab/releases).

**V3 upgrade limitation:** The V4 APK and the previously built V3 APK use different signing certificates. An in-place upgrade requires the original V3 signing key or an Android-compatible signing lineage. The SQLite migration was tested independently. [Verification report](docs/RELEASE_VALIDATION_TR.md)

Use Flutter 3.47.7 with Dart 3.13.5, JDK 17, Android SDK Platform 36, Build Tools 36.0.0 and NDK 28.2.13676358. The Linux SQLite tests use the system SQLite library (`libsqlite3-0` on Debian and Ubuntu).

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. Its package ID is `com.lexistep.lexistep` and V4 uses version code `4`. The bundled vocabulary requires no download at runtime.

## Turkish course materials

- [Oral exam questions](docs/ORAL_EXAM_TR.md)
- [Project report outline](docs/REPORT_OUTLINE_TR.md)
- [Five-minute demo script](docs/DEMO_SCRIPT_TR.md)
