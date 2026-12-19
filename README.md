# XWALL Flutter project

This ZIP is intended as a Flutter project source upload for a Flutter APK build bot.

## Included
- Simple Flutter interface: choose image and apply wallpaper.
- Android Live Wallpaper service.
- Rotation-vector sensor support with accelerometer fallback.
- Parallax image movement based on phone tilt.

## Build requirements
- Flutter 3.x
- Android SDK 35
- JDK 17

## Important
The app's image picker returns a local file path and the Android wallpaper service uses that path.
The live wallpaper moves the selected image as the phone tilts; it does not animate a character's body.
Test on a physical Android device with supported motion sensors.


## Build compatibility update
- Android Gradle Plugin: 8.9.1
- Kotlin Android plugin: 2.1.0
- compileSdk: 36

These versions address the AAR metadata errors shown by the earlier build log.
The build bot must also provide a compatible Gradle 8.11.1+ runtime and Android SDK Platform 36.
