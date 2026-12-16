#!/usr/bin/env bash
# Runs after `flutter create` in CI: app name, permissions, window title.
set -e
M=android/app/src/main/AndroidManifest.xml
if [ -f "$M" ]; then
  sed -i 's/android:label="majra_player"/android:label="Majra Player"/' "$M"
  if ! grep -q 'READ_MEDIA_VIDEO' "$M"; then
    sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.READ_MEDIA_VIDEO"/>\n    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO"/>\n    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>\n    <uses-permission android:name="android.permission.WAKE_LOCK"/>\n    <application#' "$M"
  fi
fi
for G in android/app/build.gradle.kts android/app/build.gradle; do
  if [ -f "$G" ]; then
    sed -i -E 's/compileSdk( = |Version )flutter\.compileSdkVersion/compileSdk\1 37/' "$G"
    grep -n "compileSdk" "$G" || true
  fi
done
if [ -d windows/runner/resources ]; then
  cp installer/app_icon.ico windows/runner/resources/app_icon.ico
fi
W=windows/runner/main.cpp
if [ -f "$W" ]; then
  sed -i 's/L"majra_player"/L"Majra Player"/' "$W"
fi
rm -f test/widget_test.dart
echo "patched"
