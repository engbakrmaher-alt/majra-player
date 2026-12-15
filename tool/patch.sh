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
W=windows/runner/main.cpp
if [ -f "$W" ]; then
  sed -i 's/L"majra_player"/L"Majra Player"/' "$W"
fi
rm -f test/widget_test.dart
echo "patched"
