# Coastal Pearl Staff

**Attendance & Salary Management** for **Coastal Pearl Restaurant, Aare Ware, Ratnagiri, Maharashtra**.

An offline-first Flutter Android app with a premium dark-teal, sea-glass and champagne-gold interface. Current package version: **1.1.0+4**.

## Included in this MVP

- Secure sign-in with a first-launch administrator setup.
- Administrator-created local app accounts with active/deactivated status and password reset. Passwords are stored as salted PBKDF2-HMAC-SHA256 hashes, not plain text.
- Role-based permissions: Admin can create/edit/archive employee profiles and edit/delete attendance and advance records. Regular users can record new operational entries and complete a check-out, but cannot change or delete existing records.
- Admin console with user management and the latest 150 attendance and advance entries, including created-by/last-updated-by account labels where available.
- Employee register: name, designation, phone, shift name, shift start/end, salary basis, base salary, standard shift hours and overtime hourly rate.
- Local SQLite database stored on the Android device.
- Camera photo required for check-in and check-out. The app stores each photo in its private app documents folder and saves the photo path with the punch record.
- Local device date/time captured automatically when a photo punch is completed.
- Check-in/check-out validation, duplicate punch protection and overnight shift checkout support.
- Leave records with a reason and paid/unpaid selection.
- Half-day records with a mandatory reason.
- Overtime calculated at check-out from total recorded work duration minus the employee's configured standard shift hours.
- Salary advances with date and reason, deducted from the selected month's pay.
- Monthly payroll cards and individual PDF payslips.
- Attendance CSV and PDF reports, payroll CSV and PDF reports, and an advance register in CSV/PDF with reasons.
- Android share sheet for sending files through WhatsApp or another installed app.
- Codemagic workflow that runs `flutter analyze`, `flutter test` and builds a debug APK.

## Salary calculation in version 1

For a selected calendar month:

- **Paid days** = present days + (half-days × 0.5) + paid leave days.
- **Monthly salary base pay** = monthly salary × paid days ÷ calendar days in the selected month.
- **Daily wage base pay** = daily wage × paid days.
- **Overtime pay** = overtime hours × employee overtime rate per hour.
- **Gross pay** = base pay + overtime pay.
- **Net payable** = gross pay − advances recorded in that calendar month.
- Unpaid leave and days without a paid attendance entry do not add paid days.

The salary basis and overtime policy should be confirmed with the restaurant's actual payroll rules before using the figures as final wage records. The formula is deliberately visible in the app and on the payslip so it can be adjusted in a later version.

## Local data and privacy

- Employee details, attendance, advances and punch photos remain on the phone where the app is installed.
- App accounts and all operational data share one local database on the device. Each person signs in with their own username and password, but accounts created on one phone are **not automatically available on another phone**. There is no cloud account, remote database or automatic sync in this release.
- Reports and payslips are generated under the app's private documents directory and then passed to Android's share sheet.
- **Important:** uninstalling the app or losing/resetting the phone can remove the local database and photos. Export and store reports regularly. A proper full database backup/restore feature is a recommended next enhancement.
- Account passwords are stored as salted PBKDF2-HMAC-SHA256 hashes. Employee, attendance, salary and advance data remain in the app's local SQLite database and are not encrypted at rest in this version.
- The role checks protect normal in-app actions. This is an offline, single-device system; they are not server-side controls. Anyone with physical device access and advanced ability to modify app files or the local database may bypass local controls. Keep the phone locked and restrict device access.
- WhatsApp is not automatically messaged. The app opens Android's share sheet; the manager chooses WhatsApp and the recipient.

## Project structure

```text
lib/
  data/app_database.dart
  models/
  screens/
  services/
  main.dart
  widgets.dart
test/
  salary_calculator_test.dart
android/
codemagic.yaml
pubspec.yaml
```

## Build with Codemagic

Use the latest Flutter stable channel. The workflow runs Dart analysis with informational lints allowed, executes the salary calculator tests, and builds a debug APK.

The project pins Flutter 3.50.0, Java 17, Android Gradle Plugin 9.1.1, Gradle 9.3.1 and Kotlin Gradle Plugin 2.4.10. The app uses `cryptography: ^2.9.0` and `cryptography_flutter: ^2.3.4` for salted PBKDF2 password hashing with the Android platform implementation where available. Both the Gradle distribution property and the platform launcher scripts are aligned: the macOS/Linux `android/gradlew` reads the Gradle archive directly from `gradle-wrapper.properties`, while `android/gradlew.bat` is set to the same 9.3.1 version. The Codemagic workflow restores the Unix executable permission on `android/gradlew` before both Gradle verification and the Flutter build, then runs `bash ./gradlew --version` to confirm the actual Gradle distribution. This is intentional: GitHub web uploads and some ZIP extraction paths can lose the executable bit even when the script contents are correct. The workflow explicitly points Flutter to the configured Java 17 installation so Flutter does not select a different bundled JDK. It uses the standalone `material_ui` package introduced for the Flutter 3.47+ Material library migration.

1. Upload this project to a GitHub repository.
2. Add the repository in Codemagic as a Flutter application.
3. Keep `codemagic.yaml` in the repository root.
4. Select the workflow **Coastal Pearl Staff - Android Debug APK** and start a build. The workflow uses `mac_mini_m2`, Codemagic’s default machine available on all plans; Android builds are supported on this machine.
5. After successful analysis and tests, download `app-debug.apk` from the build artifacts and install it on an Android test phone.

The workflow uses Flutter stable (3.50.0 or later) and builds a debug APK for device testing. This is not a Play Store release build. Before public distribution, configure a private Android release keystore in Codemagic and build a signed release APK/AAB. Do not use the debug signing key for production.

## Local build commands

With Flutter installed:

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug
```

The Android project is configured with application ID `com.coastalpearl.staff`. Choose the final application ID before the first production release; changing it later makes Android treat the new package as a separate app.

### Accounts and permissions in version 1.1

- On first launch after this update, create the restaurant administrator account. Choose a unique username and a strong password of at least 8 characters.
- The administrator creates regular user accounts from the **Admin** tab and shares each user's credentials privately. Regular users cannot promote themselves or create other accounts.
- The administrator can deactivate/reactivate a user and reset a password. Accounts are retained rather than permanently deleted.
- Regular users can view staff, payroll and reports, create new attendance/leave/half-day/advance entries, and complete check-outs. Existing attendance and advance entries are read-only to them.
- Admin can correct attendance date/status, punch times, reason and overtime, and advance date/amount/reason, or delete those records. Employee profile creation, editing and archiving are admin-only. Changes are reflected in payroll and exports.
- Signing out returns to the login screen. Sign-in is required again when the app is reopened; sessions are not persisted across launches.
- Existing version 1 employee, attendance and advance rows are preserved by the SQLite version 1-to-2 migration. Existing rows have no creator name because they predate user accounts.
- These accounts are local to this phone and use a shared on-device database. Multi-phone access with shared records requires a backend and authenticated API, which is not part of this offline release.

## Current MVP boundaries

- Attendance check-in and check-out are live camera captures; no gallery upload is offered for punches.
- Manual leave and half-day entries are for the current device date in this first version.
- One attendance entry is stored per employee per work date. A next-day check-out for an overnight shift is attached to the previous day's open attendance record.
- Shift timing is stored for staff display and setup. Overtime is presently based on the configured standard shift hours rather than a complex weekly roster or break policy.
- No biometric manager lock, cloud sync/backup, leave balance, weekly-off calendar, public holidays, payroll approval, or payment confirmation workflow is included yet.
- Salary history is not versioned in this MVP. Editing an employee's salary settings changes calculations for earlier months too; export and retain a payroll report before changing a salary.
- The device clock is the source of punch timestamps. This MVP does not provide server-side time verification or tamper alerts.

### Gradle wrapper cache note

The project uses a lightweight Gradle launcher because the wrapper JAR is not included. It reads the requested archive from `android/gradle/wrapper/gradle-wrapper.properties` and installs it under `~/.gradle/wrapper/manual/gradle-X.Y`. Gradle distribution ZIPs extract to `gradle-X.Y` (without the `-bin` or `-all` archive suffix); the launcher accounts for that naming difference and validates the extracted `bin/gradle` before installation.
