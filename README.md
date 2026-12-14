# Lukochuri • Hide & Seek

A single-player, landscape Flutter game for Android and the web. Five children play hide and seek in Mango Lane or Kite Square. One is the seeker and four are hiders. The computer controls the four characters you do not play.

## কীভাবে খেলবেন

- HIDER বা SEEKER বেছে PLAY চাপুন। ম্যাপের নাম বা সেটিংস বোতাম থেকে ম্যাপ ও আলো বদলানো যায়।
- HIDER হলে ২০ সেকেন্ডের মধ্যে লুকিয়ে পড়ুন। পরের ২ মিনিট ধরা না পড়লে জিতবেন। PEEK চাপলে একটু ওপর থেকে দেখা যায়। নিচু হয়ে থাকলে দূর থেকে আপনাকে খুঁজে পাওয়া কঠিন হবে।
- SEEKER হলে কাউন্টডাউন শেষ হতে দিন বা SKIP COUNTDOWN চাপুন। SEARCH চাপলে কিছুক্ষণের জন্য পায়ের ছাপ দেখা যাবে। কারও কাছে গিয়ে তার দিকে তাকান। TAG উঠলে চাপুন। ২ মিনিটে ৪ জনকে ধরলে জিতবেন।
- বাঁ দিকের জয়স্টিক দিয়ে হাঁটুন। ফাঁকা জায়গায় আঙুল টেনে ক্যামেরা ঘোরান। দৌড়ানোর বোতাম চেপে ধরলে জোরে ছুটবেন। হাত ছাড়লে শক্তি ফিরবে।
- জিতলে ৫০ কয়েন পাবেন। কয়েনের বোতামে চাপলে জামার রং বেছে নেওয়া যাবে। প্রতি ৩টি জয়ে লেভেল বাড়ে।
- গেমের প্রগ্রেস ওই ফোন বা ব্রাউজারেই থাকে। HTML ফাইলের অবস্থান বদলালে বা ব্রাউজারের ডেটা মুছলে পুরনো প্রগ্রেস নাও পেতে পারেন।

## Keyboard and mouse

| Control | Action |
| --- | --- |
| W A S D | Move relative to the camera |
| Left / right arrows or drag | Turn |
| Hold Shift | Sprint |
| J | Jump |
| E | Crouch or switch flashlight |
| Space | Peek, search, tag or skip the seeker countdown |
| P or Esc | Pause or resume |
| Enter | Start from the lobby |

## Windows PowerShell

Use the standalone HTML file in Chrome or Edge for offline play. The Android test APK requires a WebGL-capable Android System WebView. No account, server or network connection is needed to play. The gameplay uses lightweight 3D characters. The lobby is the original illustrated concept with interactive Flutter controls.

For development, extract the source archive and open PowerShell in the folder containing pubspec.yaml. The tested toolchain is Flutter 3.38.5 with Dart 3.10.4, JDK 21, Android SDK platform 36, Android Build Tools 35.0.0, NDK 27.0.12077973 and CMake 3.22.1. First-time builds download dependencies.

```powershell
flutter doctor
flutter pub get
flutter test
flutter run -d chrome
```

To create an Android test build, run the following in the project folder.

```powershell
flutter build apk --release
Get-Item .\build\app\outputs\flutter-apk\app-release.apk
```

The release configuration uses a local debug key for testing. Configure your own private signing key and application ID before store distribution. Never commit private keys. The supplied APK and a build made on your PC may have different signing keys. Keep this in mind if installing an update over an existing test copy.

For a local web release with Python 3 available, use the pinned Flutter version.

```powershell
flutter build web --no-web-resources-cdn --pwa-strategy=none
python .\tool\standalone.py
Start-Process .\build\Lukochuri.html
```

## Repository

To put a fresh copy of the project in the empty public repository shown in GitHub, run these commands deliberately from the extracted project root with Git for Windows installed. Review the staged files before pushing. Sign in through Git if prompted. The final command publishes your source. Do not force a push if the remote has new work.

```powershell
git init -b main
git add .
git status --short
git -c user.name="webappdevlop2026-oss" -c user.email="webappdevlop2026-oss@users.noreply.github.com" commit -m "Add Lukochuri Flutter game"
git remote add origin https://github.com/webappdevlop2026-oss/hide-and-seek.git
git push -u origin main
```

## Project structure

- lib/game.dart implements both levels, movement, line of sight, collision, AI navigation, timing, searching and rewards.
- lib/main.dart handles Flutter screens, touch and keyboard input, round state, radar, settings, outfits and local progress.
- lib/surface_android.dart and lib/surface_web.dart connect the Flutter game to the bundled local WebGL renderer. Android uses an embedded WebView for rendering. Web uses a canvas in a Flutter platform view.
- assets/scene/lane.js builds the 3D environment and animated characters and synthesizes sound. Three.js r160 is included with its MIT license. Roboto is included with its SIL Open Font License.
- test/game_test.dart and test/play_test.dart cover the rules and the end-of-round UI. The UI test substitutes a simulated native surface. Android device testing is still needed.
