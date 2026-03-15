# 🦉 BrokeNoMore — Smart Expense Tracker

A fully offline-capable Android expense tracker with AI-powered SMS detection, a Gemini-powered mascot owl, habit tracking, and a companion PC app.

---

## Features

### Core
- Add, edit, and delete expenses with category and wallet tagging
- Income tracking with wallet assignment
- Multiple wallets (Cash, UPI, Bank, Credit Card) with live balances
- Monthly budget with daily allowance and projected spend
- Full expense history — data never deleted, filtered by month

### Smart SMS Import
- Scans your inbox for bank/UPI transaction messages
- Gemini AI detects bank SMSes automatically — works with any Indian bank, not just hardcoded senders
- Only scans messages received after your last logged expense
- Review screen: confirm, edit description/category/wallet, or ignore forever before anything is saved

### Paisa — The Owl Mascot
- Lives in the bottom-right corner, breathing and blinking
- Slides to center and reacts when you add an expense
- Burst mode on launch: reacts frequently for the first 2 minutes, then calms down
- Reactions powered by Gemini AI with desi-style commentary
- Mood changes based on your spending: teal (happy), yellow (warning), red (danger), purple (late night)
- Tap the owl anytime to trigger a reaction

### Insights & Challenges
- Daily bar chart with budget limit line; over-budget days shown in red
- Smart analysis cards: biggest spending day, top category, projected overspend, daily average
- Category breakdown with progress bars
- Habit score based on consistency of logging
- Streaks: consecutive days tracked, under-budget streak
- Challenges: Stay Under Budget, No Swiggy Week, Save 20%, Entertainment Cap

### Notifications
- Daily reminder at 10 PM if no expense logged that day
- Weekly spending summary every Sunday at 10 PM
- Both toggleable from Settings

### PC App Sync
- Companion Flask/Python PC app at `http://127.0.0.1:5000`
- Export JSON from PC app → import into Android app via Settings
- PC app route: `GET /api/export/json`

### Settings
- Set monthly budget
- Edit wallet balances
- SMS scan & review
- Import from PC app (JSON)
- Notification toggles
- Reset all data (with confirmation)

---

## Tech Stack

**Android App**
- Flutter (Dart)
- SQLite via `sqflite`
- Provider for state management
- Gemini 2.0 Flash API for owl reactions and SMS detection
- `flutter_local_notifications` + `timezone` for scheduled notifications
- `fl_chart` for bar charts
- `flutter_slidable` for swipe actions
- `file_picker` for PC import
- `flutter_sms_inbox` for SMS reading
- `shared_preferences` for ignored SMS list and notification state

**PC App**
- Python 3 + Flask
- SQLite
- Ollama (local LLM, optional)
- Bootstrap 5 frontend

---

## Project Structure

```
broke_no_more/
├── lib/
│   ├── main.dart
│   ├── models/
│   │   └── expense.dart          # Expense, Income, Wallet models
│   ├── services/
│   │   ├── app_state.dart        # ChangeNotifier provider
│   │   ├── database_service.dart # SQLite CRUD
│   │   ├── sms_service.dart      # Smart SMS parsing
│   │   ├── categorizer_service.dart
│   │   ├── ai_service.dart       # Gemini API
│   │   └── notification_service.dart
│   ├── screens/
│   │   ├── home_screen.dart      # Bottom nav + More/Income/Wallets
│   │   ├── dashboard_screen.dart
│   │   ├── expenses_screen.dart
│   │   ├── add_expense_screen.dart
│   │   ├── insights_screen.dart
│   │   ├── challenges_screen.dart
│   │   ├── settings_screen.dart
│   │   └── sms_review_screen.dart
│   └── widgets/
│       └── paisa_owl.dart
├── assets/
│   └── icon/
│       └── app_icon.png
├── android/
│   └── app/src/main/
│       ├── AndroidManifest.xml
│       └── kotlin/.../MainActivity.kt
└── pubspec.yaml
```

---

## Setup

### Prerequisites
- Flutter SDK (3.x)
- Android Studio or VS Code with Flutter extension
- Android device or emulator (API 26+)
- Gemini API key from [aistudio.google.com](https://aistudio.google.com)

### 1. Clone the repo
```bash
git clone https://github.com/Arjun1653/Broke-No-More-App.git
cd Broke-No-More-App
```

### 2. Add your Gemini API key
Open both files and replace `YOUR_GEMINI_API_KEY`:
- `lib/services/ai_service.dart`
- `lib/services/sms_service.dart`

### 3. Install dependencies
```bash
flutter pub get
```

### 4. Run
```bash
flutter run
```

### 5. Build release APK
```bash
flutter build apk --release
```
APK will be at `build/app/outputs/flutter-apk/app-release.apk`

---

## Android Permissions

| Permission | Purpose |
|---|---|
| `READ_SMS` | Read inbox for bank transaction detection |
| `RECEIVE_SMS` | SMS access |
| `READ_PHONE_STATE` | Required by SMS plugin |
| `INTERNET` | Gemini API calls |
| `POST_NOTIFICATIONS` | Daily and weekly reminders |
| `VIBRATE` | Notification vibration |
| `RECEIVE_BOOT_COMPLETED` | Reschedule notifications after reboot |

> SMS permission must be granted manually on some devices. If the system dialog doesn't appear, grant it via:
> `adb shell appops set com.example.broke_no_more READ_SMS allow`

---

## Known Issues & Notes

- **Realme / ColorOS devices**: Impeller (Vulkan) renderer disabled in `AndroidManifest.xml` to fix blank screen on launch. `MainActivity.kt` uses `RenderMode.texture` to fix the `performTraversals` loop.
- **Exact alarms**: Uses `inexactAllowWhileIdle` for notifications to avoid `exact_alarms_not_permitted` error on Android 13+. Notifications may fire a few minutes late.
- **Gemini API key**: Hardcoded in source. Do not make this repo public with a real key.
- **SMS detection**: Falls back to regex parsing if Gemini is unavailable or offline.

---

## PC App

The companion desktop app is a separate repository:
[BrokeNoMore PC App](https://github.com/Arjun1653/BrokeNoMore)

Run it with:
```bash
pip install flask
python app.py
```
Then open `http://127.0.0.1:5000` in your browser.

To export data for Android import: `http://127.0.0.1:5000/api/export/json`

---

## Color Palette

| Token | Hex | Usage |
|---|---|---|
| Primary | `#7C6AF7` | Buttons, accents, owl default |
| Secondary | `#36D9C4` | Highlights, happy owl eyes |
| Background | `#080810` | App background |
| Card | `#13131F` | All cards |
| Danger | `#FF4757` | Over budget, delete |
| Warning | `#FFC94A` | Beak, coins, caution |

---

## License

Private — all rights reserved.
