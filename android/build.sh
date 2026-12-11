#!/usr/bin/env bash
set -euo pipefail
sdk="$ANDROID_HOME/platforms/android-35/android.jar"
bt="$ANDROID_HOME/build-tools/35.0.0"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/classes" out
"$bt/aapt2" compile --dir android/res -o "$tmp/res.zip"
"$bt/aapt2" link -I "$sdk" --manifest android/AndroidManifest.xml -o "$tmp/raw.apk" "$tmp/res.zip"
javac --release 8 -classpath "$sdk" -d "$tmp/classes" android/Main.java
jar cf "$tmp/classes.jar" -C "$tmp/classes" .
"$bt/d8" --lib "$sdk" --min-api 26 --output "$tmp" "$tmp/classes.jar"
(cd "$tmp"; zip -q raw.apk classes.dex)
"$bt/zipalign" -f -p 4 "$tmp/raw.apk" "$tmp/aligned.apk"
export KEY_PASS=$(openssl rand -hex 24)
keytool -genkeypair -alias test -keystore "$tmp/test.p12" -storepass:env KEY_PASS -keypass:env KEY_PASS -keyalg RSA -keysize 3072 -validity 3650 -dname "CN=Harness Mobile Test"
"$bt/apksigner" sign --ks "$tmp/test.p12" --ks-pass env:KEY_PASS --out out/Harness-test.apk "$tmp/aligned.apk"
"$bt/apksigner" verify --verbose out/Harness-test.apk
"$bt/aapt" dump badging out/Harness-test.apk | grep '^launchable-activity:'
