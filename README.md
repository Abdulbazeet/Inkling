# Inkling

### Every book. One quiet place.

**Inkling** is a Flutter reading companion for discovering public-domain books, downloading them from legal sources, reading them offline, and keeping your library and reading position in sync across devices.

It combines **Open Library**, **Project Gutenberg**, the **Internet Archive**, and **Firebase** behind a calm, dark-first reading experience.

<p align="center">
  <img src="docs/preview.png" alt="Inkling app preview showing the home, book details, and search screens" width="100%" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.47+-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Firebase-Auth%20%2B%20Firestore-FFCA28?logo=firebase&logoColor=black" alt="Firebase" />
  <img src="https://img.shields.io/badge/State-Riverpod-4B3F72" alt="Riverpod" />
  <img src="https://img.shields.io/badge/Platforms-Android%20%7C%20iOS-3DDC84?logo=android&logoColor=white" alt="Android and iOS" />
  <img src="https://img.shields.io/badge/status-work%20in%20progress-orange" alt="Work in progress" />
</p>

> **Project status:** Inkling is under active development. The discovery, download, library, and EPUB reading flows are functional. The AI assistant, streak tracking, reminders, and social sign-in are still being built. See the [roadmap](#roadmap) and [known limitations](#known-limitations).

---

## Table of contents

- [Screenshots](#screenshots)
- [What works today](#what-works-today)
- [Tech stack](#tech-stack)
- [Architecture](#architecture)
- [Project structure](#project-structure)
- [Getting started](#getting-started)
- [Firebase setup](#firebase-setup)
- [Data model](#data-model)
- [How downloads and sync work](#how-downloads-and-sync-work)
- [Data sources and content policy](#data-sources-and-content-policy)
- [Roadmap](#roadmap)
- [Known limitations](#known-limitations)
- [Testing and quality checks](#testing-and-quality-checks)
- [Contributing](#contributing)
- [Acknowledgements](#acknowledgements)
- [License](#license)

---

## Screenshots

| Onboarding | Home | Book details |
|:---:|:---:|:---:|
| <img src="docs/screenshots/onboarding.png" width="235" alt="Inkling onboarding screen" /> | <img src="docs/screenshots/home.png" width="235" alt="Inkling home screen" /> | <img src="docs/screenshots/book-details.png" width="235" alt="Inkling book details screen" /> |
| Three-step introduction to the app | Daily goal, streak, and trending books | Cover, metadata, genres, and download |

| Search | Library | Profile |
|:---:|:---:|:---:|
| <img src="docs/screenshots/search.png" width="235" alt="Inkling search screen" /> | <img src="docs/screenshots/library.png" width="235" alt="Inkling library screen" /> | <img src="docs/screenshots/profile.png" width="235" alt="Inkling profile screen" /> |
| Title search against Open Library | Filter by All, Reading, or Finished | Daily goal and reminder preferences |

<p align="center">
  <img src="docs/screenshots/sign-in.png" width="260" alt="Inkling sign-in screen" />
  <br />
  <sub>Email/password authentication with Firebase. Google sign-in and guest mode are planned.</sub>
</p>

---

## What works today

| Area | Status | Notes |
|---|:---:|---|
| Onboarding | ✅ | Three-page introduction with page indicators |
| Email/password auth | ✅ | Firebase Authentication, user profile stored in Firestore |
| Reading preferences | ✅ | Genres, daily goal, and reminder time saved to Firestore and local cache |
| Book discovery | ✅ | Trending and popular books from Open Library, cached for 6 hours |
| Search | ✅ | Title search with cover, title, and author results |
| Book details | ✅ | Cover, description, subjects/genres, and availability state |
| EPUB downloads | ✅ | Project Gutenberg first, Internet Archive as fallback |
| Offline library | ✅ | EPUB files stored in the app documents directory |
| EPUB reader | ✅ | Pagination, tap-to-turn, chapter list, progress slider, text selection |
| Reading progress | ✅ | Saved locally every 2 seconds; synced to Firestore on pause/exit |
| Library management | ✅ | Grid view, All/Reading/Finished filters, multi-select delete |
| Cloud library merge | ✅ | Local and remote entries are merged using the newest `lastReadAt` |
| Google sign-in | 🟡 | UI only; handler is a placeholder |
| Guest / skip mode | 🟡 | Guest library support exists in the data layer, but the Skip buttons are placeholders |
| Ask AI | 🟡 | Entry points and selection menu exist; the Ask screen is a stub |
| Streaks and "today" stats | 🟡 | UI is in place with static values |
| Continue reading | 🟡 | UI placeholder on the home screen |
| Daily reminders | 🟡 | Preference is saved; local notifications are not wired up yet |

### Feature highlights

- **Find books without an API key.** Open Library supplies trending titles, popular titles, covers, descriptions, subjects, and search results.
- **Download legally.** Inkling looks for a matching EPUB on Project Gutenberg, then falls back to Internet Archive. It only accepts items marked public domain, not in copyright, or Creative Commons licensed.
- **Read offline.** Downloads are written to a temporary `.part` file, validated, and then moved into `inkling_books/` so an interrupted download never leaves a broken book.
- **Keep your place.** The reader stores progress and the EPUB CFI locator locally, then syncs them to Firestore so another device can resume at the same position.
- **Bring your own Firebase project.** The `flutterfire` configuration can be regenerated with one command.

---

## Tech stack

| Layer | Package / service | Used for |
|---|---|---|
| Framework | [Flutter](https://flutter.dev) 3.47+ | Android and iOS app |
| Language | [Dart](https://dart.dev) 3.13+ | Application code |
| State | [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) | Async notifiers and dependency injection |
| Routing | [go_router](https://pub.dev/packages/go_router) | Declarative navigation and deep links |
| Networking | [dio](https://pub.dev/packages/dio) + [http](https://pub.dev/packages/http) | REST requests and downloads |
| Auth | [firebase_auth](https://pub.dev/packages/firebase_auth) | Email/password accounts |
| Database | [cloud_firestore](https://pub.dev/packages/cloud_firestore) | User profiles, preferences, cloud library |
| Local cache | [shared_preferences](https://pub.dev/packages/shared_preferences) | JSON cache and session data |
| Files | [path_provider](https://pub.dev/packages/path_provider) | Local EPUB storage |
| EPUB reader | [flutter_epub_viewer](https://pub.dev/packages/flutter_epub_viewer) | Rendering, chapter navigation, progress |
| Images | [cached_network_image](https://pub.dev/packages/cached_network_image) | Cached book covers |
| UI | [google_fonts](https://pub.dev/packages/google_fonts), [flutter_svg](https://pub.dev/packages/flutter_svg), [shimmer](https://pub.dev/packages/shimmer) | Typography, icons, loading states |
| Tooling | [flutter_launcher_icons](https://pub.dev/packages/flutter_launcher_icons), [Shorebird](https://shorebird.dev) config | App icons and over-the-air update configuration |

---

## Architecture

Inkling is organized by feature. Screens talk to Riverpod notifiers, notifiers talk to repositories, and repositories own all external I/O.

```mermaid
flowchart TD
    subgraph UI["Flutter UI"]
        A[Onboarding / Auth]
        B[Home / Search / Details]
        C[Library]
        D[EPUB Reader]
        E[Profile]
    end

    subgraph State["Riverpod"]
        F[AuthNotifier]
        G[BooksNotifier]
        H[LibraryNotifier]
        I[DownloadProgressNotifier]
    end

    subgraph Data["Repositories"]
        J[AuthRepository]
        K[BooksRepository]
        L[CacheRepository]
    end

    M[(Open Library API)]
    N[(Gutendex API)]
    O[(Internet Archive)]
    P[(Firebase Auth)]
    Q[(Cloud Firestore)]
    R[(SharedPreferences)]
    S[(Local EPUB files)]

    UI --> State
    State --> Data
    J --> P
    J --> Q
    K --> M
    K --> N
    K --> O
    K --> Q
    K --> R
    K --> S
    L --> R
```

### Request flow

1. A screen reads an async Riverpod provider.
2. The notifier delegates to `BooksRepository`, `AuthRepository`, or `CacheRepository`.
3. `BooksRepository` fetches from Open Library/Gutendex/Internet Archive or reads the local cache.
4. Library entries and reading progress are persisted to SharedPreferences and, when signed in, Firestore.
5. EPUB files live on the device; Firestore stores metadata and the download URL, not the book file.

---

## Project structure

```text
lib/
├── main.dart                     # Firebase bootstrap, font preload, ProviderScope
├── firebase_options.dart         # Generated FlutterFire configuration
├── common/
│   ├── app_routes.dart           # go_router route table
│   ├── app_theme.dart            # Colors, typography, dark/light themes
│   ├── app_utils.dart            # Onboarding content
│   └── genre.dart                # Subject-to-genre extraction
├── config/
│   ├── helper.dart               # Library cache, Firestore helpers, matching
│   ├── service/
│   │   ├── books_notifier.dart
│   │   ├── books_repository.dart
│   │   ├── cache_keys.dart
│   │   ├── cache_repository.dart
│   │   ├── download_notifier.dart
│   │   └── library_notifier.dart
│   └── widget/snack_bar.dart
├── features/
│   ├── ask/                      # AI assistant (placeholder)
│   ├── auth/                     # Sign in, sign up, preferences, reminders
│   ├── book-details/             # Book detail + download flow
│   ├── home/                     # Daily goal, streaks, book rows
│   ├── libarary/                 # Library grid and filters
│   ├── main_screen/              # Bottom navigation shell
│   ├── onboard/                  # Three-page onboarding
│   ├── profile/                  # Profile and reading settings
│   ├── reader/                   # EPUB reader
│   ├── search/                   # Search and trending results
│   └── splash_screen.dart
└── models/
    ├── books.dart                # Open Library/Gutendex/IA book model
    ├── reading_day.dart
    ├── user_library.dart         # Library and per-book progress model
    ├── user_prefrence.dart       # Reading preferences model
    └── users.dart                # User profile model

assets/
├── app-icon-1024.png
├── svgs/icons/                   # App icon set
└── *.jpg / *.png                 # Onboarding book covers

docs/
├── preview.png                   # README hero render
└── screenshots/                  # Screenshots captured from the app
```

> The folder name `libarary` is intentionally left as-is to match the existing import paths.

---

## Getting started

### Prerequisites

- Flutter **3.47** or newer
- Dart **3.13** or newer
- Android Studio (for Android) or Xcode (for iOS)
- A Firebase project
- An Android emulator, iOS simulator, or physical device

Check your setup:

```bash
flutter doctor
flutter devices
```

### Run the app

```bash
# Clone the repository
git clone https://github.com/Abdulbazeet/Inkling.git
cd Inkling

# Install dependencies
flutter pub get

# Launch on a connected device
flutter run
```

To target a specific device:

```bash
flutter run -d <device-id>
```

### Build a release

```bash
# Android APK
flutter build apk --release

# Google Play bundle
flutter build appbundle --release

# iOS (signing handled separately)
flutter build ios --release --no-codesign
```

For app icons, replace `assets/app-icon-1024.png` and run:

```bash
dart run flutter_launcher_icons
```

### Web support

The UI can run on the web, but the reader currently calls `EpubSource.fromFile`, which is not available in the browser. To support web, switch the reader to `EpubSource.fromData` or `EpubSource.fromUrl` and verify the EPUB viewer's web build. The screenshots in this README were captured from the running app on the web target after that adjustment.

---

## Firebase setup

The repository includes a generated `lib/firebase_options.dart` and `firebase.json` for the `inkling-4d951` project. If you are using the existing project, you only need to enable the services below.

### Using your own Firebase project

1. Create a project in the [Firebase Console](https://console.firebase.google.com/).
2. Install the FlutterFire CLI:

   ```bash
   dart pub global activate flutterfire_cli
   ```

3. Generate the configuration:

   ```bash
   flutterfire configure
   ```

4. In **Authentication → Sign-in method**, enable **Email/Password**.
5. In **Firestore Database**, create a database.
6. Add the Firestore rules below.
7. Restrict your API keys in Google Cloud Console before publishing.

### Suggested Firestore rules

No `firestore.rules` file is included yet. These rules match the collections Inkling uses:

```javascript
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {
    function signedIn() {
      return request.auth != null;
    }

    function owns(uid) {
      return signedIn() && request.auth.uid == uid;
    }

    match /users/{uid} {
      allow read, write: if owns(uid);
    }

    match /preferences/{uid} {
      allow read, write: if owns(uid);
    }

    match /user_library/{docId} {
      allow read, delete: if signedIn()
        && resource.data.userId == request.auth.uid;

      allow create: if signedIn()
        && request.resource.data.userId == request.auth.uid;

      allow update: if signedIn()
        && resource.data.userId == request.auth.uid
        && request.resource.data.userId == request.auth.uid;
    }
  }
}
```

> The Firebase API key in `firebase_options.dart` is not a server secret, but it should still be restricted by package name and bundle ID in Google Cloud Console.

---

## Data model

### Firestore

| Collection | Document ID | Purpose | Key fields |
|---|---|---|---|
| `users` | `{uid}` | Account profile | `id`, `email`, `created_at` |
| `preferences` | `{uid}` | Reading preferences | `user_id`, `genre[]`, `daily_goal`, `daily_reminder`, `reminder_time`, `created_at`, `updated_at` |
| `user_library` | `{uid}_{bookId}` | One book in a user's cloud library | `id`, `book`, `downloadUrl`, `progress`, `locator`, `dateAdded`, `lastReadAt`, `userId` |

### Local storage

| Storage | Key / path | Contents |
|---|---|---|
| SharedPreferences | `access_token`, `refresh_token` | Auth token cache |
| SharedPreferences | `user_data` | Cached user profile |
| SharedPreferences | `user_preference` | Cached reading preferences |
| SharedPreferences | `trending_book`, `popular-book` | Open Library response cache (6-hour TTL) |
| SharedPreferences | `user-library` | Local library JSON |
| App documents | `inkling_books/{id}.epub` | Downloaded EPUB files |
| App documents | `inkling_books/{id}.epub.part` | Temporary download in progress |

---

## How downloads and sync work

### Finding an EPUB

```text
Book title + authors
        │
        ▼
Gutendex search (up to 3 pages)
        │  title and author surname matching
        ▼
EPUB available?
   ├── yes → use Project Gutenberg EPUB URL
   └── no  → Open Library work ID
                │
                ▼
        Internet Archive advanced search
        (openlibrary_work:{id} AND format:EPUB)
                │
                ▼
        Check metadata:
        not_in_copyright / public domain / CC license
                │
                ▼
        Use archive.org EPUB URL
```

### Downloading

1. The book ID is extracted from the Gutenberg or Internet Archive URL.
2. The EPUB is downloaded to a `.part` file with progress reported to `DownloadProgressNotifier`.
3. Empty files are rejected.
4. The `.part` file is renamed to `{id}.epub`.
5. A `UserLibrary` record is saved locally and, when signed in, written to `user_library/{uid}_{id}`.

### Progress and sync

- The reader saves progress locally after **2 seconds** of inactivity while turning pages.
- Progress and the EPUB CFI locator are synced to Firestore when the app is paused or the reader is closed.
- `syncLibrary()` pulls remote entries, merges them with local entries, and keeps the record with the newer `lastReadAt`.
- Signing out waits briefly for pending Firestore writes, then clears local EPUBs and cached data.

### Caching

- Trending and popular lists are cached for **6 hours**.
- If Open Library fails, the last cached list is returned when available.
- Network timeouts are 15 seconds; downloads allow up to 3 minutes.

---

## Data sources and content policy

| Source | Used for | Authentication |
|---|---|---|
| [Open Library](https://openlibrary.org/developers/api) | Search, trending, popular, covers, descriptions | None |
| [Gutendex](https://gutendex.com) | Project Gutenberg EPUB lookup | None |
| [Internet Archive](https://archive.org/advancedsearch.php) | Public-domain EPUB fallback | None |
| [Open Library Covers](https://openlibrary.org/dev/docs/api/covers) | Book cover images | None |

Inkling is intended for **public-domain and openly licensed books**. The Internet Archive fallback checks for `not_in_copyright`, public-domain licenses, or Creative Commons licenses before offering a download. This is a best-effort check, not legal advice; always verify the rights for your jurisdiction and use case.

---

## Roadmap

- [ ] **Ask AI** — grounded answers about the current book, spoiler-safe, with page/chapter citations
- [ ] **Google sign-in** — complete the placeholder handler
- [ ] **Guest mode** — make "Skip for now" actually enter the app without an account
- [ ] **Persistent highlights and notes** — save selections per book and sync them
- [ ] **Reading stats** — calculate real daily minutes, pages, and streaks instead of static values
- [ ] **Continue reading** — populate the home carousel from the local library
- [ ] **Local notifications** — schedule the saved daily reminder
- [ ] **Web reader support** — load EPUBs from bytes or URL instead of local files
- [ ] **Offline queue** — retry failed Firestore writes when connectivity returns
- [ ] **Tests and CI** — repository tests, widget tests, golden tests, and GitHub Actions
- [ ] **Accessibility pass** — semantics labels for unlabeled icon-only controls

---

## Known limitations

- `lib/features/ask/screen/ask_screen.dart` is currently an empty scaffold; the "Ask AI" menu opens a placeholder bottom sheet.
- The Google sign-in buttons and the "Skip for now" buttons have empty `onPressed` handlers.
- `ContinueReadingWidget`, the streak value, and the current-page value on the home screen are static placeholders.
- Reminder preferences are stored, but no local notification is scheduled.
- The default `test/widget_test.dart` is still the Flutter counter scaffold and does not test Inkling.
- The web build needs a different EPUB source strategy before it will compile (see [Web support](#web-support)).
- Firestore security rules are not checked into the repository; use the suggested rules above.
- The Android application ID and iOS bundle ID are still `com.example.book`; change them before publishing.

---

## Testing and quality checks

```bash
# Static analysis
flutter analyze

# Run the test suite
flutter test
```

The current test file is a placeholder. When adding tests, focus on:

- `BooksRepository` title/author matching and download validation
- `Helper` cache merge and `pickNewer` behavior
- `LibraryNotifier` upsert/remove flows
- Widget tests for onboarding, search results, and library empty states
- Golden tests for the dark theme and reader controls

---

## Contributing

Contributions are welcome.

1. Fork the repository.
2. Create a feature branch:

   ```bash
   git checkout -b feature/ask-ai
   ```

3. Make your change and run `flutter analyze`.
4. Add or update tests where possible.
5. Open a pull request describing the change and any screenshots.

Please keep changes focused, follow the existing feature-first structure, and avoid committing secrets, service-account files, or downloaded EPUBs.

---

## Acknowledgements

- [Open Library](https://openlibrary.org) for open bibliographic data and covers
- [Project Gutenberg](https://www.gutenberg.org) for free public-domain eBooks
- [Gutendex](https://gutendex.com) for the Gutenberg API
- [Internet Archive](https://archive.org) for public-domain scans and EPUBs
- [Flutter](https://flutter.dev), [Riverpod](https://riverpod.dev), [go_router](https://pub.dev/packages/go_router), and [Firebase](https://firebase.google.com)
- [Nunito](https://fonts.google.com/specimen/Nunito), [Literata](https://fonts.google.com/specimen/Literata), and [Space Grotesk](https://fonts.google.com/specimen/Space+Grotesk) via Google Fonts

Maintained by [Abdulbazeet](https://github.com/Abdulbazeet).

---

## License

No open-source license has been added to this repository yet. Until a `LICENSE` file is added, treat the code as all rights reserved. If you plan to publish the project or accept outside contributions, add a license such as MIT, Apache-2.0, or GPL-3.0.
