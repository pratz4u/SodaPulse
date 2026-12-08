# Smart Soda Dispenser - Flutter Tablet App

A sleek, modern landscape kiosk UI matching your layout wireframe (`Display1.png`) for Android tablets, ready to compile into an APK.

## Features Included
- **Top Control Bar:** `Settings` modal (diagnostics, cartridge levels, calibration, PIN lock), Water/Carbonation Modes (`Sparkling`, `Light Sparkling`, `Cold`, `Hot` with safety confirmation), and `UPI` Payment QR & status flow.
- **7 Signature Flavors:**
  - Row 1: `Blood Orange`, `Cucumber`, `Grapefruit`
  - Row 2: `Lemon`, `Peach Mango`, `Watermelon`, `Guava` (labeled cleanly with subtle intensity adjustment)
- **Functional Boosters:** `Caffeine` and `Electrolyte` toggle cards with live dosage & price calculation.
- **Interactive Pour Action:** Press-and-hold or tap-to-pour (`250 ml`, `350 ml`, `500 ml`) with animated liquid fill gauge, effervescent bubble particles, and hardware serial/GPIO command preview.

## Quick Setup & Build APK
1. Extract this ZIP archive.
2. Open a terminal inside the `smart_soda_dispenser` folder.
3. Generate platform files if needed (in case Gradle wrapper files are not present):
   ```bash
   flutter create --platforms=android .
   ```
   *(Note: Ensure `android:screenOrientation="landscape"` remains in `android/app/src/main/AndroidManifest.xml`)*
4. Run on your connected Android tablet or emulator:
   ```bash
   flutter run
   ```
5. Build a release APK to sideload onto your Android tablet:
   ```bash
   flutter build apk --release
   ```
   Your APK will be generated at:
   `build/app/outputs/flutter-apk/app-release.apk`
