# CartoonBox TV

A lightweight, minimal Flutter application designed for Android TV devices (running Android 8.1+).
This application allows you to stream personal cartoons stored on Google Drive using a remote JSON configuration.

## Features
- **Android TV Optimized UI:** D-pad navigation, smooth focus animations, and dark theme.
- **Remote Config:** Fetches a JSON file from Google Drive on startup to configure playlists and episodes without APK updates.
- **YouTube-Style Player:** Fullscreen playback, remote-friendly controls, auto-play next, and buffering states using ExoPlayer (via Flutter's `video_player`).
- **Continue Watching:** Saves history and progress locally to resume episodes where you left off.

## Setup Instructions

1. **Install Flutter:** Make sure you have Flutter installed on your machine (`flutter doctor`).
2. **Initialize Project:** 
   In this directory, if you haven't already initialized the android project files, run:
   ```bash
   flutter create . --platforms android
   ```
3. **Get Dependencies:**
   ```bash
   flutter pub get
   ```
4. **Android TV Manifest (Crucial Step):**
   Ensure `android/app/src/main/AndroidManifest.xml` contains the Android TV Leanback configurations (which are already provided in the generated file). The application uses the `leanback` intent category so it will show up on the TV Launcher.

5. **Run the App:**
   Connect your Android TV device via ADB, or start an Android TV emulator.
   ```bash
   flutter run
   ```

## Google Drive Integration Setup

This app dynamically fetches your cartoon folders and episodes directly from Google Drive. You do NOT need a `config.json` file. 

Instead, you need a **Google Drive API Key**:

1. **Create a Google Cloud Project:**
   - Go to the [Google Cloud Console](https://console.cloud.google.com/).
   - Click "Select a Project" -> "New Project" and name it (e.g., "CartoonBox TV").
   
2. **Enable Google Drive API:**
   - Go to "APIs & Services" -> "Library".
   - Search for **Google Drive API** and click **Enable**.
   
3. **Generate an API Key:**
   - Go to "APIs & Services" -> "Credentials".
   - Click "Create Credentials" -> "API Key".
   - Copy the generated API Key.

4. **Add Credentials to App:**
   - Open `lib/core/constants.dart`.
   - Replace the `googleDriveApiKey` value with the API key you just generated.
   - Replace the `rootFolderId` value with the Folder ID of your main "Cartoons" folder (found in the URL when you open the folder in your browser).
   - *Ensure your "Cartoons" folder on Google Drive has its sharing permissions set to "Anyone with the link".*

## Building the APK
To build the release APK for your TV:
```bash
flutter build apk --release
```
The APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`. Transfer this to your TV (via ADB or a USB drive) and install it.
