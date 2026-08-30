# BookMate 📚

A student-focused Flutter app that turns your phone into a book scanner and personal shelf tracker — point your camera at a cover, get it identified via on-device OCR, and build a running list of what you own. Includes a "Find on Shelf" mode that scans a physical bookshelf in real time to help you locate a specific title.

---

## Features

### 📷 Scan a Book
Point the camera at a book's cover. On-device OCR (Google ML Kit) reads the title and author, which is then matched against the Google Books API to pull real metadata — title, author, and cover art — and save it to your shelf.

### 🗂️ Your Shelf
A running, locally-stored (SQLite) list of every book you've scanned, with cover thumbnails and when each one was added.

### 🔍 Find on Shelf
Type the title or author you're looking for, then sweep your camera across a physical shelf. The app continuously reads text in real time and tells you the moment it spots a match — no need to scan spine-by-spine.

---

## Screenshots

> **TODO:** Replace the placeholders below with real screenshots. On your phone: take a screenshot on each screen (Android: power + volume-down; iOS: side + volume-up), airdrop/transfer them to this repo under `docs/screenshots/`, then update the filenames below to match.

| Your Shelf | Scan a Book | Find on Shelf |
|---|---|---|
| ![Shelf screen](docs/screenshots/first_interface.jpeg) | ![Scanner screen](docs/screenshots/find a book.jpeg) | ![Find on Shelf screen](docs/screenshots/scanning the shelf.jpeg) |
(docs/screenshots/found it.jpeg)
(docs/screenshots/not in the book_world.jpeg)

---

## Demo

> **TODO:** Record a short screen capture of the app in action (Android: `adb shell screenrecord /sdcard/demo.mp4` or the built-in screen-record tile in Quick Settings; iOS: Control Center's screen recorder). Keep it under ~30 seconds — scan one book, show it land on the shelf, then a quick Find on Shelf sweep. Save it as `docs/demo.mp4` in this repo, or convert to a GIF (`docs/demo.gif`) if you'd rather it autoplay inline.

<!--
  Once you've added the file, uncomment one of these:

  Video (GitHub renders <video> tags natively in README.md):
  <video src="docs/demo.mp4" controls width="400"></video>

  GIF (simpler, autoplays, no click needed):
  ![Demo](docs/demo.gif)
-->

---

## Tech Stack

- **Framework:** Flutter (Dart)
- **State management:** Riverpod
- **Camera:** [`camera`](https://pub.dev/packages/camera) — live preview, still capture, and live image-stream processing
- **OCR:** [`google_mlkit_text_recognition`](https://pub.dev/packages/google_mlkit_text_recognition) — on-device, works offline once the model is cached
- **Book metadata:** [Google Books API](https://developers.google.com/books) — free, unauthenticated volume search
- **Persistence:** [`sqflite`](https://pub.dev/packages/sqflite) — local SQLite database for the shelf
- **Networking:** [`http`](https://pub.dev/packages/http)

## Architecture

Feature-first structure under `lib/`:

```
lib/
├── core/
│   └── theme/          # App-wide design system (colors, ThemeData)
├── features/
│   ├── scanner/
│   │   ├── data/        # Camera, OCR, and Google Books services
│   │   └── presentation/ # Scan-to-add and Find on Shelf screens
│   └── shelf/
│       ├── data/         # Book model, SQLite database, Riverpod providers
│       └── presentation/ # The shelf list screen
└── main.dart
```

## Getting Started

### Prerequisites
- Flutter SDK (stable channel)
- Android Studio or Xcode, depending on target platform
- A physical device is strongly recommended — camera and on-device ML don't behave reliably on most emulators/simulators

### Setup

```bash
git clone <this-repo-url>
cd book_mate
flutter pub get
flutter run
```

### Permissions
The app requests **Camera** access on first scan, and requires **Internet** access for the Google Books lookup and the initial ML Kit model download.

---

## Known Limitations

- Android has been the primary tested platform this project was built and verified against; iOS support (camera permission strings, build config) hasn't been set up yet.
- No duplicate-scan detection yet — scanning the same book twice creates two shelf entries.
- No way to delete a book from the shelf yet.
- Release builds currently sign with the debug key — not yet configured for a real release/store submission.

## Roadmap

- [ ] Delete/edit books from the shelf
- [ ] Book detail view (synopsis, genre, more by author)
- [ ] Reading status (Want to Read / Reading / Finished)
- [ ] Price comparison links (Amazon.in, Flipkart)
- [ ] iOS support