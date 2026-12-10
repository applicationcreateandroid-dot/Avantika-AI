# Avantika AI

A personal AI assistant starter built with Flutter.

## First milestone
- Five navigation destinations: Home, Chat, Mic, History, Settings
- Glassmorphism-inspired dark interface
- Raised central microphone orb
- Hindi/English-ready UI foundation

## Build an Android APK from GitHub (phone-friendly)
1. Open the **Actions** tab in this repository.
2. Select **Build Avantika AI APK**.
3. Tap **Run workflow**, choose the `main` branch, then tap **Run workflow**.
4. Wait for the workflow to finish successfully.
5. Open the completed workflow run and download the **avantika-ai-debug-apk** artifact.
6. Extract the downloaded ZIP on your Android phone and install the APK. Android may ask you to allow installation from that browser or file manager.

A push to `main` also starts an APK build automatically.

## Run locally
Install Flutter, then run:
```sh
flutter create --platforms=android --project-name avantika_ai .
flutter pub get
flutter run
```

> This is an early UI starter. Voice recognition, wake-word detection, and AI responses are not connected yet. Background “Hey Avantika” requires native Android work and microphone permissions. Never commit API keys.
