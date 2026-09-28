# 🎉 Welcome to flutter_codebase!

This project was generated dynamically based on your specific requirements. Before running your app for the first time, follow this brief setup guide to configure the required environment variables, permissions, and dependencies locally.

---

## 1. 📱 Platform folders (web download only)

The web wizard ZIP does **not** include native runners (`android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/`). Those are created only via the Flutter CLI.

Skip this step if you generated the project with the FlutterInit CLI (`flutter create` already ran).

From the project root:
```bash
flutter create . --project-name flutter_codebase --org com.example
```

This adds the platform folders without overwriting your generated Dart sources.

---

## 2. 📦 Initial Dependencies & Generation

First, fetch all pub packages, then format the generated Dart (templates are not pre-formatted):
```bash
flutter pub get
dart format .
```

### Code Generation
Your stack relies on code generation (Firebase, etc.). Run the following command right away to generate the necessary files:
```bash
dart run build_runner build --delete-conflicting-outputs
```

### Localization
Since you chose to include `easy_localization`, run these commands whenever you add or modify string translations to generate your keys correctly:
```bash
flutter pub run easy_localization:generate -S assets/translations -O lib/src/core/i18n -o locale_keys.g.dart
```

---

## 3. 🎨 Native Splash Screen Setup

This project uses `flutter_native_splash`.

**To apply your custom app launch screen:**
1. Place your transparent splash logo at [`assets/images/splash.png`](assets/images/splash.png).
2. Open [`flutter_native_splash.yaml`](flutter_native_splash.yaml) in the root of your project.
3. Uncomment the `image:` paths so it looks like:
   ```yaml
   flutter_native_splash:
     color: "##6750A4"
     image: assets/images/splash.png
     android_12:
       image: assets/images/splash.png
       icon_background_color: "##6750A4"
   ```
4. Apply the native configuration natively by running:
```bash
dart run flutter_native_splash:create --path=flutter_native_splash.yaml
```
*Note: Run this command every time you change your splash image or background color.*

---

## 4. 🔐 App Permissions (Android & iOS)

Based on your chosen flags (e.g. Image Picker , Geolocator ), you must configure Native permissions before testing these features.

### Android Setup
Open [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) and add the following required permissions inside the `<manifest>` tag, directly above the `<application>` block:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Internet is standard and required -->
    <uses-permission android:name="android.permission.INTERNET" />
    
    <!-- Required for image_picker -->
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" /> <!-- Android 13+ -->
    <!-- Required for geolocator -->
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

### iOS Setup 
First, describe why you need permissions. Open [`ios/Runner/Info.plist`](ios/Runner/Info.plist) and add the following inside the main `<dict>` block:

```xml
<dict>
    ...
    <!-- Required for image_picker -->
    <key>NSCameraUsageDescription</key>
    <string>This app requires access to the camera to take profile photos.</string>
    <key>NSPhotoLibraryUsageDescription</key>
    <string>This app requires access to the photo library to upload images.</string>
    <!-- Required for geolocator -->
    <key>NSLocationWhenInUseUsageDescription</key>
    <string>This app requires access to location to provide localized content.</string>
    <key>NSLocationAlwaysUsageDescription</key>
    <string>This app requires access to location in the background.</string>
</dict>
```


---

## 5. 🌍 Environment Variables

Your project relies on `flutter_dotenv` to load secrets. 

1. Create a [`.env`](.env) file in the project root folder.
2. Insert your required variables (e.g. `API_URL=https://api.example.com`).
3. These keys are now accessible in Dart via `dotenv.env['API_URL']`.

---

## 6. 💾 Local Storage (Hive)

*(No local storage (Hive) selected for this project)*

---

## 7. ☁️ Backend Connections

You chose **Firebase** as your backend architecture.

**Initialize Firebase natively:**
1. Ensure the [Firebase CLI](https://firebase.google.com/docs/cli) is installed and logged in (`firebase login`).
2. Run the secure configuration tool:
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```
3. This generates `lib/firebase_options.dart`. Your integration is already set up in `lib/src/app.dart` or `lib/main.dart` to securely initialize using this file!

---

## 8. 🚀 Running the App

Once everything above is verified:

1. **For iOS Simulators/Devices**, map your native pods locally:
```bash
cd ios
pod install
cd ..
```

2. Run your app via VS Code, Android Studio, or CLI:
```bash
flutter run
```

Congratulations, and happy coding!
