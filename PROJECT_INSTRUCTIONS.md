# Maintaining SodaPulse

The repository contains the Flutter dispenser app and the public [SodaPulse branding site](https://pratz4u.github.io/SodaPulse/). Run the commands below from the repository root unless a step says otherwise.

## Start a change

1. Install Git and sign in to GitHub with an account that can push to the repository.
2. For a new checkout, clone the repository. For an existing checkout, enter the folder that contains `pubspec.yaml`.

   ```shell
   git clone https://github.com/pratz4u/SodaPulse.git
   cd SodaPulse
   ```

3. Start from the latest `main` and create a branch. Replace `update-sodapulse` with a short name for your change.

   ```shell
   git switch main
   git pull --ff-only
   git switch -c update-sodapulse
   ```

## Update the branding site

1. Open `branding_site/` and edit the relevant files.

   | To change | Edit |
   | --- | --- |
   | Home content and hero image | `branding_site/index.html` |
   | Product details, preview controls, and splash screen | `branding_site/products.html` |
   | Contact fields, topics, and recipient | `branding_site/contact.html` |
   | Colors, type, spacing, and responsive layouts | `branding_site/styles.css` |
   | Preview behavior and email draft handling | `branding_site/site.js` |
   | Logos, photos, and other site media | `branding_site/assets/` |

2. When adding a page, link it from each page’s shared navigation and set `aria-current="page"` on the matching link. Use relative URLs such as `assets/photo.jpg` and `products.html` so links work under `/SodaPulse/`. Keep filename capitalization consistent.
3. Preview by opening `branding_site/index.html` in a browser or serving the site with Python.

   ```shell
   python -m http.server 8000 --directory branding_site
   ```

   Open `http://localhost:8000`. If Node.js is installed, run `node --check branding_site/site.js` after JavaScript edits.
4. Check Home, Products, and Contact on a desktop and a narrow phone viewport. Verify navigation, images, keyboard focus, and the water mode and volume controls in the product preview.
5. Keep `contact@sodapulse.example` while the form is in preview. For launch, update the form’s `action="mailto:…"` in `branding_site/contact.html` to a monitored inbox and update the fallback address text on the same page. Confirm that the form opens a draft with the right recipient, subject, and message. Visitors send the draft from their email app. Direct submission from the browser requires a separate form service or backend.
6. Commit and merge the changes into `main` using the workflow below. In GitHub, check **Actions → Deploy SodaPulse branding** and verify the public pages after the run succeeds. GitHub Pages publishes only `branding_site/`. A workflow can also be run manually from **Actions → Deploy SodaPulse branding → Run workflow**, with `main` selected. If deployment has been disabled, set **Settings → Pages → Build and deployment → Source** to **GitHub Actions**.

## Update the Flutter app

1. Install a compatible Flutter SDK and open the repository root in your editor. For Android testing, install Android Studio and the Android SDK, then start an emulator or connect a device with USB debugging enabled. iOS testing requires macOS and Xcode.
2. Check the toolchain, restore dependencies, and find your test device.

   ```shell
   flutter doctor -v
   flutter pub get
   flutter devices
   ```

   If Flutter reports unaccepted Android SDK licenses, run `flutter doctor --android-licenses` and follow the prompts.
3. Edit the relevant files.

   | To change | Edit |
   | --- | --- |
   | Splash, drink controls, pricing, volumes, and pour animation | `lib/main.dart` |
   | System and installation settings UI | `lib/settings_pages.dart` |
   | Local activity log, installation data, and glasses-served counter | `lib/dispenser_storage.dart` |
   | Images, logos, and audio used by Flutter | `assets/` and the asset entries in `pubspec.yaml` |
   | App name, launcher icons, native startup screens, or platform settings | The relevant files under `android/`, `ios/`, `web/`, `windows/`, `macos/`, or `linux/` |
   | Dependencies or release version | `pubspec.yaml` |

   The Flutter `web/` folder is for the app’s browser target. Make marketing edits in `branding_site/`.
4. Format modified Dart files and check the project.

   ```shell
   dart format lib/main.dart
   flutter analyze
   flutter test
   flutter run -d DEVICE_ID
   ```

   Replace `lib/main.dart` with the Dart files you edited and `DEVICE_ID` with the ID from `flutter devices`. The existing `test/widget_test.dart` is a starter counter test that references a different app entry point. It needs updating before it can validate SodaPulse. Use device checks for the app flow in the meantime.
5. Test portrait and landscape. Check **Touch to start**, the idle screen, the 100–500 mL volume menu, water and flavor selection, the simulated UPI flow, glass-fill animation, and both completed and stopped pours. Confirm that **System Settings → Glasses served** increments only after completion and survives an app restart. Verify audio for small and large pours if the change affects sound.
6. Commit and merge the app changes using the workflow below. For a new app release, update `version:` in `pubspec.yaml`. For example, a patch after `2.0.0+3` could be `2.0.1+4`. Increase the build number for each distributed build.
7. Build an APK when an Android package is requested. A local debug APK can be produced with `flutter build apk --debug` and is written to `build/app/outputs/flutter-apk/app-debug.apk`. Configure release signing separately before distributing a production Android build.

## Review and merge

1. Run `git status --short` and `git diff`. Stage the files you changed by path, then review `git diff --cached`. Keep generated builds, local configuration, and credentials out of commits.
2. Commit and push the branch.

   ```shell
   git commit -m "Describe the SodaPulse change"
   git push -u origin update-sodapulse
   ```

3. Open a pull request against `main` on GitHub. Merge after review, then update your local `main` with `git switch main` and `git pull --ff-only`.
4. For a branding change, confirm the Pages run and open the live site. For an app change, confirm the intended commit and version are on `main`.

[Flutter command reference](https://docs.flutter.dev/reference/flutter-cli) · [Android release guide](https://docs.flutter.dev/deployment/android) · [GitHub Pages workflows](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages)
