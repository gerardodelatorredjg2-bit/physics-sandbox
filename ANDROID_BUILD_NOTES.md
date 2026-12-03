# Android build notes

- Godot: 4.4+ standard editor and matching export templates.
- Java: OpenJDK 17.
- Android SDK: install through Android Studio or Godot's Android export setup, then configure SDK/Java paths in Editor Settings.
- Export preset: Android Universal (ARMv7 + ARM64).
- ABI flags: armeabi-v7a=true, arm64-v8a=true.
- Output: build/PhysicsSandbox-universal.apk.

This repository stores project source and the export preset, not a built APK. APK generation requires matching Godot export templates, Java SDK, Android SDK/build tools, and debug/release signing configuration. Verify installation on at least one ARMv7 and one ARM64 device before distributing.
