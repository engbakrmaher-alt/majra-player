#!/usr/bin/env bash
# Runs after `flutter create` in CI: app name, permissions, window title.
set -e
M=android/app/src/main/AndroidManifest.xml
if [ -f "$M" ]; then
  sed -i 's/android:label="universal_player"/android:label="مشغل الميديا"/' "$M"
  grep -q 'android.permission.INTERNET' "$M" || \
    sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' "$M"
fi
W=windows/runner/main.cpp
if [ -f "$W" ]; then
  sed -i 's/L"universal_player"/L"Universal Player"/' "$W"
fi
rm -f test/widget_test.dart
echo "patched"
