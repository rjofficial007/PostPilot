# PostPilot Setup & Execution Guide 🚀

This document provides a step-by-step walkthrough to set up, configure, and run **PostPilot** on Android, iOS, and Web.

---

## 📋 Prerequisites

Before running the app, ensure you have the following installed on your machine:

1. **Flutter SDK**: `^3.5.0` or higher (Dart `^3.14.0`)
   - Verify with `flutter --version`
2. **Node.js**: `v18+` or `v20+`
   - Verify with `node --version`
3. **Firebase CLI**: `firebase-tools`
   - Install: `npm install -g firebase-tools`
   - Verify: `firebase --version`
4. **FlutterFire CLI**: `flutterfire_cli`
   - Install: `flutter pub global activate flutterfire_cli`
   - Ensure `pub` global executables are added to your environment `PATH` (`%USERPROFILE%\AppData\Local\Pub\Cache\bin` on Windows)

---

## 🛠️ Step 1: Install Dependencies

Clone the repository (if not already done) and install Flutter pub dependencies:

```bash
cd postpilot
flutter pub get
```

---

## ⚡ Step 2: Firebase Console One-Time Setup

Your Firebase project **`postpilot-app-731`** has already been created and linked to `jbr731996@gmail.com`.

### 1. Enable Authentication Providers
1. Open the [Firebase Authentication Console](https://console.firebase.google.com/project/postpilot-app-731/authentication/providers).
2. Click **Get Started**.
3. Under **Sign-in method**, enable:
   - **Google**
   - **Anonymous**

### 2. Enable Firebase AI Logic (Gemini API)
1. Open the [Firebase AI Logic Console](https://console.firebase.google.com/project/postpilot-app-731/ai).
2. Click **Get Started**.
3. Choose the **Gemini Developer API** backend and click **Enable**.

### 3. Add Android SHA-1 Fingerprint
1. Open [Firebase Project Settings (Your Apps)](https://console.firebase.google.com/project/postpilot-app-731/settings/general).
2. Under **`postpilot (android)`**, click **Add fingerprint**.
3. Paste the debug SHA-1 fingerprint:
   ```
   09:21:D4:4D:27:EE:0A:D6:AE:AF:3E:F9:48:2B:E5:35:5D:3C:5E:4F
   ```
4. Save the fingerprint.

---

## ⚙️ Step 3: Sync Firebase Configuration (Automated or Manual)

All configuration files have been auto-generated for project `postpilot-app-731`. If you ever need to re-sync them in the future:

### Automated FlutterFire Sync
```bash
flutterfire configure \
  --project=postpilot-app-731 \
  --platforms=android,ios,web \
  --android-package-name=com.postpilot.postpilot \
  --ios-bundle-id=com.postpilot.postpilot \
  --yes
```

This updates:
- [`lib/firebase_options.dart`](file:///D:/Github/postpilot/lib/firebase_options.dart)
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

### Deploy Firestore Security Rules & Indexes
```bash
firebase use postpilot-app-731
firebase deploy --only firestore:rules,firestore:indexes
```

---

## 🚀 Step 4: Run the App

### 1. Running on Android Device or Emulator

`google_sign_in` v7 requires the **Web OAuth Server Client ID** passed via `--dart-define` so Android can request ID tokens.

Run the following command in your terminal:

```bash
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=674552118543-ubcb49f9hjohmsdnqect6klg318fkdh9.apps.googleusercontent.com
```

### 2. Running on iOS

```bash
flutter run -d ios
```

### 3. Running on Chrome / Web

```bash
flutter run -d chrome --dart-define=GOOGLE_SERVER_CLIENT_ID=674552118543-ubcb49f9hjohmsdnqect6klg318fkdh9.apps.googleusercontent.com
```

---

## 💻 Step 5: Android Studio / IntelliJ Run Configuration

To configure Android Studio to run with the Google Client ID automatically:

1. In Android Studio, go to **Run > Edit Configurations...**
2. Select **`main.dart`** (or create a new Flutter configuration).
3. In the **Additional run args** field, paste:
   ```
   --dart-define=GOOGLE_SERVER_CLIENT_ID=674552118543-ubcb49f9hjohmsdnqect6klg318fkdh9.apps.googleusercontent.com
   ```
4. Click **Apply** and **OK**.
5. Click the green **Run** ▶️ button.

---

## 🧪 Step 6: Verify with Automated Tests

Run the unit and widget test suite (83 test cases) to verify that everything compiles and runs as expected:

```bash
flutter test
```

Expected output:
```
All tests passed!
```

---

## ❓ Troubleshooting & Common Issues

| Symptom | Cause | Solution |
| :--- | :--- | :--- |
| **"Google returned no ID token"** | Missing `GOOGLE_SERVER_CLIENT_ID` define on Android. | Run using `--dart-define=GOOGLE_SERVER_CLIENT_ID=674552118543-ubcb49f9hjohmsdnqect6klg318fkdh9.apps.googleusercontent.com`. |
| **Google Sign-In fails with ApiException 10** | SHA-1 fingerprint missing in Firebase Console. | Add `09:21:D4:4D:27:EE:0A:D6:AE:AF:3E:F9:48:2B:E5:35:5D:3C:5E:4F` to Firebase Project Settings > Android app. |
| **AI requests fail with quota / App Check error** | Firebase AI Logic backend not enabled. | Enable Gemini Developer API in [Firebase AI Logic Console](https://console.firebase.google.com/project/postpilot-app-731/ai). |
| **Firestore permissions denied** | Security rules not deployed. | Run `firebase deploy --only firestore:rules`. |
