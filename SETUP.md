# MessCheck setup (about 20 minutes, one time)

## 1. Create the Android project files
Unzip this folder to `C:\Projects\mess_check`, open a terminal there and run:

```bash
flutter create --platforms=android --org in.cegrub --project-name mess_check .
flutter pub get
```

`flutter create` only adds the missing `android/` folder. It won't touch `lib/`.
If it created `test/widget_test.dart`, delete that file (it refers to a demo app that isn't here).

Rename the app on the phone: in `android/app/src/main/AndroidManifest.xml`, change
`android:label="mess_check"` to `android:label="MessCheck"`.

## 2. Firebase project (free Spark plan, no card needed)
1. Go to https://console.firebase.google.com, choose **Add project**, name it `messcheck`. You can turn Analytics off.
2. **Build → Authentication → Get started → Email/Password → Enable**.
3. **Build → Firestore Database → Create database**. Pick location **asia-south1 (Mumbai)** and **production mode**.
4. In Firestore, open the **Rules** tab, paste everything from `firestore.rules` and click **Publish**.

## 3. Connect the app to Firebase
```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```
Pick the `messcheck` project and select **android** only. This replaces `lib/firebase_options.dart` and sets up Gradle for you.

## 4. Run it
```bash
flutter run
```
If Gradle complains about `minSdk`, open `android/app/build.gradle.kts` and set `minSdk = 23`.
If `flutter pub get` can't resolve versions, run `flutter pub upgrade --major-versions`.

## 5. Make the manager account
1. The manager installs the app, taps **Create account**, and fills the profile (any mess is fine).
2. In Firebase console → Firestore → `users` → his document, change:
   - `role` → `warden` (the database still uses the old internal names `warden` / `inspector`; the app shows them as Manager / Supervisor)
   - `approved` → `true`
3. When he reopens the app, he gets the Manager dashboard.

(The app itself can never make someone a manager, so nobody can promote themselves.)

## 6. Supervisors
Each supervisor installs the app, creates an account and fills name / phone / role (Mess Supervisor or Asst. Mess Supervisor) / mess once.
The manager sees them under **Supervisors → Waiting for your approval** and taps **Approve**.

## 7. Build the APK to share
```bash
flutter build apk --release
```
The APK is at `build/app/outputs/flutter-apk/app-release.apk`. Send it on WhatsApp or Drive. Each phone needs
"Install unknown apps" allowed once.

## How it works
- One inspection per mess per morning. The document id is `messId_date`, so a second submission for the same mess and day is rejected.
- Submitted inspections are locked: the Firestore rules block every edit and delete, even if someone modifies the app.
- While filling, answers save on the phone automatically. Submitting needs internet, and if there's none the app says so and keeps everything.
- PDFs are in English and laid out like the paper form. Tamil text the supervisors type shows correctly in the app, but may render imperfectly in the PDF.
