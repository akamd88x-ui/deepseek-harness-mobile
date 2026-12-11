#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p out
app="$tmp/Payload/S2CDSH.app"
mkdir -p "$app"
xcrun --sdk iphoneos swiftc -swift-version 5 -parse-as-library -O -target arm64-apple-ios16.0 -sdk "$(xcrun --sdk iphoneos --show-sdk-path)" ios/Main.swift -o "$app/S2CDSH"
cp ios/Info.plist "$app/"
cp logo.jpg "$app/logo.jpg"
cp -R ui "$app/ui"
cp logo.jpg "$app/ui/logo.jpg"
for pair in "120 Icon60@2x" "180 Icon60@3x" "152 Icon76@2x" "167 Icon83.5@2x"; do
  size=${pair%% *}
  sips -s format png -z "$size" "$size" logo.jpg --out "$app/${pair#* }.png" >/dev/null
done
test "$(plutil -extract CFBundleDisplayName raw "$app/Info.plist")" = "S2C DSH"
plutil -lint "$app/Info.plist"
xcrun lipo "$app/S2CDSH" -verify_arch arm64
dest="$PWD/out/S2C-DSH-unsigned.ipa"
rm -f "$dest"
(cd "$tmp"; zip -qry "$dest" Payload)
unzip -t "$dest"
