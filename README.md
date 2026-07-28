# Meeting Alarms

An iOS alarm app that syncs with Apple Calendar (iCal) and supports custom alarms with time zone locking.

## Features

- **Calendar Sync** — Select individual calendars or entire accounts from iCal. Events from the next 7 days are automatically turned into alarms that fire at their start time.
- **Custom Alarms** — Create standalone alarms with flexible repeat patterns: hourly, daily, specific days of the week, or monthly.
- **Time Zone Lock** — Lock any alarm to a specific time zone. A 9 AM EST alarm fires at 9 AM EST even if you fly to California (6 AM PST). Or leave it on "local time" so it fires at the local time wherever you are.
- **Custom Sounds** — Choose from built-in sounds or pick a song from your Apple Music library.
- **Full-Screen Alarm** — When an alarm fires, a full-screen view appears with looping audio until you dismiss it.
- **Background Notifications** — Alarms fire as iOS notifications even when the app is closed.

## Requirements

- **iOS 17.0+**
- **Xcode 15.0+**
- **Swift 5.9+**

## Setup

### Option A: Using XcodeGen (recommended)

1. Install XcodeGen if you don't have it:
   ```bash
   brew install xcodegen
   ```

2. Generate the Xcode project:
   ```bash
   cd "Meeting Alarms"
   xcodegen generate
   ```

3. Open `MeetingAlarms.xcodeproj` in Xcode.

4. Select your development team under **Signing & Capabilities**.

5. Build and run on a device (notifications don't work on Simulator).

### Option B: Create project manually in Xcode

1. Open Xcode → **File → New → Project → App**
2. Set:
   - Product Name: `MeetingAlarms`
   - Interface: **SwiftUI**
   - Storage: **SwiftData**
   - Minimum Deployment: **iOS 17.0**
3. Delete the auto-generated `ContentView.swift` and `Item.swift`
4. Drag all files from the `MeetingAlarms/` folder into the Xcode project navigator
5. In **Info.plist**, add:
   - `NSCalendarsFullAccessUsageDescription`
   - `NSAppleMusicUsageDescription`
   - `BGTaskSchedulerPermittedIdentifiers` → `com.meetingalarms.calendarSync`
   - `UIBackgroundModes` → `audio`, `fetch`
6. Build and run

## Adding Custom Alarm Sounds

Place `.caf`, `.m4a`, or `.mp3` files in your Xcode project's bundle:

1. Drag sound files into the `MeetingAlarms/Resources/Sounds/` group in Xcode
2. Check "Copy items if needed" and ensure your target is selected
3. The file name (without extension) must match one of the names in `SoundManager.bundledSounds`

To convert audio files to `.caf` format:
```bash
afconvert input.mp3 output.caf -d LEI16 -f caff
```

## Architecture

```
MeetingAlarms/
├── App/
│   ├── MeetingAlarmsApp.swift      # App entry point + SwiftData container
│   └── AppDelegate.swift           # Notification delegate + background tasks
├── Models/
│   ├── Alarm.swift                 # Core alarm model (SwiftData)
│   └── SyncedCalendar.swift        # Tracked calendar selections
├── Managers/
│   ├── AlarmScheduler.swift        # Calendar sync + notification scheduling
│   ├── CalendarManager.swift       # EventKit integration
│   ├── NotificationManager.swift   # Local notification management
│   └── SoundManager.swift          # Audio playback (AVFoundation + MediaPlayer)
└── Views/
    ├── MainTabView.swift           # Root tab navigation
    ├── Alarms/                     # Alarm list + row
    ├── Create/                     # New alarm form + weekday picker
    ├── Calendar/                   # Calendar selection (by account)
    ├── Pickers/                    # Sound picker + time zone picker
    ├── AlarmFiring/                # Full-screen alarm dismiss view
    └── Settings/                   # App settings
```

## Key Implementation Notes

### Notifications & Background Behavior
- Alarms use `UNCalendarNotificationTrigger` which fires reliably even when the app is killed
- When the app is in the foreground, the full-screen alarm view is shown with looping audio
- When the app is in the background, a standard notification plays the alarm sound (max 30 seconds per iOS limitation)
- Tapping the notification opens the full-screen alarm view

### Critical Alerts
For alarms that must override Do Not Disturb/Silent Mode via notifications, you need Apple's **Critical Alerts** entitlement. Apply at:
https://developer.apple.com/contact/request/notifications-critical-alerts-entitlement/

The app already plays audio in `.playback` mode when in the foreground, which works regardless of the silent switch.

### Calendar Sync
- Background App Refresh syncs calendar events every ~15 minutes
- Manual sync via pull-to-refresh on the Calendars tab
- All-day events are skipped (no specific start time)
- Events in the past are skipped

### iOS Notification Limit
iOS limits apps to 64 scheduled local notifications. If you have many calendar events + custom alarms, the oldest ones beyond 64 may not fire. The app prioritizes nearest alarms.
