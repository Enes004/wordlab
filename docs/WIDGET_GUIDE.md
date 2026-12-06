# Flutter widget guide

| Widget or API | Where it appears | Why it is used |
| --- | --- | --- |
| `MaterialApp` | `main.dart` | Applies the shared Material 3 themes and creates Navigator and ScaffoldMessenger. |
| `StatelessWidget` | Dashboard, details, statistics, and cards | Builds from constructor inputs or data obtained from Provider. |
| `StatefulWidget` | App shell, startup, forms, library, and study routes | Keeps interaction state such as the selected tab, search query, and revealed card face across builds. |
| `Scaffold`, `AppBar`, `SafeArea` | App shell and routes | Provide the standard page structure and keep content away from system insets. |
| `Row`, `Column`, `Wrap` | Daily goal, study cards, forms and filter or rating controls | Place items on a horizontal or vertical axis. `Wrap` moves controls to a new line when width is limited. |
| `Container` | Flashcard face | Provides minimum height, centered alignment and padding for the prompt and answer. |
| `ListView.builder` | Quiz results | Builds answer feedback rows when they enter the scroll viewport. |
| `CustomScrollView`, `SliverToBoxAdapter`, `SliverList.builder` | Vocabulary | Lets the search controls and lazy word list scroll together on small screens or when the keyboard is open. |
| `GridView.builder` | Statistics | Lays out metric cards in columns that respond to available width. |
| `Stack`, `IndexedStack` | Flashcard transitions and app shell | `Stack` overlays the outgoing and incoming card faces. `IndexedStack` keeps tab state mounted while showing one tab. |
| `TextField`, `TextFormField`, `Form` | Library search and editable records | Search responds to typing. Forms validate values before saving. |
| `DropdownButtonFormField`, `DropdownButton`, `FilterChip` | Settings, editor, and library filters | Select a valid category, level or appearance and toggle favorites-only. |
| `Navigator`, `MaterialPageRoute`, `PopScope` | Word details, editor, flashcards, quiz, and results | Push or replace routes. Study routes block back navigation briefly while committing a result. |
| `NavigationBar` | App shell | Gives direct access to Today, Library, Stats, and Settings. |
| `FutureBuilder` | App startup | Renders loading, retry, or the app using the stored initialization future. |
| `AnimatedSwitcher`, `FadeTransition`, `ScaleTransition` | Flashcards | Animate reveal and card changes. A key combines the word ID and reveal state. System reduced-motion preferences disable the transition. |
| `Card`, `ListTile`, `SectionCard` | Library, review, and results | Group related content and apply consistent spacing and color. |
| `FloatingActionButton`, `FilledButton`, `OutlinedButton`, `IconButton` | Library, forms, quizzes and pronunciation | Surface primary actions, secondary actions, and compact icon actions with tooltips. |
| `CircularProgressIndicator`, `LinearProgressIndicator` | Bootstrap and learning views | Show ongoing initialization or measured study progress with a semantic label. |
| `Semantics`, `ExcludeSemantics` | Quiz feedback and card animation | Announce feedback and keep the fading-out card out of screen readers. |
| `AlertDialog`, `SnackBar` | Deletion, save confirmation, and action errors | Ask before deleting and report the outcome of asynchronous actions. |
| `ChangeNotifierProvider` | App root and quiz route | Supplies a view model to descendants and disposes it with its scope. |

[Flutter learning pathway](https://docs.flutter.dev/learn/pathway)
