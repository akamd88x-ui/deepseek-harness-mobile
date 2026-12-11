#!/usr/bin/env bash
set -euo pipefail
sdk="$ANDROID_HOME/platforms/android-35/android.jar"
bt="$ANDROID_HOME/build-tools/35.0.0"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/classes" out
mkdir -p "$tmp/res/drawable-nodpi"
cp logo.jpg "$tmp/res/drawable-nodpi/icon.jpg"
cp -R ui "$tmp/assets"
cp logo.jpg "$tmp/assets/logo.jpg"
"$bt/aapt2" compile --dir "$tmp/res" -o "$tmp/res.zip"
"$bt/aapt2" link -A "$tmp/assets" -I "$sdk" --manifest android/AndroidManifest.xml -o "$tmp/raw.apk" "$tmp/res.zip"
javac --release 8 -classpath "$sdk" -d "$tmp/classes" android/Main.java
jar cf "$tmp/classes.jar" -C "$tmp/classes" .
"$bt/d8" --lib "$sdk" --min-api 26 --output "$tmp" "$tmp/classes.jar"
(cd "$tmp"; zip -q raw.apk classes.dex)
"$bt/zipalign" -f -p 4 "$tmp/raw.apk" "$tmp/aligned.apk"
export KEY_PASS=$(openssl rand -hex 24)
keytool -genkeypair -alias test -keystore "$tmp/test.p12" -storepass:env KEY_PASS -keypass:env KEY_PASS -keyalg RSA -keysize 3072 -validity 3650 -dname "CN=S2C DSH Test"
"$bt/apksigner" sign --ks "$tmp/test.p12" --ks-pass env:KEY_PASS --out out/S2C-DSH-test.apk "$tmp/aligned.apk"
"$bt/apksigner" verify --verbose out/S2C-DSH-test.apk
"$bt/aapt" dump badging out/S2C-DSH-test.apk | grep '^launchable-activity:'
"$bt/aapt" dump badging out/S2C-DSH-test.apk | grep "application-label:'S2C DSH'"
unzip -p out/S2C-DSH-test.apk 'res/*/icon.jpg' | cmp - logo.jpg
